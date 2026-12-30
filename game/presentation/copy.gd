extends RefCounted

## Traditional Chinese phrases, the display map, and 16x16 pixel icon masks.
## Presentation only: nothing here is stored in the match dictionary or board string.

const Colors = preload("res://presentation/theme.gd")
const Types = preload("res://engine/types.gd")
const Match = preload("res://engine/match.gd")

## What is written on the pieces, for every side. Change a character here and nowhere else;
## no character may appear twice.
const GLYPHS := {
	"red": {"general": "帥", "advisor": "仕", "elephant": "相", "chariot": "俥", "horse": "傌", "cannon": "炮", "soldier": "兵"},
	"black": {"general": "將", "advisor": "士", "elephant": "象", "chariot": "車", "horse": "馬", "cannon": "包", "soldier": "卒"},
	"green": {"general": "王", "advisor": "侍", "elephant": "丞", "chariot": "軒", "horse": "騎", "cannon": "拋", "soldier": "勇"},
}

const PHRASES := {
	"title": "暗棋",
	"two_players": "兩人對弈",
	"computer": "對電腦",
	"beginner": "入門",
	"casual": "休閒",
	"standard": "標準",
	"challenging": "挑戰",
	"master": "大師",
	"back": "返回",
	"three_way": "三方混戰",
	"three_help": "紅、黑、綠各 16 子，棋盤 6×8\n留到最後的一方獲勝",
	"three_players": "三人對弈",
	"three_computer": "一人對兩家電腦",
	"turn_none": "回合：尚未分邊",
	"turn_red": "回合：紅方",
	"turn_black": "回合：黑方",
	"turn_green": "回合：綠方",
	"sides_pvp": "紅方對黑方",
	"you_none": "你：尚未分邊",
	"opponent_none": "對手：尚未分邊",
	"you_red": "你：紅方",
	"you_black": "你：黑方",
	"you_green": "你：綠方",
	"you_out": "你已出局，觀戰中",
	"opponent_red": "對手：紅方",
	"opponent_black": "對手：黑方",
	"tray_red": "紅方吃子",
	"tray_black": "黑方吃子",
	"tray_green": "綠方吃子",
	"quiet": "未吃子步數",
	"win_red": "紅方勝",
	"win_black": "黑方勝",
	"win_green": "綠方勝",
	"draw": "和棋",
	"undo": "悔棋",
	"resign": "認輸",
	"new_match": "新局",
	"skip": "加快或略過戰鬥",
	"sound_options": "聲音設定",
	"music": "音樂",
	"music_level": "音樂音量",
	"effects": "音效",
	"effects_level": "音效音量",
	"mute_all": "全部靜音",
	"you_win": "你贏了",
	"you_lose": "你輸了",
	"moves": "步數",
	"reason_capture": "對方棋子全被吃光",
	"reason_no_moves": "對方無棋可走",
	"reason_capture_you": "你的棋子全被吃光",
	"reason_no_moves_you": "你無棋可走",
	"reason_last": "其他兩方都已出局",
	"reason_draw": "未吃子步數已達上限",
	"view_board": "看棋盤",
	"again": "再來一局",
	"to_title": "回選單",
	"left_red": "紅方還剩 %d 子",
	"left_black": "黑方還剩 %d 子",
	"left_green": "綠方還剩 %d 子",
	"near_best": "最接近的一次：剩 %d 子",
	"near_record": "比以前都接近！",
	"stats": "戰績",
	"games": "場數",
	"wins": "勝",
	"losses": "負",
	"draws": "和",
	"win_rate": "勝率",
	"streak": "連勝",
	"best_streak": "最長連勝",
	"overall": "總計",
	"reset_stats": "清除戰績",
	"confirm_reset": "確定要清除全部戰績嗎？",
	"confirm": "確定",
	"cancel": "取消",
	"rules_standard": "標準",
	"rules_chain": "明棋連吃",
	"rules_dark": "暗棋連吃",
	"stop_chain": "停手",
	"chain": "連吃",
	"view_sanguo": "三國模式",
	"view_classic": "木頭棋子",
	"keys_help": "方向鍵移動　Enter 選取\nZ 悔棋　X 停手　N 新局\nR 認輸　O 聲音　K 略過",
}

