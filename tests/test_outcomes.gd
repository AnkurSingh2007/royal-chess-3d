extends SceneTree
const Chess=preload("res://scripts/chess.gd")
const Outcome=preload("res://scripts/match_outcome.gd")
const SAVE="user://royal_match_v1.json"
func _initialize():call_deferred("run")
func scene()->Node:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	return main
func fixture(moves_:Array,clocks:Array,version:=2,legacy_result:="",outcome:Dictionary={})->void:
	var f:=FileAccess.open(SAVE,FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":version,"started":true,"moves":moves_,"times":clocks,"limit":600,"vs_ai":false,"result":legacy_result,"outcome":outcome}));f.close()
func assert_outcome(main:Node,reason:String,winner:int,label_:String)->void:
	assert(main.match_started and main.at_home)
	assert(main.match_outcome=={"reason":reason,"winner":winner},str(main.match_outcome))
	assert(main.game_result==label_ and main.home.resume_button.text=="View last match")
func run()->void:
	var data_dir:=OS.get_environment("XDG_DATA_HOME")
	assert(OS.get_cmdline_user_args().has("--isolated-outcome-test") and "royal-outcome-test-data" in data_dir)
	# General board-state outcomes and explicit neutral history.
	var p=Chess.new()
	assert(p.terminal_outcome().is_empty())
	assert(p.load_fen("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1"))
	assert(p.terminal_outcome()=={"reason":"stalemate","winner":0})
	assert(p.load_fen("7k/8/8/8/8/8/8/K7 w - - 0 1"))
	assert(p.terminal_outcome()=={"reason":"insufficient_material","winner":0})
	assert(p.load_fen("7k/8/8/8/8/8/1R6/K7 w - - 0 1"))
	var draw:=Outcome.clock_outcome(p,[0.0,600.0],600)
	assert(draw=={"reason":"time_draw","winner":0})
	assert(Outcome.restore(p,[0,600],600,{"result":"Match ended on time"},2)==draw)
	assert(Outcome.restore(p,[0,600],600,{"outcome":{"reason":"timeout","winner":-1}},3)==draw)
	assert(Outcome.label(draw)=="Draw · time (insufficient material)")
	# Old v2 timeout with a real start and zero moves. Cold load recomputes
	# the same winner instead of losing it to a generic result string.
	fixture([],[0,600],2,"Match ended on time")
	var main=await scene()
	assert_outcome(main,"timeout",-1,"Bronze wins on time")
	main._continue_match();main._go_home()
	main.free();main=await scene()
	assert_outcome(main,"timeout",-1,"Bronze wins on time")
	var f:=FileAccess.open(SAVE,FileAccess.READ);var obj=JSON.parse_string(f.get_as_text());f.close()
	assert(obj.version==2 and obj.result=="Match ended on time") # Review does not rewrite even a legacy save.
	main.free()
	# Replay establishes the side to move; stale or forged result text is ignored.
	fixture(["e2e4"],[600,0],3,"Bronze wins on time",{"reason":"timeout","winner":-1})
	main=await scene();assert_outcome(main,"timeout",1,"Ivory wins on time")
	main._toggle_puzzles();assert(main.puzzle_mode and main.match_outcome.is_empty());main._go_home()
	assert_outcome(main,"timeout",1,"Ivory wins on time")
	main.free()
	fixture(["e2e4"],[0,600],2,"Ivory wins on time")
	main=await scene();assert_outcome(main,"unknown_timeout",0,"Match ended on time · result unavailable");main.free()
	fixture(["e2e4"],[0,0])
	main=await scene();assert_outcome(main,"unknown_timeout",0,"Match ended on time · result unavailable");main.free()
	# Checkmate is derived from replay, and wins use Royal Chess side labels.
	fixture(["f2f3","e7e5","g2g4","d8h4"],[30,600])
	main=await scene();assert_outcome(main,"checkmate",-1,"Bronze wins by checkmate")
	main._continue_match();assert(main.reviewing);main._undo();assert(main.match_outcome=={"reason":"checkmate","winner":-1})
	main.free()
	fixture(["e2e4","e7e5","f1c4","b8c6","d1h5","g8f6","h5f7"],[600,500])
	main=await scene();assert_outcome(main,"checkmate",1,"Ivory wins by checkmate")
	main.free()
	var repeat:=[ "g1f3","g8f6","f3g1","f6g8","g1f3","g8f6","f3g1","f6g8"]
	fixture(repeat,[600,500],2,"Draw · claimed")
	main=await scene();assert_outcome(main,"claimed_draw",0,"Draw · claimed");main._continue_match();main._go_home();main.free()
	main=await scene();assert_outcome(main,"claimed_draw",0,"Draw · claimed");main.free()
	fixture(["e2e4"],[600,500],3,"Draw · claimed",{"reason":"claimed_draw","winner":0})
	main=await scene();assert(main.match_started and main.match_outcome.is_empty() and main.game_result=="");main.free()
	# Legal full-history time-draw fixture: Bronze has a bare king, Ivory
	# expires. Both v2 migration and v3 cold reload must remain a draw.
	var bare:=[ "b2b4","c7c5","b4c5","b7b6","c5b6","d8c7","b6c7","e7e5","c7b8q","f8a3","b8e5","a3e7","e5e7","e8e7","h2h4","g7g5","h4g5","h7h5","h1h5","h8h7","h5h7","g8f6","h7f7","e7e8","g5f6","d7d5","f7a7","c8b7","a7b7","a8a7","b7a7","e8d8","a7a6","d5d4","f2f4","d4d3","c2d3","d8d7" ]
	fixture(bare,[0,600],2,"Draw · time (insufficient material)")
	main=await scene();assert_outcome(main,"time_draw",0,"Draw · time (insufficient material)")
	assert(main.game.side==1 and not main.game.could_mate(-1) and main.game.could_mate(1))
	main._continue_match();main._seek_review(9);assert(main.review_position.board[Chess.parse_square("b8")]==Chess.Q)
	main._seek_review(8);assert(main.review_position.board[Chess.parse_square("c7")]==Chess.P)
	main._seek_review(38);assert(main.review_position.fen()==main.game.fen());main._go_home();main.free()
	main=await scene();assert_outcome(main,"time_draw",0,"Draw · time (insufficient material)");main.free()
	# Live clock expiry and undo/redo with authentic pre-move clock history.
	fixture([],[600,600],3)
	main=await scene();main._continue_match()
	main._click_square(Chess.parse_square("e2"));main._click_square(Chess.parse_square("e4"))
	main.times=[590.0,1.0];main._settle_clock(main.last_tick_ms+1500)
	assert(main.match_outcome=={"reason":"timeout","winner":1} and main.game_result=="Ivory wins on time")
	main._undo();assert(main.match_outcome.is_empty() and main.game_result=="" and main.times[1]>0)
	main._redo();assert(main.match_outcome=={"reason":"timeout","winner":1} and main.game_result=="Ivory wins on time")
	main._go_home();main.free();main=await scene();assert_outcome(main,"timeout",1,"Ivory wins on time");main.free()
	# Untimed clocks may be zero without a timeout.
	fixture(["e2e4"],[0,0],3)
	f=FileAccess.open(SAVE,FileAccess.READ);obj=JSON.parse_string(f.get_as_text());f.close();obj.limit=0
	f=FileAccess.open(SAVE,FileAccess.WRITE);f.store_string(JSON.stringify(obj));f.close()
	main=await scene();assert(main.match_outcome.is_empty() and main.game_result=="");main.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("ROYAL_OUTCOMES_PASS checkmate both sides, timeout both sides, time draw, stale/ambiguous saves, claimed draw, untimed, undo, puzzle restoration, legacy and v4 cold roundtrip")
	quit()
