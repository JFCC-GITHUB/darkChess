extends RefCounted

const Harness = preload("res://tests/harness.gd")
const Copy = preload("res://presentation/copy.gd")
const Audio = preload("res://presentation/audio.gd")
const Synth = preload("res://presentation/synth.gd")

func await_layout(tree: SceneTree) -> void:
	# Force pending container sorting so rects are final.
	for node in tree.root.find_children("*", "Container", true, false):
		(node as Container).queue_sort()
		node.notification(Container.NOTIFICATION_SORT_CHILDREN)

func run() -> Dictionary:
	var h = Harness.new()
	var tree := Engine.get_main_loop() as SceneTree
	var window: Window = tree.root
	window.size = Vector2i(1280, 720)
	var main = load("res://presentation/main.gd").new()
	main.stats_path = "user://flow_test_stats.json"
	main.view_path = "user://flow_test_view.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.view_path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.stats_path))
	window.add_child(main)
	h.ok(main.welcome.is_open(), "title open")
	h.ok(main.welcome.size.x > 100.0 and main.welcome.size.y > 100.0, "title covers the window")
	h.ok(not main.board.visible, "board hidden")
	h.ok(not main.hud.visible, "hud hidden")
	h.eq(main.welcome._rows_for_list(), PackedStringArray(["two_players", "computer", "rules", "view", "three_way", "stats", "sound_options"]), "title row ids")
	h.eq([Copy.text("two_players"), Copy.text("computer")], ["兩人對弈", "對電腦"], "title rows")
	h.eq(main.welcome._STRENGTH_ROWS.size(), 6, "five levels plus back")
	h.eq([Copy.text("beginner"), Copy.text("casual"), Copy.text("standard"), Copy.text("challenging"), Copy.text("master"), Copy.text("back")],
		["入門", "休閒", "標準", "挑戰", "大師", "返回"], "strength rows")
	h.eq(Copy.PHRASES.size(), 82, "82 phrases")
	for id in Copy.PHRASES:
		if id != "title":
			h.ok(Copy.icon_ids().has(id), "icon for phrase " + id)
	var seen := {}
	for id in Copy.icon_ids():
		var m := "".join(Copy.mask(id))
		h.eq(m.length(), 256, "mask size " + id)
		h.ok(not seen.has(m), "distinct mask " + id)
		seen[m] = true
	h.eq(Copy.icon_ids().size(), 81, "81 icons")
	h.eq(Copy.mask("nope").size(), 0, "unknown icon empty")
	main.welcome._on_key(KEY_UP)
	h.eq(main.welcome._index, 0, "up stops")
	for i in 7:
		main.welcome._on_key(KEY_DOWN)
	h.eq(main.welcome._index, 6, "down stops")
	for i in 5:
		main.welcome._on_key(KEY_UP)
	h.eq(main.welcome._index, 1, "up to computer")
	main.welcome._on_key(KEY_ENTER)
	h.eq(main.welcome._list, "strength", "strength list")
	h.ok(main.state.is_empty(), "versus computer deals nothing")
	main.welcome._on_key(KEY_ESCAPE)
	h.eq(main.welcome._list, "title", "esc back")
	main.welcome._on_key(KEY_DOWN)
	main.welcome._on_key(KEY_ENTER)
	# Every strength row, plus back, lies inside the 1280x720 window.
	await_layout(tree)
	h.eq(main.welcome._rows.size(), 6, "six strength rows")
	var area := Rect2(Vector2.ZERO, Vector2(1280, 720))
	for row in main.welcome._rows:
		var r: Rect2 = row.get_global_rect()
		h.ok(r.size.y > 0.0 and area.encloses(r), "strength row inside 1280x720 ")
	for i in 5:
		main.welcome._on_key(KEY_DOWN)
	h.eq(main.welcome._index, 5, "down reaches back")
	main.welcome._on_key(KEY_DOWN)
	h.eq(main.welcome._index, 5, "down stops at back")
	main.welcome._on_key(KEY_ENTER)
	h.eq(main.welcome._list, "title", "back row")
	h.ok(main.state.is_empty(), "back deals nothing")
	# Each level starts a match carrying that level id; the AI budget follows the level.
	var chosen: Array = []
	main.welcome.confirmed_pvc.connect(func(level: String) -> void: chosen.append(level))
	var levels := ["beginner", "casual", "standard", "challenging", "master"]
	var last_budget := 0
	for i in levels.size():
		main.welcome.open_title()
		main.welcome._on_key(KEY_DOWN)
		main.welcome._on_key(KEY_ENTER)
		for j in i:
			main.welcome._on_key(KEY_DOWN)
		main.welcome._on_key(KEY_ENTER)
		h.eq(chosen[i], levels[i], "confirmed level " + levels[i])
		h.eq(main.state.get("mode", ""), "pvc", "pvc started " + levels[i])
		h.eq(main.state.get("ai_difficulty", ""), levels[i], "state level " + levels[i])
		var budget: int = main.ai_budget_ms(main.state)
		h.ok(budget > last_budget, "budget grows at " + levels[i])
		last_budget = budget
	# Pointer selection on the strength list.
	main._on_new_match()
	main.welcome._on_key(KEY_DOWN)
	main.welcome._on_key(KEY_ENTER)
	await_layout(tree)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.global_position = main.welcome._rows[4].get_global_rect().get_center()
	main.welcome._gui_input(click)
	h.eq(chosen[5], "master", "pointer picks master")
	main._on_new_match()
	main.welcome._on_key(KEY_ENTER)
	h.eq(main.state.get("mode", ""), "pvp", "two players")
	h.eq(main.board, main.sanguo_board, "Three Kingdoms by default")
	_sanguo_board(h, main)
	# The checks below measure the classic board.
	main.welcome.view = "classic"
	main._begin({"seed": 5, "mode": "pvp"})
	h.ok(main.board.visible, "board shown")
	h.ok(main.board.size.x > 100.0 and main.board.size.y > 100.0, "board has a rect")
	h.ok(main.size.x >= 1280.0 and main.size.y >= 720.0, "window desktop size")
	h.ok(main.board.size.x > main.board.size.y, "board wider than tall")
	h.ok(main.hud.position.x >= main.board.position.x + main.board.size.x - 1.0, "panel on the right")
	h.eq(main.board._index_at(Vector2(60, 10)), -1, "above the grid")
	h.eq(main.board._metrics()["pixel"], 3, "pixel 3")
	var wide = load("res://presentation/board_view.gd").new()
	wide.size = Vector2(1440, 1080)
	h.eq(wide._metrics()["pixel"], 4, "pixel 4 when large")
	wide.free()
	h.eq(main.board.cell_for_index(0), Vector2i(0, 0), "index 0")
	h.eq(main.board.cell_for_index(1), Vector2i(0, 1), "index 1")
	h.eq(main.board.cell_for_index(3), Vector2i(0, 3), "index 3")
	h.eq(main.board.cell_for_index(4), Vector2i(1, 0), "index 4")
	h.eq(main.board.cell_for_index(31), Vector2i(7, 3), "index 31")
	h.eq(main.board.index_for_cell(0, 0), 0, "cell 0")
	h.eq(main.board.index_for_cell(0, 1), 1, "cell 1")
	h.eq(main.board.index_for_cell(0, 3), 3, "cell 3")
	h.eq(main.board.index_for_cell(1, 0), 4, "cell 4")
	h.eq(main.board.index_for_cell(7, 3), 31, "cell 31")
	h.eq(main.state["board"].size(), 32, "dealt")
	h.eq(main.hud._turn_label.text, "回合：尚未分邊", "panel turn")
	h.eq(main.hud._colors_label.text, "紅方對黑方", "panel sides")
	h.eq(main.hud._quiet_label.text.split(" ")[0], "未吃子步數", "panel quiet")
	h.ok(not main.hud._result_label.visible, "no result line")
	var base := {"mode": "pvc", "turn": "", "first_player_color": "", "status": "in_progress", "quiet_plies": 3}
	main.hud.show_match(base, "", "")
	h.eq([main.hud._colors_label.text, main.hud._colors_label_2.text], ["你：尚未分邊", "對手：尚未分邊"], "pvc before flip")
	h.ok(main.hud._colors_row_2.visible, "pvc shows both sides")
	var red_first := base.duplicate()
	red_first["turn"] = "black"
	red_first["first_player_color"] = "red"
	main.hud.show_match(red_first, "", "")
	h.eq(main.hud._turn_label.text, "回合：黑方", "black turn")
	h.eq([main.hud._colors_label.text, main.hud._colors_label_2.text], ["你：紅方", "對手：黑方"], "pvc red first")
	var black_first := base.duplicate()
	black_first["turn"] = "red"
	black_first["first_player_color"] = "black"
	main.hud.show_match(black_first, "", "")
	h.eq(main.hud._turn_label.text, "回合：紅方", "red turn")
	h.eq([main.hud._colors_label.text, main.hud._colors_label_2.text], ["你：黑方", "對手：紅方"], "pvc black first")
	for case in [["won", "red", "紅方勝"], ["won", "black", "黑方勝"], ["draw", "", "和棋"]]:
		var over := base.duplicate()
		over["status"] = case[0]
		over["winner"] = case[1]
		main.hud.show_match(over, "", "")
		h.ok(main.hud._result_label.visible, "result visible " + case[2])
		h.eq(main.hud._result_label.text, case[2], "result " + case[2])
	main.hud.show_match({"mode": "pvp", "turn": "red", "status": "in_progress"}, "", "")
	h.ok(not main.hud._colors_row_2.visible, "pvp hides second side row")
	h.ok(not main.hud._result_label.visible, "result hidden again")
	var played: Array = []
	main.audio.sound_played.connect(func(sound: String) -> void: played.append(sound))
	# A fixed seed: the refusable-pick search below fails on some time-based deals.
	main._begin({"seed": 5, "mode": "pvp"})
	played.clear()
	main._on_square(0)
	h.eq(played, ["flip"], "flip plays flip")
	var own := -1
	var target := -1
	for i in range(1, 32):
		var board: Array = main.state["board"]
		var turn := str(main.state["turn"])
		own = -1
		target = -1
		for j in 32:
			var piece = board[j]
			if piece == null or not piece["face_up"]:
				continue
			if piece["color"] == turn and own < 0:
				own = j
			elif piece["color"] != turn and target < 0:
				target = j
		if own >= 0 and target >= 0:
			var reachable := false
			for move in main.Match.legal_moves(main.state):
				if str(move["kind"]) != "flip" and int(move["from"]) == own and int(move["to"]) == target:
					reachable = true
			if not reachable:
				break
		own = -1
		target = -1
		main._on_square(i)
	h.ok(own >= 0 and target >= 0, "found a refusable pick")
	main._on_square(own)
	h.eq(main.selected, own, "piece selected")
	var snap: Dictionary = main.state.duplicate(true)
	played.clear()
	main._on_square(target)
	h.eq(played, ["refuse"], "illegal pick plays refuse")
	h.eq(main.state, snap, "refused pick leaves the match unchanged")
	played.clear()
	main._on_undo()
	h.eq(played, ["undo"], "undo plays only undo")
	played.clear()
	main._on_resign()
	h.eq(played, ["resign"], "resign plays resign")
	played.clear()
	main._play_resign_win(main.match_gen)
	h.eq(played, ["win"], "win plays after resign")
	played.clear()
	main._on_undo()
	played.clear()
	h.eq(str(main.state["status"]), "in_progress", "undo reverts resign")
	main._play_resign_win(main.match_gen)
	h.ok(not played.has("win"), "no stray win after undo")
	main.match_gen += 1
	var buttons: Array = main.hud.find_children("*", "Button", true, false)
	h.ok(buttons.size() >= 4, "panel buttons found")
	for button in buttons:
		h.eq(button.focus_mode, Control.FOCUS_NONE, "panel button takes no focus")
	main._on_options_pressed()
	h.ok(main.options.is_open(), "panel button opens the overlay")
	h.ok(main.get_viewport().gui_get_focus_owner() == null, "no control holds focus under the overlay")
	for i in 5:
		main.options.on_key(KEY_DOWN)
	main.options.on_key(KEY_ENTER)
	h.ok(not main.options.is_open(), "enter on the back row closes the overlay")
	var before: Dictionary = main.state.duplicate(true)
	main.options.open()
	h.ok(main.options.is_open(), "options open")
	h.eq(main.options.row_count(), 6, "six option rows")
	main.options.on_key(KEY_DOWN)
	main.options.on_key(KEY_RIGHT)
	main.options.on_key(KEY_ESCAPE)
	h.ok(not main.options.is_open(), "options close")
	h.eq(main.state, before, "options leave the match unchanged")
	main.audio.set_music_level(4)
	main.audio.set_effects_level(7)
	main.audio.set_music_on(true)
	var cfg_path := "user://flow_test_sound.cfg"
	var tone = Audio.new()
	tone.config_path = cfg_path
	window.add_child(tone)
	tone.finish_build()
	for sound in Synth.EFFECT_NAMES:
		h.ok(tone.has_sound(sound), "sound " + sound)
	h.eq(Synth.EFFECT_NAMES.size(), 25, "eleven effects and a swing and hit per rank")
	var heard := {}
	for sound in Synth.EFFECT_NAMES:
		if "_" in sound:
			var data: PackedByteArray = Synth.effect(sound).data
			h.ok(not heard.has(data.hex_encode()) and data.size() / 2 <= int(1.1 * Synth.RATE), "own short sound " + sound)
			heard[data.hex_encode()] = true
	h.eq(heard.size(), 14, "fourteen rank sounds")
	h.ok(Synth.effect("nope") == null, "unknown effect")
	var tune: AudioStreamWAV = tone.music_stream()
	h.eq(tune.loop_mode, AudioStreamWAV.LOOP_FORWARD, "music loops")
	h.eq(tune.loop_begin, 0, "loop starts at 0")
	h.eq(tune.loop_end, tune.data.size() / 2, "loop ends at the last sample")
	h.ok(Synth.effect("fight").data.size() / 2 <= int(1.1 * Synth.RATE), "fight at most 1.1 s")
	h.ok(not tone.play("nope"), "unknown sound plays nothing")
	for step in range(1, 11):
		h.ok(Audio.volume_db("Effects", step) > Audio.volume_db("Music", step), "effects above music at %d" % step)
	tone.set_music_level(9)
	tone.set_effects_on(false)
	tone.set_mute_all(true)
	var reload = Audio.new()
	reload.config_path = cfg_path
	reload.load_options()
	h.eq([reload.music_on, reload.effects_on, reload.music_level, reload.effects_level, reload.mute_all],
		[true, false, 9, 7, true], "options round trip")
	var music_bus := AudioServer.get_bus_index("Music")
	var effects_bus := AudioServer.get_bus_index("Effects")
	h.ok(AudioServer.is_bus_mute(music_bus), "mute all mutes music")
	tone.set_mute_all(false)
	h.ok(not AudioServer.is_bus_mute(music_bus), "unmute returns music")
	h.ok(AudioServer.is_bus_mute(effects_bus), "effects off mutes effects")
	h.eq(AudioServer.get_bus_volume_db(music_bus), Audio.volume_db("Music", 9), "music level on the bus")
	h.eq(tone.music_level, 9, "mute keeps the level")
	var bad := ConfigFile.new()
	bad.set_value("sound", "music_level", 99)
	bad.set_value("sound", "effects_level", "loud")
	bad.set_value("sound", "music_on", 3)
	bad.save(cfg_path)
	reload.load_options()
	h.eq([reload.music_level, reload.effects_level, reload.music_on], [10, 7, true], "bad record clamps or defaults")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(cfg_path))
	reload.load_options()
	h.eq([reload.music_on, reload.effects_on, reload.music_level, reload.effects_level, reload.mute_all],
		[true, true, 4, 7, false], "missing record gives defaults")
	reload.free()
	tone.free()
	_finish_flow(h, main)
	_chain_flow(h, main, tree)
	_view_choice(h, main, tree)
	_portrait(h, main, tree)
	_keyboard(h, main)
	_three_way(h, main, tree)
	_again(h, main, tree)
	_text_sizes(h, main)
	_phone_fit(h, main, tree)
	main._on_new_match()
	h.ok(main.welcome.is_open(), "new match returns")
	h.ok(main.state.is_empty(), "pieces cleared")
	h.ok(not main.board.visible, "board hidden again")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.stats_path))
	main.free()
	return h.report()

