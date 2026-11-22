extends Node
## The [code]VinceNet[/code] autoload: openseed.js on the Thicket network ([code]Service[/code] of thicket_sdk).
##
## - Accounts: [method oseed_auth] makes a Thicket account (or logs in), in place of OpenSeed's authPOST.php.
## - Rooms shared with others are Thicket groups named [code]vince|<roomid>|<owner username>[/code]. A request is
##   a group invite ([method send_request], [method check_requests], [method accept_request],
##   [method decline_request]).
## - Lines go live through a P2P lobby of the open room, named [code]<roomid>#<epoch>[/code]. The device that runs
##   the match (the host) takes every line, checks who sent it and passes it on. When players connect they swap
##   the lines each other lacks from their local logs ([code]VinceDB[/code]): history sync, in place of
##   chats.php's retrieve.
## - Find People searches accounts ([code]Service.search_users[/code]).
## See docs/THICKET_GAPS.md for what OpenSeed did that Thicket can't, and how this works around it.

## The account is made: show the recovery code once.
signal recovery_code(code:String)
## Something for the Auth screen to show: an error, or "" to clear it.
signal auth_message(text:String)
## A signed change needs the password again (after a remembered login): show the password prompt.
signal key_needed()
## A short message for the user, such as why an invite failed.
signal notice(text:String)

const HEARTBEAT = 2.0            # s, openseed.js's updateinterval once online
const INVITE_EVERY = 3           # heartbeats between invite checks: group.* allows one request per 2 s
const GATHER_QUIET = 3.0         # s a waiting lobby's members must stay the same before everyone says ready
const REGROUP_AFTER = 25 * 60.0  # s: a host starts a new lobby before the service drops a started one (30 min)
const ROOM_MAX = 4               # seats in a room, as in the QML app
const SYNC_MAX = 500             # rows sent in one history sync
const SEARCH_DEBOUNCE = 0.3
const GROUP_PREFIX = "vince|"
const ROW_KEYS = ["id", "name", "avatar", "part_id", "part_names", "part_avatar", "roomid", "date", "message", "speaker"]

var heartbeats: Timer
var _beats := 0
var _session_timer: Timer
var _search_timer: Timer
var _search_text := ""
var _waiters: Array = []        # [{type, want, then, until}]
var _pending_auth := {}         # {mode, username, password, email} while an Auth screen login runs
var _pending_invite := {}       # the group invite the Request dialog shows
var _dismissed := {}            # invite uuids already shown this run
var _session := {}              # the open room's live lobby: see _enter_room
var _roster := {}               # host: game peer id -> lobby name
var _allowed: Array = []        # host: usernames of the room's group, who may join its match
var _args := {}

func _ready() -> void:
	for a in OS.get_cmdline_user_args():  # --host=H --port=P --fp=FP [--rdns=R]: a test server, as Thicket-examples take
		var s := str(a).trim_prefix("--")
		var i := s.find("=")
		_args[s if i < 0 else s.substr(0, i)] = "1" if i < 0 else s.substr(i + 1)
	if _args.has("host"):
		Config.ensure_loaded()
		Config.data.network.server = _args.host
		Config.data.network.port = int(_args.get("port", "63000"))
		Config.data.network.fingerprint = _args.get("fp", "")
		if _args.has("rdns"):
			Config.data.project.rdns = _args.rdns
	heartbeats = _timer(HEARTBEAT, heartbeat)
	heartbeats.start()  # main.qml's heartbeats timer ran from the start
	_session_timer = _timer(0.5, _session_tick)
	_session_timer.start()
	_search_timer = _timer(SEARCH_DEBOUNCE, func(): _search_now())
	_search_timer.one_shot = true
	Service.auto_peer = true  # the SDK sets multiplayer_peer on every match_ready
	Service.auth.connect(_on_auth)
	Service.from_peer.connect(_on_from_peer)
	Service.network_info.connect(_on_network_info)
	Service.lobby_updated.connect(_on_lobby_updated)
	Service.match_ready.connect(_on_match_ready)
	Service.local_service_connected.connect(func(_up): _update_heart())
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_host)
	Vince.changed.connect(func(prop, value):
		if prop == &"roomid":
			_enter_room(str(value)))

