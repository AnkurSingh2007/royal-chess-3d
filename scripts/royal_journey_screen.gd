extends Control
class_name RoyalJourneyScreen
signal closed
signal practice
signal crest_selected(id:String)
var panel:PanelContainer
var title_label:Label
var rank_label:Label
var xp_label:Label
var progress_label:Label
var progress:ProgressBar
var achievement_rows:VBoxContainer
var crest_selector:OptionButton
var crest_icon:TextureRect
var practice_button:Button
var close_button:Button
var scroll:ScrollContainer
var safe_insets:=Vector4.ZERO
var choice_ids:Array[String]=[]

func _style(bg:Color,border:Color,r:=26)->StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=bg;s.border_color=border;s.set_border_width_all(1);s.set_corner_radius_all(r)
	s.content_margin_left=18;s.content_margin_right=18;s.content_margin_top=15;s.content_margin_bottom=15
	return s

func _label(parent:Node,body:String,font_size:int,tint:=Color("#f5ead3"))->Label:
	var l:=Label.new();l.text=body;l.add_theme_font_size_override("font_size",font_size);l.add_theme_color_override("font_color",tint);l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;parent.add_child(l);return l

func _button(parent:Node,body:String,fn:Callable,primary:=false)->Button:
	var b:=Button.new();b.text=body;b.custom_minimum_size.y=84;b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.add_theme_font_size_override("font_size",29)
	var gold:=Color("#dfb66c") if primary else Color("#24463a")
	b.add_theme_color_override("font_color",Color("#17281d") if primary else Color("#f3e5c4"))
	b.add_theme_stylebox_override("normal",_style(gold,Color("#e8c98a"),25));b.add_theme_stylebox_override("hover",_style(Color("#e8c98a") if primary else Color("#345947"),Color("#f0d799"),25));b.add_theme_stylebox_override("pressed",_style(Color("#d4ab61"),Color("#e8d399"),25));b.pressed.connect(fn);parent.add_child(b);return b

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);mouse_filter=Control.MOUSE_FILTER_STOP
	var dim:=ColorRect.new();dim.color=Color(0.012,0.025,0.02,0.9);add_child(dim);dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT);dim.mouse_filter=Control.MOUSE_FILTER_STOP
	panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",_style(Color("#102a22"),Color("#d1b078"),32));add_child(panel)
	var body:=VBoxContainer.new();body.add_theme_constant_override("separation",14);panel.add_child(body)
	_label(body,"ROYAL CHESS  ·  YOUR PROGRESS",21,Color("#d6b77b"))
	title_label=_label(body,"Royal Journey",43)
	_label(body,"Build your personal rank through offline practice.",25,Color("#bdcfbf"))
	scroll=ScrollContainer.new();scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;scroll.follow_focus=true;scroll.scroll_deadzone=14;scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;body.add_child(scroll)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_theme_constant_override("separation",13);scroll.add_child(content)
	var hero_card:=PanelContainer.new();hero_card.add_theme_stylebox_override("panel",_style(Color("#1c3b30"),Color("#b49252"),24));content.add_child(hero_card)
	var hero:=VBoxContainer.new();hero.add_theme_constant_override("separation",10);hero_card.add_child(hero)
	var rankrow:=HBoxContainer.new();rankrow.add_theme_constant_override("separation",13);hero.add_child(rankrow)
	crest_icon=TextureRect.new();crest_icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE;crest_icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED;crest_icon.custom_minimum_size=Vector2(92,92);rankrow.add_child(crest_icon)
	var rank_col:=VBoxContainer.new();rank_col.size_flags_horizontal=Control.SIZE_EXPAND_FILL;rankrow.add_child(rank_col)
	rank_label=_label(rank_col,"Court Page",38,Color("#f7d894"));xp_label=_label(rank_col,"0 XP · 0 / 600 puzzles",24,Color("#d8e6d2"))
	progress=ProgressBar.new();progress.show_percentage=false;progress.custom_minimum_size.y=24;progress.add_theme_stylebox_override("background",_style(Color("#0d2118"),Color("#365548"),12));progress.add_theme_stylebox_override("fill",_style(Color("#d7ad60"),Color("#f4dca0"),12));hero.add_child(progress)
	progress_label=_label(hero,"Next rank",24,Color("#e8d6aa"))
	_label(content,"EARNED CREST · COSMETIC TITLE",25,Color("#d6b77b"))
	crest_selector=OptionButton.new();crest_selector.custom_minimum_size.y=82;crest_selector.add_theme_font_size_override("font_size",29);crest_selector.add_theme_stylebox_override("normal",_style(Color("#193b30"),Color("#718979"),22));crest_selector.get_popup().add_theme_font_size_override("font_size",28);crest_selector.get_popup().add_theme_constant_override("v_separation",15);content.add_child(crest_selector)
	crest_selector.item_selected.connect(func(i:int):
		if i>=0 and i<choice_ids.size():crest_selected.emit(choice_ids[i]))
	_label(content,"Earn 25 XP for each new solved puzzle. Repeating a puzzle does not award extra XP.",24,Color("#c4d4c4"))
	_label(content,"ACHIEVEMENTS",27,Color("#e5c887"))
	achievement_rows=VBoxContainer.new();achievement_rows.add_theme_constant_override("separation",9);content.add_child(achievement_rows)
	practice_button=_button(body,"Continue practice",func():practice.emit(),true)
	close_button=_button(body,"Back to home",func():closed.emit())
	resized.connect(_layout);hide()

