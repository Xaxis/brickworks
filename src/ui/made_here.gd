## What this device has made, kept on it and never on a server (returnnext,
## docs/APP_UX16.md F5: coming back was arriving again): the days a part was
## put down here, for Welcome back's quiet line ("built on 2 days this week",
## StudioStart._made_line), and the first house's state told to the site's
## pages in the same browser, so the home's village row says "Your house is
## no. 4" to the person who built it instead of "Build yours" (web/landing.js
## houseRow).
##
## No streak: nothing here is lost by a day missed, and nothing is said of
## one. A day is the device's own calendar day.
class_name MadeHere
extends RefCounted

## The days kept: two weeks of building days is more than the week's count
## asks, and a bounded list in the settings.
const DAYS_KEPT := 14
## The week the line counts: today and the six days before it.
const WEEK_DAYS := 7
## Where a browser keeps the house's state for the site (web/landing.js
## houseRow): {"built": true, "put": true while its file is here to put in,
## "plot": N once it is in}.
const HOUSE_KEY := "brickworks.house"

## The clock a check moves (unix seconds; -1: the computer's): a probe
## builds on one day, then on the next, and reads the count.
static var now_said: int = -1
## The minute [method built_now] last looked at the day.
static var _asked_minute: int = -1


static func now() -> int:
	return now_said if now_said >= 0 else int(Time.get_unix_time_from_system())


## The calendar day of [param unix] on this device ("2026-12-27"): the
## computer's own time zone, as a person counts their days.
static func day_of(unix: int) -> String:
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0))
	return Time.get_date_string_from_unix_time(unix + bias * 60)


## A part put down here (Main, on Builder.placed): today kept, once a day.
## Asked again no sooner than the next minute: a paste of a whole model puts
## parts down in one go, and a day is not a part's business.
static func built_now() -> void:
	var minute: int = now() / 60
	if minute == _asked_minute:
		return
	_asked_minute = minute
	var today: String = day_of(now())
	var kept: Array = days()
	if kept.has(today):
		return
	kept.append(today)
	kept.sort()
	ShellPrefs.put("built_days", kept.slice(maxi(0, kept.size() - DAYS_KEPT)))


## The days a part was put down here, oldest first.
static func days() -> Array:
	var kept: Variant = ShellPrefs.value("built_days")
	var out: Array = []
	if kept is Array:
		for one: Variant in kept:
			if one is String and (one as String).length() == 10:
				out.append(one)
	return out


## How many of the last seven days (today among them) a part was put down
## here.
static func days_this_week() -> int:
	var today: int = Time.get_unix_time_from_datetime_string(day_of(now()))
	var count: int = 0
	for one: String in days():
		var ago: int = (today - Time.get_unix_time_from_datetime_string(one)) / 86400
		if ago >= 0 and ago < WEEK_DAYS:
			count += 1
	return count


## The first house this device's guide saved, while it is not in the village
## and still here: its path, or "" (Welcome back's offer, /app?village).
static func house_to_put() -> String:
	var path: String = str(ShellPrefs.value("first_house"))
	if path.is_empty() or int(ShellPrefs.value("first_house_village")) > 0 or not FileAccess.file_exists(path):
		return ""
	return path


## What the site is told of the house ([constant HOUSE_KEY]), {} before it is
## built here.
static func house_mark() -> Dictionary:
	if str(ShellPrefs.value("first_build")) != "done":
		return {}
	var mark: Dictionary = {"built": true}
	var plot: int = int(ShellPrefs.value("first_house_village"))
	if plot > 0:
		mark["plot"] = plot
	elif not house_to_put().is_empty():
		mark["put"] = true
	return mark


## The house's state told to the site in this browser (the studio's start,
## the house done, saved and put in the village): nothing on the desktop.
static func tell_page() -> void:
	if not OS.has_feature("web"):
		return
	var mark: Dictionary = house_mark()
	if mark.is_empty():
		JavaScriptBridge.eval("try { localStorage.removeItem(%s); } catch (e) {}" % JSON.stringify(HOUSE_KEY), true)
		return
	JavaScriptBridge.eval("try { localStorage.setItem(%s, %s); } catch (e) {}"
		% [JSON.stringify(HOUSE_KEY), JSON.stringify(JSON.stringify(mark))], true)