func _timer(secs:float, call:Callable) -> Timer:
	var t = Timer.new()
	t.wait_time = secs
	t.timeout.connect(call)
	add_child(t)
	return t

## Kept for main.js's firstload ("heart.running = true"): the heartbeat already runs from the start.
func start_heartbeat() -> void:
	if heartbeats.is_stopped():
		heartbeats.start()

func logged_in() -> bool:
	return Service.network_data.get("state", "") == "authenticated" and str(Service.network_data.get("id", "")) != ""

func online() -> bool:
	return Service.local_service and logged_in()

func _update_heart() -> void:
	Vince.heart = "Online" if online() else "Offline"

## Calls then(data) on the next from_peer of type for which want(data) holds, or then(null) after secs.
func _wait_for(type:String, want:Callable, then:Callable, secs := 30.0) -> void:
	_waiters.append({"type": type, "want": want, "then": then, "until": Time.get_ticks_msec() + int(secs * 1000)})

#### Accounts (openseed.js oseed_auth, createuser, createdb)

## Makes the account name (mode "create") or logs in to it (mode "login"), as the Auth screen's Okay did. A new
## account's recovery code arrives as [signal recovery_code]; the login then follows by itself.
func oseed_auth(name:String, email:String, password:String, mode:String = "create") -> void:
	_pending_auth = {"mode": mode, "username": name.strip_edges(), "password": password, "email": email.strip_edges()}
	auth_message.emit("")
	if !Service.local_service:
		auth_message.emit("Not connected to the Thicket network")
		return
	if mode == "create":
		Service.account_create(_pending_auth.username, password)
	else:
		Service.account_login(_pending_auth.username, password)

## Answers the password prompt that [signal key_needed] opened.
func unlock(password:String) -> void:
	Service.unlock_key(password)

func _on_auth(type:String, data) -> void:
	match type:
		"created":
			recovery_code.emit(str(data.get("recovery_code", "")))
			if !_pending_auth.is_empty():
				Service.account_login(_pending_auth.username, _pending_auth.password)
		"login":
			Vince.id = str(Service.network_data.id)
			Vince.username = str(Service.network_data.username)
			var from_screen = !_pending_auth.is_empty()
			if from_screen and _pending_auth.email != "":
				Service.set_profile({"email": _pending_auth.email})  # encrypted: only this account can read it
			_pending_auth = {}
			if VinceDB.select("USER", func(u): return u.id == Vince.id).is_empty():
				VinceDB.createdb()
			if from_screen:  # what firstload does at the next start
				Vince.ui(&"auth", "Hide")
				VinceDB.list_areas()
				Vince.ui(&"rooms", "Show")
			_update_heart()
			_enter_room(Vince.roomid)
		"auth_error":
			auth_message.emit(str(data))
			_pending_auth.erase("password")
		"resume_failed":
			Vince.ui(&"auth", "Login")
		"key_needed":
			key_needed.emit()
		"ended", "logout":
			_leave_session()
			_update_heart()
			if type == "ended":
				Vince.ui(&"auth", "Login")

#### Heartbeat (openseed.js heartbeat)

func heartbeat() -> void:
	_update_heart()
	if !online():
		return
	_beats += 1
	if Vince.playing == 0 and _beats % INVITE_EVERY == 0:
		check_requests()
	if _session.is_empty():
		_enter_room(Vince.roomid)
	elif _session.state in ["lobby", "match"]:
		Service.lobby_list(_session.room + "#")  # someone new waiting in a newer lobby of this room?
	if _session.get("state") == "match" and _session.get("role") == "host" \
			and Time.get_ticks_msec() / 1000.0 - float(_session.get("match_at", 0)) > REGROUP_AFTER:
		_join(_new_lobby_name(_session.room))

#### Requests (openseed.js send_request, check_requests, accept_request, decline_request)

## Asks invitename (an account's username) to join room. The room becomes a Thicket group the first time.
func send_request(room:String, _requestid:String, invitename:String) -> void:
	if !online():
		notice.emit("Offline: can't send a request now")
		return
	var group_uuid = VinceDB.group_of(room)
	if group_uuid == "":
		var groupname = "%s%s|%s" % [GROUP_PREFIX, room, Vince.username]
		_wait_for("group_created", func(d): return d.groupname == groupname, func(d):
			if d == null:
				notice.emit("Couldn't make the room's group")
				return
			VinceDB.set_group(room, str(d.uuid))
			_invite(room, str(d.uuid), invitename))
		Service.group_create(groupname)
	else:
		_invite(room, group_uuid, invitename)