# Play a pvp match to the end by hand: one record, one result screen; undo then finish stays one record.
func _finish_flow(h, main) -> void:
	main.stats = main.Stats.empty()
	main._begin({"seed": 5, "mode": "pvp"})
	main._on_square(0)
	h.ok(not main.result_screen.is_open(), "no result mid-match")
	# Force a near-finished position: only one black piece left, face up, red to move beside it.
	var board: Array = main.state["board"]
	for i in 32:
		if board[i] != null:
			board[i]["captured"] = true
			board[i]["face_up"] = true
	board[0] = {"type": "soldier", "color": "red", "face_up": true, "captured": false}
	board[1] = {"type": "general", "color": "black", "face_up": true, "captured": false}
	main.state["turn"] = "red"
	main.hud.skip_fights = true
	main._on_square(0)
	main._on_square(1)
	h.ok(not main.result_screen.is_open(), "no result while the fight plays")
	main.fights._complete()
	h.eq(str(main.state["status"]), "won", "match won")
	h.ok(main.result_screen.is_open(), "result screen shown")
	h.eq(main.stats["pvp"]["games"], 1, "one record")
	main._maybe_finish()
	h.eq(main.stats["pvp"]["games"], 1, "hook fires once")
	main.result_screen.on_key(KEY_DOWN)
	main.result_screen.on_key(KEY_ENTER)
	h.ok(main.stats_screen.is_open() and not main.result_screen.is_open(), "stats from result")
	main.stats_screen.on_key(KEY_ESCAPE)
	h.ok(main.result_screen.is_open() and not main.stats_screen.is_open(), "back returns to the result")
	main.result_screen.on_key(KEY_DOWN)
	main.result_screen.on_key(KEY_ENTER)
	h.ok(not main.result_screen.is_open() and main.board.visible, "view board keeps the board")
	main._on_undo()
	h.eq(main.stats["pvp"]["games"], 0, "undo unrecords")
	h.ok(not main.result_screen.is_open(), "no result after undo")
	main._on_resign()
	main._play_resign_win(main.match_gen)
	h.eq(main.stats["pvp"]["games"], 1, "finish again counts once")
	h.eq(main.Stats.load_from(main.stats_path)["pvp"]["games"], 1, "saved to disk")
	main._on_new_match()
	h.eq(main.stats["pvp"]["games"], 1, "leaving the title keeps it")
	main.welcome.open_title()
	main.welcome._index = 5
	main.welcome._confirm()
	h.ok(main.stats_screen.is_open(), "stats from title")
	main.stats_screen.on_key(KEY_ESCAPE)
	h.ok(main.welcome.is_open() and not main.result_screen.is_open(), "back to title")
	main._begin({"seed": 5, "mode": "pvp"})
	main._on_square(0)
	main._on_new_match()
	h.eq(main.stats["pvp"]["games"], 1, "abandoned match records nothing")

