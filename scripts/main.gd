extends Node3D
const Chess=preload("res://scripts/chess.gd")
const Figures=preload("res://scripts/pieces.gd")
const LocalAI=preload("res://scripts/ai.gd")
const Stockfish=preload("res://scripts/stockfish.gd")
const Puzzle=preload("res://scripts/puzzles.gd")
const SAVE="user://royal_match_v1.json"
var game=Chess.new()
var board_nodes:Dictionary={}
var tile_nodes:Dictionary={}
var piece_layer:Node3D
var marker_layer:Node3D
var camera:Camera3D
var ui:Control
var hud_panels:Array[Control]=[]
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
var debug_label:Label
var settings_panel:PanelContainer
var credits_dialog:AcceptDialog
var analysis_dialog:AcceptDialog
var help_dialog:AcceptDialog
var analysis_button:Button
var material_label:Label
var eval_fill:ColorRect
var captured_label:Label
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
var match_state:Dictionary={}
var puzzle_message:=""
var engine_error:=""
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
var worker:Thread
var thinking:=false
var search_kind:=""
var revision:=0
var search_revision:=0
var dirty_time:=0.0
var piece_meshes:Dictionary={}
var imported_meshes:=0
var sm_gold:StandardMaterial3D
var sm_wood:StandardMaterial3D
var sm_light:StandardMaterial3D
var sm_dark:StandardMaterial3D
var sm_green:StandardMaterial3D
var sm_stone:StandardMaterial3D
var sm_arch:StandardMaterial3D
var hint_squares:Array[int]=[]
var suspended:=false

func _ready()->void:
	RenderingServer.set_default_clear_color(Color("#0b1f1b"))
	_build_world()
	_build_ui()
	_load_puzzles()
	stockfish_path=Stockfish.packaged_path()
	if not stockfish_path.is_empty():active_engine="Stockfish 19 · awaiting handshake"
	if not OS.get_cmdline_user_args().has("--fresh"):_load_game()
	_rebuild_pieces()
	_refresh()
	if OS.get_cmdline_user_args().has("--smoke"):
		call_deferred("_smoke")
	else:_maybe_ai()

func _mesh_mat(color:String,metal:float=0.0,rough:float=0.55)->StandardMaterial3D:
	return Figures.mat(Color(color),metal,rough)
