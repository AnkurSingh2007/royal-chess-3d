extends RefCounted
## Static glTF figure import. The authored space is canonical (+Z facing);
## the gameplay node applies the side rotation exactly once. Imported
## skeletal/animated meshes are intentionally not frozen into partial figures.

static func flatten(root:Node)->Mesh:
	var entries:Array[Dictionary]=[]
	if not _collect(root,Transform3D.IDENTITY,entries) or entries.is_empty():return null
	if entries.size()==1:
		var instance:MeshInstance3D=entries[0].node
		if entries[0].transform.is_equal_approx(Transform3D.IDENTITY) and instance.material_override==null:
			var unchanged:=true
			for i in range(instance.mesh.get_surface_count()):
				if instance.get_active_material(i)!=instance.mesh.surface_get_material(i):unchanged=false
			# Preserve imported compression and LODs for the common authored case.
			if unchanged:return instance.mesh
	var result:=ArrayMesh.new()
	for entry in entries:
		var instance:MeshInstance3D=entry.node
		var transform:Transform3D=entry.transform
		var source:Mesh=instance.mesh
		for i in range(source.get_surface_count()):
			var raw:=RenderingServer.mesh_get_surface(source.get_rid(),i)
			if int(raw.get("primitive",-1))!=Mesh.PRIMITIVE_TRIANGLES:return null
			var arrays:=source.surface_get_arrays(i)
			if arrays.size()!=Mesh.ARRAY_MAX:return null
			# Custom vertex streams and skinning have formats that require
			# explicit support. Do not silently discard them.
			for index in [Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM1,Mesh.ARRAY_CUSTOM2,Mesh.ARRAY_CUSTOM3,Mesh.ARRAY_BONES,Mesh.ARRAY_WEIGHTS]:
				if arrays[index]!=null:return null
			if not _transform_arrays(arrays,transform):return null
			var lods:=surface_lods(source,i)
			if not lods.ok:return null
			var scaled_lods:Dictionary={}
			var length_scale:=maxf(transform.basis.x.length(),maxf(transform.basis.y.length(),transform.basis.z.length()))
			for distance in lods.levels:
				var indices:PackedInt32Array=lods.levels[distance].duplicate()
				if transform.basis.determinant()<0:_reverse_triangles(indices)
				scaled_lods[float(distance)*length_scale]=indices
			result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],scaled_lods)
			result.surface_set_material(result.get_surface_count()-1,instance.get_active_material(i))
	return result if result.get_surface_count()>0 else null

static func _collect(node:Node,parent_transform:Transform3D,entries:Array[Dictionary])->bool:
	var transform:=parent_transform
	if node is Node3D:
		if not node.visible:return true
		if node.top_level:return false
		transform=parent_transform*node.transform
	if node is Skeleton3D:return false
	if node is MeshInstance3D and node.mesh!=null:
		if node.skin!=null or (node.mesh is ArrayMesh and node.mesh.get_blend_shape_count()>0) or node.material_overlay!=null:return false
		if not transform.is_finite() or absf(transform.basis.determinant())<0.00000001:return false
		entries.append({"node":node,"transform":transform})
	for child in node.get_children():
		if not _collect(child,transform,entries):return false
	return true

static func _reverse_triangles(indices:PackedInt32Array)->void:
	for i in range(0,indices.size(),3):
		var temp:=indices[i+1]
		indices[i+1]=indices[i+2];indices[i+2]=temp

static func _transform_arrays(arrays:Array,transform:Transform3D)->bool:
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	if vertices.is_empty():return false
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
	var tangents:PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT] if arrays[Mesh.ARRAY_TANGENT]!=null else PackedFloat32Array()
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	if not normals.is_empty() and normals.size()!=vertices.size():return false
	if not tangents.is_empty() and tangents.size()!=vertices.size()*4:return false
	if indices.is_empty():
		if vertices.size()%3!=0:return false
		indices.resize(vertices.size())
		for i in vertices.size():indices[i]=i
	elif indices.size()%3!=0:return false
	var normal_basis:=transform.basis.inverse().transposed()
	var mirrored:=transform.basis.determinant()<0
	for i in vertices.size():
		vertices[i]=transform*vertices[i]
		if not normals.is_empty():normals[i]=(normal_basis*normals[i]).normalized()
		if not tangents.is_empty():
			var k:=i*4
			var tangent:=transform.basis*Vector3(tangents[k],tangents[k+1],tangents[k+2])
			if not normals.is_empty():tangent-=normals[i]*tangent.dot(normals[i])
			tangent=tangent.normalized()
			tangents[k]=tangent.x;tangents[k+1]=tangent.y;tangents[k+2]=tangent.z
			if mirrored:tangents[k+3]=-tangents[k+3]
	if mirrored:_reverse_triangles(indices)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	if not normals.is_empty():arrays[Mesh.ARRAY_NORMAL]=normals
	if not tangents.is_empty():arrays[Mesh.ARRAY_TANGENT]=tangents
	arrays[Mesh.ARRAY_INDEX]=indices
	return true

## RenderingServer exposes the indexed imported LODs as compact byte arrays.
## Decode them without regenerating geometry; reject malformed data.
static func surface_lods(mesh:Mesh,surface:int)->Dictionary:
	var raw:=RenderingServer.mesh_get_surface(mesh.get_rid(),surface)
	var levels:Dictionary={}
	var count:=int(raw.get("vertex_count",0))
	for entry in raw.get("lods",[]):
		var distance:=float(entry.get("edge_length",0.0))
		var bytes:PackedByteArray=entry.get("index_data",PackedByteArray())
		var stride:=2 if count<=65536 else 4
		if count<=0 or distance<=0.0 or not is_finite(distance) or bytes.is_empty() or bytes.size()%(stride*3)!=0:return {"ok":false}
		var indices:=PackedInt32Array()
		indices.resize(bytes.size()/stride)
		for i in indices.size():
			var index:=bytes.decode_u16(i*stride) if stride==2 else bytes.decode_u32(i*stride)
			if index>=count:return {"ok":false}
			indices[i]=index
		levels[distance]=indices
	return {"ok":true,"levels":levels}
