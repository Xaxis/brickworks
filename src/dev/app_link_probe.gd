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
##      sign-in's way out, nor another site's, nor anything where no handler
##      of the links is registered (DesktopEntry.answers_links); a probe's run
##      records it plain.
##   6. A file handed over as its file:// address (the entry's %u) is its path.
##   7. The menu entry an AppImage or a .tar.xz adds itself with
##      (DesktopEntry): Exec this copy, quoted, its icon and types, and taken
##      out again.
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
	# A Mac's Launch Services hands a link over as the engine's own argument,
	# quotes and all (Godot's application:openURLs:); Linux and Windows give it bare.
	for given: Array in [[["--uri=\"brickworks://brickworks.diy/m/AbCdEfGhIj\""], "brickworks://brickworks.diy/m/AbCdEfGhIj"],
			[["--verbose", "brickworks://brickworks.diy/app"], "brickworks://brickworks.diy/app"],
			[["--uri=\"https://example.com/m/AbCdEfGhIj\""], ""], [["--rendering-driver", "metal"], ""]]:
		var got: String = AppLink.given_in(PackedStringArray(given[0]))
		_check("started with %s: the link %s" % [" ".join(given[0]), got if not got.is_empty() else "none"],
			got == given[1])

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
		_check("%s -> %s" % [pair[0], Outside.marked(pair[0], 1)], Outside.marked(pair[0], 1) == pair[1])
	# ...only where a brickworks: link reaches the app: a browser marked with
	# nothing to answer dead-ended on "Opening in the desktop app..."
	# (desktopwalk, 12-15).
	_check("with no handler of the links, a page stays as it is: %s" % Outside.marked(site + "/gallery", 0),
		Outside.marked(site + "/gallery", 0) == site + "/gallery")
	_check("the handler is the app's entry when xdg-mime names it, and only then",
		DesktopEntry.handler("dev.brickworks.app.desktop\n") and not DesktopEntry.handler("")
			and not DesktopEntry.handler("firefox.desktop") and not DesktopEntry.handler("dev.brickworks.app"))
	Outside.opened.clear()
	Outside.open_link(site + "/gallery")
	_check("a probe's run keeps what it was asked unmarked: %s" % str(Outside.opened),
		Outside.opened == [site + "/gallery"])

	print("\n6. a file handed over as its address")
	_check("file:///home/ada/My%20car.ldr is /home/ada/My car.ldr",
		TabSession.file_of("file:///home/ada/My%20car.ldr") == "/home/ada/My car.ldr")
	_check("file://localhost/tmp/a.mpd is /tmp/a.mpd", TabSession.file_of("file://localhost/tmp/a.mpd") == "/tmp/a.mpd")
	_check("a path is as it is", TabSession.file_of("/tmp/a.ldr") == "/tmp/a.ldr")

	_menu_entry()

	# 8. A link sent in a chat is pasted in (uxaudit14 #3: on Linux an https
	# link opens the browser, and the File menu had no way in).
	print("\n8. File › Open a link…")
	var file_menu: Array = []
	for menu: Array in Commands.MENUS:
		if str(menu[0]) == "File":
			file_menu = menu[1]
	_check("File lists Open a link… under Open: %s" % str(file_menu.slice(0, 5)),
		file_menu.find("open_link") == file_menu.find("open") + 1)
	_check("...on the desktop alone (a browser's tab opens a link in its own address bar)",
		"open_link" in Commands.DESKTOP_ONLY)
	for link: String in ["https://brickworks.diy/m/AbCdEfGhIj", "brickworks://brickworks.diy/m/AbCdEfGhIj",
			" https://www.brickworks.diy/library/10497-1 "]:
		_check("%s is taken" % link.strip_edges(), AppLink.refusal(link).is_empty())
	for text: String in ["https://example.com/m/AbCdEfGhIj", "AbCdEfGhIj", "brickworks.diy/m/AbCdEfGhIj"]:
		var why: String = AppLink.refusal(text)
		_check("%s is refused: \"%s\"" % [text, why], why.contains("brickworks://"))

	print("\n%s" % ("ALL OK" if _failures == 0 else "%d FAILED" % _failures))
	quit(0 if _failures == 0 else 1)


