extends SceneTree
const FigureMesh=preload("res://scripts/figure_mesh.gd")
func _initialize():call_deferred("run")
func mesh_node(parent:Node3D,mesh:Mesh,position:Vector3,material:Material=null)->MeshInstance3D:
	var instance:=MeshInstance3D.new();instance.mesh=mesh;instance.position=position;instance.material_override=material;parent.add_child(instance);return instance
func run()->void:
	# A separate crown, nested nonuniform scale/rotation and a mirrored detail
	# must all be present in the game mesh. Invisible helpers do not count.
	var mesh:=BoxMesh.new();mesh.size=Vector3(0.4,0.5,0.3)
	var base_material:=StandardMaterial3D.new();base_material.albedo_color=Color("#805219");mesh.material=base_material
	var crown_material:=StandardMaterial3D.new();crown_material.albedo_color=Color("#ffe5a0")
	var scene:=Node3D.new();scene.position=Vector3(0.08,0.1,0.0)
	var body:=mesh_node(scene,mesh,Vector3(0,0.4,0))
	var branch:=Node3D.new();branch.position=Vector3(0.04,0.8,0);branch.rotation.z=0.21;branch.scale=Vector3(0.8,1.2,0.7);scene.add_child(branch)
	var crown:=mesh_node(branch,mesh,Vector3(0,0.32,0.04),crown_material);crown.scale=Vector3(-0.5,0.6,0.5)
	var hidden:=mesh_node(branch,mesh,Vector3(0,8,0));hidden.hide()
	var flattened:=FigureMesh.flatten(scene)
	assert(flattened!=null and flattened.get_surface_count()==2)
	assert(flattened.surface_get_material(0)==base_material and flattened.surface_get_material(1)==crown_material)
	var transforms:=[scene.transform*body.transform,scene.transform*branch.transform*crown.transform]
	var source:=mesh.surface_get_arrays(0)
	var bounds:=AABB(transforms[0]*source[Mesh.ARRAY_VERTEX][0],Vector3.ZERO)
	for i in transforms.size():
		var transform:Transform3D=transforms[i]
		var arr:=flattened.surface_get_arrays(i)
		for j in source[Mesh.ARRAY_VERTEX].size():
			var v:Vector3=transform*source[Mesh.ARRAY_VERTEX][j]
			assert(v.is_equal_approx(arr[Mesh.ARRAY_VERTEX][j]))
			bounds=bounds.expand(v)
			var normal:Vector3=(transform.basis.inverse().transposed()*source[Mesh.ARRAY_NORMAL][j]).normalized()
			assert(normal.distance_to(arr[Mesh.ARRAY_NORMAL][j])<0.001)
		if transform.basis.determinant()<0:
			assert(arr[Mesh.ARRAY_INDEX][1]==source[Mesh.ARRAY_INDEX][2] and arr[Mesh.ARRAY_INDEX][2]==source[Mesh.ARRAY_INDEX][1])
			assert(arr[Mesh.ARRAY_TANGENT][3]==-source[Mesh.ARRAY_TANGENT][3])
	assert(bounds.position.distance_to(flattened.get_aabb().position)<0.001 and bounds.size.distance_to(flattened.get_aabb().size)<0.001)
	assert(bounds.end.y>1.2 and bounds.end.y<2.0)
	# No silent partial result for unsupported overlays or degenerate transforms.
	crown.material_overlay=crown_material;assert(FigureMesh.flatten(scene)==null);crown.material_overlay=null
	branch.scale.x=0;assert(FigureMesh.flatten(scene)==null)
	scene.free()
	# Existing static assets take the identity fast path, preserving imported LODs.
	for side in ["ivory","bronze"]:
		for role in ["pawn","knight","bishop","rook","queen","king"]:
			var imported=load("res://assets/figures/indian/%s_%s.glb"%[side,role]).instantiate()
			var child:MeshInstance3D=imported.get_child(0)
			assert(FigureMesh.flatten(imported)==child.mesh)
			for i in child.mesh.get_surface_count():
				assert(FigureMesh.surface_lods(child.mesh,i).ok)
			imported.free()
	# Non-identity imported hierarchy keeps its indexed LOD streams too.
	var shifted=load("res://assets/figures/indian/ivory_pawn.glb").instantiate()
	var original:Mesh=shifted.get_child(0).mesh
	shifted.position=Vector3(0.1,0.2,0.3);shifted.scale=Vector3(-2,2,2)
	var baked:=FigureMesh.flatten(shifted)
	assert(baked!=null and baked!=original and baked.get_surface_count()==original.get_surface_count())
	for i in original.get_surface_count():
		var a:=FigureMesh.surface_lods(original,i);var b:=FigureMesh.surface_lods(baked,i)
		assert(a.ok and b.ok and a.levels.size()==b.levels.size())
		for threshold in a.levels:
			var expected:PackedInt32Array=a.levels[threshold].duplicate()
			for index in range(0,expected.size(),3):
				var last:=expected[index+1];expected[index+1]=expected[index+2];expected[index+2]=last
			assert(b.levels.has(threshold*2.0) and b.levels[threshold*2.0]==expected)
	shifted.free()
	# The complete bounding volume drives the floating marker too.
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	assert(main.imported_meshes==12)
	main.piece_meshes[1]=flattened
	var marker_piece=main._new_piece(0,1)
	assert(marker_piece.get_node("PieceSymbol").position.y>flattened.get_aabb().end.y)
	marker_piece.free()
	print("ROYAL_FIGURE_MESH_PASS nested and mirrored transforms, normal/winding, material overrides, complete bounds, hidden helpers, unsupported fallback, all 12 imported mesh identities/LODs, badge top")
	quit()
