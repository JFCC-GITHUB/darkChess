extends Control

const Match = preload("res://engine/match.gd")
const Ai = preload("res://engine/ai.gd")
const AiLevels = preload("res://engine/ai_levels.gd")
const BoardViewScript = preload("res://presentation/board_view.gd")
const SanguoBoardScript = preload("res://presentation/sanguo_board_view.gd")
## Panel height under the board in a tall window, in the 720 x 1280 design space.
const PORTRAIT_PANEL := 440.0
const HudScript = preload("res://presentation/hud.gd")
const WelcomeScript = preload("res://presentation/welcome.gd")
const FightScript = preload("res://presentation/fights.gd")
const AudioScript = preload("res://presentation/audio.gd")
const OptionsScript = preload("res://presentation/options.gd")
const ResultScript = preload("res://presentation/result_screen.gd")
const StatsScript = preload("res://presentation/stats_screen.gd")
const Stats = preload("res://engine/stats.gd")
const Copy = preload("res://presentation/copy.gd")
const Colors = preload("res://presentation/theme.gd")

const RED := {
	"general": "帥", "advisor": "仕", "elephant": "相", "chariot": "俥",
	"horse": "傌", "cannon": "炮", "soldier": "兵",
}
const BLACK := {
	"general": "將", "advisor": "士", "elephant": "象", "chariot": "車",
	"horse": "馬", "cannon": "包", "soldier": "卒",
}

var state: Dictionary = {}
var selected := -1
var last: Array = []
var worker_id := -1
var worker_box: Dictionary = {}
var stale_workers: Array[int] = []
var match_gen := 0
var waiting_ai := false
var suppress_fight_end := false
var ai_timer: Timer
var result_played := false

var welcome: Control
var board: Control
var classic_board: Control
var sanguo_board: Control
var view_path := "user://view.cfg"
var hud: Control
var fights: Control
var chain_banner: Label
var audio: Node
var options: Control
var result_screen: Control
var stats_screen: Control
var stats_path := "user://stats.json"
var stats: Dictionary = {}
var last_token: Dictionary = {}
var stats_from_result := false

func _ready() -> void:
	layout_mode = 1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	welcome = WelcomeScript.new()
	classic_board = BoardViewScript.new()
	sanguo_board = SanguoBoardScript.new()
	welcome.view = _load_view()
	board = _board_for(welcome.view)
	hud = HudScript.new()
	fights = FightScript.new()
	ai_timer = Timer.new()
	ai_timer.one_shot = true
	audio = AudioScript.new()
	options = OptionsScript.new()
	options.setup(audio)
	result_screen = ResultScript.new()
	stats_screen = StatsScript.new()
	stats = Stats.load_from(stats_path)
	chain_banner = _make_chain_banner()
	for node in [audio, classic_board, sanguo_board, hud, fights, chain_banner, welcome, ai_timer, options, result_screen, stats_screen]:
		add_child(node)
	# 1 is the anchors layout. A new Control stays in position mode, which leaves width at 0.
	for node in [classic_board, sanguo_board, hud, fights, welcome, options, result_screen, stats_screen]:
		node.layout_mode = 1
	_apply_layout()
	fights.mouse_filter = Control.MOUSE_FILTER_IGNORE
	welcome.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	welcome.mouse_filter = Control.MOUSE_FILTER_STOP
	options.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	classic_board.square_pressed.connect(_on_square)
	sanguo_board.square_pressed.connect(_on_square)
	welcome.view_changed.connect(_save_view)
	hud.undo_pressed.connect(_on_undo)
	hud.resign_pressed.connect(_on_resign)
	hud.new_match_pressed.connect(_on_new_match)
	hud.skip_toggled.connect(_on_skip)
	hud.options_pressed.connect(_on_options_pressed)
	hud.stop_pressed.connect(_on_stop)
	welcome.options_requested.connect(options.open)
	welcome.stats_requested.connect(_open_stats.bind(false))
	result_screen.new_match_requested.connect(_on_result_new_match)
	result_screen.stats_requested.connect(_open_stats.bind(true))
	result_screen.board_requested.connect(result_screen.hide)
	stats_screen.closed.connect(_on_stats_closed)
	stats_screen.reset_confirmed.connect(_on_stats_reset)
	welcome.cursor_moved.connect(func() -> void: audio.play("tick"))
	welcome.row_confirmed.connect(func() -> void: audio.play("click"))
	welcome.confirmed_pvp.connect(_start_pvp)
	welcome.confirmed_pvc.connect(_start_pvc)
	fights.finished.connect(_on_fight_finished)
	fights.cue.connect(func(name: String) -> void: audio.play(name))
	ai_timer.timeout.connect(_start_worker)
	welcome.open_title()
	welcome.move_to_front()
	options.move_to_front()
	result_screen.move_to_front()
	stats_screen.move_to_front()
	audio.start_music()
	classic_board.set_board_visible(false)
	sanguo_board.set_board_visible(false)
	hud.set_hud_visible(false)
	if "--fighter-demo" in OS.get_cmdline_user_args():
		_start_fighter_demo()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and board != null:
		_apply_layout()
		board.queue_redraw()


