extends SceneTree
const Chess=preload("res://scripts/chess.gd")
const SAVE="user://royal_match_v1.json"
const PREFS="user://royal_preferences.cfg"
func _initialize():call_deferred("run")
func scene()->Node:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	return main
func write_save(data:Dictionary)->void:
	var f:=FileAccess.open(SAVE,FileAccess.WRITE);f.store_string(JSON.stringify(data));f.close()
func remove_file(path:String)->void:
	if FileAccess.file_exists(path):DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
func run()->void:
	# Run in isolated user data (see README). Never remove a user's live save.
	var data_dir:=OS.get_environment("XDG_DATA_HOME")
	assert(OS.get_cmdline_user_args().has("--isolated-home-test") and ("test-home-data" in data_dir or "royal-home-test-data" in data_dir))
	remove_file(SAVE);remove_file(PREFS)
	var main=await scene()
	assert(main.at_home and not main.match_started and not main.home.resume_button.visible)
	main._process(25.0);assert(main.times==[600.0,600.0] and not FileAccess.file_exists(SAVE))
	# A legacy empty autosave is not a Continue state.
	main.free();write_save({"version":1,"moves":[],"times":[590,600],"limit":600,"vs_ai":true})
	main=await scene();assert(main.at_home and not main.match_started and not main.home.resume_button.visible)
	# Play local explicitly, start with untouched timers.
	main._request_new_match(false)
	assert(not main.at_home and main.match_started and not main.vs_ai and main.times==[600.0,600.0])
	var anchor:int=main.last_tick_ms
	main._settle_clock(anchor+2500);assert(is_equal_approx(main.times[0],597.5))
	var from:int=Chess.parse_square("e2");var to:int=Chess.parse_square("e4")
	main.last_tick_ms=Time.get_ticks_msec()
	main._click_square(from);main._click_square(to)
	assert(main.game.board[to]==Chess.P and main.game.side==-1)
	main._go_home()
	assert(main.at_home and main.home.resume_button.visible)
	var before:Array=main.times.duplicate()
	main._settle_clock(Time.get_ticks_msec()+100000);assert(main.times==before)
	main._quality_chosen(0);main._motion_chosen(true);main._effects_chosen(false);main._haptics_chosen(false)
	assert(FileAccess.file_exists(SAVE) and FileAccess.file_exists(PREFS))
	main.free();main=await scene()
	assert(main.at_home and main.match_started and main.game.board[to]==Chess.P and main.game.side==-1 and not main.vs_ai)
	assert(main.graphics_quality==0 and not main.sun.shadow_enabled and main.quality_selector.selected==0 and main.reduced_motion and main.motion_toggle.button_pressed)
	assert(not main.effects_enabled and not main.effects_toggle.button_pressed and not main.haptics_enabled and not main.haptics_toggle.button_pressed)
	assert(is_equal_approx(main.times[0],before[0]) and is_equal_approx(main.times[1],before[1]))
	main._continue_match();assert(not main.at_home)
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	before=main.times.duplicate();main._settle_clock(Time.get_ticks_msec()+100000);assert(main.times==before)
	main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	assert(not main.suspended)
	main._go_home();main._toggle_puzzles();assert(main.puzzle_mode and not main.at_home)
	main._go_home();assert(main.at_home and not main.puzzle_mode and main.game.board[to]==Chess.P)
	# Invalid move history does not manufacture a saved match.
	main.free();write_save({"version":2,"started":true,"moves":["z9z8"],"times":[600,600],"limit":600})
	main=await scene();assert(main.at_home and not main.match_started)
	# A valid legacy position migrates while retaining actual clocks and mode.
	main.free();write_save({"version":1,"moves":["e2e4"],"times":[555,599],"limit":600,"vs_ai":false})
	main=await scene();assert(main.match_started and main.game.board[to]==Chess.P and main.times==[555.0,599.0] and not main.vs_ai)
	main._continue_match();main._go_home()
	var read:=FileAccess.open(SAVE,FileAccess.READ);var stored=JSON.parse_string(read.get_as_text());read.close()
	assert(stored.version==4 and stored.started==true and stored.moves==["e2e4"])
	# A started game with zero moves remains explicitly resumable.
	main._request_new_match(false);assert(main.new_match_dialog.visible and main.game.board[to]==Chess.P)
	main.new_match_dialog.hide();main._start_requested_match();main._go_home()
	main.free();main=await scene();assert(main.match_started and main.moves.is_empty() and main.home.resume_button.visible)
	# A worker started on the prior screen must never commit while Home is shown.
	main.vs_ai=true
	main._continue_match();main._click_square(from);main._click_square(to)
	assert(main.thinking and main.moves==["e2e4"])
	main._go_home()
	var deadline:=Time.get_ticks_msec()+10000
	while main.thinking and Time.get_ticks_msec()<deadline:await process_frame
	assert(main.at_home and not main.thinking and main.moves==["e2e4"])
	main._continue_match()
	deadline=Time.get_ticks_msec()+10000
	while main.thinking and Time.get_ticks_msec()<deadline:await process_frame
	assert(not main.thinking and main.moves.size()==2 and main.game.side==1)
	# An ended match gets a truthful View last match label on Home.
	main._set_match_outcome({"reason":"timeout","winner":1});main._go_home()
	assert(main.home.resume_button.text=="View last match")
	main.free();remove_file(SAVE);remove_file(PREFS)
	print("ROYAL_HOME_PASS fresh home/no autosave, explicit start, monotonic hitch, pause/resume, preferences, save reload, legacy migration, invalid save, puzzles")
	quit()
