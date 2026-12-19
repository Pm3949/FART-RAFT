@tool
class_name PartyIcon
extends Control
## Crisp anti-aliased procedural vector icon control for FART RAFT's tropical party UI.

@export var icon_name: String = "play":
	set(v):
		icon_name = v
		queue_redraw()

@export var icon_color: Color = Color("#17233D"):
	set(v):
		icon_color = v
		queue_redraw()

@export var accent_color: Color = Color("#FFD166"):
	set(v):
		accent_color = v
		queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if custom_minimum_size == Vector2.ZERO:
		custom_minimum_size = Vector2(22, 22)


func _draw() -> void:
	var sz: Vector2 = size
	if sz.x < 4.0 or sz.y < 4.0:
		return
	var c: Vector2 = sz * 0.5
	var r: float = minf(sz.x, sz.y) * 0.42
	var lw: float = maxf(1.8, r * 0.22)

	match icon_name:
		"play":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.55, -r * 0.78),
				c + Vector2(r * 0.85, 0.0),
				c + Vector2(-r * 0.55, r * 0.78),
			])
			draw_colored_polygon(pts, icon_color)
		"pause":
			var w: float = r * 0.34
			var h: float = r * 1.35
			draw_rect(Rect2(c.x - r * 0.58, c.y - h * 0.5, w, h), icon_color)
			draw_rect(Rect2(c.x + r * 0.24, c.y - h * 0.5, w, h), icon_color)
		"back", "prev":
			var pts := PackedVector2Array([
				c + Vector2(r * 0.32, -r * 0.7),
				c + Vector2(-r * 0.55, 0.0),
				c + Vector2(r * 0.32, r * 0.7),
			])
			draw_polyline(pts, icon_color, lw * 1.25, true)
		"next":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.32, -r * 0.7),
				c + Vector2(r * 0.55, 0.0),
				c + Vector2(-r * 0.32, r * 0.7),
			])
			draw_polyline(pts, icon_color, lw * 1.25, true)
		"restart":
			draw_arc(c, r * 0.72, -PI * 0.75, PI * 0.85, 20, icon_color, lw, true)
			var tip := c + Vector2(cos(-PI * 0.75), sin(-PI * 0.75)) * r * 0.72
			var arrow := PackedVector2Array([
				tip + Vector2(-r * 0.35, -r * 0.05),
				tip + Vector2(r * 0.2, -r * 0.38),
				tip + Vector2(r * 0.25, r * 0.28),
			])
			draw_colored_polygon(arrow, icon_color)
		"fart", "cloud":
			draw_circle(c + Vector2(-r * 0.32, r * 0.08), r * 0.42, icon_color)
			draw_circle(c + Vector2(r * 0.06, -r * 0.16), r * 0.48, icon_color)
			draw_circle(c + Vector2(r * 0.44, r * 0.10), r * 0.38, icon_color)
			draw_rect(Rect2(c.x - r * 0.36, c.y + r * 0.06, r * 0.82, r * 0.44), icon_color)
		"boost", "bolt":
			var bolt := PackedVector2Array([
				c + Vector2(r * 0.12, -r * 0.92),
				c + Vector2(-r * 0.52, r * 0.08),
				c + Vector2(-r * 0.04, r * 0.08),
				c + Vector2(-r * 0.22, r * 0.92),
				c + Vector2(r * 0.55, -r * 0.12),
				c + Vector2(r * 0.04, -r * 0.12),
			])
			draw_colored_polygon(bolt, icon_color)
		"jump", "up":
			var shaft := PackedVector2Array([
				c + Vector2(0, -r * 0.75),
				c + Vector2(0, r * 0.75),
			])
			draw_line(shaft[0], shaft[1], icon_color, lw * 1.15, true)
			var head := PackedVector2Array([
				c + Vector2(-r * 0.55, -r * 0.15),
				c + Vector2(0, -r * 0.78),
				c + Vector2(r * 0.55, -r * 0.15),
			])
			draw_polyline(head, icon_color, lw * 1.15, true)
		"down":
			draw_line(c + Vector2(0, -r * 0.75), c + Vector2(0, r * 0.75), icon_color, lw * 1.15, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(-r * 0.55, r * 0.15),
				c + Vector2(0, r * 0.78),
				c + Vector2(r * 0.55, r * 0.15),
			]), icon_color, lw * 1.15, true)
		"left":
			draw_line(c + Vector2(r * 0.75, 0), c + Vector2(-r * 0.75, 0), icon_color, lw * 1.15, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(-r * 0.15, -r * 0.55),
				c + Vector2(-r * 0.78, 0),
				c + Vector2(-r * 0.15, r * 0.55),
			]), icon_color, lw * 1.15, true)
		"right":
			draw_line(c + Vector2(-r * 0.75, 0), c + Vector2(r * 0.75, 0), icon_color, lw * 1.15, true)
			draw_polyline(PackedVector2Array([
				c + Vector2(r * 0.15, -r * 0.55),
				c + Vector2(r * 0.78, 0),
				c + Vector2(r * 0.15, r * 0.55),
			]), icon_color, lw * 1.15, true)
		"slap":
			var pts := PackedVector2Array()
			for i: int in range(10):
				var ang: float = (float(i) / 10.0) * TAU - PI * 0.5
				var rad: float = r * 0.88 if (i % 2 == 0) else r * 0.44
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, icon_color)
			draw_circle(c, r * 0.25, accent_color)
		"crown":
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.82, r * 0.52),
				c + Vector2(-r * 0.90, -r * 0.35),
				c + Vector2(-r * 0.38, r * 0.05),
				c + Vector2(0.0, -r * 0.65),
				c + Vector2(r * 0.38, r * 0.05),
				c + Vector2(r * 0.90, -r * 0.35),
				c + Vector2(r * 0.82, r * 0.52),
			])
			draw_colored_polygon(pts, icon_color)
		"trophy":
			draw_rect(Rect2(c.x - r * 0.48, c.y - r * 0.75, r * 0.96, r * 0.72), icon_color)
			draw_arc(c + Vector2(-r * 0.52, -r * 0.42), r * 0.28, PI * 0.5, PI * 1.5, 10, icon_color, lw)
			draw_arc(c + Vector2(r * 0.52, -r * 0.42), r * 0.28, -PI * 0.5, PI * 0.5, 10, icon_color, lw)
			draw_rect(Rect2(c.x - r * 0.14, c.y - r * 0.05, r * 0.28, r * 0.48), icon_color)
			draw_rect(Rect2(c.x - r * 0.48, c.y + r * 0.43, r * 0.96, r * 0.24), icon_color)
		"star":
			var pts := PackedVector2Array()
			for i: int in range(10):
				var ang: float = (float(i) / 10.0) * TAU - PI * 0.5
				var rad: float = r * 0.92 if (i % 2 == 0) else r * 0.42
				pts.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(pts, icon_color)
		"flag", "tracks":
			draw_line(c + Vector2(-r * 0.55, -r * 0.82), c + Vector2(-r * 0.55, r * 0.85), icon_color, lw, true)
			var flag_pts := PackedVector2Array([
				c + Vector2(-r * 0.52, -r * 0.78),
				c + Vector2(r * 0.78, -r * 0.44),
				c + Vector2(-r * 0.52, -r * 0.05),
			])
			draw_colored_polygon(flag_pts, icon_color)
		"lobby", "crew":
			draw_circle(c + Vector2(-r * 0.28, -r * 0.32), r * 0.30, icon_color)
			draw_arc(c + Vector2(-r * 0.28, r * 0.58), r * 0.48, PI, TAU, 14, icon_color, lw * 1.4, true)
			draw_circle(c + Vector2(r * 0.38, -r * 0.24), r * 0.24, icon_color)
			draw_arc(c + Vector2(r * 0.38, r * 0.58), r * 0.38, PI, TAU, 14, icon_color, lw * 1.2, true)
		"character":
			draw_circle(c + Vector2(0, -r * 0.28), r * 0.36, icon_color)
			draw_arc(c + Vector2(0, r * 0.72), r * 0.62, PI * 1.08, PI * 1.92, 16, icon_color, lw * 1.5, true)
		"captain":
			# Ship's helm / captain steering wheel
			draw_arc(c, r * 0.56, 0.0, TAU, 24, icon_color, lw * 1.15, true)
			draw_circle(c, r * 0.18, icon_color)
			for i: int in range(6):
				var ang: float = float(i) * PI / 3.0 - PI * 0.5
				var dir := Vector2(cos(ang), sin(ang))
				draw_line(c + dir * r * 0.18, c + dir * r * 0.88, icon_color, lw * 1.05, true)
				draw_circle(c + dir * r * 0.88, r * 0.11, icon_color)
		"settings", "gear":
			draw_arc(c, r * 0.52, 0.0, TAU, 20, icon_color, lw * 1.25, true)
			for i: int in range(6):
				var ang: float = float(i) * PI / 3.0
				var p1 := c + Vector2(cos(ang), sin(ang)) * r * 0.62
				var p2 := c + Vector2(cos(ang), sin(ang)) * r * 0.88
				draw_line(p1, p2, icon_color, lw * 1.35, true)
		"tune", "sliders":
			for row_i: int in range(3):
				var y_pos: float = c.y + float(row_i - 1) * r * 0.55
				draw_line(Vector2(c.x - r * 0.78, y_pos), Vector2(c.x + r * 0.78, y_pos), icon_color, lw * 0.9, true)
				var knob_x: float = c.x + (0.35 if row_i == 0 else (-0.3 if row_i == 1 else 0.1)) * r
				draw_circle(Vector2(knob_x, y_pos), r * 0.22, icon_color)
		"shop":
			draw_rect(Rect2(c.x - r * 0.68, c.y - r * 0.25, r * 1.36, r * 0.98), icon_color)
			draw_arc(c + Vector2(0, -r * 0.25), r * 0.42, PI, TAU, 14, icon_color, lw, true)
		"timer":
			draw_arc(c + Vector2(0, r * 0.08), r * 0.68, 0.0, TAU, 24, icon_color, lw, true)
			draw_line(c + Vector2(0, r * 0.08), c + Vector2(0, -r * 0.34), icon_color, lw, true)
			draw_line(c + Vector2(0, r * 0.08), c + Vector2(r * 0.36, r * 0.22), icon_color, lw, true)
		"speed":
			draw_arc(c + Vector2(0, r * 0.24), r * 0.78, PI, TAU, 20, icon_color, lw, true)
			draw_line(c + Vector2(0, r * 0.24), c + Vector2(r * 0.45, -r * 0.32), accent_color, lw * 1.1, true)
		"check":
			draw_polyline(PackedVector2Array([
				c + Vector2(-r * 0.65, 0.0),
				c + Vector2(-r * 0.15, r * 0.55),
				c + Vector2(r * 0.72, -r * 0.55),
			]), icon_color, lw * 1.35, true)
		"lock":
			draw_arc(c + Vector2(0, -r * 0.25), r * 0.38, PI, TAU, 14, icon_color, lw, true)
			draw_rect(Rect2(c.x - r * 0.56, c.y - r * 0.12, r * 1.12, r * 0.85), icon_color)
		"sound":
			var speaker := PackedVector2Array([
				c + Vector2(-r * 0.72, -r * 0.28),
				c + Vector2(-r * 0.25, -r * 0.28),
				c + Vector2(r * 0.22, -r * 0.68),
				c + Vector2(r * 0.22, r * 0.68),
				c + Vector2(-r * 0.25, r * 0.28),
				c + Vector2(-r * 0.72, r * 0.28),
			])
			draw_colored_polygon(speaker, icon_color)
			draw_arc(c + Vector2(r * 0.32, 0), r * 0.42, -0.7, 0.7, 8, icon_color, lw * 0.9, true)
		"copy":
			draw_rect(Rect2(c.x - r * 0.65, c.y - r * 0.65, r * 0.9, r * 1.05), icon_color, false, lw)
			draw_rect(Rect2(c.x - r * 0.25, c.y - r * 0.25, r * 0.9, r * 1.05), icon_color, true)
		"warning", "popped":
			var tri := PackedVector2Array([
				c + Vector2(0, -r * 0.82),
				c + Vector2(r * 0.82, r * 0.68),
				c + Vector2(-r * 0.82, r * 0.68),
			])
			draw_colored_polygon(tri, icon_color)
			draw_line(c + Vector2(0, -r * 0.28), c + Vector2(0, r * 0.18), accent_color, lw * 1.1, true)
			draw_circle(c + Vector2(0, r * 0.44), r * 0.11, accent_color)
		"coin":
			draw_circle(c, r * 0.78, icon_color)
			draw_circle(c, r * 0.52, accent_color)
		"home":
			var roof := PackedVector2Array([
				c + Vector2(0.0, -r * 0.85),
				c + Vector2(r * 0.88, -r * 0.05),
				c + Vector2(-r * 0.88, -r * 0.05),
			])
			draw_colored_polygon(roof, icon_color)
			draw_rect(Rect2(c.x - r * 0.58, c.y - r * 0.08, r * 1.16, r * 0.84), icon_color)
			draw_rect(Rect2(c.x - r * 0.18, c.y + r * 0.25, r * 0.36, r * 0.51), accent_color)
		"heart":
			draw_circle(c + Vector2(-r * 0.34, -r * 0.18), r * 0.42, icon_color)
			draw_circle(c + Vector2(r * 0.34, -r * 0.18), r * 0.42, icon_color)
			var pts := PackedVector2Array([
				c + Vector2(-r * 0.74, -r * 0.05),
				c + Vector2(r * 0.74, -r * 0.05),
				c + Vector2(0.0, r * 0.82),
			])
			draw_colored_polygon(pts, icon_color)
		_:
			draw_circle(c, r * 0.65, icon_color)
