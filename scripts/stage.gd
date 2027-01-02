class_name DragonStage
extends Control
## The hatchery on screen: eggs in their nests at the back, dragons on the floor in front.

signal warmed(where: Vector2)
signal fed(d: Dictionary, where: Vector2)
signal petted(d: Dictionary, where: Vector2)

var game: DragonGame
var font: Font
var _back := {}
var _art := {}
var _egg: Array = []
var _nest: Texture2D
var _bowl: Texture2D
var _world := Control.new()
var _top := Control.new()
var _eggs: Array = []
## id -> {node, p, to, wait, face, hop, born, seed}
var _who := {}
var _float: Array = []
var _bits: Array = []
var _time := 0.0
var _shake := {}
## Dragons on their way out: {node, p, v}
var _gone: Array = []
var _fire := 4.0

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_STOP
	for n in ["cave", "valley", "peak"]:
		_back[n] = load("res://assets/places/%s.webp" % n)
	for s in game.cfg.shapes:
		_art[s.id] = [load("res://assets/dragons/%s.webp" % s.id), load("res://assets/dragons/baby_%s.webp" % s.id)]
	_egg = [load("res://assets/things/egg.webp"), load("res://assets/things/egg_cracked.webp")]
	_nest = load("res://assets/things/nest.webp")
	_bowl = load("res://assets/things/bowl.webp")
	for c in [_world, _top]:
		c.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(c)
	_top.draw.connect(_draw_top)

func unit() -> float:
	return minf(size.x, size.y * 1.05)

func nest_at(i: int) -> Vector2:
	var n := game.nests()
	return Vector2(size.x * (0.5 + (i - (n - 1) * 0.5) * (0.27 if size.x < size.y * 1.3 else 0.2)), size.y * 0.5)

func egg_size() -> float:
	return unit() * 0.2

func wide(d: Dictionary) -> float:
	var crowd := 1.0 if game.dragons.size() <= 6 else 0.84
	var grow := 1.0 if d.meals < 0 else 0.55 + 0.25 * float(d.meals) / game.meals_needed(d)
	return unit() * 0.27 * grow * crowd

func _spot() -> Vector2:
	# The best of a few random places: the one furthest from everybody else.
	var best := Vector2(size.x * 0.5, size.y * 0.8)
	var far := -1.0
	for k in 14:
		var p := Vector2(randf_range(0.12, 0.88) * size.x, randf_range(0.69, 0.93) * size.y)
		var near := INF
		for id in _who:
			near = minf(near, ((_who[id].to as Vector2) - p).length() * (1.0 if absf(_who[id].to.y - p.y) < size.y * 0.1 else 1.4))
		if near > far:
			far = near
			best = p
	return best

func sync() -> void:
	while _eggs.size() > game.eggs.size():
		(_eggs.pop_back() as Node).queue_free()
	while _eggs.size() < game.eggs.size():
		var s := Sprite2D.new()
		s.texture = _egg[0]
		_world.add_child(s)
		_world.move_child(s, 0)
		_eggs.append(s)
	var here := {}
	for d in game.dragons:
		if d.to != "":
			continue
		here[d.id] = true
		if not _who.has(d.id):
			var s := Sprite2D.new()
			s.material = DragonLooks.of(d.color, d.mark)
			_world.add_child(s)
			var p := _spot()
			_who[d.id] = {"node": s, "p": p, "to": p, "wait": randf_range(3.0, 9.0), "face": 1.0 if randf() < 0.5 else -1.0, "hop": 0.0, "born": 0.0, "fly": 1.0 if d.meals < 0 and _time > 0.5 and BT.motion() else 0.0, "seed": randf() * TAU}
	for id in _who.keys():
		if not here.has(id):
			# They spread their wings and leave over the top.
			var s: Sprite2D = _who[id].node
			if BT.motion():
				_gone.append({"node": s, "t": 0.0, "side": -1.0 if randf() < 0.5 else 1.0})
			else:
				s.queue_free()
			_who.erase(id)

func say(at: Vector2, text: String, color := Color.WHITE) -> void:
	_float.append({"p": at, "text": text, "c": color, "t": 0.0})

func burst(at: Vector2, color: Color, n := 14) -> void:
	if not BT.motion():
		return
	for i in n:
		_bits.append({"p": at, "v": Vector2.from_angle(randf() * TAU) * randf_range(60, 260), "t": 0.0, "c": color, "s": randf_range(3.0, 8.0)})

func place_of(id: int) -> Vector2:
	return _who[id].p if _who.has(id) else size * 0.5

func cheer(id: int) -> void:
	if _who.has(id):
		_who[id].hop = 1.0

