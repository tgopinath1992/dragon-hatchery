extends BTShell
## Screen and controls of Dragon Hatchery.

const UP_ART := {"brazier": "brazier", "bowl": "bowl", "saddle": "saddle", "fame": "coins"}
var game: DragonGame
var view: DragonStage
var _money: PanelContainer
var _coins: Label
var _rate: Label
var _where: PanelContainer
var _name: Label
var _room: Label
var _hint: Label
## The chosen parents: [gives the shape, gives the markings].
var _pair := [0, 0]
var _turn := 0
var _ready_ids := ""
var _coin_wait := 3.0

func _ready() -> void:
	tabs = ["pairs", "errands", "lines", "home", "more"]
	tab_icons = {"pairs": "things/egg.webp", "errands": "things/map.webp", "lines": "things/book.webp", "home": "things/nest.webp", "more": "things/crystal.webp"}
	save_name = "dragon_hatchery"
	save_version = DragonGame.SAVE_VERSION
	stage_share = 0.53
	lively = true
	gift_icon = "things/crystal.webp"
	goal_defs = [{"stat": "warmed", "step": 4}, {"stat": "fed", "step": 8, "growth": 1.4}, {"stat": "hatched", "step": 2, "growth": 1.25}, {"stat": "buys", "step": 2, "growth": 1.2}, {"stat": "lines", "step": 1, "top": 12}, {"stat": "errands", "step": 1, "growth": 1.1}]
	colors.merge({"paper": Color("efe4f4"), "card": Color("fffaff"), "ink": Color("2b1740"), "soft": Color("65507a"), "line": Color("d3bfe0"), "accent": Color("7c35b0"), "good": Color("1f7350"), "night": Color("1c0f2b")}, true)
	for s in ["warm", "eat", "crack", "buy", "good", "no"]:
		BT.audio.register(s, "res://audio/%s.wav" % s)
	BT.audio.register("air", "res://audio/air.wav")
	start()
	BT.audio.music("air")

func _new_game() -> void:
	_pair = [0, 0]
	game = DragonGame.new()
	game.achievement.connect(func(id: String) -> void:
		BT.audio.play("good")
		toast(BT.t("ach." + id)))
	game.hatched.connect(_on_hatched)
	game.grown.connect(_on_grown)
	game.returned.connect(func(_d: Dictionary) -> void:
		BT.audio.play("good", 1.1)
		toast(BT.t("errand.back"))
		if tab == "errands":
			open_tab(tab))

func _load_game(d: Dictionary) -> void:
	game.from_dict(d)

func _save_game() -> Dictionary:
	return game.to_dict()

func full_name(d: Dictionary) -> String:
	return BT.t("name.plain" if d.mark == "plain" else "name.marked", {"c": BT.t("color." + d.color), "m": BT.t("mark." + d.mark).to_lower(), "s": BT.t("shape." + d.shape).to_lower()})

func portrait(d: Dictionary, s: float, baby := false) -> TextureRect:
	var i := BTUI.icon(load("res://assets/dragons/%s%s.webp" % ["baby_" if baby else "", d.shape]), s)
	i.material = DragonLooks.of(d.color, d.mark)
	return i

func _as_dict(t: Array) -> Dictionary:
	return {"shape": t[0], "color": t[1], "mark": t[2]}

## A pop-up with a dragon in its own colours.
func dragon_popup(d: Dictionary, small: String, head: String, text: String, baby := false) -> void:
	popup(load("res://assets/dragons/%s%s.webp" % ["baby_" if baby else "", d.shape]), small, head, text)
	var art := _overlay.find_children("*", "TextureRect", true, false)
	if not art.is_empty():
		(art[0] as TextureRect).material = DragonLooks.of(d.color, d.mark)

func _on_hatched(d: Dictionary) -> void:
	BT.audio.play("crack")
	BT.haptics.pulse(40)
	view.sync()
	view.burst(view.place_of(d.id) + Vector3(0, 1.1, 0), DragonLooks.SWATCH[d.color], 24)
	view.say(view.place_of(d.id) + Vector3(0, 1.6, 0), BT.t("egg.hatched"), Color("ffe9a8"))
	if game.stats.value("hatched") == 1:
		later(dragon_popup.bind(d, BT.t("egg.new"), full_name(d), BT.t("tip.baby"), true))

