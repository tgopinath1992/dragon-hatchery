class_name DragonGame
## All rules of Dragon Hatchery. No drawing and no input here, so tests can play it.
## Breeding is a puzzle, never a lottery: the first parent gives the shape, the second gives the
## markings, and the two colours mix like paint.

signal achievement(id: String)
signal hatched(d: Dictionary)
signal grown(d: Dictionary)
signal returned(d: Dictionary)

const SAVE_VERSION := 1
const PAINT := {"red": 1, "yellow": 2, "blue": 4, "orange": 3, "green": 6, "purple": 5}
var cfg: Dictionary
var wallet := BTWallet.new()
var upgrades: BTLevels
var stats := BTStats.new()
var achievements: BTAchievements
var home := 0
## Eggs in nests: shape, color, mark, heat 0 to 1, done 0 to 1.
var eggs: Array = []
## Dragons: id, shape, color, mark, meals (-1 when grown), rest (seconds until hungry), away (seconds), to (errand).
var dragons: Array = []
## Numbers of the finished lines.
var lines: Array = []
var _next_id := 1
## Seconds that a nest has been empty, for the steady player in the tests.
var idle := 0.0
var _needed := {}
var _worth := {}
var _tier := {}

func _init() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://configurations/game.json"))
	for s in cfg.shapes:
		_worth[s.id] = float(s.worth)
	for m in cfg.marks:
		_worth[m.id] = float(m.worth)
	for c in cfg.colors:
		_tier[c.id] = int(c.tier)
	upgrades = BTLevels.new(cfg.upgrades)
	achievements = BTAchievements.new(cfg.achievements)
	achievements.unlocked.connect(func(id: String) -> void: achievement.emit(id))
	_join("drake", "red", "plain", -1)
	_lay(["drake", "yellow", "plain"])
	eggs[0].done = 0.45

func _join(shape: String, color: String, mark: String, meals: int) -> Dictionary:
	var d := {"id": _next_id, "shape": shape, "color": color, "mark": mark, "meals": meals, "rest": 0.0, "away": 0.0, "to": ""}
	_next_id += 1
	dragons.append(d)
	return d

func _lay(t: Array) -> void:
	eggs.append({"shape": t[0], "color": t[1], "mark": t[2], "heat": 0.35, "done": 0.0})

func space() -> int:
	return int(cfg.homes[home].space)

func nests() -> int:
	return int(cfg.homes[home].nests)

## Every egg needs a place for the dragon inside it, and so does every egg that is on its way.
func room_left() -> int:
	return space() - dragons.size() - eggs.size() - dragons.filter(func(d: Dictionary) -> bool: return d.to != "").size()

func nest_free() -> bool:
	return eggs.size() < nests()

func tier(color: String) -> int:
	return _tier[color]

static func mix(a: String, b: String) -> String:
	if a == b:
		return "gold" if a == "silver" else a
	for m in ["gold", "silver"]:
		if a == m or b == m:
			return b if a == m else a
	var x: int = PAINT[a]
	var y: int = PAINT[b]
	var n := x | y
	# A mixed colour with one of its own parts, or two mixed colours, go back to what they share.
	if x & y:
		n = x & y
	return "silver" if n == 7 else PAINT.find_key(n)

func child(a: Dictionary, b: Dictionary) -> Array:
	return [a.shape, mix(a.color, b.color), b.mark]

func worth(shape: String, color: String, mark: String) -> float:
	return 0.6 * _worth[shape] * float(cfg.tier_worth[_tier[color]]) * _worth[mark]

func bonus() -> float:
	return (1.0 + 0.25 * upgrades.level("fame")) * (1.0 + 0.12 * lines.size())

func rate() -> float:
	var n := 0.0
	for d in dragons:
		if d.meals < 0 and d.to == "":
			n += worth(d.shape, d.color, d.mark)
	return n * bonus()

func is_ready(d: Dictionary) -> bool:
	return d.meals < 0 and d.to == ""

func find(id: int) -> Dictionary:
	for d in dragons:
		if d.id == id:
			return d
	return {}

