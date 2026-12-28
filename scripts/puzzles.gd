extends RefCounted
class_name RoyalPuzzle
const Chess=preload("res://scripts/chess.gd")
var position=Chess.new()
var row:Dictionary={}
var index:=1
var solved:=false
func start(data:Dictionary)->bool:
	if not data.has("fen") or not data.has("moves") or not data["moves"] is Array or data["moves"].size()<2:return false
	var next=Chess.new()
	if not next.load_fen(data["fen"]) or not next.play_uci(data["moves"][0]):return false
	position=next;row=data;index=1;solved=false
	return true
func expected()->String:
	return "" if solved or index>=row.get("moves",[]).size() else str(row["moves"][index])
func submit(move:Dictionary)->Dictionary:
	if solved:return {"state":"solved"}
	var legal:Dictionary={}
	for m in position.legal_moves():
		if position.uci(m)==position.uci(move):legal=m;break
	if legal.is_empty():return {"state":"illegal"}
	var chosen:String=position.uci(legal)
	# Lichess allows any mating move for mate-in-one exercises.
	if chosen!=expected():
		if row["theme"]=="mateIn1":
			var test=position.duplicate_position()
			if test.play_uci(chosen) and test.status().contains("checkmate"):
				position.play_uci(chosen);solved=true;return {"state":"solved","player":chosen}
		return {"state":"wrong"}
	if not position.play_uci(chosen):return {"state":"illegal"}
	index+=1
	if index>=row["moves"].size():solved=true;return {"state":"solved","player":chosen}
	var response:String=row["moves"][index]
	if not position.play_uci(response):return {"state":"error","player":chosen}
	index+=1
	if index>=row["moves"].size():solved=true
	return {"state":"solved" if solved else "correct","player":chosen,"reply":response}
