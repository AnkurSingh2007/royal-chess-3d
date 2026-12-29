extends RefCounted
class_name RoyalFigurines
## Original stylized low-poly volumetric figurines inspired by supplied concept art.
## Geometry is an actual 3D assembly, not a flat image or final sculpt.
static func mat(color:Color,metal:float=0.0,rough:float=0.55)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=color
	m.metallic=metal
	m.roughness=rough
	return m
static func mesh(parent:Node3D,shape:Mesh,m:Material,p:Vector3,scale_:Vector3=Vector3.ONE,rot:Vector3=Vector3.ZERO)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=shape;n.material_override=m;n.position=p;n.scale=scale_;n.rotation_degrees=rot
	parent.add_child(n)
	return n
static func box(parent:Node3D,p:Vector3,size_:Vector3,m:Material,rot:Vector3=Vector3.ZERO)->MeshInstance3D:
	var s:=BoxMesh.new();s.size=size_
	return mesh(parent,s,m,p,Vector3.ONE,rot)
static func ball(parent:Node3D,p:Vector3,r:float,m:Material,scale_:Vector3=Vector3.ONE)->MeshInstance3D:
	var s:=SphereMesh.new();s.radius=r;s.height=r*2;s.radial_segments=6 if r<0.040 else 9 if r<0.13 else 12;s.rings=2 if r<0.040 else 4 if r<0.13 else 5
	return mesh(parent,s,m,p,scale_)
static func cylinder(parent:Node3D,p:Vector3,top:float,bottom:float,h:float,m:Material,rot:Vector3=Vector3.ZERO)->MeshInstance3D:
	var s:=CylinderMesh.new();s.top_radius=top;s.bottom_radius=bottom;s.height=h;s.radial_segments=8 if maxf(top,bottom)<0.06 else 12 if maxf(top,bottom)<0.20 else 16;s.rings=0
	return mesh(parent,s,m,p,Vector3.ONE,rot)
static func rod(parent:Node3D,a:Vector3,b:Vector3,r:float,m:Material,tip:float=-1.0)->MeshInstance3D:
	var v:=b-a
	var n:=cylinder(parent,(a+b)/2.0,r if tip<0 else tip,r,v.length(),m)
	n.basis=Basis(Quaternion(Vector3.UP,v.normalized()))
	return n
static func cloth_profile(parent:Node3D,profile:Array[Vector2],m:Material,fold:float=0.02,depth:float=0.82)->MeshInstance3D:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segments:=24
	var rings:Array=[]
	for k in range(profile.size()):
		var points:Array[Vector3]=[]
		var y:float=profile[k].x;var r:float=profile[k].y
		for i in range(segments):
			var a:=TAU*i/segments
			var w:=r*(1.0+fold*cos(a*9.0+y*1.1))
			points.append(Vector3(sin(a)*w,y,cos(a)*w*depth))
		rings.append(points)
	for k in range(profile.size()-1):
		for i in range(segments):
			var j:=(i+1)%segments
			for v in [rings[k][i],rings[k+1][i],rings[k][j],rings[k][j],rings[k+1][i],rings[k+1][j]]:st.add_vertex(v)
	st.generate_normals()
	st.index()
	return mesh(parent,st.commit(),m,Vector3.ZERO)
# Original broad fabric ribbons for the King: visible at mobile play size
# rather than relying on many tiny beads. The front and back are authored
# separately so their winding and shallow garment relief remain correct.
static func sash_strip(parent:Node3D,points:Array[Vector3],width:float,material:Material,front:bool)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edges:Array[Vector3]=[]
	for i in range(points.size()):
		var previous:=points[maxi(0,i-1)]
		var following:=points[mini(points.size()-1,i+1)]
		var direction:=Vector2(following.x-previous.x,following.y-previous.y).normalized()
		var across:=Vector3(-direction.y,direction.x,0)*width*0.5
		edges.append(points[i]+across);edges.append(points[i]-across)
	for i in range(points.size()-1):
		var j:=i*2
		var vertices:=[edges[j],edges[j+2],edges[j+1],edges[j+1],edges[j+2],edges[j+3]]
		if not front:
			vertices=[edges[j],edges[j+1],edges[j+2],edges[j+1],edges[j+3],edges[j+2]]
		for vertex in vertices:
			st.set_normal(Vector3.BACK if front else Vector3.FORWARD)
			st.add_vertex(vertex)
	st.index();mesh(parent,st.commit(),material,Vector3.ZERO)

