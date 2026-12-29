extends SceneTree
const Journey=preload("res://scripts/royal_journey.gd")
const Chess=preload("res://scripts/chess.gd")
const SAVE="user://royal_puzzle_progress.json"
func _initialize():call_deferred("run")
func run()->void:
	# This regression writes an isolated progress and preferences fixture.
	assert(OS.get_cmdline_user_args().has("--isolated-journey-test") and "royal-journey-test-data" in OS.get_environment("XDG_DATA_HOME"))
	var pack: Array=JSON.parse_string(FileAccess.get_file_as_string("res://assets/puzzles.json")).puzzles
	assert(pack.size()==600 and Journey.valid_catalog(pack).size()==600)
	var empty:=Journey.summary(pack,{})
	assert(empty.solved==0 and empty.xp==0 and empty.rank.id=="page" and empty.unlocked.size()==1)
	var solved:Dictionary={}
	for i in range(5):solved[pack[i].id]=true
	solved["not-a-puzzle"]=true
	solved[pack[5].id]="yes"
	solved[pack[6].id]=false
	var data:=Journey.summary(pack,solved)
	assert(data.solved==5 and data.xp==125 and data.rank.id=="guard" and data.unlocked.size()==3)
	assert(Journey.selected_crest(data,"sovereign").id=="guard")
	assert(Journey.selected_crest(data,"page").id=="page")
	var dup:=pack.duplicate();dup.append(pack[0].duplicate())
	assert(Journey.summary(dup,solved).solved==5 and Journey.valid_catalog(dup).size()==600)
	var full:Dictionary={}
	for row in pack:full[row.id]=true
	var maxed:=Journey.summary(pack,full)
	assert(maxed.solved==600 and maxed.xp==15000 and maxed.rank.id=="sovereign" and maxed.next.is_empty())
	assert(maxed.badges.all(func(b):return b.earned))
	assert(Journey.next_unsolved(pack,solved)==5)
	# Existing local solves load directly; no extra total to increment.
	var f:=FileAccess.open(SAVE,FileAccess.WRITE);f.store_string(JSON.stringify(solved));f.close()
	var main=load("res://main.tscn").instantiate();root.add_child(main);await process_frame
	assert(main.at_home and "125 XP" in main.home.journey_button.text and "Palace Guard" in main.home.journey_button.text)
	main.home.journey_button.pressed.emit()
	await process_frame;await process_frame
	var screen:RoyalJourneyScreen=main.journey_screen
	assert(screen.visible and screen.rank_label.text=="Palace Guard" and "125 XP" in screen.xp_label.text)
	assert(screen.crest_selector.item_count==3)
	for extent in [Vector2i(390,844),Vector2i(360,800),Vector2i(360,640),Vector2i(414,920)]:
		root.size=extent;await process_frame;await process_frame;await process_frame
		var rect:=Rect2(Vector2.ZERO,main.ui.size)
		assert(rect.encloses(screen.panel.get_global_rect()))
		assert(rect.encloses(screen.close_button.get_global_rect()))
		assert(rect.encloses(screen.practice_button.get_global_rect()))
		assert(screen.scroll.get_v_scroll_bar().max_value>0)
	main._journey_crest_chosen("sovereign")
	assert(main.journey_crest!="sovereign")
	screen.crest_selector.item_selected.emit(0);assert(main.journey_crest=="page" and "COURT PAGE" in main.home.journey_crest_label.text and "Palace Guard" in main.home.journey_button.text)
	screen.practice_button.pressed.emit();assert(main.puzzle_mode and main.puzzle_cursor==5 and not screen.visible)
	var selected_id:String=main.puzzle.row.id
	assert(selected_id==pack[5].id)
	# Solve the actual next puzzle and each subsequent expected player move.
	for attempt in range(7):
		if main.puzzle.solved:break
		var expected:String=main.puzzle.expected()
		for move in main.game.legal_moves():
			if main.game.uci(move)==expected:main._submit_puzzle(move);break
	assert(main.puzzle.solved and main.solved_ids[selected_id]==true and "+25 XP" in main.puzzle_message)
	assert(Journey.summary(pack,main.solved_ids).xp==150)
	main._start_puzzle(5)
	for attempt in range(7):
		if main.puzzle.solved:break
		var expected:String=main.puzzle.expected()
		for move in main.game.legal_moves():
			if main.game.uci(move)==expected:main._submit_puzzle(move);break
	assert(main.puzzle.solved and "already earned" in main.puzzle_message)
	assert(Journey.summary(pack,main.solved_ids).xp==150)
	main._go_home();assert(main.at_home and "150 XP" in main.home.journey_button.text)
	# Existing solve persistence survives a cold scene reload without XP duplication.
	main.free();main=load("res://main.tscn").instantiate();root.add_child(main);await process_frame
	assert(Journey.summary(pack,main.solved_ids).xp==150 and main.journey_crest=="page" and "COURT PAGE" in main.home.journey_crest_label.text)
	print("ROYAL_JOURNEY_PASS prior solves, stable dedupe, corrupt/unknown IDs, rank thresholds, locked crest rejection, four portrait bounds, practice and cold progress")
	quit()