func refresh(data:Dictionary,selection:Dictionary)->void:
	if not is_instance_valid(rank_label):return
	var rank:Dictionary=data.rank
	rank_label.text=str(rank.name);rank_label.add_theme_color_override("font_color",Color(str(rank.color)))
	xp_label.text="%d XP · %d / %d puzzles"%[data.xp,data.solved,data.total]
	var next:Dictionary=data.next
	progress.min_value=float(rank.solves)
	progress.max_value=float(next.solves if not next.is_empty() else maxi(int(rank.solves)+1,int(data.total)))
	progress.value=float(data.solved) if not next.is_empty() else progress.max_value
	progress_label.text="Highest rank earned" if next.is_empty() else "%d more to %s"%[maxi(0,int(next.solves)-int(data.solved)),next.name]
	crest_icon.texture=load("res://assets/symbols/ivory_%s.svg"%selection.crest)
	crest_icon.modulate=Color(str(selection.color))
	choice_ids.clear();crest_selector.clear()
	for rank_ in data.unlocked:
		choice_ids.append(str(rank_.id));crest_selector.add_item(str(rank_.name))
	var i:=choice_ids.find(str(selection.id));crest_selector.select(maxi(0,i))
	for node in achievement_rows.get_children():node.free()
	for badge in data.badges:
		var card:=PanelContainer.new();card.add_theme_stylebox_override("panel",_style(Color("#213e32") if badge.earned else Color("#162b23"),Color("#c4a367") if badge.earned else Color("#3f5747"),21));achievement_rows.add_child(card)
		var row:=HBoxContainer.new();row.add_theme_constant_override("separation",12);card.add_child(row)
		var em:=_label(row,"EARNED" if badge.earned else "LOCKED",21,Color("#f3d58f") if badge.earned else Color("#a7b9ab"));em.custom_minimum_size.x=112
		var texts:=VBoxContainer.new();texts.size_flags_horizontal=Control.SIZE_EXPAND_FILL;row.add_child(texts)
		_label(texts,str(badge.name),28);_label(texts,str(badge.label),23,Color("#b7cbb4"))
	practice_button.text="Replay puzzles" if data.solved>=data.total and data.total>0 else "Continue practice"

func show_journey(data:Dictionary,selection:Dictionary)->void:
	refresh(data,selection);show();scroll.scroll_vertical=0;_layout();call_deferred("_settle_layout")
func _settle_layout()->void:
	await get_tree().process_frame
	if visible:_layout()
func set_safe_area(insets:Vector4)->void:safe_insets=insets;_layout()
func _layout()->void:
	if not is_instance_valid(panel):return
	var w:=minf(684.0,maxf(340.0,size.x-safe_insets.x-safe_insets.z-48))
	var h:=minf(1320.0,maxf(360.0,size.y-safe_insets.y-safe_insets.w-48))
	panel.size=Vector2(w,h);panel.position=Vector2(safe_insets.x+(size.x-safe_insets.x-safe_insets.z-panel.size.x)*0.5,safe_insets.y+(size.y-safe_insets.y-safe_insets.w-panel.size.y)*0.5)
