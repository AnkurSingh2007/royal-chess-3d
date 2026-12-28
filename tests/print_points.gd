extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():
	call_deferred("run")
func run():
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	for sq in ["a2","e2","e4","d2","d4"]:
		print(sq," base=",main.camera.unproject_position(main._square_world(Chess.parse_square(sq)))," center=",main.camera.unproject_position(main._square_world(Chess.parse_square(sq),0.7)))
	print("viewport ",main.get_viewport().get_visible_rect())
	quit()
