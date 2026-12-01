extends Node

# ExpandedChat
#  1. Raises the chat box limit from the game's 164 characters to 300.
#  2. Lets you select text in the chat log with the mouse and copy it with Ctrl+C.
#
# Why the limit needs nothing else (checked in the game's own code):
#  - The 164 limit is only the max_length of the chat box (playerhud.tscn, main/in_game/gamechat/LineEdit).
#  - Every player's game, with or without this mod, shows incoming chat lines up to 512 characters
#    (SteamNetwork.gd _update_chat), so a 300 character message reaches vanilla players in full.
#  - Cove does not shorten chat messages.
# The limit is only ever raised, never lowered, so a mod that allows even more (e.g. 480) keeps its limit.
#
# Selecting: the chat log is a RichTextLabel (main/in_game/gamechat/RichTextLabel) that ignores the mouse and has
# selection off. While you are typing in chat (the chat box is editable) the mod turns selection on and lets the log
# take the mouse; outside chat it ignores the mouse again, so clicks still reach the game. The log never takes
# keyboard focus, so you keep typing where you were. Ctrl+C (Cmd+C on a Mac) copies the selected text as plain text.

const VERSION = "1.1.0"
const CHAT_LIMIT = 300
const SELECTION_COLOR = Color(0.352941, 0.458824, 0.352941, 1)  # same as the chat box's own selection colour

var _log = null
var _box = null
var _was_chatting = false

func _ready():
	set_process(false)
	get_tree().connect("node_added", self, "_on_node_added")
	# a chat box that already exists (the HUD was loaded before this mod)
	_scan(get_tree().root)
	print("[ExpandedChat] ", VERSION, " loaded, chat limit ", CHAT_LIMIT)

func _on_node_added(node):
	if node is LineEdit and _is_chat_box(node):
		# wait for the end of the frame: the scene sets its own properties first
		call_deferred("_raise", node)
		call_deferred("_hook_box", node)
	elif node is RichTextLabel and _is_chat_log(node):
		call_deferred("_hook_log", node)

func _scan(node):
	if node is LineEdit and _is_chat_box(node):
		_raise(node)
		_hook_box(node)
	elif node is RichTextLabel and _is_chat_log(node):
		_hook_log(node)
	for child in node.get_children():
		_scan(child)

static func _in_gamechat(node, node_name):
	if node.name != node_name: return false
	var parent = node.get_parent()
	if parent == null or parent.name != "gamechat": return false
	var grand = parent.get_parent()
	return grand != null and grand.name == "in_game"

static func _is_chat_box(node):
	return _in_gamechat(node, "LineEdit")

static func _is_chat_log(node):
	return _in_gamechat(node, "RichTextLabel")

static func _raise(node):
	if not is_instance_valid(node): return false
	if node.max_length > 0 and node.max_length < CHAT_LIMIT:
		node.max_length = CHAT_LIMIT
		return true
	return false

func _hook_box(box):
	if not is_instance_valid(box) or box == _box: return
	_box = box
	# clicking in the chat box drops a selection made in the log, so there is only ever one
	box.connect("gui_input", self, "_on_box_input")

func _hook_log(log_node):
	if not is_instance_valid(log_node) or log_node == _log: return
	_log = log_node
	_log.selection_enabled = true
	_log.focus_mode = Control.FOCUS_NONE
	_log.add_color_override("selection_color", SELECTION_COLOR)
	_log.connect("gui_input", self, "_on_log_input")
	set_process(true)

func _chatting():
	return _box != null and is_instance_valid(_box) and _box.editable

func _process(_delta):
	if _log == null or not is_instance_valid(_log):
		_log = null
		set_process(false)
		return
	var chatting = _chatting()
	var want = Control.MOUSE_FILTER_STOP if chatting else Control.MOUSE_FILTER_IGNORE
	if _log.mouse_filter != want:
		_log.mouse_filter = want
	if _was_chatting and not chatting:
		_log.deselect()
	_was_chatting = chatting

func _on_log_input(event):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		if _box != null and is_instance_valid(_box): _box.deselect()

func _on_box_input(event):
	if event is InputEventMouseButton and event.button_index == BUTTON_LEFT and event.pressed:
		if _log != null and is_instance_valid(_log): _log.deselect()

func _input(event):
	if not (event is InputEventKey) or not event.pressed or event.echo: return
	if event.scancode != KEY_C or not event.get_command(): return
	if _log == null or not is_instance_valid(_log) or not _chatting(): return
	var text = _log.get_selected_text()
	if text != "":
		OS.clipboard = text
		get_tree().set_input_as_handled()
