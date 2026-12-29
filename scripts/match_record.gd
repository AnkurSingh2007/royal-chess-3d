extends RefCounted
## A match record is independent of the active game. Its serialized facts are
## copied before review, and its board/SAN are reconstructed from legal UCI.
const Chess=preload("res://scripts/chess.gd")
const Outcome=preload("res://scripts/match_outcome.gd")
const MODES=["ai","local","mixed","unknown"]
const LIMITS=[0,180,600,1800]

static func new_id()->String:
	return Crypto.new().generate_random_bytes(16).hex_encode()
static func legacy_id(raw:String)->String:
	# The single pre-v4 save has no identity. Keep this retry-safe even if
	# startup imports it before the next active-save migration.
	return "legacy_"+raw.sha256_text().substr(0,32)
static func valid_id(value:Variant)->bool:
	if value is not String:return false
	var text_:String=value.trim_prefix("legacy_")
	if text_.length()!=32:return false
	for c in text_:
		if c not in "0123456789abcdef":return false
	return true
static func valid_revision(value:Variant)->bool:
	return (value is int or value is float) and is_finite(float(value)) and value==int(value) and value>=1 and value<=1000000
static func valid_date(value:Variant)->bool:
	if value is not String:return false
	if value=="":return true
	var regex:=RegEx.new();regex.compile("^\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2}$")
	if regex.search(value)==null:return false
	var y:=int(value.substr(0,4));var m:=int(value.substr(5,2));var d:=int(value.substr(8,2))
	if y<1970 or m<1 or m>12 or d<1:return false
	var days:=[31,29 if y%4==0 and (y%100!=0 or y%400==0) else 28,31,30,31,30,31,31,30,31,30,31]
	return d<=days[m-1] and int(value.substr(11,2))<24 and int(value.substr(14,2))<60 and int(value.substr(17,2))<60

static func make(id_:String,revision:int,started:String,mode:String,moves_:Array,times_:Array,limit:int,outcome:Dictionary)->Dictionary:
	return {"id":id_,"revision":revision,"started_at":started,"mode":mode,"moves":moves_.duplicate(),"times":times_.duplicate(),"limit":limit,"outcome":outcome.duplicate()}

static func valid_header(record:Dictionary)->bool:
	if not valid_id(record.get("id")) or not valid_revision(record.get("revision")) or not valid_date(record.get("started_at")) or record.get("mode") not in MODES:return false
	var log_:Variant=record.get("moves")
	if log_ is not Array or log_.size()>1000:return false
	for st in log_:
		if st is not String or st.length()<4 or st.length()>5:return false
	var clocks:Variant=record.get("times")
	if clocks is not Array or clocks.size()!=2:return false
	for x in clocks:
		if not (x is int or x is float) or not is_finite(float(x)) or x<0 or x>86400:return false
	var limit:Variant=record.get("limit")
	if not (limit is int or limit is float) or not is_finite(float(limit)) or limit!=int(limit) or int(limit) not in LIMITS:return false
	var outcome:Variant=record.get("outcome")
	if outcome is not Dictionary or outcome.is_empty():return false
	var winner:Variant=outcome.get("winner")
	if not (winner is int or winner is float) or not is_finite(float(winner)) or winner!=int(winner) or int(winner) not in [-1,0,1]:return false
	var reason:Variant=outcome.get("reason")
	if reason in ["checkmate","timeout"]:return winner!=0
	return winner==0 and reason in ["time_draw","stalemate","insufficient_material","seventy_five_moves","fivefold_repetition","claimed_draw","unknown_timeout"]

static func open(record:Dictionary)->Dictionary:
	# Never trust a saved board, notation, result string, or claimed winner.
	if not valid_header(record):return {}
	var log_:Array=record.moves
	var clocks:Array=record.times
	var limit:int=int(record.limit)
	var outcome:Dictionary=record.outcome
	var position=Chess.new();var san_log:Array[String]=[];var moves_log:Array[String]=[]
	for st in log_:
		if st is not String or position.insufficient() or position.halfmove>=150 or position.repetition()>=5:return {}
		var found:Dictionary={}
		for m in position.legal_moves():
			if position.uci(m)==st:found=m;break
		if found.is_empty():return {}
		san_log.append(position.san(found));position._apply(found,true);moves_log.append(st)
	var restored:=Outcome.restore(position,clocks,int(limit),{"outcome":outcome},3)
	if restored.is_empty() or restored.get("reason")!=outcome.get("reason") or restored.get("winner")!=outcome.get("winner"):return {}
	# A copied record is the sole source of result, time control and roles.
	var data:=make(str(record.id),int(record.revision),str(record.started_at),str(record.mode),moves_log,[float(clocks[0]),float(clocks[1])],int(limit),restored)
	return {"record":data,"position":position,"notation":san_log}

static func equivalent(a:Dictionary,b:Dictionary)->bool:
	# JSON from older builds may round float seconds at the last few digits.
	# Never mistake this sub-microsecond representation difference for a new result.
	var x:=a.duplicate(true);var y:=b.duplicate(true)
	var ta:Array=x.times;var tb:Array=y.times
	x.erase("times");y.erase("times")
	return x==y and absf(float(ta[0])-float(tb[0]))<0.0000001 and absf(float(ta[1])-float(tb[1]))<0.0000001

static func identity(record:Dictionary)->String:
	return "%s:%d"%[record.get("id",""),int(record.get("revision",0))]

static func role(mode:String,side_:int)->String:
	if mode=="mixed":return "Player" if side_==1 else "Mixed mode"
	if mode=="unknown":return "Player" if side_==1 else "Unknown role"
	return ("You" if side_==1 else "Offline AI") if mode=="ai" else ("Player 1" if side_==1 else "Player 2")

static func pgn(record:Dictionary)->String:
	# PGN export format: seven mandatory headers, optional TimeControl, SAN
	# from the validated replay, and a result marker matching the Result tag.
	var opened:=open(record)
	if opened.is_empty():return ""
	var data:Dictionary=opened.record
	var winner:int=int(data.outcome.winner)
	var result:="1-0" if winner==1 else "0-1" if winner==-1 else "*" if data.outcome.reason=="unknown_timeout" else "1/2-1/2"
	var date:="????.??.??" if data.started_at=="" else str(data.started_at).substr(0,10).replace("-",".")
	var control:="-" if data.limit==0 else "180+2" if data.limit==180 else str(data.limit)
	var headers:=[["Event","Royal Chess 3D"],["Site","?"],["Date",date],["Round","?"],["White","Ivory ("+role(data.mode,1)+")"],["Black","Bronze ("+role(data.mode,-1)+")"],["Result",result],["TimeControl",control]]
	var out:=""
	for tag in headers:
		out+='[%s "%s"]\n'%[tag[0],tag[1]]
	var tokens:=PackedStringArray()
	var san_log:Array=opened.notation
	for i in range(san_log.size()):
		if i%2==0:tokens.append("%d."%(i/2+1))
		tokens.append(san_log[i])
	tokens.append(result)
	var lines:=PackedStringArray();var line:=""
	for token in tokens:
		if not line.is_empty() and line.length()+1+token.length()>79:
			lines.append(line);line=""
		line+=("" if line.is_empty() else " ")+token
	if not line.is_empty():lines.append(line)
	return out+"\n"+"\n".join(lines)+"\n\n"
