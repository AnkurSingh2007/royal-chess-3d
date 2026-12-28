extends SceneTree
const Chess=preload("res://scripts/chess.gd")
const SF=preload("res://scripts/stockfish.gd")
func _initialize():
	var args=OS.get_cmdline_user_args()
	if args.size()!=1:printerr("Expected reviewed Stockfish path");quit(1);return
	var p=Chess.new()
	var first=SF.search(p,1,args[0])
	print(first)
	assert(first.get("engine")=="Stockfish 19")
	assert(p.fen()==Chess.START)
	assert(p.play(first.move.from,first.move.to,first.move.promotion))
	var fallback=SF.choose(p,1,"/nonexistent/engine")
	assert(fallback.get("engine")=="Local alpha-beta")
	print("ROYAL_STOCKFISH_PASS real UCI handshake + vetted move; labeled offline fallback")
	quit()
