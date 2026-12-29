extends RefCounted
class_name RoyalStockfish
## Standalone GPLv3 Stockfish subprocess. No network or arbitrary shell.
## Only validated, internally generated FEN and fixed UCI commands.
const Chess=preload("res://scripts/chess.gd")
const LocalAI=preload("res://scripts/ai.gd")

static func supported_android_sdk(sdk:int)->bool:
	return sdk >= 26

static func android_sdk_int()->int:
	# OS.get_version() is the marketing/ROM version, not the Android API level.
	# JNI is only present in Android builds; unknown SDK fails closed.
	if not Engine.has_singleton("JavaClassWrapper"):return -1
	var wrapper=Engine.get_singleton("JavaClassWrapper")
	var version=wrapper.wrap("android.os.Build$VERSION")
	if version==null:return -1
	var sdk=version.SDK_INT
	if wrapper.get_exception()!=null or not sdk is int:return -1
	return sdk

static func packaged_path()->String:
	if OS.get_name()=="Android":
		# This binary is extracted by the package manager under the application's native
		# library directory (never into writable user://). App process owns these maps.
		# AndroidRuntime public API may expose the Java field; maps also resolve the
		# directory of the already-loaded Godot ELF without guessing install paths.
		if not supported_android_sdk(android_sdk_int()):return ""
		if Engine.has_singleton("AndroidRuntime"):
			var runtime=Engine.get_singleton("AndroidRuntime")
			var context=runtime.getApplicationContext()
			if context!=null:
				var info=context.getApplicationInfo()
				if info!=null:
					var directory=info.get("nativeLibraryDir")
					if directory is String:
						var candidate:=str(directory).path_join("libstockfish.so")
						if FileAccess.file_exists(candidate):return candidate
		var maps:=FileAccess.open("/proc/self/maps",FileAccess.READ)
		if maps:
			for i in range(4096):
				if maps.eof_reached():break
				var line:=maps.get_line()
				var at:=line.find(" /")
				if at<0:continue
				var path:=line.substr(at+1).strip_edges()
				if path.ends_with("/libgodot_android.so") and "/lib/arm64/" in path:
					var candidate:=path.get_base_dir().path_join("libstockfish.so")
					if FileAccess.file_exists(candidate):return candidate
	elif OS.get_name() in ["Linux","Windows"]:
		var candidate:=OS.get_executable_path().get_base_dir().path_join("stockfish19"+(".exe" if OS.get_name()=="Windows" else ""))
		if FileAccess.file_exists(candidate):return candidate
	return ""
static func choose(p:RoyalPosition,level:int,path:String)->Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		var answer:=LocalAI.choose(p,level);answer["engine"]="Local alpha-beta";answer["engine_error"]="Stockfish unavailable";return answer
	var result:=search(p,level,path)
	if result.has("move"):return result
	var fallback:=LocalAI.choose(p,level);fallback["engine"]="Local alpha-beta";fallback["engine_error"]=str(result.get("error","Stockfish refused"));return fallback
static func _send(pipe:FileAccess,line:String)->bool:
	pipe.store_buffer((line+"\n").to_utf8_buffer());pipe.flush()
	return pipe.get_error()==OK
static func _read_until(pipe:FileAccess,errpipe:FileAccess,needle:String,deadline:int)->Dictionary:
	var buffer:=PackedByteArray()
	while Time.get_ticks_msec()<deadline:
		var chunk:=pipe.get_buffer(4096)
		if not chunk.is_empty():
			buffer.append_array(chunk)
			if buffer.size()>262144:return {"ok":false,"error":"UCI output exceeded bound"}
			var text:=buffer.get_string_from_utf8()
			for line in text.split("\n"):
				if line.begins_with(needle) and text.ends_with("\n"):return {"ok":true,"text":text,"line":line.strip_edges()}
		# Keep stderr drained without exposing it to the UI.
		errpipe.get_buffer(1024)
		OS.delay_msec(8)
	return {"ok":false,"error":"UCI deadline exceeded"}
static func search(p:RoyalPosition,level:int,path:String)->Dictionary:
	# The engine receives only a syntactically and internally valid position.
	if p.in_check(-p.side) or p.legal_moves().is_empty():return {"error":"Invalid or finished position"}
	var fen:=p.fen()
	if "\n" in fen or "\r" in fen or fen.length()>120:return {"error":"Invalid FEN serialization"}
	var copy=Chess.new()
	if not copy.load_fen(fen) or copy.fen()!=fen:return {"error":"FEN refused"}
	var proc:=OS.execute_with_pipe(path,PackedStringArray(),false)
	if proc.is_empty():return {"error":"Cannot launch Stockfish"}
	var pipe:FileAccess=proc["stdio"];var errpipe:FileAccess=proc["stderr"];var pid:int=proc["pid"]
	var result:Dictionary={}
	var deadline:=Time.get_ticks_msec()+6000
	if _send(pipe,"uci"):
		var handshake:=_read_until(pipe,errpipe,"uciok",deadline)
		if handshake.get("ok",false) and "id name Stockfish 19" in handshake["text"]:
			_send(pipe,"setoption name Threads value 1")
			_send(pipe,"setoption name Hash value 16")
			_send(pipe,"setoption name Ponder value false")
			_send(pipe,"setoption name Skill Level value "+str([0,8,20][clampi(level,1,3)-1]))
			_send(pipe,"isready")
			if _read_until(pipe,errpipe,"readyok",deadline).get("ok",false):
				if _send(pipe,"position fen "+fen) and _send(pipe,"go movetime "+str([350,650,1000][clampi(level,1,3)-1])):
					var search_result:=_read_until(pipe,errpipe,"bestmove ",Time.get_ticks_msec()+5500)
					if search_result.get("ok",false):
						var fields:PackedStringArray=search_result["line"].split(" ",false)
						if fields.size()>=2:
							var move_text:String=fields[1]
							for m in p.legal_moves():
								if p.uci(m)==move_text:
									var score:=0
									var match_found:=false
									for line in str(search_result["text"]).split("\n"):
										var tokens:=line.split(" ",false)
										var i:int=tokens.find("score")
										if i>=0 and i+2<tokens.size() and tokens[i+2].is_valid_int():
											if tokens[i+1]=="cp":score=int(tokens[i+2]);match_found=true
											elif tokens[i+1]=="mate":score=100000 if int(tokens[i+2])>0 else -100000;match_found=true
									result={"move":m,"engine":"Stockfish 19","score":score,"score_available":match_found}
									break
	_send(pipe,"quit")
	for i in range(12):
		if not OS.is_process_running(pid):break
		OS.delay_msec(15)
	if OS.is_process_running(pid):OS.kill(pid)
	if result.is_empty():return {"error":"Stockfish response refused or timed out"}
	return result