func _on_grown(d: Dictionary) -> void:
	BT.audio.play("good", 1.15)
	view.burst(view.place_of(d.id) + Vector3(0, 1.1, 0), DragonLooks.SWATCH[d.color], 24)
	var i := game.line_of(d)
	if i >= 0:
		game.found(d)
		BT.haptics.pulse(60)
		store()
		later(dragon_popup.bind(d, BT.t("line.new"), full_name(d), BT.t("line.%d" % i) + "\n" + BT.t("line.gift")))
		if game.lines.size() == game.cfg.lines.size():
			later(dragon_popup.bind(d, "", BT.t("win.title"), BT.t("win.info")))
	elif game.stats.value("hatched") == 1:
		later(dragon_popup.bind(d, "", BT.t("tip.pair.title"), BT.t("tip.pair")))
	else:
		toast(BT.t("grown", {"n": full_name(d)}))
	if tab in ["pairs", "lines"]:
		open_tab(tab)

func _make_stage() -> Control:
	view = DragonStage.new()
	view.game = game
	view.font = heading
	view.warmed.connect(func(_p: Vector3) -> void:
		BT.audio.play("warm", randf_range(0.9, 1.15), 0.6)
		BT.haptics.pulse(6))
	view.fed.connect(func(d: Dictionary, p: Vector3) -> void:
		BT.audio.play("eat", randf_range(0.95, 1.2), 0.7)
		if d.meals >= 0:
			view.say(p + Vector3(0, 1.5, 0), "%d/%d" % [d.meals, game.meals_needed(d)], Color("b9ffc4")))
	view.petted.connect(func(d: Dictionary, p: Vector3) -> void:
		BT.audio.play("eat", 0.7, 0.4)
		view.say(p + Vector3(0, 1.9, 0), full_name(d), Color("ffe9a8"))
		if tab == "pairs":
			_choose(d.id))
	return view

func _worth() -> float:
	return game.rate()

func _auto() -> void:
	var did := game.help(0.35)
	match did[0] if not did.is_empty() else "":
		"fed":
			view.cheer(did[1].id)
			view.fed.emit(did[1], view.place_of(did[1].id))
		"warmed": view.glow(did[1])
		"bred":
			BT.audio.play("buy")
			if tab == "pairs":
				open_tab(tab)
		"sent", "freed":
			BT.audio.play("good", 0.9, 0.6)
			if tab in ["errands", "pairs"]:
				open_tab(tab)
	if auto_buy(game.upgrades, 0.4):
		game.stats.add("buys")

func _big() -> Callable:
	return _move if game.can_move() and game.wallet.get_amount("coins") >= float(game.cfg.homes[game.home + 1].cost) else Callable()

func _make_hud() -> void:
	_money = dark_panel()
	hud.add_child(_money)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -10)
	_money.add_child(v)
	_coins = title("0", 38, Color("ffe08a"))
	v.add_child(_coins)
	_rate = BTUI.label("", 20, Color("eadcf5"))
	v.add_child(_rate)
	_where = dark_panel()
	hud.add_child(_where)
	var w := VBoxContainer.new()
	w.add_theme_constant_override("separation", -6)
	_where.add_child(w)
	_name = title("", 27, Color.WHITE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_name)
	_room = BTUI.label("", 20, Color("eadcf5"))
	_room.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	w.add_child(_room)
	_hint = title("", 25, Color("fff2b8"))
	_hint.add_theme_color_override("font_outline_color", col("night"))
	_hint.add_theme_constant_override("outline_size", 12)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(_hint)

func _layout_hud(inset: float) -> void:
	_money.position = Vector2(14, 14 + inset)
	_where.position = Vector2(hud.size.x - _where.size.x - 14, 14 + inset)
	_hint.position = Vector2(20, 122 + inset)
	_hint.size = Vector2(hud.size.x - 40, 40)

func _tick(delta: float) -> void:
	game.tick(delta)

