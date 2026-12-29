extends Node3D
const Chess=preload("res://scripts/chess.gd")
const Figures=preload("res://scripts/pieces.gd")
const FigureMesh=preload("res://scripts/figure_mesh.gd")
const PawnPalette=preload("res://scripts/pawn_palette.gd")
const LocalAI=preload("res://scripts/ai.gd")
const Stockfish=preload("res://scripts/stockfish.gd")
const Puzzle=preload("res://scripts/puzzles.gd")
const SAVE="user://royal_match_v1.json"
const PREFS="user://royal_preferences.cfg"
const HomeScreen=preload("res://scripts/home.gd")
const Outcome=preload("res://scripts/match_outcome.gd")
const Record=preload("res://scripts/match_record.gd")
const Archive=preload("res://scripts/match_archive.gd")
const Modal=preload("res://scripts/royal_modal.gd")
const MoveEffects=preload("res://scripts/royal_move_fx.gd")
const Journey=preload("res://scripts/royal_journey.gd")
const JourneyScreen=preload("res://scripts/royal_journey_screen.gd")
var game=Chess.new()
var board_nodes:Dictionary={}
var tile_nodes:Dictionary={}
var piece_layer:Node3D
var marker_layer:Node3D
var move_effects:RoyalMoveEffects
var camera:Camera3D
var ui:Control
var hud_panels:Array[Control]=[]
var hud_origins:Dictionary={}
var bottom_panel:PanelContainer
var match_header:PanelContainer
var menu_button:Button
var ivory_card:PanelContainer
var bronze_card:PanelContainer
var ivory_role:Label
var bronze_role:Label
var ivory_state:Label
var bronze_state:Label
var match_eyebrow:Label
var result_panel:PanelContainer
var result_heading:Label
var result_detail:Label
var result_review:Button
var result_rematch:Button
var result_takeback:Button
var result_home:Button
var review_panel:PanelContainer
var review_title:Label
var review_move:Label
var review_first:Button
var review_back:Button
var review_next:Button
var review_last:Button
var review_camera:Button
var reviewing:=false
var review_position:RoyalPosition
var review_record:Dictionary={}
var review_moves:Array[String]=[]
var review_notation:Array[String]=[]
var review_ply:=0
var turn_label:Label
var status_label:Label
var clock_white:Label
var clock_black:Label
var history_label:RichTextLabel
var mode_button:Button
var camera_button:Button
var undo_button:Button
var redo_button:Button
var hint_button:Button
var claim_button:Button
var preset_selector:OptionButton
var promo_panel:PanelContainer
var promo_label:Label
var promo_buttons:Dictionary={}
var debug_label:Label
var settings_panel:PanelContainer
var settings_overlay:ColorRect
var settings_scroll:ScrollContainer
var settings_done:Button
var settings_layout_pending:=false
var settings_title:Label
var settings_subtitle:Label
var settings_sections:Array[VBoxContainer]=[]
var settings_tabs:Array[Button]=[]
var selected_settings_tab:=0
var return_to_settings:=false
var analysis_dialog:RoyalModal
var help_dialog:RoyalModal
var analysis_button:Button
var difficulty_selector:OptionButton
var ai_depth:=2
var stockfish_path:=""
var active_engine:="Local alpha-beta"
var puzzle_pack:Array=[]
var puzzle=Puzzle.new()
var puzzle_mode:=false
var puzzle_cursor:=0
var puzzle_theme_selector:OptionButton
var puzzle_button:Button
var next_puzzle_button:Button
var solved_ids:Dictionary={}
var journey_screen:RoyalJourneyScreen
var journey_crest:=""
var match_state:Dictionary={}
var puzzle_message:=""
var engine_error:=""
var engine_probe_reason:=""
var notation:Array[String]=[]
var clock_history:Array[Array]=[]
var redo_clock:Array[Array]=[]
var status_hint:=""
var selected:int=-1
var selected_moves:Array[Dictionary]=[]
var pending_promotion:Dictionary={}
var moves:Array[String]=[]
var redo_moves:Array[String]=[]
var vs_ai:=true
var camera_index:=0
var times:=[600.0,600.0]
var increment:=0
var time_limit:=600
var game_result:=""
var match_outcome:Dictionary={}
var worker:Thread
var thinking:=false
var search_kind:=""
var revision:=0
var search_revision:=0
var dirty_time:=0.0
var piece_meshes:Dictionary={}
var piece_symbol_textures:Dictionary={}
const SYMBOL_NAMES=["","pawn","knight","bishop","rook","queen","king"]
const SYMBOL_CLEARANCE:=0.15
var imported_meshes:=0
var court_objects_before:=0
var court_objects_after:=0
var court_banner_panels:=0
var court_arch_panels:=0
var court_banner_batch:MultiMeshInstance3D
var court_arch_batch:MultiMeshInstance3D
var rear_court:Node3D
var sm_gold:StandardMaterial3D
var sm_wood:StandardMaterial3D
var sm_light:StandardMaterial3D
var sm_dark:StandardMaterial3D
var sm_green:StandardMaterial3D
var sm_stone:StandardMaterial3D
var sm_arch:StandardMaterial3D
var hint_squares:Array[int]=[]
var hint_guide:RoyalHintGuide
var hint_move:Dictionary={}
var suspended:=false
var sun:DirectionalLight3D
var world_environment:Environment
var movement_tweens:Dictionary={}
var camera_tween:Tween
var shadow_mesh:QuadMesh
var shadow_material:ShaderMaterial
var quality_selector:OptionButton
var graphics_quality:=1
var reduced_motion:=false
var motion_toggle:CheckButton
var effects_enabled:=true
var haptics_enabled:=true
var effects_toggle:CheckButton
var haptics_toggle:CheckButton
var loading_layer:CanvasLayer
var loading_status:Label
var camera_initialized:=false
var last_clock_text:=["",""]
var home:Control
var new_match_dialog:RoyalModal
var at_home:=true
var match_started:=false
var match_id:=""
var match_revision:=1
var match_started_at:=""
var match_mode:="unknown"
var archive_error:=""
var save_error:=""
var result_warning:Label
var history_screen:PanelContainer
var history_rows:VBoxContainer
var history_status:Label
var history_scroll:ScrollContainer
var privacy_dialog:ColorRect
var privacy_body:PanelContainer
var privacy_scroll:ScrollContainer
var privacy_text:Label
var trust_kicker:Label
var trust_heading:Label
var trust_intro:Label
var license_selector:OptionButton
var privacy_notice:=""
var privacy_close:Button
var pgn_dialog:ColorRect
var pgn_body:PanelContainer
var pgn_text:TextEdit
var pgn_status:Label
var discard_dialog:RoyalModal
var new_match_export:Button
var warned_replace_identity:=""
var render_bench_running:=false
var art_fixture_index:=-1
var puzzle_from_home:=false
var last_tick_ms:=-1
var requested_ai:=true
var requested_limit:=600
var requested_increment:=0

func _ready()->void:
	RenderingServer.set_default_clear_color(Color("#0b1f1b"))
	if not OS.has_feature("headless") and DisplayServer.get_name()!="headless" and not OS.get_cmdline_user_args().has("--fresh"):
		_show_loading()
		await get_tree().process_frame
		await get_tree().process_frame
	_load_preferences()
	_build_world()
	_build_ui()
	_load_puzzles()
	var probe:=Stockfish.packaged_probe()
	stockfish_path=str(probe["path"]);engine_probe_reason=str(probe["reason"]);engine_error=engine_probe_reason
	if not stockfish_path.is_empty():active_engine="Stockfish 19 · awaiting handshake"
	if not OS.get_cmdline_user_args().has("--fresh"):_load_game()
	_rebuild_pieces()
	_refresh()
	_show_home()
	if is_instance_valid(loading_layer):
		loading_layer.queue_free()
		await get_tree().process_frame
	if OS.get_cmdline_user_args().has("--smoke"):
		call_deferred("_smoke")
	else:_maybe_ai()

func _mesh_mat(color:String,metal:float=0.0,rough:float=0.55)->StandardMaterial3D:
	return Figures.mat(Color(color),metal,rough)
func _stone_mat(name_:String,rough:float,normal_strength:=0.28)->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_texture=load("res://assets/materials/"+name_+"_albedo.png")
	m.normal_enabled=true;m.normal_texture=load("res://assets/materials/"+name_+"_normal.png");m.normal_scale=normal_strength
	m.roughness=rough;m.roughness_texture=load("res://assets/materials/"+name_+"_roughness.png")
	m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.uv1_triplanar=true;m.uv1_world_triplanar=true;m.uv1_scale=Vector3(0.8,0.8,0.8)
	return m
func _show_loading()->void:
	loading_layer=CanvasLayer.new();loading_layer.layer=100;add_child(loading_layer)
	var root:=Control.new();root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);loading_layer.add_child(root)
	var bg:=ColorRect.new();bg.color=Color("#0b1f1b");bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);root.add_child(bg)
	var image:=TextureRect.new();image.texture=load("res://assets/icon.png");image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;image.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP);image.offset_left=-128;image.offset_right=128;image.offset_top=300;image.offset_bottom=556;root.add_child(image)
	var title:=Label.new();title.text="ROYAL CHESS 3D";title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;title.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);title.offset_top=610;title.offset_bottom=675;title.add_theme_font_size_override("font_size",43);title.add_theme_color_override("font_color",Color("#ead4a6"));root.add_child(title)
	loading_status=Label.new();loading_status.text="PREPARING THE ROYAL COURT";loading_status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;loading_status.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE);loading_status.offset_top=698;loading_status.offset_bottom=734;loading_status.add_theme_font_size_override("font_size",19);loading_status.add_theme_color_override("font_color",Color("#d0bb8a"));root.add_child(loading_status)
	var progress:=ProgressBar.new();progress.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP);progress.offset_left=-190;progress.offset_right=190;progress.offset_top=762;progress.offset_bottom=771;progress.show_percentage=false;progress.indeterminate=true;root.add_child(progress)
func _build_shadow_material()->void:
	shadow_mesh=QuadMesh.new();shadow_mesh.size=Vector2(0.95,0.95)
	var shader:=Shader.new();shader.code="""shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment(){
	float d=length((UV-vec2(0.5))*2.0);
	ALBEDO=vec3(0.045,0.026,0.016);
	ALPHA=0.42*(1.0-smoothstep(0.35,0.94,d));
}"""
	shadow_material=ShaderMaterial.new();shadow_material.shader=shader
func _build_world()->void:
	sm_gold=_mesh_mat("#d3a34f",0.91,0.24)
	sm_wood=_mesh_mat("#4e2f20",0.05,0.43)
	sm_light=_mesh_mat("#dbc9a6",0.1,0.46)
	sm_dark=_mesh_mat("#233e37",0.1,0.4)
	sm_green=_mesh_mat("#4e705a",0.08,0.56)
	sm_stone=_mesh_mat("#907452",0.02,0.82)
	sm_arch=_mesh_mat("#c0a98c",0.01,0.76)
	var env:=WorldEnvironment.new()
	var e:=Environment.new()
	var sky_material:=ProceduralSkyMaterial.new()
	sky_material.sky_top_color=Color("#406577");sky_material.sky_horizon_color=Color("#f6c382")
	sky_material.ground_horizon_color=Color("#c39b70");sky_material.ground_bottom_color=Color("#5c4734");sky_material.sky_curve=0.18
	var sky:=Sky.new();sky.sky_material=sky_material;sky.radiance_size=Sky.RADIANCE_SIZE_128;e.sky=sky
	e.background_mode=Environment.BG_SKY
	e.ambient_light_source=Environment.AMBIENT_SOURCE_SKY;e.ambient_light_energy=0.36
	e.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode=Environment.TONE_MAPPER_AGX;e.tonemap_exposure=0.95
	env.environment=e;world_environment=e;add_child(env)
	sun=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-34,-36,0);sun.light_color=Color("#ffdbab");sun.light_energy=1.08;sun.shadow_enabled=true
	sun.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY;sun.directional_shadow_max_distance=22;sun.directional_shadow_blend_splits=true;add_child(sun)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-38,145,0);fill.light_color=Color("#afc9ea");fill.light_energy=0.26;fill.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY;add_child(fill)
	_build_shadow_material()
	# Raised board dais and sandstone royal courtyard.
	Figures.box(self,Vector3(0,-0.78,0),Vector3(24,0.5,20),sm_stone)
	var paving1:=_stone_mat("sandstone",0.80,0.11);paving1.albedo_color=Color("#d3ccc0")
	var paving2:=paving1.duplicate() as StandardMaterial3D;paving2.albedo_color=Color("#bdb5a9")
	var paving_even:Array[Vector3]=[];var paving_odd:Array[Vector3]=[]
	for x in range(-6,7):
		for z in range(-4,5):
			(paving_even if (x+z)%2==0 else paving_odd).append(Vector3(x*1.82,-0.50,z*1.82))
	_batch_boxes(paving_even,Vector3(1.79,0.04,1.79),paving1)
	_batch_boxes(paving_odd,Vector3(1.79,0.04,1.79),paving2)
	Figures.box(self,Vector3(0,-0.42,0),Vector3(9.5,0.24,9.5),sm_arch)
	Figures.box(self,Vector3(0,-0.235,0),Vector3(9.05,0.22,9.05),sm_wood)
	Figures.box(self,Vector3(0,-0.08,0),Vector3(8.7,0.13,8.7),sm_gold)
	Figures.box(self,Vector3(0,-0.01,0),Vector3(8.5,0.1,8.5),sm_wood)
	var tile_light:=_stone_mat("ivory",0.26,0.17)
	var tile_dark:=_stone_mat("jade",0.24,0.17)
	var white_tiles:Array[Vector3]=[];var green_tiles:Array[Vector3]=[]
	for rank in range(8):
		for file in range(8):
			var sq:=rank*8+file
			(white_tiles if (rank+file)%2==1 else green_tiles).append(_square_world(sq,0.065))
	_batch_boxes(white_tiles,Vector3(0.992,0.15,0.992),tile_light)
	_batch_boxes(green_tiles,Vector3(0.992,0.15,0.992),tile_dark)
	for i in range(8):
		_board_label(char(97+i),Vector3(i-3.5,0.08,4.24),0)
		_board_label(str(i+1),Vector3(-4.24,0.08,3.5-i),0)
		_board_label(char(97+i),Vector3(i-3.5,0.08,-4.24),180)
		_board_label(str(i+1),Vector3(4.24,0.08,3.5-i),180)
	for side_x in [-1.0,1.0]:
		for j in range(7):
			var z:float=-6.0+j*1.9
			_pillar(Vector3(side_x*6.6,0,z),1.35)
		Figures.box(self,Vector3(side_x*6.6,0.58,0),Vector3(0.25,0.13,13),sm_arch)
		Figures.box(self,Vector3(side_x*6.6,-0.26,0),Vector3(0.38,0.24,13),sm_arch)
		for j in range(29):
			var z:float=-6.45+j*0.45
			Figures.rod(self,Vector3(side_x*6.6,-0.1,z-0.16),Vector3(side_x*6.6,0.47,z+0.16),0.035,sm_arch)
			Figures.rod(self,Vector3(side_x*6.6,-0.1,z+0.16),Vector3(side_x*6.6,0.47,z-0.16),0.035,sm_arch)
	rear_court=Node3D.new();rear_court.name="RearCourt";add_child(rear_court)
	var arch_origins:Array[Vector3]=[]
	for i in range(5):
		var x:float=(i-2)*2.25
		_pillar(Vector3(x-1.05,0,-6.1),3.0,rear_court)
		if i==4:_pillar(Vector3(x+1.05,0,-6.1),3.0,rear_court)
		for j in range(12):
			var a:=PI*j/12
			var b:=PI*(j+1)/12
			Figures.rod(rear_court,Vector3(x+cos(a)*1.02,2.14+sin(a)*0.76,-6.1),Vector3(x+cos(b)*1.02,2.14+sin(b)*0.76,-6.1),0.1,sm_arch)
		arch_origins.append(Vector3(x,2.14,-5.98))
		Figures.box(rear_court,Vector3(x,2.9,-5.96),Vector3(0.085,0.085,0.04),sm_gold,Vector3(0,0,45))
	Figures.box(rear_court,Vector3(0,3.02,-6.1),Vector3(11.8,0.22,0.34),sm_arch)
	Figures.box(rear_court,Vector3(0,3.18,-6.1),Vector3(12.1,0.13,0.45),sm_gold)
	var banner:=_mesh_mat("#6b3b2a",0.03,0.91)
	var banner_green:=_mesh_mat("#284a3c",0.02,0.86)
	var plant:=_mesh_mat("#2f5639",0.03,0.88)
	for sx in [-1.0,1.0]:
		var x:float=sx*5.5
		Figures.rod(rear_court,Vector3(x-0.38,2.9,-5.85),Vector3(x+0.38,2.9,-5.85),0.04,sm_gold)
		Figures.box(rear_court,Vector3(x,2.30,-5.88),Vector3(0.58,1.10,0.045),banner)
		Figures.box(rear_court,Vector3(x,1.76,-5.85),Vector3(0.58,0.045,0.05),sm_gold)
		Figures.box(rear_court,Vector3(x,2.26,-5.84),Vector3(0.07,0.64,0.02),sm_gold)
		for z in [-4.7,3.8]:
			Figures.cylinder(self,Vector3(x,-0.20,z),0.28,0.21,0.43,sm_wood)
			Figures.cylinder(self,Vector3(x,0.03,z),0.30,0.27,0.065,sm_gold)
			for i in range(7):
				var a:=TAU*i/7.0
				Figures.rod(self,Vector3(x,0.05,z),Vector3(x+cos(a)*0.39,0.56,z+sin(a)*0.39),0.05,plant,0.008)
	var panel_origins:Array[Vector3]=[]
	for i in range(4):
		var x:float=(i-1.5)*2.25
		Figures.box(rear_court,Vector3(x,0.62,-6.22),Vector3(1.72,1.48,0.12),banner_green)
		Figures.box(rear_court,Vector3(x,1.31,-6.13),Vector3(1.77,0.065,0.17),sm_gold)
		panel_origins.append(Vector3(x,0.61,-6.154))
	_batch_royal_banners(panel_origins)
	_batch_arch_inlay(arch_origins)
	_batch_static_court()
	_batch_static_court(rear_court)
	piece_layer=Node3D.new();add_child(piece_layer)
	marker_layer=Node3D.new();add_child(marker_layer)
	move_effects=MoveEffects.new();add_child(move_effects)
	camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.keep_aspect=Camera3D.KEEP_WIDTH;camera.size=10.6
	add_child(camera);_set_camera()
	for p in range(-6,7):
		if p==0:continue
		var side_name:="ivory" if p>0 else "bronze"
		var figure_name:String=SYMBOL_NAMES[absi(p)]
		piece_symbol_textures[p]=load("res://assets/symbols/%s_%s.svg"%[side_name,figure_name]) as Texture2D
		var path:="res://assets/figures/indian/%s_%s.glb"%[side_name,figure_name]
		if ResourceLoader.exists(path):
			var scene:=load(path) as PackedScene
			if scene:
				var figure:=scene.instantiate()
				var model:=FigureMesh.flatten(figure)
				if model!=null:
					piece_meshes[p]=_polish_mesh(model,p);imported_meshes+=1
					if absi(p)==1 and not (OS.is_debug_build() and OS.get_cmdline_user_args().has("--pawn-baseline")):
						piece_meshes[p]=PawnPalette.consolidate(piece_meshes[p])
				else:push_warning("Unsupported static figure: "+path+"; using complete fallback.")
				figure.free()
		if not piece_meshes.has(p):
			var fallback:=Figures.make(p)
			var child:MeshInstance3D=fallback.get_child(0)
			piece_meshes[p]=child.mesh
			fallback.free()
