extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:quit(1);return
	var inp=FileAccess.open(args[0],FileAccess.READ)
	var rows=JSON.parse_string(inp.get_as_text())
	var out:Array[Dictionary]=[]
	var counts:Dictionary={}
	var bad:=0
	for row in rows:
		var p=Chess.new()
		if not p.load_fen(row["fen"]) or p.in_check(-p.side):bad+=1;continue
		var valid:=true
		for m in row["moves"]:
			if not p.play_uci(m):valid=false;break
		if not valid:bad+=1;continue
		if row["theme"] in ["mateIn1","mateIn2"] and not p.status().contains("checkmate"):bad+=1;continue
		var k:String=row["theme"]
		if int(counts.get(k,0))>=120:continue
		out.append(row);counts[k]=int(counts.get(k,0))+1
	var f:=FileAccess.open("res://assets/puzzles.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"source":"https://database.lichess.org/","license":"CC0 1.0","retrieved":"2026-12-28","filter":"Popularity >=80, plays >=60, rating 700-2300, five themes, at most ten UCI moves; all solution moves replayed by Royal legal chess core","puzzles":out}))
	print("PUZZLE_VALIDATION ",out.size()," accepted ",counts," rejected ",bad)
	quit(0 if out.size()>=500 else 1)
