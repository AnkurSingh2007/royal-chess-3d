extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():call_deferred("run")
func verify(main:Node,show:bool)->void:
	var count:=0
	for sq in main.board_nodes:
		var node:Node3D=main.board_nodes[sq]
		var symbol:Sprite3D=node.get_node("PieceSymbol")
		var piece:int=main.game.board[sq]
		assert(piece!=0 and symbol.texture==main.piece_symbol_textures[piece])
		assert(symbol.texture.get_width()==128 and symbol.texture.get_height()==128)
		assert(symbol.position.y>main.piece_meshes[piece].get_aabb().end.y)
		assert(symbol.visible==show and symbol.billboard==BaseMaterial3D.BILLBOARD_ENABLED)
		assert(not symbol.shaded and symbol.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		count+=1
	assert(count==main.piece_layer.get_child_count())
	for p in main.game.board:
		if p!=0:count-=1
	assert(count==0)
func move(main:Node,uci:String)->void:
	for m in main.game.legal_moves():
		if main.game.uci(m)==uci:
			assert(main._commit(m,true,false))
			return
	assert(false,"Illegal fixture move: "+uci)
func position(main:Node,fen:String)->void:
	assert(main.game.load_fen(fen))
	main._rebuild_pieces()
func run()->void:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	main.vs_ai=false;main._new_match()
	verify(main,false)
	assert(main.piece_symbol_textures.size()==12)
	var ids:Dictionary={}
	for texture in main.piece_symbol_textures.values():ids[texture.get_instance_id()]=true
	assert(ids.size()==12)
	main._cycle_camera();verify(main,true)
	# Top-view symbol positions are still the correct board tap targets.
	for sq in main.board_nodes:
		var node:Node3D=main.board_nodes[sq]
		if main.game.board[sq]>0:
			var symbol:Sprite3D=node.get_node("PieceSymbol")
			assert(main._hit_square(main.camera.unproject_position(symbol.global_position))==sq)
	var pawn:Node3D=main.board_nodes[Chess.parse_square("e2")]
	var badge:Sprite3D=pawn.get_node("PieceSymbol")
	move(main,"e2e4");assert(main.board_nodes[Chess.parse_square("e4")]==pawn and pawn.get_node("PieceSymbol")==badge);verify(main,true)
	move(main,"d7d5");move(main,"e4d5");verify(main,true);assert(main.board_nodes.size()==31)
	main._undo();verify(main,true);assert(main.board_nodes.size()==32)
	main._redo();verify(main,true);assert(main.board_nodes.size()==31)
	main._cycle_camera();verify(main,false);main._cycle_camera();verify(main,false);main._cycle_camera();verify(main,true)
	position(main,"4k3/7P/8/8/8/8/8/4K3 w - - 0 1")
	var promoted:Node3D=main.board_nodes[Chess.parse_square("h7")]
	move(main,"h7h8q")
	assert(main.board_nodes[Chess.parse_square("h8")]==promoted)
	assert(promoted.get_node("PieceSymbol").texture==main.piece_symbol_textures[Chess.Q]);verify(main,true)
	position(main,"4k3/8/8/8/8/8/8/4K2R w K - 0 1")
	var rook:Node3D=main.board_nodes[Chess.parse_square("h1")]
	move(main,"e1g1");assert(main.board_nodes[Chess.parse_square("f1")]==rook);verify(main,true)
	position(main,"4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
	move(main,"e5d6");assert(not main.board_nodes.has(Chess.parse_square("d5")));verify(main,true)
	main._new_match();main._toggle_puzzles();verify(main,true);main._leave_puzzle();verify(main,true)
	print("ROYAL_SYMBOLS_PASS 12 unique icons, above model bounds, view switching, tap targets, move/capture, undo/redo, promotion, castling, en passant, puzzles")
	quit()
