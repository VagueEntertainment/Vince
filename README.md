# Vince
Chat program with the ability to replay chat logs as if they were real conversations.

This is the Godot 4.6 port of the original Qt Quick app, which is kept in `legacy/qml/` for reference. Networking uses the [Thicket SDK](../thicket_sdk). `docs/THICKET_GAPS.md` lists what OpenSeed did that Thicket can't, and how the port works around it.

## Setup
1. `tools/sync-sdk.sh` copies `../thicket_sdk` into `addons/thicket_sdk` (git-ignored). Set `THICKET_SDK` to use another checkout.
2. Open the project in Godot 4.6 (`.blend` import is off in `project.godot`, so the editor doesn't need Blender for `templates/Vince.blend`). On the **Thicket SDK** tab's Network page, choose and trust a server, log in, choose the company, and register the app (for example `com.rhemagames.vince`). That writes `thicket_config.dat`: commit it.
3. Run. Without a server, chat works locally, but accounts, requests and live rooms need the network.

## Layout
| Path | What |
|---|---|
| `src/state.gd` (`Vince`) | main.qml's global properties, plus what main.js set on QML items |
| `src/db.gd` (`VinceDB`) | main.js's storage functions; tables in `user://vince_userinfo.json` |
| `src/net.gd` (`VinceNet`) | openseed.js on Thicket: accounts, requests (groups), live rooms (lobbies), search |
| `src/ui.gd` | shared view helpers |
| `scenes/*.tscn` + `.gd` | one scene per QML file (main, background, chat_box, avatar_area, dialog_box, chat_entry, preview, rooms, avatar_select, request, auth), plus password_prompt; vince_welcome is only a script, as it was empty |
| `components/*.tscn` + `.gd` | the panel Rooms and Avatar_Select inherit (side_panel), and the items of the lists (chat_row, room_row, person_row, avatar_tile, background_tile) |
| `themes/`, `graphics/` | the original art |
| `themes/vince.tres` | what Qt gave the original: the system's font at its size, white text fields, plain buttons; and a named style for each kind of box, tab and row |

## Testing
- `XDG_DATA_HOME=$(mktemp -d) godot --headless --path . res://tests/smoke_test.tscn`: the offline features, through the real views.
- `GODOT=/path/to/godot-4.6 THICKET_SERVICE=../Thicket-Service SVC_TREE=1 tests/e2e.sh`: two players end to end against a throwaway server. It covers accounts, Find People, a request and Join, the live room, history sync and emotions.
- By hand, against a throwaway server (`source ../thicket_sdk/tests/server.sh; start_server` sets `HOST`, `PORT` and `FP`), run each copy with its own `XDG_DATA_HOME`, so each has its own device key:
  `XDG_DATA_HOME=/tmp/a godot --path . -- --host=$HOST --port=$PORT --fp=$FP --rdns=com.rhemagames.vince`
  The app must be registered on that server. `res://tests/net_probe.tscn` takes the same arguments and checks account creation, login and search.
