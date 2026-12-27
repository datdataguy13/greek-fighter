class_name HallScreen
extends Node2D

# The Hall of Heroes: what's been unlocked and how to unlock the rest, the
# story endings seen so far (to watch again), the saved victory chronicles,
# and a few records. Left / right changes the page.

const TABS := ["UNLOCKS", "ENDINGS", "CHRONICLES", "RECORDS"]
const ROW_Y := 196.0

var game: Game
var time := 0.0
var tab := 0
var sel := 0


func _ready() -> void:
	Music.play("select")
	var h: Dictionary = game.session.get("hall", {})
	tab = h.get("tab", 0)
	sel = h.get("sel", 0)
	Layer.add(self, -5, _paint_backdrop)


func _paint_backdrop(ci: CanvasItem) -> void:
	StageArt.draw(ci, "acropolis", 900.0, 0.0)
	ci.draw_rect(Rect2(0, 0, UI.W, UI.H), Color(0.04, 0.03, 0.1, 0.8))
	UI.halftone(ci, Rect2(0, 0, UI.W, UI.H), Color(1, 1, 1, 0.04), 30.0)


func _rows() -> int:
	match TABS[tab]:
		"ENDINGS":
			return Looks.ORDER.size()
		"CHRONICLES":
			return Progress.d()["chronicles"].size()
	return 0


func _physics_process(delta: float) -> void:
	time += delta
	var x0 := UI.W * 0.5 - TABS.size() * 110.0
	for k in TABS.size():
		if Touch.tap_in(Rect2(x0 + k * 220.0, 86, 220, 60)) and k != tab:
			tab = k
			sel = 0
			Sfx.play("move")
	_tap_row()
	var d := Controls.menu_dir()
	if d.x != 0:
		tab = posmod(tab + d.x, TABS.size())
		sel = 0
		Sfx.play("move")
	if d.y != 0 and _rows() > 0:
		sel = posmod(sel + d.y, _rows())
		Sfx.play("move")
	game.session["hall"] = {"tab": tab, "sel": sel}
	if Controls.back():
		Sfx.play("back")
		game.goto("title")
		return
	if Controls.confirm() and _rows() > 0:
		match TABS[tab]:
			"ENDINGS":
				var id: String = Looks.ORDER[sel]
				if Progress.d()["story"].get(id, 0) > 0 or Progress.all_unlocked():
					Sfx.play("ok")
					_watch_ending(id)
					return
				Sfx.play("back")
			"CHRONICLES":
				Sfx.play("ok")
				game.session["pending_chronicle"] = Progress.d()["chronicles"][sel]
				game.session["after_chronicle"] = "hall"
				game.goto("chronicle")
				return
	queue_redraw()


# A tap highlights an ending or a song, a second one opens it.
func _tap_row() -> void:
	var hit := -1
	if TABS[tab] == "ENDINGS":
		for c in 2:
			var r := Touch.row(ROW_Y, 50.0, 10, 170.0 + c * 480.0, 640.0 + c * 480.0)
			if r >= 0 and r + c * 10 < _rows():
				hit = r + c * 10
	elif TABS[tab] == "CHRONICLES":
		hit = Touch.row(ROW_Y, 40.0, _rows())
	if hit == sel and hit >= 0:
		Touch.pick()
	elif hit >= 0:
		sel = hit
		Sfx.play("move")


# Replays a fighter's ending page, as a stand-alone journey.
func _watch_ending(id: String) -> void:
	var boss: String = Story.DATA[id]["boss"]
	var ladder: Array = []
	for k in Story.FIGHTS:
		ladder.append({"opp": boss, "stage": Story.DATA[boss]["home"][0], "costume": 0, "kind": ""})
	game.session["story"] = {"me": id, "costume": Progress.GILDED if Progress.costume_unlocked(id, Progress.GILDED) else 0,
		"ladder": ladder, "idx": Story.FIGHTS, "continues": 0, "tries": 0, "replay": true}
	game.session["after_ending"] = "hall"
	game.goto("ending")


func _draw() -> void:
	UI.centered(self, 72, "HALL OF HEROES", 72, UI.GOLD)
	var x0 := UI.W * 0.5 - TABS.size() * 110.0
	for k in TABS.size():
		var on := k == tab
		UI.text(self, Vector2(x0 + k * 220.0, 128), TABS[k], 34 if on else 28, UI.GOLD if on else Color("9aa4c0"), HORIZONTAL_ALIGNMENT_CENTER, 220)
		if on:
			draw_rect(Rect2(x0 + k * 220.0 + 40.0, 138, 140, 5), UI.GOLD)
	match TABS[tab]:
		"UNLOCKS":
			_unlocks()
		"ENDINGS":
			_endings()
		"CHRONICLES":
			_chronicles()
		"RECORDS":
			_records()
	var hint := "LEFT / RIGHT: PAGE     %s: BACK" % Controls.back_label()
	if TABS[tab] in ["ENDINGS", "CHRONICLES"]:
		hint = "LEFT / RIGHT: PAGE     UP / DOWN: CHOOSE     %s: OPEN     %s: BACK" % [Controls.ok_label(), Controls.back_label()]
	UI.centered(self, 704, hint, 20, Color("9aa4c0"))