func _apply_layout() -> void:
	var window := get_window()
	var portrait := window.size.y > window.size.x
	var design := Vector2i(720, 1280) if portrait else Vector2i(1280, 720)
	if window.content_scale_size != design:
		window.content_scale_size = design
	for node in [classic_board, sanguo_board]:
		node.portrait = portrait
	hud.set_portrait(portrait)
	chain_banner.anchor_left = 0.5 if portrait else 0.375
	chain_banner.anchor_right = chain_banner.anchor_left
	for node in [classic_board, sanguo_board, fights]:
		_fill_side(node, 0.0, 1.0 if portrait else 0.75)
		if portrait:
			node.offset_bottom = -PORTRAIT_PANEL
	# One quarter of the width. At 1280 that is 320, which is also the minimum panel.
	_fill_side(hud, 0.0 if portrait else 0.75, 1.0)
	if portrait:
		hud.anchor_top = 1.0
		hud.offset_top = -PORTRAIT_PANEL


func _board_for(view: String) -> Control:
	return classic_board if view == "classic" else sanguo_board


func _load_view() -> String:
	var config := ConfigFile.new()
	config.load(view_path)
	return "classic" if str(config.get_value("view", "board", "")) == "classic" else "sanguo"


func _save_view(view: String) -> void:
	var config := ConfigFile.new()
	config.set_value("view", "board", view)
	config.save(view_path)


## "連吃 ×N" in the margin above the board, over the fight stage.
func _make_chain_banner() -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.layout_mode = 1
	label.anchor_left = 0.375
	label.anchor_right = 0.375
	label.offset_top = 8
	label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	label.add_theme_font_size_override("font_size", 48)
	label.add_theme_color_override("font_color", Colors.RED)
	var box := StyleBoxFlat.new()
	box.bg_color = Colors.CREAM
	box.border_color = Colors.RED
	box.set_border_width_all(4)
	box.content_margin_left = 24
	box.content_margin_right = 24
	label.add_theme_stylebox_override("normal", box)
	label.visible = false
	return label


func _fill_side(node: Control, left: float, right: float) -> void:
	node.anchor_left = left
	node.anchor_top = 0.0
	node.anchor_right = right
	node.anchor_bottom = 1.0
	node.offset_left = 0.0
	node.offset_top = 0.0
	node.offset_right = 0.0
	node.offset_bottom = 0.0

func _process(_delta: float) -> void:
	var i := 0
	while i < stale_workers.size():
		if WorkerThreadPool.is_task_completed(stale_workers[i]):
			WorkerThreadPool.wait_for_task_completion(stale_workers[i])
			stale_workers.remove_at(i)
		else:
			i += 1
	if worker_id < 0 or not WorkerThreadPool.is_task_completed(worker_id):
		return
	var gen := int(worker_box.get("gen", -1))
	var move = worker_box.get("move", {})
	WorkerThreadPool.wait_for_task_completion(worker_id)
	worker_id = -1
	waiting_ai = false
	if gen != match_gen or welcome.is_open() or state.is_empty():
		return
	if typeof(move) != TYPE_DICTIONARY or move.is_empty():
		_paint()
		return
	_commit(move, true)