func breed_cost(t: Array) -> float:
	return floorf(28.0 * worth(t[0], t[1], t[2]) + 4.0)

func can_breed(a: Dictionary, b: Dictionary) -> bool:
	return not a.is_empty() and not b.is_empty() and a.id != b.id and is_ready(a) and is_ready(b) and nest_free() and room_left() > 0

func breed(a: Dictionary, b: Dictionary) -> bool:
	if not can_breed(a, b):
		return false
	var t := child(a, b)
	if not wallet.spend({"coins": breed_cost(t)}):
		return false
	_lay(t)
	return true

func hatch_time(e: Dictionary) -> float:
	return 24.0 + 14.0 * tier(e.color) + 6.0 * log(_worth[e.shape] * _worth[e.mark] + 0.01)

func meals_needed(d: Dictionary) -> int:
	return 5 + 2 * tier(d.color)

func base_heat() -> float:
	return 0.13 * upgrades.level("brazier")

## How fast an egg grows at this heat: best when it is warm, slow when cold or too hot.
static func warmth(heat: float) -> float:
	if heat > 0.9:
		return 0.5
	return clampf((heat - 0.1) / 0.4, 0.06, 1.0)

func warm(i: int) -> void:
	if i >= 0 and i < eggs.size():
		eggs[i].heat = minf(eggs[i].heat + 0.16, 1.0)
		stats.add("warmed")

func is_hungry(d: Dictionary) -> bool:
	return d.meals >= 0 and d.rest <= 0.0

func feed(d: Dictionary) -> bool:
	if d.is_empty() or not is_hungry(d):
		return false
	d.meals += 1
	d.rest = 3.2 * pow(0.85, upgrades.level("bowl"))
	stats.add("fed")
	if d.meals >= meals_needed(d):
		d.meals = -1
		d.rest = 0.0
		stats.raise_to("tier", tier(d.color))
		grown.emit(d)
	return true

func line_of(d: Dictionary) -> int:
	for i in cfg.lines.size():
		var l: Array = cfg.lines[i]
		if not lines.has(i) and l[0] == d.shape and l[1] == d.color and l[2] == d.mark:
			return i
	return -1

## A grown dragon that matches a line founds it. It stays with you.
func found(d: Dictionary) -> bool:
	if d.is_empty() or d.meals >= 0 or line_of(d) < 0:
		return false
	lines.append(line_of(d))
	stats.raise_to("lines", lines.size())
	return true

func errand_open(e: Dictionary) -> bool:
	return home >= int(e.home)

func errand_time(e: Dictionary) -> float:
	return float(e.time) * pow(0.85, upgrades.level("saddle"))

func errand(id: String) -> Dictionary:
	for e in cfg.errands:
		if e.id == id:
			return e
	return {}

func flying(id: String) -> Dictionary:
	for d in dragons:
		if d.to == id:
			return d
	return {}

func send(d: Dictionary, id: String) -> bool:
	if d.is_empty() or not is_ready(d) or not errand_open(errand(id)) or not flying(id).is_empty() or room_left() < 1:
		return false
	d.to = id
	d.away = errand_time(errand(id))
	return true

## Dragons waiting at the door with an egg, because every nest is full.
func waiting() -> int:
	return dragons.filter(func(d: Dictionary) -> bool: return d.to != "" and d.away <= 0.0).size()

## Let a dragon fly free to make room. Visitors thank you with a gift.
func free_gift(d: Dictionary) -> float:
	return worth(d.shape, d.color, d.mark) * 20.0 * bonus()

func set_free(d: Dictionary) -> bool:
	if d.is_empty() or not is_ready(d) or dragons.filter(is_ready).size() < 3:
		return false
	wallet.add("coins", free_gift(d))
	dragons.erase(d)
	stats.add("freed")
	return true

func can_move() -> bool:
	return home + 1 < cfg.homes.size()

func move_home() -> bool:
	if not can_move() or not wallet.spend({"coins": float(cfg.homes[home + 1].cost)}):
		return false
	home += 1
	stats.raise_to("home", home)
	return true

