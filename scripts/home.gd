extends Control
## Portrait home screen. The live royal court is the hero artwork; no separate
## 3D scene or downloaded artwork is required.
signal play_ai
signal play_local
signal continue_match
signal puzzles
signal settings
signal history
signal journey
var resume_button:Button
var resume_caption:Label
var header:PanelContainer
var dock:PanelContainer
var progress_label:Label
var journey_button:Button
var journey_crest_label:Label
var persistence_label:Label
var hero:VBoxContainer
var safe_insets:=Vector4.ZERO
func _style(bg:Color,edge:Color,radius:int=18)->StyleBoxFlat:
	var s:=StyleBoxFlat.new();s.bg_color=bg;s.border_color=edge;s.set_border_width_all(1);s.set_corner_radius_all(radius)
	s.content_margin_left=16;s.content_margin_right=16;s.content_margin_top=12;s.content_margin_bottom=12
	return s
func _label(parent:Node,body:String,sz:int,tint:Color=Color("#f7e7c9"))->Label:
	var l:=Label.new();l.text=body;l.add_theme_font_size_override("font_size",sz);l.add_theme_color_override("font_color",tint);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;parent.add_child(l);return l
func _button(parent:Node,body:String,action:Callable,primary:=false)->Button:
	var b:=Button.new();b.text=body;b.focus_mode=Control.FOCUS_NONE;b.custom_minimum_size=Vector2(0,83);b.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size",28)
	var ink:=Color("#21180c") if primary else Color("#f4e5c6")
	b.add_theme_color_override("font_color",ink);b.add_theme_color_override("font_hover_color",ink);b.add_theme_color_override("font_pressed_color",ink)
	b.add_theme_stylebox_override("normal",_style(Color("#dfb66c") if primary else Color("#19392f"),Color("#f0ce8c") if primary else Color("#876b41"),26))
	b.add_theme_stylebox_override("hover",_style(Color("#f4d494") if primary else Color("#2a5142"),Color("#f1d396"),26))
	b.add_theme_stylebox_override("pressed",_style(Color("#c99449") if primary else Color("#37594a"),Color("#f1d396"),26))
	b.pressed.connect(action);parent.add_child(b);return b
func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_IGNORE
	header=PanelContainer.new();header.add_theme_stylebox_override("panel",_style(Color(0.045,0.095,0.077,0.98),Color("#b49058"),22));add_child(header)
	var h:=HBoxContainer.new();h.add_theme_constant_override("separation",16);header.add_child(h)
	var crest:=TextureRect.new();crest.texture=load("res://assets/icon.png");crest.custom_minimum_size=Vector2(92,92);crest.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;crest.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;h.add_child(crest)
	var lead:=VBoxContainer.new();lead.size_flags_horizontal=Control.SIZE_EXPAND_FILL;lead.alignment=BoxContainer.ALIGNMENT_CENTER;h.add_child(lead)
	_label(lead,"ROYAL CHESS",39,Color("#f6d9a0"))
	_label(lead,"INDIAN COURT  •  PLAY OFFLINE",17,Color("#b7cbb4"))
	_label(lead,"A court. A strategy. A crown.",18,Color("#e0c69b"))
	hero=VBoxContainer.new();hero.mouse_filter=Control.MOUSE_FILTER_IGNORE;hero.add_theme_constant_override("separation",0);add_child(hero)
	var eyebrow:=_label(hero,"THE STRATEGY OF KINGS",18,Color("#f3d6a4"));journey_crest_label=eyebrow;eyebrow.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;eyebrow.add_theme_color_override("font_shadow_color",Color("#14261f"));eyebrow.add_theme_constant_override("shadow_offset_y",2)
	var headline:=_label(hero,"The court awaits.",45,Color("#fff0cf"));headline.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;headline.add_theme_color_override("font_outline_color",Color("#403824"));headline.add_theme_constant_override("outline_size",3)
	dock=PanelContainer.new();dock.add_theme_stylebox_override("panel",_style(Color(0.035,0.083,0.068,0.98),Color("#b49058"),22));add_child(dock)
	var body:=VBoxContainer.new();body.add_theme_constant_override("separation",9);dock.add_child(body)
	var title:=HBoxContainer.new();body.add_child(title)
	var label:=_label(title,"CHOOSE YOUR GAME",21,Color("#e9cd94"));label.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	progress_label=_label(title,"600 puzzles",21,Color("#a8bd9f"))
	journey_button=_button(body,"Royal Journey · Court Page",func():journey.emit());journey_button.custom_minimum_size.y=76
	journey_button.add_theme_color_override("font_color",Color("#f1d38d"))
	resume_caption=_label(body,"",17,Color("#b4c9ae"));resume_caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	persistence_label=_label(body,"",18,Color("#f5bd83"));persistence_label.hide()
	resume_button=_button(body,"Continue match",func():continue_match.emit(),true)
	var modes:=HBoxContainer.new();modes.add_theme_constant_override("separation",10);body.add_child(modes)
	_button(modes,"Play AI",func():play_ai.emit(),true);_button(modes,"Two players",func():play_local.emit())
	var lower:=HBoxContainer.new();lower.add_theme_constant_override("separation",10);body.add_child(lower)
	_button(lower,"Puzzles",func():puzzles.emit());_button(lower,"History",func():history.emit());_button(lower,"Settings",func():settings.emit())
	resized.connect(_relayout);_relayout()
func refresh(started:bool,finished:bool,info:String,solved:int,total:int,warning:String="")->void:
	resume_caption.text=info
	persistence_label.text=warning+(" · View last match to export PGN" if finished and warning!="" else "")
	persistence_label.visible=warning!=""
	persistence_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	resume_caption.visible=started;resume_button.visible=started
	resume_button.text="View last match" if finished else "Continue match"
	progress_label.text="%d / %d puzzles"%[solved,total]
	call_deferred("_relayout")
func update_journey(rank_name:String,xp:int,crest_name:String,tint:Color)->void:
	if not is_instance_valid(journey_button):return
	journey_button.text="Royal Journey · %s · %d XP"%[rank_name,xp]
	journey_button.add_theme_font_size_override("font_size",25)
	journey_button.add_theme_color_override("font_color",Color("#f1d38d"))
	journey_crest_label.text="CREST · "+crest_name.to_upper()
	journey_crest_label.add_theme_color_override("font_color",tint)
	call_deferred("_relayout")
func set_safe_area(insets:Vector4)->void:
	safe_insets=insets;_relayout()
func _relayout()->void:
	if not is_instance_valid(header) or not is_instance_valid(dock):return
	var w:=minf(672.0,size.x-48.0-safe_insets.x-safe_insets.z)
	var x:float=(size.x-safe_insets.x-safe_insets.z-w)*0.5+safe_insets.x
	header.position=Vector2(x,24+safe_insets.y);header.size=Vector2(w,header.get_combined_minimum_size().y)
	hero.position=Vector2(x,header.position.y+header.size.y+32);hero.size=Vector2(w,hero.get_combined_minimum_size().y)
	dock.size=Vector2(w,dock.get_combined_minimum_size().y)
	dock.position=Vector2(x,size.y-safe_insets.w-24-dock.size.y)
