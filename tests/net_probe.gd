extends Node
## Network probe against a test server: account create, login, search. Run with
##   godot --headless --path . res://tests/net_probe.tscn -- --host=H --port=P --fp=FP --rdns=com.vince.probe
var events := []
func _ready() -> void:
	Service.from_peer.connect(func(_i, t, d): events.append([t, d]))
	Service.auth.connect(func(t, d): events.append(["auth:" + t, d]))
	Service.network_info.connect(func(t, d): if t == "error": events.append(["error", d]))
	var name = "probe" + str(randi() % 100000)
	if !await _until("hello", 20): return _done("no hello")
	print("search feature: ", Service.can_search())
	Service.account_create(name, "probe-password-123")
	print("created: ", await _until("auth:created", 30))
	Service.account_login(name, "probe-password-123")
	print("login: ", await _until("auth:login", 30))
	Service.search_users(name.left(4))
	print("users_found: ", await _until("users_found", 15))
	Service.search_companies("zz")
	print("companies_found: ", await _until("companies_found", 15))
	_done("ok")
func _until(type:String, secs:float):
	var end = Time.get_ticks_msec() + secs * 1000
	while Time.get_ticks_msec() < end:
		for e in events:
			if e[0] == type:
				events.erase(e)
				return e[1] if e[1] != null else true
			if e[0] == "error" or e[0] == "auth:auth_error":
				events.erase(e)
				print("ERR ", e)
		await get_tree().process_frame
	return null
func _done(why:String) -> void:
	print("PROBE ", why)
	get_tree().quit()