func tick(delta: float) -> void:
	wallet.add("coins", rate() * delta)
	for e in eggs.duplicate():
		e.heat = maxf(e.heat - delta * 0.03, minf(base_heat(), e.heat))
		if e.heat < base_heat():
			e.heat = minf(e.heat + delta * 0.1, base_heat())
		e.done += delta * warmth(e.heat) / hatch_time(e)
		if e.done >= 1.0:
			eggs.erase(e)
			var d := _join(e.shape, e.color, e.mark, 0)
			stats.add("hatched")
			hatched.emit(d)
	for d in dragons:
		if d.meals >= 0:
			d.rest = maxf(d.rest - delta, -60.0)
			# From the second bowl on, grown dragons share their food with the young.
			if d.rest < -12.0 / maxf(upgrades.level("bowl"), 0.01):
				feed(d)
		elif d.to != "":
			d.away = maxf(d.away - delta, 0.0)
			if d.away <= 0.0 and nest_free():
				_lay(errand(d.to).egg)
				d.to = ""
				stats.add("errands")
				returned.emit(d)
	achievements.check(stats)

func apply_offline(seconds: float) -> float:
	var v := rate() * seconds * 0.5
	wallet.add("coins", v)
	for d in dragons:
		d.away = maxf(d.away - seconds, 0.0)
	# Without you an egg keeps the warmth of the braziers, and waits for you to hatch.
	for e in eggs:
		e.heat = maxf(base_heat(), 0.1)
		e.done = minf(e.done + seconds * warmth(e.heat) / hatch_time(e), maxf(e.done, 0.97))
	return v

## The next step towards the nearest missing line: {pair: [a, b]}, {errand: id}, {} to wait.
## It works out every kind of dragon that can be made from the ones here and from the errands.
func plan() -> Dictionary:
	_needed = {}
	var have := {}
	var soon := {}
	for d in dragons + eggs:
		var k := [d.shape, d.color, d.mark]
		soon[k] = int(soon.get(k, 0)) + 1
		if d.has("id") and is_ready(d):
			have[k] = int(have.get(k, 0)) + 1
	var from := {}
	var known := soon.keys()
	for k in known:
		from[k] = {}
	for e in cfg.errands:
		if errand_open(e) and (not from.has(e.egg) or from[e.egg].is_empty()):
			if not from.has(e.egg):
				known.append(e.egg)
			from[e.egg] = {"errand": e.id}
	var goals := {}
	for i in cfg.lines.size():
		if not lines.has(i):
			goals[cfg.lines[i]] = true
	var goal := []
	for round in 6:
		for t in goals:
			if from.has(t) and (soon.has(t) or not from[t].is_empty()):
				goal = t
				break
		if not goal.is_empty():
			break
		var fresh := []
		for x in known:
			for y in known:
				var t := [x[0], mix(x[1], y[1]), y[2]]
				if t == x or t == y:
					continue
				if not from.has(t):
					fresh.append(t)
					from[t] = {"a": x, "b": y}
				elif from[t].is_empty():
					from[t] = {"a": x, "b": y}
		if fresh.is_empty():
			break
		known.append_array(fresh)
	return {} if goal.is_empty() else _step(goal, 1, have, soon, from, 0)

func _step(t: Array, n: int, have: Dictionary, soon: Dictionary, from: Dictionary, deep: int) -> Dictionary:
	_needed[t] = true
	if int(soon.get(t, 0)) >= n or deep > 8:
		return {}
	var f: Dictionary = from[t]
	if f.is_empty() or f.has("errand"):
		return f
	_needed[f.a] = true
	_needed[f.b] = true
	var two := 2 if f.a == f.b else 1
	for k in [f.a, f.b]:
		if int(soon.get(k, 0)) < two:
			return _step(k, two, have, soon, from, deep + 1)
	if int(have.get(f.a, 0)) < two or int(have.get(f.b, 0)) < two:
		return {}
	var x := {}
	for d in dragons:
		if is_ready(d) and [d.shape, d.color, d.mark] == f.a:
			x = d
			break
	for d in dragons:
		if is_ready(d) and [d.shape, d.color, d.mark] == f.b and d.id != x.id:
			return {"pair": [x, d]}
	return {}