func _batch_boxes(positions:Array[Vector3],size_:Vector3,mat:Material)->void:
	var box:=BoxMesh.new();box.size=size_;box.material=mat
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=box;mm.instance_count=positions.size()
	for idx in range(positions.size()):mm.set_instance_transform(idx,Transform3D(Basis.IDENTITY,positions[idx]))
	var instance:=MultiMeshInstance3D.new();instance.multimesh=mm;add_child(instance)
func _batch_royal_banners(positions:Array[Vector3])->void:
	# One instanced front-face material for four original embroidered panels.
	# The existing green boxes provide thickness and backfaces; trim is
	# separate static geometry. No additional shadow pass for the decals.
	var cloth:=StandardMaterial3D.new()
	cloth.albedo_texture=load("res://assets/materials/royal_banner.svg")
	cloth.roughness=0.87;cloth.metallic=0.02
	cloth.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var face:=QuadMesh.new();face.size=Vector2(1.6,1.31);face.material=cloth
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=face;mm.instance_count=positions.size()
	for i in positions.size():mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,positions[i]))
	var batch:=MultiMeshInstance3D.new();batch.name="RoyalBannerPanels";batch.multimesh=mm;batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;rear_court.add_child(batch)
	court_banner_panels=positions.size();court_banner_batch=batch
func _batch_arch_inlay(positions:Array[Vector3])->void:
	# A shallow carved ribbon is enough at the front of each arch. One
	# instanced surface instead of 60 tubular segments and their shadows.
	var vertices:=PackedVector3Array();var normals:=PackedVector3Array();var indices:=PackedInt32Array()
	var segments:=24
	for i in range(segments+1):
		var a:=PI*float(i)/segments
		vertices.append(Vector3(cos(a)*1.055,sin(a)*0.795,0))
		vertices.append(Vector3(cos(a)*0.985,sin(a)*0.725,0))
		normals.append(Vector3.BACK);normals.append(Vector3.BACK)
		if i<segments:
			var j:=i*2
			indices.append_array(PackedInt32Array([j,j+1,j+2,j+2,j+1,j+3]))
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices;arrays[Mesh.ARRAY_NORMAL]=normals;arrays[Mesh.ARRAY_INDEX]=indices
	var ribbon:=ArrayMesh.new();ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	ribbon.surface_set_material(0,_mesh_mat("#a07846",0.42,0.52))
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=ribbon;mm.instance_count=positions.size()
	for i in positions.size():mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,positions[i]))
	var batch:=MultiMeshInstance3D.new();batch.name="RoyalArchInlay";batch.multimesh=mm;batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;rear_court.add_child(batch)
	court_arch_panels=positions.size();court_arch_batch=batch
func _batch_static_court(parent:Node3D=null)->void:
	var region:Node3D=self if parent==null else parent
	# Batch repeated architectural primitives without changing the geometry,
	# materials, per-instance transforms or playable piece nodes. The court
	# is grouped by visibility region, so grouping avoids draw submission
	# overhead rather than trading away useful spatial culling.
	var groups:Dictionary={}
	for child in region.get_children():
		if child is not MeshInstance3D:continue
		var mesh_:Mesh=child.mesh
		var shape_key:=""
		if mesh_ is BoxMesh:
			shape_key="box/%.5f/%.5f/%.5f"%[mesh_.size.x,mesh_.size.y,mesh_.size.z]
		elif mesh_ is CylinderMesh:
			shape_key="cyl/%.5f/%.5f/%.5f/%d/%d"%[mesh_.top_radius,mesh_.bottom_radius,mesh_.height,mesh_.radial_segments,mesh_.rings]
		else:continue
		court_objects_before+=1
		var key:=str(child.material_override.get_instance_id())+"/"+shape_key
		if not groups.has(key):groups[key]=[]
		groups[key].append(child)
	for group in groups.values():
		if group.size()<2:
			court_objects_after+=1;continue
		var first:MeshInstance3D=group[0]
		var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=first.mesh;mm.instance_count=group.size()
		for i in range(group.size()):mm.set_instance_transform(i,group[i].transform)
		var batch:=MultiMeshInstance3D.new();batch.multimesh=mm;batch.material_override=first.material_override;batch.cast_shadow=first.cast_shadow;region.add_child(batch)
		for node in group:node.free()
		court_objects_after+=1

func _pillar(p:Vector3,h:float,parent:Node3D=null)->void:
	var region:Node3D=self if parent==null else parent
	Figures.box(region,p+Vector3(0,-0.03,0),Vector3(0.4,0.2,0.4),sm_arch)
	Figures.cylinder(region,p+Vector3(0,h*0.5,0),0.13,0.17,h,sm_arch)
	Figures.cylinder(region,p+Vector3(0,h-0.08,0),0.2,0.13,0.16,sm_gold)
	Figures.box(region,p+Vector3(0,h,0),Vector3(0.35,0.14,0.35),sm_arch)
	if h>2.5:
		Figures.cylinder(region,p+Vector3(0,0.18,0),0.19,0.19,0.055,sm_gold)
		Figures.cylinder(region,p+Vector3(0,h-0.31,0),0.16,0.16,0.045,sm_gold)
func _board_label(text_:String,p:Vector3,rotation_:float)->void:
	var l:=Label3D.new();l.text=text_;l.font_size=30;l.pixel_size=0.0045;l.modulate=Color("#f3d49b")
	l.position=p;l.rotation_degrees=Vector3(-90,rotation_,0);add_child(l)
func _square_world(sq:int,y:float=0.142)->Vector3:
	return Vector3(sq%8-3.5,y,3.5-sq/8)
func _polish_mesh(original:Mesh,p:int)->Mesh:
	var polished:=original.duplicate() as Mesh
	for i in range(polished.get_surface_count()):
		var src:=polished.surface_get_material(i) as StandardMaterial3D
		if src==null:continue
		var mat:=src.duplicate() as StandardMaterial3D
		if mat.metallic>0.5:
			mat.metallic=0.90;mat.roughness=clampf(mat.roughness,0.23,0.33)
		elif mat.roughness<0.45:
			mat.roughness=0.28
		if p<0:
			mat.rim_enabled=true;mat.rim=0.18;mat.rim_tint=0.45
		polished.surface_set_material(i,mat)
	return polished
func _set_camera()->void:
	# The rear colonnade is behind the board in Court; when viewing from
	# South it becomes a foreground obstruction. Hide that region (not the
	# side balustrades or game pieces/shadows) for a clear playable board.
	if is_instance_valid(rear_court):rear_court.visible=camera_index!=2
	# Front-facing decoration has no role in the overhead tactical view.
	if is_instance_valid(court_banner_batch):court_banner_batch.visible=camera_index!=1
	if is_instance_valid(court_arch_batch):court_arch_batch.visible=camera_index!=1
	var positions:=[Vector3(1.4,10.1,13.8),Vector3(0,16,0.01),Vector3(0,10.1,-13.8)]
	var target:=Vector3(0,0.12,0)
	var destination:Vector3=positions[camera_index]
	var target_basis:=Basis.looking_at((target-destination).normalized(),Vector3.UP if camera_index!=1 else Vector3(0,0,-1))
	var desired_size:float=(9.7 if camera_index==0 else 9.35)*maxf(1.0,get_viewport().get_visible_rect().size.x/720.0)
	if camera_tween and camera_tween.is_valid():camera_tween.kill()
	if not camera_initialized or reduced_motion or DisplayServer.get_name()=="headless":
		camera.position=destination;camera.basis=target_basis;camera.size=desired_size
	else:
		camera_tween=create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		camera_tween.tween_property(camera,"position",destination,0.45)
		camera_tween.tween_property(camera,"quaternion",target_basis.get_rotation_quaternion(),0.45)
		camera_tween.tween_property(camera,"size",desired_size,0.45)
	camera_initialized=true
	camera.make_current()
	if camera_button:camera_button.text=["Court","Tactical","South"][camera_index]
	if review_camera:review_camera.text=["Court","Tactical","South"][camera_index]
	_sync_piece_symbols()
func _load_preferences()->void:
	if OS.get_cmdline_user_args().has("--fresh"):return
	var cfg:=ConfigFile.new()
	if cfg.load(PREFS)!=OK:return
	var value:Variant=cfg.get_value("graphics","quality",1)
	if value is int:graphics_quality=clampi(value,0,2)
	var motion:Variant=cfg.get_value("graphics","reduced_motion",false)
	if motion is bool:reduced_motion=motion
	var effects:Variant=cfg.get_value("graphics","move_effects",true)
	if effects is bool:effects_enabled=effects
	var haptics:Variant=cfg.get_value("controls","haptics",true)
	if haptics is bool:haptics_enabled=haptics
	var crest:Variant=cfg.get_value("journey","crest","")
	if crest is String and crest.length()<=64:journey_crest=crest
func _save_preferences()->void:
	if OS.get_cmdline_user_args().has("--fresh") or OS.get_cmdline_user_args().has("--smoke"):return
	var cfg:=ConfigFile.new();cfg.set_value("graphics","quality",graphics_quality);cfg.set_value("graphics","reduced_motion",reduced_motion);cfg.set_value("graphics","move_effects",effects_enabled);cfg.set_value("controls","haptics",haptics_enabled);cfg.set_value("journey","crest",journey_crest)
	# Replace only after a complete write.
	if cfg.save(PREFS+".tmp")==OK:DirAccess.rename_absolute(ProjectSettings.globalize_path(PREFS+".tmp"),ProjectSettings.globalize_path(PREFS))
func _quality_chosen(i:int)->void:
	_apply_quality(i);_save_preferences()
func _motion_chosen(enabled:bool)->void:
	reduced_motion=enabled
	if enabled:
		_stop_motion();_set_camera()
	_save_preferences()
func _effects_chosen(enabled:bool)->void:
	effects_enabled=enabled
	if not enabled and is_instance_valid(move_effects):move_effects.clear()
	_save_preferences()
func _haptics_chosen(enabled:bool)->void:
	haptics_enabled=enabled
	_save_preferences()
func _can_animate()->bool:
	return not reduced_motion and DisplayServer.get_name()!="headless" and not (OS.get_cmdline_user_args().has("--smoke"))
func _feedback(capture:bool,check:bool,finished:bool)->void:
	if haptics_enabled and OS.get_name()=="Android" and not suspended and not at_home and not reviewing and not OS.get_cmdline_user_args().has("--smoke"):
		Input.vibrate_handheld(MoveEffects.feedback_duration(capture,check,finished))
func _apply_quality(i:int)->void:
	graphics_quality=i
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if i==0 else Viewport.MSAA_2X
	sun.shadow_enabled=i>0
	sun.directional_shadow_max_distance=22.0 if i==1 else 25.0
	# Compatibility renderer uses native resolution; no unsupported SSAO/SSR or renderer switching.