# Picking the rules on the title screen, then chaining by taps, the stop button and undo.
func _chain_flow(h, main, tree: SceneTree) -> void:
	main._on_new_match()
	h.eq(main.welcome.rules, "standard", "standard by default")
	await_layout(tree)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.global_position = main.welcome._choice_labels["rules"][2].get_global_rect().get_center()
	main.welcome._gui_input(click)
	h.eq(main.welcome.rules, "dark", "tap picks dark chain")
	h.ok(main.welcome.is_open() and main.state.is_empty(), "picking rules deals nothing")
	main.welcome._index = 2
	main.welcome._on_key(KEY_ENTER)
	h.eq(main.welcome.rules, "standard", "enter cycles")
	main.welcome._on_key(KEY_LEFT)
	main.welcome._on_key(KEY_LEFT)
	h.eq(main.welcome.rules, "chain", "left cycles back")
	main.welcome._index = 0
	main.welcome._on_key(KEY_ENTER)
	h.eq(main.state.get("rules", ""), "chain", "match carries the rules")
	main.hud.skip_fights = true
	var board: Array = main.state["board"]
	for i in 32:
		board[i] = null
	for spot in [[0, "general", "red"], [1, "advisor", "black"], [2, "advisor", "black"], [6, "horse", "black"], [31, "cannon", "black"]]:
		board[spot[0]] = {"type": spot[1], "color": spot[2], "face_up": true, "captured": false}
	main.state["turn"] = "red"
	main._on_square(0)
	main._on_square(1)
	main.fights._complete()
	h.eq([main.state["chain"], main.selected], [1, 1], "eater stays selected")
	h.ok(main.hud._stop_row.visible, "stop offered")
	h.ok(not main.chain_banner.visible, "no banner for one")
	main._on_square(31)
	h.eq(main.state["chain"], 1, "other taps do nothing mid-chain")
	main._on_square(2)
	main.fights._complete()
	h.ok(main.chain_banner.visible, "banner from the second")
	h.eq(main.chain_banner.text, "連吃 ×2", "banner counts")
	main._on_stop()
	h.eq([main.state["turn"], main.state["chain"], main.selected], ["black", -1, -1], "stop ends the turn")
	h.ok(not main.hud._stop_row.visible and not main.chain_banner.visible, "stop and banner gone")
	main._on_undo()
	h.eq([main.state["turn"], main.state["chain"], main.state["history"].size()], ["red", -1, 0], "one undo takes back the whole chain")
	h.eq(main.state["rules"], "chain", "undo keeps the rules")

