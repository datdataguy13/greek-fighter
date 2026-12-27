class_name VersusScreen
extends Node2D

# Story mode's "loading screen": who you are about to fight and where, what
# they have to say about it, a tip for beating them, and how far along the
# journey you are. Before the rival and the final battle the two fighters
# talk it over, one speech bubble at a time.

const PIP := 50.0
const PIP_GAP := 8.0
const BUBBLE_Y := 268.0
const LINE_H := 33.0
const TYPE_SPEED := 2      # letters per frame
const IDLE_NEXT := 60 * 10 # frames before a line moves on by itself

var game: Game
var time := 0.0
var t := 0
var fight := {}
var talk: Array = []      # [speaker, wrapped lines, letter count]
var line_i := 0
var line_t := 0           # frames since the current line began
var bubble_lines := 1     # the tallest bubble, so the tip stays put
var tip_lines := PackedStringArray()
var stage_name := ""
var pips: Array[Portrait] = []

# The Pi build paints the arena and the coloured panels once, onto Layers
# that only move afterwards, and repaints each fighter every third frame, in
# turn. Repainting all of it every frame is what made this screen choppy.
var layered := not UI.AA
var backdrop: Layer
var fighter_layers: Array[Layer] = []


func _ready() -> void:
	Story.setup_fight(game.session)
	fight = Story.fight(game.session)
	for said: Array in Story.talk(game.session):
		var wrapped := UI.wrap(said[1], 28, 400.0)
		var n := 0
		for line in wrapped:
			n += line.length()
		talk.append([said[0], wrapped, n])
		bubble_lines = maxi(bubble_lines, wrapped.size())
	tip_lines = UI.wrap("TIP:  " + Story.DATA[fight["opp"]]["tip"], 22, 470.0)
	for s in StageArt.LIST:
		if s["id"] == fight["stage"]:
			stage_name = "%s  -  %s" % [s["name"], s["sub"]]
	var st: Dictionary = game.session["story"]
	var x0 := (UI.W - (Story.FIGHTS * PIP + (Story.FIGHTS - 1) * PIP_GAP)) * 0.5
	for i in Story.FIGHTS:
		var p := Portrait.new()
		p.size = Vector2(PIP, PIP)
		p.position = Vector2(x0 + i * (PIP + PIP_GAP), 628)
		p.zoom = 0.7
		p.flip = true
		p.border_w = 3.0
		# Beaten opponents are greyed out; the ones still to come stay a mystery.
		if i <= st["idx"]:
			p.set_look(Looks.dress(st["ladder"][i]["opp"], st["ladder"][i]["costume"]))
		p.dim = i < st["idx"]
		p.mouth = 2 if i < st["idx"] else 0
		p.bg = Color("3a4468") if i <= st["idx"] else Color("23283c")
		add_child(p)
		pips.append(p)
	if layered:
		backdrop = Layer.add(self, -5, func(ci: CanvasItem) -> void: StageArt.draw(ci, fight["stage"], 310.0, 0.0))
		Layer.add(self, -4, _paint_panels)
		for i in 2:
			fighter_layers.append(Layer.add(self, -3, _paint_fighter.bind(i, Transform2D.IDENTITY)))
		_place_layers()
	Music.play("versus")
	Music.prepare(fight["stage"])
	Sfx.play("gong", -6.0, 1.2)


func _physics_process(delta: float) -> void:
	time += delta
	t += 1
	if Touch.tapped():
		Touch.pick()
	if t > 30:
		line_t += 1
		var typed: bool = line_t * TYPE_SPEED >= talk[line_i][2]
		if Controls.confirm() and not typed:
			line_t = talk[line_i][2] / TYPE_SPEED + 1  # first press finishes the line
		elif Controls.confirm() or line_t > IDLE_NEXT:
			if line_i < talk.size() - 1:
				line_i += 1
				line_t = 0
				Sfx.play("move")
			else:
				Sfx.play("ok")
				game.goto("fight")
				return
	if layered:
		_place_layers()
	queue_redraw()


func _slide() -> float:
	return 1.0 - pow(1.0 - minf(1.0, t / 22.0), 3.0)


func _look(i: int) -> Dictionary:
	return Looks.dress(game.session["ids"][i], game.session["costumes"][i])


func _fighter_xf(i: int) -> Transform2D:
	var look := _look(i)
	var s: float = look.get("scale", 1.0) * 1.3
	var slide := _slide()
	var x := lerpf(-260.0, 200.0, slide) if i == 0 else lerpf(UI.W + 260.0, UI.W - 200.0, slide)
	return Transform2D(0.0, Vector2(s if i == 0 else -s, s), 0.0, Vector2(x, 560))


func _place_layers() -> void:
	Layer.drift(backdrop, sin(time * 0.3) * 40.0, 1.08)
	for i in 2:
		fighter_layers[i].transform = _fighter_xf(i)
		if t % 3 == i or t <= 1:
			fighter_layers[i].queue_redraw()


func _paint_panels(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.04, 0.03, 0.1, 0.62))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(0, 110), Vector2(470, 110), Vector2(380, 610), Vector2(0, 610)]), Color(UI.RED, 0.5))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(UI.W, 110), Vector2(UI.W - 380, 110), Vector2(UI.W - 470, 610), Vector2(UI.W, 610)]), Color(UI.BLUE, 0.5))
	UI.halftone(ci, Rect2(0, 110, UI.W, 500), Color(0, 0, 0, 0.16))