func _panel_style(bg:Color,border:Color,rounding:int=14)->StyleBoxFlat:
	var st:=StyleBoxFlat.new();st.bg_color=bg;st.border_color=border
	st.set_border_width_all(1);st.set_corner_radius_all(rounding);st.anti_aliasing=true
	st.content_margin_left=14;st.content_margin_right=14;st.content_margin_top=10;st.content_margin_bottom=10
	return st
func _label(parent:Node,text_:String,size_:int,color:Color=Color("#f4e5c8"))->Label:
	var l:=Label.new();l.text=text_;l.add_theme_font_size_override("font_size",size_);l.add_theme_color_override("font_color",color)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(l);return l
func _button(parent:Node,text_:String,callback:Callable)->Button:
	var b:=Button.new();b.text=text_;b.focus_mode=Control.FOCUS_NONE;b.custom_minimum_size=Vector2(0,82);b.add_theme_font_size_override("font_size",26)
	var normal:=_panel_style(Color("#24463a"),Color("#78907a"),26);normal.border_width_bottom=3;normal.shadow_color=Color(0,0,0,0.25);normal.shadow_size=3;normal.shadow_offset=Vector2(0,2)
	b.add_theme_stylebox_override("normal",normal)
	b.add_theme_stylebox_override("hover",_panel_style(Color("#37584a"),Color("#d7b06a"),24))
	b.add_theme_stylebox_override("pressed",_panel_style(Color("#745d38"),Color("#edbd71"),24))
	b.add_theme_stylebox_override("disabled",_panel_style(Color("#1d3028"),Color("#45594c"),24))
	b.add_theme_color_override("font_color",Color("#f2e7cf"));b.add_theme_color_override("font_disabled_color",Color("#87998d"))
	parent.add_child(b);b.pressed.connect(callback);return b
func _action_icon(button:Button,name_:String)->void:
	button.icon=load("res://assets/ui/"+name_+".svg");button.expand_icon=true;button.add_theme_constant_override("icon_max_width",28);button.add_theme_constant_override("h_separation",7)
func _ui_panel(rect:Rect2,bg:Color=Color(0.055,0.10,0.08,0.94))->PanelContainer:
	var p:=PanelContainer.new();p.position=rect.position;p.size=rect.size
	p.add_theme_stylebox_override("panel",_panel_style(bg,Color("#9d8557"),24));ui.add_child(p);hud_panels.append(p);hud_origins[p]=rect.position
	return p
func _build_player_card(card:PanelContainer,side_:int)->void:
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",12);card.add_child(row)
	var emblem:=TextureRect.new();emblem.texture=load("res://assets/symbols/%s_king.svg"%("ivory" if side_==1 else "bronze"))
	emblem.custom_minimum_size=Vector2(55,55);emblem.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;emblem.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;row.add_child(emblem)
	var info:=VBoxContainer.new();info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;info.add_theme_constant_override("separation",0);row.add_child(info)
	var role:=_label(info,"IVORY" if side_==1 else "BRONZE",26,Color("#f4e5c8"));role.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var state:=_label(info,"Waiting",22,Color("#c4d1c6"));state.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	var clock:=_label(row,"10:00",40,Color("#f4e5c8"));clock.custom_minimum_size.x=145;clock.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	if side_==1:ivory_role=role;ivory_state=state;clock_white=clock
	else:bronze_role=role;bronze_state=state;clock_black=clock

func _refresh_player_cards(final_clocks:bool)->void:
	var counts:=[0,0]
	for v in (review_position if reviewing else game).board:
		if v>0:counts[0]+=1
		elif v<0:counts[1]+=1
	var displayed_mode:String=review_record.mode if reviewing else "ai" if vs_ai else "local"
	ivory_role.text="IVORY  ·  "+Record.role(displayed_mode,1)
	bronze_role.text="BRONZE  ·  "+Record.role(displayed_mode,-1)
	if puzzle_mode:
		ivory_role.text="IVORY  ·  Practice";bronze_role.text="BRONZE  ·  Practice"
	for side_ in [1,-1]:
		var active:bool=not final_clocks and game_result=="" and game.side==side_
		var state:Label=ivory_state if side_==1 else bronze_state
		var card:PanelContainer=ivory_card if side_==1 else bronze_card
		var captured:int=16-counts[1 if side_==1 else 0]
		var phase:="SOLVED" if puzzle_mode and puzzle.solved else "FINAL CLOCK" if final_clocks or game_result!="" else "THINKING" if active and thinking and vs_ai and side_==-1 else "TO MOVE" if active else "WAITING"
		state.text=phase+("  •  Captured %d"%captured if not puzzle_mode else "  •  %d solved"%solved_ids.size())
		var style:=_panel_style(Color("#14392c") if active else Color("#0b201b"),Color("#e8bd70") if active else Color("#4a6150"),24)
		style.border_width_left=5 if active else 1;style.shadow_color=Color(0,0,0,0.28);style.shadow_size=5;style.shadow_offset=Vector2(0,3)
		card.add_theme_stylebox_override("panel",style)

func _build_ui()->void:
	var canvas:=CanvasLayer.new();add_child(canvas)
	ui=Control.new();ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.mouse_filter=Control.MOUSE_FILTER_IGNORE;canvas.add_child(ui)
	hint_guide=preload("res://scripts/hint_guide.gd").new();ui.add_child(hint_guide);hint_guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Board-first portrait layout: Bronze above, Ivory below. No heuristic
	# win bar; engine evaluation is available via the explicitly named Analysis.
	match_header=_ui_panel(Rect2(18,18,684,92),Color("#0c211b"))
	var head:=HBoxContainer.new();head.add_theme_constant_override("separation",14);match_header.add_child(head)
	var cc:=VBoxContainer.new();cc.size_flags_horizontal=Control.SIZE_EXPAND_FILL;cc.add_theme_constant_override("separation",1);head.add_child(cc)
	match_eyebrow=_label(cc,"ROYAL CHESS  ·  INDIAN COURT",22,Color("#d6bc85"));match_eyebrow.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	turn_label=_label(cc,"Ivory to move",32);turn_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	menu_button=_button(head,"Menu",_toggle_settings);menu_button.custom_minimum_size=Vector2(156,70);_action_icon(menu_button,"menu")
	bronze_card=_ui_panel(Rect2(18,120,684,96));_build_player_card(bronze_card,-1)
	ivory_card=_ui_panel(Rect2(18,1030,684,96));_build_player_card(ivory_card,1)
	var bottom:=_ui_panel(Rect2(18,1134,684,128),Color("#0c211b"));bottom_panel=bottom
	var dock:=VBoxContainer.new();dock.add_theme_constant_override("separation",8);bottom.add_child(dock)
	var info:=HBoxContainer.new();info.add_theme_constant_override("separation",8);dock.add_child(info)
	status_label=_label(info,"Playing",23,Color("#eed4a3"));status_label.size_flags_horizontal=Control.SIZE_EXPAND_FILL;status_label.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	history_label=RichTextLabel.new();history_label.bbcode_enabled=false;history_label.fit_content=false;history_label.scroll_active=false;history_label.custom_minimum_size=Vector2(184,29)
	history_label.add_theme_font_size_override("normal_font_size",22);info.add_child(history_label)
	var actions:=HBoxContainer.new();actions.add_theme_constant_override("separation",9);dock.add_child(actions)
	undo_button=_button(actions,"Undo",_undo)
	hint_button=_button(actions,"Hint",_hint)
	analysis_button=_button(actions,"Analysis",_analysis)
	next_puzzle_button=_button(actions,"Next",_next_puzzle);next_puzzle_button.hide()
	camera_button=_button(actions,"Court",_cycle_camera)
	for child in actions.get_children():
		child.size_flags_horizontal=Control.SIZE_EXPAND_FILL;child.custom_minimum_size.y=76
		child.add_theme_font_size_override("font_size",24)
	for pair in [[undo_button,"undo"],[hint_button,"hint"],[analysis_button,"analysis"],[camera_button,"court"],[next_puzzle_button,"next"]]:_action_icon(pair[0],pair[1])
	# Redo, draw, home and detailed settings move into the dedicated modal.
	# Read-only replay has its own dock, never the live move/undo controls.
	review_panel=_ui_panel(Rect2(18,1034,684,228),Color("#0c211b"))
	var review_dock:=VBoxContainer.new();review_dock.add_theme_constant_override("separation",5);review_panel.add_child(review_dock)
	review_title=_label(review_dock,"Final result",24,Color("#f0d19a"));review_title.hide()
	review_move=_label(review_dock,"Starting position",20,Color("#bbd2bd"))
	var navigation:=HBoxContainer.new();navigation.add_theme_constant_override("separation",8);review_dock.add_child(navigation)
	review_first=_button(navigation,"First",_seek_review.bind(0))
	review_back=_button(navigation,"Back",func():_seek_review(review_ply-1))
	review_next=_button(navigation,"Next",func():_seek_review(review_ply+1))
	review_last=_button(navigation,"Last",func():_seek_review(review_moves.size()))
	for child in navigation.get_children():child.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var review_actions:=HBoxContainer.new();review_dock.add_child(review_actions)
	review_camera=_button(review_actions,["Court","Tactical","South"][camera_index],_cycle_camera)
	_button(review_actions,"PGN / Copy",_show_review_pgn)
	_button(review_actions,"Home",_go_home)
	for child in review_actions.get_children():child.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	review_panel.hide()
	# A purpose-built result card replaces the live controls, with explicit
	# casual takeback as a separate action from immutable Review.
	result_panel=_ui_panel(Rect2(18,1034,684,228),Color("#112b22"))
	var rd:=VBoxContainer.new();rd.alignment=BoxContainer.ALIGNMENT_CENTER;rd.add_theme_constant_override("separation",7);result_panel.add_child(rd)
	result_heading=_label(rd,"MATCH COMPLETE",23,Color("#f0d19a"));result_heading.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_heading.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	result_detail=_label(rd,"",20,Color("#d8e2cf"));result_detail.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_detail.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	result_warning=_label(rd,"",18,Color("#f5bd83"));result_warning.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS;result_warning.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;result_warning.hide()
	var ra:=HBoxContainer.new();ra.add_theme_constant_override("separation",8);rd.add_child(ra)
	result_review=_button(ra,"Review",_open_review)
	_button(ra,"Copy PGN",_show_current_pgn)
	result_rematch=_button(ra,"Rematch",_request_same_mode)
	result_takeback=_button(ra,"Take back",_undo);result_home=_button(ra,"Home",_go_home)
	for child in ra.get_children():
		child.add_theme_font_size_override("font_size",19)
	result_review.add_theme_stylebox_override("normal",_panel_style(Color("#d9b169"),Color("#f3d594"),26))
	result_review.add_theme_color_override("font_color",Color("#251b0d"))
	for child in ra.get_children():child.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	result_panel.hide()
	# A full-screen dimming layer makes Settings a true modal, independent
	# of the live HUD and the board's touch targets. Header and close stay
	# pinned; only the content scrolls.
	settings_overlay=ColorRect.new();settings_overlay.color=Color(0.012,0.025,0.02,0.88);settings_overlay.mouse_filter=Control.MOUSE_FILTER_STOP;ui.add_child(settings_overlay)
	settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_panel=PanelContainer.new();settings_panel.mouse_filter=Control.MOUSE_FILTER_STOP
	settings_panel.add_theme_stylebox_override("panel",_panel_style(Color("#102a22"),Color("#d1b078"),32));settings_overlay.add_child(settings_panel)
	var settings_root:=VBoxContainer.new();settings_root.add_theme_constant_override("separation",14);settings_panel.add_child(settings_root)
	_label(settings_root,"ROYAL CHESS  ·  MATCH MENU",21,Color("#d6b77b"))
	settings_title=_label(settings_root,"Match settings",40)
	settings_subtitle=_label(settings_root,"Customize your match",28,Color("#c8d5c9"));settings_subtitle.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var tabs:=HBoxContainer.new();tabs.add_theme_constant_override("separation",9);settings_root.add_child(tabs)
	for i in range(3):
		var tab:=_button(tabs,["Match","Display","Help"][i],_settings_tab.bind(i));tab.size_flags_horizontal=Control.SIZE_EXPAND_FILL;tab.custom_minimum_size.y=68
		settings_tabs.append(tab)
	settings_scroll=ScrollContainer.new();settings_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;settings_scroll.follow_focus=true;settings_scroll.scroll_deadzone=14;settings_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;settings_root.add_child(settings_scroll)
	var pages:=VBoxContainer.new();pages.size_flags_horizontal=Control.SIZE_EXPAND_FILL;settings_scroll.add_child(pages)
	for i in range(3):
		var page:=VBoxContainer.new();page.size_flags_horizontal=Control.SIZE_EXPAND_FILL;page.add_theme_constant_override("separation",13);pages.add_child(page);settings_sections.append(page)
	var settings:=settings_sections[0]
	_label(settings,"MATCH ACTIONS",30,Color("#d6b77b"))
	var match_actions:=HBoxContainer.new();match_actions.add_theme_constant_override("separation",12);settings.add_child(match_actions)
	redo_button=_button(match_actions,"Redo",func():_set_settings_visible(false);_redo())
	claim_button=_button(match_actions,"Claim draw",func():_set_settings_visible(false);_claim_draw())
	_button(match_actions,"Home",func():_set_settings_visible(false);_go_home())
	for action in match_actions.get_children():action.size_flags_horizontal=Control.SIZE_EXPAND_FILL;action.add_theme_font_size_override("font_size",28)
	_label(settings,"GAME",30,Color("#d6b77b"))
	mode_button=_button(settings,"Mode · Vs local AI",_toggle_mode)
	_label(settings,"Opponent difficulty",30,Color("#d1e0d4"))
	difficulty_selector=OptionButton.new();_style_option(difficulty_selector)
	for x in ["Beginner · depth 1","Club · depth 2","Challenging · depth 3"]:difficulty_selector.add_item(x)
	difficulty_selector.select(1);settings.add_child(difficulty_selector);difficulty_selector.item_selected.connect(func(i:int):ai_depth=i+1;_save_game())
	_label(settings,"Time control (starts a new match)",30,Color("#d1e0d4"))
	preset_selector=OptionButton.new();_style_option(preset_selector)
	for x in ["Rapid · 10 min","Blitz · 3+2","Classical · 30 min","Untimed"]:preset_selector.add_item(x)
	settings.add_child(preset_selector);preset_selector.item_selected.connect(_preset)
	_button(settings,"New match",_request_same_mode)
	puzzle_button=_button(settings,"Offline puzzles",_toggle_puzzles)
	_label(settings,"Puzzle theme",30,Color("#d1e0d4"))
	puzzle_theme_selector=OptionButton.new();_style_option(puzzle_theme_selector)
	for theme in ["Mate in 1","Mate in 2","Fork","Pin","Skewer"]:puzzle_theme_selector.add_item(theme)
	settings.add_child(puzzle_theme_selector);puzzle_theme_selector.item_selected.connect(_puzzle_theme)
	settings=settings_sections[1]
	_label(settings,"DISPLAY",30,Color("#d6b77b"))
	_label(settings,"Graphics quality",30,Color("#d1e0d4"))
	quality_selector=OptionButton.new();_style_option(quality_selector)
	for quality in ["Battery saver","Balanced · 2x MSAA","High · extended shadows"]:quality_selector.add_item(quality)
	quality_selector.select(graphics_quality);settings.add_child(quality_selector);quality_selector.item_selected.connect(_quality_chosen)
	_apply_quality(graphics_quality)
	motion_toggle=CheckButton.new();motion_toggle.text="Reduce motion";motion_toggle.button_pressed=reduced_motion;motion_toggle.custom_minimum_size.y=78;motion_toggle.add_theme_font_size_override("font_size",30);settings.add_child(motion_toggle);motion_toggle.toggled.connect(_motion_chosen)
	effects_toggle=CheckButton.new();effects_toggle.text="Move & capture effects";effects_toggle.button_pressed=effects_enabled;effects_toggle.custom_minimum_size.y=78;effects_toggle.add_theme_font_size_override("font_size",30);settings.add_child(effects_toggle);effects_toggle.toggled.connect(_effects_chosen)
	haptics_toggle=CheckButton.new();haptics_toggle.text="Vibration feedback";haptics_toggle.button_pressed=haptics_enabled;haptics_toggle.custom_minimum_size.y=78;haptics_toggle.add_theme_font_size_override("font_size",30);settings.add_child(haptics_toggle);haptics_toggle.toggled.connect(_haptics_chosen)
	_label(settings,"Reduced motion disables movement and effects. Vibration is optional.",24,Color("#bad0bd")).autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	settings=settings_sections[2]
	_label(settings,"ABOUT & HELP",30,Color("#d6b77b"))
	_button(settings,"Controls / help",_show_help)
	_button(settings,"Privacy & local data",_show_privacy)
	_button(settings,"Engine licenses",_show_credits)
	debug_label=_label(settings,"Local alpha-beta · offline",22,Color("#c3d3bf"));debug_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var settings_close:=_button(settings_root,"Done",func():_set_settings_visible(false));settings_done=settings_close
	settings_close.add_theme_stylebox_override("normal",_panel_style(Color("#e0b76b"),Color("#f4d89c"),26));settings_close.add_theme_color_override("font_color",Color("#19271f"))
	for section in settings_sections:
		for child in section.get_children():
			if child is Button and not child is OptionButton and not child is CheckButton:child.add_theme_font_size_override("font_size",30)
			if child is Label:child.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	for tab in settings_tabs:tab.add_theme_font_size_override("font_size",29)
	settings_close.add_theme_font_size_override("font_size",30)
	_settings_tab(0)
	_set_settings_visible(false)
	analysis_dialog=Modal.new(false);analysis_dialog.title="Position analysis";ui.add_child(analysis_dialog)
	help_dialog=Modal.new(false);help_dialog.title="How to play"
	help_dialog.dialog_text="Make a move\nTap a figurine, then tap a highlighted legal square.\n\nFind a good move\nHint highlights a recommended move. Analysis explains the local engine recommendation and evaluation.\n\nChange the view\nCourt, Tactical and South let you choose the best board angle. Gold symbols identify Ivory and blue symbols identify Bronze.\n\nPuzzles\nHint highlights the validated puzzle solution.\n\nAll gameplay stays offline."
	ui.add_child(help_dialog);help_dialog.closed.connect(_restore_settings)
	promo_panel=_ui_panel(Rect2(36,500,648,175));var pv:=VBoxContainer.new();promo_panel.add_child(pv);promo_label=_label(pv,"Promote pawn",29)
	var pb:=HBoxContainer.new();pv.add_child(pb)
	for p in [Chess.Q,Chess.R,Chess.B,Chess.N]:
		var bn:=_button(pb,["","","Knight","Bishop","Rook","Queen"][p],_promote.bind(p));bn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		promo_buttons[p]=bn;bn.icon=load("res://assets/symbols/ivory_%s.svg"%SYMBOL_NAMES[p]);bn.expand_icon=true;bn.add_theme_constant_override("icon_max_width",36);bn.add_theme_font_size_override("font_size",17)
	promo_panel.hide()
	home=HomeScreen.new();ui.add_child(home);ui.move_child(home,0)
	home.play_ai.connect(_request_new_match.bind(true));home.play_local.connect(_request_new_match.bind(false))
	home.continue_match.connect(_continue_match);home.puzzles.connect(_toggle_puzzles);home.settings.connect(_toggle_settings);home.history.connect(_show_history);home.journey.connect(_show_journey)
	_build_history_ui()
	journey_screen=JourneyScreen.new();ui.add_child(journey_screen)
	journey_screen.closed.connect(func():journey_screen.hide())
	journey_screen.practice.connect(_journey_practice)
	journey_screen.crest_selected.connect(_journey_crest_chosen)
	new_match_dialog=Modal.new(true);new_match_dialog.title="Start a new match?";new_match_dialog.dialog_autowrap=true
	new_match_dialog.dialog_text="This replaces the current saved match. Your puzzle progress is kept."
	new_match_dialog.ok_button_text="Start new";new_match_dialog.confirmed.connect(_start_requested_match);ui.add_child(new_match_dialog)
	new_match_export=new_match_dialog.add_button("Export PGN",true,"export");new_match_dialog.custom_action.connect(func(_action:String):new_match_dialog.hide();warned_replace_identity="";_show_current_pgn())
	new_match_dialog.canceled.connect(func():warned_replace_identity="")
	discard_dialog=Modal.new(true);discard_dialog.title="Take back this result?";discard_dialog.dialog_autowrap=true
	discard_dialog.ok_button_text="Take back anyway";discard_dialog.confirmed.connect(_undo_confirmed);ui.add_child(discard_dialog)
	discard_dialog.add_button("Export PGN",true,"export");discard_dialog.custom_action.connect(func(_action:String):discard_dialog.hide();_show_current_pgn())
	# A themed, touch-sized export sheet instead of the tiny default Window
	# dialog. The dim overlay intercepts all touches outside the sheet.
	pgn_dialog=ColorRect.new();pgn_dialog.color=Color(0.015,0.035,0.025,0.78);pgn_dialog.mouse_filter=Control.MOUSE_FILTER_STOP;ui.add_child(pgn_dialog)
	pgn_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pgn_body=PanelContainer.new();pgn_body.add_theme_stylebox_override("panel",_panel_style(Color("#10291f"),Color("#c9a66b"),20));pgn_dialog.add_child(pgn_body)
	var pg:=VBoxContainer.new();pg.add_theme_constant_override("separation",12);pgn_body.add_child(pg)
	_label(pg,"ROYAL CHESS  ·  EXPORT",18,Color("#c9ab78"))
	_label(pg,"Portable Game Notation",30)
	pgn_status=_label(pg,"Select the text or tap Copy PGN.",21,Color("#d8e2cf"));pgn_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	pgn_text=TextEdit.new();pgn_text.add_theme_font_size_override("font_size",25)
	var editor_style:=_panel_style(Color("#071b15"),Color("#506b55"),10)
	pgn_text.add_theme_stylebox_override("normal",editor_style);pgn_text.add_theme_stylebox_override("read_only",editor_style)
	pgn_text.add_theme_color_override("font_color",Color("#f4e5c8"));pgn_text.add_theme_color_override("font_readonly_color",Color("#f4e5c8"))
	pgn_text.add_theme_color_override("selection_color",Color("#705933"));pgn_text.add_theme_color_override("font_selected_color",Color("#ffffff"))
	pgn_text.editable=false;pgn_text.wrap_mode=TextEdit.LINE_WRAPPING_BOUNDARY;pgn_text.size_flags_vertical=Control.SIZE_EXPAND_FILL;pg.add_child(pgn_text)
	var export_actions:=HBoxContainer.new();export_actions.add_theme_constant_override("separation",12);pg.add_child(export_actions)
	var copy:=_button(export_actions,"Copy PGN",_copy_pgn);copy.add_theme_stylebox_override("normal",_panel_style(Color("#d9b169"),Color("#f3d594"),26));copy.add_theme_color_override("font_color",Color("#251b0d"))
	_button(export_actions,"Close",func():pgn_dialog.hide())
	for button in export_actions.get_children():button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	pgn_dialog.hide()
	_build_privacy_ui()
	ui.resized.connect(_layout_portrait)
	_layout_portrait()
