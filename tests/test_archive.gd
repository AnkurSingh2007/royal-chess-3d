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
func play_mate(main:Node)->void:
	for st in ["f2f3","e7e5","g2g4","d8h4"]:
		main._click_square(Chess.parse_square(st.substr(0,2)));main._click_square(Chess.parse_square(st.substr(2,2)))
	assert(main.match_outcome=={"reason":"checkmate","winner":-1})
func records()->Array:
	var data:=Archive.load_records()
	assert(data.ok,str(data))
	return data.records
func run()->void:
	assert(OS.get_cmdline_user_args().has("--isolated-archive-test") and "royal-archive-test-data" in OS.get_environment("XDG_DATA_HOME"))
	var main=await scene()
	main.vs_ai=false;main._new_match();play_mate(main)
	var history:=records()
	assert(history.size()==1 and history[0].mode=="local" and history[0].revision==1 and Record.valid_date(history[0].started_at))
	assert(Record.valid_id(history[0].id) and history[0].id==main.match_id and is_equal_approx(history[0].times[0],main.times[0]) and is_equal_approx(history[0].times[1],main.times[1]))
	var original:Dictionary=history[0].duplicate(true)
	var original_fen:String=main.game.fen()
	var pgn:=Record.pgn(original)
	assert('[Result "0-1"]' in pgn and '[TimeControl "600"]' in pgn and "1. f3 e5 2. g4 Qh4# 0-1" in pgn)
	assert(pgn.strip_edges().ends_with("0-1") and '[Black "Bronze (Player 2)"]' in pgn)
	# A takeback does not erase the old result. A finalized redo (including
	# restored clocks) is a new explicit revision, not an intermediate save.
	var archived_bytes:=FileAccess.get_file_as_bytes(Archive.PATH)
	main._undo()
	assert(main.match_revision==2 and main.match_outcome.is_empty() and FileAccess.get_file_as_bytes(Archive.PATH)==archived_bytes)
	main._redo()
	history=records()
	assert(history.size()==2 and history[0]==original and history[1].id==original.id and history[1].revision==2)
	assert(is_equal_approx(history[1].times[0],main.times[0]) and is_equal_approx(history[1].times[1],main.times[1]) and history[1].times==original.times)
	main._go_home();main.free();main=await scene()
	assert(records().size()==2 and main.match_revision==2 and main.match_id==original.id)
	# Independent matches with the same moves and result get independent IDs.
	main.vs_ai=false;main._new_match();play_mate(main)
	history=records();assert(history.size()==3 and history[2].id!=original.id and history[2].moves==original.moves)
	assert(history[2].outcome==original.outcome)
	# A completed local timed Bronze match opens while a new untimed AI
	# match is saved on Home; the review renders OLD metadata and never
	# mutates bytes, position, clocks or identity of the new live match.
	main.vs_ai=true;main.time_limit=0;main._new_match();main._go_home()
	var live_id:String=main.match_id
	var live_bytes:=FileAccess.get_file_as_bytes(SAVE)
	var before_archive:=FileAccess.get_file_as_bytes(Archive.PATH)
	assert(main.at_home and main.match_started and main.vs_ai and main.game_result=="" and main.time_limit==0)
	assert(main._open_review_record(original))
	assert(main.review_position.fen()==original_fen and main.review_record.id==original.id)
	assert(main.turn_label.text=="Bronze wins by checkmate" and main.ivory_role.text=="IVORY  ·  Player 1" and main.bronze_role.text=="BRONZE  ·  Player 2")
	assert(main.clock_white.text==main._fmt_clock(original.times[0],600) and main.clock_black.text==main._fmt_clock(original.times[1],600))
	assert(main.clock_white.text!="∞" and main.review_record.limit==600)
	main._seek_review(0);main._undo();main._redo();main._new_match();main._search("ai");main._claim_draw()
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED);main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	main._process(10.0)
	assert(main.reviewing and main.review_ply==0 and not main.thinking)
	main._go_home()
	assert(main.match_id==live_id and main.game.fen()==Chess.START and main.time_limit==0 and main.vs_ai)
	assert(FileAccess.get_file_as_bytes(SAVE)==live_bytes and FileAccess.get_file_as_bytes(Archive.PATH)==before_archive)
	main.free();main=await scene()
	assert(main.match_id==live_id and main.at_home and main.time_limit==0 and main.vs_ai and records().size()==3)
	# Even an actually claimable live game cannot be claimed during archive review.
	main.vs_ai=false;main._new_match()
	for st in ["g1f3","g8f6","f3g1","f6g8","g1f3","g8f6","f3g1","f6g8"]:
		main._click_square(Chess.parse_square(st.substr(0,2)));main._click_square(Chess.parse_square(st.substr(2,2)))
	assert(main.game.claimable());main._go_home()
	live_bytes=FileAccess.get_file_as_bytes(SAVE)
	assert(main._open_review_record(original));main._claim_draw();main._go_home()
	assert(main.match_outcome.is_empty() and main.game.claimable() and FileAccess.get_file_as_bytes(SAVE)==live_bytes)
	main.vs_ai=true;main.time_limit=0;main._new_match();main._go_home()
	main._continue_match();assert(not main.reviewing and main.clock_white.text=="∞");main._go_home()
	# Mode changes after real moves are labeled honestly, not final mode.
	main.vs_ai=false;main.time_limit=600;main._new_match()
	for st in ["e2e4","e7e5"]:
		main._click_square(Chess.parse_square(st.substr(0,2)));main._click_square(Chess.parse_square(st.substr(2,2)))
	main._toggle_mode();assert(main.match_mode=="mixed" and main.vs_ai)
	main.times=[1.0,600.0];main._settle_clock(main.last_tick_ms+1500)
	history=records();assert(history.size()==4 and history[3].mode=="mixed")
	main._open_review();assert(main.reviewing and "Mixed mode" in main.bronze_role.text);main._go_home();main.free()
	# Eligible legacy save imported exactly once without touching its bytes.
	var p:Dictionary={"version":2,"started":true,"moves":["f2f3","e7e5","g2g4","d8h4"],"times":[30,450],"limit":600,"vs_ai":false,"result":"Bronze wins by checkmate"}
	var f:=FileAccess.open(SAVE,FileAccess.WRITE);f.store_string(JSON.stringify(p));f.close()
	live_bytes=FileAccess.get_file_as_bytes(SAVE)
	main=await scene();history=records()
	assert(history.size()==5 and history[4].id.begins_with("legacy_") and history[4].mode=="unknown" and history[4].started_at=="")
	var legacy_id:String=main.match_id
	assert('[Date "????.??.??"]' in Record.pgn(history[4]))
	var claim:=Record.make(Record.new_id(),1,"","local",["g1f3","g8f6","f3g1","f6g8","g1f3","g8f6","f3g1","f6g8"],[180.0,180.0],180,{"reason":"claimed_draw","winner":0})
	pgn=Record.pgn(claim)
	assert('[Result "1/2-1/2"]' in pgn and '[TimeControl "180+2"]' in pgn and pgn.strip_edges().ends_with("1/2-1/2"))
	var unknown:=Record.make(Record.new_id(),1,"","unknown",["e2e4"],[0.0,600.0],600,{"reason":"unknown_timeout","winner":0})
	pgn=Record.pgn(unknown)
	assert('[Result "*"]' in pgn and pgn.strip_edges().ends_with("*"))
	var bare:=[ "b2b4","c7c5","b4c5","b7b6","c5b6","d8c7","b6c7","e7e5","c7b8q","f8a3","b8e5","a3e7","e5e7","e8e7","h2h4","g7g5","h4g5","h7h5","h1h5","h8h7","h5h7","g8f6","h7f7","e7e8","g5f6","d7d5","f7a7","c8b7","a7b7","a8a7","b7a7","e8d8","a7a6","d5d4","f2f4","d4d3","c2d3","d8d7" ]
	var timed_draw:=Record.make(Record.new_id(),1,"","local",bare,[0.0,600.0],600,{"reason":"time_draw","winner":0})
	pgn=Record.pgn(timed_draw)
	assert("b8=Q" in pgn and pgn.strip_edges().ends_with("1/2-1/2"))
	for line in pgn.split("\n"):assert(line.length()<80)
	assert(FileAccess.get_file_as_bytes(SAVE)==live_bytes)
	main.free();main=await scene();assert(main.match_id==legacy_id and records().size()==5 and FileAccess.get_file_as_bytes(SAVE)==live_bytes)
	main.free()
	# History is available without any live match, and review creates no save.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	main=await scene()
	assert(not main.match_started and main._open_review_record(original))
	main._seek_review(0);main._go_home();assert(not FileAccess.file_exists(SAVE));main.free()
	# Stored archive data is untrusted and cannot fabricate a winner/position.
	var corrupt:=original.duplicate(true);corrupt.outcome={"reason":"checkmate","winner":1}
	archived_bytes=FileAccess.get_file_as_bytes(Archive.PATH)
	assert(Record.open(corrupt).is_empty() and Record.pgn(corrupt).is_empty() and not Archive.append(corrupt).ok)
	corrupt=original.duplicate(true);corrupt.moves=["e2e5"];assert(Record.open(corrupt).is_empty())
	corrupt=original.duplicate(true);corrupt.times=[-1,400];assert(Record.open(corrupt).is_empty())
	assert(FileAccess.get_file_as_bytes(Archive.PATH)==archived_bytes)
	var bad_path:="user://archive_bad.json";f=FileAccess.open(bad_path,FileAccess.WRITE);f.store_string("malformed");f.close()
	assert(not Archive.append(original,bad_path).ok and FileAccess.get_file_as_string(bad_path)=="malformed")
	# Identical retries are safe and do not rewrite bytes, conflicts rejected.
	assert(Archive.append(original).ok and not Archive.append(original).added)
	var conflict:=original.duplicate(true);conflict.times=[20.0,500.0]
	assert(not Archive.append(conflict).ok and FileAccess.get_file_as_bytes(Archive.PATH)==archived_bytes)
	# Capacity protects previous records instead of silently dropping games.
	var capped:Array=[]
	for i in range(Archive.MAX_RECORDS):
		var row:=original.duplicate(true);row.id="%032x"%(i+1);capped.append(row)
	var cap_path:="user://archive_cap.json";f=FileAccess.open(cap_path,FileAccess.WRITE);f.store_string(JSON.stringify({"version":1,"records":capped}));f.close()
	var cap_bytes:=FileAccess.get_file_as_bytes(cap_path)
	assert(not Archive.append(original,cap_path).ok and FileAccess.get_file_as_bytes(cap_path)==cap_bytes)
	print("ROYAL_ARCHIVE_PASS stable identities, immutable result revisions, settled redo clocks, legacy retry, cross-match review, mixed roles, malformed/tampered guards, valid PGN result and SAN")
	quit()