func _invite(room:String, group_uuid:String, username:String) -> void:
	_wait_for("groups", func(_d): return true, func(groups):
		var mine = (groups if groups is Array else []).filter(func(g): return str(g.uuid) == group_uuid)
		if mine.is_empty():
			notice.emit("This room's group is gone")
			return
		var g = mine[0]
		if str(g.owner_id) != Vince.id:
			# Thicket: only a group's owner invites. Ask the owner through the match, if they're in it.
			if _session.get("state") == "match":
				ask_invite.rpc(room, username)
				notice.emit("Asked the room's owner to invite %s" % username)
			else:
				notice.emit("Only the room's owner (%s) can invite people" % _owner_name(g.groupname))
			Vince.ui(&"request", {"state": "Hide"})
			return
		_wait_for("group_invited", func(d): return d.group_uuid == group_uuid and d.username == username, func(d):
			if d != null:
				Vince.ui(&"request", {"state": "Hide"}))
		Service.group_invite(g, username))
	Service.request_groups()

static func _owner_name(groupname:String) -> String:
	var parts = groupname.split("|")
	return parts[2] if parts.size() > 2 else ""

static func _room_of(groupname:String) -> String:
	var parts = groupname.split("|")
	return parts[1] if parts.size() > 1 else ""

## Shows the first Vince invite this user hasn't answered.
func check_requests() -> void:
	_wait_for("group_invites", func(_d): return true, func(invites):
		if invites == null or !_pending_invite.is_empty():
			return
		for inv in invites:
			if str(inv.groupname).begins_with(GROUP_PREFIX) and !_dismissed.has(str(inv.uuid)):
				_pending_invite = inv
				_dismissed[str(inv.uuid)] = true
				Vince.ui(&"rooms", "Hide")
				Vince.ui(&"themes", "Hide")
				Vince.ui(&"request", {"state": "Show", "type": 1, "theroom": _room_of(inv.groupname),
					"invitename": _owner_name(inv.groupname)})
				return)
	Service.request_group_invites()

## The invite shown was accepted: Request.qml has made the room (create_area(theroom)) already.
func accept_request(room:String) -> void:
	var inv = _pending_invite
	_pending_invite = {}
	if !inv.is_empty():
		VinceDB.set_group(room, str(inv.group_uuid))
		Service.group_accept(inv)
	send_chat(room, "<joined>")
	VinceDB.save_chat_row(Vince.id, Vince.username, Vince.avatar1, Vince.part_id, Vince.part_names, Vince.part_avatar,
		room, VinceDB.js_date(), "<joined>", Vince.username)
	Vince.ui(&"request", {"state": "Hide"})
	Vince.roomid = room

func decline_request(_room:String) -> void:
	var inv = _pending_invite
	_pending_invite = {}
	if !inv.is_empty():
		Service.group_decline(inv)

#### Chat (openseed.js send_chat, retrieve_chat)

## Sends the newest line of room, which VinceDB has just stored, to the room's match. Lines typed while nobody
## else is there reach the others by history sync when they connect.
func send_chat(room:String, message:String) -> void:
	if _session.get("state") != "match" or _session.get("room") != room or multiplayer.multiplayer_peer == null:
		return
	var row = VinceDB.last_row(room)
	if row.is_empty() or VinceDB.unescape(str(row.message)) != message:
		row = VinceDB.chat_row(Vince.id, Vince.username, Vince.avatar1, Vince.part_id, Vince.part_names, Vince.part_avatar,
			room, VinceDB.js_date(), VinceDB.escape(message), Vince.username)
	var wire = _wire(row)
	if multiplayer.is_server():
		say.rpc(wire)
	else:
		submit_line.rpc_id(1, wire)

## A row as it travels: the message unescaped, only the known fields.
func _wire(row:Dictionary) -> Dictionary:
	var w = {}
	for k in ROW_KEYS:
		w[k] = str(row.get(k, ""))
	w.message = VinceDB.unescape(w.message)
	w.unix = float(row.get("unix", 0))
	return w