func _build_privacy_ui()->void:
	# The notice is bundled as offline text; no external connection is
	# needed to read it. A future production release must also link its
	# approved public policy and contact details.
	privacy_dialog=ColorRect.new();privacy_dialog.color=Color(0.015,0.035,0.025,0.85);privacy_dialog.mouse_filter=Control.MOUSE_FILTER_STOP;ui.add_child(privacy_dialog)
	privacy_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	privacy_body=PanelContainer.new();privacy_body.add_theme_stylebox_override("panel",_panel_style(Color("#10291f"),Color("#c9a66b"),20));privacy_dialog.add_child(privacy_body)
	var body:=VBoxContainer.new();body.add_theme_constant_override("separation",12);privacy_body.add_child(body)
	trust_kicker=_label(body,"ROYAL CHESS  ·  TRUST & SAFETY",18,Color("#c9ab78"))
	trust_heading=_label(body,"Privacy & local data",36)
	trust_intro=_label(body,"Read offline. No login required.",21,Color("#d8e2cf"));trust_intro.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	license_selector=OptionButton.new();_style_option(license_selector);body.add_child(license_selector)
	for name in ["Credits & exact source","Godot MIT license","Godot third-party notices","Stockfish GPLv3"]:license_selector.add_item(name)
	license_selector.item_selected.connect(_show_license_text);license_selector.hide()
	privacy_scroll=ScrollContainer.new();privacy_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;privacy_scroll.scroll_deadzone=14;privacy_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(privacy_scroll)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",10);privacy_scroll.add_child(content)
	privacy_notice=FileAccess.get_file_as_string("res://assets/privacy_notice.txt")
	privacy_text=_label(content,privacy_notice if not privacy_notice.is_empty() else "Privacy notice unavailable in this build.",30,Color("#f4e5c8"))
	privacy_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;privacy_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	# Labels ignore pointer events, allowing the scroll container to handle
	# swipes while the overlay blocks touches on the underlying board.
	privacy_close=_button(body,"Close",_close_privacy)
	privacy_close.add_theme_stylebox_override("normal",_panel_style(Color("#d9b169"),Color("#f3d594"),26));privacy_close.add_theme_color_override("font_color",Color("#251b0d"))
	privacy_dialog.hide()
func _show_privacy()->void:
	return_to_settings=settings_panel.visible;_set_settings_visible(false)
	trust_kicker.text="ROYAL CHESS  ·  TRUST & SAFETY"
	trust_heading.text="Privacy & local data"
	trust_intro.text="Read offline. No login required."
	license_selector.hide()
	privacy_text.text=privacy_notice if not privacy_notice.is_empty() else "Privacy notice unavailable in this build."
	privacy_dialog.show();privacy_scroll.scroll_vertical=0;_layout_portrait()
func _show_license_text(index:int)->void:
	var paths:=["res://assets/stockfish-credits.txt","res://assets/Godot-LICENSE.txt","res://assets/Godot-COPYRIGHT.txt","res://assets/Stockfish-COPYING.txt"]
	if index<0 or index>=paths.size():return
	var notice:=FileAccess.get_file_as_string(paths[index])
	if index==0 and not notice.is_empty():
		notice="Godot Engine 4.8 · MIT and third-party notices\nhttps://godotengine.org/license/\n\n600 offline chess puzzles from the Lichess open database (CC0 1.0).\nhttps://database.lichess.org/\n\n"+notice
	privacy_text.text=notice if not notice.is_empty() else "License notice unavailable in this build."
	privacy_scroll.scroll_vertical=0

func _close_privacy()->void:
	privacy_dialog.hide();_restore_settings()
func _safe_insets()->Vector4:
	# DisplayServer returns physical screen coordinates; scale only the cut-out
	# portion outside the actual window. A window already inset receives zero.
	if not OS.has_feature("android"):return Vector4.ZERO
	var extent:=DisplayServer.window_get_size()
	if extent.x<=0 or extent.y<=0:return Vector4.ZERO
	var window_rect:=Rect2i(DisplayServer.window_get_position(),extent)
	var safe:=DisplayServer.get_display_safe_area().intersection(window_rect)
	if safe.size.x<=0 or safe.size.y<=0:return Vector4.ZERO
	var scale_x:float=ui.size.x/float(extent.x);var scale_y:float=ui.size.y/float(extent.y)
	return Vector4(maxf(0,safe.position.x-window_rect.position.x)*scale_x,maxf(0,safe.position.y-window_rect.position.y)*scale_y,maxf(0,window_rect.end.x-safe.end.x)*scale_x,maxf(0,window_rect.end.y-safe.end.y)*scale_y)
func _layout_portrait()->void:
	if not is_instance_valid(ui):return
	var insets:=_safe_insets()
	var safe_width:=ui.size.x-insets.x-insets.z
	var safe_height:=ui.size.y-insets.y-insets.w
	var width:=minf(700.0,safe_width-36.0)
	var x:=insets.x+(safe_width-width)*0.5
	var bottom_y:=ui.size.y-insets.w-18.0
	var dock_height:=228.0 if reviewing or (not puzzle_mode and not match_outcome.is_empty()) else 128.0
	for panel in hud_panels:
		if panel==promo_panel:
			panel.size.x=minf(648.0,safe_width-36.0);panel.position=Vector2(insets.x+(safe_width-panel.size.x)*0.5,insets.y+(safe_height-panel.size.y)*0.5)
			continue
		panel.size.x=width
		panel.position.x=x
		if panel==match_header:panel.position.y=insets.y+14.0
		elif panel==bronze_card:panel.position.y=insets.y+114.0
		elif panel==ivory_card:panel.position.y=bottom_y-dock_height-104.0
		elif panel==bottom_panel:panel.position.y=bottom_y-128.0
		elif panel==review_panel or panel==result_panel:panel.position.y=bottom_y-228.0
	for dialog in [analysis_dialog,help_dialog,new_match_dialog,discard_dialog]:
		if is_instance_valid(dialog):dialog.set_safe_area(insets)
	if is_instance_valid(home):home.set_safe_area(insets)
	if is_instance_valid(journey_screen):journey_screen.set_safe_area(insets)
	if is_instance_valid(history_screen):
		var w:=minf(672.0,ui.size.x-48-insets.x-insets.z)
		history_screen.position=Vector2((ui.size.x-insets.x-insets.z-w)*0.5+insets.x,24+insets.y)
		history_screen.size=Vector2(w,ui.size.y-48-insets.y-insets.w)
	if is_instance_valid(pgn_body):
		var w:=minf(648.0,ui.size.x-48-insets.x-insets.z)
		var h:=minf(840.0,ui.size.y-48-insets.y-insets.w)
		pgn_body.size=Vector2(w,h);pgn_body.position=Vector2((ui.size.x-insets.x-insets.z-w)*0.5+insets.x,(ui.size.y-insets.y-insets.w-h)*0.5+insets.y)
	# Settings needs enough height for all actions on tall or compact portrait
	# displays. The earlier 680px sheet hid Privacy, Licenses and Close below a
	# small scrollbar. Expand within actual safe insets; scrolling remains for
	# unusually small layouts and follows keyboard/controller focus.
	if is_instance_valid(settings_panel):
		var w:=minf(684.0,ui.size.x-48-insets.x-insets.z)
		var h:=minf(1240.0,ui.size.y-56-insets.y-insets.w)
		settings_panel.size=Vector2(w,h)
		settings_panel.position=Vector2((ui.size.x-insets.x-insets.z-settings_panel.size.x)*0.5+insets.x,(ui.size.y-insets.y-insets.w-settings_panel.size.y)*0.5+insets.y)
	if is_instance_valid(privacy_body):
		var w:=minf(672.0,ui.size.x-48-insets.x-insets.z)
		var h:=minf(1060.0,ui.size.y-48-insets.y-insets.w)
		privacy_body.size=Vector2(w,h);privacy_body.position=Vector2((ui.size.x-insets.x-insets.z-w)*0.5+insets.x,(ui.size.y-insets.y-insets.w-h)*0.5+insets.y)
	if is_instance_valid(camera):
		var base_size:=9.7 if camera_index==0 else 9.35
		camera.size=base_size*maxf(1.0,ui.size.x/720.0)
