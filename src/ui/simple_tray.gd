## What Simple's tray has grown into: the parts and colours a person took from
## its "more" sheets (SimpleMore), newest first, kept on the device apart
## from any model, so the tray is their own from one model and one visit to
## the next (simplemore, 2026-11-29).
##
## A tray row shows these first and then its own defaults, as many as it has
## room for (SimpleLayer's six parts, twelve colours): a part or a colour
## reached for once is a tap away after, as Minecraft's hotbar keeps what was
## taken from the creative inventory and Procreate's colour history keeps the
## colours used. Nothing here is a setting: there is nothing to arrange, and
## what drops off a row's end is still in its sheet.
##
## Kept as PartShelf keeps Full's recent parts: its own file in the app's
## settings, read again when another tab or window wrote it, never written by
## a probe unless the probe points [member file] somewhere of its own.
class_name SimpleTray
extends RefCounted

static var file: String = "user://simple_tray.cfg"
## How many parts and colours are remembered.
const MOST_PARTS := 30
const MOST_COLOURS := 12

## Whether it is kept on disk at all: not under a probe (any run with
## --script) unless the probe turns it back on.
static var keeps: bool = not OS.get_cmdline_args().has("--script")

static var _parts: PackedStringArray = PackedStringArray()
static var _colours: PackedInt32Array = PackedInt32Array()
static var _read_from: String = ""
static var _read_at: int = 0


## Read again when it is next asked: another tab changed it, or a probe
## points [member file] at another.
static func reread() -> void:
	_read_from = ""


static func _load() -> void:
	if _read_from == file and (not keeps or not FileAccess.file_exists(file)
			or FileAccess.get_modified_time(file) == _read_at):
		return
	_read_from = file
	_read_at = FileAccess.get_modified_time(file) if FileAccess.file_exists(file) else 0
	_parts = PackedStringArray()
	_colours = PackedInt32Array()
	var kept := ConfigFile.new()
	if not keeps or kept.load(file) != OK:
		return
	_parts = PackedStringArray(kept.get_value("tray", "parts", PackedStringArray()))
	_colours = PackedInt32Array(kept.get_value("tray", "colours", PackedInt32Array()))


static func _keep() -> void:
	if not keeps:
		return
	var kept := ConfigFile.new()
	kept.set_value("tray", "parts", _parts)
	kept.set_value("tray", "colours", _colours)
	TabSession.writing(file)
	kept.save(file)
	_read_at = FileAccess.get_modified_time(file)


## [param part] was taken from a sheet: first of the parts from now on.
static func used_part(part: String) -> void:
	if part.is_empty():
		return
	_load()
	var at: int = _parts.find(part)
	if at == 0:
		return
	if at > 0:
		_parts.remove_at(at)
	_parts.insert(0, part)
	if _parts.size() > MOST_PARTS:
		_parts.resize(MOST_PARTS)
	_keep()


## [param code] was taken from the colour sheet: first of the colours.
static func used_colour(code: int) -> void:
	_load()
	var at: int = _colours.find(code)
	if at == 0:
		return
	if at > 0:
		_colours.remove_at(at)
	_colours.insert(0, code)
	if _colours.size() > MOST_COLOURS:
		_colours.resize(MOST_COLOURS)
	_keep()


static func parts() -> PackedStringArray:
	_load()
	return _parts.duplicate()


static func colours() -> PackedInt32Array:
	_load()
	return _colours.duplicate()


## Everything forgotten (a probe's fresh start).
static func clear() -> void:
	_parts = PackedStringArray()
	_colours = PackedInt32Array()
	_read_from = file
	_read_at = 0
	_keep()


## A row of [param room]: [param taken] first, newest first, then
## [param defaults], each once.
static func row(taken: Array, defaults: Array, room: int) -> Array:
	var out: Array = []
	for one: Variant in taken + defaults:
		if out.size() >= room:
			break
		if not out.has(one):
			out.append(one)
	return out
