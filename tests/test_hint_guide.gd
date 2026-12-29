extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():call_deferred("run")
func run()->void:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	main.vs_ai=false;main.time_limit=0;main._new_match()
	main.stockfish_path="";main.ai_depth=1
	var before:String=main.game.fen()
	main._hint()
	assert(main.thinking and main.hint_button.disabled and main.status_label.text=="Finding a hint…")
	var deadline:=Time.get_ticks_msec()+10000
	while main.thinking and Time.get_ticks_msec()<deadline:await process_frame
	assert(not main.thinking and main.hint_squares.size()==2 and main.hint_guide.visible)
	assert(main.game.fen()==before and main.moves.is_empty())
	var squares:Array[int]=main.hint_squares.duplicate()
	var exact:String=main.game.uci(main.hint_move)
	assert(main.status_label.text.begins_with("Hint · ") and not main.history_label.visible)
	for size in [Vector2i(390,844),Vector2i(360,800)]:
		root.size=size;await process_frame
		for i in range(3):
			main._cycle_camera();await process_frame
			assert(main.hint_guide.visible and main.hint_squares==squares)
			assert(main.hint_guide.start_point.distance_to(main.camera.unproject_position(main._square_world(squares[0],0.18)))<1.0)
			assert(main.hint_guide.end_point.distance_to(main.camera.unproject_position(main._square_world(squares[1],0.18)))<1.0)
	main._hint()
	assert(not main.thinking and main.hint_squares==squares)
	main._click_square(squares[0])
	assert(main.hint_squares==squares and main.hint_guide.visible and "Tap " in main.status_label.text)
	main._click_square(squares[1])
	assert(main.moves==[exact] and main.hint_squares.is_empty() and not main.hint_guide.visible and main.history_label.visible)
	main._toggle_puzzles()
	var expected:String=main.puzzle.expected()
	var puzzle_before:String=main.game.fen()
	main._hint()
	assert(main.game.fen()==puzzle_before and main.game.uci(main.hint_move)==expected and main.hint_guide.visible)
	var source:int=main.hint_squares[0];var dest:int=main.hint_squares[1];var promotion:int=int(main.hint_move.get("promotion",0))
	main._click_square(source);assert(main.hint_guide.visible)
	main._click_square(dest)
	if promotion!=0:main._promote(promotion)
	assert(not main.hint_guide.visible and main.hint_squares.is_empty())
	main._next_puzzle();main._hint();assert(main.hint_guide.visible)
	main._leave_puzzle();assert(not main.hint_guide.visible)
	print("ROYAL_HINT_GUIDE_PASS asynchronous legal hint, 1/2 markers persist on selection, position unchanged, camera/resize, explicit move, puzzle solution and cleanup")
	quit()
