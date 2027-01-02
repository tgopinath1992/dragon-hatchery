class_name DragonStage
extends BTStage3D
## The hatchery in 3D: eggs in warm nests, dragons that walk, fly and breathe fire, and visitors.

signal warmed(where: Vector3)
signal fed(d: Dictionary, where: Vector3)
signal petted(d: Dictionary, where: Vector3)

const ROOM := 4.1
var game: DragonGame
## id -> {p, to, wait, yaw, hop, born, fly, air, seed}
var _who := {}
var _shake := {}
## Dragons on their way out: {d, p, t, yaw}
var _gone: Array = []
var _known := {}
var _fire := 3.0
var _next_air := 2.5
var _built := -1
var _bowl: Texture2D
var _keeper := {"p": Vector3(2.5, 0, 2), "yaw": 0.0}

func _ready() -> void:
	super()
	models("res://assets/models.bin")
	_bowl = load("res://assets/things/bowl.webp")
	idle_turn = 0.035
	yaw = 0.35
	pitch = 0.46
	fit = Vector2(9.0, 8.4)
	target = Vector3(0, 0.9, -0.1)
	_build()

func nest_at(i: int) -> Vector3:
	return Vector3((i - (game.nests() - 1) * 0.5) * 2.1, 0.0, -2.3)

func grow_of(d: Dictionary) -> float:
	var crowd := 1.0 if game.dragons.size() <= 7 else 0.86
	return 1.38 * crowd * (1.0 if d.meals < 0 else 0.62 + 0.3 * float(d.meals) / game.meals_needed(d))

func _spot() -> Vector3:
	# The best of a few random places: the one furthest from everybody else.
	var best := Vector3(0, 0, 1.5)
	var far := -1.0
	for k in 14:
		var a := randf() * TAU
		var p := Vector3(sin(a), 0, cos(a)) * sqrt(randf()) * ROOM
		if p.z < -0.5:
			p.z = -p.z
		var near := INF
		for id in _who:
			near = minf(near, (_who[id].to as Vector3).distance_to(p))
		if near > far:
			far = near
			best = p
	return best

func sync() -> void:
	var here := {}
	for d in game.dragons:
		if d.to != "":
			continue
		here[d.id] = true
		_known[d.id] = d
		if not _who.has(d.id):
			var p := _spot()
			_who[d.id] = {"p": p, "to": p, "wait": randf_range(1.0, 6.0), "yaw": randf_range(-0.9, 0.9), "hop": 0.0, "born": 0.0, "fly": 1.0 if d.meals < 0 and _clock > 0.5 and BT.motion() else 0.0, "air": -1.0, "seed": randf() * TAU}
	for id in _who.keys():
		if not here.has(id):
			# They spread their wings and leave over the top.
			if BT.motion() and _known.has(id):
				_gone.append({"d": _known[id], "p": _who[id].p, "t": 0.0, "yaw": _who[id].yaw})
			_who.erase(id)
			_known.erase(id)

func place_of(id: int) -> Vector3:
	return _who[id].p if _who.has(id) else Vector3(0, 0, 1)

func cheer(id: int) -> void:
	if _who.has(id):
		_who[id].hop = 1.0

## A dragon is a layer in its own colour, one that never changes, and its marks.
func _dragon(d: Dictionary, t: Transform3D, act: Color) -> void:
	var n: String = ("" if d.meals < 0 else "b_") + d.shape
	var c: Color = DragonLooks.SWATCH[d.color]
	var shine := 0.14 if d.color in ["gold", "silver"] else 0.05
	put_t(n, t, Color(act.r, act.g, act.b + shine, 0), c)
	put_t(n + "_o", t, act)
	if d.mark == "striped":
		put_t(n + "_s", t, act, c.darkened(0.5))
	elif d.mark == "starry":
		put_t(n + "_d", t, act, Color("fff6b0"))

