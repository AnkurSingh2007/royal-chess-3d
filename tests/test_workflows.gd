extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():
	call_deferred("workflows")
func workflows():
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	main.vs_ai=false
	main._new_match()
	main._click_square(Chess.parse_square("e2"));main._click_square(Chess.parse_square("e4"))
	assert(main.moves.size()==1 and main.game.board[Chess.parse_square("e4")]==Chess.P)
	var saved:String=main.game.fen()
	main._toggle_puzzles()
	assert(main.puzzle_mode and main.puzzle_pack.size()==600 and main.time_limit==0)
	var start:String=main.game.fen()
	var wrong:Dictionary={}
	for m in main.game.legal_moves():
		if main.game.uci(m)==main.puzzle.expected():continue
		var cp=main.game.duplicate_position()
		cp.play_uci(main.game.uci(m))
		if not cp.status().contains("checkmate"):wrong=m;break
	assert(not wrong.is_empty())
	main._submit_puzzle(wrong)
	assert(main.game.fen()==start and "Not the solution" in main.puzzle_message)
	var correct:Dictionary={}
	for m in main.game.legal_moves():
		if main.game.uci(m)==main.puzzle.expected():correct=m;break
	assert(not correct.is_empty())
	main._submit_puzzle(correct)
	assert(main.puzzle.solved and main.next_puzzle_button.visible)
	main._next_puzzle();assert(not main.puzzle.solved)
	main._leave_puzzle();assert(not main.puzzle_mode and main.game.fen()==saved and main.moves.size()==1)
	main._search("hint")
	var deadline:=Time.get_ticks_msec()+10000
	while main.thinking and Time.get_ticks_msec()<deadline:await process_frame
	assert(not main.thinking and "Hint" in main.status_hint)
	main._analysis()
	deadline=Time.get_ticks_msec()+10000
	while main.thinking and Time.get_ticks_msec()<deadline:await process_frame
	assert(not main.thinking and "Recommended move" in main.analysis_dialog.dialog_text)
	print("ROYAL_WORKFLOW_PASS match, puzzle wrong/correct/next/restore, async real local hint, analysis")
	quit()