## One small piece of work of a steady player, for the tests: warm, feed, buy, and after a while breed or send
## somebody out. It leaves moving home to the player. Returns what it did, and for whom.
func help(seconds: float, patience := 9.0) -> Array:
	for d in dragons:
		if is_hungry(d) and feed(d):
			return ["fed", d]
	for i in eggs.size():
		if eggs[i].heat < 0.5:
			warm(i)
			return ["warmed", i]
	idle = idle + seconds if nest_free() else 0.0
	if idle < patience:
		return []
	if room_left() < 1:
		var grown := dragons.filter(is_ready)
		# Keep those that share a trait with a missing line that nobody else has.
		plan()
		grown.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _keep(x) < _keep(y))
		if grown.size() > 2 and set_free(grown[0]):
			return ["freed", null]
		return []
	idle = 0.0
	var step := plan()
	if step.has("pair"):
		return ["bred", null] if breed(step.pair[0], step.pair[1]) else []
	var free := dragons.filter(is_ready)
	free.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return worth(x.shape, x.color, x.mark) < worth(y.shape, y.color, y.mark))
	if step.has("errand") and not free.is_empty() and send(free[0], step.errand):
		return ["sent", free[0]]
	if lines.size() == cfg.lines.size() and room_left() > 1:
		# Everything is found: fill the house with the dragons that please visitors most.
		free.reverse()
		if free.size() > 1:
			return ["bred", null] if breed(free[0], free[1]) else []
	return []

func _keep(d: Dictionary) -> float:
	var v := worth(d.shape, d.color, d.mark)
	for k in ["shape", "color", "mark"]:
		if dragons.filter(func(o: Dictionary) -> bool: return o[k] == d[k]).size() == 1:
			v *= 4.0
	return v * (1000.0 if _needed.has([d.shape, d.color, d.mark]) else 1.0)

func to_dict() -> Dictionary:
	return {"wallet": wallet.to_dict(), "upgrades": upgrades.to_dict(), "stats": stats.values.duplicate(), "done": achievements.done.duplicate(), "home": home, "eggs": eggs.duplicate(true), "dragons": dragons.duplicate(true), "lines": lines.duplicate()}

func _traits_ok(d: Variant) -> bool:
	return d is Dictionary and _worth.has(d.get("shape")) and _tier.has(d.get("color")) and _worth.has(d.get("mark"))

func from_dict(d: Dictionary) -> void:
	wallet.from_dict(d.get("wallet", {}))
	upgrades.from_dict(d.get("upgrades", {}))
	for k in d.get("stats", {}):
		stats.values[k] = float(d.stats[k])
	achievements.from_dict(d.get("done", {}))
	home = clampi(int(d.get("home", 0)), 0, cfg.homes.size() - 1)
	var read := []
	for x in d.get("dragons", []):
		if _traits_ok(x) and read.size() < space():
			var to: String = x.get("to", "")
			read.append({"id": _next_id, "shape": x.shape, "color": x.color, "mark": x.mark, "meals": clampi(int(x.get("meals", -1)), -1, 10), "rest": float(x.get("rest", 0.0)), "away": maxf(float(x.get("away", 0.0)), 0.0), "to": "" if errand(to).is_empty() else to})
			_next_id += 1
	if not read.is_empty():
		dragons = read
		eggs = []
		for e in d.get("eggs", []):
			if _traits_ok(e) and eggs.size() < nests():
				eggs.append({"shape": e.shape, "color": e.color, "mark": e.mark, "heat": clampf(float(e.get("heat", 0.3)), 0.0, 1.0), "done": clampf(float(e.get("done", 0.0)), 0.0, 1.0)})
	lines = []
	for i in d.get("lines", []):
		if int(i) >= 0 and int(i) < cfg.lines.size() and not lines.has(int(i)):
			lines.append(int(i))