static func _valid(row, room:String) -> bool:
	if !(row is Dictionary):
		return false
	for k in ROW_KEYS:
		if !(row.get(k) is String) or str(row[k]).length() > 4096:
			return false
	return row.roomid == room

## Stores rows from the network. A single live line shows as openseed.js retrieve_chat showed it; a batch reloads
## the room. Returns the rows that were new.
func _take_rows(rows:Array, live:bool) -> Array:
	var fresh = []
	for r in rows:
		if VinceDB.save_chat_row(r.id, r.name, r.avatar, r.part_id, r.part_names, r.part_avatar, r.roomid, r.date,
				r.message, r.speaker, float(r.get("unix", -1))):
			fresh.append(r)
	if fresh.is_empty() or fresh[0].roomid != Vince.roomid or Vince.playing != 0:
		return fresh
	if live and fresh.size() == 1:
		var r = fresh[0]
		Vince.remote = 1
		if VinceDB.is_background(r.message):
			var b = VinceDB.background_of(r.message)
			Vince.themename = b[0]
			Vince.background = b[1]
		else:
			Vince.currentmessage = r.message  # Chat_box then shows it (last_update), as before
	else:
		VinceDB.load_chat(Vince.roomid)
	return fresh

## Host: a player's line. Passed on to everyone if it's really theirs.
@rpc("any_peer", "call_remote", "reliable")
func submit_line(row) -> void:
	if !multiplayer.is_server():
		return
	var from = multiplayer.get_remote_sender_id()
	if !_valid(row, str(_session.get("room", ""))) or str(_roster.get(from, "")) != row.name:
		push_warning("VINCE: dropped a line from peer %d that isn't theirs" % from)
		return
	_take_rows([row], true)
	say.rpc(row)

## From the host: a line of the room.
@rpc("authority", "call_remote", "reliable")
func say(row) -> void:
	if _valid(row, str(_session.get("room", ""))):
		_take_rows([row], true)

## From the host: rows it has that this player lacks, or that another player just brought.
@rpc("authority", "call_remote", "reliable")
func sync_rows(room:String, rows:Array) -> void:
	if room == str(_session.get("room", "")):
		_take_rows(rows.filter(func(r): return _valid(r, room)).slice(0, SYNC_MAX), false)

## To the host: the keys of the lines this player has (VinceDB.row_key). The host answers with the others.
## Keys, not a time: a player who joins later has newer rows than lines said before they came.
@rpc("any_peer", "call_remote", "reliable")
func request_sync(room:String, keys:Array) -> void:
	if multiplayer.is_server() and room == str(_session.get("room", "")):
		sync_rows.rpc_id(multiplayer.get_remote_sender_id(), room, VinceDB.rows_missing(room, keys.slice(0, SYNC_MAX), SYNC_MAX).map(_wire))

## From the host: the keys of the lines it has. This player sends the others.
@rpc("authority", "call_remote", "reliable")
func want_rows(room:String, keys:Array) -> void:
	if room == str(_session.get("room", "")):
		submit_rows.rpc_id(1, room, VinceDB.rows_missing(room, keys.slice(0, SYNC_MAX), SYNC_MAX).map(_wire))

## To the host: rows the host asked for. New ones go on to the other players.
@rpc("any_peer", "call_remote", "reliable")
func submit_rows(room:String, rows:Array) -> void:
	if !multiplayer.is_server() or room != str(_session.get("room", "")):
		return
	var from = multiplayer.get_remote_sender_id()
	var fresh = _take_rows(rows.filter(func(r): return _valid(r, room)).slice(0, SYNC_MAX), false)
	for p in multiplayer.get_peers():
		if p != from and !fresh.is_empty():
			sync_rows.rpc_id(p, room, fresh)

## From the host: who is in the match.
@rpc("authority", "call_remote", "reliable")
func set_roster(r:Dictionary) -> void:
	_roster = r

## Anyone in the match: please invite username to room. The group's owner does; a host that isn't the owner
## passes it on to the players.
@rpc("any_peer", "call_remote", "reliable")
func ask_invite(room:String, username:String) -> void:
	if room != str(_session.get("room", "")):
		return
	var group_uuid = VinceDB.group_of(room)
	_wait_for("groups", func(_d): return true, func(groups):
		var g = (groups if groups is Array else []).filter(func(x): return str(x.uuid) == group_uuid)
		if !g.is_empty() and str(g[0].owner_id) == Vince.id:
			Service.group_invite(g[0], username)
			notice.emit("Invited %s for %s" % [username, str(_roster.get(multiplayer.get_remote_sender_id(), "a player"))])
		elif multiplayer.is_server():
			for p in multiplayer.get_peers():
				if p != multiplayer.get_remote_sender_id():
					ask_invite.rpc_id(p, room, username))
	Service.request_groups()

