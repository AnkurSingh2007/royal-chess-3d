extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():call_deferred("run")
func touch(main:Node,pos:Vector2)->void:
	var e:=InputEventScreenTouch.new();e.index=0;e.pressed=true;e.position=pos;main._input(e)
func fixture(main:Node,fen:String,camera_ix:int)->void:
	main._new_match()
	assert(main.game.load_fen(fen))
	main._rebuild_pieces();main._selection(-1)
	main.camera_index=camera_ix;main._set_camera()
func run()->void:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	main.vs_ai=false;main.reduced_motion=true
	# Both sides, adjacent friendly men in front and behind; a legal enemy
	# capture on the same rank. The taller King face and elephant howdah
	# previously selected the friendly neighbor in Court/South.
	var fixtures=[
		["7k/8/8/4B3/4Kr2/4B3/8/8 w - - 0 1","e4","f4","d3",Chess.K,Vector3(0,0.88,0.06),Vector3(0,1.12,0.04)],
		["7k/8/8/4B3/4Rr2/4B3/8/K7 w - - 0 1","e4","f4","d4",Chess.R,Vector3(0,0.57,0.04),Vector3(0,0.91,0.02)],
		["8/8/4b3/4kR2/4b3/8/8/7K b - - 0 1","e5","f5","d6",-Chess.K,Vector3(0,0.88,0.06),Vector3(0,1.12,0.04)],
		["k7/8/4b3/4rR2/4b3/8/8/7K b - - 0 1","e5","f5","d5",-Chess.R,Vector3(0,0.57,0.04),Vector3(0,0.91,0.02)]
	]
	var checks:=0
	for size in [Vector2i(390,844),Vector2i(360,800)]:
		root.size=size;await process_frame
		for entry in fixtures:
			var sq:int=Chess.parse_square(entry[1]);var target:int=Chess.parse_square(entry[2]);var empty:int=Chess.parse_square(entry[3])
			for camera_ix in [0,2]:
				fixture(main,entry[0],camera_ix)
				for body in [entry[5],entry[6]]:
					main._selection(-1)
					var node:Node3D=main.board_nodes[sq]
					var point:Vector2=main.camera.unproject_position(node.to_global(body))
					touch(main,point)
					assert(main.selected==sq,"Wrong body at %s view %d piece %d body %s: %s"%[size,camera_ix,entry[4],body,Chess.name_of(main.selected)])
					assert(main.selected_moves.any(func(m):return m["to"]==target))
					checks+=1
				# Adjacent friendly base remains selectable when no move is selected.
				main._selection(-1)
				var neighbor:int=sq+8 if camera_ix==0 else sq-8
				touch(main,main.camera.unproject_position(main._square_world(neighbor)))
				assert(main.selected==neighbor,"Friendly base priority")
				main._selection(sq)
				# Exact legal board-plane target takes priority over anchors.
				assert(main.selected_moves.any(func(m):return m["to"]==empty))
				var marker:Vector2=main.camera.unproject_position(main._square_world(empty))
				assert(main._hit_square(marker)==empty,"Legal destination priority")
				var enemy:Node3D=main.board_nodes[target]
				var enemy_body:Vector2=main.camera.unproject_position(enemy.to_global(Vector3(0,0.57,0.04)))
				touch(main,enemy_body)
				assert(main.game.board[target]==entry[4] and main.game.board[sq]==0 and main.moves==[entry[1]+entry[2]],"Body capture wrong")
				checks+=3
			fixture(main,entry[0],1)
			var badge:Sprite3D=main.board_nodes[sq].get_node("PieceSymbol")
			var enemy_badge:Sprite3D=main.board_nodes[target].get_node("PieceSymbol")
			assert(badge.visible and enemy_badge.visible)
			touch(main,main.camera.unproject_position(badge.global_position))
			assert(main.selected==sq,"Tactical badge selected wrong piece")
			touch(main,main.camera.unproject_position(enemy_badge.global_position))
			assert(main.game.board[target]==entry[4] and main.game.board[sq]==0,"Tactical glyph capture wrong")
			checks+=2
	print("ROYAL_FIGURE_INPUT_PASS ",checks," body/neighbor/marker/capture/glyph checks, both factions, Court/South/Tactical, 390x844 and 360x800")
	quit()
