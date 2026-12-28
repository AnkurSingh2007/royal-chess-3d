extends SceneTree
const Chess=preload("res://scripts/chess.gd")
var failed:=0
var tested:=0
func check(ok:bool,label:String)->void:
	tested+=1
	if ok:print("PASS ",label)
	else:printerr("FAIL ",label);failed+=1
func _initialize()->void:
	var p=Chess.new()
	check(p.fen()==Chess.START,"initial FEN round trip")
	for i in range(1,4):check(p.perft(i)==[1,20,400,8902][i],"start perft "+str(i))
	var kiwipete="r3k2r/p1ppqpb1/bn2pnp1/3PN3/1p2P3/2N2Q1p/PPPBBPPP/R3K2R w KQkq - 0 1"
	check(p.load_fen(kiwipete),"load Kiwipete")
	check(p.perft(1)==48,"Kiwipete perft 1")
	check(p.perft(2)==2039,"Kiwipete perft 2")
	check(p.perft(3)==97862,"Kiwipete perft 3")
	p.load_fen(Chess.START)
	check(not p.play_uci("e2e5"),"reject illegal pawn move")
	check(p.play_uci("e2e4") and p.play_uci("a7a6") and p.play_uci("e4e5") and p.play_uci("d7d5"),"en passant setup")
	var before=p.fen()
	check(p.play_uci("e5d6") and p.board[Chess.parse_square("d5")]==0,"en passant removes pawn")
	check(p.undo() and p.fen()==before,"en passant undo exact")
	check(p.load_fen("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1"),"castle fixture")
	check(p.play_uci("e1g1") and p.board[5]==4 and p.board[6]==6,"king-side castle")
	check(p.play_uci("e8c8") and p.board[59]==-4 and p.board[58]==-6,"queen-side castle")
	check(p.load_fen("r3k2r/8/8/8/2b5/8/8/R3K2R w KQkq - 0 1") and not p.play_uci("e1g1"),"no castle through check")
	check(p.load_fen("7k/P7/8/8/8/8/8/7K w - - 0 1"),"promotion fixture")
	check(not p.play_uci("a7a8") and p.play_uci("a7a8n") and p.board[56]==2,"must choose promotion")
	check(p.status().begins_with("Draw"),"insufficient material")
	check(p.load_fen(Chess.START),"reset")
	for m in ["f2f3","e7e5","g2g4","d8h4"]:check(p.play_uci(m),"fools mate "+m)
	check(p.status()=="Black wins by checkmate","checkmate")
	check(p.load_fen("7k/5Q2/6K1/8/8/8/8/8 b - - 0 1") and p.status()=="Draw · stalemate","stalemate")
	p.load_fen(Chess.START)
	for i in range(2):
		for m in ["g1f3","g8f6","f3g1","f6g8"]:check(p.play_uci(m),"repetition "+m)
	check(p.repetition()==3 and p.claimable(),"threefold claim available")
	check(p.load_fen("7k/8/8/8/8/8/1R6/K7 w - - 100 51") and p.claimable(),"50-move claim")
	check(not p.load_fen("8/8/8/8/8/8/8/8 w - - 0 1"),"reject missing kings")
	p.load_fen(Chess.START)
	var e4={}
	for m in p.legal_moves():
		if p.uci(m)=="e2e4":e4=m
	check(p.san(e4)=="e4" and p.fen()==Chess.START,"SAN nonmutating")
	p.load_fen("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
	for m in p.legal_moves():
		if p.uci(m)=="e1g1":check(p.san(m)=="O-O","SAN castling")
	check(p.load_fen("7k/5Q2/6K1/8/8/8/8/8 w - - 150 80"),"75-move fixture")
	check(p.status()=="Draw · 75-move rule","75-move automatic")
	p.load_fen(Chess.START)
	for i in range(4):
		for m in ["g1f3","g8f6","f3g1","f6g8"]:p.play_uci(m)
	check(p.repetition()==5 and p.status()=="Draw · fivefold repetition","automatic fivefold")
	p.load_fen("7k/8/8/8/8/8/1R6/K7 w - - 0 1")
	check(not p.could_mate(-1) and p.could_mate(1),"time-out bare king cannot mate")
	print("RESULT ",tested-failed,"/",tested)
	quit(1 if failed else 0)