func _process(delta: float) -> void:
	_time += delta
	sync()
	var calm := 1.0 if BT.motion() else 0.0
	DragonLooks.set_sway(BT.motion())
	for g in _gone:
		g.t += delta
		var n: Sprite2D = g.node
		n.position += Vector2(g.side * size.x * 0.35, -size.y * (0.25 + g.t * 0.9)) * delta
		n.rotation = g.side * 0.25 + sin(g.t * 14.0) * 0.08
		n.scale *= 1.0 - delta * 0.35
		if g.t > 1.8:
			n.queue_free()
	_gone = _gone.filter(func(g: Dictionary) -> bool: return g.t <= 1.8)
	_fire -= delta
	if _fire <= 0.0 and calm > 0.0:
		_fire = randf_range(2.5, 6.0)
		_breathe()
	for i in _eggs.size():
		var e: Dictionary = game.eggs[i]
		var s: Sprite2D = _eggs[i]
		s.texture = _egg[1] if e.done > 0.72 else _egg[0]
		s.material = DragonLooks.of(e.color, e.mark)
		var k := egg_size() / s.texture.get_width()
		s.scale = Vector2(k, k)
		_shake[i] = maxf(float(_shake.get(i, 0.0)) - delta * 2.0, 0.0)
		s.rotation = calm * (sin(_time * 22.0) * 0.12 * float(_shake[i]) + (sin(_time * 9.0) * 0.05 if e.done > 0.85 else 0.0))
		s.position = nest_at(i) - Vector2(0, egg_size() * 0.42)
		s.self_modulate = Color.WHITE.lerp(Color(1.0, 0.86, 0.72), e.heat)
	for d in game.dragons:
		if not _who.has(d.id):
			continue
		var w: Dictionary = _who[d.id]
		w.born += delta
		w.wait -= delta
		w.hop = maxf(w.hop - delta * 1.6, 0.0)
		w.p = (w.p as Vector2).clamp(Vector2(size.x * 0.1, size.y * 0.66), Vector2(size.x * 0.9, size.y * 0.95))
		if w.wait <= 0.0:
			w.wait = randf_range(5.0, 12.0)
			w.to = _spot()
		var way: Vector2 = w.to - w.p
		var walking := way.length() > 6.0 and calm > 0.0
		if walking:
			w.p += way.normalized() * minf(delta * unit() * (0.07 if d.meals < 0 else 0.11), way.length())
			if absf(way.x) > 8.0:
				w.face = -signf(way.x)
		var s: Sprite2D = w.node
		s.texture = _art[d.shape][0 if d.meals < 0 else 1]
		var big := wide(d) * (0.8 + 0.28 * clampf(w.p.y / size.y - 0.6, 0.0, 0.4) * 2.2) * minf(0.4 + w.born * 2.0, 1.0)
		var k := big / s.texture.get_width()
		var breath := 1.0 + calm * 0.014 * sin(_time * 2.2 + w.seed)
		s.scale = Vector2(k * w.face, k * breath)
		s.rotation = calm * (0.045 * sin(_time * 8.0 + w.seed) if walking else 0.0)
		s.position = w.p - Vector2(0, big * 0.5 * breath + absf(sin(w.hop * PI * 2.0)) * big * 0.22 * calm)
		# Back from an errand: they glide down from the sky.
		w.fly = maxf(w.get("fly", 0.0) - delta * 0.9, 0.0)
		s.position += Vector2(w.face * size.x * 0.5, -size.y * 0.9) * w.fly * w.fly
		w["big"] = big
	# Who stands nearer is drawn later. Pop-ups stay above everybody.
	var ids := _who.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return _who[a].p.y < _who[b].p.y)
	for i in ids.size():
		if (_who[ids[i]].node as Node).get_index() != _eggs.size() + i:
			_world.move_child(_who[ids[i]].node, _eggs.size() + i)
	for f in _float:
		f.t += delta
	_float = _float.filter(func(f: Dictionary) -> bool: return f.t < 1.2)
	for b in _bits:
		b.t += delta
		b.p += b.v * delta
		b.v.y += 260.0 * delta
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.t < 0.9)
	_top.size = size
	queue_redraw()
	_top.queue_redraw()

## A grown dragon puffs a little fire, in its own colour, to the side it looks at.
func _breathe() -> void:
	var grown := game.dragons.filter(func(d: Dictionary) -> bool: return d.meals < 0 and _who.has(d.id))
	if grown.is_empty():
		return
	var d: Dictionary = grown.pick_random()
	var w: Dictionary = _who[d.id]
	var big: float = w.get("big", 90.0)
	w.hop = 0.5
	for i in 16:
		_bits.append({"p": w.p + Vector2(-w.face * big * 0.34, -big * 0.68), "v": Vector2(-w.face * randf_range(120, 330), randf_range(-150, -40)), "t": randf() * 0.25, "c": Color("ffb13d") if i % 2 else DragonLooks.SWATCH[d.color], "s": randf_range(4.0, 11.0)})