# Every square of the Three Kingdoms board can be tapped, and the tap lands on that square.
func _sanguo_board(h, main) -> void:
	var board = main.sanguo_board
	h.ok(board.visible and not main.classic_board.visible, "only the Three Kingdoms board shows")
	var missed: Array = []
	for i in 32:
		if board._index_at(board.square_center(i)) != i or not Rect2(Vector2.ZERO, board.size).has_point(board.square_center(i)):
			missed.append(i)
	h.eq(missed, [], "sanguo squares are tappable")
	h.eq(board._index_at(Vector2(5, 5)), -1, "the sky is not a square")
	for name in board.art.meta:
		h.ok(board.art.texture(name) != null, "atlas " + name)
	for side in ["red", "black", "green"]:
		for type in ["general", "advisor", "elephant", "chariot", "horse", "cannon", "soldier"]:
			h.ok(board.art.meta.has("%s_%s" % [side, type]), "baked %s %s" % [side, type])
			var m: Dictionary = board.art.meta["%s_%s" % [side, type]]
			var atlas: Image = board.art.texture("%s_%s" % [side, type]).get_image()
			var row := func(pose: int) -> PackedByteArray: return atlas.get_region(Rect2i(0, pose * m["fh"], atlas.get_width(), m["fh"])).get_data()
			h.ok(row.call(0) != row.call(1) and row.call(1) != row.call(2), "%s %s moves when it walks" % [side, type])

