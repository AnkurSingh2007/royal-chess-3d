extends SceneTree
## Export actual game meshes/materials for offline inspection in Blender.
var meshes:Dictionary={}
var objects:Array[Dictionary]=[]
var main:Node3D
func _initialize():
	call_deferred("export_all")
func export_all():
	main=load("res://main.tscn").instantiate();root.add_child(main)
	walk(main)
	var output:=FileAccess.open("res://docs/scene_geometry.json",FileAccess.WRITE)
	output.store_string(JSON.stringify({"meshes":meshes,"objects":objects,"description":"Exact Godot game geometry, alternate offline Blender renderer (not actual gameplay screenshot)."}))
	print("GEOMETRY_EXPORT ",meshes.size()," unique meshes ",objects.size()," instances")
	quit()
func walk(node:Node):
	if node is MeshInstance3D and node.mesh:
		var mesh:Mesh=node.mesh;var override:Material=node.material_override
		var key:=str(mesh.get_instance_id())+"_"+str(override.get_instance_id() if override else 0)
		if not meshes.has(key):
			var surfaces:Array[Dictionary]=[]
			for i in range(mesh.get_surface_count()):
				var arrays:Array=mesh.surface_get_arrays(i)
				var vs:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
				var ii=arrays[Mesh.ARRAY_INDEX]
				var vert:Array=[]
				for v in vs:vert.append([v.x,v.y,v.z])
				var indices:Array=[]
				if ii is PackedInt32Array and not ii.is_empty():indices=Array(ii)
				else:
					for j in range(vs.size()):indices.append(j)
				var material:Material=override if override else mesh.surface_get_material(i)
				var col:=Color.WHITE;var metal:=0.0;var rough:=0.5;var marble:=false
				if material is StandardMaterial3D:
					col=material.albedo_color;metal=material.metallic;rough=material.roughness
				elif material is ShaderMaterial:
					col=material.get_shader_parameter("base_color");rough=0.34;marble=true
				surfaces.append({"vertices":vert,"indices":indices,"color":[col.r,col.g,col.b],"metallic":metal,"roughness":rough,"marble":marble})
			meshes[key]=surfaces
		var t:Transform3D=node.global_transform
		objects.append({"mesh":key,"matrix":[[t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x],[t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y],[t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z],[0,0,0,1]]})
	for ch in node.get_children():walk(ch)