## 8x8 shapes, doubled to 16x16. x = the icon tint, i = ink, r = red, k = black, g = green, b = blue-gray.
const _SHAPES := {
	"flag": ["xxxx....", "xxxxx...", "xxxx....", "x.......", "x.......", "x.......", "x.......", "xxx....."],
	"person": ["..xxxx..", "..xxxx..", "..xxxx..", "...xx...", ".xxxxxx.", "xxxxxxxx", "xxxxxxxx", "xxxxxxxx"],
	"rival": ["..xxxx..", "..x..x..", "..xxxx..", "...xx...", ".xxxxxx.", "x.xxxx.x", "x.xxxx.x", "xxx..xxx"],
	"tray": ["x......x", "x......x", "x......x", "x......x", "xx....xx", ".xxxxxx.", "..xxxx..", "........"],
	"crown": ["x..xx..x", "xx.xx.xx", "xxxxxxxx", "xxxxxxxx", "xxxxxxxx", "xxxxxxxx", "iiiiiiii", "........"],
	"equals": ["........", "xxxxxxxx", "xxxxxxxx", "........", "........", "xxxxxxxx", "xxxxxxxx", "........"],
	"hourglass": ["xxxxxxxx", ".x....x.", "..x..x..", "...xx...", "...xx...", "..x..x..", ".x.xx.x.", "xxxxxxxx"],
	"undo": ["...x....", "..xx....", ".xxxxxx.", "xxxxxxxx", ".xxxxxx.", "..xx....", "...x....", "........"],
	"back": ["......x.", "......x.", "..x...x.", ".xx...x.", "xxxxxxx.", ".xx.....", "..x.....", "........"],
	"cross": ["xx....xx", "xxx..xxx", ".xxxxxx.", "..xxxx..", "..xxxx..", ".xxxxxx.", "xxx..xxx", "xx....xx"],
	"plus": ["...xx...", "...xx...", "...xx...", "xxxxxxxx", "xxxxxxxx", "...xx...", "...xx...", "...xx..."],
	"skip": ["x..x....", "xx.xx...", "xxxxxx..", "xxxxxxx.", "xxxxxx..", "xx.xx...", "x..x....", "........"],
	"pair": [".r....k.", "rrr..kkk", ".r....k.", "rrr..kkk", "rrr..kkk", "r.r..k.k", "r.r..k.k", "........"],
	"trio": ["...gg...", "..gggg..", "...gg...", "........", ".rr..kk.", "rrrrkkkk", ".rr..kk.", "........"],
	"halves": ["rrr..kkk", "rrr..kkk", "rrr..kkk", "rrr..kkk", "rrr..kkk", "rrr..kkk", "rr....kk", "........"],
	"monitor": ["bbbbbbbb", "biiiiiib", "biiiiiib", "biiiiiib", "bbbbbbbb", "...bb...", "..bbbb..", "bbbbbbbb"],
	"smile": ["..xxxx..", ".x....x.", "x.x..x.x", "x......x", "x.x..x.x", "x..xx..x", ".x....x.", "..xxxx.."],
	"bars": ["......xx", "......xx", "...xx.xx", "...xx.xx", "xx.xx.xx", "xx.xx.xx", "xxxxxxxx", "........"],
	"speaker": ["...x....", "..xx.x..", "xxxx..x.", "xxxx..x.", "xxxx..x.", "..xx.x..", "...x....", "........"],
	"note": ["...xxxx.", "...x..x.", "...x..x.", "...x....", "xx.x....", "xxxx....", ".xx.....", "........"],
	"burst": ["x..x..x.", ".x.x.x..", "..xxx...", "xxxxxxx.", "..xxx...", ".x.x.x..", "x..x..x.", "........"],
	"steps": ["......x.", "......x.", ".....xx.", "....xxx.", "...xxxx.", "..xxxxx.", ".xxxxxx.", "xxxxxxx."],
	"eq_bars": ["x.......", "x...x...", "x...x...", "x.x.x...", "x.x.x.x.", "xxx.x.x.", "xxx.xxx.", "xxxxxxx."],
	"muted": ["...x....", "..xx.x.x", "xxxx..x.", "xxxx.x.x", "xxxx....", "..xx....", "...x....", "........"],
	"sprout": ["........", "..xx.xx.", ".xxxxxxx", ".xxx.xxx", "...xx...", "...xx...", "...xx...", "..xxxx.."],
	"twin_star": ["..x..x..", ".xxxxxx.", "xxxxxxxx", ".xxxxxx.", "..xxxx..", ".xx..xx.", "xx....xx", "........"],
	"star": ["...xx...", "...xx...", "xxxxxxxx", ".xxxxxx.", "..xxxx..", ".xx..xx.", "xx....xx", "........"],
}

