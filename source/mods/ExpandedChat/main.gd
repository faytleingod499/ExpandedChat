extends Node

# ExpandedChat
# Raises the chat box limit from the game's 164 characters to 300.
#
# Why nothing else is needed (checked in the game's own code):
#  - The 164 limit is only the max_length of the chat box (playerhud.tscn, main/in_game/gamechat/LineEdit).
#  - Every player's game, with or without this mod, shows incoming chat lines up to 512 characters
#    (SteamNetwork.gd _update_chat), so a 300 character message reaches vanilla players in full.
#  - Cove does not shorten chat messages.
# The limit is only ever raised, never lowered, so a mod that allows even more (e.g. 480) keeps its limit.

const VERSION = "1.0.0"
const CHAT_LIMIT = 300

func _ready():
	get_tree().connect("node_added", self, "_on_node_added")
	# a chat box that already exists (the HUD was loaded before this mod)
	_scan(get_tree().root)
	print("[ExpandedChat] ", VERSION, " loaded, chat limit ", CHAT_LIMIT)

func _on_node_added(node):
	if node is LineEdit and _is_chat_box(node):
		# wait for the end of the frame: the scene sets its own properties first
		call_deferred("_raise", node)

func _scan(node):
	if node is LineEdit and _is_chat_box(node):
		_raise(node)
	for child in node.get_children():
		_scan(child)

static func _is_chat_box(node):
	if node.name != "LineEdit": return false
	var parent = node.get_parent()
	if parent == null or parent.name != "gamechat": return false
	var grand = parent.get_parent()
	return grand != null and grand.name == "in_game"

static func _raise(node):
	if not is_instance_valid(node): return false
	if node.max_length > 0 and node.max_length < CHAT_LIMIT:
		node.max_length = CHAT_LIMIT
		return true
	return false