func _affordable_upgrade() -> bool:
	return game.cfg.upgrades.any(func(u: Dictionary) -> bool: return not game.upgrades.is_maxed(u.id) and game.wallet.get_amount("coins") >= game.upgrades.next_cost(u.id))

func _update() -> void:
	var own := game.wallet.get_amount("coins")
	_coins.text = BTNumber.short(floorf(own))
	air.kind = "sparks" if game.cfg.homes[game.home].scene == "cave" else ("petals" if game.cfg.homes[game.home].scene == "valley" else "snow")
	air.color = {"sparks": Color("ffb35a"), "petals": Color("ffc4dd"), "snow": Color("ffffff")}[air.kind]
	_coin_wait -= 0.1
	if _coin_wait <= 0.0:
		# Visitors pay at the dragon they like.
		_coin_wait = 2.2
		var grown := game.dragons.filter(game.is_ready)
		if not grown.is_empty():
			fly_coins(view.spot(view.place_of(grown.pick_random().id) + Vector3(0, 1.2, 0)), 3)
	_rate.text = BT.t("hud.rate", {"n": BTNumber.short(game.rate())})
	_money.reset_size()
	_name.text = BT.t("home." + game.cfg.homes[game.home].id)
	_room.text = BT.t("hud.room", {"a": game.space() - maxi(game.room_left(), 0), "b": game.space()})
	_where.reset_size()
	_where.position.x = hud.size.x - _where.size.x - 14
	var cold := game.eggs.any(func(e: Dictionary) -> bool: return e.heat < 0.4)
	var hungry := game.dragons.any(game.is_hungry)
	_hint.text = BT.t("hint.warm") if cold and game.stats.value("warmed") < 12 else (BT.t("hint.feed") if hungry and game.stats.value("fed") < 8 else "")
	# The lists change when a dragon grows, leaves or comes back.
	var ids := ""
	for d in game.dragons:
		if game.is_ready(d):
			ids += "%d," % d.id
	if ids != _ready_ids:
		_ready_ids = ids
		if tab in ["pairs", "errands"] and not is_busy():
			open_tab(tab)
	badge("pairs", game.nest_free() and game.room_left() > 0 and _best_pair_open())
	badge("errands", game.room_left() > 0 and game.cfg.errands.any(func(e: Dictionary) -> bool: return game.errand_open(e) and game.flying(e.id).is_empty()) and game.nest_free())
	badge("home", _affordable_upgrade() or (game.can_move() and own >= float(game.cfg.homes[game.home + 1].cost)))

func _best_pair_open() -> bool:
	return game.dragons.filter(game.is_ready).size() > 1

func _fill_tab(id: String) -> void:
	match id:
		"pairs": _tab_pairs()
		"errands": _tab_errands()
		"lines": _tab_lines()
		"home": _tab_home()
		"more": _tab_more()

func _choose(id: int) -> void:
	if _pair.has(id):
		_pair[_pair.find(id)] = 0
	else:
		_turn = _pair.find(0) if _pair.has(0) else _turn
		_pair[_turn] = id
		_turn = 1 - _turn
	open_tab("pairs")

func _slot(into: Control, d: Dictionary, small: String) -> void:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", -4)
	v.mouse_filter = MOUSE_FILTER_PASS
	into.add_child(v)
	if d.is_empty():
		var i := BTUI.icon(load("res://assets/dragons/drake.webp"), 104)
		i.modulate = Color(0, 0, 0, 0.16)
		v.add_child(i)
	else:
		v.add_child(portrait(d, 104))
	var l := BTUI.label(small, 20, col("soft"), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)

