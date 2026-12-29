extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():call_deferred("run")
func run()->void:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	main.vs_ai=false;main.time_limit=0;main._new_match()
	for extent in [Vector2i(390,844),Vector2i(360,800),Vector2i(360,640),Vector2i(414,920)]:
		root.size=extent
		await process_frame
		await process_frame
		var screen:=Rect2(Vector2.ZERO,main.ui.size)
		assert(screen.encloses(main.match_header.get_global_rect()))
		assert(screen.encloses(main.bottom_panel.get_global_rect()))
		assert(main.bottom_panel.size.y<=150)
		assert(main.bronze_card.position.y<150)
		assert(main.ivory_card.position.y-main.bronze_card.get_global_rect().end.y>=700)
		for b in [main.menu_button,main.undo_button,main.hint_button,main.analysis_button,main.camera_button]:
			assert(b.get_theme_stylebox("normal").corner_radius_top_left>=22)
			assert(b.size.y>=68)
		main._toggle_settings();main._settings_tab(0)
		await process_frame
		assert(main.settings_overlay.visible and screen.encloses(main.settings_panel.get_global_rect()))
		var before:String=main.game.fen()
		var touch:=InputEventScreenTouch.new();touch.pressed=true;touch.position=main.camera.unproject_position(main._square_world(Chess.parse_square("e2")));main._input(touch)
		assert(main.selected==-1 and main.game.fen()==before)
		var key:=InputEventKey.new();key.pressed=true;key.keycode=KEY_U;main._unhandled_key_input(key)
		assert(main.game.fen()==before)
		main._settings_tab(1);await process_frame;await process_frame;await process_frame
		assert(screen.encloses(main.settings_panel.get_global_rect()))
		assert(screen.encloses(main.settings_done.get_global_rect()))
		assert(main.settings_panel.get_global_rect().encloses(main.settings_done.get_global_rect()))
		assert(main.quality_selector.is_visible_in_tree() and not main.difficulty_selector.is_visible_in_tree())
		main._settings_tab(2);await process_frame
		main._show_help();await process_frame
		assert(main.help_dialog.visible and not main.settings_overlay.visible)
		var dialog=main.help_dialog
		assert(screen.encloses(dialog.panel.get_global_rect()))
		assert(dialog.body_text.get_theme_font_size("font_size")>=30)
		assert(dialog.body_text.autowrap_mode!=TextServer.AUTOWRAP_OFF)
		assert(dialog.panel.get_global_rect().encloses(dialog.primary.get_global_rect()))
		main._input(touch);assert(main.selected==-1 and main.game.fen()==before)
		dialog.primary.pressed.emit();assert(main.settings_overlay.visible and not dialog.visible)
		main._set_settings_visible(false)
		main.analysis_dialog.dialog_text="Engine: Local alpha-beta\nRecommended move: e4\n"+"Explanation and evaluation. ".repeat(60)
		main.analysis_dialog.popup_centered()
		await process_frame
		await process_frame
		assert(screen.encloses(main.analysis_dialog.panel.get_global_rect()))
		assert(main.analysis_dialog.body_scroll.get_v_scroll_bar().max_value>main.analysis_dialog.body_scroll.get_v_scroll_bar().page)
		assert(main.analysis_dialog.panel.get_global_rect().encloses(main.analysis_dialog.primary.get_global_rect()))
		main.analysis_dialog.dismiss()
	main.time_limit=600;main._new_match();main._set_settings_visible(true)
	main.times[0]=0.01;main.last_tick_ms=Time.get_ticks_msec()-200
	main._settle_clock()
	assert(main.game_result!="" and main.settings_overlay.visible)
	main._set_settings_visible(false);assert(main.result_panel.visible)
	print("ROYAL_MOBILE_UI_PASS compact HUD, rounded touch controls, safe scrollable settings and analysis, modal input isolation")
	quit()