func _refresh_home()->void:
	if not is_instance_valid(home):return
	var mode:="AI match" if vs_ai else "Two-player match"
	var move_word:="move" if moves.size()==1 else "moves"
	var details:="%s  •  %d %s  •  %s to move"%[mode,moves.size(),move_word,"Ivory" if game.side==1 else "Bronze"]
	if game_result!="":details="%s  •  %s"%[mode,game_result]
	var data:=Journey.summary(puzzle_pack,solved_ids)
	var crest:=Journey.selected_crest(data,journey_crest)
	home.refresh(match_started,game_result!="",details,int(data.solved),int(data.total),_persistence_warning())
	home.update_journey(str(data.rank.name),int(data.xp),str(crest.name),Color(str(crest.color)))
func _show_journey()->void:
	if not at_home or not is_instance_valid(journey_screen):return
	var data:=Journey.summary(puzzle_pack,solved_ids)
	journey_screen.show_journey(data,Journey.selected_crest(data,journey_crest))
	_layout_portrait()
	if OS.is_debug_build():print("ROYAL journey opened ",data.solved," solved, ",data.xp," XP")
func _journey_crest_chosen(id:String)->void:
	var data:=Journey.summary(puzzle_pack,solved_ids)
	var chosen:=Journey.selected_crest(data,id)
	# Never assign an unearned title, even if an invalid ID is supplied.
	if chosen.id!=id:return
	journey_crest=id;_save_preferences();_refresh_home()
	if journey_screen.visible:journey_screen.refresh(data,chosen)
func _journey_practice()->void:
	if not at_home:return
	journey_screen.hide()
	if puzzle_pack.is_empty():return
	puzzle_cursor=Journey.next_unsolved(puzzle_pack,solved_ids)
	_toggle_puzzles()
func _show_home()->void:
	if is_instance_valid(journey_screen):journey_screen.hide()
	_stop_motion();_clear_hint();at_home=true;last_tick_ms=-1
	for panel in hud_panels:panel.hide()
	_set_settings_visible(false);history_screen.hide();home.show();_refresh();_layout_portrait()
func _open_match()->void:
	at_home=false;home.hide();history_screen.hide();_set_settings_visible(false)
	for panel in hud_panels:
		panel.visible=panel!=settings_panel and panel!=promo_panel and panel!=review_panel and panel!=result_panel
	last_tick_ms=Time.get_ticks_msec();_layout_portrait();_refresh()
func _go_home()->void:
	if at_home:return
	if reviewing:
		reviewing=false;review_position=null;review_record.clear();review_moves.clear();review_notation.clear()
		_rebuild_pieces();_show_home();return
	if puzzle_mode:
		puzzle_from_home=true;_leave_puzzle();return
	_settle_clock()
	# Invalidate any pending engine suggestion; never apply work off-screen.
	revision+=1
	_selection(-1);pending_promotion.clear();promo_panel.hide()
	_save_game();_show_home()
func _continue_match()->void:
	if not match_started or not at_home:return
	if not match_outcome.is_empty():_open_review();return
	_open_match();_maybe_ai()

func _persistence_warning()->String:
	var warnings:=PackedStringArray()
	if save_error!="":warnings.append("Active save failed")
	if archive_error!="" and not match_outcome.is_empty():warnings.append("Not in History")
	return " • ".join(warnings)
func _refresh_persistence()->void:
	if not is_instance_valid(result_warning):return
	var warning:=_persistence_warning()
	result_warning.text=warning+(" · Export PGN" if warning!="" else "")
	result_warning.visible=warning!=""
	if at_home:_refresh_home()
	elif match_outcome.is_empty() and save_error!="":status_label.text="Active match not saved"

func _build_history_ui()->void:
	history_screen=PanelContainer.new()
	history_screen.add_theme_stylebox_override("panel",_panel_style(Color("#0b201b"),Color("#b58b4c"),22));ui.add_child(history_screen)
	var column:=VBoxContainer.new();column.add_theme_constant_override("separation",14);history_screen.add_child(column)
	_label(column,"ROYAL CHESS  ·  YOUR GAMES",20,Color("#c9ab78"))
	_label(column,"Match History",38)
	history_status=_label(column,"",22,Color("#b8c7b6"));history_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	history_scroll=ScrollContainer.new();history_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;history_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;column.add_child(history_scroll)
	history_rows=VBoxContainer.new();history_rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL;history_rows.add_theme_constant_override("separation",12);history_scroll.add_child(history_rows)
	var buttons:=HBoxContainer.new();column.add_child(buttons)
	_button(buttons,"Refresh",_show_history);_button(buttons,"Home",_close_history)
	for button in buttons.get_children():button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	history_screen.hide()

func _show_history()->void:
	if not at_home or reviewing or puzzle_mode:return
	if archive_error!="" and not match_outcome.is_empty():_archive_finished()
	_set_settings_visible(false);home.hide();history_screen.show()
	for row in history_rows.get_children():history_rows.remove_child(row);row.queue_free()
	var data:=Archive.load_records()
	history_scroll.scroll_vertical=0
	if not data.ok:
		history_status.text=str(data.error)+". Existing data is retained. Home → View last match may still be available."
		return
	var records:Array=data.records
	if OS.is_debug_build():print("ROYAL history records ",records.size())
	history_status.text="%d / %d local results · Latest recorded first"%[records.size(),Archive.MAX_RECORDS]
	if archive_error!="":history_status.text+="\nLast match not archived. "+archive_error+". View it from Home to export."
	if records.is_empty():
		_label(history_rows,"Completed matches will appear here.",23,Color("#b8c7b6"))
	for index in range(records.size()-1,-1,-1):
		var record:Dictionary=records[index]
		var mode:String={"ai":"VS AI","local":"TWO PLAYERS","mixed":"MIXED MODE","unknown":"UNKNOWN MODE"}[record.mode]
		var date:="Date unknown" if record.started_at=="" else str(record.started_at).substr(0,10)+" UTC"
		var card:=PanelContainer.new();card.add_theme_stylebox_override("panel",_panel_style(Color("#17372b"),Color("#4a6150"),14));history_rows.add_child(card)
		var stack:=VBoxContainer.new();stack.add_theme_constant_override("separation",5);card.add_child(stack)
		_label(stack,mode+"  •  "+date,17,Color("#c9ab78"))
		var title:=_label(stack,Outcome.label(record.outcome),24);title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		_label(stack,"%d half-moves  •  Revision %d"%[record.moves.size(),int(record.revision)],18,Color("#b8c7b6"))
		var review:=_button(stack,"Review match",_select_history_record.bind(record));review.custom_minimum_size.y=82
	_layout_portrait()
func _select_history_record(record:Dictionary)->void:
	if not history_screen.visible:return
	if not _open_review_record(record):history_status.text="This record could not be validated. It was not changed."
func _close_history()->void:
	if not at_home:return
	_set_settings_visible(false);history_screen.hide();home.show();_refresh_home()
func _show_current_pgn()->void:
	if match_outcome.is_empty() or puzzle_mode:return
	_show_pgn(_current_record())
func _show_review_pgn()->void:
	if reviewing:_show_pgn(review_record)
func _show_pgn(record:Dictionary)->void:
	var pgn:=Record.pgn(record)
	pgn_text.text=pgn
	if OS.is_debug_build():print("ROYAL PGN preview bytes ",pgn.to_utf8_buffer().size())
	pgn_status.text="Select text or tap Copy PGN." if pgn!="" else "This record could not be validated for export."
	pgn_dialog.show();_layout_portrait()
func _copy_pgn()->void:
	if pgn_text.text.is_empty():return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(pgn_text.text)
		if OS.is_debug_build():print("ROYAL PGN copy requested")
		pgn_status.text="Copy requested. You can also select the text below."
	else:
		pgn_text.select_all()
		if OS.is_debug_build():print("ROYAL PGN selectable fallback")
		pgn_status.text="Clipboard unavailable. Use the selected text to copy manually."

func _current_record()->Dictionary:
	return Record.make(match_id,match_revision,match_started_at,match_mode,moves,times,time_limit,match_outcome)

func _archive_finished()->void:
	if not match_started or puzzle_mode or reviewing or match_outcome.is_empty() or OS.get_cmdline_user_args().has("--fresh") or OS.get_cmdline_user_args().has("--smoke"):return
	var saved:=Archive.append(_current_record())
	archive_error="" if saved.ok else str(saved.get("error","History not saved"))
	_refresh_persistence()

func _open_review()->void:
	if not match_started or puzzle_mode or match_outcome.is_empty() or reviewing:return
	_open_review_record(_current_record())

func _open_review_record(record:Dictionary)->bool:
	# History opens from Home (live clocks are already paused), or from the
	# completed result card. The active game's identity and save never change.
	if puzzle_mode or reviewing or (not at_home and match_outcome.is_empty()):return false
	var opened:=Record.open(record)
	if opened.is_empty():return false
	review_record=opened.record
	review_position=opened.position
	review_moves.assign(review_record.moves);review_notation.assign(opened.notation)
	review_ply=review_moves.size();reviewing=true;revision+=1;last_tick_ms=-1
	if OS.is_debug_build():print("ROYAL review opened ",review_ply)
	at_home=false;home.hide();history_screen.hide();_set_settings_visible(false);_selection(-1);pending_promotion.clear()
	for panel in hud_panels:panel.visible=panel!=bottom_panel and panel!=settings_panel and panel!=promo_panel and panel!=result_panel
	_seek_review(review_ply);_layout_portrait();return true

func _seek_review(ply:int)->void:
	if not reviewing:return
	var target:=clampi(ply,0,review_moves.size())
	while review_ply>target:
		if not review_position.undo():return
		review_ply-=1
	while review_ply<target:
		if not review_position.play_uci(review_moves[review_ply]):return
		review_ply+=1
	_rebuild_pieces()
	_refresh_review()
	if OS.is_debug_build():print("ROYAL review ply ",review_ply)

func _refresh_review()->void:
	menu_button.disabled=true
	match_eyebrow.text="MATCH REVIEW  ·  FINAL CLOCKS"
	turn_label.text=Outcome.label(review_record.outcome)
	_refresh_player_cards(true)
	review_title.text=turn_label.text
	review_move.text="Starting position  •  0 / %d half-moves"%review_moves.size() if review_ply==0 else "%d. %s%s  •  %d / %d half-moves"%[(review_ply+1)/2,"" if review_ply%2==1 else "… ",review_notation[review_ply-1],review_ply,review_moves.size()]
	review_first.disabled=review_ply==0;review_back.disabled=review_ply==0
	review_next.disabled=review_ply==review_moves.size();review_last.disabled=review_next.disabled
	_update_clocks()
	clock_white.modulate=Color.WHITE;clock_black.modulate=Color.WHITE

func _request_same_mode()->void:_request_new_match(vs_ai)
func _request_new_match(mode:bool)->void:
	if reviewing:return
	requested_ai=mode;requested_limit=time_limit;requested_increment=increment
	if match_started:
		_confirm_new_match()
	else:_start_requested_match()
func _confirm_new_match()->void:
	# Retry only on deliberate replacement request, not on every frame.
	if not match_outcome.is_empty():_archive_finished()
	var unsafe:=not match_outcome.is_empty() and archive_error!=""
	warned_replace_identity=Record.identity(_current_record()) if unsafe else ""
	new_match_dialog.get_cancel_button().text="Keep match"
	new_match_export.visible=not match_outcome.is_empty()
	new_match_dialog.dialog_text=("This result is not in History. "+archive_error+". Export its PGN first, or explicitly replace it." if unsafe else "This replaces the current saved match. Your puzzle progress is kept.")
	new_match_dialog.ok_button_text="Replace anyway" if unsafe else "Start new"
	new_match_dialog.popup_centered(Vector2i(620,310))

func _start_requested_match()->void:
	if reviewing:return
	# A clock can expire while the normal replacement confirmation is open.
	# Do not use that earlier confirmation for an unarchived new result.
	_settle_clock()
	if not match_outcome.is_empty() and archive_error!="" and warned_replace_identity!=Record.identity(_current_record()):
		_confirm_new_match()
		return
	warned_replace_identity=""
	vs_ai=requested_ai;time_limit=requested_limit;increment=requested_increment
	preset_selector.select(0 if time_limit==600 else 1 if time_limit==180 else 2 if time_limit==1800 else 3)
	_new_match()
func _settings_tab(index:int)->void:
	if index<0 or index>=settings_sections.size():return
	selected_settings_tab=index
	if OS.is_debug_build():print("ROYAL settings tab ",index)
	settings_title.text=["Match settings","Display settings","Help & information"][index]
	settings_subtitle.text=["Match clock runs while the menu is open" if not at_home and time_limit>0 and game_result=="" else "Customize your match","Choose your visual experience","How to play and offline information"][index]
	for i in range(settings_sections.size()):
		settings_sections[i].visible=i==index
		var tab:=settings_tabs[i]
		tab.add_theme_stylebox_override("normal",_panel_style(Color("#e0b76b") if i==index else Color("#254338"),Color("#f2d693") if i==index else Color("#668577"),24))
		tab.add_theme_color_override("font_color",Color("#19271f") if i==index else Color("#f4ead4"))
	if is_instance_valid(settings_scroll):settings_scroll.scroll_vertical=0
	if is_instance_valid(settings_panel) and settings_panel.visible and not settings_layout_pending:
		settings_layout_pending=true
		call_deferred("_settle_settings_layout")
func _settle_settings_layout()->void:
	# A tab's wrapping labels can transiently expand the container before
	# their real widths settle. Refit and center after the layout pass.
	await get_tree().process_frame
	settings_layout_pending=false
	if is_instance_valid(settings_panel) and settings_panel.visible:_layout_portrait()
func _set_settings_visible(value:bool)->void:
	settings_panel.visible=value;settings_overlay.visible=value
	if value:
		_settings_tab(selected_settings_tab)
		_layout_portrait()
		if OS.is_debug_build():print("ROYAL settings opened")
func _toggle_settings()->void:
	if reviewing or history_screen.visible:return
	_set_settings_visible(not settings_panel.visible)
func _restore_settings()->void:
	if return_to_settings:
		return_to_settings=false;_set_settings_visible(true)