# A fighter and its shadow. On a Layer `xf` is the identity (the Layer
# itself is moved to _fighter_xf); otherwise it is _fighter_xf.
func _paint_fighter(ci: CanvasItem, i: int, xf: Transform2D) -> void:
	var look := _look(i)
	Rig.draw_shadow(ci, xf.origin, 0.0, absf(xf.x.x))
	Rig.draw(ci, xf, look, Poses.idle(time + i), {"time": time})


func _draw() -> void:
	var st: Dictionary = game.session["story"]
	if not layered:
		StageArt.draw(self, fight["stage"], 310.0 + sin(time * 0.3) * 60.0, time)
		_paint_panels(self)

	var boss: bool = fight["kind"] == "boss"
	UI.centered(self, 56, Story.heading(game.session), 50, UI.RED if boss else UI.GOLD)
	UI.centered(self, 92, stage_name.to_upper(), 26, UI.CREAM)

	var ids: Array = game.session["ids"]
	for i in 2:
		var def: Dictionary = Roster.get_def(ids[i])
		var left := i == 0
		if not layered:
			_paint_fighter(self, i, _fighter_xf(i))
		var align := HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT
		var tx := 30.0 if left else UI.W - 30.0 - 300.0
		UI.text(self, Vector2(tx, 604), def["name"].to_upper(), 46, UI.CREAM, align, 300)
		UI.text(self, Vector2(tx, 628), ("YOU" if left else def["title"]).to_upper(), 20, UI.P_COL[i].lightened(0.4), align, 300, 3)

	if t > 14:
		var pop := 1.0 + 1.2 * maxf(0.0, 1.0 - (t - 14) / 10.0)
		draw_set_transform(Vector2(UI.W * 0.5, 215), -0.06, Vector2(pop, pop))
		var w := UI.width("VS", 150)
		UI.text(self, Vector2(-w * 0.5 + 6, 8), "VS", 150, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		UI.text(self, Vector2(-w * 0.5, 0), "VS", 150, UI.GOLD, HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
		draw_set_transform_matrix(Transform2D.IDENTITY)

	if t > 30:
		_draw_bubble(ids)
		var y := BUBBLE_Y + 40.0 + bubble_lines * LINE_H + 66.0
		for line in tip_lines:
			UI.text(self, Vector2(0, y), line, 22, Color("9ad0ff"), HORIZONTAL_ALIGNMENT_CENTER, UI.W, 3)
			y += 26.0

	# The journey so far.
	for i in Story.FIGHTS:
		var p := pips[i].position
		if i == st["idx"]:
			var g := 4.0 + sin(time * 9.0) * 1.5
			draw_rect(Rect2(p - Vector2(g, g), Vector2(PIP, PIP) + Vector2(g, g) * 2.0), UI.GOLD, false, 5.0)
	var more := t > 30 and line_i < talk.size() - 1
	UI.centered(self, 708, ("%s = NEXT" if more else "%s = FIGHT!") % Controls.ok_label(), 20, Color("9aa4c0"))


# The line being said, in a bubble nudged towards whoever says it, with its
# tail pointing at them and their name on top. A lone taunt needs no name.
func _draw_bubble(ids: Array) -> void:
	var said: Array = talk[line_i]
	var who: int = said[0]
	var lines: PackedStringArray = said[1]
	var side := -1.0 if who == 0 else 1.0
	var h := 40.0 + lines.size() * LINE_H
	var r := Rect2(UI.W * 0.5 - 225.0 + side * 30.0, BUBBLE_Y, 450, h)
	var tail_x := r.position.x - 46.0 if who == 0 else r.end.x + 46.0
	UI.bubble(self, r, Vector2(tail_x, r.end.y + 36.0), lines, 28, line_t * TYPE_SPEED)
	if talk.size() > 1:
		var name: String = Roster.get_def(ids[who])["name"].to_upper()
		var align := HORIZONTAL_ALIGNMENT_LEFT if who == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		UI.text(self, Vector2(r.position.x + 6.0, r.position.y - 10.0), name, 26, UI.P_COL[who].lightened(0.45), align, r.size.x - 12.0, 4)


# Crosses on beaten opponents and question marks on the ones still to come.
# They are drawn by a child node so they land on top of the portraits.
func _enter_tree() -> void:
	var over := Node2D.new()
	over.z_index = 1
	over.draw.connect(_draw_marks.bind(over))
	add_child(over)


func _draw_marks(over: Node2D) -> void:
	var st: Dictionary = game.session["story"]
	for i in pips.size():
		var p := pips[i].position
		if i < st["idx"]:
			over.draw_line(p + Vector2(8, 8), p + Vector2(PIP - 8, PIP - 8), UI.RED, 6.0, UI.AA)
			over.draw_line(p + Vector2(PIP - 8, 8), p + Vector2(8, PIP - 8), UI.RED, 6.0, UI.AA)
		elif i > st["idx"]:
			var last := i == Story.FIGHTS - 1
			UI.text(over, Vector2(p.x, p.y + 38), "!" if last else "?", 34, UI.RED if last else Color("9aa4c0"), HORIZONTAL_ALIGNMENT_CENTER, PIP)