## Icon id -> [shape, tint]. Every phrase id except `title` has one.
const _ICONS := {
	"two_players": ["pair", ""],
	"computer": ["monitor", ""],
	"beginner": ["sprout", "b"],
	"casual": ["smile", "b"],
	"standard": ["bars", "i"],
	"challenging": ["star", "r"],
	"master": ["twin_star", "r"],
	"back": ["back", "i"],
	"three_way": ["trio", ""],
	"three_help": ["flag", "g"],
	"three_players": ["person", "g"],
	"three_computer": ["rival", "g"],
	"turn_none": ["flag", "b"],
	"turn_red": ["flag", "r"],
	"turn_black": ["flag", "k"],
	"turn_green": ["twin_star", "g"],
	"sides_pvp": ["halves", ""],
	"you_none": ["person", "b"],
	"opponent_none": ["rival", "b"],
	"you_red": ["person", "r"],
	"you_black": ["person", "k"],
	"you_green": ["smile", "g"],
	"you_out": ["cross", "g"],
	"opponent_red": ["rival", "r"],
	"opponent_black": ["rival", "k"],
	"tray_red": ["tray", "r"],
	"tray_black": ["tray", "k"],
	"tray_green": ["tray", "g"],
	"quiet": ["hourglass", "b"],
	"win_red": ["crown", "r"],
	"win_black": ["crown", "k"],
	"win_green": ["crown", "g"],
	"draw": ["equals", "b"],
	"undo": ["undo", "i"],
	"resign": ["cross", "r"],
	"new_match": ["plus", "k"],
	"skip": ["skip", "b"],
	"sound_options": ["speaker", "i"],
	"music": ["note", "r"],
	"music_level": ["steps", "b"],
	"effects": ["burst", "k"],
	"effects_level": ["eq_bars", "r"],
	"mute_all": ["muted", "r"],
	"you_win": ["crown", "b"],
	"you_lose": ["cross", "k"],
	"moves": ["steps", "i"],
	"reason_capture": ["tray", "i"],
	"reason_no_moves": ["hourglass", "r"],
	"reason_capture_you": ["tray", "b"],
	"reason_no_moves_you": ["hourglass", "k"],
	"reason_last": ["star", "g"],
	"reason_draw": ["equals", "r"],
	"view_board": ["smile", "i"],
	"again": ["skip", "g"],
	"to_title": ["back", "k"],
	"left_red": ["rival", "i"],
	"left_black": ["twin_star", "k"],
	"left_green": ["bars", "g"],
	"near_best": ["steps", "g"],
	"near_record": ["burst", "g"],
	"stats": ["bars", "r"],
	"games": ["flag", "i"],
	"wins": ["star", "i"],
	"losses": ["star", "k"],
	"draws": ["equals", "i"],
	"win_rate": ["bars", "k"],
	"streak": ["steps", "r"],
	"best_streak": ["steps", "k"],
	"overall": ["twin_star", "i"],
	"reset_stats": ["cross", "i"],
	"confirm_reset": ["plus", "r"],
	"confirm": ["note", "i"],
	"cancel": ["back", "r"],
	"rules_standard": ["bars", "b"],
	"rules_chain": ["skip", "r"],
	"rules_dark": ["skip", "k"],
	"stop_chain": ["cross", "b"],
	"chain": ["burst", "r"],
	"view_sanguo": ["star", "b"],
	"keys_help": ["eq_bars", "b"],
	"view_classic": ["twin_star", "b"],
}

static var _mask_cache: Dictionary = {}


static func text(id: String) -> String:
	return str(PHRASES.get(id, ""))


static func icon_ids() -> PackedStringArray:
	return PackedStringArray(_ICONS.keys())


## Display map: turn value -> phrase id.
static func turn_id(turn: String) -> String:
	if turn == "red":
		return "turn_red"
	if turn == "black":
		return "turn_black"
	if turn == "green":
		return "turn_green"
	return "turn_none"


