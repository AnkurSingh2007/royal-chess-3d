extends SceneTree
const Chess=preload("res://scripts/chess.gd")
const FX=preload("res://scripts/royal_move_fx.gd")
func _initialize():call_deferred("run")
func run()->void:
	var a:=Vector3(1,0.142,1)
	var b:=Vector3(3,0.142,2)
	assert(FX.motion_point(a,b,0,0.5).is_equal_approx(a))
	assert(FX.motion_point(a,b,1,0.5).is_equal_approx(b))
	assert(FX.motion_point(a,b,0.5,0.5).is_equal_approx((a+b)*0.5+Vector3.UP*0.5))
	assert(FX.move_duration(1,false)>=0.24 and FX.move_duration(8,true)<=0.43)
	assert(FX.feedback_duration(true,false,false)>FX.feedback_duration(false,false,false))
	assert(FX.feedback_duration(false,false,true)>FX.feedback_duration(true,false,false))
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	main.vs_ai=false;main.time_limit=0;main._new_match()
	assert(main.effects_toggle.button_pressed and main.haptics_toggle.button_pressed)
	main._effects_chosen(false);main._haptics_chosen(false)
	assert(not main.effects_enabled and not main.haptics_enabled)
	main._effects_chosen(true);main._haptics_chosen(true)
	# Explicit FX tree checks in headless mode (normal headless matches snap).
	var fx:RoyalMoveEffects=main.move_effects
	var ghost:=Node3D.new();main.piece_layer.add_child(ghost)
	fx.play(Vector3(0,0.142,0),true,1,ghost,0.2)
	assert(fx.get_child_count()==1 and ghost.get_parent()==fx.effect_group)
	assert(fx.effect_group.get_child_count()==9)
	fx.clear();assert(fx.get_child_count()==0 and not is_instance_valid(ghost))
	fx.play(Vector3(0,0.142,0),true,0)
	assert(fx.effect_group.get_child_count()==2)
	await create_timer(0.6).timeout
	await process_frame
	assert(fx.get_child_count()==0)
	# A capture and en passant reconcile actual board nodes exactly, with no
	# FX ghosts after headless/reduced-motion, undo and redo.
	for uci in ["e2e4","d7d5","e4d5"]:
		for m in main.game.legal_moves():
			if main.game.uci(m)==uci:assert(main._commit(m));break
	assert(main.board_nodes.size()==31 and main.game.board[Chess.parse_square("d5")]==Chess.P)
	assert(main.status_label.text=="Captured Pawn")
	main._undo();assert(main.board_nodes.size()==32 and fx.get_child_count()==0)
	main._redo();assert(main.board_nodes.size()==31 and fx.get_child_count()==0)
	main._new_match()
	for uci in ["e2e4","a7a6","e4e5","d7d5","e5d6"]:
		for m in main.game.legal_moves():
			if main.game.uci(m)==uci:assert(main._commit(m));break
	assert(main.game.board[Chess.parse_square("d5")]==0 and not main.board_nodes.has(Chess.parse_square("d5")))
	assert(main.board_nodes.size()==31 and main.game.board[Chess.parse_square("d6")]==Chess.P)
	main._motion_chosen(true);assert(not main._can_animate() and fx.get_child_count()==0)
	# Underpromotion guidance remains specific before and after source
	# selection, including the explicit promotion chooser.
	main._new_match();assert(main.game.load_fen("8/k1P5/2K5/8/8/8/8/8 w - - 0 1"));main._rebuild_pieces()
	var before:String=main.game.fen()
	for m in main.game.legal_moves():
		if main.game.uci(m)=="c7c8r":main._show_hint_move(m);break
	assert("Rook" in main.status_label.text)
	main._click_square(Chess.parse_square("c7"));assert("Rook" in main.status_label.text)
	main._click_square(Chess.parse_square("c8"))
	assert("Rook" in main.promo_label.text and main.game.fen()==before)
	main._promote(Chess.R)
	assert(main.game.board[Chess.parse_square("c8")]==Chess.R and not main.hint_guide.visible)
	print("ROYAL_MOVE_EFFECTS_PASS bounded animated paths, optional FX and haptic settings, cleanup, capture/EP, underpromotion cue and unchanged legal state")
	quit()
