import bpy,json,math,sys
from pathlib import Path
from mathutils import Matrix,Vector
root=Path(__file__).resolve().parents[1]
data=json.loads((root/"docs/scene_geometry.json").read_text())
bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
C=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
materials={}
def material(s):
    k=tuple(round(x,5) for x in s["color"])+(round(s["metallic"],5),round(s["roughness"],5),s["marble"])
    if k in materials:return materials[k]
    m=bpy.data.materials.new("Royal material");m.use_nodes=True
    nt=m.node_tree;bs=nt.nodes.get("Principled BSDF")
    linear=[(c/12.92 if c<=0.04045 else ((c+.055)/1.055)**2.4) for c in s["color"]];bs.inputs["Base Color"].default_value=(*linear,1);bs.inputs["Metallic"].default_value=s["metallic"];bs.inputs["Roughness"].default_value=s["roughness"]
    if s["marble"]:
        tex=nt.nodes.new("ShaderNodeTexNoise");tex.inputs["Scale"].default_value=8;tex.inputs["Detail"].default_value=3
        ramp=nt.nodes.new("ShaderNodeValToRGB");ramp.color_ramp.elements[0].position=.26;ramp.color_ramp.elements[0].color=(*(max(0,c*.70) for c in linear),1);ramp.color_ramp.elements[1].position=.8;ramp.color_ramp.elements[1].color=(*(min(1,c*1.17) for c in linear),1)
        nt.links.new(tex.outputs["Fac"],ramp.inputs["Fac"]);nt.links.new(ramp.outputs["Color"],bs.inputs["Base Color"])
    materials[k]=m;return m
geometries={}
for key,surfs in data["meshes"].items():
    vertices=[];faces=[];mats=[];mat_ids=[]
    for s in surfs:
        base=len(vertices)
        vertices.extend((v[0],-v[2],v[1]) for v in s["vertices"])
        ii=s["indices"]
        local=[(base+ii[i],base+ii[i+2],base+ii[i+1]) for i in range(0,len(ii),3)]
        faces.extend(local);mat_ids.extend([len(mats)]*len(local));mats.append(material(s))
    mesh=bpy.data.meshes.new(key);mesh.from_pydata(vertices,[],faces);mesh.update()
    for m in mats:mesh.materials.append(m)
    for p,idx in zip(mesh.polygons,mat_ids):p.material_index=idx
    # smooth curved original pieces, leave walls/tiles planar.
    if len(vertices)>200:
        for p in mesh.polygons:p.use_smooth=True
    geometries[key]=mesh
instances=[]
for i,o in enumerate(data["objects"]):
    obj=bpy.data.objects.new(f"FigureOrCourt{i:03}",geometries[o["mesh"]]);bpy.context.collection.objects.link(obj);obj.matrix_world=C@Matrix(o["matrix"])@C.inverted();instances.append(obj)
def camera(p,target,scale):
    bpy.ops.object.camera_add(location=p);cam=bpy.context.object;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat("-Z","Y").to_euler();cam.data.type="ORTHO";cam.data.ortho_scale=scale;bpy.context.scene.camera=cam
def light(p,target,power,size,color):
    bpy.ops.object.light_add(type="AREA",location=p);l=bpy.context.object;l.rotation_euler=(Vector(target)-l.location).to_track_quat("-Z","Y").to_euler();l.data.energy=power;l.data.shape="DISK";l.data.size=size;l.data.color=color
scene=bpy.context.scene
scene.render.engine="CYCLES";scene.cycles.samples=40;scene.cycles.use_denoising=False;scene.cycles.device="CPU"
scene.render.resolution_x=1280;scene.render.resolution_y=850;scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG"
scene.world.color=(.075,.085,.075)
scene.view_settings.view_transform="AgX"
camera((3.7,-13,9.2),(0,0,0.3),13.2)
light((-7,-9,12),(0,0,0),3000,7,(1,.82,.60));light((6,5,10),(0,0,0),1100,9,(.68,.83,1));light((4,-3,6),(0,0,0),350,7,(1,.93,.82))
scene.render.filepath=str(root/"docs/royal-board-geometry-preview.png")
bpy.ops.render.render(write_still=True)
# Isolate the six original white meshes in a reference lineup.
white=instances[-32:-16]
# Actual initial ordering a1..h1,a2..h2; pawn,rook,knight,bishop,queen,king.
chosen=[white[8],white[0],white[1],white[2],white[3],white[4]]
for obj in instances:obj.hide_render=True
for i,obj in enumerate(chosen):
    obj.hide_render=False;obj.matrix_world=Matrix.Translation(Vector((i-2.5,0,0)))
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.01));plane=bpy.context.object;plane.data.materials.append(material({"color":[.10,.14,.115],"metallic":0.0,"roughness":.62,"marble":False}))
camera((2,-9,4),(0,0,.70),7.3)
scene.render.resolution_x=1400;scene.render.resolution_y=630
scene.cycles.samples=40
scene.render.filepath=str(root/"docs/royal-figurines-geometry-preview.png")
bpy.ops.render.render(write_still=True)
print("RENDER_COMPLETE",len(chosen),"game geometry figurines")
