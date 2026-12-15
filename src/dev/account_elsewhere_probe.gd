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

	print("\n%s" % ("ALL OK" if _failures == 0 else "%d FAILED" % _failures))
	account.queue_free()
	other.queue_free()
	await process_frame
	quit(0 if _failures == 0 else 1)


func _until(done: Callable, seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while not done.call() and Time.get_ticks_msec() < until:
		await process_frame


static func _write(kept: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(Account.where, FileAccess.WRITE)
	file.store_string(JSON.stringify(kept))
	file.close()
