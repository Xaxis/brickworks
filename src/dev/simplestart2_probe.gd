## simplestart2: the example car is untouched by one rule (Main.car_untouched),
## past what simplesave_probe attacks. Headless (a CPU slot), a phone's layout;
## --desktop for a desktop's. The car opened as a first visit's start opens it
## (simplesave_probe._car_fresh), then:
##
##   godot --headless --path . --script src/dev/simplestart2_probe.gd -- --headless-ok
##   tools/probe.sh simplestart2_probe -- --headless-ok [--desktop] [--case=kept,autosave,oldsave,offer,refused]
##
## --case= (all when not said):
##   kept      a light placed, a program typed: Simple keeps the car, nothing
##             asked; a view kept by its Save and taken out again: something
##             came into the car, so Simple keeps it (simplestart3); a light set
##             past the store and taken out: the car as it ships, Simple's own
##             plate.
##   autosave  the autosave on: the car untouched, and with only the camera
##             turned, is never written; renamed, painted, a view kept, it is,
##             under its name.
##   oldsave   an autosave an older build wrote of the car untouched (its
##             bytes exactly the car's) brings nothing back at the start's
##             restore; one of the car painted comes back, the person's.
##   offer     Start in Simple offered (a phone, Full) over the car untouched;
##             not over the car renamed or a saved model of the person's;
##             never on a desktop.
##   refused   an open over the car that is refused before anything goes
##             (not an LDraw file) leaves the car untouched: Simple's plate.
## Exits non-zero when a check fails.
extends "res://src/dev/simplesave_probe.gd"


func _run() -> void:
	if not await _start("kept,autosave,oldsave,offer,refused"):
		return
	for one: String in ["kept", "autosave", "oldsave", "offer", "refused"]:
		if not _cases.has(one):
			continue
		print("\n== %s" % one)
		match one:
			"kept":
				await _case_kept()
			"autosave":
				await _case_autosave()
			"oldsave":
				await _case_oldsave()
			"offer":
				await _case_offer()
			"refused":
				await _case_refused()
	print("\n%s: %s" % [_probe_name(), "all passed" if _failures == 0 else "%d failed" % _failures])
	quit(1 if _failures else 0)


func _probe_name() -> String:
	return "simplestart2_probe"


## The rule as the app asks it; on a build without one, its flag.
func _untouched() -> bool:
	if _main.has_method("car_untouched"):
		return bool(_main.call("car_untouched"))
	return bool(_main.get("_sample_untouched"))


## Simple picked over what is on the baseplate now: "kept", "plate" or
## "changed", and whether it asked.
func _simple_now(had: Array) -> Array:
	_main.call("use_controls", &"simple")
	await _frames(10)
	var ask: ConfirmationDialog = _bar().get("_confirm_new")
	var asked: bool = ask.visible
	var now: Array = _parts_now()
	var outcome: String = "kept" if now == had else ("plate" if now.is_empty() else "changed (%d)" % now.size())
	ask.hide()
	await _frames(4)
	await _to_full()
	return [outcome, asked]


# -- kept ------------------------------------------------------------------------------


func _case_kept() -> void:
	for touch: String in ["a light placed", "a program typed", "a view kept, then taken out",
			"a light placed, then taken out"]:
		await _car_fresh()
		var had: Array = _parts_now()
		match touch:
			"a light placed", "a light placed, then taken out":
				_world.scene_lights = [SceneLights.made("point", AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80)))]
				if touch.ends_with("taken out"):
					await _frames(2)
					_world.scene_lights = []
			"a program typed":
				_world.program = "from pybricks.pupdevices import Motor\n"
			"a view kept, then taken out":
				var views: SavedViews = _shell().saved_views()
				views.save_now("From the front")
				await _frames(2)
				_world.saved_views = []
		await _frames(4)
		var flag: bool = _untouched()
		var got: Array = await _simple_now(had)
		_note2("%s: untouched %s -> %s, asked %s" % [touch, str(flag), got[0], str(got[1])])
		if touch == "a view kept, then taken out":
			# Kept through the view's own Save, which marks the model: something
			# came into the car, so it is the person's from then on, as a part
			# moved and moved back is (simplestart3). Nothing is in it now, so
			# keeping it loses nothing either.
			_check("car, %s: something came into it, so the person's: kept, nothing asked (%s, asked %s)"
				% [touch, got[0], str(got[1])], got[0] == "kept" and not got[1])
		elif touch.ends_with("taken out"):
			_check("car, %s: nothing of it kept, so the car as it ships: Simple's own plate, nothing asked (%s, asked %s)"
				% [touch, got[0], str(got[1])], got[0] == "plate" and not got[1])
		else:
			_check("car, %s: kept, nothing asked (%s, asked %s)" % [touch, got[0], str(got[1])],
				got[0] == "kept" and not got[1])
	await _to_full()


# -- autosave --------------------------------------------------------------------------


func _autosave_bytes() -> PackedByteArray:
	var path: String = ModelStore.autosave()
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()


