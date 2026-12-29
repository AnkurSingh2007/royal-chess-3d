extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():call_deferred("run")
func run()->void:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	main._toggle_settings();main._settings_tab(2)
	var button:Button=null
	for node in main.settings_panel.find_children("*","Button",true,false):
		if node.text=="Engine licenses":button=node;break
	assert(button!=null)
	for size in [Vector2i(390,844),Vector2i(360,800)]:
		root.size=size;await process_frame
		# The full-height modal keeps Done pinned and uses a scroll container
		# for enlarged, touch-sized controls. Verify each safety control can
		# scroll into view, rather than requiring all rows to be squeezed in.
		assert(main.settings_overlay.visible)
		assert(main.settings_sections[2].visible and main.selected_settings_tab==2)
		for node in main.settings_panel.find_children("*","Button",true,false):
			if node.text in ["Privacy & local data","Engine licenses"]:
				main.settings_scroll.ensure_control_visible(node);await process_frame
				var viewport:Rect2=main.settings_scroll.get_global_rect()
				assert(node.get_global_rect().position.y>=viewport.position.y-2 and node.get_global_rect().end.y<=viewport.end.y+2)
			if node.text=="Done":assert(node.get_global_rect().end.y<=main.settings_panel.get_global_rect().end.y)
		button.pressed.emit();await process_frame
		assert(main.privacy_dialog.visible and main.trust_heading.text=="Open source licenses")
		assert(main.license_selector.visible and main.license_selector.item_count==4)
		assert("RoyalChess3D-Stockfish19-corresponding-source.zip" in main.privacy_text.text)
		assert("https://database.lichess.org/" in main.privacy_text.text)
		var files=["res://assets/Godot-LICENSE.txt","res://assets/Godot-COPYRIGHT.txt","res://assets/Stockfish-COPYING.txt"]
		for i in range(files.size()):
			main.license_selector.select(i+1);main.license_selector.item_selected.emit(i+1)
			await process_frame
			var content:=FileAccess.get_file_as_string(files[i])
			assert(content.length()>1000 and main.privacy_text.text==content)
			assert(main.privacy_scroll.get_v_scroll_bar().max_value>main.privacy_scroll.get_v_scroll_bar().page)
			assert(main.privacy_close.get_global_rect().end.y<=main.privacy_body.get_global_rect().end.y)
			assert(main.privacy_body.get_global_rect().end.x<=main.ui.size.x)
			assert(main.privacy_body.get_global_rect().end.y<=main.ui.size.y)
		main.privacy_close.pressed.emit();assert(not main.privacy_dialog.visible)
		main._show_privacy();await process_frame
		assert(not main.license_selector.visible and main.trust_heading.text=="Privacy & local data")
		assert(main.privacy_text.text==FileAccess.get_file_as_string("res://assets/privacy_notice.txt"))
		main._close_privacy()
	main.vs_ai=false;main.time_limit=0;main._new_match()
	var before:String=main.game.fen()
	main._show_credits();await process_frame
	var touch:=InputEventScreenTouch.new();touch.pressed=true;touch.position=main.camera.unproject_position(main._square_world(Chess.parse_square("e2")));main._input(touch)
	assert(main.selected==-1 and main.game.fen()==before)
	var key:=InputEventKey.new();key.pressed=true;key.keycode=KEY_ESCAPE;main._unhandled_key_input(key)
	assert(not main.privacy_dialog.visible and main.game.fen()==before)
	print("ROYAL_LICENSE_UI_PASS exact offline licenses, source link, portrait scrolling, privacy isolation and modal interaction")
	quit()
