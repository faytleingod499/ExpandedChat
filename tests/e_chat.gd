extends SceneTree
# Runs inside the decompiled game project (see tests/run.sh): the real playerhud.tscn chat box and the real
# Network._update_chat / _recieve_safe_message are used.

const MOD = "res://mods/ExpandedChat/main.gd"
const HUD = "res://Scenes/HUD/playerhud.tscn"
const CHAT_PATH = "main/in_game/gamechat/LineEdit"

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

func _run():
	yield(self, "idle_frame")
	var net = root.get_node("Network")
	net.STEAM_LOBBY_ID = 0
	net.PLAYING_OFFLINE = true
	net.OWNED_ACTORS = []
	net.STEAM_ID = 0

	var mod_script = load(MOD)

	# 1. the real scene: the chat box is where the mod looks and its limit is 164
	var packed = load(HUD)
	var probe = packed.instance()
	var box = probe.get_node_or_null(CHAT_PATH)
	check(box != null and box is LineEdit, "real HUD has the chat box at " + CHAT_PATH)
	check(box.max_length == 164, "vanilla chat limit is 164 (got %d)" % box.max_length)
	check(mod_script._is_chat_box(box), "mod recognises the chat box")
	var others = 0
	for le in _all_line_edits(probe):
		if le != box and mod_script._is_chat_box(le): others += 1
	check(others == 0, "no other LineEdit in the HUD is treated as the chat box")
	probe.free()

	# 2. mod loaded first, HUD added later (normal game start)
	var mod = mod_script.new()
	mod.name = "ExpandedChat"
	root.add_child(mod)
	var holder = Node.new()
	holder.name = "in_game"
	var gc = Control.new()
	gc.name = "gamechat"
	var le = LineEdit.new()
	le.name = "LineEdit"
	le.max_length = 164
	gc.add_child(le)
	holder.add_child(gc)
	root.add_child(holder)
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	check(le.max_length == 300, "chat box added after the mod is raised to 300 (got %d)" % le.max_length)

	# 3. the real HUD scene instanced into the tree with the mod running
	var hud = packed.instance()
	hud.set_script(null)   # the HUD's own script needs a player and frees itself headless; the nodes are real
	root.add_child(hud)
	yield(self, "idle_frame")
	yield(self, "idle_frame")
	var real_box = hud.get_node(CHAT_PATH)
	check(real_box.max_length == 300, "real HUD chat box raised to 300 (got %d)" % real_box.max_length)
	real_box.text = _text(400)
	check(real_box.text.length() == 300, "typing 400 characters keeps 300 (got %d)" % real_box.text.length())
	real_box.text = _text(250)
	check(real_box.text.length() == 250, "a 250 character message is not cut (got %d)" % real_box.text.length())

	# 4. chat box that existed before the mod (scan on load)
	mod.queue_free()
	yield(self, "idle_frame")
	le.max_length = 164
	var mod2 = mod_script.new()
	root.add_child(mod2)
	yield(self, "idle_frame")
	check(le.max_length == 300, "existing chat box raised when the mod loads late (got %d)" % le.max_length)

	# 5. never lowers another mod's bigger limit, never limits an unlimited box
	le.max_length = 480
	check(not mod_script._raise(le) and le.max_length == 480, "a 480 limit from another mod is kept")
	le.max_length = 0
	check(not mod_script._raise(le) and le.max_length == 0, "an unlimited box stays unlimited")

	# 6. what a player WITHOUT the mod sees: the real receive path, worst case name and colour
	var msg = _text(300)
	var final = "%u: " + msg   # what playerhud._send_message sends
	var long_name = "WWWWWWWWWWWWWWWWWWWWWWWWWWWWWWWW"  # 32 characters, Steam's maximum
	net.GAMECHAT_COLLECTIONS = []
	# _recieve_safe_message asks Steam for the name, which is missing here: do its replacement the same way
	var colored = final.replace("%u", "[color=#ffffffff]" + long_name + "[/color]")
	net._update_chat(colored, false)
	check(net.GAMECHAT.find(msg) != -1, "vanilla receive path keeps all 300 characters (%d of 512 used)" % colored.length())
	net.LOCAL_GAMECHAT_COLLECTIONS = []
	net._update_chat(colored, true)
	check(net.LOCAL_GAMECHAT.find(msg) != -1, "local chat keeps all 300 characters too")
	# and the vanilla cut-off really is there (proves the check above can fail)
	net.GAMECHAT_COLLECTIONS = []
	net._update_chat(_text(600), false)
	check(net.GAMECHAT.length() <= 513, "vanilla cuts at 512 (control)")

	print("RESULT ", "OK" if fails == 0 else str(fails) + " FAILED")
	quit(0 if fails == 0 else 1)

func _text(n):
	var s = ""
	var words = ["fish", "wolf", "pond", "lure", "cove"]
	var i = 0
	while s.length() < n:
		s += words[i % words.size()] + " "
		i += 1
	return s.left(n)

func _all_line_edits(node):
	var out = []
	if node is LineEdit: out.append(node)
	for c in node.get_children(): out += _all_line_edits(c)
	return out
