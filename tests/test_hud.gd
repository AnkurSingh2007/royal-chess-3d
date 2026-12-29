extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():call_deferred("run")
func run():
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	assert(main.court_objects_before>200 and main.court_objects_after<main.court_objects_before/2)
	print("STATIC_COURT_OBJECTS ",main.court_objects_before," -> ",main.court_objects_after)
	var rendered_instances:=0
	for child in main.get_children():
		if child is MeshInstance3D:rendered_instances+=1
		elif child is MultiMeshInstance3D:rendered_instances+=child.multimesh.instance_count
	# All original court shapes, plus the already-batched 117 paving tiles and 64 squares.
	assert(rendered_instances==main.court_objects_before+181)
	main.vs_ai=false;main._new_match()
	assert(main.ivory_role.text=="IVORY  ·  Player 1" and main.bronze_role.text=="BRONZE  ·  Player 2")
	assert(main.ivory_state.text.begins_with("TO MOVE") and main.bronze_state.text.begins_with("WAITING"))
	assert(main.bronze_card.get_global_rect().end.y<640 and main.ivory_card.position.y>640)
	assert(main.ivory_card.get_global_rect().end.y<=main.bottom_panel.position.y)
	assert(main.bottom_panel.get_global_rect().end.y<=main.ui.size.y)
	for st in ["f2f3","e7e5","g2g4"]:
		main._click_square(Chess.parse_square(st.substr(0,2)));main._click_square(Chess.parse_square(st.substr(2,2)))
	assert(main.bronze_state.text.begins_with("TO MOVE") and main.ivory_state.text.begins_with("WAITING"))
	assert(main.marker_layer.get_child_count()==2 and "g4" in main.history_label.text)
	main._click_square(Chess.parse_square("d8"));main._click_square(Chess.parse_square("h4"))
	assert(main.game_result=="Bronze wins by checkmate" and main.result_panel.visible and not main.bottom_panel.visible)
	assert("BRONZE VICTORY" in main.result_heading.text and main.marker_layer.get_child_count()==3)
	assert(main.result_panel.get_global_rect().end.y<=main.ui.size.y)
	main.result_takeback.pressed.emit()
	assert(main.match_outcome.is_empty() and main.bottom_panel.visible and not main.result_panel.visible)
	main._redo()
	assert(main.match_outcome.get("reason")=="checkmate" and main.result_panel.visible)
	main.result_review.pressed.emit()
	assert(main.reviewing and main.review_panel.visible and not main.result_panel.visible and "FINAL CLOCK" in main.match_eyebrow.text)
	main.review_first.pressed.emit()
	assert(main.review_position.fen()==Chess.START and main.review_ply==0)
	main._go_home();main._request_new_match(true)
	assert(main.new_match_dialog.visible);main.new_match_dialog.hide();main._start_requested_match()
	assert(main.ivory_role.text=="IVORY  ·  You" and main.bronze_role.text=="BRONZE  ·  Offline AI")
	main.vs_ai=false;main._new_match()
	assert(main.game.load_fen("4k3/8/8/8/8/8/p7/4K3 b - - 0 1"));main._rebuild_pieces()
	main._click_square(Chess.parse_square("a2"));main._click_square(Chess.parse_square("a1"))
	assert(main.promo_panel.visible and main.promo_buttons[Chess.Q].text=="Queen" and main.promo_buttons[Chess.Q].icon==main.piece_symbol_textures[-Chess.Q])
	main.promo_buttons[Chess.N].pressed.emit()
	assert(main.game.board[Chess.parse_square("a1")]==-Chess.N and not main.promo_panel.visible)
	main.free()
	print("ROYAL_HUD_PASS player identities, active turn, board context rings, real checkmate result, explicit takeback, review, rematch, bounds")
	quit()
