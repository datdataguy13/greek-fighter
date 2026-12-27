class_name ChronicleScreen
extends Node2D

# A victory chronicle (Chronicle), written out on a scroll a letter at a
# time: session["pending_chronicle"] after a win, or one picked in the Hall
# of Heroes. Afterwards the game goes to session["after_chronicle"].

const SIZE := 24
const LINE_H := 31.0
const TOP := 200.0
const BOTTOM := 620.0

var game: Game
var time := 0.0
var t := 0
var title := ""
var rows: Array = []      # wrapped lines, "" for a gap between verses
var total := 0
var scroll := 0.0


func _ready() -> void:
	var song: Dictionary = game.session.get("pending_chronicle", {"title": "", "lines": []})
	title = song["title"]
	for line: String in song["lines"]:
		if line == "":
			rows.append("")
			continue
		var wrapped := UI.wrap(line, SIZE, 900.0)
		for k in wrapped.size():
			rows.append(("      " if k > 0 else "") + wrapped[k])
	for r: String in rows:
		total += r.length() + 6
	Music.play("ending")
	Layer.add(self, -5, _paint_backdrop)


func _paint_backdrop(ci: CanvasItem) -> void:
	StageArt.draw(ci, "acropolis", 400.0, 0.0)
	ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.04, 0.03, 0.1, 0.55))
	var r := Rect2(150, 60, 980, 620)
	ci.draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.4))
	ci.draw_rect(r, Color("efe2c0"))
	ci.draw_rect(Rect2(r.position, Vector2(r.size.x, 26)), Color("d8c49a"))
	ci.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 26), Vector2(r.size.x, 26)), Color("d8c49a"))
	ci.draw_rect(r, UI.INK, false, 5.0)
	# A Greek key border along the top and bottom of the scroll.
	for k in 24:
		for y in [r.position.y + 44.0, r.end.y - 44.0]:
			var x := r.position.x + 30.0 + k * 38.0
			ci.draw_polyline(PackedVector2Array([Vector2(x, y + 8), Vector2(x, y - 8), Vector2(x + 24, y - 8), Vector2(x + 24, y + 4),
				Vector2(x + 10, y + 4), Vector2(x + 10, y - 2)]), Color("a8783a"), 3.0)


func _physics_process(delta: float) -> void:
	time += delta
	t += 1
	if Touch.tapped():
		Touch.pick()
	var shown := t * 2
	var done := shown >= total
	# Keep the line being written in view; up and down scroll once it's done.
	var written := 0
	var row := 0
	for r: String in rows:
		written += r.length() + 6
		if written > shown:
			break
		row += 1
	var want := maxf(0.0, (row + 1) * LINE_H - (BOTTOM - TOP))
	if done:
		scroll = clampf(scroll + Controls.menu_dir().y * LINE_H * 3.0, 0.0, maxf(0.0, rows.size() * LINE_H - (BOTTOM - TOP)))
	else:
		scroll = maxf(scroll, want)
	if t > 15 and (Controls.confirm() or Controls.back()):
		if not done:
			t = total
		else:
			Sfx.play("ok")
			game.session.erase("pending_chronicle")
			game.goto(game.session.get("after_chronicle", "title"))
			return
	queue_redraw()


func _draw() -> void:
	UI.text(self, Vector2(150, 164), title.to_upper(), 46, Color("8a2a1a"), HORIZONTAL_ALIGNMENT_CENTER, 980, 0)
	var shown := t * 2
	var y := TOP + SIZE - scroll
	for r: String in rows:
		if shown <= 0:
			break
		if y > TOP - 4 and y < BOTTOM + SIZE:
			draw_string(UI.font(), Vector2(210, y), r.substr(0, shown), HORIZONTAL_ALIGNMENT_LEFT, -1, SIZE, Color("3a2416"))
		shown -= r.length() + 6
		y += LINE_H
	if shown > 0 or t * 2 >= total:
		var more := rows.size() * LINE_H > BOTTOM - TOP
		var hint := "%s: CONTINUE" % Controls.ok_label()
		if more:
			hint = "UP / DOWN: READ     " + hint
		UI.centered(self, 712, hint, 20, UI.CREAM)
