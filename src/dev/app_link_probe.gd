## A brickworks.diy link handed to the desktop app (AppLink): what it opens,
## and what a link can never ask of it.
##
##   godot --headless --path . --script src/dev/app_link_probe.gd
##
## Before desktopparity (12-14) no link reached the installed app: the Linux
## entry knew model files only, and the app read nothing but files and its
## own switches from its command line. The packages register brickworks:
## (tools/release.py desktop_entry) and the app takes the link as a bare
## argument, as the web's page takes its address:
##
##   1. Each way of writing a link (brickworks://brickworks.diy/..., brickworks:///...,
##      brickworks://..., https://brickworks.diy/..., www.) names the same page.
##   2. A model's page opens it in the viewer; its steps, its build; a version,
##      that version; a library set, the set; the studio's address, what it asks.
##   3. A link never asks what the app writes or runs (--out, --model, --mcp,
##      --script, --ask...): those names are dropped; nor a value with a line
##      break in it.
##   4. A page the app has nothing for (a challenge's, the village) is no
##      argument, and opens in the browser; another site's address is no link.
##   5. A page of the site the app opens in the browser says ?app=desktop
##      (Outside.marked), so that browser's studio links open in the app
##      (web/desktop-links.js); never the studio's own address, the API's or a
##      sign-in's way out, nor another site's; a probe's run records it plain.
##   6. A file handed over as its file:// address (the entry's %u) is its path.
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	_run()


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_failures += 1


func _same(link: String, wanted: Array) -> void:
	var got: PackedStringArray = AppLink.arguments_of(link)
	_check("%s -> %s" % [link, " ".join(got)], Array(got) == wanted)


func _run() -> void:
	await process_frame
	print("1. every way of writing a link")
	for link: String in ["brickworks://brickworks.diy/m/AbCdEfGhIj", "brickworks:///m/AbCdEfGhIj",
			"brickworks://m/AbCdEfGhIj", "brickworks:/m/AbCdEfGhIj", "https://brickworks.diy/m/AbCdEfGhIj",
			"https://www.brickworks.diy/m/AbCdEfGhIj#comments", "http://brickworks.diy/m/AbCdEfGhIj"]:
		_check("%s is a link of ours" % link, AppLink.is_link(link))
		_same(link, ["--view=AbCdEfGhIj"])

	print("\n2. what each page opens")
	_same("brickworks://brickworks.diy/m/AbCdEfGhIj/steps", ["--view=AbCdEfGhIj", "--build"])
	_same("brickworks://brickworks.diy/m/AbCdEfGhIj/steps?step=12", ["--view=AbCdEfGhIj", "--build", "--step=12"])
	_same("https://brickworks.diy/m/AbCdEfGhIj/v/3", ["--view=AbCdEfGhIj", "--v=3"])
	_same("brickworks://brickworks.diy/library/set-8808-1", ["--library=set-8808-1"])
	_same("brickworks://brickworks.diy/library/set-8808-1/steps", ["--library=set-8808-1", "--build"])
	_same("brickworks://brickworks.diy/app?copy=AbCdEfGhIj&v=2", ["--copy=AbCdEfGhIj", "--v=2"])
	_same("brickworks://brickworks.diy/app?together=s3cr3t-pass", ["--together=s3cr3t-pass"])
	_same("brickworks://brickworks.diy/app?party=AB12", ["--party=AB12"])
	_same("brickworks://brickworks.diy/app?brief=a%20red%20fire%20truck&parts=60123-1",
		["--brief=a red fire truck", "--parts=60123-1"])
	_same("brickworks://brickworks.diy/app?view=AbCdEfGhIj&build&step=4",
		["--view=AbCdEfGhIj", "--build", "--step=4"])

	print("\n3. what a link can never ask")
	_same("brickworks://brickworks.diy/app?out=/home/x/.bashrc&model=/etc/passwd&mcp=9000&script=x.gd&ask=hi"
		+ "&copy=AbCdEfGhIj", ["--copy=AbCdEfGhIj"])
	_same("brickworks://brickworks.diy/app?brief=one%0Atwo&view=AbCdEfGhIj", ["--view=AbCdEfGhIj"])
	_same("brickworks://brickworks.diy/app?copy=AbCdEfGhIj&copy=ZzZzZzZzZz", ["--copy=AbCdEfGhIj"])
	_same("brickworks://brickworks.diy/m/AbCdEfGhIj/comments/7", [])

	print("\n4. pages the app has nothing for, and other sites")
	for link: String in ["brickworks://brickworks.diy/c/42", "brickworks://brickworks.diy/village?house=7",
			"https://brickworks.diy/gallery"]:
		_same(link, [])
		_check("...%s is still a link of ours (its page opens in the browser)" % link, AppLink.is_link(link))
	for link: String in ["https://evil.example/m/AbCdEfGhIj", "https://brickworks.diy.evil.example/m/AbCdEfGhIj",
			"/home/ada/car.ldr", "--view=AbCdEfGhIj", "brickworksx://m/AbCdEfGhIj"]:
		_check("%s is no link of ours" % link, not AppLink.is_link(link) and AppLink.arguments_of(link).is_empty())
	_check("this run was given no link: no arguments, no page", AppLink.given().is_empty()
		and AppLink.arguments().is_empty() and AppLink.page().is_empty())

	_same("brickworks://brickworks.diy/app", [])
	_same("brickworks://brickworks.diy/app?settings=updates", ["--settings=updates"])

	print("\n5. a page the app opens in the browser says it came from the app")
	var site: String = Deployment.HOSTED
	for pair: Array in [[site + "/gallery", site + "/gallery?app=desktop"],
			[site + "/docs/account#orangecheck", site + "/docs/account?app=desktop#orangecheck"],
			[site + "/village?house=7", site + "/village?house=7&app=desktop"],
			[site + "/app?copy=AbCdEfGhIj", site + "/app?copy=AbCdEfGhIj"],
			[site + "/app", site + "/app"],
			[site + "/auth/google?app=http://127.0.0.1:5000/cb", site + "/auth/google?app=http://127.0.0.1:5000/cb"],
			[site + "/api/account?op=theme", site + "/api/account?op=theme"],
			["https://github.com/Xaxis/brickworks-releases", "https://github.com/Xaxis/brickworks-releases"]]:
		_check("%s -> %s" % [pair[0], Outside.marked(pair[0])], Outside.marked(pair[0]) == pair[1])
	Outside.opened.clear()
	Outside.open_link(site + "/gallery")
	_check("a probe's run keeps what it was asked unmarked: %s" % str(Outside.opened),
		Outside.opened == [site + "/gallery"])

	print("\n6. a file handed over as its address")
	_check("file:///home/ada/My%20car.ldr is /home/ada/My car.ldr",
		TabSession.file_of("file:///home/ada/My%20car.ldr") == "/home/ada/My car.ldr")
	_check("file://localhost/tmp/a.mpd is /tmp/a.mpd", TabSession.file_of("file://localhost/tmp/a.mpd") == "/tmp/a.mpd")
	_check("a path is as it is", TabSession.file_of("/tmp/a.ldr") == "/tmp/a.ldr")

	print("\n%s" % ("ALL OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(0 if _failures == 0 else 1)