func _style_option(option:OptionButton)->void:
	option.custom_minimum_size.y=78;option.add_theme_font_size_override("font_size",30)
	option.add_theme_color_override("font_color",Color("#f2e7cf"))
	option.add_theme_stylebox_override("normal",_panel_style(Color("#193b30"),Color("#718979"),22))
	option.add_theme_stylebox_override("hover",_panel_style(Color("#2d5042"),Color("#d9b96c"),22))
	option.add_theme_stylebox_override("pressed",_panel_style(Color("#35594a"),Color("#d9b96c"),22))
	var popup:=option.get_popup()
	popup.add_theme_font_size_override("font_size",30);popup.add_theme_constant_override("v_separation",18)
	popup.add_theme_stylebox_override("panel",_panel_style(Color("#102a22"),Color("#d1b078"),20))

func _show_credits()->void:
	return_to_settings=settings_panel.visible;_set_settings_visible(false)
	trust_kicker.text="ROYAL CHESS  ·  OPEN SOURCE"
	trust_heading.text="Open source licenses"
	trust_intro.text="Full notices are available offline."
	license_selector.show();license_selector.select(0);_show_license_text(0)
	privacy_dialog.show();_layout_portrait()
func _show_help()->void:
	return_to_settings=settings_panel.visible;_set_settings_visible(false)
	help_dialog.popup_centered()
func _new_piece(sq:int,p:int)->Node3D:
	var n:=Node3D.new();piece_layer.add_child(n);n.position=_square_world(sq);n.rotation.y=PI if p<0 else 0
	var shadow:=MeshInstance3D.new();shadow.mesh=shadow_mesh;shadow.material_override=shadow_material
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;shadow.rotation_degrees.x=-90.0;shadow.position.y=0.005;n.add_child(shadow)
	var display:=MeshInstance3D.new();display.name="Figure";display.mesh=piece_meshes[p];n.add_child(display);n.set_meta("piece",p)
	var symbol:=Sprite3D.new();symbol.name="PieceSymbol"
	symbol.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	symbol.shaded=false;symbol.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# One pre-baked glow texture per piece, no particles, dynamic lights or bloom.
	symbol.pixel_size=0.0059;symbol.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.add_child(symbol);_update_piece_symbol(n,p)
	return n
func _update_piece_symbol(node:Node3D,p:int)->void:
	var symbol:=node.get_node("PieceSymbol") as Sprite3D
	var figure:=node.get_node("Figure") as MeshInstance3D
	symbol.texture=piece_symbol_textures[p]
	# Anchor above the actual top of this character, including crowns and elephants.
	var bounds:=figure.mesh.get_aabb()
	symbol.position=Vector3(0,bounds.end.y+SYMBOL_CLEARANCE,0)
	symbol.visible=camera_index==1
func _sync_piece_symbols()->void:
	for node in board_nodes.values():
		if is_instance_valid(node):node.get_node("PieceSymbol").visible=camera_index==1
func _stop_motion(clear_effects:bool=true)->void:
	if clear_effects and is_instance_valid(move_effects):move_effects.clear()
	for tw in movement_tweens.values():
		if tw and tw.is_valid():tw.kill()
	movement_tweens.clear()
	for sq in board_nodes:
		var node:Node3D=board_nodes[sq]
		if is_instance_valid(node):node.position=_square_world(sq)
func _rebuild_pieces(played:Dictionary={},cinematic:bool=true)->void:
	_stop_motion()
	if played.is_empty():
		for ch in piece_layer.get_children():ch.free()
		board_nodes.clear()
	else:
		var fr:int=played["from"];var dest:int=played["to"]
		var mover:Node3D=board_nodes.get(fr)
		var old_piece:int=int(mover.get_meta("piece")) if mover else 0
		# En passant takes the pawn on its own square, not the landing square.
		var capture_sq:int=dest-8*Chess.sign_piece(old_piece) if played.get("ep",false) else dest
		var captured:Node3D=board_nodes.get(capture_sq)
		var is_capture:=is_instance_valid(captured)
		var use_fx:=cinematic and _can_animate() and effects_enabled
		if captured:
			board_nodes.erase(capture_sq)
			if not use_fx:captured.free();captured=null
		var duration:=0.0
		if mover:
			board_nodes.erase(fr);board_nodes[dest]=mover
			duration=_animate_piece(mover,dest,cinematic)
		# Castling also moves the rook; en passant is already reconciled.
		if absi(old_piece)==Chess.K and absi(dest-fr)==2:
			var rook_from:int=fr+3 if dest>fr else fr-4
			var rook_to:int=fr+1 if dest>fr else fr-1
			var rook:Node3D=board_nodes.get(rook_from)
			if rook:board_nodes.erase(rook_from);board_nodes[rook_to]=rook;_animate_piece(rook,rook_to,cinematic)
		if use_fx:
			move_effects.play(_square_world(dest),is_capture,graphics_quality,captured,maxf(0.0,duration-0.06))
	for sq in range(64):
		var p:int=(review_position if reviewing else game).board[sq]
		var n:Node3D=board_nodes.get(sq)
		if p==0:
			if n:n.free();board_nodes.erase(sq)
			continue
		if n==null:
			board_nodes[sq]=_new_piece(sq,p)
		elif n.get_meta("piece")!=p:
			var figure:=n.get_node("Figure") as MeshInstance3D
			figure.mesh=piece_meshes[p];n.set_meta("piece",p);_update_piece_symbol(n,p)
	_clear_hint();_clear_markers();_mark_position_context()
func _animate_piece(node:Node3D,sq:int,cinematic:bool=true)->float:
	var finish:=_square_world(sq)
	if not cinematic or not _can_animate():
		node.position=finish;return 0.0
	var start:=node.position
	var distance:=start.distance_to(finish)
	var knight:=absi(int(node.get_meta("piece")))==Chess.N
	var lift:=0.50 if knight else minf(0.26,0.10+distance*0.03)
	var duration:=MoveEffects.move_duration(distance,knight)
	var tween:=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	movement_tweens[sq]=tween
	tween.tween_method(func(t:float):
		if is_instance_valid(node):node.position=MoveEffects.motion_point(start,finish,t,lift)
	,0.0,1.0,duration)
	tween.finished.connect(func():
		if is_instance_valid(node):node.position=finish
		if movement_tweens.get(sq)==tween:movement_tweens.erase(sq)
	)
	return duration
func _clear_markers()->void:
	for ch in marker_layer.get_children():ch.free()
func _mark_position_context()->void:
	# Non-color distinction: a paired amber ring marks the previous move; a
	# larger red ring is reserved for a checked king. Legal dots stay green.
	var log_:Array[String]=review_moves if reviewing else moves
	var count:int=review_ply if reviewing else log_.size()
	if count>0:
		var last:=log_[count-1]
		for sq in [Chess.parse_square(last.substr(0,2)),Chess.parse_square(last.substr(2,2))]:
			if sq>=0:_mark(sq,Color("#bd9652"),true)
	var position:RoyalPosition=review_position if reviewing else game
	if position.in_check(position.side):
		for sq in range(64):
			if position.board[sq]==position.side*Chess.K:_mark(sq,Color("#e05b52"),true,1.16);break
func _mark(sq:int,color:Color,ring:bool=false,scale_:float=1.0)->void:
	var m:=Figures.mat(color,0.0,0.65);m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var shape:=TorusMesh.new();shape.inner_radius=0.23 if ring else 0.09;shape.outer_radius=0.36 if ring else 0.19;shape.rings=16;shape.ring_segments=10
	Figures.mesh(marker_layer,shape,m,_square_world(sq,0.158),Vector3(scale_,0.25,scale_))
func _clear_hint()->void:
	hint_squares.clear();hint_move.clear()
	if status_hint.begins_with("Hint"):status_hint=""
	if is_instance_valid(hint_guide):hint_guide.clear_guide()
	if is_instance_valid(history_label):history_label.show()
	if is_instance_valid(status_label):status_label.add_theme_font_size_override("font_size",23)

func _hint_description()->String:
	if hint_squares.size()!=2:return ""
	var fr:int=hint_squares[0];var to:int=hint_squares[1]
	if selected==fr:
		var instruction:="Hint · Tap "+Chess.name_of(to)+" (2)"
		if int(hint_move.get("promotion",0))>0:instruction+=", choose "+SYMBOL_NAMES[int(hint_move["promotion"])].capitalize()
		return instruction
	var piece:String=SYMBOL_NAMES[absi(game.board[fr])].capitalize()
	var text:="Hint · "+piece+" "+Chess.name_of(fr)+" to "+Chess.name_of(to)
	if int(hint_move.get("promotion",0))>0:text+=" · "+SYMBOL_NAMES[int(hint_move["promotion"])].capitalize()
	return text

func _update_hint_display()->void:
	if not is_instance_valid(hint_guide):return
	if hint_squares.size()!=2 or at_home or reviewing or game_result!="":
		hint_guide.clear_guide();return
	var fr:int=hint_squares[0];var to:int=hint_squares[1]
	hint_guide.set_guide(camera.unproject_position(_square_world(fr,0.18)),camera.unproject_position(_square_world(to,0.18)))
	status_hint=_hint_description()
	if history_label.visible:history_label.hide()
	if status_label.get_theme_font_size("font_size")!=29:status_label.add_theme_font_size_override("font_size",29)
	if status_label.text!=status_hint:status_label.text=status_hint

func _show_hint_move(move:Dictionary)->void:
	# Only a legal move in the current position may become guidance.
	var legal:=false
	for candidate in game.legal_moves():
		if game.uci(candidate)==game.uci(move):legal=true;break
	if not legal:return
	_clear_hint();_selection(-1)
	hint_move=move.duplicate()
	hint_squares=[int(move["from"]),int(move["to"])]
	_update_hint_display()
	if OS.is_debug_build():print("ROYAL hint shown ",game.uci(hint_move))

func _selection(sq:int)->void:
	_clear_markers();_mark_position_context()
	selected=sq;selected_moves=[]
	_update_hint_display()
	if sq<0:return
	for m in game.legal_moves():
		if m["from"]==sq:selected_moves.append(m)
	_mark(sq,Color("#edbc62"),true)
	var done:Dictionary={}
	for m in selected_moves:
		if not done.has(m["to"]):
			_mark(m["to"],Color("#20b35c"),game.board[m["to"]]!=0);done[m["to"]]=true
func _figure_anchor_distance(node:Node3D,pos:Vector2)->float:
	# Score a base and two readable body points in projected screen space,
	# not an unlimited AABB: a long elephant trunk or royal plume should
	# never claim an entire adjacent square. Values come from the complete
	# authored mesh, so a taller or shorter replacement remains tappable.
	var figure:=node.get_node_or_null("Figure") as MeshInstance3D
	var base_distance:=camera.unproject_position(node.global_position).distance_to(pos)
	if figure==null or figure.mesh==null:return base_distance
	var bounds:=figure.mesh.get_aabb()
	var center:=bounds.get_center()
	var x:=clampf(center.x,-0.1,0.1)
	var z:=clampf(center.z,-0.14,0.14)
	var torso:=clampf(bounds.position.y+bounds.size.y*0.52,0.28,0.96)
	var upper:=clampf(bounds.position.y+bounds.size.y*0.78,torso,1.28)
	var middle_distance:=camera.unproject_position(figure.to_global(Vector3(x,torso,z))).distance_to(pos)
	var upper_distance:=camera.unproject_position(figure.to_global(Vector3(x,upper,z))).distance_to(pos)
	return minf(base_distance,minf(middle_distance,upper_distance))

func _hit_square(pos:Vector2)->int:
	var origin:=camera.project_ray_origin(pos);var d:=camera.project_ray_normal(pos)
	if absf(d.y)<0.0001:return -1
	var v:=origin+d*((0.145-origin.y)/d.y)
	var file:=floori(v.x+4.0);var rank:=7-floori(v.z+4.0)
	var direct:=Chess.square(file,rank) if Chess.valid_xy(file,rank) else -1
	# Tactical uses exact square ownership. A selected legal board-plane
	# destination always wins over the projection of a nearby tall figure.
	if camera_index==1:return direct
	if direct>=0 and selected_moves.any(func(m):return m["to"]==direct):return direct
	# Court/South: among playable friendly pieces and selected legal
	# captures, pick the nearest of the base and capped mesh-derived body
	# anchors. Do not give an arbitrary nearby friendly base precedence
	# over the torso the player is actually touching.
	var square_width:=camera.unproject_position(_square_world(0)).distance_to(camera.unproject_position(_square_world(1)))
	var best:=direct
	var best_distance:=minf(34.0,square_width*0.48)
	var found:=false
	for sq in board_nodes:
		var occupant:int=game.board[sq]
		if Chess.sign_piece(occupant)!=game.side and not selected_moves.any(func(m):return m["to"]==sq):continue
		var node:Node3D=board_nodes[sq]
		var dist:=_figure_anchor_distance(node,pos)
		if dist<best_distance-0.001 or (found and is_equal_approx(dist,best_distance) and sq==direct):
			best_distance=dist;best=sq;found=true
	return best
func _input(event:InputEvent)->void:
	if reviewing or at_home or is_instance_valid(loading_layer) or not is_instance_valid(camera) or not is_instance_valid(settings_panel):return
	if game_result!="" or thinking or settings_panel.visible or privacy_dialog.visible or new_match_dialog.visible or analysis_dialog.visible or help_dialog.visible or discard_dialog.visible or pgn_dialog.visible or not pending_promotion.is_empty() or (vs_ai and game.side==-1):return
	var pos:Vector2
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:pos=event.position
	elif event is InputEventScreenTouch and event.pressed:pos=event.position
	else:return
	for panel in hud_panels:
		if panel.is_visible_in_tree() and panel.get_global_rect().has_point(pos):return
	# A fast second tap settles the prior visual before hit testing. Legal
	# chess state is always current; moving graphics cannot steal a square.
	if not movement_tweens.is_empty():_stop_motion(false)
	var sq:=_hit_square(pos)
	if sq<0:return
	if OS.is_debug_build():print("ROYAL board tap ",Chess.name_of(sq))
	_click_square(sq)
	get_viewport().set_input_as_handled()
func _click_square(sq:int)->void:
	if reviewing or sq<0 or sq>63:return
	if selected>=0:
		var choices:Array[Dictionary]=[]
		for m in selected_moves:
			if m["to"]==sq:choices.append(m)
		if choices.size()>1:
			pending_promotion={"from":selected,"to":sq}
			promo_label.text="Promote pawn"
			if hint_squares==[selected,sq] and int(hint_move.get("promotion",0))>0:
				promo_label.text="Promote pawn · Hint: "+SYMBOL_NAMES[int(hint_move["promotion"])].capitalize()
			for p in promo_buttons:promo_buttons[p].icon=piece_symbol_textures[game.side*p]
			promo_panel.show();return
		if choices.size()==1:
			_play_user_move(choices[0]);return
	if Chess.sign_piece(game.board[sq])==game.side:_selection(sq)
	else:_selection(-1)
func _promote(piece:int)->void:
	if pending_promotion.is_empty():return
	var fr:int=pending_promotion["from"];var to:int=pending_promotion["to"]
	pending_promotion.clear();promo_panel.hide()
	for m in selected_moves:
		if m["from"]==fr and m["to"]==to and m["promotion"]==piece:_play_user_move(m);return
