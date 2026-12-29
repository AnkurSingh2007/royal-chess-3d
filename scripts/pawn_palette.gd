extends RefCounted
## Single-surface palette for the six untextured original pawn
## materials. Encodes authored albedo plus polished metallic/roughness into
## two tiny nearest-filtered textures. Keeps all geometry and each imported
## surface LOD transition; other figures or unfamiliar materials stay intact.
const FigureMesh=preload("res://scripts/figure_mesh.gd")

static func consolidate(mesh:Mesh)->Mesh:
	if mesh.get_surface_count()!=6:return mesh
	var first:=mesh.surface_get_material(0) as StandardMaterial3D
	if first==null:return mesh
	var count:=mesh.get_surface_count()
	var palette:=Image.create(count,1,false,Image.FORMAT_RGBA8)
	var params:=Image.create(count,1,false,Image.FORMAT_RGBA8)
	var vertices:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var tangents:=PackedFloat32Array()
	var uvs:=PackedVector2Array()
	var indices:=PackedInt32Array()
	var entries:Array[Dictionary]=[]
	var thresholds:Dictionary={}
	for i in count:
		var mat:=mesh.surface_get_material(i) as StandardMaterial3D
		if not _compatible(first,mat):return mesh
		var raw:=RenderingServer.mesh_get_surface(mesh.get_rid(),i)
		if int(raw.get("primitive",-1))!=Mesh.PRIMITIVE_TRIANGLES:return mesh
		var arr:=mesh.surface_get_arrays(i)
		if arr.size()!=Mesh.ARRAY_MAX:return mesh
		for stream in [Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV2,Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
			if arr[stream]!=null:return mesh
		if arr[Mesh.ARRAY_VERTEX]==null or arr[Mesh.ARRAY_NORMAL]==null or arr[Mesh.ARRAY_TANGENT]==null or arr[Mesh.ARRAY_INDEX]==null:return mesh
		var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
		var t:PackedFloat32Array=arr[Mesh.ARRAY_TANGENT]
		var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
		if v.is_empty() or n.size()!=v.size() or t.size()!=v.size()*4 or idx.is_empty() or idx.size()%3!=0:return mesh
		for value in idx:
			if value<0 or value>=v.size():return mesh
		var offset:=vertices.size()
		if offset+v.size()>65535:return mesh # Current original pawn budget is much smaller.
		vertices.append_array(v);normals.append_array(n);tangents.append_array(t)
		var uv:=Vector2((float(i)+0.5)/float(count),0.5)
		for _vertex in v.size():uvs.append(uv)
		for value in idx:indices.append(value+offset)
		palette.set_pixel(i,0,mat.albedo_color)
		params.set_pixel(i,0,Color(mat.roughness,mat.metallic,0,1))
		var lods:=FigureMesh.surface_lods(mesh,i)
		if not lods.ok:return mesh
		var levels:Dictionary=lods.levels
		var keys:=levels.keys();keys.sort()
		for distance in keys:thresholds[distance]=true
		entries.append({"offset":offset,"indices":idx,"levels":levels,"keys":keys})
	var transitions:=thresholds.keys();transitions.sort()
	# Each combined threshold selects the same per-surface index stream
	# that would be selected at that threshold in the original six surfaces.
	# Refuse unexpectedly complex assets to cap runtime memory.
	if transitions.size()>48:return mesh
	var combined_lods:Dictionary={}
	for distance in transitions:
		var merged:=PackedInt32Array()
		for entry in entries:
			var selected:PackedInt32Array=entry.indices
			for threshold in entry.keys:
				if float(threshold)>float(distance):break
				selected=entry.levels[threshold]
			for value in selected:merged.append(value+int(entry.offset))
		combined_lods[distance]=merged
	var combined:Array=[];combined.resize(Mesh.ARRAY_MAX)
	combined[Mesh.ARRAY_VERTEX]=vertices;combined[Mesh.ARRAY_NORMAL]=normals;combined[Mesh.ARRAY_TANGENT]=tangents
	combined[Mesh.ARRAY_TEX_UV]=uvs;combined[Mesh.ARRAY_INDEX]=indices
	var optimized:=ArrayMesh.new()
	optimized.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,combined,[],combined_lods)
	if optimized.get_surface_count()!=1:return mesh
	var material:=first.duplicate() as StandardMaterial3D
	material.albedo_color=Color.WHITE
	material.albedo_texture=ImageTexture.create_from_image(palette)
	var orm:=ImageTexture.create_from_image(params)
	material.roughness=1.0;material.roughness_texture=orm;material.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.metallic=1.0;material.metallic_texture=orm;material.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	material.texture_repeat=false
	optimized.surface_set_material(0,material)
	return optimized

static func _compatible(first:StandardMaterial3D,mat:StandardMaterial3D)->bool:
	if mat==null or mat.albedo_color.a<0.999 or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:return false
	# The palette is valid only for untextured, vertex-color-free solid
	# materials. Preserve every other material property exactly.
	if mat.vertex_color_use_as_albedo or mat.shading_mode!=BaseMaterial3D.SHADING_MODE_PER_PIXEL:return false
	for prop in mat.get_property_list():
		var key:String=prop.name
		if key.ends_with("_texture") and mat.get(key) is Texture2D:return false
		if int(prop.usage)&PROPERTY_USAGE_STORAGE==0:continue
		if key in ["albedo_color","metallic","roughness","resource_name","resource_path","resource_local_to_scene","resource_scene_unique_id"]:continue
		if mat.get(key)!=first.get(key):return false
	return true
