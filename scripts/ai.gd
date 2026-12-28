extends RefCounted
class_name RoyalAI
## Small transparent local alpha-beta opponent for the prototype (not Stockfish).
const Chess=preload("res://scripts/chess.gd")
const VALUES:=[0,100,320,330,500,900,20000]
static func evaluate(p:RoyalPosition)->int:
	var result:=0
	for i in range(64):
		var v:=p.board[i]
		if v==0:continue
		var c:=Chess.coord(i)
		var central:int=roundi(14.0-(absf(c.x-3.5)+absf(c.y-3.5))*2.0)
		var value:int=VALUES[abs(v)]
		if abs(v) in [Chess.N,Chess.B]:value+=central*2
		if abs(v)==Chess.P:value+=(c.y if v>0 else 7-c.y)*6+central
		result+=Chess.sign_piece(v)*value
	return result*p.side
static func choose(p:RoyalPosition,depth:int=2)->Dictionary:
	var moves:=p.legal_moves()
	if moves.is_empty():return {}
	_order(p,moves)
	var best:=-1000000
	var selected:Dictionary=moves[0]
	for m in moves:
		var undo=p._apply(m)
		var value:=-_search(p,depth-1,-1000000,-best,1)
		p._restore(undo)
		if value>best:
			best=value;selected=m
	return {"move":selected,"score":best,"depth":depth}
static func _order(p:RoyalPosition,moves:Array[Dictionary])->void:
	moves.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
		return _priority(p,a)>_priority(p,b))
static func _priority(p:RoyalPosition,m:Dictionary)->int:
	return VALUES[abs(p.board[m["to"]])]*10-VALUES[abs(p.board[m["from"]])]+VALUES[int(m.get("promotion",0))]*8
static func _search(p:RoyalPosition,depth:int,alpha:int,beta:int,ply:int)->int:
	var moves:=p.legal_moves()
	if moves.is_empty():return -900000+ply if p.in_check(p.side) else 0
	if p.insufficient():return 0
	if depth<=0:return evaluate(p)
	_order(p,moves)
	for m in moves:
		var u=p._apply(m)
		var value:=-_search(p,depth-1,-beta,-alpha,ply+1)
		p._restore(u)
		alpha=maxi(alpha,value)
		if alpha>=beta:break
	return alpha