static func king_sash(parent:Node3D,cloth:Material,gold:Material)->void:
	var ivory:=((cloth as StandardMaterial3D).albedo_color.get_luminance()>0.4)
	var accent:=mat(Color("#275f48") if ivory else Color("#b87336"),0.06,0.57)
	# Asymmetric shoulder to opposite hip; broad gold edge, colored textile.
	# Each path lies just outside the tailored coat rather than crossing it.
	var front:Array[Vector3]=[Vector3(-0.137,0.79,0.118),Vector3(-0.094,0.735,0.154),Vector3(-0.030,0.66,0.161),Vector3(0.047,0.575,0.139),Vector3(0.112,0.505,0.108)]
	var back:Array[Vector3]=[]
	for vertex in front:back.append(Vector3(vertex.x,vertex.y,-vertex.z-0.014))
	sash_strip(parent,front,0.118,gold,true);sash_strip(parent,back,0.118,gold,false)
	for i in front.size():front[i].z+=0.008;back[i].z-=0.008
	sash_strip(parent,front,0.078,accent,true);sash_strip(parent,back,0.078,accent,false)
	# The shoulder clasp and two bold motifs remain legible at small scale.
	ball(parent,Vector3(-0.131,0.78,0.151),0.049,gold,Vector3(1.0,0.94,0.48))
	ball(parent,Vector3(-0.131,0.78,0.172),0.027,accent,Vector3(0.95,1.0,0.54))
	for i in [2,3]:
		var point:=front[i]+Vector3(0,0,0.006)
		box(parent,point,Vector3(0.025,0.025,0.013),gold,Vector3(0,0,45))
	# A wide sash knot and short split textile ends give the King a clear
	# asymmetric profile, avoiding long shapes outside the pedestal.
	ball(parent,Vector3(0.136,0.505,0.101),0.055,gold,Vector3(0.9,0.72,0.7))
	rod(parent,Vector3(0.142,0.478,0.127),Vector3(0.177,0.275,0.131),0.032,accent,0.045)
	rod(parent,Vector3(0.115,0.47,0.128),Vector3(0.098,0.295,0.135),0.027,accent,0.037)
	rod(parent,Vector3(0.154,0.28,0.155),Vector3(0.2,0.28,0.155),0.012,gold)

static func necklace(parent:Node3D,center:Vector3,width:float,drop:float,radius:float,m:Material)->void:
	for i in range(13):
		var a:=float(i)/12*PI
		ball(parent,center+Vector3(cos(a)*width,-sin(a)*drop,0.012+sin(a)*0.015),radius,m,Vector3(1,0.85,0.85))
static func trim(parent:Node3D,y:float,r:float,m:Material,depth:float=0.82)->void:
	var t:=TorusMesh.new();t.inner_radius=r-0.009;t.outer_radius=r+0.009;t.rings=16;t.ring_segments=4
	mesh(parent,t,m,Vector3(0,y,0),Vector3(1,0.8,depth))
static func base(parent:Node3D,stone:Material,gold:Material,dark:Material)->void:
	cylinder(parent,Vector3(0,0.055,0),0.35,0.39,0.11,stone)
	cylinder(parent,Vector3(0,0.123,0),0.32,0.35,0.048,gold)
	cylinder(parent,Vector3(0,0.159,0),0.31,0.32,0.028,dark)
	for i in range(12):
		var a:=TAU*i/12.0
		ball(parent,Vector3(cos(a)*0.345,0.078,sin(a)*0.345),0.022,gold,Vector3(1,0.75,1))
		var b:=a+TAU/24
		ball(parent,Vector3(cos(b)*0.348,0.078,sin(b)*0.348),0.013,dark,Vector3(1,1.1,1))