func _tab_pairs() -> void:
	var grown := game.dragons.filter(game.is_ready)
	for k in 2:
		if not grown.any(func(d: Dictionary) -> bool: return d.id == _pair[k]):
			_pair[k] = 0
	var a := game.find(_pair[0])
	var b := game.find(_pair[1])
	var h := card()
	_slot(h, a, BT.t("pair.first"))
	h.add_child(title("+", 40, col("accent")))
	_slot(h, b, BT.t("pair.second"))
	if a.is_empty() or b.is_empty():
		list.add_child(BTUI.label(BT.t("pair.info"), 22, col("soft"), true))
	else:
		var t := game.child(a, b)
		var kid := _as_dict(t)
		var r := card()
		r.add_child(portrait(kid, 104, true))
		var w := words(r, full_name(kid), "")
		w[1].text = BT.t("pair.child", {"n": BTNumber.short(game.worth(t[0], t[1], t[2]) * game.bonus())}) + ("\n" + BT.t("pair.line") if game.line_of({"shape": t[0], "color": t[1], "mark": t[2], "meals": -1}) >= 0 else "")
		var go := side_button(r, BTNumber.short(game.breed_cost(t)), col("good"), func() -> void:
			if game.breed(game.find(_pair[0]), game.find(_pair[1])):
				BT.audio.play("buy")
				store()
				open_tab("pairs"), load("res://assets/things/egg.webp"))
		live.append(func() -> void: go.disabled = not game.can_breed(a, b) or game.wallet.get_amount("coins") < game.breed_cost(t))
		var why := BTUI.label("", 21, col("soft"), true)
		list.add_child(why)
		live.append(func() -> void:
			why.text = BT.t("pair.nest") if not game.nest_free() else (BT.t("pair.full") if game.room_left() < 1 else "")
			why.visible = why.text != "")
		var swap := BTUI.button(BT.t("pair.swap"), col("accent"), Color.WHITE, 22)
		swap.pressed.connect(func() -> void:
			_pair.reverse()
			open_tab("pairs"))
		list.add_child(swap)
	list.add_child(title(BT.t("pair.all"), 25, col("ink")))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	flow.mouse_filter = MOUSE_FILTER_PASS
	list.add_child(flow)
	for d in grown:
		var on: bool = _pair.has(d.id)
		var p := BTUI.button("", col("accent") if on else col("card"), col("ink"), 20)
		p.custom_minimum_size = Vector2(118, 118)
		p.accessibility_name = full_name(d)
		p.mouse_filter = MOUSE_FILTER_PASS
		var i := portrait(d, 92)
		i.position = Vector2(13, 11)
		i.size = Vector2(92, 92)
		i.mouse_filter = MOUSE_FILTER_IGNORE
		p.add_child(i)
		p.pressed.connect(_choose.bind(d.id))
		flow.add_child(p)
	var one := a if b.is_empty() else ({} if not a.is_empty() else b)
	if not one.is_empty():
		var h2 := card()
		words(h2, full_name(one), BT.t("free.info", {"n": BTNumber.short(game.free_gift(one))}))
		var f := side_button(h2, BT.t("free.do"), col("accent"), func() -> void:
			if game.set_free(one):
				_pair = [0, 0]
				BT.audio.play("good", 0.9)
				toast(BT.t("free.done"))
				open_tab("pairs"))
		f.disabled = grown.size() < 3
	list.add_child(BTUI.label(BT.t("pair.paint"), 21, col("soft"), true))

func _tab_errands() -> void:
	list.add_child(BTUI.label(BT.t("errand.info"), 22, col("soft"), true))
	for e in game.cfg.errands:
		var id: String = e.id
		var egg := _as_dict(e.egg)
		var h := card()
		if not game.errand_open(e):
			h.add_child(BTUI.icon(load("res://assets/things/map.webp"), 84))
			words(h, "?", BT.t("errand.locked", {"n": BT.t("home." + game.cfg.homes[int(e.home)].id)}))
			h.modulate.a = 0.6
			continue
		h.add_child(portrait(egg, 96, true))
		var w := words(h, BT.t("errand." + id), "")
		var b := side_button(h, BT.t("errand.send"), col("good"), func() -> void:
			var free := game.dragons.filter(game.is_ready)
			# The one that earns least goes, so nothing valuable is missing at home.
			free.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return game.worth(x.shape, x.color, x.mark) < game.worth(y.shape, y.color, y.mark))
			if not free.is_empty() and game.send(free[0], id):
				BT.audio.play("buy")
				open_tab("errands"))
		live.append(func() -> void:
			var d := game.flying(id)
			b.visible = d.is_empty()
			b.disabled = game.room_left() < 1 or not game.dragons.any(game.is_ready)
			if d.is_empty():
				w[1].text = BT.t("errand.what", {"n": full_name(egg), "t": BTNumber.duration(game.errand_time(e))}) + ("\n" + BT.t("pair.full") if game.room_left() < 1 else "")
			elif d.away > 0.0:
				w[1].text = BT.t("errand.out", {"n": full_name(d), "t": BTNumber.duration(d.away)})
			else:
				w[1].text = BT.t("errand.wait"))