# ---- the place ----
func _build() -> void:
	if _built == game.home:
		return
	_built = game.home
	clear_still()
	var s: String = game.cfg.homes[game.home].scene
	match s:
		"cave":
			air(Color("241c40"), Color("7a4a78"), Color("332848"), 0.0, 0.7)
			light(Vector3(-50, 34, 0), Color("ffd6a0"), 0.72, Color("b0a0d8"), 0.5)
			slab(Vector3(0, -0.14, 0), Vector3(90, 1, 90), Color("54446a"))
			_disc(6.2, Color("6c5a84"), -0.02)
			_disc(4.9, Color("8a7498"), 0.0)
		"valley":
			air(Color("3f94e0"), Color("d4f0ff"), Color("7fb85a"), 0.7)
			light(Vector3(-50, 34, 0), Color("fff0cc"), 0.74, Color("c8dcf0"), 0.44)
			slab(Vector3(0, -0.14, 0), Vector3(140, 1, 140), Color("689a46"))
			_disc(6.0, Color("78a84e"), -0.02)
			_disc(4.6, Color("c4b07a"), 0.0)
			for i in 26:
				var a := i * TAU / 26.0
				still("mount" if i % 3 == 0 else "hill", Vector3(sin(a) * (34 + i % 4 * 3), -0.4, cos(a) * (34 + i % 4 * 3)), a, 9.0 if i % 3 == 0 else 7.0)
		_:
			air(Color("3a5cc8"), Color("ffd2e4"), Color("c8d8f0"), 0.8, 0.5)
			light(Vector3(-46, 34, 0), Color("fff0e4"), 0.7, Color("c4d0f4"), 0.46)
			slab(Vector3(0, -0.14, 0), Vector3(140, 1, 140), Color("a8b8d4"))
			_disc(6.0, Color("b8c6e0"), -0.02)
			_disc(4.7, Color("8a98c0"), 0.0)
			_disc(4.4, Color("98a8d0"), 0.02)
			for i in 20:
				var a := i * TAU / 20.0
				still("mount", Vector3(sin(a) * (32 + i % 4 * 3), -2.0, cos(a) * (32 + i % 4 * 3)), a, 9.0 + i % 3 * 2.0, Color("dce8ff"))
	for i in 34:
		var a := i * 2.4
		var r := 6.6 + 0.16 * i
		var what: String = {"cave": ["spike", "rock", "crystal", "ruby"], "valley": ["tree", "bush", "flower", "grass", "pine", "rock"], "peak": ["snowpine", "snowrock", "crystal", "snowpine"]}[s][i % (6 if s == "valley" else 4)]
		if s != "cave" or i > 3:
			still(what, Vector3(sin(a) * r, -0.14, cos(a) * r), a, {"tree": 1.5, "pine": 1.7, "snowpine": 1.7, "spike": 1.6, "flower": 0.9}.get(what, 1.2))
	for i in game.nests():
		still("nest", nest_at(i), i, 1.45)
	for k in [-1.0, 1.0]:
		still("brazier", Vector3(k * (game.nests() * 1.05 + 0.75), 0, -2.3), 0.0, 1.2)
	still("coinpile", Vector3(3.9, 0, -1.6), 0.0, 1.5)
	still("sign", Vector3(-4.3, 0, 0.6), 0.9, 1.1)
	keep()

func _disc(r: float, c: Color, y: float) -> void:
	still_t("disc", Transform3D(Basis.from_scale(Vector3(r, 0.4, r)), Vector3(0, y, 0)), c)

func _around(calm: float) -> void:
	var s: String = game.cfg.homes[game.home].scene
	if s == "cave":
		for i in 14:
			var a := i * TAU / 14.0
			var p := Vector3(sin(a) * 11.0, -0.4, cos(a) * 11.0)
			if (p - target).dot(cam.basis.z) < 1.0:
				put("crag", p, a * 2.0, 3.6 + 0.9 * sin(i * 2.3))
	else:
		for i in 7:
			var a := i * 0.9 + _clock * 0.012 * calm
			var p := Vector3(sin(a) * 19.0, 6.5 + i % 3 * 1.6, cos(a) * 19.0)
			if not hides(p):
				put("cloud", p, a, 2.6)
	if game.home == 3:
		put("falls", Vector3(-4.9, -0.1, -5.2), 0.7, 1.25)
		for i in 10:
			var u := fmod(_clock * 0.9 + i * 0.1, 1.0)
			put("puff", Vector3(-4.6 + sin(i * 2.1) * 0.6, 3.6 - u * u * 3.6, -4.6), i, 0.35, Color(0, 0, 0, 0), Color("dff6ff"))
	elif game.home == 4:
		put("temple", Vector3(-4.7, -0.1, -5.6), 0.0, 1.5)
	for k in [-1.0, 1.0]:
		for j in 3:
			put("flame", Vector3(k * (game.nests() * 1.05 + 0.75) + (j - 1) * 0.13, 0.78, -2.3), _clock + j, 1.0 + 0.3 * sin(_clock * 11.0 + j * 2.0 + k))
	# Visitors walk round the fence and stop to look.
	var n := 2 + game.home * 2
	for i in n:
		var w := _clock * 0.11 * calm * (1.0 if i % 2 else -1.0) + i * TAU / n + 2.0
		var stop := smoothstep(0.1, 0.5, sin(_clock * 0.4 + i * 1.9))
		var p := Vector3(sin(w), 0, cos(w)) * (5.45 + 0.3 * (i % 2))
		if (p - target).dot(cam.basis.z) > 1.6:
			continue
		var walk := w + (PI * 0.5 if i % 2 else -PI * 0.5)
		put(["guest1", "guest2", "guest3", "warden"][i % 4], p + Vector3(0, 0.1 * absf(sin(_clock * 6.0 + i)) * stop * calm, 0), lerp_angle(walk, w + PI, stop), 0.85, Color(_clock * 7.0 + i, calm * (1.0 - 0.7 * stop), 0, 0))