static func face(parent:Node3D,y:float,cloth:Material,gold:Material,skin:Material,hair:Material,kind:int)->void:
	var turban:=mat(Color("#b9893f"),0.1,0.54) if kind==6 else cloth
	ball(parent,Vector3(0,y,0),0.116,skin,Vector3(0.79,1.14,0.88))
	ball(parent,Vector3(0,y+0.098,-0.01),0.139,turban,Vector3(1.01,0.85,0.98))
	for i in range(5):
		var t:=TorusMesh.new();t.inner_radius=0.107-i*0.002;t.outer_radius=0.141-i*0.002;t.rings=16;t.ring_segments=5
		mesh(parent,t,turban,Vector3(0,y+0.055+i*0.018,-0.006),Vector3(1,0.56,0.94),Vector3(0,0,-15+i*5))
	rod(parent,Vector3(-0.10,y+0.07,0.10),Vector3(0.10,y+0.13,0.10),0.012,gold)
	for x in [-0.044,0.044]:
		ball(parent,Vector3(x,y+0.009,0.092),0.011,hair,Vector3(1.15,0.55,0.45))
		rod(parent,Vector3(x-0.017,y+0.024,0.088),Vector3(x+0.017,y+0.024,0.088),0.006,hair)
		ball(parent,Vector3(x*2,y-0.019,0.004),0.031,skin,Vector3(0.47,0.76,0.72))
	ball(parent,Vector3(0,y-0.021,0.112),0.024,skin,Vector3(0.50,1.25,1))
	if kind!=5:
		var beard:=mat(Color("#938878"),0,0.65) if kind==3 else hair
		ball(parent,Vector3(0,y-0.081,0.055),0.079,beard,Vector3(0.9,0.64 if kind!=3 else 1.35,0.75))
		for sign_ in [-1.0,1.0]:
			rod(parent,Vector3(sign_*0.005,y-0.035,0.105),Vector3(sign_*0.049,y-0.048,0.101),0.014,beard,0.004)
	elif kind==5:
		ball(parent,Vector3(0,y-0.048,0.097),0.020,mat(Color("#8c4736")),Vector3(1.1,0.45,0.37))
		ball(parent,Vector3(0,y+0.033,0.096),0.009,gold)
	if kind==6:
		var emerald:=mat(Color("#286f55"),0.3,0.3)
		# Distinct jeweled, asymmetric turban crest with a broad sculpted
		# feather, rather than fine strands that disappear at board size.
		ball(parent,Vector3(0.035,y+0.146,0.118),0.05,gold,Vector3(1.0,1.12,0.65))
		ball(parent,Vector3(0.035,y+0.147,0.15),0.026,emerald,Vector3(0.9,1.12,0.72))
		var feather:=ball(parent,Vector3(0.084,y+0.267,0.064),0.095,emerald,Vector3(0.4,1.18,0.36))
		feather.rotation_degrees.z=-22
		var small_feather:=ball(parent,Vector3(0.126,y+0.231,0.054),0.065,gold,Vector3(0.42,1.12,0.31))
		small_feather.rotation_degrees.z=-42
		rod(parent,Vector3(0.041,y+0.17,0.097),Vector3(0.123,y+0.367,0.077),0.012,gold,0.006)
		# Turban tail is visible from the rear of the model.
		box(parent,Vector3(0.015,y-0.11,-0.13),Vector3(0.08,0.30,0.018),turban,Vector3(-9,0,-10))
