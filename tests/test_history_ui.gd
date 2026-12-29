extends SceneTree
const Chess=preload("res://scripts/chess.gd")
const Record=preload("res://scripts/match_record.gd")
const Archive=preload("res://scripts/match_archive.gd")
const SAVE="user://royal_match_v1.json"
func _initialize():call_deferred("run")
func scene()->Node:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	return main
func write(path:String,text_:String)->void:
	var f:=FileAccess.open(path,FileAccess.WRITE);assert(f);f.store_string(text_);f.close()
func remove(path:String)->void:
	assert(DirAccess.remove_absolute(ProjectSettings.globalize_path(path))==OK)
func mate(main:Node)->void:
	for st in ["f2f3","e7e5","g2g4","d8h4"]:
		main._click_square(Chess.parse_square(st.substr(0,2)));main._click_square(Chess.parse_square(st.substr(2,2)))
	assert(main.match_outcome=={"reason":"checkmate","winner":-1})
func run()->void:
	assert(OS.get_cmdline_user_args().has("--isolated-history-test") and "royal-history-test-data" in OS.get_environment("XDG_DATA_HOME"))
	var main=await scene()
	main.home.history.emit()
	assert(main.history_screen.visible and not main.home.visible and "0 / 200" in main.history_status.text)
	main._close_history()
	main._request_new_match(false);mate(main)
	assert(main.archive_error=="" and main.save_error=="" and not main.result_warning.visible)
	await process_frame
	assert(main.result_review.size.y>=82 and main.result_home.size.y>=82)
	assert(main.result_home.get_global_rect().end.x<=main.result_panel.get_global_rect().end.x and main.result_panel.get_global_rect().end.y<=main.ui.size.y)
	var original:Dictionary=main._current_record()
	main._go_home();main._new_match();mate(main)
	var latest:Dictionary=main._current_record()
	main._go_home();main._new_match();main._go_home()
	var active_id:String=main.match_id
	var saved:=FileAccess.get_file_as_bytes(SAVE)
	main.home.history.emit()
	assert("2 / 200" in main.history_status.text and main.history_rows.get_child_count()==2)
	var first:Button=main.history_rows.get_child(0).get_child(0).get_child(3)
	first.pressed.emit()
	assert(main.reviewing and main.review_record.id==latest.id and not main.history_screen.visible)
	main._show_review_pgn();assert(main.pgn_dialog.visible and main.pgn_text.text==Record.pgn(latest))
	await process_frame
	assert(main.pgn_dialog.size==main.ui.size and main.pgn_body.position.x>=0 and main.pgn_body.position.y>=0)
	assert(main.pgn_body.get_global_rect().end.x<=main.ui.size.x and main.pgn_body.get_global_rect().end.y<=main.ui.size.y)
	assert(main.pgn_text.editable==false and main.pgn_text.get_theme_color("font_readonly_color")==Color("#f4e5c8"))
	main._copy_pgn();assert(main.pgn_text.text==Record.pgn(latest));main.pgn_dialog.hide()
	main._go_home();assert(main.match_id==active_id and FileAccess.get_file_as_bytes(SAVE)==saved and main.home.visible)
	# A full archive must not advertise successful persistence or replace the sole result without confirmation.
	var capped:Array=[]
	for i in range(Archive.MAX_RECORDS):
		var row:=original.duplicate(true);row.id="%032x"%(i+1);capped.append(row)
	write(Archive.PATH,JSON.stringify({"version":1,"records":capped}))
	var capped_bytes:=FileAccess.get_file_as_bytes(Archive.PATH)
	main._continue_match();mate(main)
	assert("full" in main.archive_error and "Not in History" in main.result_warning.text and main.result_warning.visible and main.save_error=="")
	saved=FileAccess.get_file_as_bytes(SAVE)
	main._request_same_mode()
	assert(main.new_match_dialog.visible and main.new_match_dialog.ok_button_text=="Replace anyway" and main.new_match_export.visible)
	assert(main.match_id==active_id and FileAccess.get_file_as_bytes(SAVE)==saved)
	main.new_match_dialog.custom_action.emit("export")
	assert(not main.new_match_dialog.visible and main.pgn_dialog.visible and "Qh4#" in main.pgn_text.text)
	main.pgn_dialog.hide();main._undo()
	assert(main.discard_dialog.visible and not main.match_outcome.is_empty())
	main.discard_dialog.hide();main._go_home()
	assert("Not in History" in main.home.persistence_label.text)
	main._continue_match();assert(main.reviewing and main.review_record.id==active_id)
	main._show_review_pgn();assert("Qh4#" in main.pgn_text.text);main.pgn_dialog.hide();main._go_home()
	assert(FileAccess.get_file_as_bytes(Archive.PATH)==capped_bytes and FileAccess.get_file_as_bytes(SAVE)==saved)
	# Cold-start recovery from valid active save even when History is full.
	main.free();main=await scene();assert(main.match_id==active_id and "full" in main.archive_error)
	main._request_new_match(false);assert(main.new_match_dialog.visible and main.new_match_dialog.ok_button_text=="Replace anyway")
	main.new_match_dialog.hide();main._start_requested_match()
	assert(main.match_id!=active_id and main.match_outcome.is_empty() and FileAccess.get_file_as_bytes(Archive.PATH)==capped_bytes)
	# If a timed match ends while the ordinary replacement prompt is open,
	# its old "Start new" confirmation must not discard an unarchived result.
	main._request_new_match(false)
	assert(main.new_match_dialog.ok_button_text=="Start new")
	main.times=[0.01,600.0];main._settle_clock(main.last_tick_ms+100)
	var timed_id:String=main.match_id
	assert(not main.match_outcome.is_empty() and "full" in main.archive_error)
	main.new_match_dialog.hide();main._start_requested_match()
	assert(main.match_id==timed_id and main.new_match_dialog.visible and main.new_match_dialog.ok_button_text=="Replace anyway")
	main.new_match_dialog.hide();main._start_requested_match()
	assert(main.match_id!=timed_id and main.match_outcome.is_empty())
	# Damaged archive bytes remain intact and export from current match still works.
	write(Archive.PATH,"malformed")
	mate(main);assert(main.archive_error!="" and main.save_error=="")
	main._go_home();main._show_history()
	assert("invalid" in main.history_status.text and main.history_rows.get_child_count()==0)
	main._close_history();main._continue_match();main._show_review_pgn()
	assert("Qh4#" in main.pgn_text.text and FileAccess.get_file_as_string(Archive.PATH)=="malformed")
	main.pgn_dialog.hide();main._go_home()
	# Force write failure: temp paths are directories. History is never silently
	# pruned and active persistence errors remain distinct.
	remove(Archive.PATH);assert(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(Archive.PATH+".tmp"))==OK)
	main._archive_finished();assert("write" in main.archive_error and not FileAccess.file_exists(Archive.PATH))
	assert(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(SAVE+".tmp"))==OK)
	saved=FileAccess.get_file_as_bytes(SAVE);main._save_game()
	assert("write" in main.save_error and "Active save failed" in main.home.persistence_label.text and "Not in History" in main.home.persistence_label.text)
	assert(FileAccess.get_file_as_bytes(SAVE)==saved)
	remove(Archive.PATH+".tmp");remove(SAVE+".tmp")
	# Retry writes then verify forced rename failure for active save.
	main._archive_finished();main._save_game();assert(main.archive_error=="" and main.save_error=="")
	remove(SAVE);assert(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(SAVE))==OK)
	main._save_game();assert("commit" in main.save_error and DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(SAVE)))
	remove(SAVE);main._save_game();assert(main.save_error=="" and FileAccess.file_exists(SAVE))
	# On a POSIX filesystem where ordinary user directory permissions apply,
	# a pre-created writable temp file can be flushed but not renamed.
	if OS.get_name()=="Linux":
		var dir:="user://rename-guard"
		assert(DirAccess.make_dir_absolute(ProjectSettings.globalize_path(dir))==OK)
		var dest:=dir+"/history.json"
		write(dest,JSON.stringify({"version":1,"records":[original]}))
		write(dest+".tmp","")
		var before:=FileAccess.get_file_as_bytes(dest)
		var absolute:=ProjectSettings.globalize_path(dir)
		assert(FileAccess.set_unix_permissions(absolute,0x140)==OK)
		var probe:=FileAccess.open(dir+"/permission-probe",FileAccess.WRITE)
		if probe:
			probe.close()
			assert(FileAccess.set_unix_permissions(absolute,0x1c0)==OK)
			print("ROYAL archive rename denial skipped: directory permission not enforced")
		else:
			var blocked:=Archive.append(latest,dest)
			assert(FileAccess.set_unix_permissions(absolute,0x1c0)==OK)
			assert(not blocked.ok and "commit" in blocked.error and FileAccess.get_file_as_bytes(dest)==before)
			print("ROYAL archive rename denial preserved original bytes")
	print("ROYAL_HISTORY_UI_PASS empty/latest-first, actual button replay, PGN fallback, full/corrupt history, explicit replacement/takeback, cold recovery, separate save write/rename failures")
	quit()
