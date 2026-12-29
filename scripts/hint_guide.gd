extends Control
class_name RoyalHintGuide
## Screen-space guide that sits over the 3D board but below HUD/modal controls.
## The numbered source and target are legible even when figures cover tile rings.
var start_point:=Vector2.ZERO
var end_point:=Vector2.ZERO
var active:=false
const GOLD:=Color("#ffdb84")
const INK:=Color("#10291f")
const SHADOW:=Color(0.04,0.09,0.07,0.94)

func _ready()->void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	hide()

func set_guide(from_:Vector2,to_:Vector2)->void:
	if active and start_point.is_equal_approx(from_) and end_point.is_equal_approx(to_):return
	start_point=from_;end_point=to_;active=true
	show();queue_redraw()

func clear_guide()->void:
	if not active:return
	active=false;hide();queue_redraw()

func _badge(point:Vector2,number:String)->void:
	draw_circle(point,19,SHADOW,true,-1,true)
	draw_arc(point,18,0,TAU,32,GOLD,3,true)
	var font:=get_theme_default_font()
	var width:=font.get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	draw_string(font,point+Vector2(-width*0.5,9),number,HORIZONTAL_ALIGNMENT_LEFT,-1,26,GOLD)

func _draw()->void:
	if not active:return
	var delta:=end_point-start_point
	if delta.length()<10:return
	var direction:=delta.normalized()
	var cross:=direction.orthogonal()
	# Numbered rings remain distinct from the prior-move amber markers and
	# legal-move green dots. Keep the arrow itself outside number circles.
	var a:=start_point+direction*19
	var b:=end_point-direction*22
	if a.distance_to(b)>10 and (b-a).dot(direction)>0:
		draw_line(a,b,SHADOW,13,true)
		draw_line(a,b,GOLD,6,true)
		var head:=PackedVector2Array([b+direction*3,b-direction*19+cross*14,b-direction*19-cross*14])
		draw_colored_polygon(head,SHADOW)
		var tip:=PackedVector2Array([b,b-direction*15+cross*9,b-direction*15-cross*9])
		draw_colored_polygon(tip,GOLD)
	_badge(start_point,"1");_badge(end_point,"2")