## Keyboard play: arrows move a cursor, Enter picks, letters are the panel buttons.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo or state.is_empty():
		return
	if welcome.is_open() or options.is_open() or result_screen.is_open() or stats_screen.is_open():
		return
	match (event as InputEventKey).keycode:
		KEY_LEFT, KEY_A:
			board.move_cursor(-1, 0)
		KEY_RIGHT, KEY_D:
			board.move_cursor(1, 0)
		KEY_UP, KEY_W:
			board.move_cursor(0, -1)
		KEY_DOWN, KEY_S:
			board.move_cursor(0, 1)
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if board.cursor < 0:
				board.move_cursor(0, 0)
			else:
				_on_square(board.cursor)
		KEY_Z, KEY_U:
			_on_undo()
		KEY_X:
			_on_stop()
		KEY_N:
			_on_new_match()
		KEY_R:
			_on_resign()
		KEY_O:
			_on_options_pressed()
		KEY_K:
			hud.toggle_skip()
		_:
			return
	hud.show_keys(true)
	get_viewport().set_input_as_handled()

func _ai_turn() -> bool:
	return state["mode"] == "pvc" and str(state["ai_color"]) != "" and state["turn"] == state["ai_color"]

func _on_square(index: int) -> void:
	if welcome.is_open() or _busy() or state.is_empty() or state["status"] != "in_progress":
		return
	if _ai_turn():
		return
	for move in Match.legal_moves(state):
		if move.has("from") and int(move["from"]) == selected and int(move["to"]) == index:
			_commit(move, false)
			return
	var piece = state["board"][index]
	if state["chain"] >= 0:
		# Mid-chain only a marked target or the stop button does anything.
		if index != selected:
			audio.play("refuse")
		return
	if piece != null and not piece["face_up"]:
		_commit({"kind": "flip", "square": index}, false)
		return
	var own: bool = piece != null and piece["face_up"] and piece["color"] == state["turn"]
	if selected < 0:
		if own:
			selected = index
			_paint()
		return
	if not own:
		audio.play("refuse")
	selected = -1
	_paint()

func _on_stop() -> void:
	if welcome.is_open() or _busy() or state.is_empty() or state["status"] != "in_progress" or _ai_turn():
		return
	_commit({"kind": "stop"}, false)

func _commit(move: Dictionary, from_ai: bool) -> void:
	if state.is_empty():
		return
	var applied: Dictionary = Match.apply_move(state, move)
	if not applied["ok"]:
		return
	state = applied["state"]
	selected = -1
	if move["kind"] != "stop":
		last = _move_squares(move)
	_paint()
	var kind := str(move["kind"])
	var fight := str(applied["record"].get("fight", ""))
	if kind == "flip" or kind == "strike":
		audio.play("flip")
	if fight != "" and applied["record"]["captured"] != null:
		_play_fight(applied["record"], move)
		return
	if kind == "slide":
		audio.play("slide")
	elif kind == "stop":
		audio.play("click")
	_maybe_finish()
	if not from_ai:
		_maybe_ai()
	else:
		_paint()

func _move_squares(move: Dictionary) -> Array:
	return [int(move["square"])] if move["kind"] == "flip" else [int(move["from"]), int(move["to"])]

func _play_fight(record: Dictionary, move: Dictionary) -> void:
	var captured: Dictionary = record["captured"]
	const Theme = preload("res://presentation/theme.gd")
	var glyph: String = RED[captured["type"]] if captured["color"] == "red" else BLACK[captured["type"]]
	var ink: Color = Theme.RED if captured["color"] == "red" else Theme.BLACK
	var winner_sq := int(move["to"])
	var to_sq := winner_sq
	var from_sq := int(move["from"])
	# A failed strike: the revealed piece stays where it is and beats the one that came at it.
	if captured["color"] == record["mover"]:
		to_sq = from_sq
		from_sq = winner_sq
	var tray_global: Vector2 = hud.get_global_transform_with_canvas() * hud.tray_point(str(captured["color"]))
	var tray: Vector2 = fights.get_global_transform_with_canvas().affine_inverse() * tray_global
	fights.play(
		str(record["fight"]),
		board.square_center(from_sq),
		board.square_center(to_sq),
		tray,
		glyph,
		ink,
		hud.skip_fights,
		_fighter(state["board"][winner_sq]),
		_fighter(captured),
	)
	if not fights.uses_cues():
		audio.play("fight")