func _scene(real: float) -> void:
	var delta := real * minf(Engine.time_scale, 4.0)
	var calm := 1.0 if BT.motion() else 0.0
	sync()
	_build()
	_around(calm)
	_eggs(real, calm)
	_keep_on(delta, calm)
	_fire -= real
	if _fire <= 0.0 and calm > 0.0:
		_fire = randf_range(1.8, 4.5)
		_breathe()
	# From time to time somebody takes a turn through the air.
	_next_air -= real
	if _next_air <= 0.0 and calm > 0.0:
		_next_air = randf_range(3.0, 6.5)
		var can := game.dragons.filter(func(d: Dictionary) -> bool: return d.meals < 0 and _who.has(d.id) and _who[d.id].air < 0.0 and _who[d.id].fly <= 0.0)
		if not can.is_empty():
			_who[can.pick_random().id].air = 0.0
	for d in game.dragons:
		if _who.has(d.id):
			_one(d, _who[d.id], delta, real, calm)
	for g in _gone:
		g.t += real
		g.yaw += real * 0.4
		g.p += (Vector3(sin(g.yaw), 0, cos(g.yaw)) * 3.0 + Vector3(0, 1.2 + g.t * 2.4, 0)) * real
		_dragon(g.d, Transform3D((Basis(Vector3.UP, g.yaw) * Basis(Vector3.RIGHT, -0.5)).scaled_local(Vector3.ONE * 1.2 * maxf(1.0 - g.t * 0.35, 0.05)), g.p), Color(_clock * 7.0, 1.3, 0, 0))
	_gone = _gone.filter(func(g: Dictionary) -> bool: return g.t <= 2.4)

func _one(d: Dictionary, w: Dictionary, delta: float, real: float, calm: float) -> void:
	w.born += real
	w.wait -= delta
	w.hop = maxf(w.hop - real * 1.6, 0.0)
	if w.wait <= 0.0:
		w.wait = randf_range(3.0, 8.0)
		w.to = _spot()
	var way: Vector3 = w.to - w.p
	var walking: bool = way.length() > 0.1 and calm > 0.0 and w.air < 0.0
	if walking:
		w.p += way.normalized() * minf(delta * (0.75 if d.meals < 0 else 1.1), way.length())
		w.yaw = lerp_angle(w.yaw, atan2(way.x, way.z), 1.0 - exp(-real * 5.0))
	elif w.air < 0.0:
		# At rest they look at the player.
		w.yaw = lerp_angle(w.yaw, yaw + 0.8 * sin(w.seed * 3.0), 1.0 - exp(-real * 1.2))
	var k := grow_of(d) * minf(0.3 + w.born * 2.0, 1.0)
	var at: Vector3 = w.p + Vector3(0, absf(sin(w.hop * PI * 2.0)) * 0.5 * calm, 0)
	var turn: float = w.yaw
	var tilt := 0.0
	var roll := 0.0
	var flap: float = 0.12 + 0.5 * w.hop
	if w.air >= 0.0:
		w.air += real / 5.5
		var u: float = w.air
		var up := smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.78, 1.0, u))
		var a: float = atan2(w.p.x, w.p.z) + u * TAU
		var ring := Vector3(sin(a) * 4.6, 2.9 + 0.5 * sin(u * 12.0), cos(a) * 4.6)
		at = at.lerp(ring, up)
		turn = lerp_angle(w.yaw, a + PI * 0.5, up)
		tilt = -0.25 * up * cos(u * PI)
		roll = -0.35 * up
		flap = 1.2 * up + 0.12
		if u >= 1.0:
			w.air = -1.0
			w.yaw = a + PI * 0.5
	# Back from an errand: they glide down from the sky.
	w.fly = maxf(w.fly - real * 0.7, 0.0)
	if w.fly > 0.0:
		at += Vector3(-sin(turn) * 7.0, 7.0, -cos(turn) * 7.0) * w.fly * w.fly
		flap = 1.2
	var breath := 1.0 + calm * 0.018 * sin(_clock * 2.2 + w.seed)
	var b := (Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt) * Basis(Vector3.BACK, roll)).scaled_local(Vector3(k, k * breath, k))
	_dragon(d, Transform3D(b, at), Color(_clock * (8.0 if walking else 3.5) + w.seed, calm * (1.0 if walking else flap), 0.25 * w.hop, 0))
	w["head"] = at + Vector3(0, k * 1.45, 0)