## Display map: side line phrase ids for a match state (one for pvp, two for pvc).
static func side_ids(state: Dictionary) -> PackedStringArray:
	if Types.is_three(state):
		var you := str(state["first_player_color"])
		if state["mode"] == "pvp" or you == "":
			return PackedStringArray(["three_way"] if state["mode"] == "pvp" else ["three_way", "you_none"])
		return PackedStringArray(["three_way", "you_" + you if Match.alive_sides(state).has(you) else "you_out"])
	if str(state.get("mode", "")) == "pvc":
		var first := str(state.get("first_player_color", ""))
		if first == "red":
			return PackedStringArray(["you_red", "opponent_black"])
		if first == "black":
			return PackedStringArray(["you_black", "opponent_red"])
		return PackedStringArray(["you_none", "opponent_none"])
	return PackedStringArray(["sides_pvp"])


## Display map: result phrase id, or "" while the match is in progress.
static func result_id(state: Dictionary) -> String:
	var status := str(state.get("status", "in_progress"))
	if status == "won":
		return "win_" + str(state.get("winner", "red"))
	if status == "draw":
		return "draw"
	return ""


## The 16x16 mask for an icon id: 16 rows of 16 chars ('.' = empty). Empty for an unknown id.
static func mask(id: String) -> PackedStringArray:
	if _mask_cache.has(id):
		return _mask_cache[id]
	var rows := PackedStringArray()
	if _ICONS.has(id):
		var spec: Array = _ICONS[id]
		var tint := str(spec[1])
		for row in _SHAPES[spec[0]]:
			var line := ""
			for ch in str(row):
				var c := ch
				if c == "x":
					c = tint
				line += c + c
			rows.append(line)
			rows.append(line)
	_mask_cache[id] = rows
	return rows


static func _color(ch: String) -> Color:
	match ch:
		"i":
			return Colors.INK
		"r":
			return Colors.RED
		"k":
			return Colors.BLACK
		"g":
			return Colors.GREEN
		"b":
			return Colors.HIDDEN
	return Color(0, 0, 0, 0)


## Paint a mask into a rectangle with filled rectangles only. Unknown id draws nothing.
static func draw_icon(canvas: CanvasItem, id: String, rect: Rect2) -> void:
	var rows := mask(id)
	if rows.is_empty():
		return
	var px := maxi(1, int(minf(rect.size.x, rect.size.y) / 16.0))
	var origin := rect.position + Vector2(
		floorf((rect.size.x - px * 16.0) / 2.0), floorf((rect.size.y - px * 16.0) / 2.0))
	for y in rows.size():
		var line := rows[y]
		var x := 0
		while x < line.length():
			var ch := line.substr(x, 1)
			if ch == ".":
				x += 1
				continue
			var start := x
			while x < line.length() and line.substr(x, 1) == ch:
				x += 1
			canvas.draw_rect(Rect2(origin + Vector2(start * px, y * px), Vector2((x - start) * px, px)), _color(ch))


## A mouse-ignoring square control that draws an icon. Change it later with set_icon.
static func make_icon(id: String, pixel: int = 2) -> Control:
	var control := Control.new()
	control.custom_minimum_size = Vector2(16 * pixel, 16 * pixel)
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.set_meta("icon_id", id)
	control.draw.connect(func() -> void:
		draw_icon(control, str(control.get_meta("icon_id", "")), Rect2(Vector2.ZERO, control.size)))
	return control


static func set_icon(control: Control, id: String) -> void:
	control.set_meta("icon_id", id)
	control.queue_redraw()


## Four corner clusters of ink and red blocks, `inset` pixels in from each corner.
static func draw_ornament(canvas: CanvasItem, size: Vector2, inset: float, block: float = 4.0) -> void:
	if size.x < (inset + block * 3.0) * 2.0 or size.y < (inset + block * 3.0) * 2.0:
		return
	for corner in 4:
		var fx := -1.0 if corner % 2 == 1 else 1.0
		var fy := -1.0 if corner >= 2 else 1.0
		var ox := inset if fx > 0 else size.x - inset - block
		var oy := inset if fy > 0 else size.y - inset - block
		canvas.draw_rect(Rect2(ox, oy, block, block), Colors.RED)
		canvas.draw_rect(Rect2(ox + fx * block, oy, block, block), Colors.INK)
		canvas.draw_rect(Rect2(ox, oy + fy * block, block, block), Colors.INK)
