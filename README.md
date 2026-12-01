# ExpandedChat

A WEBFISHING mod: type up to **300 characters** in chat instead of the game's 164.

*This mod was created with the assistance of AI.*

- **Everyone sees your whole message.** Only the sender needs the mod: every player's game already shows incoming chat lines up to 512 characters, so a 300 character message reaches players without the mod in full.
- **Nothing else changes.** No menu, no settings, no other chat changes, no dependencies besides GDWeave.
- **Works on any server**, including Cove servers (Cove doesn't shorten chat messages).
- **Plays nice with other chat mods:** the limit is only ever raised, never lowered, so a mod that allows more than 300 keeps its limit.

## How it works (checked in the game's code)

- The 164 limit is only the `max_length` of the chat box (`Scenes/HUD/playerhud.tscn`, node `main/in_game/gamechat/LineEdit`). The mod watches for that node and sets it to 300.
- Receiving: `SteamNetwork.gd _update_chat` cuts lines at 512 characters. A 300 character message with the longest Steam name (32) and its colour tag is 359 characters.
- Speech bubbles wrap at about 30 characters a line, so a 300 character message makes a bubble about 10 lines tall. It sends one `_talk` sound per letter like any message, far below Cove Packet Guard's flood limits.

## Building

The mod is plain GDScript packed into `package/ExpandedChat/ExpandedChat.pck` with the Godot 3.5 engine's own packer:

```
godot --no-window -s pack.gd
./build.sh
```

`build.sh` makes `out/ExpandedChat-<version>.zip` (the Thunderstore upload).

## Tests

`tests/run.sh` runs `tests/e_chat.gd` inside the decompiled game (the real `playerhud.tscn` chat box and the real `Network._update_chat`). See the comments in `run.sh` for the paths.

## License

[MIT](LICENSE): you are free to copy, change and share your own versions of this mod, as long as you keep the copyright notice.