func _eggs(real: float, calm: float) -> void:
	for i in game.eggs.size():
		var e: Dictionary = game.eggs[i]
		_shake[i] = maxf(float(_shake.get(i, 0.0)) - real * 2.0, 0.0)
		var rock := calm * (sin(_clock * 22.0) * 0.13 * float(_shake[i]) + (sin(_clock * 9.0) * 0.07 if e.done > 0.85 else 0.0))
		var t := Transform3D((Basis(Vector3.BACK, rock) * Basis(Vector3.UP, 0.4 * sin(_clock * 0.5 + i) * calm)).scaled(Vector3.ONE * 1.65), nest_at(i) + Vector3(0, 0.28, 0))
		var c: Color = DragonLooks.SWATCH[e.color]
		var act := Color(0, 0, 0.1 + 0.35 * e.heat + 0.3 * float(_shake[i]), 0)
		put_t("egg", t, act, c.lightened(0.12))
		if e.mark == "striped":
			put_t("egg_s", t, act, c.darkened(0.45))
		elif e.mark == "starry":
			put_t("egg_d", t, act, Color("fff6b0"))
		if e.done > 0.72:
			put_t("egg_c", t)

## The keeper brings fish to whoever is hungry.
func _keep_on(delta: float, calm: float) -> void:
	var goal := Vector3(2.9 + 0.5 * sin(_clock * 0.3), 0, -0.9 + sin(_clock * 0.5))
	for d in game.dragons:
		if game.is_hungry(d) and _who.has(d.id):
			goal = _who[d.id].p + Vector3(1.0, 0, 0.3)
			break
	var way: Vector3 = goal - _keeper.p
	var go := way.length() > 0.15 and calm > 0.0
	if go:
		_keeper.p += way.normalized() * minf(delta * 1.9, way.length())
		_keeper.yaw = lerp_angle(_keeper.yaw, atan2(way.x, way.z), 0.15)
	put("keeper", _keeper.p, _keeper.yaw, 0.95, Color(_clock * 9.0, float(go), 0, 0))

## A grown dragon puffs a little fire, in its own colour, to the side it looks at.
func _breathe() -> void:
	var grown := game.dragons.filter(func(d: Dictionary) -> bool: return d.meals < 0 and _who.has(d.id) and _who[d.id].air < 0.0)
	if grown.is_empty():
		return
	var d: Dictionary = grown.pick_random()
	var w: Dictionary = _who[d.id]
	w.hop = 0.5
	var f := Vector3(sin(w.yaw), 0, cos(w.yaw))
	for i in 26:
		_bits.append({"p": w.p + f * 0.85 + Vector3(0, 1.1, 0), "v": f * randf_range(1.5, 4.5) + Vector3(randf_range(-0.6, 0.6), randf_range(0.2, 1.4), randf_range(-0.6, 0.6)), "t": randf() * 0.25, "c": Color("ffb13d") if i % 2 else DragonLooks.SWATCH[d.color], "s": randf_range(1.0, 2.4), "g": -0.5})

func _bar(at: Vector2, w: float, v: float, c: Color, h := 10.0) -> void:
	over.draw_style_box(BTUI.box(Color(0.05, 0.03, 0.1, 0.75), int(h * 0.5), 0), Rect2(at - Vector2(w * 0.5, 0), Vector2(w, h)))
	if v > 0.02:
		over.draw_style_box(BTUI.box(c, int(h * 0.5), 0), Rect2(at - Vector2(w * 0.5, 0), Vector2(maxf(w * v, h), h)))