# The board choice is on the title screen and survives a restart.
func _view_choice(h, main, tree: SceneTree) -> void:
	main._on_new_match()
	main.welcome.view = "sanguo"
	main.welcome._index = 3
	main.welcome._on_key(KEY_ENTER)
	h.eq([main.welcome.view, main._load_view()], ["classic", "classic"], "choice saved")
	main.welcome._on_key(KEY_ENTER)
	h.eq(main._load_view(), "sanguo", "and back")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.view_path))
	h.eq(main._load_view(), "sanguo", "no file means sanguo")

# A tall window turns the board upright and moves the panel under it.
func _portrait(h, main, tree: SceneTree) -> void:
	var window: Window = tree.root
	var min_size := window.min_size
	window.min_size = Vector2i.ZERO
	for view in ["sanguo", "classic"]:
		main.welcome.view = view
		main._begin({"seed": 5, "mode": "pvp"})
		window.size = Vector2i(390, 844)
		main._apply_layout()
		await_layout(tree)
		var board = main.board
		h.eq([board.cols(), board.rows()], [4, 8], view + " upright")
		h.ok(main.hud.position.y >= board.position.y + board.size.y - 1.0, view + " panel below")
		main.hud._stop_row.visible = true
		await_layout(tree)
		var bottom := 0.0
		for button in main.hud.find_children("*", "Button", true, false):
			h.ok(button.size.y >= 64.0, view + " thumb sized button")
			bottom = maxf(bottom, button.get_global_rect().end.y)
		h.ok(bottom <= main.size.y, view + " buttons on screen")
		var missed: Array = []
		for i in 32:
			var at: Vector2 = board.square_center(i)
			if board._index_at(at) != i or not Rect2(Vector2.ZERO, board.size).has_point(at):
				missed.append(i)
		h.eq(missed, [], view + " squares tappable upright")
		window.size = Vector2i(1280, 720)
		main._apply_layout()
		h.eq([board.cols(), board.rows()], [8, 4], view + " wide again")
		main._on_new_match()
	window.min_size = min_size

