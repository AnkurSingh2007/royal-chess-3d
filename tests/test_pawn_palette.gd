extends SceneTree
const FigureMesh=preload("res://scripts/figure_mesh.gd")
const Palette=preload("res://scripts/pawn_palette.gd")
func _initialize():call_deferred("run")
func run()->void:
	var main=load("res://main.tscn").instantiate();root.add_child(main)
	await process_frame
	if not OS.get_cmdline_user_args().has("--pawn-baseline"):
		assert(main.piece_meshes[1].get_surface_count()==1 and main.piece_meshes[-1].get_surface_count()==1)
	for side in ["ivory","bronze"]:
		var scene=load("res://assets/figures/indian/%s_pawn.glb"%side).instantiate()
		var original:Mesh=main._polish_mesh(FigureMesh.flatten(scene),1 if side=="ivory" else -1)
		var optimized:=Palette.consolidate(original)
		assert(optimized!=original and optimized.get_surface_count()==1)
		assert(original.get_surface_count()==6 and optimized.get_aabb().is_equal_approx(original.get_aabb()))
		var arr:=optimized.surface_get_arrays(0)
		var mat:StandardMaterial3D=optimized.surface_get_material(0)
		var colors:=mat.albedo_texture.get_image();var pbr:=mat.roughness_texture.get_image()
		assert(mat.roughness_texture==mat.metallic_texture and mat.texture_filter==BaseMaterial3D.TEXTURE_FILTER_NEAREST)
		var expected_indices:=PackedInt32Array();var offsets:Array[int]=[];var vertex_offset:=0;var all_levels:Array[Dictionary]=[];var thresholds:Dictionary={}
		for i in original.get_surface_count():
			offsets.append(vertex_offset)
			var sa:=original.surface_get_arrays(i)
			var original_mat:StandardMaterial3D=original.surface_get_material(i)
			assert(colors.get_pixel(i,0).is_equal_approx(original_mat.albedo_color))
			assert(absf(pbr.get_pixel(i,0).r-original_mat.roughness)<=1.0/255+0.00001 and absf(pbr.get_pixel(i,0).g-original_mat.metallic)<=1.0/255+0.00001)
			for j in sa[Mesh.ARRAY_VERTEX].size():
				assert(arr[Mesh.ARRAY_VERTEX][vertex_offset+j].is_equal_approx(sa[Mesh.ARRAY_VERTEX][j]))
				assert(arr[Mesh.ARRAY_NORMAL][vertex_offset+j].distance_to(sa[Mesh.ARRAY_NORMAL][j])<0.001)
				assert(arr[Mesh.ARRAY_TEX_UV][vertex_offset+j].is_equal_approx(Vector2((i+0.5)/6.0,0.5)))
			for index in sa[Mesh.ARRAY_INDEX]:expected_indices.append(index+vertex_offset)
			var decoded:=FigureMesh.surface_lods(original,i);assert(decoded.ok)
			all_levels.append(decoded.levels)
			for key in decoded.levels:thresholds[key]=true
			vertex_offset+=sa[Mesh.ARRAY_VERTEX].size()
		assert(arr[Mesh.ARRAY_INDEX]==expected_indices)
		var merged:=FigureMesh.surface_lods(optimized,0)
		assert(merged.ok and merged.levels.size()==thresholds.size())
		for distance in thresholds:
			var expected:=PackedInt32Array()
			for i in original.get_surface_count():
				var selected:PackedInt32Array=original.surface_get_arrays(i)[Mesh.ARRAY_INDEX]
				var keys:=all_levels[i].keys();keys.sort()
				for threshold in keys:
					if threshold>distance:break
					selected=all_levels[i][threshold]
				for index in selected:expected.append(index+offsets[i])
			assert(merged.levels.has(distance) and merged.levels[distance]==expected)
		assert(optimized.surface_get_material(0).rim_enabled==original.surface_get_material(0).rim_enabled)
		# Unfamiliar or textured artwork must not be silently flattened to a palette.
		var modified:=original.duplicate() as Mesh
		var textured:=original.surface_get_material(0).duplicate() as StandardMaterial3D
		textured.albedo_texture=ImageTexture.create_from_image(Image.create(1,1,false,Image.FORMAT_RGBA8));modified.surface_set_material(0,textured)
		assert(Palette.consolidate(modified)==modified)
		scene.free()
	print("ROYAL_PAWN_PALETTE_PASS both faction palettes, identical bounds/vertices/base indices, imported LOD threshold/index union, PBR colors, rim and safe fallback")
	quit()