func _over() -> void:
	for i in game.eggs.size():
		var e: Dictionary = game.eggs[i]
		var p := nest_at(i) + Vector3(0, 1.85, 0)
		var w := clampf(scale_at(p) * 1.25, 70.0, 150.0)
		var at := spot(p) - Vector2(0, 22)
		var heat: float = e.heat
		# The green part of the bar is where the egg likes it best.
		_bar(at, w, 1.0, Color("2b2140"), 14)
		over.draw_rect(Rect2(at + Vector2(w * 0.0, 2), Vector2(w * 0.4, 10)), Color("4fbf6c"))
		over.draw_rect(Rect2(at + Vector2(w * 0.4, 2), Vector2(w * 0.08, 10)), Color("d8502e"))
		over.draw_circle(at + Vector2((heat - 0.5) * (w - 14.0), 7), 9, Color("ffb13d") if heat >= 0.4 else Color("8fc7ff"))
		over.draw_arc(at + Vector2((heat - 0.5) * (w - 14.0), 7), 9, 0, TAU, 20, Color.WHITE, 2.5, true)
		_bar(at + Vector2(0, 20), w, e.done, Color("ffe08a"), 8)
	for d in game.dragons:
		if d.meals < 0 or not _who.has(d.id) or not _who[d.id].has("head"):
			continue
		var head := spot(_who[d.id].head)
		_bar(head, 62, float(d.meals) / game.meals_needed(d), Color("7fe08c"), 9)
		if game.is_hungry(d):
			var c := head - Vector2(0, 32 + (4.0 * sin(_clock * 4.0 + _who[d.id].seed) if BT.motion() else 0.0))
			over.draw_circle(c, 27, Color(1, 1, 1, 0.94))
			over.draw_texture_rect(_bowl, Rect2(c - Vector2(21, 23), Vector2(42, 42)), false)

# ---- fingers ----
func _tap(at: Vector2) -> void:
	touch(at)

func _hold(at: Vector2) -> void:
	for i in game.eggs.size():
		if at.distance_to(spot(nest_at(i) + Vector3(0, 0.9, 0))) < scale_at(nest_at(i)) * 1.0:
			heat(i)

func touch(at: Vector2) -> void:
	# The dragon in front wins, and a hungry one before all others.
	var hit := {}
	var score := -INF
	for d in game.dragons:
		if not _who.has(d.id):
			continue
		var p: Vector3 = _who[d.id].get("head", _who[d.id].p) - Vector3(0, grow_of(d) * 0.75, 0)
		var s := scale_at(p)
		var far := at.distance_to(spot(p))
		if d.meals >= 0:
			far = minf(far, at.distance_to(spot(p) - Vector2(0, s * 0.8 + 40)))
		var v := (p - target).dot(cam.basis.z) + (500.0 if game.is_hungry(d) else 0.0)
		if far < maxf(s * grow_of(d) * 0.75, 46.0) and v > score:
			score = v
			hit = d
	for i in game.eggs.size():
		if at.distance_to(spot(nest_at(i) + Vector3(0, 0.9, 0))) < scale_at(nest_at(i)) * 1.0 and score < 400.0:
			heat(i)
			return
	if hit.is_empty():
		return
	cheer(hit.id)
	if hit.meals >= 0:
		if game.feed(hit):
			fed.emit(hit, place_of(hit.id))
	else:
		petted.emit(hit, place_of(hit.id))

func heat(i: int) -> void:
	if i >= game.eggs.size():
		return
	game.warm(i)
	glow(i)

func glow(i: int) -> void:
	_shake[i] = 1.0
	var p := nest_at(i) + Vector3(0, 1.0, 0)
	burst(p, Color("ffb35a"), 9, 2.0, -1.0)
	warmed.emit(p)

## For the keyboard: the egg that is coldest, or a dragon that is hungry.
func help_someone() -> void:
	for d in game.dragons:
		if game.is_hungry(d):
			cheer(d.id)
			if game.feed(d):
				fed.emit(d, place_of(d.id))
			return
	var best := -1
	for i in game.eggs.size():
		if game.eggs[i].heat < 0.8 and (best < 0 or game.eggs[i].heat < game.eggs[best].heat):
			best = i
	if best >= 0:
		heat(best)
