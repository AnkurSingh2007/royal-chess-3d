extends RefCounted
class_name RoyalPosition
## Portable offline legal-move engine. Squares: a1=0, h8=63.
const START := "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
const P := 1
const N := 2
const B := 3
const R := 4
const Q := 5
const K := 6
const WKS := 1
const WQS := 2
const BKS := 4
const BQS := 8
const N_OFF := [Vector2i(1,2),Vector2i(2,1),Vector2i(-1,2),Vector2i(-2,1),Vector2i(1,-2),Vector2i(2,-1),Vector2i(-1,-2),Vector2i(-2,-1)]
const ORTH := [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
const DIAG := [Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]
var board: PackedInt32Array = PackedInt32Array()
var side: int = 1
var rights: int = 15
var ep: int = -1
var halfmove: int = 0
var fullmove: int = 1
var recent: Array[String] = []
var history: Array[Dictionary] = []

func _init() -> void:
	board.resize(64)
	load_fen(START)

static func valid_xy(x:int,y:int)->bool:
	return x>=0 and x<8 and y>=0 and y<8
static func coord(s:int)->Vector2i:
	return Vector2i(s%8,s/8)
static func square(x:int,y:int)->int:
	return y*8+x
static func name_of(s:int)->String:
	return "-" if s<0 or s>=64 else char(97+s%8)+str(s/8+1)
static func parse_square(st:String)->int:
	if st.length()!=2:return -1
	var x:int=st.unicode_at(0)-97
	var y:int=st.unicode_at(1)-49
	return square(x,y) if valid_xy(x,y) else -1
static func sign_piece(v:int)->int:
	return 1 if v>0 else -1 if v<0 else 0
func duplicate_position():
	var other = get_script().new()
	other.board=board.duplicate()
	other.side=side
	other.rights=rights
	other.ep=ep
	other.halfmove=halfmove
	other.fullmove=fullmove
	other.recent=recent.duplicate()
	other.history.clear()
	return other

func load_fen(fen:String)->bool:
	var parts:=fen.strip_edges().split(" ",false)
	if parts.size()!=6:return false
	var rows:=parts[0].split("/")
	if rows.size()!=8:return false
	var next:=PackedInt32Array()
	next.resize(64)
	var kings:=[0,0]
	for i in range(8):
		var x:=0
		for c in rows[i]:
			if c.is_valid_int():
				var count:=int(c)
				if count<1 or count>8:return false
				x+=count
			else:
				var v: int=" pnbrqk".find(c.to_lower())
				if v<=0 or x>=8:return false
				var color:=1 if c==c.to_upper() else -1
				if v==P and (i==0 or i==7):return false
				next[square(x,7-i)]=v*color
				if v==K:kings[0 if color==1 else 1]+=1
				x+=1
			if x>8:return false
		if x!=8:return false
	if kings!=[1,1] or parts[1] not in ["w","b"]:return false
	var new_side:=1 if parts[1]=="w" else -1
	var new_rights:=0
	if parts[2]!="-":
		for c in parts[2]:
			var slot: int="KQkq".find(c)
			if slot<0 or new_rights&(1<<slot):return false
			new_rights|=1<<slot
	for bit in [WKS,WQS,BKS,BQS]:
		if new_rights&bit:
			var king_sq:=4 if bit<=2 else 60
			var rook_sq:=7 if bit==WKS else 0 if bit==WQS else 63 if bit==BKS else 56
			var expected:=1 if bit<=2 else -1
			if next[king_sq]!=K*expected or next[rook_sq]!=R*expected:return false
	var new_ep:=parse_square(parts[3])
	if parts[3]!="-":
		if new_ep<0 or next[new_ep]!=0:return false
		if new_ep/8!=(5 if new_side==1 else 2):return false
		if next[new_ep-8*new_side]!=-new_side*P:return false
	if not parts[4].is_valid_int() or not parts[5].is_valid_int():return false
	if int(parts[4])<0 or int(parts[5])<1:return false
	var wk:=next.find(K);var bk:=next.find(-K)
	var delta:=coord(wk)-coord(bk)
	if abs(delta.x)<=1 and abs(delta.y)<=1:return false
	board=next
	side=new_side
	rights=new_rights
	ep=new_ep
	halfmove=int(parts[4])
	fullmove=int(parts[5])
	history.clear()
	recent=[key()]
	return true

func fen_board()->String:
	var out:=PackedStringArray()
	for y in range(7,-1,-1):
		var row:=""
		var empty:=0
		for x in range(8):
			var v:=board[square(x,y)]
			if v==0:
				empty+=1
			else:
				if empty:row+=str(empty);empty=0
				var c: String=" pnbrqk"[abs(v)]
				row+=c.to_upper() if v>0 else c
		if empty:row+=str(empty)
		out.append(row)
	return "/".join(out)
func castling_string()->String:
	var st:=""
	for bit in range(4):
		if rights&(1<<bit):st+="KQkq"[bit]
	return "-" if st.is_empty() else st
func fen()->String:
	return "%s %s %s %s %d %d"%[fen_board(),"w" if side==1 else "b",castling_string(),name_of(ep),halfmove,fullmove]
func key()->String:
	# Only an actually legal en passant capture changes repetition identity.
	var effective:=-1
	if ep>=0:
		var target:=coord(ep)
		for dx in [-1,1]:
			if valid_xy(target.x+dx,target.y-side):
				var fr:=square(target.x+dx,target.y-side)
				if board[fr]==side*P:
					var undo:=_apply({"from":fr,"to":ep,"promotion":0,"ep":true},false)
					var legal:=not in_check(-side)
					_restore(undo)
					if legal:effective=ep;break
	return "%s %s %s %s"%[fen_board(),"w" if side==1 else "b",castling_string(),name_of(effective)]

func attacked(target:int,attacker:int)->bool:
	if target<0:return true
	var c:=coord(target)
	for dx in [-1,1]:
		if valid_xy(c.x+dx,c.y-attacker) and board[square(c.x+dx,c.y-attacker)]==attacker*P:return true
	for d:Vector2i in N_OFF:
		var t:=c+d
		if valid_xy(t.x,t.y) and board[square(t.x,t.y)]==attacker*N:return true
	for d:Vector2i in ORTH+DIAG:
		var t:=c+d
		var steps:=1
		while valid_xy(t.x,t.y):
			var v:=board[square(t.x,t.y)]
			if v!=0:
				if sign_piece(v)==attacker:
					if abs(v)==Q or (abs(v)==R and (d.x==0 or d.y==0)) or (abs(v)==B and d.x!=0 and d.y!=0) or (abs(v)==K and steps==1):return true
				break
			t+=d
			steps+=1
	return false
func in_check(color:int)->bool:
	return attacked(board.find(color*K),-color)
func _add(out:Array[Dictionary],fr:int,to:int,promo:int=0,extra:Dictionary={})->void:
	var m:={"from":fr,"to":to,"promotion":promo}
	m.merge(extra)
	out.append(m)
func _pawn_move(out:Array[Dictionary],fr:int,to:int,extra:Dictionary={})->void:
	if to/8==7 or to/8==0:
		for promo in [Q,R,B,N]:_add(out,fr,to,promo,extra)
	else:_add(out,fr,to,0,extra)
func pseudo_moves()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for fr in range(64):
		var piece:=board[fr]
		if sign_piece(piece)!=side:continue
		var c:=coord(fr)
		match abs(piece):
			P:
				var ny:=c.y+side
				if valid_xy(c.x,ny) and board[square(c.x,ny)]==0:
					_pawn_move(out,fr,square(c.x,ny))
					if c.y==(1 if side==1 else 6) and board[square(c.x,c.y+2*side)]==0:_add(out,fr,square(c.x,c.y+2*side))
				for dx in [-1,1]:
					if not valid_xy(c.x+dx,ny):continue
					var to:=square(c.x+dx,ny)
					var target:=board[to]
					if sign_piece(target)==-side and abs(target)!=K:_pawn_move(out,fr,to)
					elif to==ep and target==0 and board[to-8*side]==-side*P:_pawn_move(out,fr,to,{"ep":true})
			N,K:
				var dirs:Array=N_OFF if abs(piece)==N else ORTH+DIAG
				for d:Vector2i in dirs:
					var t:=c+d
					if not valid_xy(t.x,t.y):continue
					var to:=square(t.x,t.y)
					if sign_piece(board[to])!=side and abs(board[to])!=K:_add(out,fr,to)
				if abs(piece)==K and fr==(4 if side==1 else 60) and not in_check(side):
					var bits:=[WKS,WQS] if side==1 else [BKS,BQS]
					if rights&bits[0] and board[fr+1]==0 and board[fr+2]==0 and board[fr+3]==side*R and not attacked(fr+1,-side) and not attacked(fr+2,-side):_add(out,fr,fr+2,0,{"castle":true})
					if rights&bits[1] and board[fr-1]==0 and board[fr-2]==0 and board[fr-3]==0 and board[fr-4]==side*R and not attacked(fr-1,-side) and not attacked(fr-2,-side):_add(out,fr,fr-2,0,{"castle":true})
			B,R,Q:
				var dirs:Array=DIAG if abs(piece)==B else ORTH if abs(piece)==R else ORTH+DIAG
				for d:Vector2i in dirs:
					var t:=c+d
					while valid_xy(t.x,t.y):
						var to:=square(t.x,t.y)
						var target:=board[to]
						if sign_piece(target)==side:break
						if abs(target)!=K:_add(out,fr,to)
						if target!=0:break
						t+=d
	return out

func _apply(m:Dictionary,record:bool=false)->Dictionary:
	var fr:int=m["from"];var to:int=m["to"]
	var piece:=board[fr];var captured:=board[to]
	var undo:={"from":fr,"to":to,"piece":piece,"captured":captured,"rights":rights,"ep":ep,"half":halfmove,"full":fullmove,"side":side,"ep_capture":-1,"castle_from":-1,"castle_to":-1,"record":record}
	board[to]=piece if m.get("promotion",0)==0 else side*int(m["promotion"])
	board[fr]=0
	if m.get("ep",false):
		var victim:=to-8*side
		undo["ep_capture"]=victim
		board[victim]=0
	if m.get("castle",false):
		var rook_from:=fr+3 if to>fr else fr-4
		var rook_to:=fr+1 if to>fr else fr-1
		undo["castle_from"]=rook_from
		undo["castle_to"]=rook_to
		board[rook_to]=board[rook_from]
		board[rook_from]=0
	if abs(piece)==K:rights&=~(WKS|WQS) if side==1 else ~(BKS|BQS)
	for sq in [fr,to]:
		match sq:
			0:rights&=~WQS
			7:rights&=~WKS
			56:rights&=~BQS
			63:rights&=~BKS
	ep=-1
	if abs(piece)==P and abs(to-fr)==16:ep=(fr+to)/2
	halfmove=0 if abs(piece)==P or captured!=0 or m.get("ep",false) else halfmove+1
	if side==-1:fullmove+=1
	side=-side
	if record:
		history.append(undo)
		recent.append(key())
	return undo
func _restore(u:Dictionary)->void:
	side=u["side"];rights=u["rights"];ep=u["ep"];halfmove=u["half"];fullmove=u["full"]
	board[u["from"]]=u["piece"];board[u["to"]]=u["captured"]
	if u["ep_capture"]>=0:board[u["ep_capture"]]=-side*P
	if u["castle_from"]>=0:
		board[u["castle_from"]]=side*R
		board[u["castle_to"]]=0
	if u["record"]:recent.pop_back()
func legal_moves()->Array[Dictionary]:
	var out:Array[Dictionary]=[]
	for m in pseudo_moves():
		var u:=_apply(m)
		var safe:=not in_check(-side)
		_restore(u)
		if safe:out.append(m)
	return out
func play(fr:int,to:int,promotion:int=0)->bool:
	for m in legal_moves():
		if m["from"]==fr and m["to"]==to and m["promotion"]==promotion:
			_apply(m,true)
			return true
	return false
func undo()->bool:
	if history.is_empty():return false
	_restore(history.pop_back())
	return true
func uci(m:Dictionary)->String:
	return name_of(m["from"])+name_of(m["to"])+(" pnbrqk"[int(m["promotion"])] if m["promotion"] else "")
func play_uci(s:String)->bool:
	if s.length()<4 or s.length()>5:return false
	var pr:=0 if s.length()==4 else " pnbrqk".find(s[4].to_lower())
	if pr<0:return false
	return play(parse_square(s.substr(0,2)),parse_square(s.substr(2,2)),pr)
func insufficient()->bool:
	var minors:Array[int]=[]
	var bishop_colors:Array[int]=[]
	for i in range(64):
		var v:int=abs(board[i])
		if v in [P,R,Q]:return false
		if v in [B,N]:
			minors.append(v)
			if v==B:bishop_colors.append((i%8+i/8)%2)
	if minors.size()<2:return true
	if minors.all(func(v:int)->bool:return v==B):
		return bishop_colors.all(func(v:int)->bool:return v==bishop_colors[0])
	return false
func repetition()->int:
	return recent.count(key())
func claimable()->bool:
	return halfmove>=100 or repetition()>=3
func terminal_outcome()->Dictionary:
	var moves:=legal_moves()
	if moves.is_empty():
		if in_check(side):return {"reason":"checkmate","winner":-side}
		return {"reason":"stalemate","winner":0}
	if insufficient():return {"reason":"insufficient_material","winner":0}
	if halfmove>=150:return {"reason":"seventy_five_moves","winner":0}
	if repetition()>=5:return {"reason":"fivefold_repetition","winner":0}
	return {}
func status()->String:
	var result:=terminal_outcome()
	match result.get("reason",""):
		"checkmate":return ("White" if result["winner"]==1 else "Black")+" wins by checkmate"
		"stalemate":return "Draw · stalemate"
		"insufficient_material":return "Draw · insufficient material"
		"seventy_five_moves":return "Draw · 75-move rule"
		"fivefold_repetition":return "Draw · fivefold repetition"
		_:return "Check" if in_check(side) else "Playing"
func perft(depth:int)->int:
	if depth==0:return 1
	var count:=0
	for m in legal_moves():
		var u:=_apply(m)
		count+=perft(depth-1)
		_restore(u)
	return count

func san(m:Dictionary)->String:
	var fr:int=m["from"];var to:int=m["to"];var piece:int=abs(board[fr])
	var result:=""
	if m.get("castle",false):result="O-O" if to>fr else "O-O-O"
	else:
		var capture:bool=board[to]!=0 or m.get("ep",false)
		if piece==P:
			if capture:result=char(97+fr%8)
		else:
			result=" PNBRQK"[piece]
			var ambiguous:Array[Dictionary]=[]
			for other in legal_moves():
				if other["from"]!=fr and other["to"]==to and abs(board[other["from"]])==piece:ambiguous.append(other)
			if not ambiguous.is_empty():
				var same_file:=ambiguous.any(func(v:Dictionary)->bool:return int(v["from"])%8==fr%8)
				var same_rank:=ambiguous.any(func(v:Dictionary)->bool:return int(v["from"])/8==fr/8)
				if not same_file:result+=char(97+fr%8)
				elif not same_rank:result+=str(fr/8+1)
				else:result+=name_of(fr)
		if capture:result+="x"
		result+=name_of(to)
		if m["promotion"]:result+="="+" PNBRQK"[m["promotion"]]
	var u:=_apply(m)
	if in_check(side):result+="#" if legal_moves().is_empty() else "+"
	_restore(u)
	return result

func could_mate(color:int)->bool:
	# Obvious FIDE dead material cases; rare constructed dead positions remain QA scope.
	var own:Array[int]=[]
	var enemy:Array[int]=[]
	var bishops:Array[int]=[]
	for i in range(64):
		var v:=board[i]
		if abs(v)<=0 or abs(v)==K:continue
		if sign_piece(v)==color:
			own.append(abs(v))
			if abs(v)==B:bishops.append((i%8+i/8)%2)
		else:enemy.append(abs(v))
	if own.is_empty():return false
	if not enemy.is_empty():return true
	if own.size()==1 and own[0] in [B,N]:return false
	if own.all(func(x:int)->bool:return x==B) and bishops.all(func(x:int)->bool:return x==bishops[0]):return false
	return true
