class_name DragonLooks
## Materials that give a dragon or an egg its colour and markings.

const TINT := {"red": [0.995, 1.05, 1.15], "yellow": [0.145, 0.95, 1.5], "blue": [0.59, 1.0, 1.3], "orange": [0.07, 1.05, 1.4], "green": [0.35, 1.0, 1.0],
	"purple": [0.76, 0.85, 1.2], "silver": [0.58, 0.12, 1.5], "gold": [0.115, 0.78, 1.62]}
const MARK := {"plain": 0, "striped": 1, "starry": 2}
const SWATCH := {"red": Color("d8382f"), "yellow": Color("f2cf3a"), "blue": Color("3b82e6"), "orange": Color("ee8430"), "green": Color("35b04a"), "purple": Color("9a55d8"), "silver": Color("c9d3e0"), "gold": Color("e0a92e")}
static var _made := {}

static func of(color: String, mark: String) -> ShaderMaterial:
	var key := color + mark
	if not _made.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/dragon.gdshader")
		m.set_shader_parameter("hue", TINT[color][0])
		m.set_shader_parameter("sat", TINT[color][1])
		m.set_shader_parameter("val", TINT[color][2])
		m.set_shader_parameter("mark", MARK[mark])
		_made[key] = m
	return _made[key]

static func set_sway(on: bool) -> void:
	for k in _made:
		(_made[k] as ShaderMaterial).set_shader_parameter("sway", 1.0 if on else 0.0)