# A whole turn from the keyboard alone, on both boards: title, flip, cursor, undo, back to title.
func _keyboard(h, main) -> void:
	for view in ["sanguo", "classic"]:
		main._on_new_match()
		main.welcome.view = view
		main.welcome.rules = "standard"
		main.welcome._index = 0
		main.welcome._unhandled_input(_key(KEY_ENTER))
		h.ok(not main.state.is_empty(), view + " keys start a match")
		var board = main.board
		main._unhandled_input(_key(KEY_RIGHT))
		h.eq(board.cursor, 0, view + " first arrow shows the cursor")
		main._unhandled_input(_key(KEY_RIGHT))
		h.eq(board.cell_for_index(board.cursor), Vector2i(1, 0), view + " right is right on screen")
		main._unhandled_input(_key(KEY_DOWN))
		h.eq(board.cell_for_index(board.cursor), Vector2i(1, 1), view + " down is down on screen")
		main._unhandled_input(_key(KEY_ENTER))
		h.ok(main.state["board"][board.cursor]["face_up"], view + " enter flips")
		h.ok(main.hud._keys_help.visible, view + " key list shows")
		main._unhandled_input(_key(KEY_Z))
		h.eq(main.state["history"].size(), 0, view + " Z undoes")
		main._unhandled_input(_key(KEY_N))
		h.ok(main.welcome.is_open(), view + " N returns to the title")