## Launch option `./play --fighter-demo`: loops General-vs-General fights on an empty-looking
## board so the staged fight can be judged without playing a match.
func _start_fighter_demo() -> void:
	_start_pvp()
	var timer := Timer.new()
	timer.wait_time = 3.5
	add_child(timer)
	# Fight kind, attacker rank, defender rank; sides alternate every round.
	var cycle := [["royal", "general", "advisor"], ["melee", "chariot", "horse"],
		["artillery", "cannon", "chariot"], ["giant-slayer", "soldier", "general"]]
	var step := [0]
	timer.timeout.connect(func() -> void:
		if fights.playing:
			return
		const Theme = preload("res://presentation/theme.gd")
		var n: int = step[0]
		step[0] += 1
		var pick: Array = cycle[n % cycle.size()]
		var loser := "black" if n % 2 == 0 else "red"
		var winner := "red" if n % 2 == 0 else "black"
		var tray_global: Vector2 = hud.get_global_transform_with_canvas() * hud.tray_point(loser)
		var tray: Vector2 = fights.get_global_transform_with_canvas().affine_inverse() * tray_global
		fights.play(str(pick[0]), board.square_center(13), board.square_center(14), tray,
			(RED if loser == "red" else BLACK)[pick[2]],
			Theme.RED if loser == "red" else Theme.BLACK, false,
			{"type": pick[1], "color": winner}, {"type": pick[2], "color": loser}))
	timer.start()
	timer.timeout.emit()

func _fighter(piece: Dictionary) -> Dictionary:
	return {"type": str(piece["type"]), "color": str(piece["color"])}

func _on_fight_finished() -> void:
	audio.stop_fight()
	if suppress_fight_end:
		return
	_maybe_finish()
	_maybe_ai()

## The single finish hook: once per finished match, after any fight has ended, play the
## win or draw sound, record the stats, and open the result screen.
func _maybe_finish() -> void:
	if state.is_empty() or result_played or fights.playing:
		return
	var status := str(state.get("status", "in_progress"))
	if status != "won" and status != "draw":
		return
	result_played = true
	audio.play("win" if status == "won" else "draw")
	var summary: Dictionary = Match.summary(state)
	var human := ""
	if str(state.get("mode", "")) == "pvc":
		human = str(state.get("first_player_color", ""))
	last_token = Stats.record(stats, summary, human)
	Stats.save_to(stats_path, stats)
	result_screen.open(summary, human)

func _maybe_ai() -> void:
	if state.is_empty() or welcome.is_open():
		return
	if state["mode"] != "pvc" or state["status"] != "in_progress":
		return
	if str(state["turn"]) == "" or state["turn"] != state["ai_color"]:
		return
	if fights.playing or waiting_ai:
		return
	waiting_ai = true
	ai_timer.wait_time = randf_range(0.4, 1.0)
	ai_timer.start()

static func ai_budget_ms(snapshot: Dictionary) -> int:
	return int(AiLevels.params(str(snapshot.get("ai_difficulty", "")))["budget_ms"])

func _start_worker() -> void:
	if state.is_empty() or welcome.is_open() or state["status"] != "in_progress":
		waiting_ai = false
		return
	var snapshot: Dictionary = state.duplicate(true)
	var box := {"gen": match_gen, "move": {}}
	worker_box = box
	worker_id = WorkerThreadPool.add_task(func() -> void:
		box["move"] = Ai.choose_ai_move(snapshot, ai_budget_ms(snapshot))
	)

func _on_undo() -> void:
	if _busy() or state.is_empty():
		return
	# Undo takes back whole turns: a chain goes in one press.
	var twice: bool = state["mode"] == "pvc" and str(state["ai_color"]) != "" and state["turn"] != state["ai_color"] \
		and state["chain"] < 0 and state["history"].size() >= 2
	var next = _undo_turn(state)
	if next == null:
		return
	if twice:
		var second = _undo_turn(next)
		if second != null:
			next = second
	state = next
	selected = -1
	if result_played and not last_token.is_empty():
		Stats.unrecord(stats, last_token)
		Stats.save_to(stats_path, stats)
	last_token = {}
	result_screen.hide()
	result_played = false
	last = _last_squares(next)
	audio.play("undo")
	_paint()

func _undo_turn(match_state: Dictionary) -> Variant:
	var next = Match.undo(match_state)
	while next != null and next["chain"] >= 0:
		next = Match.undo(next)
	return next