## 7. The AppImage and the .tar.xz add themselves to the menu (DesktopEntry):
## the package's entry, icon and types copied into the person's share folder
## (this run's own here), Exec this copy, quoted as the spec says, then taken
## out again. desktopwalk's AppImage registered nothing and the .tar.xz's
## entry named a program on no PATH (12-15).
func _menu_entry() -> void:
	print("\n7. the menu entry an AppImage or a .tar.xz adds")
	_check("a path with a space is one argument: %s" % DesktopEntry.exec_quoted("/home/ada/My apps/Brickworks.AppImage"),
		DesktopEntry.exec_quoted("/home/ada/My apps/Brickworks.AppImage") == "\"/home/ada/My apps/Brickworks.AppImage\"")
	_check("$, \" and %% are escaped as the Exec key's rules say: %s" % DesktopEntry.exec_quoted("/a/$b\"c%d"),
		DesktopEntry.exec_quoted("/a/$b\"c%d") == "\"/a/\\\\$b\\\\\"c%%d\"")
	_check("the kind of copy: an AppImage, the .deb's, an unpacked .tar.xz",
		DesktopEntry.kind("/tmp/.mount_x/usr/bin/brickworks.x86_64", "/home/ada/Brickworks.AppImage") == "appimage"
		and DesktopEntry.kind("/usr/lib/brickworks/brickworks.x86_64", "") == "deb"
		and DesktopEntry.kind("/home/ada/Brickworks-0.20.0/brickworks.x86_64", "") == "tar.xz")
	var data: String = OS.get_user_data_dir()
	# The .tar.xz's entry runs its launcher beside the program, which hands a
	# second open to the window up (desktopwalk2 L3: it ran the program, a
	# whole engine start each time); the AppImage's the image, the rest the
	# program itself.
	var unpacked: String = data.path_join("My apps/Brickworks-9.9.9-linux-x86_64")
	_put(unpacked.path_join("brickworks.x86_64"), "a program")
	var bare: String = unpacked.path_join("brickworks.x86_64")
	_check("a .tar.xz's copy without its launcher: the program: %s" % DesktopEntry.command(bare, ""),
		DesktopEntry.command(bare, "") == bare)
	_put(unpacked.path_join(DesktopEntry.LAUNCHER), "#!/bin/sh\n")
	_check("a .tar.xz's copy: its launcher beside the program: %s" % DesktopEntry.command(bare, ""),
		DesktopEntry.command(bare, "") == unpacked.path_join(DesktopEntry.LAUNCHER))
	_check("an AppImage: the image; the .deb's: its program",
		DesktopEntry.command(bare, "/home/ada/Brickworks.AppImage") == "/home/ada/Brickworks.AppImage"
		and DesktopEntry.command("/usr/lib/brickworks/brickworks.x86_64", "") == "/usr/lib/brickworks/brickworks.x86_64")
	var share: String = data.path_join("package/share")
	var entry: String = ("[Desktop Entry]\nType=Application\nName=Brickworks\nExec=brickworks %u\n"
		+ "TryExec=brickworks\nIcon=dev.brickworks.app\nMimeType=application/x-ldraw;x-scheme-handler/brickworks;\n")
	_put(share.path_join("applications/dev.brickworks.app.desktop"), entry)
	_put(share.path_join("icons/hicolor/256x256/apps/dev.brickworks.app.png"), "a picture")
	_put(share.path_join("mime/packages/dev.brickworks.app.xml"), "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n"
		+ "<mime-info xmlns=\"http://www.freedesktop.org/standards/shared-mime-info\">\n"
		+ "  <mime-type type=\"application/x-ldraw\"><comment>LDraw model</comment>"
		+ "<glob pattern=\"*.ldr\"/></mime-type>\n</mime-info>\n")
	DesktopEntry.data_home_for_probe = data.path_join("home_share")
	var why: String = DesktopEntry.install(share)
	var added: String = DesktopEntry.installed_entry()
	var home: String = DesktopEntry.data_home_for_probe
	_check("installed (%s): Exec is this copy, no TryExec, the rest the package's" % (why if not why.is_empty() else "done"),
		why.is_empty() and added.contains("Exec=%s %%u\n" % DesktopEntry.exec_quoted(DesktopEntry.command()))
		and not added.contains("TryExec") and added.contains("MimeType=application/x-ldraw;x-scheme-handler/brickworks;")
		and DesktopEntry.installed())
	_check("...with its icon and its types beside it",
		FileAccess.file_exists(home.path_join("icons/hicolor/256x256/apps/dev.brickworks.app.png"))
		and FileAccess.file_exists(home.path_join("mime/packages/dev.brickworks.app.xml")))
	DesktopEntry.remove()
	_check("--remove-desktop takes the entry, its icon and its types out again",
		DesktopEntry.installed_entry().is_empty() and not DesktopEntry.installed()
		and not FileAccess.file_exists(home.path_join("icons/hicolor/256x256/apps/dev.brickworks.app.png"))
		and not FileAccess.file_exists(home.path_join("mime/packages/dev.brickworks.app.xml")))
	_check("a probe's run is never offered it", not DesktopEntry.offer_wanted())
	DesktopEntry.data_home_for_probe = ""


func _put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