func _play_user_move(m:Dictionary)->void:
	if puzzle_mode:_submit_puzzle(m)
	else:_commit(m)
func _commit(m:Dictionary,clear_redo:bool=true,auto_ai:bool=true,persist:bool=true)->bool:
	_settle_clock()
	if reviewing or game_result!="" or at_home:return false
	var old_side:int=game.side;var text_:String=game.uci(m);var san_text:String=game.san(m)
	var captured_type:int=Chess.P if m.get("ep",false) else absi(game.board[m["to"]])
	var capture:=captured_type!=0
	var old_clocks:Array=times.duplicate()
	if not game.play(m["from"],m["to"],m["promotion"]):return false
	if time_limit>0:times[0 if old_side==1 else 1]+=increment
	moves.append(text_);notation.append(san_text);clock_history.append(old_clocks);status_hint="";revision+=1
	if OS.is_debug_build():print("ROYAL played ",text_)
	if clear_redo:redo_moves.clear();redo_clock.clear()
	selected=-1;selected_moves=[];pending_promotion.clear();promo_panel.hide()
	last_tick_ms=Time.get_ticks_msec()
	_rebuild_pieces(m,clear_redo)
	if capture:status_hint="Captured "+SYMBOL_NAMES[captured_type].capitalize()
	_post_move()
	if clear_redo:_feedback(capture,game.in_check(game.side),not match_outcome.is_empty())
	if persist:_save_game();_archive_finished()
	if auto_ai:_maybe_ai()
	return true
func _set_match_outcome(result:Dictionary)->void:
	if not result.is_empty():_clear_hint()
	match_outcome=result.duplicate()
	game_result=Outcome.label(match_outcome)
func _post_move()->void:
	_set_match_outcome(game.terminal_outcome())
	_refresh()
func _refresh()->void:
	if reviewing:_refresh_review();return
	if at_home:_refresh_home()
	match_eyebrow.text="ROYAL CHESS  ·  "+("VS AI" if vs_ai else "LOCAL PLAY")
	menu_button.disabled=reviewing
	if not at_home:
		result_panel.visible=not puzzle_mode and not match_outcome.is_empty()
		bottom_panel.visible=not result_panel.visible
		if result_panel.visible:
			result_heading.text="MATCH COMPLETE  ·  "+("IVORY VICTORY" if match_outcome.get("winner")==1 else "BRONZE VICTORY" if match_outcome.get("winner")==-1 else "DRAW" if match_outcome.get("reason")!="unknown_timeout" else "RESULT UNAVAILABLE")
			result_detail.text=game_result;result_takeback.disabled=moves.is_empty() or thinking
			_refresh_persistence()
	turn_label.text=("Ivory" if game.side==1 else "Bronze")+(" in check" if game.in_check(game.side) else " to move") if game_result=="" else "Match ended"
	status_label.text=game_result if game_result!="" else "Active match not saved" if save_error!="" else ("Finding a hint…" if search_kind=="hint" else "Analyzing position…" if search_kind=="analysis" else "Local AI thinking…") if thinking else status_hint if status_hint!="" else game.status()
	mode_button.text="Mode · Vs local AI" if vs_ai else "Mode · Two players"
	undo_button.disabled=moves.is_empty() or thinking
	redo_button.disabled=redo_moves.is_empty() or thinking
	hint_button.disabled=thinking or game_result!="" or (vs_ai and game.side==-1 and not puzzle_mode)
	hint_button.text="Hint…" if thinking and search_kind=="hint" else "Hint"
	analysis_button.disabled=thinking or game_result!="" or puzzle_mode
	claim_button.disabled=puzzle_mode or game_result!="" or not game.claimable() or thinking
	if puzzle_mode:
		undo_button.disabled=true;redo_button.disabled=true;mode_button.disabled=true;preset_selector.disabled=true;difficulty_selector.disabled=true
		next_puzzle_button.show();analysis_button.hide();claim_button.hide();puzzle_button.text="Return to match"
		turn_label.text="PUZZLE • "+str(puzzle.row.get("rating",""))
		status_label.text=puzzle_message
	else:
		mode_button.disabled=at_home;preset_selector.disabled=false;difficulty_selector.disabled=false;next_puzzle_button.hide();analysis_button.show();claim_button.show();puzzle_button.text="Offline puzzles"
	_update_clocks()
	# Compact last move, with full move-by-move SAN in Review.
	history_label.text="Last · —" if notation.is_empty() else "Last · "+notation[-1]
	_refresh_player_cards(false)
	_update_hint_display()
	debug_label.text=(active_engine+(" · "+engine_error if engine_error!="" else "")+" · offline") if vs_ai else "Pass-and-play · both sides on this device"
	_layout_portrait()
func _update_clocks()->void:
	var displayed_times:Array=review_record.times if reviewing else times
	var displayed_limit:int=review_record.limit if reviewing else time_limit
	var wt:=_fmt_clock(displayed_times[0],displayed_limit);var bt:=_fmt_clock(displayed_times[1],displayed_limit)
	if clock_white.text!=wt:clock_white.text=wt
	if clock_black.text!=bt:clock_black.text=bt
	clock_white.modulate=Color("#f0d19a") if game.side==1 else Color("#bbc3af")
	clock_black.modulate=Color("#f0d19a") if game.side==-1 else Color("#bbc3af")
func _fmt_clock(value:float,limit_:int=-1)->String:
	if (time_limit if limit_<0 else limit_)==0:return "∞"
	var sec:=maxi(0,ceili(value))
	return "%02d:%02d"%[sec/60,sec%60]
func _settle_clock(now_ms:int=Time.get_ticks_msec())->void:
	if reviewing or at_home or suspended or not match_started or puzzle_mode or time_limit==0 or game_result!="":
		last_tick_ms=-1;return
	if last_tick_ms<0:
		last_tick_ms=now_ms;return
	var elapsed:float=maxf(0.0,float(now_ms-last_tick_ms)/1000.0)
	last_tick_ms=now_ms
	var idx:=0 if game.side==1 else 1
	times[idx]=maxf(0,times[idx]-elapsed)
	_update_clocks()
	if times[idx]<=0:
		_set_match_outcome(Outcome.clock_outcome(game,times,time_limit))
		revision+=1;last_tick_ms=-1;_refresh();_save_game();_archive_finished()
func _process(delta:float)->void:
	if not is_instance_valid(clock_white) or is_instance_valid(loading_layer):return
	_settle_clock()
	if hint_squares.size()==2:_update_hint_display()
	if thinking and worker!=null and not worker.is_alive():
		var result=worker.wait_to_finish();worker=null;thinking=false
		if not reviewing and not at_home and not suspended and search_revision==revision and game_result=="" and result is Dictionary and result.has("move"):
			active_engine=str(result.get("engine","Local alpha-beta"));engine_error=str(result.get("engine_error",""))
			if stockfish_path=="" and engine_probe_reason!="":engine_error=engine_probe_reason
			if search_kind=="ai":_commit(result["move"])
			elif search_kind=="analysis":
				var suggested:String=game.san(result["move"])
				var eval_text:="Unavailable" if not result.get("score_available",result.has("score")) else ("Mate score" if abs(int(result.get("score",0)))>10000 else "%+.2f pawns (side to move)"%(float(result.get("score",0))/100.0))
				analysis_dialog.dialog_text="Engine: "+active_engine+"\nRecommended move: "+suggested+" ("+game.uci(result["move"])+")\nEvaluation: "+eval_text+"\nSuggestions do not play the move for you. This is analysis of the current position."
				analysis_dialog.popup_centered(Vector2i(640,310))
				_selection(-1)
				for sq in [result["move"]["from"],result["move"]["to"]]:_mark(sq,Color("#eac469"),true)
				status_hint="Analysis · "+suggested
			else:_show_hint_move(result["move"])
		_refresh()
		if search_revision!=revision:_maybe_ai()
	if reviewing or at_home or suspended or not match_started or puzzle_mode or game_result!="":return
	dirty_time+=delta
	if dirty_time>5:dirty_time=0;_save_game()
func _maybe_ai()->void:
	if not reviewing and not at_home and match_started and not puzzle_mode and vs_ai and game.side==-1 and game_result=="" and not suspended and not thinking and not OS.get_cmdline_user_args().has("--smoke"):
		_search("ai")
func _search(kind:String)->void:
	if reviewing or at_home or suspended or thinking:return
	_clear_hint()
	var copy=game.duplicate_position()
	worker=Thread.new();search_revision=revision;search_kind=kind;thinking=true
	var error:=worker.start(Stockfish.choose.bind(copy,ai_depth,stockfish_path))
	if error!=OK:worker=null;thinking=false;status_label.text="Local engine unavailable"
	_refresh()
func _analysis()->void:
	if not puzzle_mode and not thinking and game_result=="":_search("analysis")
func _unhandled_key_input(event:InputEvent)->void:
	if not (event is InputEventKey) or not event.pressed or event.echo:return
	if is_instance_valid(journey_screen) and journey_screen.visible:
		if event.keycode==KEY_ESCAPE:journey_screen.hide()
		get_viewport().set_input_as_handled();return
	if privacy_dialog.visible:
		if event.keycode==KEY_ESCAPE:_close_privacy()
		get_viewport().set_input_as_handled();return
	if OS.is_debug_build() and OS.get_cmdline_user_args().has("--royal-art") and OS.get_cmdline_user_args().has("--fresh") and not at_home:
		if event.keycode==KEY_F7:
			_debug_art_fixture();get_viewport().set_input_as_handled();return
		if event.keycode==KEY_F9:
			_debug_art_touch_points();get_viewport().set_input_as_handled();return
	if event.keycode==KEY_F8 and OS.is_debug_build() and OS.get_cmdline_user_args().has("--royal-bench") and OS.get_cmdline_user_args().has("--fresh") and not at_home:
		_debug_render_bench();get_viewport().set_input_as_handled();return
	if pgn_dialog.visible:
		if event.keycode==KEY_ESCAPE:pgn_dialog.hide()
		get_viewport().set_input_as_handled();return
	for dialog in [analysis_dialog,help_dialog,new_match_dialog,discard_dialog]:
		if dialog.visible:
			if event.keycode==KEY_ESCAPE:dialog.dismiss()
			get_viewport().set_input_as_handled();return
	if settings_panel.visible:
		if event.keycode==KEY_ESCAPE:_set_settings_visible(false)
		get_viewport().set_input_as_handled();return
	if at_home and event.keycode!=KEY_ESCAPE:return
	if history_screen.visible:
		if event.keycode==KEY_ESCAPE:_close_history()
		return
	if reviewing:
		match event.keycode:
			KEY_ESCAPE:_go_home()
			KEY_LEFT:_seek_review(review_ply-1)
			KEY_RIGHT:_seek_review(review_ply+1)
			KEY_HOME:_seek_review(0)
			KEY_END:_seek_review(review_moves.size())
			KEY_C:_cycle_camera()
			_:return
		get_viewport().set_input_as_handled();return
	match event.keycode:
		KEY_ESCAPE:
			if settings_panel.visible:_set_settings_visible(false)
			elif not pending_promotion.is_empty():pending_promotion.clear();promo_panel.hide()
			elif not at_home:_go_home()
		KEY_H:_hint()
		KEY_A:_analysis()
		KEY_U:
			if not puzzle_mode:_undo()
		KEY_R:
			if not puzzle_mode:_redo()
		KEY_C:_cycle_camera()
		KEY_P:_toggle_puzzles()
		_:return
	get_viewport().set_input_as_handled()
func _hint()->void:
	if at_home or reviewing or suspended or thinking or game_result!="":return
	if vs_ai and game.side==-1:return
	if hint_squares.size()==2:
		_selection(-1);_update_hint_display();return
	if puzzle_mode:
		if puzzle.solved:return
		var expected:String=puzzle.expected()
		for move in game.legal_moves():
			if game.uci(move)==expected:_show_hint_move(move);_refresh();return
		return
	_search("hint")
func _undo()->void:
	if reviewing or at_home or thinking or moves.is_empty():return
	_settle_clock()
	if not match_outcome.is_empty():
		_archive_finished()
		if archive_error!="":
			discard_dialog.dialog_text="This result is not in History. "+archive_error+". Export PGN first or take back anyway."
			discard_dialog.popup_centered(Vector2i(620,310));return
	_undo_confirmed()
func _undo_confirmed()->void:
	if reviewing or at_home or thinking or moves.is_empty():return
	archive_error=""
	if not match_outcome.is_empty():match_revision+=1
	var count:=2 if vs_ai and moves.size()>=2 and game.side==1 else 1
	for i in range(count):
		if moves.is_empty():break
		var m:String=moves.pop_back();redo_moves.push_front(m);notation.pop_back();redo_clock.push_front(times.duplicate());
		if not clock_history.is_empty():times=clock_history.pop_back()
		game.undo()
	revision+=1;_set_match_outcome({});status_hint="";selected=-1;pending_promotion.clear();promo_panel.hide();_rebuild_pieces();last_tick_ms=Time.get_ticks_msec();_refresh();_save_game()
func _redo()->void:
	if reviewing or at_home or thinking or redo_moves.is_empty():return
	_settle_clock()
	var count:=2 if vs_ai and redo_moves.size()>=2 else 1
	for i in range(count):
		if redo_moves.is_empty():break
		var st:String=redo_moves.pop_front()
		var found:Dictionary={}
		for m in game.legal_moves():
			if game.uci(m)==st:found=m;break
		if found.is_empty():redo_moves.clear();break
		if not _commit(found,false,false,false):
			redo_moves.push_front(st);break
		if not redo_clock.is_empty():times=redo_clock.pop_front()
		if match_outcome.is_empty():_set_match_outcome(Outcome.clock_outcome(game,times,time_limit))
		if not match_outcome.is_empty():break
	_refresh();_save_game();_archive_finished();_maybe_ai()
# Debug-only isolated art rig. Deliberate F7 advances from a crowded
# comparison board to legal King and Rook capture fixtures. F9 reports
# projected points for the physical browser touch regression, not moves.
func _debug_art_fixture()->void:
	var fixtures:=["8/4p3/3qkb1r/8/R2QKB2/4P3/8/8 w - - 0 1",
		"7k/8/8/4B3/4Kr2/4B3/8/8 w - - 0 1",
		"7k/8/8/4B3/4Rr2/4B3/8/K7 w - - 0 1",
		"8/8/4b3/4kR2/4b3/8/8/7K b - - 0 1",
		"k7/8/4b3/4rR2/4b3/8/8/7K b - - 0 1"]
	art_fixture_index=(art_fixture_index+1)%fixtures.size()
	time_limit=0;increment=0;vs_ai=false;reduced_motion=true
	_new_match()
	if not game.load_fen(fixtures[art_fixture_index]):return
	_rebuild_pieces();_selection(-1);_refresh()
	print("ROYAL ART FIXTURE "+str(art_fixture_index))

