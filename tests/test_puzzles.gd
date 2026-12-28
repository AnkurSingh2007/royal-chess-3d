extends SceneTree
const Puzzle=preload("res://scripts/puzzles.gd")
func _initialize():
	var data=JSON.parse_string(FileAccess.get_file_as_string("res://assets/puzzles.json"))
	var count:=0
	var wrong:=0
	for row in data.puzzles:
		var puzzle=Puzzle.new()
		assert(puzzle.start(row))
		var start=puzzle.position.fen()
		for m in puzzle.position.legal_moves():
			if puzzle.position.uci(m)!=puzzle.expected():
				var r=puzzle.submit(m)
				if r.state=="wrong":assert(puzzle.position.fen()==start);wrong+=1;break
				if r.state=="solved":assert(puzzle.start(row));break
		while not puzzle.solved:
			var legal={}
			for m in puzzle.position.legal_moves():
				if puzzle.position.uci(m)==puzzle.expected():legal=m;break
			assert(not legal.is_empty())
			var r=puzzle.submit(legal);assert(r.state in ["correct","solved"])
		count+=1
	assert(count==600)
	print("ROYAL_PUZZLE_PASS ",count," complete solution lines; ",wrong," wrong-move no mutation tests")
	quit()