# 三方混戰: its own page, both boards both ways up, two computers in a row, undo, resigning and no stats.
func _three_way(h, main, tree: SceneTree) -> void:
	var welcome = main.welcome
	main._on_new_match()
	welcome.rules = "standard"
	welcome._index = 4
	welcome._on_key(KEY_ENTER)
	h.eq([welcome._list, welcome.three, welcome._title.text], ["three", true, "三方混戰"], "the button opens a page of its own")
	h.ok(main.state.is_empty(), "opening the page deals nothing")
	welcome._index = 2
	welcome._on_key(KEY_RIGHT)
	h.eq([welcome.three_rules, welcome.rules], ["chain", "standard"], "its rules are its own")
	welcome._index = 1
	welcome._on_key(KEY_ENTER)
	h.eq([welcome._list, welcome.three], ["strength", true], "levels, still three-way")
	welcome._on_key(KEY_ESCAPE)
	h.eq(welcome._list, "three", "back to the three-way page")
	welcome._on_key(KEY_ESCAPE)
	h.eq([welcome._list, welcome.three, welcome._title.text], ["title", false, "暗棋"], "back to the title")
	welcome._index = 0
	welcome._on_key(KEY_ENTER)
	h.eq([main.state["board"].size(), main.state["rules"]], [32, "standard"], "two players still get 4 x 8")

	var window: Window = tree.root
	var min_size := window.min_size
	window.min_size = Vector2i.ZERO
	for view in ["sanguo", "classic"]:
		welcome.view = view
		for size: Vector2i in [Vector2i(1280, 720), Vector2i(2532, 1020), Vector2i(1170, 2532), Vector2i(1170, 1992)]:
			window.size = size
			main._apply_layout()
			main._begin({"seed": 5, "mode": "pvc", "ai_difficulty": "beginner", "three": true})
			await_layout(tree)
			var board = main.board
			var tall := size.y > size.x
			h.eq([board.cols(), board.rows()], [6, 8] if tall else [8, 6], "%s 6 x 8 at %s" % [view, size])
			var missed: Array = []
			for i in 48:
				var at: Vector2 = board.square_center(i)
				if board._index_at(at) != i or not Rect2(Vector2.ZERO, board.size).has_point(at):
					missed.append(i)
			h.eq(missed, [], "%s squares tappable at %s" % [view, size])
			# The fullest panel: 45 pieces taken, the stop button and the key list.
			main.state["first_player_color"] = "red"
			main.state["turn"] = "red"
			main.state["chain"] = 0
			main.hud.show_match(main.state, "兵".repeat(15), "卒".repeat(15), "勇".repeat(15))
			await_layout(tree)
			await_layout(tree)
			main.hud.show_keys(true)
			await_layout(tree)
			var need: Vector2 = main.hud._columns.get_combined_minimum_size()
			var room: Vector2 = main.hud.size - Vector2(32, 32)
			h.ok(need.y <= room.y + 0.5 and need.x <= room.x + 0.5, "three-way panel fits %s: %s in %s" % [size, need, room])
			main._on_new_match()
			welcome._open_list("three")
			await_layout(tree)
			var least: Vector2 = welcome._panel.get_combined_minimum_size()
			h.ok(least.x <= main.size.x and least.y <= main.size.y, "three-way page fits %s: %s" % [size, least])
			welcome.open_title()
			await_layout(tree)
			least = welcome._panel.get_combined_minimum_size()
			h.ok(least.x <= main.size.x and least.y <= main.size.y, "title fits %s: %s" % [size, least])
	window.size = Vector2i(1280, 720)
	main._apply_layout()
	window.min_size = min_size

	main.stats = main.Stats.empty()
	main._begin({"seed": 5, "mode": "pvc", "ai_difficulty": "beginner", "three": true})
	h.ok(main.hud._green_tray_label.get_parent().visible, "a third tray")
	main._on_square(0)
	var human: String = main.state["first_player_color"]
	for i in 2:
		h.ok(main.waiting_ai, "computer %d is asked" % (i + 1))
		main._cancel_worker()
		main._commit(main.Ai.choose_ai_move(main.state), true)
		main.fights._complete() if main.fights.playing else null
	h.eq([main.state["turn"], main.waiting_ai], [human, false], "then the player again")
	main._on_undo()
	h.eq(main.state["history"].size(), 0, "undo goes back to the player's own turn")
	main._on_square(0)
	main._cancel_worker()
	main._on_resign()
	h.eq([main.state["status"], main.hud._colors_label_2.text], ["in_progress", "你已出局，觀戰中"], "the computers play on")
	h.ok(main.waiting_ai, "without waiting for the player")
	main._cancel_worker()
	main.state = main.Match.resign(main.state, main.state["turn"])
	main._maybe_finish()
	h.ok(main.result_screen.is_open(), "the last one left ends it")
	h.eq(main.result_screen.headline(), "你輸了", "the player lost")
	h.eq(main.stats, main.Stats.empty(), "the two-sided record is untouched")
	main._on_new_match()
	h.eq(welcome.three, false, "a new match starts at the title")
	main._begin({"seed": 5, "mode": "pvp"})
	h.ok(not main.hud._green_tray_label.get_parent().visible, "no third tray for two")

