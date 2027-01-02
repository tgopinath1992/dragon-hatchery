extends BTTest

func test_paint_rule() -> void:
	eq(DragonGame.mix("red", "yellow"), "orange")
	eq(DragonGame.mix("blue", "yellow"), "green")
	eq(DragonGame.mix("blue", "red"), "purple")
	eq(DragonGame.mix("orange", "blue"), "silver", "all three paints make silver")
	eq(DragonGame.mix("orange", "red"), "red")
	eq(DragonGame.mix("orange", "green"), "yellow", "two mixed colours go back to what they share")
	eq(DragonGame.mix("silver", "silver"), "gold")
	eq(DragonGame.mix("silver", "red"), "red", "silver lets the other colour through")
	for a in ["red", "yellow", "blue", "orange", "green", "purple", "silver", "gold"]:
		for b in ["red", "yellow", "blue", "orange", "green", "purple", "silver", "gold"]:
			eq(DragonGame.mix(a, b), DragonGame.mix(b, a), "order does not matter for colours")

func test_breeding_is_a_rule() -> void:
	var g := DragonGame.new()
	g.home = 1
	g.wallet.add("coins", 1000.0)
	var a := g._join("drake", "red", "plain", -1)
	var b := g._join("serpent", "blue", "striped", -1)
	eq(g.child(a, b), ["drake", "purple", "striped"])
	ok(not g.breed(a, a), "not with itself")
	ok(g.breed(a, b), "an egg")
	eq(g.eggs.size(), 2)
	ok(not g.breed(a, b), "every nest is full")

func test_egg_to_dragon() -> void:
	var g := DragonGame.new()
	g.eggs[0].done = 0.0
	var t := 0.0
	while g.dragons.size() == 1 and t < 200.0:
		g.tick(0.1)
		t += 0.1
		if g.eggs.size() and g.eggs[0].heat < 0.6:
			g.warm(0)
	ok(t < 30.0, "a warm egg hatches in %.0f s" % t)
	var d: Dictionary = g.dragons[1]
	var meals := 0
	while d.meals >= 0 and meals < 30:
		g.tick(0.5)
		if g.feed(d):
			meals += 1
	eq(meals, g.meals_needed(d))
	ok(g.rate() > 1.0, "two grown dragons earn %.2f" % g.rate())

func test_cold_egg_is_slow_but_safe() -> void:
	var g := DragonGame.new()
	g.eggs[0].done = 0.0
	g.eggs[0].heat = 0.0
	for i in 100:
		g.tick(0.1)
	ok(g.eggs[0].done > 0.0 and g.eggs[0].done < 0.1, "a cold egg waits")

func test_errands() -> void:
	var g := DragonGame.new()
	g.eggs.clear()
	g._join("drake", "blue", "plain", -1)
	ok(g.send(g.dragons[0], "lake"), "flies out")
	ok(not g.send(g.dragons[1], "stars"), "not yet open")
	g._lay(["drake", "red", "plain"])
	g.eggs[0].heat = 0.0
	for i in 400:
		g.tick(0.1)
		g.eggs[0].done = 0.0
	eq(g.waiting(), 1, "waits at the door while the nest is taken")
	g.eggs.clear()
	g.tick(0.1)
	eq(g.eggs[0].shape, "serpent")

func test_lines_can_all_be_made() -> void:
	# Every trait of every line can be reached from the first dragon and the four errands.
	var g := DragonGame.new()
	var have := {["drake", "red", "plain"]: true, ["drake", "yellow", "plain"]: true}
	for e in g.cfg.errands:
		have[e.egg] = true
	var grew := true
	while grew:
		grew = false
		var all := have.keys()
		for a in all:
			for b in all:
				var t := [a[0], DragonGame.mix(a[1], b[1]), b[2]]
				if not have.has(t):
					have[t] = true
					grew = true
	for l in g.cfg.lines:
		ok(have.has(l), "possible: %s" % [l])

func test_room() -> void:
	var g := DragonGame.new()
	g._join("drake", "blue", "plain", -1)
	g._join("drake", "blue", "plain", -1)
	g.wallet.add("coins", 1e6)
	eq(g.room_left(), 0)
	g.eggs.clear()
	g._join("drake", "blue", "plain", -1)
	ok(not g.breed(g.dragons[0], g.dragons[1]), "no room, no egg")
	ok(g.set_free(g.dragons[1]), "one may fly free")
	ok(g.breed(g.dragons[0], g.dragons[1]), "now there is room")

func test_save() -> void:
	var g := DragonGame.new()
	g.home = 2
	g.wallet.add("coins", 321.0)
	g._join("winged", "gold", "starry", -1)
	g.lines = [1, 3]
	var h := DragonGame.new()
	h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	eq(h.dragons.size(), 2)
	eq(h.dragons[1].color, "gold")
	eq(h.lines, [1, 3])
	near(h.rate(), g.rate(), 0.01)
	var odd := DragonGame.new()
	odd.from_dict({"home": 99, "dragons": [{"shape": "cat"}], "lines": [44, 2, 2], "eggs": "x" if false else []})
	eq(odd.home, 4)
	eq(odd.dragons.size(), 1, "keeps the first dragon when a save is broken")
	eq(odd.lines, [2])

func test_offline() -> void:
	var g := DragonGame.new()
	var v := g.apply_offline(3600.0)
	near(v, g.rate() * 1800.0, 0.1)
	ok(g.eggs[0].done < 1.0, "hatching waits for you")

## A steady player with the big decisions, at normal speed.
func test_pacing() -> void:
	seed(5)
	var g := DragonGame.new()
	var t := 0.0
	var homes := []
	var lines := []
	while t < 9000.0 and (g.lines.size() < 12 or g.home < 4):
		t += 0.25
		g.tick(0.25)
		for d in g.dragons:
			if g.line_of(d) >= 0 and g.found(d):
				lines.append(snappedf(t / 60.0, 0.1))
		var own := g.wallet.get_amount("coins")
		if not g.can_move() or own < float(g.cfg.homes[g.home + 1].cost) * 0.4:
			for u in g.cfg.upgrades:
				if not g.upgrades.is_maxed(u.id) and g.upgrades.next_cost(u.id) <= own * 0.5:
					g.upgrades.buy(u.id, g.wallet)
					break
		g.help(0.25, 2.0)
		if g.move_home():
			homes.append(snappedf(t / 60.0, 0.1))
	print("     homes: ", homes, "  lines: ", lines)
	eq(lines.size(), 12, "founds every line")
	eq(homes.size(), 4, "reaches the peak")
	if lines.size() == 12 and homes.size() == 4:
		ok(homes[0] < 7.0, "first move at %.1f" % homes[0])
		ok(lines[11] > 25.0 and lines[11] < 100.0, "ends at %.1f" % lines[11])
