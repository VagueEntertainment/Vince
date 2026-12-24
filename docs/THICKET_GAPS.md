# OpenSeed → Thicket: gaps and workarounds

The QML app (now in `legacy/qml/`) used `openseed.js`, which polled PHP scripts on openseed.vagueentertainment.com over HTTP. The Godot port uses `thicket_sdk`. This page lists what OpenSeed did that Thicket can't do directly, and what the port does instead.

| OpenSeed (openseed.js) | Thicket (src/net.gd) |
|---|---|
| `oseed_auth(name, email)` → authPOST.php | `Service.account_create` + `account_login`. The email goes in the encrypted profile (`set_profile`) |
| `heartbeat()` → heartbeat.php, "Online"/"Offline" | The SDK link and login state. A 2 s heartbeat timer drives invite checks and the room's lobby |
| `send_request` / `check_requests` / `accept_request` / `decline_request` → areas.php | A room is a Thicket group named `vince|<roomid>|<owner>`: `group_create`, `group_invite`, `request_group_invites`, `group_accept`, `group_decline` |
| `send_chat` / `retrieve_chat` → chats.php | A live P2P lobby per open room (`<roomid>#<epoch>`), plus history sync between players' local logs |
| `retrieve_users(search)` → info.php | `Service.search_users` (new in thicket_sdk 0.2.8 / Thicket-Service `search.*`). On older nodes: exact `account_find` |
| `check_chat`, `retrieve_areas` | Unused or empty in the original, so not ported |

## Gaps

1. **No stored chat messages.** Thicket has no text channel, and `builtin/chat.gd` is an empty placeholder. Lines go live through the room's lobby. When players connect, each side sends the lines the other lacks from its local log. A line reaches someone who was offline only after they are online at the same time as a room member who has it.
   *Durable workarounds:* post each line as a small `media_share(rdns, path, {group, mime: "application/json"})` file and poll `request_media` (the server only size-checks non-video mime types). Or, better, add a `chat.*` module to Thicket-Service and fill in `builtin/chat.gd`.
2. ~~No partial user search.~~ **Closed:** `search_users`, `search_groups`, `search_companies`, `search_apps`, `search_files` and `search` were added to thicket_sdk and Thicket-Service.
3. **No directory metadata** (a user's avatar, last seen). Find People shows avatar "default" and last seen "yesterday", exactly as info.php's results did. *Later:* publish the chosen avatar in the profile or a public app file. `users.last_seen` exists on the server, but exposing it is a privacy decision.
4. **Only a group's owner can invite.** OpenSeed let anyone in a room invite. When someone else asks, the request goes through the match to the owner, whose client sends the invite. If the owner isn't online, the user is told the owner must invite.
5. **Invites don't say who sent them.** The inviter is the owner, whose name is in the groupname (`vince|room|owner`).
6. **A started lobby takes no one new.** Whoever arrives late is refused with "Match already started" and makes a new lobby (a new epoch). Players in the match see it on their next heartbeat (`lobby_list`) and move there, which causes a brief reconnect.
7. **A started lobby lasts 30 minutes** (`STARTED_LIFE`). The host starts a new epoch after 25.
8. **One lobby per connection.** Only the open room is live, and the original also only polled the open room.
9. **Chat lines aren't signed, and lobby names are self-reported** (`lobby_join`'s `player`). The host drops players whose lobby name isn't a member of the room's group, and drops live lines whose `name` isn't the sender's. Synced history is trusted from whoever is in the match. *Workaround to build:* have the host challenge each player to sign a nonce with their account key, and check it against the `public_key` from `account_find`.
10. **Passwords are required** (at least 10 characters). OpenSeed used a name and an email. The Auth screen has a password field and shows the recovery code once. The SDK remembers the login, so the password is asked again only for signed changes after a restart (`auth("key_needed")` → password prompt).
11. **Rate limits:** `group.*` allows one request every 2 s, so invites are checked every 6 s (every third heartbeat), not every 2 s.
12. **No presence service.** "Online" means this device's link and login. Who else is around comes from the room lobby's members.
13. **No browser build:** Thicket lobbies don't run in a browser yet.
14. **Old local data:** the QML app's Qt LocalStorage database (SQLite) can't be read without a GDExtension. The port uses `user://vince_userinfo.json` with the same tables. A one-off converter (Python's `sqlite3` → JSON) is possible but not included.

## Fixed in the port (otherwise one to one)
- Request.qml called `create_area()` with no argument, so the room id was "undefined". Now it makes a local room.
- `list_areas` crashed on a room with no lines.
- Find People's search passed no text.
- Opening another room kept the last room's chatters in their seats.
- During replay, each frame also showed the room's newest line (last_update) instead of the frame's.
- An incoming request said "Asking <them> to join current room". It now says "<them> asks you to join their room". After a Join, the next request from the address book was also a Join.
- A replay starts with everyone in their opening places. The original only moved this user back.
- An empty line could be sent, and adding a contact twice made two rows.
- Missing emotion images (wink, tounge, shock and others) leave the avatar blank, as QML did.

## Kept as they were
Skip back/forward and a room's delete button do nothing; the Shop only previews; the room-list, address-book and Avatar_Select searches only print; the theme and background lists are fixed; Preview shows the default theme's details for every theme; Vince_Welcome is empty; a room's party count is always 4 (so the list shows 3).
