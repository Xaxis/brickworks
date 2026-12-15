## A sign-in made in another of the desktop app's windows reaches a window
## signed out there, with no restart (Account._look_elsewhere).
##
##   godot --headless --path . --script src/dev/account_elsewhere_probe.gd
##
## The desktop's windows keep the session in one file (Account.where). On the
## web a signed-out tab looks every 1.5 s for a sign-in made in another tab
## (firstminute, 2026-11-23); on the desktop nothing looked, so a window
## signed out stayed so until it was started again (desktopparity, 12-14).
## Here one window's Account, signed out, with this run's own file; then the
## file is written as another window's sign-in writes it (Account._write), at
## a deployment nobody answers at (it is not asked, the session is kept as
## the desktop keeps one offline). Then:
##
##   1. Within 4 s the window is signed in as that account, with no restart.
##   2. A file with no session in it (another window signed out) does not
##      sign a window in.
##   3. The age question answered in one window closes it in the other within
##      3 s, which asks /api/account (a stand-in here) once again and no more
##      (desktopwalk, 12-15: the second window asked it again).
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


func _run() -> void:
	await process_frame
	Account.where = "user://elsewhere_session.json"
	var nowhere: String = "http://127.0.0.1:9"
	_write({"url": nowhere, "key": "publishable"})
	var account := Account.new()
	account.keeps = true
	root.add_child(account)
	await _until(func() -> bool: return account.state == Account.State.SIGNED_OUT, 5.0)
	_check("this window starts signed out (%s)" % Account.State.keys()[account.state],
		account.state == Account.State.SIGNED_OUT)

	print("\n1. another window signs in")
	var began: int = Time.get_ticks_msec()
	_write({"url": nowhere, "key": "publishable", "refresh_token": "refresh-from-the-other-window",
		"email": "pool-12@example.com", "user_id": "00000000-0000-4000-8000-000000000012"})
	await _until(func() -> bool: return account.state == Account.State.SIGNED_IN, 4.0)
	_check("this window is signed in as it, in %d ms, with no restart" % (Time.get_ticks_msec() - began),
		account.state == Account.State.SIGNED_IN and account.email == "pool-12@example.com")

	print("\n2. a file with no session in it")
	var other := Account.new()
	_write({"url": nowhere, "key": "publishable"})
	other.keeps = true
	root.add_child(other)
	await _until(func() -> bool: return other.state == Account.State.SIGNED_OUT, 5.0)
	await create_timer(Account.LOOK_ELSEWHERE_S * 2.0).timeout
	_check("a window whose file holds no session stays signed out (%s)" % Account.State.keys()[other.state],
		other.state == Account.State.SIGNED_OUT)

	await _age_answered_in_another_window(account, nowhere)

	print("\n%s" % ("ALL OK" if _failures == 0 else "%d FAILED" % _failures))
	account.queue_free()
	other.queue_free()
	await process_frame
	quit(0 if _failures == 0 else 1)


## 3. desktopwalk (12-15): window 2 took up window 1's sign-in, asked
## /api/account in the same second as window 1's code, before its answer, and
## put the age question up again. Here [param asking] is window 2, signed in
## with the question up; window 1 answers it (Account.answer_age, to a
## stand-in for /api/account on this machine, never the live site), and
## within 3 s window 2 has asked again and closed it.
func _age_answered_in_another_window(asking: Account, nowhere: String) -> void:
	print("\n3. the age question answered in another window")
	var server := TCPServer.new()
	_check("the stand-in listens on %d" % PORT, server.listen(PORT, "127.0.0.1") == OK)
	OS.set_environment("BRICKWORKS_API", "http://127.0.0.1:%d" % PORT)
	var user: String = "00000000-0000-4000-8000-000000000012"
	_write({"url": nowhere, "key": "publishable", "refresh_token": "refresh-from-the-other-window",
		"email": "pool-12@example.com", "user_id": user})
	asking._access = "access-of-the-window"
	asking._expires_at = Time.get_unix_time_from_system() + 3600.0
	asking.age_ask = true
	_check("window 2 is signed in with the age question up", asking.signed_in() and asking.age_ask
		and asking.user_id == user)
	var answering := Account.new()
	answering.keeps = true
	root.add_child(answering)
	await _until(func() -> bool: return answering.state == Account.State.SIGNED_IN and not answering.renewing, 5.0)
	answering._access = "access-of-the-window"
	answering._expires_at = Time.get_unix_time_from_system() + 3600.0
	answering.age_ask = true
	_answered = true
	# A member, not a local: a lambda keeps a copy of a local.
	_serving = true
	var serve := func() -> void:
		while _serving:
			_serve_one(server)
			await process_frame
	serve.call()
	var why: String = await answering.answer_age(5, 1990)
	_check("window 1 answers it (%s)" % (why if not why.is_empty() else "taken"), why.is_empty()
		and not answering.age_ask)
	var began: int = Time.get_ticks_msec()
	await _until(func() -> bool: return not asking.age_ask, 3.0 + Account.LOOK_ELSEWHERE_S)
	_check("window 2's question closes within 3 s, asked again (%d ms; %d requests: %s)"
		% [Time.get_ticks_msec() - began, _heard.size(), ", ".join(_heard)],
		not asking.age_ask and asking.signed_in() and Time.get_ticks_msec() - began <= 3000 + int(Account.LOOK_ELSEWHERE_S * 1000)
		and _heard.has("GET /api/account"))
	var asked: int = _heard.size()
	await create_timer(Account.LOOK_ELSEWHERE_S * 3.0).timeout
	_check("...and asks no more after (%d requests)" % _heard.size(), _heard.size() == asked)
	_serving = false
	await process_frame
	server.stop()
	answering.queue_free()


const PORT := 16901
var _answered: bool = false
var _serving: bool = false
var _heard: Array[String] = []


## One request answered, if one has come: /api/account says the age is
## answered, as the deployment does once an answer of 13 or over is kept.
## Each connection in a coroutine of its own (the serving loop does not wait).
func _serve_one(server: TCPServer) -> void:
	if not server.is_connection_available():
		return
	var peer: StreamPeerTCP = server.take_connection()
	var got: String = ""
	var since: int = Time.get_ticks_msec()
	# A frame between reads: the app's request is sent by this same loop.
	while Time.get_ticks_msec() - since < 3000 and not got.contains("\r\n\r\n"):
		peer.poll()
		if peer.get_available_bytes() > 0:
			got += peer.get_utf8_string(peer.get_available_bytes())
		else:
			await process_frame
	var line: String = got.get_slice("\r\n", 0)
	_heard.append(line.get_slice(" ", 0) + " " + line.get_slice(" ", 1).get_slice("?", 0)
		+ ("?op=age" if line.contains("op=age") else ""))
	var body: String = JSON.stringify({"signed_in": true, "age": {"ask": not _answered, "over_13": true}})
	var reply: String = ("HTTP/1.1 200 OK\r\ncontent-type: application/json\r\ncontent-length: %d\r\n"
		+ "connection: close\r\n\r\n%s") % [body.to_utf8_buffer().size(), body]
	peer.put_data(reply.to_utf8_buffer())
	peer.disconnect_from_host()


func _until(done: Callable, seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not done.call() and Time.get_ticks_msec() < until:
		await process_frame


static func _write(kept: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(Account.where, FileAccess.WRITE)
	file.store_string(JSON.stringify(kept))
	file.close()