func _last_squares(match_state: Dictionary) -> Array:
	var history: Array = match_state["history"]
	for i in range(history.size() - 1, -1, -1):
		if history[i]["move"]["kind"] != "stop":
			return _move_squares(history[i]["move"])
	return []

func _on_resign() -> void:
	if state.is_empty() or str(state.get("turn", "")) == "":
		return
	audio.stop_fight()
	var color := str(state["turn"])
	if state["mode"] == "pvc" and str(state.get("first_player_color", "")) != "":
		color = str(state["first_player_color"])
	state = Match.resign(state, color)
	audio.play("resign")
	_paint()
	if str(state.get("status", "")) == "won" and not result_played:
		var gen := match_gen
		get_tree().create_timer(0.45).timeout.connect(_play_resign_win.bind(gen))

func _play_resign_win(gen: int) -> void:
	if gen == match_gen and str(state.get("status", "")) == "won":
		_maybe_finish()

func _on_new_match() -> void:
	audio.play("click")
	_drop_to_title()

func _on_result_new_match() -> void:
	result_screen.hide()
	_on_new_match()

func _open_stats(from_result: bool) -> void:
	stats_from_result = from_result
	if from_result:
		result_screen.suspend()
	audio.play("click")
	stats_screen.open(stats)

func _on_stats_closed() -> void:
	if stats_from_result:
		result_screen.resume()
	stats_from_result = false

func _on_stats_reset() -> void:
	last_token = {}
	Stats.save_to(stats_path, stats)

func _on_options_pressed() -> void:
	audio.play("click")
	options.open()

func _on_skip(on: bool) -> void:
	if on:
		fights.skip_now()
		audio.stop_fight()

func _start_pvp() -> void:
	_begin({"seed": _seed(), "mode": "pvp", "rules": welcome.rules})

func _start_pvc(difficulty: String) -> void:
	_begin({"seed": _seed(), "mode": "pvc", "ai_difficulty": difficulty, "rules": welcome.rules})

func _begin(settings: Dictionary) -> void:
	suppress_fight_end = true
	_cancel_worker()
	if fights.playing:
		fights.abort()
	suppress_fight_end = false
	state = Match.new_match(settings)
	result_played = false
	last_token = {}
	result_screen.hide()
	selected = -1
	last = []
	classic_board.cursor = -1
	sanguo_board.cursor = -1
	hud.show_keys(false)
	welcome.hide()
	board.set_board_visible(false)
	board = _board_for(welcome.view)
	board.set_board_visible(true)
	hud.set_hud_visible(true)
	_paint()

func _drop_to_title() -> void:
	suppress_fight_end = true
	match_gen += 1
	_cancel_worker()
	state = {}
	result_played = false
	last_token = {}
	result_screen.hide()
	if fights.playing:
		fights.abort()
	suppress_fight_end = false
	selected = -1
	last = []
	board.set_board_visible(false)
	hud.set_hud_visible(false)
	chain_banner.hide()
	welcome.open_title()

func _cancel_worker() -> void:
	waiting_ai = false
	ai_timer.stop()
	if worker_id >= 0:
		stale_workers.append(worker_id)
		worker_id = -1

func _busy() -> bool:
	return fights.playing or waiting_ai or worker_id >= 0

func _paint() -> void:
	if state.is_empty():
		return
	var chaining: bool = state["chain"] >= 0 and state["status"] == "in_progress" and not _ai_turn()
	if chaining:
		selected = state["chain"]
	var marks: Array = []
	if selected >= 0:
		for move in Match.legal_moves(state):
			if int(move.get("from", -1)) != selected:
				continue
			var kind := "capture" if str(move["kind"]) != "slide" else "slide"
			marks.append({"to": int(move["to"]), "kind": kind, "next": chaining})
	var eaten := Match.chain_count(state)
	chain_banner.visible = eaten >= 2
	chain_banner.text = "%s ×%d" % [Copy.text("chain"), eaten]
	board.show_match(state, marks, selected, last)
	hud.show_match(state, _tray("red"), _tray("black"))

func _tray(color: String) -> String:
	var text := ""
	for record in state["history"]:
		var captured = record.get("captured")
		if captured == null or captured["color"] != color:
			continue
		text += RED[captured["type"]] if color == "red" else BLACK[captured["type"]]
	return text

func _seed() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0) % 1000000
