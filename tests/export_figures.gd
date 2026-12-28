extends SceneTree
const Figures=preload("res://scripts/pieces.gd")
func _initialize()->void:
	for p in range(-6,7):
		if p==0:continue
		var node:=Figures.make(p)
		node.name="RoyalFigure"
		node.rotation=Vector3.ZERO
		var doc:=GLTFDocument.new()
		var state:=GLTFState.new()
		var path:="res://assets/figures/indian/%s_%s.glb"%["ivory" if p>0 else "bronze",["","pawn","knight","bishop","rook","queen","king"][abs(p)]]
		var err:=doc.append_from_scene(node,state)
		if err==OK:err=doc.write_to_filesystem(state,path)
		node.free()
		if err!=OK:printerr("GLB export failed ",path,": ",err);quit(1);return
		print("EXPORTED ",path)
	quit()
