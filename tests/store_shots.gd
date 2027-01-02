extends Node
## Real gameplay pictures for the website and stores. Needs a window:
## BT_GALLERY=out_folder godot --path . res://tests/store_shots.tscn
const POPUPS := [4]
var main: BTShell

func _ready() -> void:
	var out := OS.get_environment("BT_GALLERY")
	seed(8)
	for s in [["desktop", Vector2i(1600, 1000)], ["phone", Vector2i(720, 1480)]]:
		DisplayServer.window_set_size(s[1])
		for i in 6:
			if main:
				main.queue_free()
				await get_tree().process_frame
			main = load("res://scenes/main.tscn").instantiate()
			add_child(main)
			await get_tree().process_frame
			await scene(i)
			if "achievements" in main.game:
				main._tick(0.001)
			if not (i in POPUPS):
				main._queue.clear()
				main.close_popup()
			for c in main.hud.get_children():
				if c.get_meta("toast", false):
					c.free()
			await get_tree().create_timer(0.5).timeout
			RenderingServer.force_draw(false)
			get_viewport().get_texture().get_image().save_png("%s/screen-%s%s.png" % [out, s[0], "" if i == 0 else "-%d" % (i + 1)])
	get_tree().quit()

func scene(i: int) -> void:
	var g: DragonGame = main.game
	g.home = [1, 0, 2, 4, 3, 0][i]
	if i == 5:
		main.open_tab("pairs")
		return
	g.dragons.clear()
	var who := [[["drake", "red", "plain"], ["drake", "yellow", "plain"], ["serpent", "purple", "plain"]], [["drake", "red", "plain"], ["drake", "yellow", "plain"]], [["winged", "orange", "plain"], ["serpent", "green", "plain"], ["drake", "purple", "plain"], ["horned", "red", "striped"], ["serpent", "blue", "striped"]],
		[["horned", "gold", "starry"], ["winged", "silver", "starry"], ["serpent", "gold", "striped"], ["drake", "silver", "plain"], ["horned", "green", "starry"], ["winged", "red", "striped"], ["serpent", "orange", "striped"]], [["winged", "silver", "starry"], ["drake", "blue", "starry"], ["horned", "purple", "striped"], ["serpent", "green", "plain"]]]
	for t in who[i]:
		g._join(t[0], t[1], t[2], -1)
	g._join("drake", ["orange", "orange", "green", "purple", "silver"][i], "plain", 2)
	g.eggs.clear()
	for k in g.nests():
		g._lay([["serpent", "blue", "plain"], ["winged", "gold", "striped"], ["drake", "red", "starry"]][(k + i) % 3])
		g.eggs[k].heat = 0.65
		g.eggs[k].done = 0.3 + 0.25 * k
	g.lines = [[0], [], [0, 1, 2, 3], range(12), [0, 1, 2, 3, 4, 5]][i]
	g.wallet.add("coins", [420.0, 60.0, 8600.0, 2.4e6, 41000.0][i])
	g.stats.values.merge({"warmed": 20, "fed": 20, "hatched": 5, "lines": g.lines.size()}, true)
	g.upgrades.levels = {"brazier": mini(i, 4), "bowl": i, "saddle": i, "fame": i * 2}
	main._pair = [g.dragons[0].id, g.dragons[1].id]
	main.open_tab(["pairs", "pairs", "errands", "lines", "home"][i])
	if i == 4:
		main.dragon_popup(main._as_dict(["winged", "silver", "starry"]), BT.t("line.new"), BT.t("name.marked", {"c": BT.t("color.silver"), "m": BT.t("mark.starry").to_lower(), "s": BT.t("shape.winged").to_lower()}), BT.t("line.9"))
	await get_tree().create_timer(1.3).timeout