func _tab_lines() -> void:
	list.add_child(title(BT.t("line.title", {"a": game.lines.size(), "b": game.cfg.lines.size()}), 25, col("ink")))
	list.add_child(BTUI.label(BT.t("line.info"), 22, col("soft"), true))
	for i in game.cfg.lines.size():
		var d := _as_dict(game.cfg.lines[i])
		var got := game.lines.has(i)
		var h := card()
		var p := portrait(d, 92)
		if not got:
			p.modulate.a = 0.5
		h.add_child(p)
		words(h, full_name(d), BT.t("line.%d" % i) if got else BT.t("line.want"))
		if got:
			h.add_child(title(BT.t("ui.done"), 24, col("good")))

func _tab_home() -> void:
	if game.can_move():
		var n: Dictionary = game.cfg.homes[game.home + 1]
		var h := card()
		words(h, BT.t("home.next", {"n": BT.t("home." + n.id)}), BT.t("home.next.info", {"s": int(n.space), "e": int(n.nests)}))
		var b := side_button(h, BTNumber.short(n.cost), col("good"), _move)
		live.append(func() -> void: b.disabled = game.wallet.get_amount("coins") < float(n.cost))
	for u in game.cfg.upgrades:
		var id: String = u.id
		var h := card()
		h.add_child(BTUI.icon(load("res://assets/things/%s.webp" % UP_ART[id]), 84))
		var w := words(h, "")
		var b := side_button(h, "", col("accent"), func() -> void: pass)
		b.pressed.connect(func() -> void:
			if game.upgrades.buy(id, game.wallet):
				game.stats.add("buys")
				BT.audio.play("buy")
				bounce(b))
		live.append(func() -> void:
			var n := game.upgrades.level(id)
			var full := game.upgrades.is_maxed(id)
			w[0].text = "%s · %s" % [BT.t("up." + id), BT.t("ui.level", {"n": n})]
			w[1].text = BT.t("up.%s.info" % id, {"n": {"brazier": n * 13, "bowl": roundi((1.0 - pow(0.85, n)) * 100), "saddle": roundi((1.0 - pow(0.85, n)) * 100), "fame": n * 25}[id]})
			b.text = BT.t("ui.max") if full else BTNumber.short(game.upgrades.next_cost(id))
			b.disabled = full or game.wallet.get_amount("coins") < game.upgrades.next_cost(id))

func _move() -> void:
	if game.move_home():
		BT.audio.play("good", 0.8)
		BT.haptics.pulse(50)
		store()
		open_tab("home")
		var id: String = game.cfg.homes[game.home].id
		popup(load("res://assets/things/nest.webp"), BT.t("home.new"), BT.t("home." + id), BT.t("home.%s.info" % id))

func _tab_more() -> void:
	list.add_child(title("%s  %d/%d" % [BT.t("more.achievements"), game.achievements.count(), game.cfg.achievements.size()], 26, col("ink")))
	var flow := HFlowContainer.new()
	flow.mouse_filter = MOUSE_FILTER_PASS
	list.add_child(flow)
	for a in game.cfg.achievements:
		var got := game.achievements.done.has(a.id)
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_PASS
		p.add_theme_stylebox_override("panel", BTUI.box(col("good") if got else Color(col("line"), 0.6), 22, 12))
		p.add_child(BTUI.label(BT.t("ach." + a.id), 20, Color.WHITE if got else col("soft")))
		flow.add_child(p)
	fill_settings()

func _came_back(seconds: float) -> void:
	var v := game.apply_offline(seconds)
	if v > 0.0:
		later(popup.bind(load("res://assets/things/coins.webp"), "", BT.t("offline.title"), BT.t("offline.info", {"t": BTNumber.duration(seconds), "n": BTNumber.short(v)})))

func _key(code: Key) -> void:
	match code:
		KEY_SPACE: view.help_someone()