func _tile_mat(color:Color,vein:Color)->ShaderMaterial:
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
uniform vec4 base_color:source_color;
uniform vec4 vein_color:source_color;
void fragment(){
	vec2 p=UV*9.0;
	float wav=sin(p.x*1.4+sin(p.y*2.5)+0.35*sin(p.x*5.0+p.y*4.0));
	float thin=pow(0.5+0.5*wav,18.0);
	float subtle=0.96+0.04*sin(p.x*3.2+p.y*5.7);
	ALBEDO=mix(base_color.rgb*subtle,vein_color.rgb,thin*0.28);
	ROUGHNESS=0.34;
	SPECULAR=0.55;
}"""
	var m:=ShaderMaterial.new()
	m.shader=shader;m.set_shader_parameter("base_color",color);m.set_shader_parameter("vein_color",vein)
	return m
func _build_world()->void:
	sm_gold=_mesh_mat("#b88a40",0.8,0.27)
	sm_wood=_mesh_mat("#4e2f20",0.05,0.58)
	sm_light=_mesh_mat("#dbc9a6",0.1,0.46)
	sm_dark=_mesh_mat("#233e37",0.1,0.4)
	sm_green=_mesh_mat("#4e705a",0.08,0.56)
	sm_stone=_mesh_mat("#907452",0.02,0.82)
	sm_arch=_mesh_mat("#ba9363",0.01,0.76)
	var env:=WorldEnvironment.new()
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR;e.background_color=Color("#1b302a")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color("#e0dac7");e.ambient_light_energy=0.20
	env.environment=e;add_child(env)
	var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-51,-33,0);sun.light_color=Color("#f7dfb9");sun.light_energy=0.68;sun.shadow_enabled=true
	sun.directional_shadow_max_distance=20;add_child(sun)
	var fill:=DirectionalLight3D.new();fill.rotation_degrees=Vector3(-34,145,0);fill.light_color=Color("#d0e1d9");fill.light_energy=0.12;add_child(fill)
	# Raised board dais and sandstone royal courtyard.
	Figures.box(self,Vector3(0,-0.78,0),Vector3(24,0.5,20),sm_stone)
	var paving1:=_mesh_mat("#a58a68",0.0,0.83)
	var paving2:=_mesh_mat("#b79c77",0.0,0.86)
	for x in range(-6,7):
		for z in range(-4,5):
			Figures.box(self,Vector3(x*1.82,-0.50,z*1.82),Vector3(1.79,0.04,1.79),paving1 if (x+z)%2==0 else paving2)
	Figures.box(self,Vector3(0,-0.42,0),Vector3(9.5,0.24,9.5),sm_arch)
	Figures.box(self,Vector3(0,-0.235,0),Vector3(9.05,0.22,9.05),sm_wood)
	Figures.box(self,Vector3(0,-0.08,0),Vector3(8.7,0.13,8.7),sm_gold)
	Figures.box(self,Vector3(0,-0.01,0),Vector3(8.5,0.1,8.5),sm_wood)
	var tile_light:=_tile_mat(Color("#e5d6b5"),Color("#ab9072"))
	var tile_dark:=_tile_mat(Color("#315a4b"),Color("#91ae90"))
	for rank in range(8):
		for file in range(8):
			var sq:=rank*8+file
			var tile:=Figures.box(self,_square_world(sq,0.065),Vector3(0.992,0.15,0.992),tile_light if (rank+file)%2==1 else tile_dark)
			tile_nodes[sq]=tile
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
	for i in range(5):
		var x:float=(i-2)*2.25
		_pillar(Vector3(x-1.05,0,-6.1),3.0)
		if i==4:_pillar(Vector3(x+1.05,0,-6.1),3.0)
		for j in range(12):
			var a:=PI*j/12
			var b:=PI*(j+1)/12
			Figures.rod(self,Vector3(x+cos(a)*1.02,2.14+sin(a)*0.76,-6.1),Vector3(x+cos(b)*1.02,2.14+sin(b)*0.76,-6.1),0.1,sm_arch)
	Figures.box(self,Vector3(0,3.02,-6.1),Vector3(11.8,0.22,0.34),sm_arch)
	Figures.box(self,Vector3(0,3.18,-6.1),Vector3(12.1,0.13,0.45),sm_gold)
	var banner:=_mesh_mat("#6b3b2a",0.03,0.91)
	var banner_green:=_mesh_mat("#284a3c",0.02,0.86)
	var plant:=_mesh_mat("#2f5639",0.03,0.88)
	for sx in [-1.0,1.0]:
		var x:float=sx*5.5
		Figures.rod(self,Vector3(x-0.38,2.9,-5.85),Vector3(x+0.38,2.9,-5.85),0.04,sm_gold)
		Figures.box(self,Vector3(x,2.30,-5.88),Vector3(0.58,1.10,0.045),banner)
		Figures.box(self,Vector3(x,1.76,-5.85),Vector3(0.58,0.045,0.05),sm_gold)
		Figures.box(self,Vector3(x,2.26,-5.84),Vector3(0.07,0.64,0.02),sm_gold)
		for z in [-4.7,3.8]:
			Figures.cylinder(self,Vector3(x,-0.20,z),0.28,0.21,0.43,sm_wood)
			Figures.cylinder(self,Vector3(x,0.03,z),0.30,0.27,0.065,sm_gold)
			for i in range(7):
				var a:=TAU*i/7.0
				Figures.rod(self,Vector3(x,0.05,z),Vector3(x+cos(a)*0.39,0.56,z+sin(a)*0.39),0.05,plant,0.008)
	for i in range(4):
		var x:float=(i-1.5)*2.25
		Figures.box(self,Vector3(x,0.62,-6.22),Vector3(1.72,1.48,0.12),banner_green)
		Figures.box(self,Vector3(x,1.31,-6.13),Vector3(1.77,0.065,0.17),sm_gold)
	piece_layer=Node3D.new();add_child(piece_layer)
	marker_layer=Node3D.new();add_child(marker_layer)
	camera=Camera3D.new();camera.projection=Camera3D.PROJECTION_ORTHOGONAL;camera.size=10.6
	add_child(camera);_set_camera()
	for p in range(-6,7):
		if p==0:continue
		var path:="res://assets/figures/indian/%s_%s.glb"%["ivory" if p>0 else "bronze",["","pawn","knight","bishop","rook","queen","king"][absi(p)]]
		if ResourceLoader.exists(path):
			var scene:=load(path) as PackedScene
			if scene:
				var figure:=scene.instantiate()
				var model:=_find_mesh(figure)
				if model!=null:
					piece_meshes[p]=model.mesh;imported_meshes+=1
				figure.free()
		if not piece_meshes.has(p):
			var fallback:=Figures.make(p)
			var child:MeshInstance3D=fallback.get_child(0)
			piece_meshes[p]=child.mesh
			fallback.free()
func _find_mesh(node:Node)->MeshInstance3D:
	if node is MeshInstance3D:return node
	for child in node.get_children():
		var result:=_find_mesh(child)
		if result!=null:return result
	return null

func _pillar(p:Vector3,h:float)->void:
	Figures.box(self,p+Vector3(0,-0.03,0),Vector3(0.4,0.2,0.4),sm_arch)
	Figures.cylinder(self,p+Vector3(0,h*0.5,0),0.13,0.17,h,sm_arch)
	Figures.cylinder(self,p+Vector3(0,h-0.08,0),0.2,0.13,0.16,sm_gold)
	Figures.box(self,p+Vector3(0,h,0),Vector3(0.35,0.14,0.35),sm_arch)
func _board_label(text_:String,p:Vector3,rotation_:float)->void:
	var l:=Label3D.new();l.text=text_;l.font_size=30;l.pixel_size=0.0045;l.modulate=Color("#f3d49b")
	l.position=p;l.rotation_degrees=Vector3(-90,rotation_,0);add_child(l)
func _square_world(sq:int,y:float=0.142)->Vector3:
	return Vector3(sq%8-3.5,y,3.5-sq/8)
func _set_camera()->void:
	var positions:=[Vector3(3.7,9.2,13.0),Vector3(0,16,0.01),Vector3(0,8.5,-13)]
	camera.position=positions[camera_index]
	camera.look_at(Vector3.ZERO,Vector3.UP if camera_index!=1 else Vector3(0,0,-1))
	camera.h_offset=0.0
	camera.size=11.0 if camera_index==0 else 10.4 if camera_index==1 else 10.8
	camera.make_current()
	if camera_button:camera_button.text=["Court","Tactical","South"][camera_index]

func _panel_style(bg:Color,border:Color,rounding:int=14)->StyleBoxFlat:
	var st:=StyleBoxFlat.new();st.bg_color=bg;st.border_color=border
	st.set_border_width_all(1);st.set_corner_radius_all(rounding)
	st.content_margin_left=14;st.content_margin_right=14;st.content_margin_top=10;st.content_margin_bottom=10
	return st
func _label(parent:Node,text_:String,size_:int,color:Color=Color("#f4e5c8"))->Label:
	var l:=Label.new();l.text=text_;l.add_theme_font_size_override("font_size",size_);l.add_theme_color_override("font_color",color)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(l);return l
func _button(parent:Node,text_:String,callback:Callable)->Button:
	var b:=Button.new();b.text=text_;b.focus_mode=Control.FOCUS_NONE;b.custom_minimum_size=Vector2(0,41);b.add_theme_font_size_override("font_size",15)
	b.add_theme_stylebox_override("normal",_panel_style(Color("#263d32"),Color("#7f6537"),8))
	b.add_theme_stylebox_override("hover",_panel_style(Color("#4c5540"),Color("#d7b06a"),8))
	b.add_theme_stylebox_override("pressed",_panel_style(Color("#755f37"),Color("#edbd71"),8))
	b.add_theme_stylebox_override("disabled",_panel_style(Color("#1d2822"),Color("#40453a"),8))
	b.add_theme_color_override("font_color",Color("#eddfbd"))
	parent.add_child(b);b.pressed.connect(callback);return b
func _ui_panel(rect:Rect2,bg:Color=Color(0.055,0.10,0.08,0.94))->PanelContainer:
	var p:=PanelContainer.new();p.position=rect.position;p.size=rect.size
	p.add_theme_stylebox_override("panel",_panel_style(bg,Color("#b58b4c"),10));ui.add_child(p);hud_panels.append(p)
	return p
func _build_ui()->void:
	var canvas:=CanvasLayer.new();add_child(canvas)
	ui=Control.new();ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);ui.mouse_filter=Control.MOUSE_FILTER_IGNORE;canvas.add_child(ui)
	# Design follows the supplied landscape HUD: clocks at corners, central turn,
	# narrow evaluation rail and a bottom action dock rather than covering the board.
	var left:=_ui_panel(Rect2(20,16,280,94));var lc:=VBoxContainer.new();left.add_child(lc)
	_label(lc,"IVORY  /  PLAYER",15,Color("#e5c489"));clock_white=_label(lc,"10:00",32)
	var center:=_ui_panel(Rect2(414,13,452,77),Color(0.17,0.12,0.075,0.95))
	var cc:=VBoxContainer.new();cc.add_theme_constant_override("separation",0);center.add_child(cc)
	var name_label:=_label(cc,"ROYAL CHESS 3D  ·  INDIAN COURT",12,Color("#f0d19a"));name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	turn_label=_label(cc,"Ivory to move",24);turn_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var right:=_ui_panel(Rect2(980,16,280,94));var rc:=VBoxContainer.new();right.add_child(rc)
	_label(rc,"BRONZE  /  OFFLINE",15,Color("#e5c489"));clock_black=_label(rc,"10:00",32)
	var bar:=_ui_panel(Rect2(18,160,75,365));var bc:=VBoxContainer.new();bar.add_child(bc)
	var eval_title:=_label(bc,"EVAL",12,Color("#d9b66b"));eval_title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var rail:=Control.new();rail.custom_minimum_size=Vector2(38,255);bc.add_child(rail)
	var track:=ColorRect.new();track.color=Color("#202e26");track.position=Vector2(6,3);track.size=Vector2(31,249);rail.add_child(track)
	eval_fill=ColorRect.new();eval_fill.color=Color("#ead4a6");eval_fill.position=Vector2(6,127.5);eval_fill.size=Vector2(31,124.5);rail.add_child(eval_fill)
	material_label=_label(bc,"0.0",14);material_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	_label(bc,"LOCAL",11,Color("#a9ba9f"))
	var bottom:=_ui_panel(Rect2(16,624,1248,82))
	var dock:=HBoxContainer.new();dock.add_theme_constant_override("separation",10);bottom.add_child(dock)
	var info:=VBoxContainer.new();info.custom_minimum_size.x=240;info.size_flags_horizontal=Control.SIZE_EXPAND_FILL;dock.add_child(info)
	status_label=_label(info,"Playing",15,Color("#e7cd9b"))
	captured_label=_label(info,"Captured · —",13,Color("#b9c9ab"))
	history_label=RichTextLabel.new();history_label.bbcode_enabled=false;history_label.fit_content=false;history_label.scroll_active=false;history_label.custom_minimum_size=Vector2(195,46)
	history_label.add_theme_font_size_override("normal_font_size",14);dock.add_child(history_label)
	undo_button=_button(dock,"Undo",_undo);redo_button=_button(dock,"Redo",_redo)
	hint_button=_button(dock,"Hint",_hint);analysis_button=_button(dock,"Analysis",_analysis);camera_button=_button(dock,"View",_cycle_camera)
	claim_button=_button(dock,"Draw",_claim_draw)
	next_puzzle_button=_button(dock,"Next",_next_puzzle);next_puzzle_button.hide()
	_button(dock,"Settings",_toggle_settings)
	settings_panel=_ui_panel(Rect2(915,105,347,512),Color(0.045,0.10,0.08,0.98))
	var settings:=VBoxContainer.new();settings.add_theme_constant_override("separation",7);settings_panel.add_child(settings)
	_label(settings,"MATCH SETTINGS",19,Color("#e7c98c"))
	mode_button=_button(settings,"Mode · Vs local AI",_toggle_mode)
	_label(settings,"Opponent difficulty",13,Color("#b9c9ab"))
	difficulty_selector=OptionButton.new();difficulty_selector.custom_minimum_size.y=36
	for x in ["Beginner · depth 1","Club · depth 2","Challenging · depth 3"]:difficulty_selector.add_item(x)
	difficulty_selector.select(1);settings.add_child(difficulty_selector);difficulty_selector.item_selected.connect(func(i:int):ai_depth=i+1;_save_game())
	_label(settings,"Time control (starts new match)",13,Color("#b9c9ab"))
	preset_selector=OptionButton.new();preset_selector.custom_minimum_size.y=36
	for x in ["Rapid · 10 min","Blitz · 3+2","Classical · 30 min","Untimed"]:preset_selector.add_item(x)
	settings.add_child(preset_selector);preset_selector.item_selected.connect(_preset)
	_button(settings,"New match",_new_match)
	puzzle_button=_button(settings,"Offline puzzles",_toggle_puzzles)
	puzzle_theme_selector=OptionButton.new();puzzle_theme_selector.custom_minimum_size.y=33
	for theme in ["Mate in 1","Mate in 2","Fork","Pin","Skewer"]:puzzle_theme_selector.add_item(theme)
	settings.add_child(puzzle_theme_selector);puzzle_theme_selector.item_selected.connect(_puzzle_theme)
	_button(settings,"Controls / help",_show_help)
	_button(settings,"Engine licenses",_show_credits)
	_button(settings,"Close",_toggle_settings)
	debug_label=_label(settings,"Local alpha-beta · offline",11,Color("#a0b398"));debug_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	settings_panel.hide()
	credits_dialog=AcceptDialog.new();credits_dialog.title="Open source licenses";credits_dialog.dialog_text="Stockfish 19 by the Stockfish developers, GPLv3 or later. Standalone UCI engine. Corresponding source and build recipe are distributed with this private preview.\nhttps://github.com/official-stockfish/Stockfish/tree/sf_19\nGodot Engine: MIT license.\n600 offline puzzles from Lichess open database, CC0 1.0 (database.lichess.org).\nLocal alpha-beta is a separate fallback.";ui.add_child(credits_dialog)
	analysis_dialog=AcceptDialog.new();analysis_dialog.title="Position analysis";ui.add_child(analysis_dialog)
	help_dialog=AcceptDialog.new();help_dialog.title="Controls & move suggestions";help_dialog.dialog_text="Touch or click a figurine, then a highlighted legal square.\nHint highlights the recommended move; Analysis shows the engine recommendation and evaluation.\nDesktop: H hint • A analysis • U undo • R redo • C camera • P puzzles • Esc close settings.\nIn puzzle mode, Hint highlights the validated solution. All gameplay stays offline.";ui.add_child(help_dialog)
	promo_panel=_ui_panel(Rect2(495,280,290,170));var pv:=VBoxContainer.new();promo_panel.add_child(pv);_label(pv,"Promote pawn",23)
	var pb:=HBoxContainer.new();pv.add_child(pb)
	for p in [Chess.Q,Chess.R,Chess.B,Chess.N]:
		var bn:=_button(pb,["","","N","B","R","Q"][p],_promote.bind(p));bn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	promo_panel.hide()
func _toggle_settings()->void:
	settings_panel.visible=not settings_panel.visible
func _show_credits()->void:
	credits_dialog.popup_centered(Vector2i(620,260))
func _show_help()->void:
	help_dialog.popup_centered(Vector2i(550,260))
func _rebuild_pieces()->void:
	for ch in piece_layer.get_children():ch.free()
	board_nodes.clear()
	for sq in range(64):
		var p:int=game.board[sq]
		if not p:continue
		var n:=Node3D.new();piece_layer.add_child(n);n.position=_square_world(sq);n.rotation.y=PI if p<0 else 0
		var display:=MeshInstance3D.new();display.mesh=piece_meshes[p];n.add_child(display);board_nodes[sq]=n
	_clear_markers()
func _clear_markers()->void:
	for ch in marker_layer.get_children():ch.free()
func _mark(sq:int,color:Color,ring:bool=false)->void:
	var m:=Figures.mat(color,0.05,0.45);m.emission_enabled=true;m.emission=color;m.emission_energy_multiplier=0.5
	var shape:=TorusMesh.new();shape.inner_radius=0.25 if ring else 0.115;shape.outer_radius=0.34 if ring else 0.16;shape.rings=16;shape.ring_segments=10
	Figures.mesh(marker_layer,shape,m,_square_world(sq,0.158),Vector3(1,0.25,1))
func _selection(sq:int)->void:
	_clear_markers();hint_squares.clear()
	selected=sq;selected_moves=[]
	if sq<0:return
	for m in game.legal_moves():
		if m["from"]==sq:selected_moves.append(m)
	_mark(sq,Color("#edbc62"),true)
	var done:Dictionary={}
	for m in selected_moves:
		if not done.has(m["to"]):
			_mark(m["to"],Color("#7fdf94"),game.board[m["to"]]!=0);done[m["to"]]=true
func _hit_square(pos:Vector2)->int:
	var origin:=camera.project_ray_origin(pos);var d:=camera.project_ray_normal(pos)
	if absf(d.y)<0.0001:return -1
	var v:=origin+d*((0.145-origin.y)/d.y)
	var file:=floori(v.x+4.0);var rank:=7-floori(v.z+4.0)
	var direct:=Chess.square(file,rank) if Chess.valid_xy(file,rank) else -1
	# Exact selected legal destination takes priority over a nearby high figurine.
	if direct>=0:
		if selected_moves.any(func(m):return m["to"]==direct):return direct
		if Chess.sign_piece(game.board[direct])==game.side:
			var base_distance:=camera.unproject_position(_square_world(direct)).distance_to(pos)
			if base_distance<=17.0:return direct
	# A tap on the upper figurine should resolve to the nearest playable torso.
	var best:=direct;var best_distance:=26.0
	for sq in board_nodes:
		var occupant:int=game.board[sq]
		if Chess.sign_piece(occupant)!=game.side and not selected_moves.any(func(m):return m["to"]==sq):continue
		var node:Node3D=board_nodes[sq]
		var dist:=camera.unproject_position(node.position+Vector3(0,0.53,0)).distance_to(pos)
		if dist<best_distance:
			best_distance=dist;best=sq
	return best
func _input(event:InputEvent)->void:
	if not is_instance_valid(camera) or not is_instance_valid(settings_panel):return
	if game_result!="" or thinking or settings_panel.visible or credits_dialog.visible or analysis_dialog.visible or help_dialog.visible or not pending_promotion.is_empty() or (vs_ai and game.side==-1):return
	var pos:Vector2
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:pos=event.position
	elif event is InputEventScreenTouch and event.pressed:pos=event.position
	else:return
	for panel in hud_panels:
		if panel.is_visible_in_tree() and panel.get_global_rect().has_point(pos):return
	var sq:=_hit_square(pos)
	if sq<0:return
	if OS.is_debug_build():print("ROYAL board tap ",Chess.name_of(sq))
	_click_square(sq)
	get_viewport().set_input_as_handled()
func _click_square(sq:int)->void:
	if sq<0 or sq>63:return
	if selected>=0:
		var choices:Array[Dictionary]=[]
		for m in selected_moves:
			if m["to"]==sq:choices.append(m)
		if choices.size()>1:
			pending_promotion={"from":selected,"to":sq};promo_panel.show();return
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
func _commit(m:Dictionary,clear_redo:bool=true,auto_ai:bool=true)->bool:
	var old_side:int=game.side;var text_:String=game.uci(m);var san_text:String=game.san(m)
	var old_clocks:Array=times.duplicate()
	if not game.play(m["from"],m["to"],m["promotion"]):return false
	if time_limit>0:times[0 if old_side==1 else 1]+=increment
	moves.append(text_);notation.append(san_text);clock_history.append(old_clocks);status_hint="";revision+=1
	if OS.is_debug_build():print("ROYAL played ",text_)
	if clear_redo:redo_moves.clear();redo_clock.clear()
	selected=-1;selected_moves=[];pending_promotion.clear();promo_panel.hide()
	_rebuild_pieces();_post_move();_save_game()
	if auto_ai:_maybe_ai()
	return true
func _post_move()->void:
	var state:String=game.status()
	if state not in ["Playing","Check"]:game_result=state
	_refresh()
func _refresh()->void:
	turn_label.text=("Ivory" if game.side==1 else "Bronze")+" to move" if game_result=="" else "Match ended"
	status_label.text=game_result if game_result!="" else "Local AI thinking…" if thinking else status_hint if status_hint!="" else game.status()
	mode_button.text="Mode · Vs local AI" if vs_ai else "Mode · Two players"
	undo_button.disabled=moves.is_empty() or thinking
	redo_button.disabled=redo_moves.is_empty() or thinking
	hint_button.disabled=thinking or game_result!=""
	analysis_button.disabled=thinking or game_result!="" or puzzle_mode
	claim_button.disabled=puzzle_mode or game_result!="" or not game.claimable() or thinking
	if puzzle_mode:
		undo_button.disabled=true;redo_button.disabled=true;mode_button.disabled=true;preset_selector.disabled=true;difficulty_selector.disabled=true
		next_puzzle_button.show();claim_button.hide();puzzle_button.text="Return to match"
		turn_label.text="PUZZLE • "+str(puzzle.row.get("rating",""))
		status_label.text=puzzle_message
	else:
		mode_button.disabled=false;preset_selector.disabled=false;difficulty_selector.disabled=false;next_puzzle_button.hide();claim_button.show();puzzle_button.text="Offline puzzles"
	_update_clocks()
	var lines:=PackedStringArray()
	for i in range(0,notation.size(),2):
		lines.append("%d. %s %s"%[i/2+1,notation[i],notation[i+1] if i+1<notation.size() else ""])
	history_label.text="Move log · —" if lines.is_empty() else "Move log · "+"    ".join(lines.slice(maxi(0,lines.size()-3)))
	var estimate:float=LocalAI.evaluate(game)*game.side/100.0
	material_label.text="%+.1f"%estimate
	var fraction:float=clampf(1.0/(1.0+exp(-estimate*0.40)),0.025,0.975)
	eval_fill.size.y=249.0*fraction;eval_fill.position.y=252.0-eval_fill.size.y
	var counts:=[0,0]
	for v in game.board:
		if v>0:counts[0]+=1
		elif v<0:counts[1]+=1
	captured_label.text="Captured · Ivory %d  /  Bronze %d"%[16-counts[1],16-counts[0]] if not puzzle_mode else "Solved %d / %d"%[solved_ids.size(),puzzle_pack.size()]
	debug_label.text=(active_engine+(" · "+engine_error if engine_error!="" else "")+" · offline") if vs_ai else "Pass-and-play · both sides on this device"
func _update_clocks()->void:
	clock_white.text=_fmt_clock(times[0]);clock_black.text=_fmt_clock(times[1])
	clock_white.modulate=Color("#f0d19a") if game.side==1 else Color("#bbc3af")
	clock_black.modulate=Color("#f0d19a") if game.side==-1 else Color("#bbc3af")
func _fmt_clock(value:float)->String:
	if time_limit==0:return "∞"
	var sec:=maxi(0,ceili(value))
	return "%02d:%02d"%[sec/60,sec%60]
func _process(delta:float)->void:
	if thinking and worker!=null and not worker.is_alive():
		var result=worker.wait_to_finish();worker=null;thinking=false
		if search_revision==revision and game_result=="" and result is Dictionary and result.has("move"):
			active_engine=str(result.get("engine","Local alpha-beta"));engine_error=str(result.get("engine_error",""))
			if search_kind=="ai":_commit(result["move"])
			elif search_kind=="analysis":
				var suggested:String=game.san(result["move"])
				var eval_text:="Unavailable" if not result.get("score_available",result.has("score")) else ("Mate score" if abs(int(result.get("score",0)))>10000 else "%+.2f pawns (side to move)"%(float(result.get("score",0))/100.0))
				analysis_dialog.dialog_text="Engine: "+active_engine+"\nRecommended move: "+suggested+" ("+game.uci(result["move"])+")\nEvaluation: "+eval_text+"\nSuggestions do not play the move for you. This is analysis of the current position."
				analysis_dialog.popup_centered(Vector2i(560,230))
				_selection(-1)
				for sq in [result["move"]["from"],result["move"]["to"]]:_mark(sq,Color("#eac469"),true)
				status_hint="Analysis · "+suggested
			else:
				_selection(-1);hint_squares=[int(result["move"]["from"]),int(result["move"]["to"])]
				for s in hint_squares:_mark(s,Color("#eac469"),true)
				status_hint="Hint · "+game.uci(result["move"])
		_refresh()
	if suspended or time_limit==0 or game_result!="":return
	var idx:=0 if game.side==1 else 1
	times[idx]=maxf(0,times[idx]-delta)
	_update_clocks()
	if times[idx]<=0:
		game_result="Draw · time (insufficient material)" if not game.could_mate(-game.side) else ("Bronze" if game.side==1 else "Ivory")+" wins on time"
		revision+=1;_refresh();_save_game()
	dirty_time+=delta
	if dirty_time>5:dirty_time=0;_save_game()
func _maybe_ai()->void:
	if not puzzle_mode and vs_ai and game.side==-1 and game_result=="" and not suspended and not thinking and not OS.get_cmdline_user_args().has("--smoke"):
		_search("ai")
func _search(kind:String)->void:
	if thinking:return
	var copy=game.duplicate_position()
	worker=Thread.new();search_revision=revision;search_kind=kind;thinking=true
	var error:=worker.start(Stockfish.choose.bind(copy,ai_depth,stockfish_path))
	if error!=OK:worker=null;thinking=false;status_label.text="Local engine unavailable"
	_refresh()
func _analysis()->void:
	if not puzzle_mode and not thinking and game_result=="":_search("analysis")
func _unhandled_key_input(event:InputEvent)->void:
	if not (event is InputEventKey) or not event.pressed or event.echo:return
	match event.keycode:
		KEY_ESCAPE:
			if settings_panel.visible:settings_panel.hide()
			elif not pending_promotion.is_empty():pending_promotion.clear();promo_panel.hide()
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
	if puzzle_mode and not puzzle.solved:
		var st:String=puzzle.expected();_selection(-1);_mark(Chess.parse_square(st.substr(0,2)),Color("#eac469"),true);_mark(Chess.parse_square(st.substr(2,2)),Color("#eac469"),true);puzzle_message="Hint · highlighted solution squares";_refresh();return
	if not thinking and game_result=="":_search("hint")
func _undo()->void:
	if thinking or moves.is_empty():return
	var count:=2 if vs_ai and moves.size()>=2 and game.side==1 else 1
	for i in range(count):
		if moves.is_empty():break
		var m:String=moves.pop_back();redo_moves.push_front(m);notation.pop_back();redo_clock.push_front(times.duplicate());
		if not clock_history.is_empty():times=clock_history.pop_back()
		game.undo()
	revision+=1;game_result="";status_hint="";selected=-1;pending_promotion.clear();promo_panel.hide();_rebuild_pieces();_refresh();_save_game()
func _redo()->void:
	if thinking or redo_moves.is_empty():return
	var count:=2 if vs_ai and redo_moves.size()>=2 else 1
	for i in range(count):
		if redo_moves.is_empty():break
		var st:String=redo_moves.pop_front()
		var found:Dictionary={}
		for m in game.legal_moves():
			if game.uci(m)==st:found=m;break
		if found.is_empty():redo_moves.clear();break
		_commit(found,false,false)
		if not redo_clock.is_empty():times=redo_clock.pop_front()
	_refresh();_save_game();_maybe_ai()
func _cycle_camera()->void:
	camera_index=(camera_index+1)%3;_set_camera()
func _toggle_mode()->void:
	if thinking:return
	vs_ai=not vs_ai;_refresh();_save_game();_maybe_ai()
func _preset(index:int)->void:
	if thinking:return
	time_limit=[600,180,1800,0][index]
	increment=2 if index==1 else 0
	_new_match()
func _new_match()->void:
	if thinking:return
	if puzzle_mode:_leave_puzzle();return
	game=Chess.new();moves.clear();notation.clear();clock_history.clear();redo_moves.clear();redo_clock.clear();status_hint="";times=[float(time_limit),float(time_limit)];game_result="";selected=-1;selected_moves=[];pending_promotion.clear();promo_panel.hide()
	revision+=1;_rebuild_pieces();_refresh();_save_game()
func _claim_draw()->void:
	if not thinking and game_result=="" and game.claimable():game_result="Draw · claimed";revision+=1;_refresh();_save_game()
func _save_game()->void:
	if puzzle_mode or OS.get_cmdline_user_args().has("--fresh") or OS.get_cmdline_user_args().has("--smoke"):return
	var temp:=SAVE+".tmp"
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version":1,"moves":moves,"times":times,"clock_history":clock_history,"limit":time_limit,"increment":increment,"vs_ai":vs_ai,"difficulty":ai_depth,"result":game_result}))
		f.flush();f.close()
		DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),ProjectSettings.globalize_path(SAVE))
func _load_game()->void:
	if not FileAccess.file_exists(SAVE):return
	var f:=FileAccess.open(SAVE,FileAccess.READ)
	if not f or f.get_length()>50000:return
	var obj=JSON.parse_string(f.get_as_text())
	if not obj is Dictionary or obj.get("version")!=1 or not obj.get("moves") is Array or obj["moves"].size()>1000:return
	var p=Chess.new();var log_:Array[String]=[];var san_log:Array[String]=[]
	for st in obj["moves"]:
		if not st is String:return
		var found:Dictionary={}
		for m in p.legal_moves():
			if p.uci(m)==st:found=m;break
		if found.is_empty():return
		san_log.append(p.san(found));p._apply(found,true);log_.append(st)
	var limits:=[0,180,600,1800]
	if not int(obj.get("limit",0)) in limits:return
	var tt=obj.get("times")
	if not tt is Array or tt.size()!=2:return
	for x in tt:
		if x is not float and x is not int:return
		if x<0 or x>86400:return
	game=p;moves=log_;notation=san_log;times=[float(tt[0]),float(tt[1])]
	clock_history.clear()
	var ch=obj.get("clock_history",[])
	if ch is Array and ch.size()==moves.size():
		for pair in ch:
			if pair is Array and pair.size()==2 and (pair[0] is float or pair[0] is int) and (pair[1] is float or pair[1] is int):clock_history.append([float(pair[0]),float(pair[1])])
			else:clock_history.clear();break
	if clock_history.size()!=moves.size():
		clock_history.clear()
		for i in range(moves.size()):clock_history.append(times.duplicate())
	ai_depth=clampi(int(obj.get("difficulty",2)),1,3);difficulty_selector.select(ai_depth-1)
	time_limit=int(obj["limit"]);increment=2 if time_limit==180 else 0
	vs_ai=bool(obj.get("vs_ai",true))
	preset_selector.select(0 if time_limit==600 else 1 if time_limit==180 else 2 if time_limit==1800 else 3)
	var st:String=game.status()
	if st not in ["Playing","Check"]:game_result=st
	if time_limit>0 and (times[0]==0 or times[1]==0):game_result="Match ended on time"
	if obj.get("result")=="Draw · claimed" and game.claimable():game_result="Draw · claimed"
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
	if thinking or puzzle_pack.is_empty():return
	if puzzle_mode:_leave_puzzle();return
	_save_game()
	match_state={"game":game,"moves":moves.duplicate(),"notation":notation.duplicate(),"clock_history":clock_history.duplicate(true),"redo_moves":redo_moves.duplicate(),"redo_clock":redo_clock.duplicate(true),"times":times.duplicate(),"limit":time_limit,"increment":increment,"vs_ai":vs_ai,"result":game_result}
	puzzle_mode=true;time_limit=0;vs_ai=false;settings_panel.hide();_start_puzzle(puzzle_cursor)
func _puzzle_theme(i:int)->void:
	var theme:String=["mateIn1","mateIn2","fork","pin","skewer"][i]
	for j in range(puzzle_pack.size()):
		if puzzle_pack[j]["theme"]==theme:puzzle_cursor=j;break
	if puzzle_mode:_start_puzzle(puzzle_cursor)
func _start_puzzle(i:int)->void:
	if puzzle_pack.is_empty():return
	puzzle_cursor=posmod(i,puzzle_pack.size());puzzle=Puzzle.new()
	if not puzzle.start(puzzle_pack[puzzle_cursor]):puzzle_message="Puzzle unavailable";_refresh();return
	game=puzzle.position;moves=[];notation=[];game_result="";selected=-1;selected_moves=[];pending_promotion.clear();promo_panel.hide()
	puzzle_message="Puzzle %d / %d · %s"%[puzzle_cursor+1,puzzle_pack.size(),puzzle.row["theme"]]
	revision+=1;_rebuild_pieces();_refresh()
func _submit_puzzle(m:Dictionary)->void:
	var result:Dictionary=puzzle.submit(m)
	if result.get("state") in ["wrong","illegal"]:
		puzzle_message="Not the solution. Try another move.";_selection(-1);_refresh();return
	if result.get("state")=="error":
		puzzle_message="Puzzle data invalid";game_result=puzzle_message;_refresh();return
	moves.append(str(result.get("player","")));notation.append(str(result.get("player","")))
	if result.has("reply"):moves.append(result["reply"]);notation.append(result["reply"])
	selected=-1;selected_moves=[];_rebuild_pieces()
	if puzzle.solved:
		puzzle_message="Solved! Select Next for another.";game_result=puzzle_message
		solved_ids[puzzle.row["id"]]=true
		if not OS.get_cmdline_user_args().has("--smoke"):
			var f:=FileAccess.open("user://royal_puzzle_progress.json",FileAccess.WRITE)
			if f:f.store_string(JSON.stringify(solved_ids))
	else:puzzle_message="Correct! Find the next move."
	_refresh()
func _next_puzzle()->void:
	if puzzle_mode:_start_puzzle(puzzle_cursor+1)
func _leave_puzzle()->void:
	if not puzzle_mode:return
	puzzle_mode=false;game=match_state["game"];moves.assign(match_state["moves"]);notation.assign(match_state["notation"])
	clock_history.assign(match_state["clock_history"]);redo_moves.assign(match_state["redo_moves"]);redo_clock.assign(match_state["redo_clock"])
	times=match_state["times"];time_limit=match_state["limit"];increment=match_state["increment"];vs_ai=match_state["vs_ai"];game_result=match_state["result"]
	match_state.clear();selected=-1;selected_moves=[];puzzle_message="";revision+=1
	pending_promotion.clear();promo_panel.hide();settings_panel.hide();_rebuild_pieces();_refresh();_maybe_ai()
func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_PAUSED:suspended=true;_save_game()
	if what==NOTIFICATION_APPLICATION_RESUMED:suspended=false;_maybe_ai()
func _exit_tree()->void:
	if worker!=null and worker.is_started():worker.wait_to_finish()
func _smoke()->void:
	# Executed through actual scene startup, including all real meshes and UI.
	vs_ai=false;_refresh()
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
