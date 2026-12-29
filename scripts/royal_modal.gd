extends ColorRect
class_name RoyalModal
## Touch-sized, fully in-canvas modal. No platform Window/AcceptDialog or
## fixed-width text: all body copy wraps and scrolls on compact portrait phones.
signal confirmed
signal canceled
signal closed
signal custom_action(action:String)

var title: String = "":
	set(value):
		title=value
		if is_instance_valid(title_label):title_label.text=value
var dialog_text: String = "":
	set(value):
		dialog_text=value
		if is_instance_valid(body_text):body_text.text=value
var ok_button_text: String = "Close":
	set(value):
		ok_button_text=value
		if is_instance_valid(primary):primary.text=value
var dialog_autowrap:=true
var confirmation:=false
var panel:PanelContainer
var title_label:Label
var body_text:Label
var body_scroll:ScrollContainer
var primary:Button
var cancel:Button
var extra_actions:VBoxContainer
var modal_insets:=Vector4.ZERO

func _init(is_confirmation:bool=false)->void:
	confirmation=is_confirmation
	hide()

func _style(bg:Color,border:Color,radius:int=24)->StyleBoxFlat:
	var s:=StyleBoxFlat.new();s.bg_color=bg;s.border_color=border
	s.set_border_width_all(1);s.set_corner_radius_all(radius)
	s.content_margin_left=22;s.content_margin_right=22;s.content_margin_top=18;s.content_margin_bottom=18
	return s

func _button(parent:Node,value:String,action:Callable,primary_style:bool=false)->Button:
	var b:=Button.new();b.text=value;b.focus_mode=Control.FOCUS_ALL;b.custom_minimum_size.y=86
	b.size_flags_horizontal=Control.SIZE_EXPAND_FILL;b.add_theme_font_size_override("font_size",30)
	b.add_theme_color_override("font_color",Color("#17261f") if primary_style else Color("#f4ead4"))
	b.add_theme_color_override("font_hover_color",Color("#17261f") if primary_style else Color.WHITE)
	b.add_theme_stylebox_override("normal",_style(Color("#e4bc72") if primary_style else Color("#254338"),Color("#f6d998") if primary_style else Color("#668577"),26))
	b.add_theme_stylebox_override("hover",_style(Color("#f1cf8d") if primary_style else Color("#34584a"),Color("#efcd82"),26))
	b.add_theme_stylebox_override("pressed",_style(Color("#cba059") if primary_style else Color("#41614f"),Color("#f6d998"),26))
	b.add_theme_stylebox_override("disabled",_style(Color("#213029"),Color("#53665b"),26))
	parent.add_child(b);b.pressed.connect(action)
	return b

func _ready()->void:
	color=Color(0.012,0.027,0.022,0.86)
	mouse_filter=Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel=PanelContainer.new();panel.add_theme_stylebox_override("panel",_style(Color("#102a22"),Color("#d3b578"),30));add_child(panel)
	var stack:=VBoxContainer.new();stack.add_theme_constant_override("separation",18);panel.add_child(stack)
	var kicker:=Label.new();kicker.text="ROYAL CHESS";kicker.add_theme_font_size_override("font_size",20);kicker.add_theme_color_override("font_color",Color("#d6b277"));stack.add_child(kicker)
	title_label=Label.new();title_label.text=title;title_label.add_theme_font_size_override("font_size",37)
	title_label.add_theme_color_override("font_color",Color("#f5ead3"));title_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;stack.add_child(title_label)
	body_scroll=ScrollContainer.new();body_scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED;body_scroll.follow_focus=true;body_scroll.scroll_deadzone=14
	body_scroll.size_flags_vertical=Control.SIZE_EXPAND_FILL;stack.add_child(body_scroll)
	var content:=VBoxContainer.new();content.size_flags_horizontal=Control.SIZE_EXPAND_FILL;body_scroll.add_child(content)
	body_text=Label.new();body_text.text=dialog_text;body_text.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;body_text.mouse_filter=Control.MOUSE_FILTER_IGNORE
	body_text.add_theme_font_size_override("font_size",32);body_text.add_theme_color_override("font_color",Color("#e4e9db"));body_text.add_theme_constant_override("line_spacing",9)
	body_text.size_flags_horizontal=Control.SIZE_EXPAND_FILL;content.add_child(body_text)
	extra_actions=VBoxContainer.new();extra_actions.add_theme_constant_override("separation",10);stack.add_child(extra_actions)
	var row:=HBoxContainer.new();row.add_theme_constant_override("separation",12);stack.add_child(row)
	if confirmation:cancel=_button(row,"Cancel",dismiss)
	primary=_button(row,ok_button_text,_accept,true)
	resized.connect(_layout)
	_layout()

func set_safe_area(insets:Vector4)->void:
	modal_insets=insets;_layout()

func _layout()->void:
	if not is_instance_valid(panel):return
	var safe_width:=maxf(200,size.x-48-modal_insets.x-modal_insets.z)
	var safe_height:=maxf(240,size.y-48-modal_insets.y-modal_insets.w)
	var width:=minf(672,safe_width)
	# Give longer help/analysis content room, but a scroll container handles
	# any extra text rather than increasing the sheet beyond the safe area.
	var preferred_height:=930.0 if dialog_text.length()>340 else 760.0 if dialog_text.length()>170 else 620.0
	if confirmation and extra_actions.get_child_count()>0:preferred_height+=100
	var height:=minf(preferred_height,safe_height)
	panel.size=Vector2(width,height)
	panel.position=Vector2(modal_insets.x+(size.x-modal_insets.x-modal_insets.z-panel.size.x)*0.5,modal_insets.y+(size.y-modal_insets.y-modal_insets.w-panel.size.y)*0.5)

func popup_centered(_preferred:Vector2i=Vector2i.ZERO)->void:
	show();_layout()
	# Wrapped labels can report a transient larger minimum before the container
	# completes its pass. Reflow and center on the settled dimensions.
	call_deferred("_settle_layout")
	if OS.is_debug_build():print("ROYAL modal opened ",title)
	if is_instance_valid(body_scroll):body_scroll.scroll_vertical=0

func _settle_layout()->void:
	await get_tree().process_frame
	if visible:_layout()

func _accept()->void:
	hide();confirmed.emit();closed.emit()

func dismiss()->void:
	hide()
	if confirmation:canceled.emit()
	closed.emit()

func get_cancel_button()->Button:return cancel

func add_button(text_:String,_right:bool,action:String)->Button:
	return _button(extra_actions,text_,func():custom_action.emit(action))
