extends SceneTree
# Runs inside the decompiled game project (see tests/run.sh): the real playerhud.tscn chat log (RichTextLabel)
# and chat box (LineEdit), with real mouse and key events sent to them.

const MOD = "res://mods/ExpandedChat/main.gd"
const HUD = "res://Scenes/HUD/playerhud.tscn"
const LOG_PATH = "main/in_game/gamechat/RichTextLabel"
const BOX_PATH = "main/in_game/gamechat/LineEdit"

var fails = 0

func check(cond, what):
	if cond: print("PASS ", what)
	else:
		fails += 1
		print("FAIL ", what)

func _init():
	var t = Timer.new()
	t.wait_time = 60
	t.one_shot = true
	t.connect("timeout", self, "_watchdog")
	root.call_deferred("add_child", t)
	t.call_deferred("start")
	call_deferred("_run")

func _watchdog():
	print("FAIL watchdog: test did not finish")
	quit(1)

# Events are given in the label's own coordinates (what a Control receives) and sent the way the engine does:
# the gui_input signal first (the mod listens to it), then the control's own _gui_input.
func _send(ctrl, e):
	ctrl.emit_signal("gui_input", e)
	ctrl._gui_input(e)

func _mouse(ctrl, local, pressed):
	var e = InputEventMouseButton.new()
	e.button_index = BUTTON_LEFT
	e.pressed = pressed
	e.position = local
	e.global_position = ctrl.get_global_rect().position + local
	_send(ctrl, e)

func _motion(ctrl, local):
	var e = InputEventMouseMotion.new()
	e.position = local
	e.global_position = ctrl.get_global_rect().position + local
	e.button_mask = BUTTON_MASK_LEFT
	_send(ctrl, e)

func _drag(ctrl, a, b):
	_mouse(ctrl, a, true)
	_motion(ctrl, b)
	_mouse(ctrl, b, false)

func _ctrl_c():
	var k = InputEventKey.new()
	k.scancode = KEY_C
	k.control = true
	k.pressed = true
	return k

func _run():
	yield(self, "idle_frame")
	var mod_script = load(MOD)
	var mod = mod_script.new()
	mod.name = "ExpandedChat"
	root.add_child(mod)
	var hud = load(HUD).instance()
	hud.set_script(null)   # the HUD's own script needs a player and frees itself headless; the nodes are real
	root.add_child(hud)
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	var log_node = hud.get_node(LOG_PATH)
	var box = hud.get_node(BOX_PATH)

	check(mod_script._is_chat_log(log_node), "mod recognises the chat log")
	var others = 0
	for n in _all(hud, "RichTextLabel"):
		if n != log_node and mod_script._is_chat_log(n): others += 1
	check(others == 0, "no other RichTextLabel in the HUD is treated as the chat log")
	check(log_node.selection_enabled, "selection is on for the chat log")
	check(log_node.focus_mode == Control.FOCUS_NONE, "the log never takes keyboard focus")

	# the game's own chat text, as Network builds it: BBCode with colour tags
	log_node.bbcode_text = "[color=#ffeeddff]Alice[/color]: hello there\n[color=#aabbccff]Bob[/color]: general kenobi\nCarol: third line"
	yield(self, "idle_frame")
	yield(self, "idle_frame")

	# outside chat the log must not take the mouse (clicks reach the game)
	box.editable = false
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	check(log_node.mouse_filter == Control.MOUSE_FILTER_IGNORE, "outside chat the log ignores the mouse")

	# entering chat, as the HUD does
	box.editable = true
	box.selecting_enabled = true
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	check(log_node.mouse_filter == Control.MOUSE_FILTER_STOP, "in chat the log takes the mouse")

	# drag from the left edge of the first line to the far right of the second line
	var line_h = log_node.get_font("normal_font").get_height()
	var p1 = Vector2(1, line_h * 0.5)
	var p2 = Vector2(log_node.rect_size.x - 4, line_h * 1.5)
	box.text = "typing"
	box.select_all()
	_drag(log_node, p1, p2)
	var sel = log_node.get_selected_text()
	check(sel.find("Alice: hello there") != -1 and sel.find("Bob: general kenobi") != -1, "drag selects two lines as plain text (got '%s')" % sel.replace("\n", "|"))
	check(sel.find("[") == -1 and sel.find("Carol") == -1, "no BBCode in the selection and the third line is not included")
	check(box.get_selection_from_column() == box.get_selection_to_column(), "starting a selection in the log clears the chat box selection")

	# Ctrl+C copies the log selection
	OS.clipboard = "old"
	mod._input(_ctrl_c())
	check(sel != "" and OS.clipboard == sel, "Ctrl+C copies the selected log text to the clipboard")

	# with no log selection, Ctrl+C leaves the clipboard alone (the chat box does its own copy)
	log_node.deselect()
	OS.clipboard = "keep"
	mod._input(_ctrl_c())
	check(OS.clipboard == "keep", "Ctrl+C with nothing selected in the log changes nothing")

	# clicking in the chat box drops the log selection
	_drag(log_node, p1, p2)
	check(log_node.get_selected_text() != "", "log selection is back")
	_mouse(box, Vector2(5, 5), true)
	check(log_node.get_selected_text() == "", "clicking in the chat box clears the log selection")

	# leaving chat clears the selection and gives the mouse back
	_drag(log_node, p1, p2)
	box.editable = false
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	check(log_node.get_selected_text() == "", "leaving chat clears the log selection")
	check(log_node.mouse_filter == Control.MOUSE_FILTER_IGNORE, "leaving chat gives the mouse back to the game")
	OS.clipboard = "keep2"
	mod._input(_ctrl_c())
	check(OS.clipboard == "keep2", "outside chat Ctrl+C is not taken by the mod")

	# the 300 limit still works with the new code
	check(box.max_length == 300, "chat limit is still raised to 300")

	print("RESULT ", "OK" if fails == 0 else str(fails) + " FAILED")
	quit(0 if fails == 0 else 1)

func _all(node, cls):
	var out = []
	if node.is_class(cls): out.append(node)
	for c in node.get_children(): out += _all(c, cls)
	return out