func _debug_art_touch_points()->void:
	if art_fixture_index<1:return
	var from:=Chess.parse_square("e4" if art_fixture_index<=2 else "e5")
	var target:=Chess.parse_square("f4" if art_fixture_index<=2 else "f5")
	var figure:Node3D=board_nodes[from]
	var enemy:Node3D=board_nodes[target]
	var body:=Vector3(0,0.88,0.06) if art_fixture_index%2==1 else Vector3(0,0.57,0.04)
	var from_point:=camera.unproject_position(figure.to_global(body))
	var to_point:=camera.unproject_position(enemy.to_global(Vector3(0,0.57,0.04)))
	if camera_index==1:
		from_point=camera.unproject_position((figure.get_node("PieceSymbol") as Sprite3D).global_position)
		to_point=camera.unproject_position((enemy.get_node("PieceSymbol") as Sprite3D).global_position)
	var extent:=get_viewport().get_visible_rect().size
	print("ROYAL ART TOUCH "+JSON.stringify({"fixture":art_fixture_index,"camera":camera_index,"extent":[extent.x,extent.y],"from":[from_point.x,from_point.y],"to":[to_point.x,to_point.y],"move":Chess.name_of(from)+Chess.name_of(target)}))
# Explicit offline debug-only A/B capture; does not run in the installed
# preview's ordinary workflow or log user games.
func _debug_render_bench()->void:
	if render_bench_running:return
	render_bench_running=true
	for _warmup in range(4):await RenderingServer.frame_post_draw
	var draws:Array[int]=[];var primitives:Array[int]=[];var frames:Array[float]=[]
	var last:=Time.get_ticks_usec()
	for _sample in range(12):
		await RenderingServer.frame_post_draw
		var now:=Time.get_ticks_usec()
		frames.append(float(now-last)/1000.0);last=now
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		primitives.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	draws.sort();primitives.sort();frames.sort()
	var surfaces:=0
	for piece in game.board:
		if piece!=0:surfaces+=piece_meshes[piece].get_surface_count()
	print("ROYAL BENCH "+JSON.stringify({"camera":camera_index,"viewport":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y],"figure_surfaces":surfaces,"draw_calls_median":draws[6],"primitives_median":primitives[6],"wall_frame_ms_median":frames[6],"wall_frame_ms_min":frames[0],"wall_frame_ms_max":frames[-1],"samples":frames.size()}))
	render_bench_running=false
func _cycle_camera()->void:
	camera_index=(camera_index+1)%3;_set_camera()
func _toggle_mode()->void:
	if reviewing or thinking or puzzle_mode or not match_outcome.is_empty():return
	vs_ai=not vs_ai
	if match_started:
		if moves.is_empty():match_mode="ai" if vs_ai else "local"
		elif match_mode!="unknown":match_mode="mixed"
	_refresh();_save_game();_maybe_ai()
func _preset(index:int)->void:
	if reviewing:return
	requested_ai=vs_ai;requested_limit=[600,180,1800,0][index];requested_increment=2 if index==1 else 0
	if match_started:
		preset_selector.select(0 if time_limit==600 else 1 if time_limit==180 else 2 if time_limit==1800 else 3)
		_confirm_new_match()
	else:
		# Choose the next game's time control without starting a clock on Home.
		time_limit=requested_limit;increment=requested_increment
		if not at_home:_start_requested_match()
func _new_match()->void:
	if reviewing:return
	if puzzle_mode:_leave_puzzle();return
	match_started=true
	archive_error="";save_error=""
	match_id=Record.new_id();match_revision=1;match_started_at=Time.get_datetime_string_from_system(true);match_mode="ai" if vs_ai else "local"
	game=Chess.new();moves.clear();notation.clear();clock_history.clear();redo_moves.clear();redo_clock.clear();status_hint="";times=[float(time_limit),float(time_limit)];_set_match_outcome({});selected=-1;selected_moves=[];pending_promotion.clear();promo_panel.hide()
	revision+=1;_rebuild_pieces();_open_match();_save_game()
func _claim_draw()->void:
	if reviewing:return
	_settle_clock()
	if not at_home and not puzzle_mode and not thinking and game_result=="" and game.claimable():_set_match_outcome({"reason":"claimed_draw","winner":0});revision+=1;_refresh();_save_game();_archive_finished()
func _save_game()->void:
	if reviewing or not match_started or puzzle_mode or OS.get_cmdline_user_args().has("--fresh") or OS.get_cmdline_user_args().has("--smoke"):return
	var prior_error:=save_error
	var encoded:=JSON.stringify({"version":4,"started":true,"match_id":match_id,"match_revision":match_revision,"started_at":match_started_at,"match_mode":match_mode,"outcome":match_outcome,"moves":moves,"times":times,"clock_history":clock_history,"limit":time_limit,"increment":increment,"vs_ai":vs_ai,"difficulty":ai_depth,"result":game_result},"",true,true)
	save_error=""
	if moves.size()>1000 or encoded.to_utf8_buffer().size()>128*1024:save_error="Match exceeds save limit"
	else:
		var temp:=SAVE+".tmp"
		var f:=FileAccess.open(temp,FileAccess.WRITE)
		if not f:save_error="Cannot write match"
		else:
			f.store_string(encoded);f.flush();var error:=f.get_error();f.close()
			if error!=OK:save_error="Cannot finish match write"
			elif DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(SAVE))!=OK:save_error="Cannot commit match"
	_refresh_persistence()
	if prior_error!="" and save_error=="":_refresh()
func _load_game()->void:
	if not FileAccess.file_exists(SAVE):return
	var f:=FileAccess.open(SAVE,FileAccess.READ)
	if not f or f.get_length()>128*1024:return
	var raw:=f.get_as_text();f.close()
	var obj=JSON.parse_string(raw)
	if not obj is Dictionary or not obj.get("moves") is Array or obj["moves"].size()>1000:return
	var version:Variant=obj.get("version")
	if not (version is int or version is float) or (version!=1 and version!=2 and version!=3 and version!=4):return
	var p=Chess.new();var log_:Array[String]=[];var san_log:Array[String]=[]
	for st in obj["moves"]:
		if not st is String or p.insufficient() or p.halfmove>=150 or p.repetition()>=5:return
		var found:Dictionary={}
		for m in p.legal_moves():
			if p.uci(m)==st:found=m;break
		if found.is_empty():return
		san_log.append(p.san(found));p._apply(found,true);log_.append(st)
	var limits:=[0,180,600,1800]
	var raw_limit:Variant=obj.get("limit")
	if not (raw_limit is int or raw_limit is float) or not is_finite(float(raw_limit)) or raw_limit!=int(raw_limit) or not int(raw_limit) in limits:return
	var tt=obj.get("times")
	if not tt is Array or tt.size()!=2:return
	for x in tt:
		if x is not float and x is not int:return
		if not is_finite(float(x)) or x<0 or x>86400:return
	# Old versions auto-saved an untouched board on startup; do not call
	# it a real match. Version 2 records an explicit start, including zero moves.
	if version==1 and log_.is_empty():return
	if version>=2 and obj.get("started")!=true:return
	match_started=true
	game=p;moves=log_;notation=san_log;times=[float(tt[0]),float(tt[1])]
	clock_history.clear()
	var ch=obj.get("clock_history",[])
	if ch is Array and ch.size()==moves.size():
		for pair in ch:
			if pair is Array and pair.size()==2 and pair.all(func(x:Variant)->bool:return (x is float or x is int) and is_finite(float(x)) and x>=0 and x<=86400):clock_history.append([float(pair[0]),float(pair[1])])
			else:clock_history.clear();break
	if clock_history.size()!=moves.size():
		clock_history.clear()
		for i in range(moves.size()):clock_history.append(times.duplicate())
	var raw_difficulty:Variant=obj.get("difficulty",2)
	ai_depth=clampi(int(raw_difficulty),1,3) if (raw_difficulty is int or raw_difficulty is float) and is_finite(float(raw_difficulty)) else 2
	difficulty_selector.select(ai_depth-1)
	time_limit=int(obj["limit"]);increment=2 if time_limit==180 else 0
	var stored_mode:Variant=obj.get("vs_ai",true)
	vs_ai=stored_mode if stored_mode is bool else true
	match_id=str(obj.match_id) if version>=4 and Record.valid_id(obj.get("match_id")) else Record.legacy_id(raw)
	match_revision=int(obj.match_revision) if version>=4 and Record.valid_revision(obj.get("match_revision")) else 1
	match_started_at=str(obj.started_at) if version>=4 and Record.valid_date(obj.get("started_at")) else ""
	var saved_mode:Variant=obj.get("match_mode","unknown")
	match_mode=str(saved_mode) if version>=4 and saved_mode in Record.MODES else "unknown"
	if (match_mode=="ai" and not vs_ai) or (match_mode=="local" and vs_ai):match_mode="unknown"
	if version<4 and moves.is_empty() and stored_mode is bool:match_mode="ai" if vs_ai else "local"
	preset_selector.select(0 if time_limit==600 else 1 if time_limit==180 else 2 if time_limit==1800 else 3)
	_set_match_outcome(Outcome.restore(game,times,time_limit,obj,int(version)))
	_archive_finished()
func _load_puzzles()->void:
	var f:=FileAccess.open("res://assets/puzzles.json",FileAccess.READ)
	if f:
		var obj=JSON.parse_string(f.get_as_text())
		if obj is Dictionary and obj.get("puzzles") is Array:puzzle_pack=obj["puzzles"]
	var log:=FileAccess.open("user://royal_puzzle_progress.json",FileAccess.READ)
	if log and log.get_length()<50000:
		var data=JSON.parse_string(log.get_as_text())
		if data is Dictionary:solved_ids=data
func _toggle_puzzles()->void:
	if reviewing or (thinking and not at_home) or puzzle_pack.is_empty():return
	if puzzle_mode:_leave_puzzle();return
	_settle_clock();_save_game()
	puzzle_from_home=at_home
	match_state={"game":game,"moves":moves.duplicate(),"notation":notation.duplicate(),"clock_history":clock_history.duplicate(true),"redo_moves":redo_moves.duplicate(),"redo_clock":redo_clock.duplicate(true),"times":times.duplicate(),"limit":time_limit,"increment":increment,"vs_ai":vs_ai,"result":game_result,"outcome":match_outcome.duplicate()}
	puzzle_mode=true;time_limit=0;vs_ai=false;_set_settings_visible(false);_start_puzzle(puzzle_cursor);_open_match()
func _puzzle_theme(i:int)->void:
	var theme:String=["mateIn1","mateIn2","fork","pin","skewer"][i]
	for j in range(puzzle_pack.size()):
		if puzzle_pack[j]["theme"]==theme:puzzle_cursor=j;break
	if puzzle_mode:_start_puzzle(puzzle_cursor)
func _start_puzzle(i:int)->void:
	if puzzle_pack.is_empty():return
	puzzle_cursor=posmod(i,puzzle_pack.size());puzzle=Puzzle.new()
	if not puzzle.start(puzzle_pack[puzzle_cursor]):puzzle_message="Puzzle unavailable";_refresh();return
	game=puzzle.position;moves=[];notation=[];_set_match_outcome({});selected=-1;selected_moves=[];pending_promotion.clear();promo_panel.hide()
	puzzle_message="Puzzle %d / %d · %s"%[puzzle_cursor+1,puzzle_pack.size(),puzzle.row["theme"]]
	revision+=1;_rebuild_pieces();_refresh()
func _submit_puzzle(m:Dictionary)->void:
	var capture:bool=game.board[m["to"]]!=0 or m.get("ep",false)
	_clear_hint()
	var result:Dictionary=puzzle.submit(m)
	if result.get("state") in ["wrong","illegal"]:
		puzzle_message="Not the solution. Try another move.";_selection(-1);_refresh();return
	if result.get("state")=="error":
		puzzle_message="Puzzle data invalid";game_result=puzzle_message;_refresh();return
	moves.append(str(result.get("player","")));notation.append(str(result.get("player","")))
	if result.has("reply"):moves.append(result["reply"]);notation.append(result["reply"])
	selected=-1;selected_moves=[]
	if result.has("reply"):
		_rebuild_pieces()
		if _can_animate() and effects_enabled:move_effects.play(_square_world(m["to"]),capture,graphics_quality)
	else:_rebuild_pieces(m)
	_feedback(capture,game.in_check(game.side),puzzle.solved)
	if puzzle.solved:
		var puzzle_id:String=str(puzzle.row["id"])
		var first:bool=not (solved_ids.get(puzzle_id,false) is bool and solved_ids.get(puzzle_id,false)==true)
		solved_ids[puzzle_id]=true
		puzzle_message="Solved! +25 XP · Next" if first else "Solved! XP already earned · Next"
		if not _persist_puzzle_progress():puzzle_message="Solved! Progress save failed · Next"
		game_result=puzzle_message
		if OS.is_debug_build():print("ROYAL puzzle solved · ",Journey.summary(puzzle_pack,solved_ids).xp," XP")
	else:
		puzzle_message="Correct! Find the next move."
		if OS.is_debug_build():print("ROYAL puzzle step accepted")
	_refresh()
func _persist_puzzle_progress()->bool:
	if OS.get_cmdline_user_args().has("--smoke"):return true
	var path:="user://royal_puzzle_progress.json"
	var encoded:=JSON.stringify(solved_ids)
	if encoded.to_utf8_buffer().size()>50000:return false
	var f:=FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:return false
	f.store_string(encoded);f.flush();var err:=f.get_error();f.close()
	return err==OK and DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))==OK
func _next_puzzle()->void:
	if puzzle_mode:_start_puzzle(puzzle_cursor+1)
func _leave_puzzle()->void:
	if not puzzle_mode:return
	puzzle_mode=false;game=match_state["game"];moves.assign(match_state["moves"]);notation.assign(match_state["notation"])
	clock_history.assign(match_state["clock_history"]);redo_moves.assign(match_state["redo_moves"]);redo_clock.assign(match_state["redo_clock"])
	times=match_state["times"];time_limit=match_state["limit"];increment=match_state["increment"];vs_ai=match_state["vs_ai"];_set_match_outcome(match_state["outcome"])
	match_state.clear();selected=-1;selected_moves=[];puzzle_message="";revision+=1
	pending_promotion.clear();promo_panel.hide();_set_settings_visible(false);_rebuild_pieces()
	if puzzle_from_home:_show_home()
	else:_open_match();_maybe_ai()
	puzzle_from_home=false
func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_PAUSED:
		_settle_clock();suspended=true;last_tick_ms=-1;revision+=1;_stop_motion();_save_game()
	if what==NOTIFICATION_APPLICATION_RESUMED:
		suspended=false;last_tick_ms=Time.get_ticks_msec();_maybe_ai()
		if is_instance_valid(ui):_layout_portrait()
func _exit_tree()->void:
	if worker!=null and worker.is_started():worker.wait_to_finish()
func _smoke()->void:
	# Executed through actual scene startup, including all real meshes and UI.
	vs_ai=false;_new_match()
	assert(board_nodes.size()==32)
	assert(imported_meshes==12)
	_click_square(Chess.parse_square("e2"));assert(selected_moves.size()==2)
	_click_square(Chess.parse_square("e4"));assert(game.board[Chess.parse_square("e4")]==Chess.P and moves.size()==1)
	_undo();assert(game.fen()==Chess.START)
	_redo();assert(game.board[Chess.parse_square("e4")]==Chess.P)
	_cycle_camera();_cycle_camera();_cycle_camera()
	print("ROYAL_SCENE_SMOKE_PASS nodes=",board_nodes.size()," moves=",moves," imported GLBs=",imported_meshes," actual scene and controls")
	await get_tree().process_frame
	get_tree().quit()