func _draw() -> void:
	var t: Texture2D = _back[game.cfg.homes[game.home].scene]
	var k := maxf(size.x / t.get_width(), size.y / t.get_height())
	var s := t.get_size() * k
	draw_texture_rect(t, Rect2((size - s) * 0.5, s), false)
	for i in game.nests():
		var w := egg_size() * 1.35
		var p := nest_at(i)
		_oval(p + Vector2(0, w * 0.17), Vector2(w * 0.5, w * 0.12), Color(0, 0, 0, 0.28))
		draw_texture_rect(_nest, Rect2(p - Vector2(w * 0.5, w * 0.52), Vector2(w, w)), false)
	for id in _who:
		var big: float = _who[id].get("big", 0.0)
		_oval(_who[id].p - Vector2(0, big * 0.04), Vector2(big * 0.38, big * 0.085), Color(0, 0, 0, 0.26))

func _oval(at: Vector2, r: Vector2, c: Color) -> void:
	draw_set_transform(at, 0.0, r)
	draw_circle(Vector2.ZERO, 1.0, c)
	draw_set_transform(Vector2.ZERO)

func _bar(at: Vector2, w: float, v: float, c: Color, h := 10.0) -> void:
	_top.draw_style_box(BTUI.box(Color(0.05, 0.03, 0.1, 0.75), int(h * 0.5), 0), Rect2(at - Vector2(w * 0.5, 0), Vector2(w, h)))
	if v > 0.02:
		_top.draw_style_box(BTUI.box(c, int(h * 0.5), 0), Rect2(at - Vector2(w * 0.5, 0), Vector2(maxf(w * v, h), h)))

func _draw_top() -> void:
	for i in game.eggs.size():
		var e: Dictionary = game.eggs[i]
		var at := nest_at(i) + Vector2(0, egg_size() * 0.34)
		var w := egg_size() * 0.95
		var heat: float = e.heat
		# The green part of the bar is where the egg likes it best.
		_bar(at, w, 1.0, Color("2b2140"), 14)
		_top.draw_rect(Rect2(at + Vector2(w * 0.0, 2), Vector2(w * 0.4, 10)), Color("4fbf6c"))
		_top.draw_rect(Rect2(at + Vector2(w * 0.4, 2), Vector2(w * 0.08, 10)), Color("d8502e"))
		_top.draw_circle(at + Vector2((heat - 0.5) * (w - 14.0), 7), 9, Color("ffb13d") if heat >= 0.4 else Color("8fc7ff"))
		_top.draw_arc(at + Vector2((heat - 0.5) * (w - 14.0), 7), 9, 0, TAU, 20, Color.WHITE, 2.5, true)
		_bar(at + Vector2(0, 20), w, e.done, Color("ffe08a"), 8)
	for d in game.dragons:
		if d.meals < 0 or not _who.has(d.id):
			continue
		var w: Dictionary = _who[d.id]
		var head: Vector2 = w.p - Vector2(0, float(w.get("big", 90.0)) + 16)
		_bar(head, 62, float(d.meals) / game.meals_needed(d), Color("7fe08c"), 9)
		if game.is_hungry(d):
			var c := head - Vector2(0, 32 + (4.0 * sin(_time * 4.0 + w.seed) if BT.motion() else 0.0))
			_top.draw_circle(c, 27, Color(1, 1, 1, 0.94))
			_top.draw_texture_rect(_bowl, Rect2(c - Vector2(21, 23), Vector2(42, 42)), false)
	for b in _bits:
		_top.draw_circle(b.p, b.s * (1.0 - b.t / 0.9), Color(b.c, 1.0 - b.t / 0.9))
	for f in _float:
		var a := clampf((1.2 - f.t) * 2.5, 0.0, 1.0)
		var w := font.get_string_size(f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		var p: Vector2 = f.p - Vector2(w * 0.5, 30 + f.t * 46.0)
		p.x = clampf(p.x, 8, size.x - w - 8)
		_top.draw_string_outline(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, 10, Color(0.1, 0.05, 0.15, a))
		_top.draw_string(font, p, f.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color(f.c, a))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		touch(event.position)

func touch(at: Vector2) -> void:
	# The dragon in front wins, and a hungry one before all others.
	var hit := {}
	var score := -1.0
	for d in game.dragons:
		if not _who.has(d.id):
			continue
		var w: Dictionary = _who[d.id]
		var big := maxf(float(w.get("big", 90.0)), 84.0)
		var r := Rect2(w.p - Vector2(big * 0.5, big * 1.0 + (66.0 if d.meals >= 0 else 0.0)), Vector2(big, big * 1.05 + (66.0 if d.meals >= 0 else 0.0)))
		var v: float = w.p.y + (5000.0 if game.is_hungry(d) else 0.0)
		if r.has_point(at) and v > score:
			score = v
			hit = d
	for i in game.eggs.size():
		if at.distance_to(nest_at(i) - Vector2(0, egg_size() * 0.25)) < egg_size() * 0.72 and score < 5000.0:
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
	var p := nest_at(i) - Vector2(0, egg_size() * 0.4)
	burst(p, Color("ffb35a"), 7)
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