static func person(parent:Node3D,origin:Vector3,h:float,cloth:Material,stone:Material,gold:Material,skin:Material,hair:Material,kind:int)->void:
	var b:=Node3D.new();parent.add_child(b);b.position=origin;b.scale=Vector3.ONE*h
	# Cream/bronze trousers, embroidered long coat, distinct royal silhouette.
	if kind==5:
		cloth_profile(b,[Vector2(0.01,0.23),Vector2(0.11,0.22),Vector2(0.30,0.183),Vector2(0.50,0.132),Vector2(0.60,0.105)],cloth,0.085)
		cylinder(b,Vector3(0,0.045,0),0.212,0.232,0.075,gold)
	else:
		for x in [-0.085,0.085]:
			cylinder(b,Vector3(x,0.19,0),0.052,0.059,0.36,stone)
			ball(b,Vector3(x,0.05,0.05),0.064,gold,Vector3(0.8,0.45,1.5))
		if kind==6:
			cloth_profile(b,[Vector2(0.12,0.201),Vector2(0.24,0.188),Vector2(0.36,0.165),Vector2(0.50,0.13),Vector2(0.62,0.115)],cloth,0.065)
		else:cloth_profile(b,[Vector2(0.13,0.176),Vector2(0.24,0.17),Vector2(0.36,0.161),Vector2(0.50,0.13),Vector2(0.62,0.115)],cloth,0.035)
		cylinder(b,Vector3(0,0.22,0),0.157,0.176,0.045,gold)
	cloth_profile(b,[Vector2(0.49,0.112),Vector2(0.57,0.142),Vector2(0.70,0.17),Vector2(0.79,0.158),Vector2(0.84,0.082)],cloth,0.025)
	cylinder(b,Vector3(0,0.52,0),0.125,0.14,0.04,gold)
	if kind!=6:rod(b,Vector3(-0.035,0.38,0.135),Vector3(0.092,0.82,0.12),0.018,gold)
	rod(b,Vector3(0,0.28,0.183),Vector3(0,0.52,0.122),0.016,gold)
	for s in [-1.0,1.0]:
		rod(b,Vector3(s*0.14,0.77,0),Vector3(s*0.22,0.48,0.045),0.065,cloth,0.047)
		ball(b,Vector3(s*0.22,0.47,0.052),0.05,skin)
		cylinder(b,Vector3(s*0.22,0.49,0.04),0.054,0.055,0.028,gold)
	cylinder(b,Vector3(0,0.86,0),0.066,0.08,0.14,skin)
	face(b,0.99,cloth,gold,skin,hair,kind)
	if kind==6:
		# Wide hem and color-block sash, visible in the actual portrait
		# camera. Replace the previous tiny repeated bead rows with these
		# more expressive shapes while keeping the character's base.
		trim(b,0.14,0.199,gold)
		trim(b,0.52,0.13,gold)
		trim(b,0.19,0.19,gold)
		king_sash(b,cloth,gold)
		necklace(b,Vector3(0,0.805,0.128),0.084,0.07,0.014,gold)
		ball(b,Vector3(0,0.728,0.155),0.035,gold,Vector3(1,1.2,0.6))
		# Distinct king jewel and ceremonial side ornament.
		ball(b,Vector3(0,1.09,0.13),0.042,gold,Vector3(1,1.3,0.55))
		rod(b,Vector3(0.23,0.46,0.03),Vector3(0.34,0.12,0.04),0.033,gold,0.012)
	elif kind==5:
		# A queen's broad veil, slim crown finials, gilded dress.
		ball(b,Vector3(0,0.94,-0.06),0.16,cloth,Vector3(1.04,1.52,0.66))
		cylinder(b,Vector3(0,1.125,0),0.17,0.13,0.075,gold)
		for i in range(6):
			var a:=TAU*i/6
			cylinder(b,Vector3(cos(a)*0.12,1.19,sin(a)*0.12),0.006,0.035,0.12,gold)
	elif kind==3:
		rod(b,Vector3(-0.28,0.02,0.08),Vector3(-0.28,1.26,0.08),0.024,gold)
		ball(b,Vector3(-0.28,1.29,0.08),0.06,gold)
	elif kind==1:
		# Spear and broad circular shield provide a pawn-sized silhouette.
		rod(b,Vector3(-0.28,0.02,0.07),Vector3(-0.28,1.12,0.07),0.02,gold)
		cylinder(b,Vector3(-0.28,1.18,0.07),0.001,0.06,0.15,gold)
		cylinder(b,Vector3(0.21,0.48,0.15),0.158,0.158,0.045,gold,Vector3(90,0,0))
		cylinder(b,Vector3(0.21,0.48,0.18),0.128,0.128,0.03,cloth,Vector3(90,0,0))
		ball(b,Vector3(0.21,0.48,0.205),0.044,gold)