#### The open room's lobby

static func _new_lobby_name(room:String) -> String:
	return "%s#%s" % [room, String.num_int64(int(Time.get_unix_time_from_system()), 36)]

## Goes live in room, if it's shared (has a group) and this user is online: looks for a lobby of it that's
## waiting, else makes one.
func _enter_room(room:String) -> void:
	if !online() or room == " " or room == "" or VinceDB.group_of(room) == "":
		_leave_session()
		return
	if _session.get("room") == room:
		return
	_leave_session()
	_session = {"room": room, "group": VinceDB.group_of(room), "state": "listing", "name": ""}
	Service.lobby_list(room + "#")

func _leave_session() -> void:
	if !_session.is_empty() and _session.state in ["joining", "lobby", "match"]:
		Service.lobby_leave()
	_session = {}
	_roster = {}
	_allowed = []

func _join(name:String) -> void:
	if _session.get("state") in ["lobby", "match"]:
		Service.lobby_leave()
	_session.state = "joining"
	_session.name = name
	_session.players = 0
	_session.ready_sent = false
	_session.changed_at = Time.get_ticks_msec() / 1000.0
	Service.lobby_join(name, {"mode": "p2p", "min": 2, "max": ROOM_MAX, "public": true, "ready": false,
		"players_talk": false, "player": Vince.username})

## The room's waiting lobbies (lobby_list), and where this device should be.
func _consider(lobbies:Array) -> void:
	if _session.is_empty():
		return
	var room = _session.room
	var waiting = lobbies.filter(func(l): return str(l.name).begins_with(room + "#") and int(l.get("players", 0)) < int(l.get("max", ROOM_MAX)))
	waiting.sort_custom(func(a, b):
		return int(a.players) > int(b.players) if int(a.players) != int(b.players) else str(a.name) < str(b.name))
	var others = waiting.filter(func(l): return l.name != _session.name)
	match _session.state:
		"listing":
			_join(str(waiting[0].name) if !waiting.is_empty() else _new_lobby_name(room))
		"lobby":  # two devices made a lobby each at once: both go to the fuller one, or the first by name
			if !others.is_empty():
				var best = others[0]
				var mine = int(_session.get("players", 1))
				if int(best.players) > mine or (int(best.players) == mine and str(best.name) < str(_session.name)):
					_join(str(best.name))
		"match":  # someone is waiting for this room: everyone moves to their lobby
			if !others.is_empty():
				_join(str(others[0].name))

func _on_lobby_updated(lobby:Dictionary) -> void:
	if _session.is_empty() or str(lobby.get("name", "")) != _session.name:
		return
	var members = lobby.get("members", [])
	var sig = members.map(func(m): return str(m.get("member", ""))).reduce(func(a, b): return a + "," + b, "")
	if sig != _session.get("sig", ""):
		_session.sig = sig
		_session.changed_at = Time.get_ticks_msec() / 1000.0
	_session.players = members.size()
	if _session.state == "joining":
		_session.state = "lobby"

## Says ready once a waiting lobby has two or more players and nobody came or went for GATHER_QUIET.
func _session_tick() -> void:
	var now = Time.get_ticks_msec() / 1000.0
	for w in _waiters.duplicate():
		if Time.get_ticks_msec() > w.until:
			_waiters.erase(w)
			w.then.call(null)
	if _session.get("state") == "lobby" and int(_session.get("players", 0)) >= 2 and !_session.get("ready_sent", false) \
			and now - float(_session.get("changed_at", now)) >= GATHER_QUIET:
		_session.ready_sent = true
		Service.lobby_ready(true)

