class_name Toast
extends CanvasLayer

# Little notices that slide in at the top of any screen: a controller
# plugging in or going away (and which player it's for), and things just
# unlocked (Progress.news).

const LIFE := 240

var items: Array = []   # {"text", "col", "t"}
var painter := Node2D.new()


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	painter.draw.connect(_paint)
	add_child(painter)
	Input.joy_connection_changed.connect(_on_pad)


func show_text(text: String, col: Color) -> void:
	items.append({"text": text, "col": col, "t": 0})
	if items.size() > 3:
		items.pop_front()


func _on_pad(device: int, connected: bool) -> void:
	var who := "PLAYER %d" % (device + 1) if device < 2 else "CONTROLLER %d" % (device + 1)
	if connected:
		var kind: String = Pads.TYPES[Controls.pad_types[device]]["name"] if device < Controls.PADS else "CONTROLLER"
		show_text("%s:  %s CONNECTED" % [who, kind], Color("7fe07f"))
	else:
		show_text("%s:  CONTROLLER DISCONNECTED" % who, Color("ff8a6a"))


func _process(_delta: float) -> void:
	while not Progress.news.is_empty():
		show_text(Progress.news.pop_front(), UI.GOLD)
	for i in range(items.size() - 1, -1, -1):
		items[i]["t"] += 1
		if items[i]["t"] > LIFE:
			items.remove_at(i)
	if not items.is_empty() or painter.get_meta("shown", false):
		painter.set_meta("shown", not items.is_empty())
		painter.queue_redraw()


func _paint() -> void:
	for k in items.size():
		var it: Dictionary = items[k]
		var t: int = it["t"]
		var slide := minf(1.0, t / 12.0) * minf(1.0, (LIFE - t) / 12.0)
		var w := UI.width(it["text"], 26) + 60.0
		var r := Rect2(UI.W * 0.5 - w * 0.5, -60.0 + slide * (70.0 + k * 52.0), w, 44)
		painter.draw_rect(r, Color(0.05, 0.04, 0.1, 0.92))
		painter.draw_rect(r, it["col"], false, 3.0)
		UI.text(painter, Vector2(r.position.x, r.position.y + 32), it["text"], 26, it["col"], HORIZONTAL_ALIGNMENT_CENTER, w, 3)