# A continuous tapered curve replaces a string of disconnected cylinders.
# Rings stay perpendicular to the path and use smooth explicit radial normals.
static func tapered_tube(parent:Node3D,points:Array[Vector3],radii:Array[float],material:Material,sides:int=10)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices:Array=[];var normals:Array=[]
	for i in range(points.size()):
		var tangent:=(points[mini(i+1,points.size()-1)]-points[maxi(i-1,0)]).normalized()
		var across:=Vector3.RIGHT-tangent*tangent.dot(Vector3.RIGHT)
		across=across.normalized()
		var other:=tangent.cross(across).normalized()
		var ring:Array[Vector3]=[];var nring:Array[Vector3]=[]
		for j in range(sides):
			var angle:=TAU*float(j)/sides
			var n:=cos(angle)*across+sin(angle)*other
			ring.append(points[i]+radii[i]*n);nring.append(n)
		vertices.append(ring);normals.append(nring)
	for i in range(points.size()-1):
		for j in range(sides):
			var k:=(j+1)%sides
			for ij in [[i,j],[i+1,j],[i,k],[i,k],[i+1,j],[i+1,k]]:
				st.set_normal(normals[ij[0]][ij[1]]);st.add_vertex(vertices[ij[0]][ij[1]])
	# Close the visible tip; the base intersects the animal's head.
	var end:=points.size()-1
	var tip_normal:=(points[end]-points[end-1]).normalized()
	for j in range(sides):
		for v in [points[end],vertices[end][(j+1)%sides],vertices[end][j]]:
			st.set_normal(tip_normal);st.add_vertex(v)
	st.index();mesh(parent,st.commit(),material,Vector3.ZERO)

# Roof of the original arched royal elephant howdah. A shallow curved roof
# and open pillars read as an architectural rook without a solid box tower.
static func howdah_roof(parent:Node3D,material:Material)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top_front:Array[Vector3]=[];var top_back:Array[Vector3]=[]
	for i in range(9):
		var t:=float(i)/8.0
		var x:=-0.185+0.37*t
		var y:=1.055+0.10*sin(t*PI)
		top_front.append(Vector3(x,y,0.167));top_back.append(Vector3(x,y,-0.227))
	var down:=Vector3(0,-0.022,0)
	for i in range(8):
		var a:Vector3=top_front[i];var b:Vector3=top_back[i]
		var c:Vector3=top_front[i+1];var d:Vector3=top_back[i+1]
		# Closed, shallow roof shell; front/back dark undersides are real mesh.
		var faces:=[a,c,b,c,d,b,a+down,b+down,c+down,c+down,b+down,d+down,
			a,a+down,c,c,a+down,c+down,b,d,b+down,d,d+down,b+down]
		for j in range(0,faces.size(),3):
			for v in [faces[j],faces[j+2],faces[j+1]]:st.add_vertex(v)
	for i in [0,8]:
		var a:Vector3=top_front[i];var b:Vector3=top_back[i]
		var cap:=[a,b,a+down,b,b+down,a+down] if i==0 else [a,a+down,b,b,a+down,b+down]
		for j in range(0,cap.size(),3):
			for v in [cap[j],cap[j+2],cap[j+1]]:st.add_vertex(v)
	st.generate_normals();st.index();mesh(parent,st.commit(),material,Vector3.ZERO)

