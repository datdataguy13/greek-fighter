class_name StageSelectScreen
extends Node2D

# The last tile is RANDOM: it picks an arena when it is chosen.
const COLS := 7
const TW := 162.0
const TH := 91.0
const GAP := 14.0

# A clipped, scaled-down live view of one stage.
class Thumb:
	extends Control
	var stage_id := ""
	var time := 0.0

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := size.x / UI.W
		StageArt.draw(self, stage_id, 310.0, time, Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO))
		draw_rect(Rect2(Vector2.ZERO, size), UI.INK, false, 5.0)


var game: Game
var sel := 0
var time := 0.0
var thumbs: Array[Thumb] = []
var rng := RandomNumberGenerator.new()
var tick := 0
# The Pi build paints the background once onto a Layer and animates the
# highlighted arena at 20 frames a second instead of 60 (see VersusScreen).
var layered := not UI.AA


func _ready() -> void:
	Music.play("select")
	rng.randomize()
	if layered:
		Layer.add(self, -5, _paint_backdrop)
	for i in StageArt.LIST.size():
		if StageArt.LIST[i]["id"] == game.session["stage"]:
			sel = i
		var t := Thumb.new()
		t.stage_id = StageArt.LIST[i]["id"]
		t.size = Vector2(TW, TH)
		t.position = _pos(i)
		add_child(t)
		thumbs.append(t)


func _pos(i: int) -> Vector2:
	var x0 := (UI.W - (COLS * TW + (COLS - 1) * GAP)) * 0.5
	return Vector2(x0 + (i % COLS) * (TW + GAP), 200.0 + (i / COLS) * (TH + 130.0))


func _physics_process(delta: float) -> void:
	time += delta
	# A tap shows an arena, a second one picks it.
	for i in StageArt.LIST.size() + 1:
		if Touch.tap_in(Rect2(_pos(i), Vector2(TW, TH + 60.0))):
			if i == sel:
				Touch.pick()
			else:
				sel = i
				Sfx.play("move")
	var d := Controls.menu_dir()
	if d != Vector2i.ZERO:
		var n := StageArt.LIST.size() + 1  # + RANDOM
		var rows := ceili(float(n) / COLS)
		var col := posmod(sel % COLS + d.x, COLS)
		var row := posmod(sel / COLS + d.y, rows)
		sel = mini(row * COLS + col, n - 1)
		Sfx.play("move")
	var rnd := sel == StageArt.LIST.size()
	if Controls.confirm():
		var pick: int = rng.randi() % StageArt.LIST.size() if rnd else sel
		game.session["stage"] = StageArt.LIST[pick]["id"]
		Sfx.play("ok")
		game.goto("fight")
		return
	if Controls.back():
		Sfx.play("back")
		game.goto("select")
		return
	# Only the highlighted arena animates, to keep this screen cheap.
	tick += 1
	if not rnd:
		Music.prepare(StageArt.LIST[sel]["id"])
		if not layered or tick % 3 == 0 or d != Vector2i.ZERO:
			thumbs[sel].time = time
			thumbs[sel].queue_redraw()
	queue_redraw()


func _draw() -> void:
	if not layered:
		_paint_backdrop(self)
	var n := StageArt.LIST.size()
	for i in n + 1:
		var p := _pos(i)
		var on := i == sel
		if on:
			var g := 7.0 + sin(time * 10.0) * 2.0
			draw_rect(Rect2(p - Vector2(g, g), Vector2(TW, TH) + Vector2(g, g) * 2.0), UI.GOLD, false, 7.0)
		var name: String = "RANDOM" if i == n else StageArt.LIST[i]["name"]
		var sub: String = "Any arena" if i == n else StageArt.LIST[i]["sub"]
		if i == n:
			draw_rect(Rect2(p, Vector2(TW, TH)), Color("23283c"))
			UI.halftone(self, Rect2(p, Vector2(TW, TH)), Color(1, 1, 1, 0.08), 22.0)
			UI.text(self, p + Vector2(0, TH * 0.5 + 30), "?", 80, UI.GOLD, HORIZONTAL_ALIGNMENT_CENTER, TW)
			draw_rect(Rect2(p, Vector2(TW, TH)), UI.INK, false, 5.0)
		# Long names shrink to fit under their tile.
		var fs := 26
		while fs > 14 and UI.width(name.to_upper(), fs) > TW - 6.0:
			fs -= 1
		UI.text(self, Vector2(p.x, p.y + TH + 34), name.to_upper(), fs, UI.GOLD if on else UI.CREAM,
			HORIZONTAL_ALIGNMENT_CENTER, TW)
		UI.text(self, Vector2(p.x, p.y + TH + 58), sub.to_upper(), 18, Color("9aa4c0"),
			HORIZONTAL_ALIGNMENT_CENTER, TW, 2)
	UI.centered(self, 704, "%s = FIGHT!      %s = BACK" % [Controls.ok_label(), Controls.back_label()], 22, Color("9aa4c0"))


func _paint_backdrop(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color("1c2340"))
	UI.halftone(ci, Rect2(0, 0, UI.W, UI.H), Color(1, 1, 1, 0.05), 30.0)
	UI.centered(ci, 90, "CHOOSE YOUR ARENA", 70, UI.GOLD)
