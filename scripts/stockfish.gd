extends RefCounted
class_name RoyalStockfish
## Standalone GPLv3 Stockfish subprocess. No network or arbitrary shell.
## Only validated, internally generated FEN and fixed UCI commands.
const Chess=preload("res://scripts/chess.gd")
const LocalAI=preload("res://scripts/ai.gd")

static func supported_android_sdk(sdk:int)->bool:
	return sdk >= 26

static func parse_android_sdk(value:String)->int:
	var clean:=value.strip_edges()
	if not clean.is_valid_int():return -1
	var sdk:=int(clean)
	return sdk if sdk>0 and sdk<1000 else -1

static func android_sdk_int()->int:
	# Never infer the SDK from the marketing/ROM version. JNI first, then
	# Android's public read-only property, with a fixed command and arguments.
	if OS.get_name()!="Android":return -1
	if Engine.has_singleton("JavaClassWrapper"):
		var wrapper=Engine.get_singleton("JavaClassWrapper")
		var version=wrapper.wrap("android.os.Build$VERSION")
		if version!=null:
			var sdk=version.get("SDK_INT")
			# The JNI field getter checks exceptions itself; a failure returns
			# null. A previous unrelated Java exception is not this field's result.
			if sdk is int and sdk>0 and sdk<1000:return sdk
	var output:Array=[]
	if OS.execute("/system/bin/getprop",PackedStringArray(["ro.build.version.sdk"]),output,false)==0 and output.size()==1:
		return parse_android_sdk(str(output[0]))
	return -1

static func _native_neighbor(path:String)->String:
	if "!" in path or not path.begins_with("/data/") or not path.ends_with("/libgodot_android.so"):return ""
	return path.get_base_dir().path_join("libstockfish.so")

static func packaged_probe()->Dictionary:
	if OS.get_name()=="Android":
		# Package manager's read-only native directory, never user://. Fallback
		# searches this process's already mapped Godot ELF, not arbitrary files.
		var sdk:=android_sdk_int()
		if not supported_android_sdk(sdk):
			return {"path":"","reason":"Android API unknown" if sdk<0 else "Android API below 26"}
		if Engine.has_singleton("AndroidRuntime"):
			var runtime=Engine.get_singleton("AndroidRuntime")
			var context=runtime.getApplicationContext()
			if context!=null:
				var info=context.getApplicationInfo()
				if info!=null:
					var directory=info.get("nativeLibraryDir")
					if directory is String and directory.begins_with("/data/"):
						var candidate:=str(directory).path_join("libstockfish.so")
						if FileAccess.file_exists(candidate):return {"path":candidate,"reason":""}
		var maps:=FileAccess.open("/proc/self/maps",FileAccess.READ)
		if maps:
			for i in range(16384):
				if maps.eof_reached():break
				var line:=maps.get_line()
				var at:=line.find(" /")
				if at<0:continue
				var path:=line.substr(at+1).strip_edges()
				var candidate:=_native_neighbor(path)
				if candidate!="" and FileAccess.file_exists(candidate):return {"path":candidate,"reason":""}
		return {"path":"","reason":"Packaged engine not found (API %d)"%sdk}
	elif OS.get_name() in ["Linux","Windows"]:
		var candidate:=OS.get_executable_path().get_base_dir().path_join("stockfish19"+(".exe" if OS.get_name()=="Windows" else ""))
		if FileAccess.file_exists(candidate):return {"path":candidate,"reason":""}
	return {"path":"","reason":"Stockfish unavailable"}

static func packaged_path()->String:
	return str(packaged_probe()["path"])
static func choose(p:RoyalPosition,level:int,path:String)->Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		var answer:=LocalAI.choose(p,level);answer["engine"]="Local alpha-beta";answer["engine_error"]="Stockfish unavailable";return answer
	var result:=search(p,level,path)
	if result.has("move"):return result
	var fallback:=LocalAI.choose(p,level);fallback["engine"]="Local alpha-beta";fallback["engine_error"]=str(result.get("error","Stockfish refused"));return fallback
static func _send(pipe:FileAccess,line:String)->bool:
	pipe.store_buffer((line+"\n").to_utf8_buffer());pipe.flush()
	return pipe.get_error()==OK
static func _launch_error(stderr_text:String)->String:
	# Only fixed diagnostic categories leave the process; never log raw paths.
	var lower:=stderr_text.to_lower()
	if "permission denied" in lower or "operation not permitted" in lower:return "Engine execution denied"
	if "cannot link" in lower or "linker" in lower or "dlopen" in lower:return "Native engine linker failed"
	if "no such file" in lower:return "Native engine file missing"
	return "Engine process exited"

static func _read_until(pipe:FileAccess,errpipe:FileAccess,needle:String,deadline:int,pid:int)->Dictionary:
	var buffer:=PackedByteArray()
	var stderr_text:=""
	while Time.get_ticks_msec()<deadline:
		var chunk:=pipe.get_buffer(4096)
		if not chunk.is_empty():
			buffer.append_array(chunk)
			if buffer.size()>262144:return {"ok":false,"error":"UCI output exceeded bound"}
			var text:=buffer.get_string_from_utf8()
			for line in text.split("\n"):
				if line.begins_with(needle) and text.ends_with("\n"):return {"ok":true,"text":text,"line":line.strip_edges()}
		# Keep stderr drained, bounded, private. A successful fork/pipe can still
		# fail to exec; distinguish exit from a live process timing out.
		var chunk_err:=errpipe.get_buffer(1024)
		if stderr_text.length()<4096:stderr_text+=chunk_err.get_string_from_utf8()
		if not OS.is_process_running(pid):return {"ok":false,"error":_launch_error(stderr_text)}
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
	var failure:="UCI handshake write failed"
	var deadline:=Time.get_ticks_msec()+6000
	if _send(pipe,"uci"):
		var handshake:=_read_until(pipe,errpipe,"uciok",deadline,pid)
		failure="UCI handshake: "+str(handshake.get("error","unexpected engine identity"))
		if handshake.get("ok",false) and "id name Stockfish 19" in handshake["text"]:
			_send(pipe,"setoption name Threads value 1")
			_send(pipe,"setoption name Hash value 16")
			_send(pipe,"setoption name Ponder value false")
			_send(pipe,"setoption name Skill Level value "+str([0,8,20][clampi(level,1,3)-1]))
			_send(pipe,"isready")
			var ready:=_read_until(pipe,errpipe,"readyok",deadline,pid)
			failure="UCI ready: "+str(ready.get("error","search write failed"))
			if ready.get("ok",false):
				if _send(pipe,"position fen "+fen) and _send(pipe,"go movetime "+str([350,650,1000][clampi(level,1,3)-1])):
					var search_result:=_read_until(pipe,errpipe,"bestmove ",Time.get_ticks_msec()+5500,pid)
					failure="UCI search: "+str(search_result.get("error","invalid legal move"))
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
	if result.is_empty():return {"error":failure}
	return result