func _case_autosave() -> void:
	var car_bytes: PackedByteArray = FileAccess.get_file_as_bytes(CAR)
	for touch: String in ["none", "camera", "renamed", "painted", "a view kept"]:
		_store.keeps = false
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ModelStore.autosave()))
		await _car_fresh()
		_store.keeps = true
		match touch:
			"camera":
				(_camera as CadCamera).turn_by_drag(Vector2(120.0, 40.0))
			"renamed":
				var name_edit: LineEdit = _bar().get("_name")
				name_edit.text = "My red car"
				name_edit.text_changed.emit("My red car")
			"painted":
				_builder.paint_brick(int(_plain_ids()[3]), 14)
			"a view kept":
				_shell().saved_views().save_now("From the front")
		await _autosave_wait()
		var kept: PackedByteArray = _autosave_bytes()
		var said: String = _autosave_says()
		_note2("%s: untouched %s, %s, the car's bytes %s" % [touch, str(_untouched()), said,
			str(kept == car_bytes)])
		if touch in ["none", "camera"]:
			_check("car, %s, autosave on: never written (%s)" % [touch, said], kept.is_empty())
		else:
			# The car's own first line stays; the name typed is the file's
			# title line (0 !BRICKWORKS TITLE), as every save writes it.
			var text: String = kept.get_string_from_utf8()
			_check("car, %s, autosave on: written, the person's now (%s)" % [touch, said],
				not kept.is_empty() and kept != car_bytes
				and (touch != "renamed" or text.contains("TITLE My red car")))
		_store.keeps = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ModelStore.autosave()))
	await _to_full()


# -- oldsave ---------------------------------------------------------------------------


## The working model written as builds before simplestart2 wrote the car's
## autosave (ModelStore.tick: _write(autosave(), title)), the car on the
## baseplate as it is now.
func _write_as_older_build() -> void:
	_store.call("_write", ModelStore.autosave(), _store.title)


func _case_oldsave() -> void:
	var car_bytes: PackedByteArray = FileAccess.get_file_as_bytes(CAR)
	for arm: String in ["untouched", "painted"]:
		await _car_fresh()
		if arm == "painted":
			_builder.paint_brick(int(_plain_ids()[3]), 14)
			await _frames(2)
		_write_as_older_build()
		var kept: PackedByteArray = _autosave_bytes()
		_note2("%s car written as an older build wrote it: %d bytes, the car's bytes %s"
			% [arm, kept.size(), str(kept == car_bytes)])
		# The start's restore (Main._ready), the world cleared first as a start's is.
		_store.keeps = false
		_main.call("clear_model")
		await _frames(3)
		_main.set("_sample_untouched", false)
		var placed: int = await _store.restore_fetched()
		for _n: int in 600:
			await process_frame
			if not _store.laying and _store.awaited.is_empty():
				break
		await _frames(10)
		_note2("%s: the start's restore placed %d, \"%s\", unsaved %s" % [arm, placed, _store.title,
			str(_store.has_unsaved_work())])
		if arm == "untouched":
			_check("an older build's autosave of the car untouched (%s): nothing brought back (%d placed), so the start goes on as a first visit's"
				% ["the car's bytes" if kept == car_bytes else "not the car's bytes", placed],
				kept == car_bytes and placed == 0)
		else:
			_check("an older build's autosave of the car painted: back, the person's (%d placed, unsaved %s)"
				% [placed, str(_store.has_unsaved_work())], placed > 0 and _store.has_unsaved_work())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ModelStore.autosave()))
	_main.call("clear_model")
	await _to_full()


# -- offer -----------------------------------------------------------------------------


func _offered() -> bool:
	return _main.has_method("_offer_simple") and bool(_main.call("_offer_simple"))


func _case_offer() -> void:
	_empty_saves()
	await _car_fresh()
	var over_car: bool = _offered()
	var name_edit: LineEdit = _bar().get("_name")
	name_edit.text = "My red car"
	name_edit.text_changed.emit("My red car")
	await _frames(2)
	var over_renamed: bool = _offered()
	var path: String = ModelStore.SAVE_DIR + "Mine.ldr"
	_write(path, FileAccess.get_file_as_string(SS_HOUSE))
	await _open(path)
	var over_saved: bool = _offered()
	_note2("Start in Simple offered: over the car %s, over the car renamed %s, over a saved model %s (%s)"
		% [str(over_car), str(over_renamed), str(over_saved), "desktop" if _desktop else "phone"])
	if _desktop:
		_check("a desktop: Start in Simple never offered (its header has Simple)",
			not over_car and not over_renamed and not over_saved)
	else:
		_check("a phone in Full: Start in Simple offered over the car untouched (%s)" % str(over_car), over_car)
		_check("not over the car renamed (%s), nor over a saved model of the person's (%s)"
			% [str(over_renamed), str(over_saved)], not over_renamed and not over_saved)
	_empty_saves()
	await _to_full()


# -- refused ---------------------------------------------------------------------------


func _case_refused() -> void:
	await _car_fresh()
	var had: Array = _parts_now()
	var got: Dictionary = await _bar().open_text_with_progress("this is not a model\n", "Not one")
	await _frames(4)
	var flag: bool = _untouched()
	var after: Array = _parts_now()
	_note2("an open refused over the car (\"%s\"): the car %s, untouched %s" % [str(got.get("error", "")),
		"as it was" if after == had else "changed", str(flag)])
	_check("an open refused before anything goes leaves the car as it was, untouched (%s)" % str(flag),
		after == had and flag)
	var simple: Array = await _simple_now(had)
	_check("then Simple: its own plate, nothing asked (%s, asked %s)" % [simple[0], str(simple[1])],
		simple[0] == "plate" and not simple[1])
	await _to_full()
