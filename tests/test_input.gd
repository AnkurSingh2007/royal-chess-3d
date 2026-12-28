extends SceneTree
const Chess=preload("res://scripts/chess.gd")
func _initialize():
	call_deferred("run")
func tap(main:Node,pos:Vector2):
	var e:=InputEventMouseButton.new();e.pressed=true;e.button_index=MOUSE_BUTTON_LEFT;e.position=pos;main._input(e)
func run():
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	main.vs_ai=false;main._new_match()
	var fr=Chess.parse_square("e2");var to=Chess.parse_square("e4")
	var fp:Vector2=main.camera.unproject_position(main._square_world(fr))
	var tp:Vector2=main.camera.unproject_position(main._square_world(to))
	tap(main,fp);print("selected ",main.selected," expected ",fr," at ",fp)
	assert(main.selected==fr and main.selected_moves.size()==2)
	tap(main,tp);assert(main.game.board[to]==Chess.P and main.moves==["e2e4"])
	tap(main,Vector2(1200,665));assert(main.moves.size()==1)
	print("ROYAL_INPUT_PASS actual mouse event at projected square coordinates, HUD ignored")
	quit()