# Losing to the computer: how close it was, then the same kind of match again with one key.
func _again(h, main, tree: SceneTree) -> void:
	main.stats = main.Stats.empty()
	for three in [false, true]:
		main._begin({"seed": 5, "mode": "pvc", "ai_difficulty": "casual", "rules": "dark", "three": three})
		main._on_square(0)
		main._cancel_worker()
		main._on_resign()
		if three: # one computer has to beat the other as well
			main._cancel_worker()
			main.state = main.Match.resign(main.state, main.state["turn"])
		main._maybe_finish()
		h.eq([main.result_screen.headline(), main.result_screen._near.visible, main.result_screen._left], ["你輸了", true, 16], "loss shows the gap")
		var gen: int = main.match_gen
		main.result_screen.on_key(KEY_ENTER)
		var s: Dictionary = main.state
		h.eq([s["mode"], s["ai_difficulty"], s["rules"], s["board"].size()], ["pvc", "casual", "dark", 48 if three else 32], "again keeps the kind of match")
		h.eq([s["status"], s["turn"], s["history"], s["out"], main.selected, main.last], ["in_progress", "", [], [], -1, []], "again starts clean")
		h.ok(main.board.visible and not main.result_screen.is_open() and not main.welcome.is_open(), "straight onto the board")
		main._play_resign_win(gen)
		main._maybe_finish()
		h.ok(not main.result_screen.is_open(), "nothing left of the old match")
	h.eq([main.stats["overall"]["games"], main.stats["near"]], [1, {"casual": 16}], "recorded once, two-sided only")
	# The fullest result screen stays on a phone either way up, and every row can be tapped.
	var window: Window = tree.root
	var min_size := window.min_size
	window.min_size = Vector2i.ZERO
	var sum := {"kind": "win", "winner": "green", "mode": "pvc", "moves": 188, "captured_red": 16, "captured_black": 16,
		"captured_green": 14, "three": true, "reason": "last-standing", "difficulty": "casual"}
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(2532, 1020), Vector2i(1170, 2532), Vector2i(1170, 1992)]:
		window.size = size
		main._apply_layout()
		main.result_screen.open(sum, "red", 4)
		for i in 3:
			await_layout(tree)
		var area := Rect2(Vector2.ZERO, main.size)
		for i in main.result_screen._rows.size():
			var row: Rect2 = main.result_screen._rows[i].get_global_rect()
			h.ok(area.encloses(row), "result row %d inside %s: %s" % [i, size, row])
		h.ok(area.encloses(main.result_screen._head_label.get_global_rect()), "headline inside %s" % size)
	main.result_screen.hide()
	window.size = Vector2i(1280, 720)
	main._apply_layout()
	window.min_size = min_size

func _key(code: Key) -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	return event



# Every piece of text has a size on the 12-dot grid, whatever the screen's scale.
func _text_sizes(h, main) -> void:
	var Look = load("res://presentation/theme.gd")
	for scale: float in [1.0, 1.417, 1.625, 2.0, 3.0]:
		Look.scale = scale
		for size in range(20, 90):
			var pixels: float = Look.crisp(size) * scale
			h.ok(absf(pixels - 12.0 * roundf(pixels / 12.0)) <= scale * 0.5 + 0.01, "crisp %d at %s" % [size, scale])
	Look.scale = 1.0
	var bare: Array = []
	for node in main.find_children("*", "Control", true, false):
		if (node is Label or node is Button) and not node.has_meta("text_size"):
			bare.append(node.get_path())
	h.eq(bare.slice(0, 3), [], "no label or button keeps the small default size")

# At an iPhone's real pixels, with the fullest panel a game can have, nothing runs off the screen.
func _phone_fit(h, main, tree: SceneTree) -> void:
	var window: Window = tree.root
	var min_size := window.min_size
	window.min_size = Vector2i.ZERO
	var taken: Array = []
	for i in 15:
		taken.append("兵")
	# 390 x 844 points at 3x both ways, each way again under Safari's bars, and the desktop window.
	for size: Vector2i in [Vector2i(1170, 2532), Vector2i(1170, 1992), Vector2i(2532, 1170), Vector2i(2532, 1020), Vector2i(1280, 720)]:
		window.size = size
		main._apply_layout()
		main._begin({"seed": 5, "mode": "pvc", "ai_difficulty": "standard"})
		main.state["chain"] = 0 # the stop button too
		main.state["turn"] = "red"
		main.hud.show_match(main.state, "".join(taken), "".join(taken))
		await_layout(tree)
		await_layout(tree)
		main.hud.show_keys(true)
		await_layout(tree)
		var need: Vector2 = main.hud._columns.get_combined_minimum_size()
		var room: Vector2 = main.hud.size - Vector2(32, 32) # the columns container grows past it
		h.ok(need.y <= room.y + 0.5 and need.x <= room.x + 0.5, "panel fits %s: %s in %s" % [size, need, room])
		var design: Vector2 = main.size
		for overlay in [main.welcome, main.options, main.result_screen, main.stats_screen]:
			for box in overlay.find_children("*", "VBoxContainer", true, false):
				var least: Vector2 = box.get_combined_minimum_size()
				h.ok(least.x <= design.x and least.y <= design.y, "%s fits %s: %s in %s" % [overlay.get_script().resource_path.get_file(), size, least, design])
		main._on_new_match()
	window.size = Vector2i(1280, 720)
	main._apply_layout()
	window.min_size = min_size