static func royal_elephant(root:Node3D,light:bool,stone:Material,cloth:Material,gold:Material,hair:Material)->void:
	var elephant:=mat(Color("#c5b79d") if light else Color("#424846"),0.12,0.65)
	var saddle:=mat(Color("#275d46") if light else Color("#a65e37"),0.06,0.58)
	# Sculpted body and four broad, banded feet.
	ball(root,Vector3(0,0.49,-0.045),0.28,elephant,Vector3(0.91,0.93,1.15))
	for x in [-0.17,0.17]:
		for z in [-0.16,0.15]:
			cylinder(root,Vector3(x,0.32,z),0.10,0.078,0.28,elephant)
			cylinder(root,Vector3(x,0.21,z),0.079,0.085,0.042,gold)
	# Broad flared ears and unmistakable curled trunk, with distinct tusks.
	ball(root,Vector3(0,0.59,0.24),0.183,elephant,Vector3(1.0,1.02,0.95))
	for side in [-1.0,1.0]:
		var ear:=ball(root,Vector3(side*0.165,0.59,0.217),0.145,elephant,Vector3(0.61,1.16,0.47))
		ear.rotation_degrees.y=side*20.0;ear.rotation_degrees.z=-side*13.0
		var ear_trim:=ball(root,Vector3(side*0.202,0.58,0.258),0.094,saddle,Vector3(0.49,1.19,0.29))
		ear_trim.rotation_degrees.z=-side*13.0
		ball(root,Vector3(side*0.095,0.646,0.363),0.017,hair,Vector3(1.0,0.85,0.8))
		tapered_tube(root,[Vector3(side*0.105,0.491,0.345),Vector3(side*0.116,0.443,0.415),Vector3(side*0.118,0.41,0.488),Vector3(side*0.110,0.445,0.52)],[0.025,0.022,0.014,0.002],stone,8)
	tapered_tube(root,[Vector3(0,0.568,0.364),Vector3(0,0.489,0.403),Vector3(0,0.407,0.438),Vector3(0,0.328,0.438),Vector3(0,0.286,0.474),Vector3(0,0.31,0.510)],[0.075,0.067,0.056,0.046,0.036,0.029],elephant,12)
	# Ceremonial forehead cloth and central jewel.
	ball(root,Vector3(0,0.715,0.316),0.093,saddle,Vector3(0.83,0.46,0.53))
	ball(root,Vector3(0,0.718,0.357),0.033,gold,Vector3(0.9,0.74,0.47))
	# Wide two-colour blanket and bold embroidered hem; motifs read at board size.
	box(root,Vector3(0,0.741,-0.045),Vector3(0.44,0.055,0.43),gold)
	for side in [-1.0,1.0]:
		box(root,Vector3(side*0.235,0.60,-0.045),Vector3(0.042,0.29,0.40),saddle,Vector3(0,0,-side*6.0))
		box(root,Vector3(side*0.254,0.586,-0.045),Vector3(0.022,0.20,0.32),cloth)
		rod(root,Vector3(side*0.26,0.474,-0.235),Vector3(side*0.26,0.474,0.145),0.018,gold)
		box(root,Vector3(side*0.274,0.586,-0.045),Vector3(0.015,0.075,0.075),gold,Vector3(45,0,0))
	# Gold base, colored rail and four open-sided pavilion pillars.
	box(root,Vector3(0,0.79,-0.03),Vector3(0.34,0.064,0.36),saddle)
	box(root,Vector3(0,0.814,-0.03),Vector3(0.32,0.027,0.34),gold)
	for x in [-0.14,0.14]:
		box(root,Vector3(x,0.875,-0.03),Vector3(0.035,0.10,0.31),cloth)
		rod(root,Vector3(x,0.934,-0.185),Vector3(x,0.934,0.125),0.016,gold)
		for z in [-0.18,0.12]:
			cylinder(root,Vector3(x,0.956,z),0.025,0.03,0.27,gold)
			cylinder(root,Vector3(x,0.837,z),0.038,0.038,0.028,gold)
	box(root,Vector3(0,0.875,-0.184),Vector3(0.28,0.10,0.035),cloth)
	rod(root,Vector3(-0.14,0.935,-0.187),Vector3(0.14,0.935,-0.187),0.017,gold)
	howdah_roof(root,saddle)
	for x in [-0.18,0.18]:
		rod(root,Vector3(x,1.059,-0.228),Vector3(x,1.059,0.168),0.021,gold)
	rod(root,Vector3(-0.15,1.103,0.168),Vector3(0,1.16,0.168),0.018,gold)
	rod(root,Vector3(0,1.16,0.168),Vector3(0.15,1.103,0.168),0.018,gold)
	cylinder(root,Vector3(0,1.174,-0.03),0.018,0.05,0.055,gold)
