## A long piece of work spread over frames, without being made slow by it.
##
## Work that walks a whole model — putting a design down, staging the copy
## a picture is taken of — is a slice at a time: it runs until its slice is
## spent, then gives the frame back so the page can draw and answer.
##
## A slice is 12 ms where frames come sixty a second, and grows to half a
## frame, up to 50 ms, where frames are slow. In a browser drawing in software a frame is
## more than a second, and giving one back forty times over made putting
## the owner's 4,242-part Falcon Heavy down take most of a minute: Claude's
## call ran out of time before the tab answered it.
##
##   var pace := FramePace.new()
##   for ...:
##       ...
##       if pace.due():
##           await pace.next()
class_name FramePace
extends RefCounted

const LEAST_US := 12000
const MOST_US := 50000
## Out of view, a slice is this long whatever the frames. Nobody is there to
## feel the page pause, and a tab out of view is given a frame only 33 ms
## after the last has run (ClaudeConnector._watch_the_page), so half-frame
## slices left a design going down at about half speed while Claude waited.
const UNWATCHED_US := 200000

## Whether nobody can see the app. Main says so.
static var unwatched: bool = false

## A probe's: every slice this long, usec, where more than 0. Work that
## fits one slice on a fast box gives no frame back, so what can come
## between its frames on a phone (another ask, a dismissal) cannot be made
## to here: Sections' naming of 10179-1's 47 sections took 10 ms of a
## 12 ms slice, and suggestrace never reached it (sectmove3b).
static var slice_us_for_probe: int = 0

## Work beside the person's own, which must drop no frame while they orbit
## or build (Properties' count and steps, Inspector): slices of 4 ms, an
## eighth of a frame where frames are slow. At half a frame from 12 ms,
## Properties' count on 10030 held frames of up to 97 ms.
const LIGHT_US := 4000
const LIGHT_SHARE := 8

var _until: int = 0
## The least a slice is: [constant LEAST_US] unless asked for more.
var _least: int = LEAST_US
## A slice is a frame over this, at the least [member _least].
var _share: int = 2


## [param least_us]: slices of at least this long, for work that draws
## nothing while it goes on (a model being laid, ModelStore._open_into), where
## each frame given back costs as much again as a short slice. [param share]:
## a slice is the frame over it ([constant LIGHT_SHARE] for light work).
func _init(least_us: int = LEAST_US, share: int = 2) -> void:
	_least = least_us
	_share = share
	_until = Time.get_ticks_usec() + _slice(_least, _share)


## Slices of [method light_us] however long the frames are: work the
## person never asked for, done behind what they do (the autosave). Half a
## frame, its slices were 12 to 50 ms, every one a hitch.
static func light() -> FramePace:
	return FramePace.new(LIGHT_US, 0)


## This slice spent [param us] from now (Working.Job.first_slice).
func ends_in(us: int) -> void:
	_until = Time.get_ticks_usec() + us


## Whether this slice is spent.
func due() -> bool:
	return Time.get_ticks_usec() > _until


## Give the frame back, and begin the next slice.
func next() -> void:
	# Work going on, though it may draw nothing until it is done: frames
	# at full rate, not the slower ones of a model standing still.
	IdleDraw.keep_awake()
	await Engine.get_main_loop().process_frame
	_until = Time.get_ticks_usec() + _slice(_least, _share)


## How long a slice of light work is, usec: [constant LIGHT_US] whatever
## the frame's length, for work spread over frames by hand, a slice at each
## of a node's turns, rather than by awaiting [method next]. A share of the
## frame was a long slice on a slow one: an eighth of Orthanc's 220 ms
## frames as it opened was a 27.8 ms slice of GrabDrag's copy (grabtake).
## With nobody watching, the unwatched slice.
static func light_us() -> int:
	return maxi(UNWATCHED_US, LIGHT_US) if unwatched else LIGHT_US


static func _slice(least: int = LEAST_US, share: int = 2) -> int:
	if slice_us_for_probe > 0:
		return slice_us_for_probe
	if unwatched:
		return maxi(UNWATCHED_US, least)
	# No share of the frame: the least, whatever the frame ([method light]).
	if share <= 0:
		return least
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var frame_us: int = int(tree.root.get_process_delta_time() * 1000000.0) \
		if tree != null else 0
	return clampi(frame_us / share, least, maxi(MOST_US, least))
