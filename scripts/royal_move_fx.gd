extends Node3D
class_name RoyalMoveEffects
## One bounded, non-interactive effect group. The game position changes
## synchronously; these meshes are cosmetic and never own board squares.
var effect_tween:Tween
var effect_group:Node3D

static func motion_point(start:Vector3,finish:Vector3,t:float,lift:float)->Vector3:
	var p:=clampf(t,0.0,1.0)
	return start.lerp(finish,p)+Vector3.UP*sin(PI*p)*lift

static func move_duration(distance:float,is_knight:bool)->float:
	return clampf(0.20+distance*0.035+(0.06 if is_knight else 0.0),0.24,0.43)

static func feedback_duration(capture:bool,check:bool,finished:bool)->int:
	return 44 if finished else 29 if capture else 23 if check else 11

func clear()->void:
	if effect_tween and effect_tween.is_valid():effect_tween.kill()
	effect_tween=null
	for child in get_children():child.free()
	effect_group=null

func play(center:Vector3,capture:bool,quality:int,ghost:Node3D=null,delay:float=0.0)->void:
	clear()
	var group:=Node3D.new();add_child(group);effect_group=group
	var tone:=Color("#ffe7a0") if capture else Color("#e5c780")
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color=Color(tone.r,tone.g,tone.b,0.96)
	var torus:=TorusMesh.new();torus.inner_radius=0.28;torus.outer_radius=0.34;torus.rings=24;torus.ring_segments=5
	var halo:=MeshInstance3D.new();halo.mesh=torus;halo.material_override=material
	halo.position=center+Vector3.UP*0.035;halo.scale=Vector3(0.65,0.20,0.65);halo.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(halo);halo.hide()
	# Dark rim makes the gold pulse readable on both ivory and jade squares.
	var rim_material:=StandardMaterial3D.new();rim_material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;rim_material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	rim_material.albedo_color=Color(0.05,0.14,0.10,0.82)
	var outline:=TorusMesh.new();outline.inner_radius=0.255;outline.outer_radius=0.365;outline.rings=24;outline.ring_segments=5
	var rim:=MeshInstance3D.new();rim.mesh=outline;rim.material_override=rim_material;rim.position=center+Vector3.UP*0.029;rim.scale=halo.scale;rim.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(rim);rim.hide()
	var sparks:Array[MeshInstance3D]=[]
	if capture and quality>0:
		var jewel:=BoxMesh.new();jewel.size=Vector3(0.17,0.17,0.17)
		for i in range(6):
			var spark:=MeshInstance3D.new();spark.mesh=jewel;spark.material_override=material;spark.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			spark.position=center;spark.rotation_degrees=Vector3(35,i*60.0,45);group.add_child(spark);spark.hide();sparks.append(spark)
	if is_instance_valid(ghost):
		ghost.reparent(group,true)
		var symbol:=ghost.get_node_or_null("PieceSymbol")
		if symbol:symbol.hide()
	effect_tween=create_tween()
	if is_instance_valid(ghost):
		effect_tween.tween_property(ghost,"scale",Vector3.ONE*0.045,0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		effect_tween.parallel().tween_property(ghost,"position",ghost.position+Vector3.UP*0.24,0.18)
		effect_tween.tween_callback(ghost.hide)
		if delay>0.18:effect_tween.tween_interval(delay-0.18)
	elif delay>0.0:effect_tween.tween_interval(delay)
	effect_tween.tween_callback(func():
		halo.show();rim.show()
		for spark in sparks:spark.show()
	)
	effect_tween.tween_method(func(progress:float):
		var radius:=lerpf(1.12 if capture else 0.72,2.05 if capture else 1.50,progress)
		halo.scale=Vector3(radius,0.20,radius);rim.scale=halo.scale
		var opacity:=pow(1.0-progress,0.58)
		material.albedo_color=Color(tone.r,tone.g,tone.b,0.96*opacity)
		rim_material.albedo_color=Color(0.05,0.14,0.10,0.82*opacity)
		for i in range(sparks.size()):
			var a:=TAU*float(i)/maxi(1,sparks.size())
			var sweep:=lerpf(0.24,0.76,progress)
			sparks[i].position=center+Vector3(cos(a)*sweep,0.18+sin(PI*progress)*0.52,sin(a)*sweep)
			sparks[i].scale=Vector3.ONE*maxf(0.03,1.0-progress*0.75)
		# Debug-only isolated browser visual proof: freeze the actual capture
		# effect at mid-animation, never active during normal play.
		if capture and progress>=0.45 and OS.is_debug_build() and OS.get_cmdline_user_args().has("--fresh") and OS.get_cmdline_user_args().has("--royal-fx-frame"):
			print("ROYAL FX capture frame ",progress)
			effect_tween.pause()
	,0.0,1.0,0.42 if capture else 0.24)
	effect_tween.finished.connect(func():
		if is_instance_valid(group):group.queue_free()
		if effect_group==group:effect_group=null;effect_tween=null
	)