func _on_match_ready(info:Dictionary) -> void:
	if _session.is_empty() or str(info.get("lobby", {}).get("name", "")) != _session.name:
		return
	var again = _session.state == "match"
	_session.state = "match"
	_session.role = str(info.get("role", ""))
	if !again:
		_session.match_at = Time.get_ticks_msec() / 1000.0
	if _session.role == "host":
		_roster = {1: Vince.username}
		_wait_for("group_members", func(d): return str(d.get("uuid", "")) == _session.group, func(d):
			if d == null:
				return
			_allowed = d.get("members", []).map(func(m): return str(m.get("username", "")))
			for p in multiplayer.get_peers():  # anyone who got in before the list came
				_check_peer(p))
		Service.request_group_members(_session.group)

func _check_peer(id:int) -> bool:
	var name = str(_roster.get(id, Service.member_of(id).get("name", "")))
	if !_allowed.is_empty() and !(name in _allowed):
		push_warning("VINCE: %s isn't in this room's group; disconnecting peer %d" % [name, id])
		var peer = multiplayer.multiplayer_peer
		if peer is ENetMultiplayerPeer:
			peer.disconnect_peer(id)
		return false
	return true

func _on_peer_connected(id:int) -> void:
	if _session.get("state") != "match" or !multiplayer.is_server():
		return
	_roster[id] = str(Service.member_of(id).get("name", ""))
	if !_check_peer(id):
		_roster.erase(id)
		return
	set_roster.rpc(_roster)
	want_rows.rpc_id(id, _session.room, VinceDB.row_keys(_session.room, SYNC_MAX))

func _on_peer_disconnected(id:int) -> void:
	if _roster.erase(id) and multiplayer.is_server():
		set_roster.rpc(_roster)

func _on_connected_to_host() -> void:
	if _session.get("state") == "match":
		request_sync.rpc_id(1, _session.room, VinceDB.row_keys(_session.room, SYNC_MAX))

#### Find People (openseed.js retrieve_users)

## Fills findpeeps with the accounts whose name has search, a moment after the user stops typing.
func retrieve_users(search:String = "") -> void:
	_search_text = search.strip_edges()
	_search_timer.start()

func _search_now() -> void:
	var q = _search_text
	if q.length() < Service.SEARCH_MIN or !online():
		Vince.set_model(&"findpeeps", [])
		return
	if Service.can_search():
		Service.search_users(q)
	else:
		Service.account_find(q)  # an older node: exact names only

static func _person(uuid:String, username:String) -> Dictionary:
	return {"name": username, "theid": uuid, "avatar": "default", "lastseen": "yesterday"}  # as info.php gave them

#### SDK events

func _on_from_peer(_id:int, type:String, data) -> void:
	for w in _waiters.duplicate():
		if w.type == type and w.want.call(data if data != null else {}):
			_waiters.erase(w)
			w.then.call(data)
	match type:
		"lobbies":
			_consider(data.get("lobbies", []) if data is Dictionary else [])
		"match_member":
			if data is Dictionary and _session.get("state") == "match" and multiplayer.is_server():
				_roster[int(data.get("peer", 0))] = str(data.get("name", ""))
		"lobby_left", "lobby_kicked":
			if data is Dictionary and _session.get("state") == "match" and type == "lobby_kicked":
				_session.state = "listing"
		"users_found":
			if data is Dictionary and data.get("query") == _search_text:
				Vince.set_model(&"findpeeps", data.results.map(func(u): return _person(str(u.uuid), str(u.username))))
		"account_find":
			if data is Dictionary and data.get("username") == _search_text:
				Vince.set_model(&"findpeeps", [_person(str(data.uuid), str(data.username))] if data.exists else [])

func _on_network_info(type:String, info) -> void:
	if type == "connection":
		_update_heart()
		if str(info) != "Connected":
			_session = {}  # the lobby went with the link
		return
	if type != "error" or !(info is Dictionary):
		return
	var kind = str(info.get("kind", ""))
	var err = str(info.get("error", ""))
	print("VINCE: %s failed: %s" % [kind, err])  # openseed.js printed the server's answers too
	if kind in ["lobby.join", "lobby.create"] and !_session.is_empty():
		if err in ["Match already started", "Lobby full", "Lobby name taken"]:
			_join(_new_lobby_name(_session.room))
		else:
			_session = {}  # tried again at the next heartbeat
	elif kind.begins_with("group.") or kind == "account.find":
		notice.emit(err)
	elif kind.begins_with("search."):
		Vince.set_model(&"findpeeps", [])
