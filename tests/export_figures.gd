extends SceneTree
const Figures=preload("res://scripts/pieces.gd")
func _initialize()->void:
	var roles:=OS.get_cmdline_user_args()
	for role in roles:
		if role not in ["pawn","knight","bishop","rook","queen","king"]:
			printerr("Optional roles: pawn knight bishop rook queen king");quit(1);return
	for p in range(-6,7):
		if p==0:continue
		var role:String=["","pawn","knight","bishop","rook","queen","king"][abs(p)]
		if not roles.is_empty() and role not in roles:continue
		var node:=Figures.make(p)
		node.name="RoyalFigure"
		node.rotation=Vector3.ZERO
		var doc:=GLTFDocument.new()
		var state:=GLTFState.new()
		var path:="res://assets/figures/indian/%s_%s.glb"%["ivory" if p>0 else "bronze",role]
		var err:=doc.append_from_scene(node,state)
		if err==OK:err=doc.write_to_filesystem(state,path)
		node.free()
		if err!=OK:printerr("GLB export failed ",path,": ",err);quit(1);return
		print("EXPORTED ",path)
	quit()