func _line(y: float, left: String, right: String, good: bool, note := "") -> void:
	UI.text(self, Vector2(180, y), left, 30, UI.CREAM)
	UI.text(self, Vector2(700, y), right, 28, Color("7fe07f") if good else Color("ff9a5a"))
	if note != "":
		UI.text(self, Vector2(200, y + 26), note, 20, Color("9aa4c0"), HORIZONTAL_ALIGNMENT_LEFT, -1, 2)


func _unlocks() -> void:
	var p := Progress.d()
	var y := ROW_Y
	for id: String in Progress.SECRET:
		var ok := Progress.fighter_unlocked(id)
		_line(y, "FIGHTER:  " + String(Roster.get_def(id)["name"]).to_upper(), "UNLOCKED" if ok else "LOCKED", ok,
			"" if ok else Progress.unlock_hint(id) + ".")
		y += 62.0
	var n := Looks.ORDER.size()
	var gold := 0
	var marble := 0
	for id: String in Looks.ORDER:
		gold += int(Progress.costume_unlocked(id, Progress.GILDED))
		marble += int(Progress.costume_unlocked(id, Progress.MARBLE))
	_line(y, "OUTFITS:  OLYMPIAN GOLD", "%d OF %d" % [gold, n], gold == n, "Finish Story Mode as a fighter to gild them.")
	y += 62.0
	_line(y, "OUTFITS:  MARBLE STATUE", "%d OF %d" % [marble, n], marble == n, "Win a Tournament as a fighter to carve them in marble.")
	y += 62.0
	var labs := Progress.labours_done()
	_line(y, "THE LABOURS OF HERACLES", "%d OF 12" % labs, labs >= 12, "Each one opens the next. All twelve wake the Titan.")
	y += 62.0
	_line(y, "THE TITAN'S RETURN", "WON" if p["titan"] else ("WAITING" if labs >= 12 else "LOCKED"), p["titan"])


func _endings() -> void:
	var seen: Dictionary = Progress.d()["story"]
	for k in Looks.ORDER.size():
		var id: String = Looks.ORDER[k]
		var col_x := 170.0 + (k / 10) * 480.0
		var y := ROW_Y + (k % 10) * 50.0
		var on := k == sel
		var ok: bool = seen.get(id, 0) > 0 or Progress.all_unlocked()
		var name := String(Roster.get_def(id)["name"]).to_upper()
		var text := (name + ":  " + String(Story.DATA[id]["ending_title"]).to_upper()) if ok else name + ":  ? ? ?"
		if not Progress.fighter_unlocked(id):
			text = "? ? ?"
		UI.text(self, Vector2(col_x, y), ("> " if on else "") + text, 24 if on else 21,
			UI.GOLD if on else (UI.CREAM if ok else Color("6a6a7a")), HORIZONTAL_ALIGNMENT_LEFT, 470, 3)


func _chronicles() -> void:
	var list: Array = Progress.d()["chronicles"]
	if list.is_empty():
		UI.centered(self, 320, "NO SONGS YET.", 44, Color("9aa4c0"))
		UI.centered(self, 370, "Finish a journey, the labours or a tournament, and the poets will write one.", 24, UI.CREAM)
		return
	for k in list.size():
		var on := k == sel
		var y := ROW_Y + k * 40.0
		UI.text(self, Vector2(220, y), ("> " if on else "") + String(list[k]["title"]).to_upper(), 30 if on else 26, UI.GOLD if on else UI.CREAM)
		UI.text(self, Vector2(900, y), list[k]["date"], 22, Color("9aa4c0"))


func _records() -> void:
	var p := Progress.d()
	var y := ROW_Y
	UI.text(self, Vector2(180, y), "FIGHTS FOUGHT:  %d" % p["fights"], 30, UI.CREAM)
	y += 50.0
	var clears := 0
	for id: String in p["story"]:
		clears += p["story"][id]
	UI.text(self, Vector2(180, y), "JOURNEYS FINISHED:  %d" % clears, 30, UI.CREAM)
	y += 50.0
	var crowns := 0
	var best := ""
	var most := 0
	for id: String in p["champions"]:
		crowns += p["champions"][id]
		if p["champions"][id] > most:
			most = p["champions"][id]
			best = id
	UI.text(self, Vector2(180, y), "TOURNAMENTS WON:  %d" % crowns, 30, UI.CREAM)
	if best != "":
		UI.text(self, Vector2(560, y), "(MOSTLY AS %s)" % String(Roster.get_def(best)["name"]).to_upper(), 24, Color("9ad0ff"))
	y += 50.0
	UI.text(self, Vector2(180, y), "LABOURS DONE:  %d OF 12%s" % [Progress.labours_done(), "   -   THE TITAN IS BEATEN" if p["titan"] else ""], 30, UI.CREAM)
	y += 70.0
	UI.text(self, Vector2(180, y), "JOURNEYS BY FIGHTER", 26, UI.GOLD)
	y += 36.0
	var k := 0
	for id: String in Looks.ORDER:
		if p["story"].get(id, 0) > 0:
			UI.text(self, Vector2(200 + (k % 3) * 300.0, y + (k / 3) * 30.0), "%s  x%d" % [String(Roster.get_def(id)["name"]).to_upper(), p["story"][id]], 22, UI.CREAM)
			k += 1
	if k == 0:
		UI.text(self, Vector2(200, y), "None yet.", 22, Color("9aa4c0"))
