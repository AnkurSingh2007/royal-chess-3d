extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():call_deferred("run")
func run()->void:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	assert(FileAccess.file_exists("res://assets/privacy_notice.txt"))
	assert("system clipboard" in main.privacy_text.text and "Clear storage" in main.privacy_text.text)
	main._toggle_settings()
	var button:Button=null
	for node in main.settings_panel.find_children("*","Button",true,false):
		if node.text=="Privacy & local data":button=node;break
	assert(button!=null)
	for size in [Vector2i(390,844),Vector2i(360,800)]:
		root.size=size;await process_frame
		button.pressed.emit();await process_frame
		assert(main.privacy_dialog.visible and main.privacy_dialog.size==main.ui.size)
		assert(main.privacy_body.get_global_rect().end.x<=main.ui.size.x and main.privacy_body.get_global_rect().end.y<=main.ui.size.y)
		assert(main.privacy_close.get_global_rect().end.y<=main.privacy_body.get_global_rect().end.y)
		assert(main.privacy_scroll.get_v_scroll_bar().max_value>main.privacy_scroll.get_v_scroll_bar().page)
		main.privacy_close.pressed.emit();assert(not main.privacy_dialog.visible)
	assert(main.at_home and not main.match_started)
	main.vs_ai=false;main.time_limit=0;main._new_match()
	var before:String=main.game.fen()
	main._show_privacy()
	var e:=InputEventScreenTouch.new();e.index=0;e.pressed=true;e.position=main.camera.unproject_position(main._square_world(Chess.parse_square("e2")));main._input(e)
	assert(main.selected==-1 and main.game.fen()==before)
	var key:=InputEventKey.new();key.pressed=true;key.keycode=KEY_ESCAPE;main._unhandled_key_input(key)
	assert(not main.privacy_dialog.visible and main.game.fen()==before)
	print("ROYAL_PRIVACY_UI_PASS offline notice, Settings access, scroll, safe portrait bounds, board input blocked, Escape closes only notice")
	quit()