static func make(piece:int)->Node3D:
	var root:=Node3D.new()
	var light:=piece>0
	var stone:=mat(Color("#e5d6b7") if light else Color("#383f3b"),0.15,0.4)
	var cloth:=mat(Color("#e6d2a8") if light else Color("#54262c"),0.04,0.63)
	var gold:=mat(Color("#d9a74b") if light else Color("#b28a48"),0.72,0.32)
	var skin:=mat(Color("#c89561") if light else Color("#8e6a4c"),0.05,0.55)
	var hair:=mat(Color("#2e2118"),0.05,0.5)
	var dark:=mat(Color("#b8904f") if light else Color("#221f20"),0.4,0.5)
	base(root,stone,gold,dark)
	match abs(piece):
		6:person(root,Vector3(0,0.18,0),0.98,cloth,stone,gold,skin,hair,6)
		5:person(root,Vector3(0,0.18,0),0.94,cloth,stone,gold,skin,hair,5)
		3:person(root,Vector3(0,0.18,0),0.83,cloth,stone,gold,skin,hair,3)
		1:person(root,Vector3(0,0.18,0),0.64,cloth,stone,gold,skin,hair,1)
		4:royal_elephant(root,light,stone,cloth,gold,hair)
		2:
			var horse:=mat(Color("#ddc9a2") if light else Color("#272e2c"),0.08,0.55)
			ball(root,Vector3(0,0.46,-0.02),0.25,horse,Vector3(0.62,0.73,1.27))
			for x in [-0.095,0.095]:
				rod(root,Vector3(x,0.4,-0.2),Vector3(x,0.19,-0.23),0.048,horse)
				rod(root,Vector3(x,0.45,0.12),Vector3(x,0.31,0.30),0.044,horse)
				ball(root,Vector3(x,0.30,0.30),0.042,gold,Vector3(0.8,0.55,1.3))
			rod(root,Vector3(0,0.43,0.15),Vector3(0,0.72,0.26),0.125,horse,0.085)
			ball(root,Vector3(0,0.77,0.29),0.125,horse,Vector3(0.68,1,1.1))
			ball(root,Vector3(0,0.72,0.41),0.087,horse,Vector3(0.78,0.71,1.10))
			for x in [-0.052,0.052]:
				rod(root,Vector3(x,0.86,0.27),Vector3(x,0.99,0.27),0.035,horse,0.005)
				ball(root,Vector3(x,0.81,0.39),0.015,hair)
			rod(root,Vector3(0,0.51,-0.23),Vector3(0,0.29,-0.38),0.047,hair,0.006)
			box(root,Vector3(0,0.65,-0.075),Vector3(0.26,0.055,0.27),gold)
			person(root,Vector3(0,0.60,-0.10),0.48,cloth,stone,gold,skin,hair,2)
	# Merge all equal-material primitive surfaces into one mesh surface per material.
	# Each figure remains an independent selectable/movable object.
	var groups:Dictionary={}
	_collect(root,Transform3D.IDENTITY,groups)
	var merged:=ArrayMesh.new()
	for material in groups:
		var st:SurfaceTool=groups[material]
		st.set_material(material)
		st.commit(merged)
	for child in root.get_children():child.free()
	var display:=MeshInstance3D.new();display.mesh=merged;root.add_child(display)
	if not light:root.rotation.y=PI
	return root
static func _collect(node:Node3D,transform_:Transform3D,groups:Dictionary)->void:
	for child in node.get_children():
		if not child is Node3D:continue
		var transform:Transform3D=transform_*child.transform
		if child is MeshInstance3D:
			var material:Material=child.material_override
			if not groups.has(material):
				var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);groups[material]=st
			var st:SurfaceTool=groups[material]
			for surface in range(child.mesh.get_surface_count()):
				st.append_from(child.mesh,surface,transform)
		_collect(child,transform,groups)
