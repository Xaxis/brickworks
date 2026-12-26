## A part grabbed in the view with the Select tool and moved about its joint
## as the real thing moves (Grab), with the structure answering as it goes.
##
## Press on a part and drag: if it hangs on a joint (a hinge, a clip, a
## turntable, a pin or an axle in a round hole, a ball, a round stud), its
## whole rigid body and everything beyond it turn, slide or swivel there, the
## gears it drives turn with it, and it stops where it meets the model. A part
## held rigidly to the anchor is carried as before (EditVerbs.drag_start).
##
## While it moves the model is drawn where the drag puts it
## (BrickWorld.set_drawn) and nothing else changes: the model, the lattice,
## the history and the revision stay as they were until the button comes up.
## Each frame it is weighed (Balance.weigh_pose, against the graph read once
## when it was grabbed): the support polygon and the centre of mass on the
## floor, the stud joints past half their working load tinted amber to red,
## the model leaning a few degrees over the edge it would tip over, and a line
## in the status bar. Let go, a joint without friction swings down under its
## own weight (Grab.settle), the pose is one step to undo, and what happens is
## said: "stands", "tips over to the left", a joint's studs carrying about
## 3x their working load.
class_name GrabDrag
extends Node

## A reading on a worker taken in for the model as it stands: Main reads
## Simulate's mechanism ahead on it for a model with a gear train (simopen).
signal joints_read

## A model that would tip leans this far over the edge while it is dragged,
## degrees: enough to see, not a fall.
const LEAN := 4.0
## Weighed at most this often while dragging, ms: a big model's weighing is
## a few milliseconds and the frame comes first.
const WEIGH_EVERY_MS := 50
## Whether the balance is drawn as a drag weighs it: the support and the
## weight on the floor, the loaded joints tinted, the lean. A shared model's
## viewer plays without them: a visitor came to move the model, and the
## builder's marks covered it (the weighing still decides a fall).
var show_marks: bool = true
## A model standing on the baseplate's studs does not fall: they hold it, and
## on a baseplate the plate is the floor. Off by default; a probe may set it.
var topple_on_baseplate: bool = false
## The room test's share of a frame, ms: past it a big section is moved on
## trust and checked when the pointer pauses or lets go (Grab.verify_step).
const FRAME_BUDGET_MS := 10.0
## A loop's room test may run this long in a frame, ms.
const LOOP_BUDGET_MS := 24.0
## A loop's way may be checked this long in a frame of a pause, ms
## (Grab.pause_budget_ms), the rest in the frames after: a pause asks the
## loop's own joints' parts too (Grab 15), and at the loop's 24 ms it took
## 35 to 42 ms of a frame on a phone at a quarter speed (8808-1's steering,
## play_flow); the part or pair begun last may take as long again.
const PAUSE_BUDGET_MS := 4.0
## A small section's way may be tested this long in a frame, ms (Grab.walk_budget_ms).
const WALK_BUDGET_MS := 2.0
## More parts than this moving is a big section.
const BIG_SECTION := 40
## A pause this long, ms, is when a turn moved on trust is checked.
const PAUSE_MS := 120

## The model dragged in; a tab shown rebinds it (DocRebind). Each one's
## [signal BrickWorld.clearing] drops what was let go of it first
## ([method _world_clearing]).
var world: BrickWorld:
	set(value):
		if world != null and world.clearing.is_connected(_world_clearing):
			world.clearing.disconnect(_world_clearing)
		world = value
		if world != null and not world.clearing.is_connected(_world_clearing):
			world.clearing.connect(_world_clearing)
var builder: Builder
## The part library: on a worker reading it (a session's move, a section let
## go, a motion paced), the version that work reads (PartLibrary.here).
var library: PartLibrary:
	get:
		return PartLibrary.here(_part_library)
	set(value):
		_part_library = value
var _part_library: PartLibrary
var camera: CadCamera
## The view the press was in (CadCamera.MAIN, or SECOND beside it: View,
## Split): the drag is that view's wherever the pointer goes.
var _view: int = CadCamera.MAIN
## The model's sub-assemblies: a copy posed is made its own first.
var assemblies: Assemblies
var scenery: Dictionary = {}
var say: Callable = func(_words: String) -> void: pass
## Called once the pose is kept: the model changed.
var edited: Callable = func() -> void: pass

var grab: Grab = null
## The end of a chain taken hold of (held still before the drag).
var chain: GrabChain = null
var report: Balance.Report = null
## What the last drag said when let go, and its report: for a probe.
var last_words: String = ""
var last_report: Balance.Report = null
## Frame costs of the last drag, ms: the worst and the mean of follow + draw
## + weigh, and how many frames.
var worst_ms: float = 0.0
var mean_ms: float = 0.0
var frames: int = 0
## The last motion's cost, ms: for a probe sampling frame by frame.
var last_motion_ms: float = 0.0
## The worst of each part of it: following the pointer (the room tests),
## and weighing.
var worst_follow_ms: float = 0.0
## What the worst following frame spent its time on.
var worst_follow_said: String = ""
var worst_weigh_ms: float = 0.0
var worst_settle_ms: float = 0.0
## Of those: checking where it stops, and working out its cells.
var worst_verify_ms: float = 0.0
var worst_lay_ms: float = 0.0
## The worst frame of checking the way while the pointer rests, held: a
## big section's, or a loop's, whose joints' own parts are asked then
## (Grab._meeting_pairs).
var worst_pause_ms: float = 0.0
## The hoses the last grab bent (Grab.flex), and the most laying them again
## took in one of its frames, ms.
var hoses: int = 0
var hose_worst_ms: float = 0.0
## Each hose's bend read ahead with the bodies (FlexFollow.fit_all).
var _hose_fits: Dictionary = {}
## Bodies read once per revision, kept between drags.
var _bodies: Bodies = null
## Grabs taken while this is set ([method held_of]) take a locked joint as
## if unlocked (Grab.locks_off): Motions' list of joints sets it while it
## asks which joints there are, so a locked one keeps its row. Main thread.
var locks_off: bool = false
var _judge: Balance = null
var _judge_revision: int = -1
var _mark: BalanceMark = null
var _weighed_at: int = 0
var _said: String = ""
var _total_ms: float = 0.0
var _leaning: bool = false
var _moved_at: int = 0
## A big section let go, its cells worked out a share a frame, then kept.
var _laying: Grab = null
var _lay_keys: Array = []
var _laid: Dictionary = {}
var _lay_task: int = -1
## The frame that kept the last big section, ms.
var keep_ms: float = 0.0
## What that frame spent, ms: making copies its own, the commit, what an
## edit sets going (main's _on_model_edited).
var keep_took: Dictionary = {}
## A grab let go while its turn was still being checked: kept once it is.
var _settling: Grab = null
## A grab let go swinging on a free joint (Grab.swing): drawn a frame at a
## time and kept when it comes to rest, or when a press catches it.
var _swinging: Grab = null
var _swing_began: int = 0
## The clock at the swing's last frame, usec: a frame steps the time since,
## not the engine's delta, which counts the frame before the release too.
var _swing_tick: int = 0
## Simulated time the clock is owed (whole 1 ms steps run over by a part of
## one, or a frame's budget ran out first), s.
var _swing_owed: float = 0.0
## The model's revision when the swing began: an edit while it swings (an
## undo, a session's call) puts it back rather than keep it over the edit.
var _swing_revision: int = -1
## The swing's own share of a frame, ms, at most: past it the swing goes
## slower than the clock rather than hold the frame.
const SWING_BUDGET_MS := 8.0
## A frame's simulated time at most, s: a hitch does not leap far, and a
## browser drawing in software (a frame each 0.5 to 0.7 s on a loaded box)
## shows the swing in steps rather than fifteen times slower than it is. The
## steps are still 1 ms; SWING_BUDGET_MS bounds the work.
const SWING_MOST_FRAME_S := 0.25
## The last swing's frames: how many, the worst and mean of its own work
## (stepping, room tests, drawing), ms; and how long it took on the clock.
var swing_frames: int = 0
var swing_worst_ms: float = 0.0
var swing_mean_ms: float = 0.0
var swing_clock_s: float = 0.0
var _swing_total_ms: float = 0.0
## The last swing, kept for a probe.
var last_swing: Swing = null
## How fast the pointer was turning the last grab as it let go, rad/s about
## its joint's line (Grab.fling_rate): the swing starts at it.
var held_fling: float = 0.0
## When the swing's line was last said, ms.
var _swing_told_at: int = 0
## The last frame that saw a grab held, usec: how long the pointer stood
## still before letting go is what the frames saw (Grab.fling_rate).
var _held_seen_usec: int = 0


## A drag began on [param brick_id] at [param screen]. True when the drag
## is this tool's (it turns the part on its joint, or says why it cannot);
## false when the part should be carried as before.
func press(brick_id: int, screen: Vector2, selection: Dictionary = {}, chained: bool = false) -> bool:
	if world == null or camera == null:
		return false
	# Not while a session's move is worked out on a worker (for_session):
	# what the press takes hold of is about to move, and the worker reads it.
	# Said, as a press before the joints are read is: unsaid, a press there
	# did nothing at all (jobs70). Nor while a link's motion is worked out on
	# one (hold_still).
	if _session_moving or _held_still:
		say.call(READING_WORDS)
		last_words = "busy"
		return true
	_held_seen_usec = Time.get_ticks_usec()
	_view = camera.view_at(screen)
	var origin: Vector3 = camera.ray_origin(screen, _view)
	var direction: Vector3 = camera.ray_normal(screen, _view)
	var hit: BrickLattice.Hit = builder.lattice.raycast(origin, direction)
	var at: Vector3 = origin + direction.normalized() * hit.distance if hit.is_valid() \
		else world.get_brick(brick_id).transform.origin
	# Held still before the drag: the end of a chain, every joint back to the
	# anchor following it.
	if chained and selection.size() <= 1:
		if not is_ready():
			if world.brick_count() >= WAITED_BELOW and not OS.has_feature("nothreads"):
				read_soon()
				say.call(READING_WORDS)
				return true
			_ready_now()
		var links := GrabChain.new()
		links.world = world
		links.builder = builder
		links.library = library
		links.bodies = _bodies
		if links.begin(brick_id, at) == "moves":
			chain = links
			grab = null
			frames = 0
			_said = ""
			# What is held, never how to drag it: the gesture is the one
			# being made (step 6 of docs/APP_DESIGN_SYSTEM.md).
			_tell("%s%s" % [_capital(links.said),
				"" if links.locked_why.is_empty() else "; left as it is: " + links.locked_why])
			return true
	grab = Grab.new()
	grab.world = world
	grab.builder = builder
	grab.library = library
	if not is_ready():
		# The joints are read on a worker; a press on a big model before
		# they are says so rather than hold the window for seconds, and one
		# on a smaller model waits for the rest of the reading (_ready_now).
		if world.brick_count() >= WAITED_BELOW and not OS.has_feature("nothreads"):
			grab = null
			read_soon()
			say.call(READING_WORDS)
			last_words = "reading"
			return true
		_ready_now()
	grab.bodies = _bodies
	grab.hose_fits = _hose_fits
	grab.shared_mechanism = _mechanism
	var state: String = grab.begin(brick_id, at, selection)
	# A section this big is tested within a frame's share, and checked fully
	# on pauses and at the release; a smaller one is bisected at once. A loop
	# is tested whole each frame but bisected where it stops a round at a
	# time, on pauses: each round solves the loop and works out its turned
	# parts' covers afresh (a steering's two wheels, 11 ms each).
	grab.budget_ms = FRAME_BUDGET_MS if grab.moving.size() > BIG_SECTION \
		else (LOOP_BUDGET_MS if grab.linkage != null else INF)
	# A small section's way, tested a step at a time (G13), within a share of
	# the frame: a turntable's and a ball joint's worst frames were 5.6 and 8.3
	# ms without one.
	grab.walk_budget_ms = WALK_BUDGET_MS if grab.budget_ms == INF else INF
	grab.pause_budget_ms = PAUSE_BUDGET_MS if grab.linkage != null and grab.budget_ms < INF else INF
	if state == "rigid":
		# Carried as a part, as before; but a part with a joint its body
		# holds still (a steering column held to its deck) says what holds
		# it, so the person can take that off.
		if not grab.held_by.is_empty():
			last_words = "%s: carried as a part instead" % _capital(grab.held_by)
			say.call(last_words)
		grab = null
		return false
	if state != "moves":
		say.call(grab.why)
		last_words = grab.why
		return true
	worst_ms = 0.0
	worst_settle_ms = 0.0
	worst_verify_ms = 0.0
	worst_pause_ms = 0.0
	worst_lay_ms = 0.0
	worst_follow_ms = 0.0
	worst_weigh_ms = 0.0
	hoses = grab.flex.items.size() if grab.flex != null else 0
	hose_worst_ms = 0.0
	_total_ms = 0.0
	frames = 0
	_said = ""
	grab.follow(origin, direction, screen, camera)
	_tell(_capital(grab.said))
	return true


func is_grabbing() -> bool:
	return grab != null or chain != null


# -- for a shared model's viewer (main.gd's play) ------------------------------

## Whether the last press took hold of something that moves: a part on its
## joint, or a chain's end. A press can also only say why nothing moves.
func is_moving() -> bool:
	return chain != null or (grab != null and grab.state == "moves")


## A press that took hold of nothing that moves let be, its words said: the
## viewer turns the view with the drag instead.
func let_be() -> void:
	if grab != null and grab.state != "moves":
		grab = null


## The joints read for the model as it stands, and its gear trains: null
## until [method is_ready].
func read_bodies() -> Bodies:
	return _bodies if is_ready() else null


func read_mechanism() -> Mechanism:
	return _mechanism if is_ready() else null


## The joints read now, on this thread, if they are not read for the model
## as it stands (a publish asks what moves: SharePanel.moves_of).
func read_now() -> void:
	if not is_ready():
		_ready_now()


## Whether anything in the model hangs on a joint, a hose apart.
func anything_moves() -> bool:
	if not is_ready():
		return false
	for body: Variant in _bodies.parent_link:
		if not _bodies.flexible.has(body):
			return true
	return false


## The balance marks and the lean taken away: the model put back as it was
## (the viewer's Reset).
func clear_marks() -> void:
	_unlean()
	_clear_marks()


## How far past a one-stud part's outline on the screen the pointer may go
## while it swivels there, px.
const PULL_OFF_SLOP := 4.0
## A section this narrow across, LDU, both ways, is a one-stud part: a 1 x 1
## tile, plate, round or brick, or a stack of them.
const ONE_STUD_ACROSS := BrickLattice.STUD * 1.25


## Whether the drag under way has left the part it took hold of on one stud:
## the part's id, pulled off, or 0. A 1 x 1 tile, plate or round swivels on
## its stud only while the pointer stays over it; dragged away from itself,
## as a hand pulls a 1 x 1 off, it is let be here, put back as it stood and
## unsaid, for Main to carry (EditVerbs.drag_start), as Studio moves a part.
## A 1 x 1 tile dragged three studs turned -9° where it stood (uxaudit14 #2).
## A section wider than a stud keeps swivelling wherever the pointer goes:
## a boom on a round brick is turned by its far end.
func pulls_off(screen: Vector2) -> int:
	if grab == null or grab.state != "moves" or grab.link == null or grab.link.kind != "stud" \
			or grab.linkage != null:
		return 0
	var outline: Variant = _one_stud_outline(grab)
	if outline == null or (outline as Rect2).grow(PULL_OFF_SLOP).has_point(screen):
		return 0
	var part: int = grab.part
	grab = null
	world.set_drawn({})
	_unlean()
	_clear_marks()
	_said = ""
	return part


## Where [param held]'s parts stood when taken, as a rectangle on the screen,
## when they are a one-stud part ([constant ONE_STUD_ACROSS]); else null.
func _one_stud_outline(held: Grab) -> Variant:
	var box := AABB()
	var first: bool = true
	for key: Variant in held.moving:
		var brick: BrickWorld.Brick = world.get_brick(int(key))
		var part: Lbm.PartMesh = library.mesh_for(brick.part_id) if brick != null else null
		if part == null:
			continue
		var here: AABB = (brick.transform * part.bounds).abs()
		box = here if first else box.merge(here)
		first = false
	if first or box.size.x > ONE_STUD_ACROSS or box.size.z > ONE_STUD_ACROSS:
		return null
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for n: int in 8:
		var corner: Vector3 = box.position + Vector3(box.size.x if n & 1 else 0.0,
			box.size.y if n & 2 else 0.0, box.size.z if n & 4 else 0.0)
		if camera.behind(corner, _view):
			return null
		var at: Vector2 = camera.screen_of(corner, _view)
		lo = Vector2(minf(lo.x, at.x), minf(lo.y, at.y))
		hi = Vector2(maxf(hi.x, at.x), maxf(hi.y, at.y))
	return Rect2(lo, hi - lo)


## The pointer moved to [param screen] while the button is down.
func motion(screen: Vector2) -> void:
	if chain != null:
		_chain_motion(screen)
		return
	if grab == null or grab.state != "moves":
		return
	var started: int = Time.get_ticks_usec()
	grab.follow(camera.ray_origin(screen, _view), camera.ray_normal(screen, _view),
		camera.on_eye(screen, _view), camera.eye_of(_view))
	var following: float = float(Time.get_ticks_usec() - started) / 1000.0
	if following > worst_follow_ms:
		worst_follow_said = "solving %.1f ms, %d room tests %.1f ms" % [grab.frame_solve_ms,
			grab.frame_tests, grab.frame_test_ms]
		if not grab.frame_slowest_said.is_empty():
			worst_follow_said += ", the slowest part %s" % grab.frame_slowest_said
	worst_follow_ms = maxf(worst_follow_ms, following)
	world.set_drawn(grab.drawn())
	if grab.flex != null:
		hoses = grab.flex.items.size()
		hose_worst_ms = maxf(hose_worst_ms, grab.flex.lay_ms)
	var now: int = Time.get_ticks_msec()
	# Weighed live for the marks and the line's balance; a viewer that shows
	# neither weighs it once, as it is let go (_keep).
	if show_marks and _judge != null and now - _weighed_at >= WEIGH_EVERY_MS:
		_weighed_at = now
		var weighing: int = Time.get_ticks_usec()
		report = _judge.weigh_pose(grab.placed)
		_show(report, true)
		worst_weigh_ms = maxf(worst_weigh_ms, float(Time.get_ticks_usec() - weighing) / 1000.0)
	_moved_at = Time.get_ticks_msec()
	# The line is said ten times a second, not every frame: each new text is
	# laid out afresh and sets a timer of its own to clear it. Said at once
	# when it stops or goes again.
	if now - _told_at < TELL_EVERY_MS and grab.stopped == _told_stopped:
		_count_frame(started)
		return
	_told_at = now
	_told_stopped = grab.stopped
	var line: String = "%s, %s" % [_capital(grab.said), grab.position_words()]
	if grab.unchecked and grab.linkage != null and grab.stopped:
		line += " — stopped: it meets the model (found to a tenth of a degree when you pause)"
	elif grab.unchecked and grab.linkage == null and grab.budget_ms < INF:
		line += " — too big to test every frame: checked when you pause"
	elif grab.loop_short:
		line += " — stopped: its loop closes no further that way"
	elif grab.stopped and not grab.stretch_words.is_empty():
		line += " — stopped: %s holds it" % grab.stretch_words
	elif grab.stopped:
		line += " — stopped: it meets the model"
	if grab.mode == "turn" and not grab.mesh_words.is_empty():
		line += " — " + grab.mesh_words
	if report != null and not report.empty:
		line += " · " + _standing_words(report, true)
	_tell(line)
	_count_frame(started)


## The status line during a drag, said at most this often, ms.
const TELL_EVERY_MS := 100
var _told_at: int = 0
var _told_stopped: bool = false


## A drag frame's cost, from [param started] (usec), into the counts.
func _count_frame(started: int) -> void:
	var spent: float = float(Time.get_ticks_usec() - started) / 1000.0
	frames += 1
	_total_ms += spent
	worst_ms = maxf(worst_ms, spent)
	mean_ms = _total_ms / float(frames)
	last_motion_ms = spent


## The end of a chain drawn to the pointer: the point under it in the plane
## through where the end is, facing the eye.
func _chain_motion(screen: Vector2) -> void:
	var started: int = Time.get_ticks_usec()
	var origin: Vector3 = camera.ray_origin(screen, _view)
	var direction: Vector3 = camera.ray_normal(screen, _view).normalized()
	var short: float = chain.reach_ray(origin, direction)
	world.set_drawn(chain.placed)
	_tell("%s%s" % [_capital(chain.said), "" if short < 2.0
		else " — as far as its joints reach, %s studs short" % Balance.studs(short / BrickLattice.STUD)])
	var spent: float = float(Time.get_ticks_usec() - started) / 1000.0
	frames += 1
	worst_ms = maxf(worst_ms, spent)


## The button came up: settle what swings, keep the pose as one step, and
## say what the structure does now. Its own work timed (let_go_ms).
func release() -> String:
	var began: int = Time.get_ticks_usec()
	var said: String = _let_go()
	let_go_ms = float(Time.get_ticks_usec() - began) / 1000.0
	return said


## The app's own work when the button last came up, ms: the swing set going
## and the topple check, or the pose kept at once (release). And when the last
## swing came to rest, ms: its words, the step kept, the model weighed as it
## now stands, what an edit sets going (_end_swing). The swing's frames are
## gated each on their own (swing_worst_ms); these two were gated by nothing,
## and a browser check reads them (grab_flow).
var let_go_ms: float = 0.0
var kept_ms: float = 0.0


func _let_go() -> String:
	if chain != null:
		var held: GrabChain = chain
		chain = null
		world.set_drawn({})
		var depth: int = builder.history_depth()
		var words: String = held.finish()
		builder.fold_since(depth)
		edited.call()
		last_words = words
		_said = ""
		say.call(words)
		return words
	if grab == null:
		return ""
	var held: Grab = grab
	grab = null
	if held.state != "moves":
		return held.why
	# A first move still waiting for the next to say turn or slide moves as
	# it asked: never left where it was taken (Grab._gone_round).
	if held.decide_now():
		world.set_drawn(held.drawn())
	# Let go while the pointer was turning it: it carries on at that rate.
	# Still is what a frame saw: the last frame that found it held, not the
	# clock at the release, which a slow frame between the last move and
	# the button coming up (a browser drawing in software) made a stop.
	held_fling = held.fling_rate(_held_seen_usec)
	held.let_go_at = held.angle if held.mode != "slide" else held.shift
	if held.unchecked:
		# Checked from here, then kept: on a worker where there are threads,
		# else a frame at a time (_process).
		_settling = held
		say.call("%s — checking where it stops…" % _capital(held.said))
		if not OS.has_feature("nothreads"):
			_verify_off_thread(held)
		return "checking"
	return _keep(held)


## A big section let go: where it stops checked, and its swing under its own
## weight found, on a worker, the window drawing it where it was let go
## meanwhile. A frame at a time, one part's turned cover was one test and
## the worst frame 160 ms. The lattice is only read; nothing edits the model
## while a grab is being kept (is_settling).
func _verify_off_thread(held: Grab) -> void:
	world.set_drawn(held.drawn().duplicate())
	held.budget_ms = INF
	held.pause_budget_ms = INF
	# Where the sections out go back to, as now, for the worker's room tests
	# (BrickLattice.kept_met): off the window's thread they found none until
	# sectgap2 (sectrev4 F4).
	builder.lattice.keep_for_worker()
	# What the grab reads of the library there is a version of it, bound to
	# the worker's thread (PartLibrary.here): a part made meanwhile waits for
	# nothing.
	var work: Callable = PartLibrary.bind(library.begin_reading(), func() -> Variant:
		while not held.verify_step():
			pass
		if not held.settled:
			held.settled = true
			held.swung = held.settle()
			while not held.verify_step():
				pass
		return null)
	_verify_task = WorkerTasks.add(func() -> void: work.call(), false, "check a section let go")
	library.reading_in(_verify_task)


var _verify_task: int = -1


## [method _verify_off_thread]'s task waited for and let go, and its version
## of the library with it.
func _collect_verify() -> void:
	WorkerTasks.collect(_verify_task)
	library.end_reading(_verify_task)
	_verify_task = -1


## Whether [param held], let go, falls before anything in it swings: the
## model is past its edge as it was let go, and the grabbed joint holds. It
## begins to fall at once; what hangs on a free joint inside it is held
## while it falls, a fifth of a second or so, and swings as it lands (_land):
## the two together are not worked out. A grabbed joint that is free swings
## first, as before: it drops at once, and may bring the weight back.
func _falls_first(held: Grab) -> bool:
	if _judge == null or held.swing == null or held.swing_has_grabbed():
		return false
	return _fall_of(held.placed, _judge.weigh_pose(held.placed)).has("turn")


## Keep a grab let go: settle what swings, one step to undo, and say how the
## model stands.
func _keep(held: Grab, cells: Dictionary = {}) -> String:
	if not held.settled:
		# A free joint swings, frame by frame (_swing_frame), and is kept when
		# it comes to rest; the rest settle at once.
		if _swinging == null and held.swing_begin(held_fling):
			if _falls_first(held):
				held.swing = null
				held.settled = true
				held.swung = ""
			else:
				_swinging = held
				_swing_revision = world.revision
				_swing_began = Time.get_ticks_msec()
				_swing_tick = Time.get_ticks_usec()
				_swing_owed = 0.0
				swing_frames = 0
				swing_worst_ms = 0.0
				swing_mean_ms = 0.0
				_swing_total_ms = 0.0
				_swing_told_at = 0
				say.call("%s — %s" % [_capital(held.said), _swing_line(held)])
				last_words = "swinging"
				return "swinging"
	if not held.settled:
		held.settled = true
		held.swung = held.settle()
		if held.unchecked:
			_settling = held
			return "checking"
	# A big section's cells in the lattice worked out a share a frame before
	# it is kept: 131 turned parts at once held the release's frame 170 ms.
	if cells.is_empty() and held.moving.size() > BIG_SECTION and _laying == null:
		# The copies made their own in this frame, the cells in the next ones,
		# the move kept in the last: each well inside a frame.
		held.own_depth = builder.history_depth()
		held.own_words = _own_copies(held)
		held.own_done = true
		_laying = held
		_lay_keys = held.changed().keys()
		_laid = {}
		return "keeping"
	var swung: String = held.swung
	world.set_drawn({})
	_unlean()
	var depth: int = held.own_depth if held.own_done else builder.history_depth()
	var clock: int = Time.get_ticks_usec()
	var own: String = held.own_words if held.own_done else _own_copies(held)
	keep_took["copies"] = (Time.get_ticks_usec() - clock) / 1000
	clock = Time.get_ticks_usec()
	var moved: int = held.commit(held.step_words(), cells)
	keep_took["commit"] = (Time.get_ticks_usec() - clock) / 1000
	# Making a copy its own and the pose: one step to undo.
	builder.fold_since(depth)
	var words: String
	if moved == 0:
		# And what moves it anywhere: a castle's wall on its hinge pin,
		# dragged to move it along, stayed put with only the loop it is in
		# named, and nothing said the way to move it (ux16's walk 2).
		words = "%s: not moved" % _capital(held.said) \
			+ Keymap.filled(" · {lift|takes it into hand to put anywhere}")
		_clear_marks()
	else:
		words = "%s, %s" % [_capital(held.said), held.position_words()]
		# Its way checked after it was let go met something short of there:
		# kept at that stop, and said, never moved back unsaid. A swing or a
		# coast that came to rest elsewhere says so itself (the pendulum's
		# rest was said as stopped short of its let-go, m131).
		if held.stopped_short:
			words += "; it stopped where %s, short of where it was let go" % (_met_words(held)
				if not _met_words(held).is_empty() else "it meets the model")
		if not swung.is_empty():
			words += "; " + swung
		if held.mode == "turn" and not held.mesh_words.is_empty():
			words += "; " + held.mesh_words
		if not own.is_empty():
			words += "; " + own
		if _judge != null:
			# Weighed as it now stands: the graph read when it was grabbed
			# (a turn on a joint moves no stud joint), the parts where the
			# pose left them.
			last_report = _judge.weigh_pose(held.placed)
			var fell: Dictionary = _fall_of(held.placed, last_report)
			if fell.has("turn"):
				# Shown falling as a body falls about its edge (Topple.timed),
				# then kept with the pose as one step.
				var from: Dictionary = _standing_now()
				var timing: Dictionary = Topple.timed(fell["steps"], Swing.lump(world, library, from.keys()))
				fall_seconds = float(timing["seconds"])
				fall_lowest = INF
				_falling = {"start": Time.get_ticks_msec(), "steps": fell["steps"],
					"turn": fell["turn"], "from": from, "depth": depth, "timing": timing,
					"words": "%s; then it %s, falling for %s s" % [words, fell["words"],
						Balance.tidy(fall_seconds)],
					"step": "then it %s" % fell["words"],
					# The let-go it is, laid frames later on its model
					# (_lay_fallen, Builder.carry).
					"by": Builder.carry()}
				last_words = _falling["words"]
				say.call("%s…" % _capital(str(fell["words"])))
				return last_words
			# Held by the baseplate's studs it would tip, and does not.
			words += ". " + _capital(_standing_words(last_report, fell.has("why_not")))
			if fell.has("why_not"):
				words += ". " + str(fell["why_not"])
		# The balance marks go with the button: the words say how it stands.
		# Drawn again here they stayed over the model, its footprint washed
		# see-through green, until the next edit (uxaudit14 #7).
		_clear_marks()
		clock = Time.get_ticks_usec()
		edited.call()
		keep_took["edited"] = (Time.get_ticks_usec() - clock) / 1000
	last_words = words
	_said = ""
	say.call(words)
	return words


## Before a pose is kept: each sub-assembly round what moves that has other
## copies and does not move whole is made a copy of its own (Assemblies.
## make_unique), innermost first, so the others stay as they were. Posing one
## of two alike minifigures' arm moved both arms: every copy follows an edit
## of one (Assemblies.after_edit). Returns the words, "" for none.
func _own_copies(held: Grab) -> String:
	if assemblies == null:
		return ""
	# The hoses it bends where it puts them, so their copies count; and a hose
	# laid again has changed shape, not only moved, though every piece moved.
	held.drawn(true)
	var bent: Dictionary = {}
	if held.flex != null:
		for item: FlexFollow.Item in held.flex.items:
			if item.laid != null:
				bent[item.path] = true
	var moved: Dictionary = held.changed()
	var paths: Dictionary = {}
	for key: int in moved:
		var path: String = Assemblies.path_of(world.get_brick(key))
		while not path.is_empty():
			paths[path] = true
			path = Assemblies.parent_of(path)
	var order: Array = paths.keys()
	order.sort_custom(func(a: String, b: String) -> bool:
		return Assemblies.segments(a).size() > Assemblies.segments(b).size())
	var said := PackedStringArray()
	for path: String in order:
		var others: int = assemblies.copies_of(path).size()
		if others == 0:
			continue
		var whole: bool = true
		for brick: BrickWorld.Brick in assemblies.bricks_under(path):
			if not moved.has(brick.id):
				whole = false
				break
		if whole and not bent.has(path):
			continue
		# Named while it is still one of the copies.
		var named: String = assemblies.said(path)
		assemblies.make_unique(path)
		said.append(Language.count(others, "this copy of %s is now its own; the other one stays as it was",
			"this copy of %s is now its own; the other %d stay as they were") % ([named]
			if others == 1 else [named, others]))
	return "; ".join(said)


## A model let go past its edge falls over (Topple): {turn, steps, words},
## or {why_not} when it would but does not, or {} when it stands. Not a
## model standing on the baseplate's studs, which hold it (unless
## [member topple_on_baseplate]); not one Balance reads as past its edge
## where it stood too, whose support it cannot see.
func _fall_of(placed: Dictionary, weighed: Balance.Report) -> Dictionary:
	if weighed == null or weighed.empty or weighed.margin >= 0.0:
		return {}
	if _bodies != null and not _bodies._standing.is_empty() and not topple_on_baseplate:
		return {"why_not": ("It does not fall: it stands on the baseplate's studs, which hold it "
			+ "(on a baseplate the plate is the floor).")}
	if _judge != null and _judge.weigh_pose({}).margin < 0.0:
		return {}
	var corners: PackedVector3Array = Topple.corners_of(world, library, placed, scenery)
	var fell: Dictionary = Topple.fall(corners, weighed.centre, weighed.floor_y)
	if (fell["falls"] as Array).is_empty():
		return {}
	return fell


## Every part of the model where it stands now, not the baseplate.
func _standing_now() -> Dictionary:
	var out: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id):
			out[brick.id] = brick.transform
	return out


## A fall shown: [member _falling] {start, steps, turn, from, depth, timing,
## words}.
var _falling: Dictionary = {}
## The last fall's time, simulated (Topple.timed), and on the clock, s.
var fall_seconds: float = 0.0
var fall_clock_s: float = 0.0
## The lowest any corner of the model was drawn in the last fall, for a
## probe: below the floor it would have gone through it.
var fall_lowest: float = INF


## Whether a model let go is being shown falling over.
func is_falling() -> bool:
	return not _falling.is_empty()


## One frame of a fall: drawn where the body falling about its edge has got
## to by the clock (Topple.timed), and at the end kept with the pose as one
## step; then what hangs on a free joint swings in its new lie, starting
## with the speed the fall gave it (_land).
func _fall_frame() -> void:
	var seconds: float = float(Time.get_ticks_msec() - int(_falling["start"])) / 1000.0
	var from: Dictionary = _falling["from"]
	var timing: Dictionary = _falling["timing"]
	if seconds < float(timing["seconds"]):
		var turn: Transform3D = Topple.turn_at(_falling["steps"], timing, seconds)
		var drawn: Dictionary = {}
		for key: Variant in from:
			drawn[key] = turn * (from[key] as Transform3D)
		world.set_drawn(drawn)
		if not _falling.has("corners"):
			_falling["corners"] = Topple.corners_of(world, library, from, scenery)
		for corner: Vector3 in _falling["corners"]:
			fall_lowest = minf(fall_lowest, (turn * corner).y)
		return
	var fell: Dictionary = _falling
	_falling = {}
	fall_clock_s = seconds
	world.set_drawn({})
	# Laid on the model it fell in: in another opened while it fell (its parts'
	# numbers another's) nothing of the fall is laid, refused and said.
	if Builder.on(fell["by"], _lay_fallen.bind(fell["from"], fell["turn"], int(fell["depth"]),
			str(fell["step"]))) == null:
		return
	var words: String = _capital(str(fell["words"]))
	if _land(timing, int(fell["depth"]), words):
		return
	last_words = words
	say.call(words)
	edited.call()


## A model that has fallen and landed: what hangs on a free joint in it
## swings in its new lie (Grab.land_begin), drawn as a swing is and kept in
## the same step. False when nothing swings, or the model is too big to read
## again in a frame.
func _land(timing: Dictionary, depth: int, words: String) -> bool:
	if world.brick_count() >= WAITED_BELOW:
		return false
	_ready_now()
	var held := Grab.new()
	held.world = world
	held.builder = builder
	held.library = library
	held.bodies = _bodies
	var line: Vector3 = timing["line"]
	if not held.land_begin(line * float(timing["speed"]), timing["point"]):
		return false
	held.landing_depth = depth
	held.landing_said = words
	_swinging = held
	_swing_revision = world.revision
	_swing_began = Time.get_ticks_msec()
	_swing_tick = Time.get_ticks_usec()
	_swing_owed = 0.0
	swing_frames = 0
	swing_worst_ms = 0.0
	swing_mean_ms = 0.0
	_swing_total_ms = 0.0
	say.call("%s; as it lands, %s swings…" % [words, held.said])
	last_words = "swinging"
	return true


## A swing after a landing, over: kept in the drag's step, and said.
func _keep_landing(held: Grab, why: String) -> void:
	world.set_drawn({})
	_clear_marks()
	held.commit("swung %s as it landed" % held.said)
	builder.fold_since(held.landing_depth)
	var swung: String = why if not why.is_empty() else held.swing.words()
	var words: String = held.landing_said
	if not swung.is_empty():
		words += "; as it landed, %s %s, and came to rest hanging within its friction of straight down" % [
			held.said, swung]
	last_words = words
	_said = ""
	say.call(words)
	edited.call()


## Every part turned by [param turn] from [param from], kept as one step with
## what came before it since [param depth]. Returns the words.
func _lay_fallen(from: Dictionary, turn: Transform3D, depth: int, words: String) -> String:
	var laid: Variant = ModelDocument.edit_world(world, "fall", _lay_fallen_now.bind(from, turn, depth, words))
	return str(laid) if laid != null else ""


func _lay_fallen_now(from: Dictionary, turn: Transform3D, depth: int, words: String) -> String:
	var steps: Array = []
	for key: Variant in from:
		var brick: BrickWorld.Brick = world.get_brick(int(key))
		if brick == null:
			continue
		var to: Transform3D = turn * (from[key] as Transform3D)
		steps.append({"undo": "move", "brick": int(key), "transform": brick.transform})
		world.move_brick(int(key), to)
		builder.lattice.release(int(key))
		builder.lattice.occupy_boxes(int(key), builder.boxes_for(library.mesh_for(brick.part_id), to))
	builder.record(steps, words)
	builder.fold_since(depth)
	_clear_marks()
	return _capital(words)


## Escape, or the drag lost: everything back where it was, nothing kept.
func cancel() -> void:
	if _swinging != null:
		_swinging = null
		world.set_drawn({})
		_unlean()
		_clear_marks()
		say.call("Put back where it was")
		return
	if _verify_task >= 0:
		_collect_verify()
	_settling = null
	_laying = null
	if _lay_task >= 0:
		WorkerTasks.collect(_lay_task)
		_lay_task = -1
	if chain != null:
		chain = null
		world.set_drawn({})
		say.call("Put back where it was")
		return
	if grab == null:
		return
	grab = null
	world.set_drawn({})
	_unlean()
	_clear_marks()
	say.call("Put back where it was")


## The model about to be taken off ([signal BrickWorld.clearing]: Clear, New
## in place, a file opened over it, a session's clear_model): what was let go
## and is still being checked, laid, swung or let fall is dropped, nothing of
## it kept, the worker reading it waited out first. Left running, the check
## read parts the clear took away (grab_probe, the next set opened while a
## tractor's gear let go was checked: 81 script errors in Grab._swing_inner),
## and keeping it then would have moved the next model's parts that took the
## same numbers.
func _world_clearing() -> void:
	if grab == null and chain == null and not is_settling() and _verify_task < 0 and _lay_task < 0:
		return
	if _verify_task >= 0:
		_collect_verify()
	if _lay_task >= 0:
		WorkerTasks.collect(_lay_task)
		_lay_task = -1
	_settling = null
	_laying = null
	_lay_keys = []
	_swinging = null
	_falling = {}
	grab = null
	chain = null
	world.set_drawn({})
	_unlean()
	_clear_marks()


func _capital(words: String) -> String:
	return words.substr(0, 1).to_upper() + words.substr(1) if not words.is_empty() else words


func _tell(line: String) -> void:
	if line == _said:
		return
	_said = line
	say.call(line)


## The model's balance and its most loaded joint, in words: "stands, 2 studs
## inside the left edge" or "would tip over to the left"; "the Plate 1 x 2's
## 2 studs carry about 3x their working load". About, because a stud's
## clutch is not published (docs/MECHANISMS.md, What "accurate" can honestly
## mean): honest to a factor of two.
func _standing_words(weighed: Balance.Report, live: bool) -> String:
	var out: String
	# Each its own words, whole, so each is said in every language.
	if weighed.margin >= 0.0:
		out = "stands, %s studs inside the %s edge" % [Balance.studs(weighed.margin), weighed.edge]
	elif live:
		out = "would tip over %s, %s studs past its edge" % [Balance.toward(weighed.edge),
			Balance.studs(-weighed.margin)]
	else:
		out = "tips over %s, %s studs past its edge" % [Balance.toward(weighed.edge),
			Balance.studs(-weighed.margin)]
	for one: Balance.JointLoad in weighed.joints:
		if one.ratio <= 1.0:
			break
		var info: PartLibrary.PartInfo = library.parts.get(one.beyond_part)
		var name: String = PartWords.english(info.name) if info != null else one.beyond_part
		# Each joint by its kind: a pin or an axle has no studs to count, and
		# what nothing holds has no load to divide ("the Technic Steering
		# Arm's 0 studs carry about 3801304x", drivereview F9, drvcheck A).
		if one.kind == "studs" and one.studs == 0:
			out += "; the %s touches with no stud in contact: nothing holds it there" % name
		elif one.kind == "studs" and one.studs == 1:
			out += "; the %s's 1 stud carries about %sx its working load" % [name, Balance.tidy(one.ratio)]
		elif one.kind == "studs":
			out += "; the %s's %d studs carry about %sx their working load" % [name, one.studs,
				Balance.tidy(one.ratio)]
		elif one.holds_nothing():
			out += "; the %s turns %s with nothing holding it" % [name, one.held_on()]
		elif one.droops():
			# A friction joint past what one of its kind holds (PoseHold).
			out += ("; the %s droops %s: they hold %d%% of what hangs on them"
				if one.pins > 1 and one.hold == PoseHold.FRICTION_PIN
				else "; the %s droops %s: it holds %d%% of what hangs on it") % [name, one.held_on(),
				PoseHold.percent(one.share())]
		else:
			out += "; the %s carries about %sx its working load %s" % [name, Balance.tidy(one.ratio),
				one.held_on()]
		break
	return out


## The polygon and the weight on the floor, the loaded joints tinted, and,
## while dragging, the model leaning over the edge it would tip over.
func _show(weighed: Balance.Report, live: bool) -> void:
	if not show_marks:
		return
	_make_mark()
	var tints: Dictionary = {}
	for one: Balance.JointLoad in weighed.joints:
		if one.ratio < 0.5 or scenery.has(one.beyond):
			continue
		tints[one.beyond] = BalanceMark.CLOSE.lerp(BalanceMark.TIPS,
			clampf((one.ratio - 0.5) * 2.0, 0.0, 1.0))
	_mark.show_report(weighed, tints)
	if live and weighed.margin < 0.0 and weighed.edge_ends.size() == 2:
		_lean(weighed)
	else:
		_unlean()


func _make_mark() -> void:
	if _mark == null:
		_mark = BalanceMark.new()
		_mark.world = world
		add_child(_mark)


## Whether the balance mark has been drawn once ahead of the first drag.
var _mark_warmed: bool = false


func _lean(weighed: Balance.Report) -> void:
	var a: Vector2 = weighed.edge_ends[0]
	var b: Vector2 = weighed.edge_ends[1]
	var on: Vector2 = Geometry2D.get_closest_point_to_segment(
		Vector2(weighed.centre.x, weighed.centre.z), a, b)
	var outward := Vector3(weighed.centre.x - on.x, 0.0, weighed.centre.z - on.y)
	if outward.length() < 0.01:
		return
	var turn_about: Vector3 = Vector3.UP.cross(outward.normalized()).normalized()
	var edge := Vector3(on.x, weighed.floor_y, on.y)
	world.transform = Transform3D(Basis.IDENTITY, edge) \
		* Transform3D(Basis(turn_about, deg_to_rad(LEAN)), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, -edge)
	_leaning = true


func _unlean() -> void:
	if _leaning:
		world.transform = Transform3D.IDENTITY
		_leaning = false


func _clear_marks() -> void:
	if _mark != null:
		_mark.clear()


## Whether the model is drawn leaning: for a probe.
func is_leaning() -> bool:
	return _leaning


func _exit_tree() -> void:
	_unlean()
	# A copy being made is no worker's yet: freed here, as the tasks that
	# would let go of it are collected as the tree goes (WorkerTasks).
	if _copying != null:
		if _copying.world != null:
			_copying.world.free()
		_copying = null


# -- for a session ------------------------------------------------------------------


## A session's move_part (AppTools): the same reading, joint, stops, gears,
## settling and weighing as a person's drag, as one undo step. With only
## part= it changes nothing and says what would move.
##
## A coroutine. What takes the time (the joints read, the part taken hold
## of, its way tested, its swing to rest, its cells) is worked out on a
## worker and waited for a frame at a time, so the window draws and a call
## that runs long becomes a job (ToolJobs); the words and the step are made
## here. Worked out here, the Ducati's chassis turned 40° held the window
## 16-20 s, its inner joints settling (technic lever, jobs70, 2026-10-21).
func for_session(input: Dictionary) -> String:
	# Whose its step is and the model it moves parts of, carried to the
	# frames it is kept in: the session's call that asked (Builder.carry as
	# it begins), never whoever acts meanwhile, and in another model opened
	# meanwhile nothing moves.
	var by: Builder.Intent = Builder.carry()
	var asked: String = str(input.get("part", "")).strip_edges()
	var ids: Array = _named_parts(asked)
	if ids.is_empty():
		return ("No part or sub-assembly %s here. part= takes a part's number (look_at_model) or "
			+ "a sub-assembly's name.") % asked
	if not is_ready():
		await _ready_for_session()
	if input.has("to"):
		var chained: Variant = Builder.by(by, _chain_for_session.bind(int(ids[0]), input["to"]))
		return str(chained) if chained != null else ModelDocument.last_refusal
	# The parts' exact shapes read first, as for a reading on a worker: off
	# the main thread one not read yet is taken for one with joints
	# (Bodies._unknown_shape). On a worker but in a browser, as there.
	var part_ids: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		part_ids[brick.part_id] = true
	var shaped: Array = part_ids.keys()
	if OS.has_feature("web"):
		Exact.shapes_for(library, shaped)
	else:
		await WorkerTasks.awaited(func() -> Variant: return Exact.shapes_for(library, shaped),
			"read the parts' shapes", library)
	_session_moving = true
	var said: String = await _move_for_session(ids, input, by)
	_session_moving = false
	return said


## A session's move being worked out on a worker ([method for_session]).
var _session_moving: bool = false
## What a grab reads held still for a worker reading it meanwhile ([method
## hold_still]).
var _held_still: bool = false


## Held still, [param on], for a worker that reads what a grab reads (a
## link's motion worked out whole, MotionPlayer.pace_off_frame), as for a
## session's move: a press waits for it, nothing settles or is read again
## meanwhile, and a press on the motions' buttons waits too (is_settling).
func hold_still(on: bool) -> void:
	_held_still = on


## [param work] on a worker (WorkerTasks.awaited): what it returns. What it
## reads stands still meanwhile, as for a section let go ([method
## _verify_off_thread]): the session holds the app (CommandSocket's turn),
## a press waits for it ([method press]), and parts that arrive are held
## aside.
func _worked(work: Callable, what: String) -> Variant:
	# The reserve as now for its room tests ([method _verify_off_thread]).
	builder.lattice.keep_for_worker()
	return await WorkerTasks.awaited(work, what, library)


## The cells [param held]'s parts take where it puts them, for Grab.commit,
## worked out on a worker (Builder.boxes_for is safe off the main thread):
## the Ducati's 75-part chassis turned was 200-480 ms of commit. Empty where
## there are no threads, and commit works them out.
func _cells_for(held: Grab) -> Dictionary:
	if OS.has_feature("nothreads"):
		return {}
	var work: Array = []
	for key: int in held.changed():
		var brick: BrickWorld.Brick = world.get_brick(key)
		if brick != null:
			work.append([key, library.mesh_for(brick.part_id), held.placed[key]])
	var cells: Builder = builder
	return await _worked(func() -> Variant:
		var out: Dictionary = {}
		for item: Array in work:
			out[item[0]] = BrickLattice.cover_for(cells.boxes_for(item[1], item[2]))
		return out, "lay a session's move's cells")


## A lock on a joint of [param ids]'s parts, said after why they do not
## move (" Leg's joint is locked, ...: unlock it ..."), or "". A part broken
## out of its section stands away from its joint, so what holds it is what
## it stands on; its joint is still locked, and unlocking it is the way out.
func _lock_on(ids: Array) -> String:
	if world.motions == null or world.motions.locks.is_empty():
		return ""
	var moving: Dictionary = {}
	for key: Variant in ids:
		moving[int(key)] = true
	var lock: Motions.Lock = world.motions.lock_split(moving, world, builder)
	return "" if lock == null else " %s." % Motions.lock_words(lock, world, library, builder)


func _move_for_session(ids: Array, input: Dictionary, by: Builder.Intent) -> String:
	var held: Grab = await _worked(func() -> Variant: return _taken(ids), "take hold of a part")
	var first: int = ids[0]
	var state: String = held.state
	if state == "rigid":
		var held_said: String = _bodies.held_words(first)
		var locked: String = _lock_on(ids)
		if held_said.is_empty():
			return ("#%d is held rigidly to what stays (%s): nothing it is built on turns. %s%s") % [
				first, _bodies.summary(), held.why, locked]
		return "#%d will not move: %s.%s Nothing was changed." % [first, held_said, locked]
	if state != "moves":
		return held.why
	var lines := PackedStringArray()
	var kind: String = held.link.kind
	var how: String = "holds where it is put" if held.link.holds else "turns freely and swings down under its own weight"
	# Upright, its weight has nothing to swing it round: a session told so of
	# a crane's grab arm on a standing axle had to reason that it stays put.
	if not held.link.holds and held.mode == "turn" and absf(held.axis.normalized().y) > 0.97:
		how = "turns freely; its line stands upright, so its weight does not turn it and it stays where it is put"
	if held.link.detent > 0.0:
		how = "clicks every %s°" % Balance.tidy(held.link.detent)
	var slides: String = ""
	if held.can_slide():
		var span: Vector2 = held.slide_range()
		slides = "; slides %s studs back or %s on along its line" % [
			Balance.studs(-span.x / BrickLattice.STUD), Balance.studs(span.y / BrickLattice.STUD)]
	lines.append("%s (%s at %s, %s%s); %d bod%s move together%s." % [
		_capital(held.said), kind, at_words(held.pivot), how, slides, held.moving_bodies.size(), "y" if held.moving_bodies.size() == 1 else "ies",
		(", and %d part%s of the gear train it drives" % [held.coupled.size(),
			"" if held.coupled.size() == 1 else "s"]) if not held.coupled.is_empty() else ""])
	# The graph read for this revision, as a drag weighs with.
	var judge: Balance = _judge
	var weighs: bool = judge != null
	if not input.has("degrees") and not input.has("along") and not input.has("spin"):
		if weighs:
			lines.append("As it stands: %s." % _standing_words(judge.weigh_pose({}), false))
		var stands: String = _from_built_words(held)
		if not stands.is_empty():
			lines.append("Its joint stands %s." % stands)
		lines.append("Nothing was changed. degrees= turns it%s%s, from where it stands." % [", along= slides it"
			if held.can_slide() else "", ", spin= lets it go turning that many degrees a second"
			if held.mode == "turn" and not held.link.holds else ""])
		return "\n".join(lines)
	var asked_for: String = ""
	var ball_about := Vector3.ZERO
	if input.has("along"):
		if not held.can_slide():
			return "%s\nIt does not slide: nothing it is on is longer than the hole it is in." % lines[0]
		held.use_slide()
		var wanted: float = float(input["along"]) * BrickLattice.STUD
		await _worked(func() -> Variant: return held.slide_to(wanted), "slide a part")
		asked_for = "%s studs" % Balance.studs(float(input["along"]))
	elif held.mode == "ball":
		var way: Array = input.get("axis", []) as Array
		if way.size() != 3:
			return "%s\nA ball turns every way: give axis= [x, y, z] with degrees=." % lines[0]
		var about := Vector3(float(way[0]), float(way[1]), float(way[2]))
		if about.length() < 0.001:
			return "axis= must not be [0, 0, 0]."
		ball_about = about.normalized()
		var turned := Basis(ball_about, deg_to_rad(float(input.get("degrees", 0.0))))
		await _worked(func() -> Variant: return held.ball_to(turned), "turn a part on its ball")
		asked_for = "%s°" % Balance.tidy(float(input.get("degrees", 0.0)))
	else:
		var degrees: float = float(input.get("degrees", 0.0))
		await _worked(func() -> Variant: return held.turn_to(degrees), "turn a part")
		asked_for = "%s°" % Balance.tidy(float(input.get("degrees", 0.0)))
	var stopped: bool = held.stopped
	# Let go turning, as a pointer's flick lets it go: spin= degrees a second.
	var spin: float = deg_to_rad(float(input.get("spin", 0.0))) if held.mode == "turn" else 0.0
	if input.has("spin"):
		asked_for = ("%s, let go at %s° a second" % [asked_for, Balance.tidy(float(input["spin"]))]) \
			if input.has("degrees") else "let go at %s° a second" % Balance.tidy(float(input["spin"]))
	# A free joint swings to rest, run here at once (Swing.run), as a drag's
	# is drawn; the rest settle.
	var swung: String
	var began: bool = held.swing_begin(spin)
	if input.has("spin") and (not began or not held.swing_has_grabbed()):
		var why_not: String = "only a section of up to %d parts on a free joint coasts" % Grab.SWING_MOST_PARTS
		if held.train_held:
			why_not = "a bearing of the gears it drives holds by friction"
		elif held.link.holds or held.mode != "turn":
			why_not = "%s holds by friction, where it is let go" % held.link.words().trim_prefix("on ")
		lines.append("It does not coast: %s." % why_not)
	if began and _falls_first(held):
		swung = ""
	elif held.swing != null:
		await _worked(func() -> Variant:
			held.swing.run()
			held.swing_pose()
			return null, "swing a part to rest")
		last_swing = held.swing
		swung = held.swing_words()
	else:
		swung = await _worked(func() -> Variant: return held.settle(), "settle a part")
	var depth: int = builder.history_depth()
	var own: String = _own_copies(held)
	var step_words: String = held.step_words()
	var cells: Dictionary = await _cells_for(held)
	# Kept as the call that asked: in another model opened while the move was
	# worked out it is refused, nothing moves in either, and the session is told.
	var kept_as: Variant = Builder.by(by, func() -> int:
		var kept: int = builder.edit("grab", held.commit.bind(step_words, cells))
		builder.fold_since(depth)
		return kept)
	if kept_as == null:
		return ModelDocument.last_refusal
	var moved: int = kept_as
	if moved == 0:
		lines.append("It did not move: %s" % (("%s holds it, pulled to its full length." % held.stretch_words)
			if stopped and not held.stretch_words.is_empty() else _in_the_way(held)
			if stopped else held_loop_words(held) + "." if input.has("degrees") and held.mode == "slide"
			else "it is already there."))
		return "\n".join(lines)
	var slid: String = slid_words(held)
	if slid.is_empty():
		slid = _swept_words(held)
	var went: String = held.position_words()
	# A ball's turn said about the axis asked, with its sign: f1's session
	# asked -30° about x and was told "turned 30° (asked -30°)".
	if ball_about != Vector3.ZERO:
		var q := Quaternion(held.twist.orthonormalized())
		var signed: float = rad_to_deg(q.get_angle())
		if signed > 0.01 and q.get_axis().dot(ball_about) < 0.0:
			signed = -signed
		var way := PackedStringArray()
		for along: float in [ball_about.x, ball_about.y, ball_about.z]:
			var near: float = snappedf(along, 0.01)
			way.append(str(roundi(near)) if is_equal_approx(near, roundf(near)) else str(near))
		went = "turned %d° about [%s]" % [roundi(signed), ", ".join(way)]
	lines.append("Moved %d part%s: %s%s (asked %s)%s%s%s%s." % [moved, "" if moved == 1 else "s",
		{"turn": "turned ", "slide": "slid "}.get(held.mode, ""), went, asked_for,
		("; it stopped where %s holds it, pulled to its full length" % held.stretch_words)
			if stopped and not held.stretch_words.is_empty()
			else ("; it stopped where %s" % (_met_words(held) if not _met_words(held).is_empty()
				else "it meets the model")) if stopped else "",
		"; then " + swung if not swung.is_empty() else "",
		"; " + own if not own.is_empty() else "", "; " + slid if not slid.is_empty() else ""])
	if held.mode != "ball":
		var stands: String = _from_built_words(held)
		lines.append("Its joint now stands %s; %s= %s it on from there." % [stands
			if not stands.is_empty() else "where it was built", "along" if held.mode == "slide"
			else "degrees", "slides" if held.mode == "slide" else "turns"])
	if weighs:
		var after: Balance.Report = judge.weigh_pose(held.placed)
		last_report = after
		var fell: Dictionary = _fall_of(held.placed, after)
		if fell.has("turn"):
			var from: Dictionary = _standing_now()
			var timing: Dictionary = Topple.timed(fell["steps"], Swing.lump(world, library, from.keys()))
			fall_seconds = float(timing["seconds"])
			Builder.by(by, _lay_fallen.bind(from, fell["turn"], depth, "then it %s" % fell["words"]))
			lines.append("Then it %s: its centre of mass was %s studs past its %s edge, and it turned "
				% [fell["words"], Balance.studs(-after.margin), after.edge]
				+ "about that edge until the floor stopped it, falling for %s s." % Balance.tidy(fall_seconds))
			if world.brick_count() < WAITED_BELOW:
				await _ready_for_session()
				var landed := Grab.new()
				landed.world = world
				landed.builder = builder
				landed.library = library
				landed.bodies = _bodies
				if landed.land_begin((timing["line"] as Vector3) * float(timing["speed"]), timing["point"]):
					await _worked(func() -> Variant:
						landed.swing.run()
						landed.swing_pose()
						return null, "swing a part to rest as it lands")
					last_swing = landed.swing
					Builder.by(by, func() -> void:
						landed.commit("swung %s as it landed" % landed.said)
						builder.fold_since(depth))
					lines.append("As it landed, %s %s, and came to rest hanging within its friction of "
						% [landed.said, landed.swing.words()] + "straight down.")
		else:
			lines.append("Now: %s.%s" % [_standing_words(after, fell.has("why_not")),
				" " + str(fell["why_not"]) if fell.has("why_not") else ""])
		var numbers: String = after.said(func(id: int) -> String:
			var brick: BrickWorld.Brick = world.get_brick(id)
			return "#%d %s" % [id, brick.part_id] if brick != null else "#%d" % id)
		if not numbers.is_empty():
			lines.append(numbers)
	lines.append("One step: undo takes it back.")
	edited.call()
	last_words = "\n".join(lines)
	return last_words


## Which way a turn carried what it moved: "its middle went 2.1 studs
## toward +z, into the model". A session opened a back door -100° and its
## twin 100°, could not tell from four views which way either had gone, and
## kept its motion the other way round. Empty for a slide, which says its
## way, or a turn that leaves its middle where it was (a wheel, a gear).
func _swept_words(held: Grab) -> String:
	if held.mode != "turn":
		return ""
	var from := Vector3.ZERO
	var to := Vector3.ZERO
	var count: int = 0
	for key: Variant in held.placed:
		var brick: BrickWorld.Brick = world.get_brick(int(key))
		var mesh: Lbm.PartMesh = library.mesh_for(brick.part_id) if brick != null and library != null else null
		if held.rest.has(key) and mesh != null:
			# The part's middle: a door's own origin is on its hinge.
			var middle: Vector3 = mesh.bounds.get_center()
			from += (held.rest[key] as Transform3D) * middle
			to += (held.placed[key] as Transform3D) * middle
			count += 1
	if count == 0:
		return ""
	var moved: Vector3 = (to - from) / float(count)
	if moved.length() < BrickLattice.STUD * 0.5:
		return ""
	var centre := Vector3.ZERO
	var all: int = 0
	for brick: BrickWorld.Brick in world.bricks():
		if not scenery.has(brick.id):
			centre += brick.transform.origin
			all += 1
	var side: String = ""
	if all > 0:
		var out: Vector3 = from / float(count) - centre / float(all)
		var level := Vector3(moved.x, 0.0, moved.z)
		out.y = 0.0
		if level.length() > BrickLattice.STUD * 0.5 and out.length() > BrickLattice.STUD:
			side = ", into the model" if level.dot(out) < 0.0 else ", out from the model"
	return "its middle went %s studs %s%s" % [Balance.studs(moved.length() / BrickLattice.STUD),
		toward(moved), side]


## Why [param held], asked to turn, only slides: the loop it is in is held
## still, said with what holds it. Turned back, the observatory's wheel was
## "already there", and played backwards "it slides": the carriage its rack
## rides on had stopped with its plate on a bearing's studs, and was read as
## joined to the walls there.
func held_loop_words(held: Grab) -> String:
	var holding := PackedStringArray()
	if held.linkage != null:
		for mesh: Racks.Pinion in held.linkage.racks:
			var said: String = _bodies.held_words(mesh.rack) if _bodies != null else ""
			if not said.is_empty():
				holding.append(said)
	return ("it does not turn here, only slides along its line%s. A part moved to where its studs or "
		+ "holes meet another's is read as joined there: undo the move that put it there, or stop it "
		+ "short of that place") % ((", because what it turns is held: " + "; ".join(holding))
		if not holding.is_empty() else "")


## Where a joint stands, as look_at_model says a place: "x=16 z=14.5
## studs, 16.75 plates up". It said "y=6.7 studs", the plates look_at_model
## gives as 16.75 counted in studs.
static func at_words(point: Vector3) -> String:
	return "x=%s z=%s studs, %s plates up" % [Balance.studs(point.x / BrickLattice.STUD),
		Balance.studs(point.z / BrickLattice.STUD), Balance.studs(point.y / BrickLattice.PLATE)]


## [param ids] taken hold of as a drag takes them, the first by itself or
## all of them as one selection: begun, nothing moved yet.
func _taken(ids: Array) -> Grab:
	var held := Grab.new()
	held.world = world
	held.builder = builder
	held.library = library
	held.bodies = _bodies
	held.hose_fits = _hose_fits
	held.shared_mechanism = _mechanism
	held.locks_off = locks_off
	var selection: Dictionary = {}
	if ids.size() > 1:
		for key: int in ids:
			selection[key] = true
	held.begin(int(ids[0]), world.get_brick(int(ids[0])).transform.origin, selection)
	return held


## A part on its joint turned for an animation, as move_part turns it (its
## stops, its loop, the gears it drives), without moving anything.
class Turning extends RefCounted:
	var held: Grab
	## Where the joint stood from where it was built when it was taken.
	var offset: float = 0.0
	## The furthest short of a frame's angle it stopped, degrees, and why.
	var short_by: float = 0.0
	var short_words: String = ""

	## Where everything it moves stands at [param degrees] from where it was
	## built: brick id -> Transform3D.
	func placed_at(degrees: float) -> Dictionary:
		var reached: float = held.turn_to(degrees - offset) + offset
		# A click hinge stands on its clicks: the nearest is not short of it.
		var detent: float = held.link.detent if held.link != null else 0.0
		var asked: float = degrees if detent <= 0.0 \
			else roundf((degrees - offset) / detent) * detent + offset
		var short: float = absf(asked - reached)
		if short > short_by + 0.5:
			short_by = short
			var met: String = GrabDrag._met_words(held)
			short_words = "stops at %d° of the %d° asked%s" % [roundi(reached), roundi(asked),
				": " + met if not met.is_empty() else ""]
		return held.placed.duplicate()


## A session's animate_model naming a part on its joint, as move_part names
## it ("#14", a sub-assembly's name): its Turning, from the joint's degrees
## from where it was built; or a String saying why it cannot turn.
func turning_for_session(asked: String) -> Variant:
	var taken: Variant = held_for_session(asked)
	if taken is String:
		return taken
	var held: Grab = taken
	if held.mode != "turn":
		return "%s %s; an animation turns a joint" % [asked, "slides" if held.mode == "slide" else "turns on a ball"]
	var built: float = held.from_built()
	var turning := Turning.new()
	turning.held = held
	turning.offset = built if not is_nan(built) else 0.0
	return turning


## [param asked] taken hold of as move_part takes it ("#14", a sub-assembly's
## name): a Grab begun on it, nothing moved yet, or a String saying why it
## cannot move. A motion's track (MotionPlayer) is one of these.
func held_for_session(asked: String) -> Variant:
	var ids: Array = _named_parts(asked.strip_edges())
	if ids.is_empty():
		return "no part or sub-assembly %s" % asked
	return held_of(ids, asked)


## J, and the Hinge tool's click, on a selection that hangs on no round the
## Builder reads (Builder.swing_selection): turned [param degrees] on the joint
## a drag turns it on, read as the card's "Moves" reads it (Bodies, Playable),
## as one step; kept where it is turned, as J keeps it, not let swing. A door
## lodged in its frame hangs on the hinge BrickNet's labels name, which no
## round reads: J said a door the card says moves was "not on a hinge, clip or
## turntable, or it would hit something" (uxaudit14 #1). {moved: parts moved,
## words: why not, said, lit: the parts to light}; words empty when there is
## no joint at all, for EditVerbs to say.
func swing_for_key(ids: Array, degrees: float) -> Dictionary:
	if ids.is_empty() or world == null:
		return {"moved": 0, "words": ""}
	if _session_moving or _held_still or is_grabbing() or is_settling():
		return {"moved": 0, "words": READING_WORDS}
	if not is_ready():
		if world.brick_count() >= WAITED_BELOW and not OS.has_feature("nothreads"):
			read_soon()
			return {"moved": 0, "words": READING_WORDS}
		_ready_now()
	var held: Grab = _taken(ids)
	if held.state != "moves":
		var inside: Array = _joint_inside(ids)
		if inside.is_empty():
			return {"moved": 0, "words": held.why if held.state == "locked" else ""}
		# The part it turns on selected with it: which, and what to select.
		return {"moved": 0, "lit": PackedInt64Array([inside[1]]), "words":
			"%s turns on %s, which is selected with it: select %s alone to swing it" % [
				_capital(_part_words(inside[0])), _part_words(inside[1]), _part_words(inside[0])]}
	if held.mode != "turn":
		return {"moved": 0, "words": ("%s slides rather than swings: drag it" if held.mode == "slide"
			else "%s turns every way on its ball: drag it") % _capital(_part_words(held.part))}
	var depth: int = builder.history_depth()
	held.turn_to(degrees)
	if absf(held.angle) < 0.05:
		var lit := PackedInt64Array()
		if held.blocked_by.size() == 2 and world.get_brick(int(held.blocked_by[1])) != null:
			lit.append(int(held.blocked_by[1]))
		if lit.is_empty():
			var met: String = _met_words(held)
			return {"moved": 0, "lit": lit, "words": "%s cannot swing that way: %s" % [
				_capital(_part_words(held.part)), met if not met.is_empty() else "something is in the way at once"]}
		return {"moved": 0, "lit": lit, "words": "%s would hit %s, lit up: swing it the other way, or move that"
			% [_capital(_part_words(held.part)), _part_words(lit[0])]}
	var own: String = _own_copies(held)
	var moved: int = held.commit(held.step_words())
	builder.fold_since(depth)
	var lit := PackedInt64Array()
	if held.stopped and held.blocked_by.size() == 2 and world.get_brick(int(held.blocked_by[1])) != null:
		lit.append(int(held.blocked_by[1]))
	return {"moved": moved, "lit": lit, "angle": held.angle, "words": (("stopped at %+d°, where it meets %s, lit up"
		% [roundi(held.angle), _part_words(lit[0])]) if not lit.is_empty() else "")
		+ ("" if own.is_empty() else ("; " if not lit.is_empty() else "") + own)}


## A joint inside [param ids]: [the part that turns, a selected part of what it
## turns on, the joint's kind], by the joints a drag reads; [] for none.
func _joint_inside(ids: Array) -> Array:
	if _bodies == null:
		return []
	var picked: Dictionary = {}
	for key: Variant in ids:
		picked[int(key)] = true
	for key: Variant in ids:
		var body: int = int(_bodies.body_of.get(int(key), -1))
		var link: Bodies.Link = _bodies.parent_link.get(body)
		if link == null or _bodies.flexible.has(body):
			continue
		for other: int in _bodies.members.get(link.other(body), PackedInt64Array()):
			if picked.has(other):
				return [int(key), other, link.kind]
	return []


## A part named as the status line names it: "the Door 1×4×6 Frame".
func _part_words(brick_id: int) -> String:
	var brick: BrickWorld.Brick = world.get_brick(brick_id)
	var info: PartLibrary.PartInfo = library.parts.get(brick.part_id) if brick != null and library != null \
		else null
	return "the %s" % (PartWords.english(info.name) if info != null else
		(brick.part_id if brick != null else "part"))


## [param ids] (the part taken first) taken hold of as a drag takes them,
## named [param asked] in what is said: a Grab begun, or why not.
func held_of(ids: Array, asked: String = "") -> Variant:
	if not is_ready():
		_ready_now()
	var held: Grab = _taken(ids)
	if held.state != "moves":
		return held.why if not held.why.is_empty() else "%s does not move" % (
			asked if not asked.is_empty() else "#%d" % int(ids[0]))
	return held


## [param ids] picked as [method held_of] takes them, without what moving
## them asks (Grab.pick): which joint, and its two sides.
func picked_of(ids: Array) -> Grab:
	if not is_ready():
		_ready_now()
	var held := Grab.new()
	held.world = world
	held.builder = builder
	held.library = library
	held.bodies = _bodies
	# Which joint it is and its sides are the same locked or not.
	held.locks_off = true
	var selection: Dictionary = {}
	if ids.size() > 1:
		for key: int in ids:
			selection[key] = true
	held.pick(int(ids[0]), selection)
	return held


## The parts a session names ([method _named_parts]): a part's number, or
## every part of a sub-assembly.
func named_parts(asked: String) -> Array:
	return _named_parts(asked.strip_edges())


## A motion's grabs kept where they stand (MotionPlayer): each one's copies
## made their own first, as a session's move makes them, and all of it one
## step to undo, called [param words]. Returns how many parts moved.
func keep_held(grabs: Array, words: String) -> int:
	var depth: int = builder.history_depth()
	var moved: int = 0
	for held: Grab in grabs:
		_own_copies(held)
		moved += held.commit(words)
	builder.fold_since(depth, words)
	if moved > 0:
		edited.call()
	return moved


## The model weighed with [param placed] (brick id -> Transform3D) where it
## says and the rest where it stands, every joint with it: each friction
## joint at that pose (PoseHold), for Pose. Null until the model's joints are
## read as it stands.
func weigh_with(placed: Dictionary) -> Balance.Report:
	if _judge == null or not is_ready():
		return null
	return _judge.weigh_pose(placed)


## How the model stands with [param placed] where it says, in words ("it
## stands", "it would tip over to the left..."), or "" when it is not weighed.
func standing_with(placed: Dictionary) -> String:
	if _judge == null:
		return ""
	return _standing_words(_judge.weigh_pose(placed), false)


## Where [param held]'s joint stands from where the model was built (Grab.
## from_built): "35° from where it was built", or "" where it was built.
static func _from_built_words(held: Grab) -> String:
	var built: float = held.from_built()
	if is_nan(built):
		return ""
	if held.mode == "slide":
		var studs: float = built / BrickLattice.STUD
		return "" if absf(studs) < 0.05 else "%s studs along from where it was built" % Balance.studs(studs)
	var degrees: int = roundi(wrapf(built, -180.0, 180.0))
	return "" if degrees == 0 else "%d° from where it was built" % degrees


## A session's move_part with to=: the part taken as the end of its chain
## of joints back to the anchor (GrabChain) and drawn to the point, every
## joint within the range it has alone, as a person's hold-then-drag does;
## tested, eased back to the furthest that has room, one step to undo.
func _chain_for_session(end: int, to: Variant) -> String:
	var point: Array = to as Array if to is Array else []
	if point.size() != 3:
		return "to= is a point, [x, y, z] in studs, as move_part says where a joint is."
	var target := Vector3(float(point[0]), float(point[1]), float(point[2])) * BrickLattice.STUD
	var brick: BrickWorld.Brick = world.get_brick(end)
	var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
	var held_at: Vector3 = brick.transform * (info.bounds.get_center() if info != null else Vector3.ZERO)
	var links := GrabChain.new()
	links.world = world
	links.builder = builder
	links.library = library
	links.bodies = _bodies
	if links.begin(end, held_at) != "moves":
		# A joint locked held it (jlreview M1): said as a lock refuses, with
		# its way out.
		if links.why.contains(Motions.UNLOCK_WORDS):
			return "#%d will not move: %s. Nothing moved." % [end, links.why]
		return "#%d has no chain of turning joints back to what stays: %s." % [end, links.why]
	var off: float = links.reach(target)
	var depth: int = builder.history_depth()
	var words: String = links.finish()
	builder.fold_since(depth)
	var lines := PackedStringArray()
	lines.append("%s; its middle is %s studs from the point%s." % [_capital(words),
		Balance.studs(links.end_point().distance_to(target) / BrickLattice.STUD),
		" (as near as its joints reach)" if off >= 2.0 else ""])
	if not links.locked_why.is_empty():
		lines.append("Left as it is: %s." % links.locked_why)
	if builder.history_depth() > depth and _judge != null:
		var after: Balance.Report = _judge.weigh_pose(links.placed)
		last_report = after
		lines.append("Now: %s." % _standing_words(after, false))
		lines.append("One step: undo takes it back.")
		edited.call()
	last_words = "\n".join(lines)
	return last_words


## The parts a session names: a part's number, or every part of a
## sub-assembly by its name or path.
## What stopped a move at once, named: the part of the moving side and the
## part it met, or the floor it would go through. A session told only
## "something is in the way" could not say what to take off.
static func _in_the_way(held: Grab) -> String:
	var met: String = _met_words(held)
	return "something is in the way at once." if met.is_empty() else met + " at once."


## The two parts that met where a move stopped ("the Technic Axle 4 (#54)
## meets the Wheel Rim (#211)"), or the part that would go through the
## floor; empty when the grab did not say.
static func _met_words(held: Grab) -> String:
	var bodies: Bodies = held.bodies
	if bodies == null or held.met == 0 or held.world.get_brick(held.met) == null:
		return ""
	if held.blocked_by.size() == 2 and int(held.blocked_by[0]) == held.met \
			and held.world.get_brick(int(held.blocked_by[1])) != null:
		return "%s meets %s" % [bodies._part_named(held.met), bodies._part_named(int(held.blocked_by[1]))]
	return "%s would go through the floor" % bodies._part_named(held.met)


func _named_parts(asked: String) -> Array:
	var text: String = asked.trim_prefix("#")
	if text.is_valid_int():
		return [int(text)] if world.get_brick(int(text)) != null and not scenery.has(int(text)) else []
	var lower: String = asked.to_lower()
	var out: Array = []
	for brick: BrickWorld.Brick in world.bricks():
		var path: String = Assemblies.path_of(brick)
		if path.is_empty():
			continue
		if path.to_lower() == lower or Assemblies.label(path).to_lower() == lower \
				or Assemblies.numbered(path).to_lower() == lower \
				or path.to_lower().begins_with(lower + "/"):
			out.append(brick.id)
	if out.is_empty():
		for brick: BrickWorld.Brick in world.bricks():
			var path: String = Assemblies.path_of(brick)
			for segment: String in Assemblies.segments(path):
				if Assemblies.label(segment).to_lower() == lower \
						or Assemblies.numbered(segment).to_lower() == lower:
					out.append(brick.id)
					break
	return out


# -- for a browser test ---------------------------------------------------------------

var _told_page: String = ""
var _told_page_at: int = 0
## Whether a telling was put off ([method _tell_page], at most twice a
## second): what the page holds may be older than what is so now, and the
## node stays awake until it has told it.
var _page_behind: bool = false


func _process(_delta: float) -> void:
	if grab != null:
		_held_seen_usec = Time.get_ticks_usec()
	_ready_ahead()
	if _swinging != null:
		_swing_frame()
	# The balance mark drawn once, unseen, while nothing is held, so its
	# material is built before the first drag needs it (BalanceMark.warm).
	if show_marks and not _mark_warmed and grab == null and chain == null and camera != null and is_ready():
		_mark_warmed = true
		_make_mark()
		_mark.warm(camera)
	if not _falling.is_empty():
		_fall_frame()
	# A big section moved on trust: checked while the pointer rests, and,
	# let go, before it is kept. A small one's way its move had no time to
	# test all of is tested on in each frame no move tests it in, within the
	# same share (Grab.verify_step): left to a pause, a slow frame drew it
	# into the model meanwhile, and a phone's frames are all slow.
	if grab != null and grab.unchecked and (Time.get_ticks_msec() - _moved_at >= PAUSE_MS
			or grab.walk_budget_ms < INF and grab.walked_frame != Engine.get_process_frames()):
		var pausing: int = Time.get_ticks_usec()
		grab.verify_step()
		world.set_drawn(grab.drawn())
		worst_pause_ms = maxf(worst_pause_ms, float(Time.get_ticks_usec() - pausing) / 1000.0)
	# Hoses carried while the pointer moved, laid while it rests, a frame's
	# budget at a time (FlexFollow.lay_into).
	elif grab != null and grab.flex != null and grab.flex.carried_now > 0 \
			and Time.get_ticks_msec() - _moved_at >= PAUSE_MS:
		world.set_drawn(grab.drawn())
	if _laying != null:
		var began: int = Time.get_ticks_usec()
		# The cells on a worker (Builder.boxes_for is safe off the main
		# thread): one big part's turned cover alone was 187 ms of a frame.
		if _lay_task < 0 and not _lay_keys.is_empty() and not OS.has_feature("nothreads"):
			var work: Array = []
			for key: int in _lay_keys:
				var brick: BrickWorld.Brick = world.get_brick(key)
				if brick != null:
					work.append([key, library.mesh_for(brick.part_id), _laying.placed[key]])
			_lay_keys.clear()
			var out: Dictionary = _laid
			var cells: Builder = builder
			_lay_task = WorkerTasks.add(func() -> void:
				for item: Array in work:
					out[item[0]] = BrickLattice.cover_for(cells.boxes_for(item[1], item[2])), false,
					"lay a section's cells")
		if _lay_task >= 0:
			if WorkerThreadPool.is_task_completed(_lay_task):
				WorkerTasks.collect(_lay_task)
				_lay_task = -1
		while not _lay_keys.is_empty() and float(Time.get_ticks_usec() - began) / 1000.0 < FRAME_BUDGET_MS:
			var key: int = _lay_keys.pop_back()
			var brick: BrickWorld.Brick = world.get_brick(key)
			if brick != null:
				_laid[key] = BrickLattice.cover_for(builder.boxes_for(library.mesh_for(brick.part_id),
					_laying.placed[key]))
		worst_lay_ms = maxf(worst_lay_ms, float(Time.get_ticks_usec() - began) / 1000.0)
		if _lay_keys.is_empty() and _lay_task < 0:
			var held: Grab = _laying
			_laying = null
			var kept_at: int = Time.get_ticks_usec()
			_keep(held, _laid)
			keep_ms = float(Time.get_ticks_usec() - kept_at) / 1000.0
		worst_settle_ms = maxf(worst_settle_ms, float(Time.get_ticks_usec() - began) / 1000.0)
	if _settling != null and _verify_task >= 0:
		var waiting: int = Time.get_ticks_usec()
		if WorkerThreadPool.is_task_completed(_verify_task):
			_collect_verify()
			var checked: Grab = _settling
			_settling = null
			world.set_drawn(checked.drawn())
			_keep(checked)
		worst_settle_ms = maxf(worst_settle_ms, float(Time.get_ticks_usec() - waiting) / 1000.0)
	elif _settling != null:
		var started: int = Time.get_ticks_usec()
		var done: bool = _settling.verify_step()
		worst_verify_ms = maxf(worst_verify_ms, float(Time.get_ticks_usec() - started) / 1000.0)
		worst_settle_ms = maxf(worst_settle_ms, float(Time.get_ticks_usec() - started) / 1000.0)
		world.set_drawn(_settling.drawn())
		if done:
			var held: Grab = _settling
			_settling = null
			_keep(held)
	_tell_page()
	# At rest, asleep (Wake): nothing held, swung, falling, laid or settling,
	# nothing read on a worker, the model read for a grab and its marks
	# warmed, no shape it waits for looked at before what woke it, and the
	# page told since, with no telling put off since either: a reading taken
	# in a moment after a telling, with nothing woken by it, left the page
	# saying "not ready" with no handles until the next input, and a check
	# waiting for them waited out (grab held rel-m343 and live alike).
	# An edit, a press and a part's shape coming wake it.
	if grab == null and chain == null and _swinging == null and _falling.is_empty() \
			and _laying == null and _settling == null and _readying < 0 and _copying == null \
			and _pacing == null \
			and _shapes_reading < 0 \
			and _lay_task < 0 and (world == null or (is_ready() and (not show_marks or _mark_warmed))) \
			and (unread_shapes.is_empty() or not Wake.owed(_unread_looked_at)) \
			and (not OS.has_feature("web") or (not Wake.owed(_told_page_at) and not _page_behind)):
		Wake.rest(self)


## Whether a grab let go is still being checked before it is kept.
func is_settling() -> bool:
	return _settling != null or _laying != null or not _falling.is_empty() or _swinging != null \
		or _session_moving or _held_still


## Whether a section let go is swinging.
func is_swinging() -> bool:
	return _swinging != null


## One frame of a swing: the frame's time stepped (Swing.advance, within
## its budget), drawn, and kept once it rests.
func _swing_frame() -> void:
	if world.revision != _swing_revision:
		cancel()
		say.call("The model changed while it swung: the swing is put back")
		return
	var started: int = Time.get_ticks_usec()
	_swing_owed = minf(_swing_owed + float(started - _swing_tick) / 1000000.0, SWING_MOST_FRAME_S)
	_swing_tick = started
	var held: Grab = _swinging
	_swing_owed -= held.swing.advance(maxf(_swing_owed, 0.0), SWING_BUDGET_MS)
	held.swing_pose()
	world.set_drawn(held.drawn())
	var told: int = Time.get_ticks_msec()
	if told - _swing_told_at >= TELL_EVERY_MS and not held.swing.at_rest:
		_swing_told_at = told
		_tell("%s — %s" % [_capital(held.said), _swing_line(held)])
	var spent: float = float(Time.get_ticks_usec() - started) / 1000.0
	swing_frames += 1
	_swing_total_ms += spent
	swing_worst_ms = maxf(swing_worst_ms, spent)
	swing_mean_ms = _swing_total_ms / float(swing_frames)
	if held.swing.at_rest:
		_end_swing("")


## The status line while a section swings or coasts: "coasting at 1.8
## turns a second, 2.3 turns so far" for one let go while it moved,
## "swinging…" for one let go from rest.
func _swing_line(held: Grab) -> String:
	var swing: Swing = held.swing
	if swing == null or absf(swing.flung) <= 0.0:
		return "swinging…"
	return "coasting at %s turns a second, %s turns so far%s…" % [Balance.tidy(absf(swing.qd[0]) / TAU),
		Balance.tidy(swing.travel / TAU), ", the gears it drives with it" if not held.coupled.is_empty() else ""]


## The swing over: kept where it is, as one step with the drag, and said.
## [param why] is said instead of the swing's own words (a press caught it).
func _end_swing(why: String) -> void:
	var began: int = Time.get_ticks_usec()
	var held: Grab = _swinging
	_swinging = null
	swing_clock_s = float(Time.get_ticks_msec() - _swing_began) / 1000.0
	last_swing = held.swing
	held.settled = true
	held.swing_pose()
	if held.landing:
		_keep_landing(held, why)
	else:
		held.swung = why if not why.is_empty() else held.swing_words()
		_keep(held)
	kept_ms = float(Time.get_ticks_usec() - began) / 1000.0


## A press while a section swings catches it where it is, as a hand would:
## kept there, as one step with the drag.
func catch() -> void:
	if _swinging == null:
		return
	_end_swing("caught by a press %s s into its swing" % Balance.tidy(_swinging.swing.time))


# -- ready ahead of the press ------------------------------------------------------

## Below this many parts a press before the joints are read waits for the
## rest of the reading ([method _ready_now]); from it, the press says so
## ([constant READING_WORDS]) and the person drags again: Bodies.read and
## Balance.prepare cost 0.4 s and more at 1,300 parts. Nor is a model this
## big read again for a landing.
const WAITED_BELOW := 300
## What a press says when what it would take hold of is still being worked
## out: the joints read, or a session's move.
const READING_WORDS := "Reading how this model's parts are joined… a moment, then drag again."
## How long the model must stand still before it is read, ms: not between
## the parts of one paste.
const READY_AFTER_MS := 250

var _mechanism: Mechanism = null
var _readying: int = -1
## What ends that reading early: asked when the library must be written
## (PartLibrary.reading_in's stop), as a model opened with parts of its own
## adds them. A reading so ended is not kept, and is begun again.
var _reading_stop: WorkerTasks.Stop = null
var _ready_for: int = -1
var _still: BrickWorld = null
var _still_lattice: BrickLattice = null
var _ready_out: Array = []
## The copies a reading reads being made, a slice a frame ([method
## _copy_step]), before its worker begins: null when none is.
var _copying: BrickWorld.ReadingCopy = null
## What is held and what is the floor as that copy began, read with it.
var _copy_floor: Dictionary = {}
var _copy_held: Dictionary = {}
## The frame the copy was last taken on in.
var _copy_frame: int = -1
## A slice of the copy, usec; 0 is FramePace's light work's (4 ms where
## frames come sixty a second). A probe may set it smaller, so a copy spans
## frames on a small model too.
var copy_slice_us: int = 0
## The last copy's frames and its longest slice, ms; the last reading's
## taking in, ms, and the longest of those since a probe last cleared it.
var copy_frames: int = 0
var copy_worst_ms: float = 0.0
var taken_ms: float = 0.0
var taken_worst_ms: float = 0.0
var _seen_revision: int = -1
var _changed_at: int = 0
## The parts whose exact shapes were not here yet when the joints were last
## read: part id -> true. On the web they are fetched as they are asked for,
## and read without them a hinge BrickNet's labels name is not seen, so the
## part on it is held rigidly (1484-1's mailbox door, shapes96).
var unread_shapes: Dictionary = {}
var _reading_unread: Dictionary = {}
var _unread_looked_at: int = 0
## How long the last reading took, ms, and whether it ran on a worker.
var ready_ms: int = 0
## When the last reading began, ms (Time.get_ticks_msec): a page's phases.
var read_began: int = 0
var ready_off_thread: bool = false
## Each step of it, ms: bodies, balance, gears.
var ready_took: Dictionary = {}


## Whether what a grab needs is read for the model as it stands: the bodies,
## the graph Balance weighs, and the gear trains.
func is_ready() -> bool:
	# And read with the parts locked as they are now: a part locked since
	# (the outliner's lock, Lock parts) is what stays, and changes no
	# revision.
	return _bodies != null and _bodies.revision == world.revision \
		and _judge_revision == world.revision and _bodies.locked == builder.locked


## Read what a grab needs once the model has stood still a moment, so a
## press finds it ready: Bodies.read and Balance.prepare cost 0.4 s and more
## at 1,300 parts, which at the press held the drag's first frame for 5 s.
## On a worker where there are threads, whatever the model's size: read
## here, the Ducati a session designed (126 parts) held the window 0.5 to
## 1.2 s after every move and undo (jobs70, 2026-10-21), and a shared
## model's 93-part racer 147 ms of a frame in SwiftShader (play_flow).
func _ready_ahead() -> void:
	# Nor a reading taken in while a worker reads what it replaces.
	if world == null or builder == null or _held_still:
		return
	_shapes_read()
	# The part in hand too: its first aim reads its shape for its hinges
	# (JointSnap.hinges_of), and a Technic beam 15's took 36 ms of it.
	if builder.held_part != _held_read:
		_held_read = builder.held_part
		_read_shapes_ahead([_held_read])
	var now: int = Time.get_ticks_msec()
	if world.revision != _seen_revision:
		_seen_revision = world.revision
		_changed_at = now
	if _readying >= 0:
		_reading_done(grab == null)
		return
	if _copying != null:
		_copy_step()
		return
	# Not while parts go down with the drawing held (a model being laid, a
	# design put down a slice at a time): half of it is not the model, and a
	# model laid stands still between slices while its lattice is told of
	# each part, so 10179-1 was read half laid, its parts' shapes read here,
	# a frame of 1.4 to 1.9 s. Nor while one drawn before it is whole is.
	if world.is_being_laid():
		_changed_at = now
		return
	# Read again once the shapes it was read without have come, twice a
	# second at most: in the builder on the web as on a shared link's page.
	if is_ready() and grab == null and not is_settling() and not _session_moving \
			and not unread_shapes.is_empty() and now - _unread_looked_at >= 500:
		_unread_looked_at = now
		if _shapes_came():
			read_again()
	if grab != null or is_ready() or now - _changed_at < READY_AFTER_MS:
		return
	# Nor while parts lifted off the model are in hand (a drag, a move): they
	# go down or back as the next change, and what was read now would be read
	# again then. A drag of 50 parts on Orthanc copied the model for it 2.5
	# to 4 ms of every frame of the drag (bigdrag).
	if not world.hand().is_empty():
		_changed_at = now
		return
	if OS.has_feature("nothreads"):
		# A slice a frame on this thread: read here in one frame, the joints
		# held the window after every edit (_read_paced).
		if _pacing == null:
			_read_paced()
		return
	_read_off_thread()
	_copy_step()


## The reading ahead a slice a frame under way where there are no threads
## (_read_paced): asked to stop when the model changes or a press reads now.
var _pacing: WorkerTasks.Stop = null


## The joints read ahead a slice a frame on this thread, where there are no
## threads: what a reading on a worker is where there are (_read_off_thread).
## Read in one frame (_ready_now), the corner shop's 797 parts held the window
## 0.7 to 0.9 s 250 ms after every edit and Orthanc's 10,101 5.9 to 7.6 s
## (paceweigh, 2026-12-10). The model changed or another opened before it is
## done, it stops and is read again once the model stands still; a press
## meanwhile reads at once (_ready_now), stopping it.
func _read_paced() -> void:
	var stop := WorkerTasks.Stop.new()
	_pacing = stop
	var revision: int = world.revision
	var pace := ModelPace.new(world, builder.lattice, stop, &"grab.read")
	var started: int = Time.get_ticks_msec()
	var part_ids: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		part_ids[brick.part_id] = true
	var unread: Dictionary = _unknown_shapes(part_ids.keys())
	var read: Array = await GrabDrag._read_all_paced(world, library, builder.lattice, scenery,
		builder.locked.duplicate(), stop, pace)
	pace.ended()
	if _pacing == stop:
		_pacing = null
	if stop.asked() or read[0] == null or not is_instance_valid(world) or world.revision != revision:
		return
	_adopt([read[0], read[1], read[2], Time.get_ticks_msec() - started, read[3], read[4]], revision)
	unread_shapes = unread
	ready_off_thread = false
	_read_shapes_ahead(part_ids.keys())


## The reading on a worker taken in once it is done, kept when it is of the
## model as it stands and [param keep]. False while it is still going,
## unless [param wait]: then waited for here.
func _reading_done(keep: bool, wait: bool = false) -> bool:
	if _readying < 0:
		return true
	if not wait and not WorkerThreadPool.is_task_completed(_readying):
		return false
	var began: int = Time.get_ticks_usec()
	WorkerTasks.collect(_readying)
	library.end_reading(_readying)
	_readying = -1
	var ended: bool = _reading_stop.asked()
	var adopted: bool = _ready_for == world.revision and keep and not ended
	if adopted:
		_adopt(_ready_out, _ready_for)
		unread_shapes = _reading_unread
	elif ended:
		# Begun again once the model has stood still a moment, as after a
		# change: what asked it to end is writing the library meanwhile.
		_changed_at = Time.get_ticks_msec()
	# The copies it read, and what it read when that is not kept, let go of
	# on a worker: freed here, Orthanc's took 40 to 75 ms of the frame the
	# reading was taken in on, seconds after it opened (simple3).
	var copies: Array = [_still, _still_lattice, _ready_out]
	_still = null
	_still_lattice = null
	_ready_out = []
	WorkerTasks.let_go(copies)
	taken_ms = float(Time.get_ticks_usec() - began) / 1000.0
	taken_worst_ms = maxf(taken_worst_ms, taken_ms)
	if adopted:
		joints_read.emit()
	return true


## What a grab needs read on a worker, from copies of the model and its
## lattice made here a slice a frame ([method _copy_step]) and handed over
## whole. Copied whole at once, Orthanc's 10,119 parts held the frame 97 ms
## (simple3).
func _read_off_thread() -> void:
	read_began = Time.get_ticks_msec()
	_ready_for = world.revision
	_copying = BrickWorld.ReadingCopy.new(world, builder.lattice)
	_copy_floor = scenery.duplicate()
	_copy_held = builder.locked.duplicate()
	copy_frames = 0
	copy_worst_ms = 0.0


## The copy a reading reads taken on, a slice a frame, or to its end when
## [param whole]; its reading begun on a worker once it is whole. A change
## to the model meanwhile lets it go, and it is begun again once the model
## has stood still a moment, as after any change.
func _copy_step(whole: bool = false) -> void:
	if _copying == null:
		return
	var frame: int = Engine.get_process_frames()
	if frame == _copy_frame and not whole:
		return
	_copy_frame = frame
	var began: int = Time.get_ticks_usec()
	if not _copying.copies(world, builder.lattice):
		_copying.drop()
	var slice: int = copy_slice_us if copy_slice_us > 0 else FramePace.light_us()
	var whole_now: bool = _copying.step(0 if whole else began + slice)
	copy_frames += 1
	copy_worst_ms = maxf(copy_worst_ms, float(Time.get_ticks_usec() - began) / 1000.0)
	if _copying.dropped:
		_copying = null
		_changed_at = Time.get_ticks_msec()
	elif whole_now:
		var copy: BrickWorld.ReadingCopy = _copying
		_copying = null
		_read_copy(copy)


## The reading begun on a worker, of [param copy] made whole.
func _read_copy(copy: BrickWorld.ReadingCopy) -> void:
	var started: int = read_began
	# The parts' exact shapes, read first: a worker takes a shape not read
	# yet for one with joints (Bodies._unknown_shape), and Bodies takes a stud
	# in one of their holes (a train's buffer beam's) and lodges a part with
	# none by them (G13). Read on the worker, which can but in a browser:
	# read here, Orthanc's 104 parts held a frame 223 ms a quarter of a second
	# after it opened, the bar down (command_probe, 2026-10-23).
	var ids: Array = copy.part_ids.keys()
	var read_here: bool = OS.has_feature("web")
	if read_here:
		Exact.shapes_for(library, ids)
	_reading_unread = _unknown_shapes(ids)
	_still = copy.world
	_still_lattice = copy.lattice
	var floor_ids: Dictionary = _copy_floor
	var held: Dictionary = _copy_held
	_copy_floor = {}
	_copy_held = {}
	var out: Array = [null, null, null, 0, {}, {}]
	_ready_out = out
	var still: BrickWorld = _still
	var cells: BrickLattice = _still_lattice
	# A version of the library (begin_reading), bound to the worker's thread
	# for the grab it reads through: the next model opened with parts of its
	# own waited for 42082-1's twelve seconds of this to add them (corefix,
	# 2026-10-31), and since 2026-11-28 waits for nothing.
	var parts: PartLibrary = library.begin_reading()
	var stop := WorkerTasks.Stop.new()
	_reading_stop = stop
	var work: Callable = PartLibrary.bind(parts, func() -> Variant:
		if not read_here:
			for id: Variant in ids:
				if stop.asked():
					return null
				Exact.shape_for(parts, str(id))
		var read: Array = GrabDrag._read_all(still, parts, cells, floor_ids, held, stop)
		out[0] = read[0]
		out[1] = read[1]
		out[2] = read[2]
		out[4] = read[3]
		out[5] = read[4]
		out[3] = Time.get_ticks_msec() - started
		return null)
	_readying = WorkerTasks.add(func() -> void: work.call(), false, "read the model's joints")
	library.reading_in(_readying)
	ready_off_thread = true


## Whether the joints, once the model has changed, are read on a worker
## (where threads are): a press can wait for them.
func reads_ahead() -> bool:
	return world != null and not OS.has_feature("nothreads") and is_processing()


## Whether the joints are being read on a worker now, or the copies it
## reads made for it.
func is_reading() -> bool:
	return _readying >= 0 or _copying != null


## The reading on a worker taken in now if it is done, not at this node's
## own turn in the frame: main's viewer, which asks first (_play_frame).
func take_reading() -> void:
	if _readying >= 0 and not _held_still:
		_reading_done(grab == null)


## Read on a worker from the next frame, not once the model has stood still
## a moment: a press is waiting for it (MotionPlayer.pace_on).
func read_soon() -> void:
	_seen_revision = world.revision
	_changed_at = mini(_changed_at, Time.get_ticks_msec() - READY_AFTER_MS)


## Read for a session's move (for_session): on a worker where there are
## threads, whatever the model's size, a reading already going waited for.
## Read here, the Ducati's 126 parts held the window 200-400 ms at every
## move after an undo (jobs70, 2026-10-21).
func _ready_for_session() -> void:
	while not is_ready():
		if OS.has_feature("nothreads"):
			_ready_now()
			return
		if _readying < 0 and _copying == null:
			_read_off_thread()
		# Its copy taken on here too, a slice a frame (once a frame, with the
		# node's own turn): asleep, the node takes none.
		_copy_step()
		if _copying != null or not _reading_done(true):
			await Engine.get_main_loop().process_frame


## Read now: a browser without threads, or a press (a motion played, a
## session's question) before the reading on a worker was done. One under
## way is waited for, and taken if it is of the model as it stands, rather
## than read again here beside it: what is left of it is less than a whole
## reading, and two at once run the same code on two threads. Otherwise
## read here, on this thread.
func _ready_now() -> void:
	# A reading ahead a slice a frame stopped: this one is whole now.
	if _pacing != null:
		_pacing.ask()
		_pacing = null
	# A copy under way made whole, and its reading begun and waited for, as
	# a reading begun at once would have been.
	_copy_step(true)
	if _readying >= 0:
		_reading_done(true, true)
		if is_ready():
			return
	var started: int = Time.get_ticks_msec()
	var part_ids: Dictionary = {}
	for brick: BrickWorld.Brick in world.bricks():
		part_ids[brick.part_id] = true
	var unread: Dictionary = _unknown_shapes(part_ids.keys())
	var read: Array = GrabDrag._read_all(world, library, builder.lattice, scenery, builder.locked.duplicate())
	_adopt([read[0], read[1], read[2], Time.get_ticks_msec() - started, read[3], read[4]], world.revision)
	unread_shapes = unread
	ready_off_thread = false
	_read_shapes_ahead(part_ids.keys())


## The exact shapes of [param part_ids] not read yet, read on a worker from
## now, after any it is reading: a reading here ([method _ready_now]) reads
## only those of the parts on joints, and the first room test against any
## other part read the two it met on the drag's frame. 8808-1's steering
## wheel, stopped against its steering arm the first time, read the arm's and
## a Technic brick's in 16 ms of a 24 ms frame, and the same stop took 3 ms
## on the next drag (dragwarm, 2026-11-04). A reading on a worker reads them
## all first ([method _read_off_thread]). Not in a browser, whose shapes are
## fetched and which reads none on a worker (Exact.shape_for).
func _read_shapes_ahead(part_ids: Array) -> void:
	if OS.has_feature("web") or OS.has_feature("nothreads"):
		return
	_shapes_wanted.append_array(part_ids)
	if _shapes_reading >= 0:
		return
	var unread: Array = _shapes_wanted.filter(func(id: Variant) -> bool: return not Exact.known(library, str(id)))
	_shapes_wanted = []
	if unread.is_empty():
		return
	# A version of the library (begin_reading): a part made meanwhile waits
	# for nothing.
	var parts: PartLibrary = library.begin_reading()
	_shapes_reading = WorkerTasks.add(func() -> void:
		for id: Variant in unread:
			Exact.shape_for(parts, str(id)), false, "read the parts' exact shapes")
	library.reading_in(_shapes_reading)


## [method _read_shapes_ahead]'s task, let go of once it is done, and the
## next begun.
func _shapes_read() -> void:
	if _shapes_reading < 0 or not WorkerThreadPool.is_task_completed(_shapes_reading):
		return
	WorkerTasks.collect(_shapes_reading)
	library.end_reading(_shapes_reading)
	_shapes_reading = -1
	if not _shapes_wanted.is_empty():
		_read_shapes_ahead([])


var _shapes_reading: int = -1
## Parts asked for while it was reading.
var _shapes_wanted: Array = []
## The part in hand whose shape was last asked for.
var _held_read: String = ""


## Of [param part_ids], those whose exact shapes are not here yet: on the
## web, where they are fetched. Elsewhere any thread reads one from disk.
func _unknown_shapes(part_ids: Array) -> Dictionary:
	var out: Dictionary = {}
	if not OS.has_feature("web"):
		return out
	for part_id: Variant in part_ids:
		if not Exact.known(library, str(part_id)):
			out[str(part_id)] = true
	return out


## Whether the shapes the joints were read without have all come, or will
## not (none is on its way), and one at least has.
func _shapes_came() -> bool:
	var came: bool = false
	for part_id: String in unread_shapes:
		if library.is_exact_on_its_way(part_id):
			return false
		came = came or Exact.known(library, part_id)
	return came


## Read again soon, on a worker where there are threads, though the model
## has not changed: shapes it was read without have come since.
func read_again() -> void:
	_judge_revision = -1
	read_soon()


static func _read_all(from: BrickWorld, parts: PartLibrary, cells: BrickLattice,
		floor_ids: Dictionary, held: Dictionary, stop: WorkerTasks.Stop = null) -> Array:
	var clock: int = Time.get_ticks_msec()
	var lap: int = Time.get_ticks_usec()
	var bodies: Bodies = Bodies.read(from, parts, cells, floor_ids, held, stop)
	FrameLaps.add(&"grab.bodies", lap)
	if stop != null and stop.asked():
		return [null, null, null, {}, {}]
	# Pinions in racks, read here too, not on the press.
	lap = Time.get_ticks_usec()
	bodies.racks()
	FrameLaps.add(&"grab.racks", lap)
	var took: Dictionary = {"bodies": Time.get_ticks_msec() - clock}
	clock = Time.get_ticks_msec()
	var judge := Balance.new()
	judge.library = parts
	judge.lattice = cells
	judge.floor_ids = floor_ids
	judge.stop = stop
	if not judge.prepare(from.bricks()):
		judge = null
	if stop != null and stop.asked():
		return [null, null, null, {}, {}]
	took["balance"] = Time.get_ticks_msec() - clock
	return _read_rest(from, parts, floor_ids, bodies, judge, took)


## [method _read_all] a slice a frame on the window's own thread, where there
## are no threads (_read_paced): the bodies and the balance read by
## Bodies.read_paced and Balance.prepare_paced, the frame given back whenever
## [param pace]'s slice is spent. In one frame the corner shop's held the
## window 0.7 to 0.9 s after every edit, Orthanc's 5.9 to 7.6 s (paceweigh).
## [null, ...] when [param stop] was asked meanwhile.
static func _read_all_paced(from: BrickWorld, parts: PartLibrary, cells: BrickLattice,
		floor_ids: Dictionary, held: Dictionary, stop: WorkerTasks.Stop, pace: FramePace) -> Array:
	var clock: int = Time.get_ticks_msec()
	var bodies: Bodies = await Bodies.read_paced(from, parts, cells, floor_ids, held, stop, pace)
	if pace.due():
		await pace.next()
	if stop.asked():
		return [null, null, null, {}, {}]
	var lap: int = Time.get_ticks_usec()
	bodies.racks()
	FrameLaps.add(&"grab.racks", lap)
	var took: Dictionary = {"bodies": Time.get_ticks_msec() - clock}
	clock = Time.get_ticks_msec()
	var judge := Balance.new()
	judge.library = parts
	judge.lattice = cells
	judge.floor_ids = floor_ids
	judge.stop = stop
	if pace.due():
		await pace.next()
	if stop.asked() or not await judge.prepare_paced(from.bricks(), pace):
		judge = null
	if pace.due():
		await pace.next()
	if stop.asked():
		return [null, null, null, {}, {}]
	took["balance"] = Time.get_ticks_msec() - clock
	return _read_rest(from, parts, floor_ids, bodies, judge, took)


## The rest of [method _read_all] once the bodies and the balance are read:
## the gear trains and the hoses' bends.
static func _read_rest(from: BrickWorld, parts: PartLibrary, floor_ids: Dictionary, bodies: Bodies,
		judge: Balance, took: Dictionary) -> Array:
	var clock: int = Time.get_ticks_msec()
	var lap: int = Time.get_ticks_usec()
	# The gear trains, read once for every grab of a gear (Grab._gears): the
	# anchors are the ground.
	var mechanism: Mechanism = null
	var list: Array = []
	var ground: Array = []
	var gears: int = 0
	for brick: BrickWorld.Brick in from.bricks():
		if floor_ids.has(brick.id):
			continue
		var mesh: Lbm.PartMesh = parts.mesh_for(brick.part_id)
		if mesh == null:
			continue
		if not Mechanism.spec_of(brick.part_id).is_empty():
			gears += 1
		list.append({"key": brick.id, "part": brick.part_id, "at": brick.transform, "mesh": mesh})
		if bodies.body_of.has(brick.id) and bodies.anchors.has(int(bodies.body_of[brick.id])):
			ground.append(brick.id)
	if gears >= 2:
		mechanism = Mechanism.build(list, ground)
		mechanism.join_universals(bodies.universals(), bodies)
	took["gears"] = Time.get_ticks_msec() - clock
	FrameLaps.add(&"grab.gears", lap)
	clock = Time.get_ticks_msec()
	lap = Time.get_ticks_usec()
	# Each hose's bend, for the drag that bends it (FlexFollow).
	var fits: Dictionary = FlexFollow.fit_all(from, parts, bodies)
	took["hoses"] = Time.get_ticks_msec() - clock
	FrameLaps.add(&"grab.hoses", lap)
	return [bodies, judge, mechanism, took, fits]


func _adopt(read: Array, revision: int) -> void:
	# What it replaces let go of on a worker, as the copies are
	# (_reading_done): Orthanc's bodies, balance and gears freed here were
	# much of the frame a reading was taken in on.
	var replaced: Array = [_bodies, _judge, _mechanism, _hose_fits]
	_bodies = read[0]
	_judge = read[1]
	_mechanism = read[2]
	ready_ms = int(read[3]) if read.size() > 3 else 0
	ready_took = read[4] if read.size() > 4 else {}
	_hose_fits = read[5] if read.size() > 5 else {}
	# Read off copies and a version of the library on a worker; held with the
	# live ones. The version kept past its reader held the search index it
	# began with, and every index let go of after it waited behind it, ~23 MB
	# each (librev N1, 2026-11-29); a worker reading these after reads the
	# version it is bound to (PartLibrary.here).
	if _bodies != null:
		_bodies.world = world
		_bodies.library = library
		_bodies.lattice = builder.lattice
		_bodies.revision = revision
	if _judge != null:
		_judge.library = library
		_judge.lattice = builder.lattice
	_judge_revision = revision
	WorkerTasks.let_go(replaced)


## What a drag is doing, for a browser test: window.brickworksGrab. Its
## handles, a place on the page over a part of each of the first few bodies
## that turn on a joint (so a mouse can take hold of it as a person's
## would), only when the page asks (window.brickworksGrabAsk), and found
## again only when the model or the view has changed: found twice a second
## for every model, raycasting each body's parts, they cost a 4,000-part
## model's frames 180 to 460 ms in a browser. Web builds only.
func _tell_page() -> void:
	if not OS.has_feature("web") or world == null or camera == null:
		return
	var now: int = Time.get_ticks_msec()
	if now - _told_page_at < 500:
		_page_behind = true
		return
	# Nor while the view turns and nothing is held, as the page is told
	# (main._tell_page): a frame on a phone turning Orthanc is 400 ms long.
	if grab == null and _swinging == null and camera.is_moving() and now - _told_page_at < 2000:
		_page_behind = true
		return
	_told_page_at = now
	_page_behind = false
	var handles: Array = []
	if grab == null and is_ready() and bool(JavaScriptBridge.eval("!!window.brickworksGrabAsk", true)):
		var seen: Array = [world.revision, camera.global_transform, get_viewport().get_visible_rect().size,
			get_viewport().get_final_transform(), handle_parts.hash()]
		if seen != _handles_for:
			_handles_for = seen
			var finding: int = Time.get_ticks_usec()
			_handles = _find_handles()
			handles_ms = float(Time.get_ticks_usec() - finding) / 1000.0
			handles_found += 1
		handles = _handles
	var state: Dictionary = {"grabbing": grab != null, "handles": handles,
		"said": last_words, "frames": frames, "worst_ms": snappedf(worst_ms, 0.01),
		"mean_ms": snappedf(mean_ms, 0.01), "revision": world.revision, "ready": is_ready(),
		"ready_ms": ready_ms, "bodies": _bodies.summary() if _bodies != null else ""}
	if grab != null:
		state["what"] = grab.said
		state["angle"] = snappedf(grab.angle, 0.1)
		state["stopped"] = grab.stopped
	# The worst frame's parts: following the pointer (solving and room
	# tests) and weighing.
	state["worst_follow_ms"] = snappedf(worst_follow_ms, 0.01)
	state["worst_follow_said"] = worst_follow_said
	state["worst_weigh_ms"] = snappedf(worst_weigh_ms, 0.01)
	state["worst_pause_ms"] = snappedf(worst_pause_ms, 0.01)
	state["worst_settle_ms"] = snappedf(worst_settle_ms, 0.01)
	state["hoses"] = hoses
	state["hose_worst_ms"] = snappedf(hose_worst_ms, 0.01)
	state["handles_found"] = handles_found
	state["handles_ms"] = snappedf(handles_ms, 0.1)
	state["swinging"] = _swinging != null
	state["swing_frames"] = swing_frames
	state["swing_mean_ms"] = snappedf(swing_mean_ms, 0.01)
	state["swing_worst_ms"] = snappedf(swing_worst_ms, 0.01)
	# Simulated against the clock: a frame steps at most SWING_MOST_FRAME_S,
	# so frames slower than that draw the swing slower than it is.
	state["swing_s"] = snappedf(last_swing.time, 0.01) if last_swing != null else 0.0
	state["swing_clock_s"] = snappedf(swing_clock_s, 0.01)
	# The app's own work at the let-go and at the keep, and whether the
	# reading after the keep (ready_ms) ran on this thread.
	state["let_go_ms"] = snappedf(let_go_ms, 0.01)
	state["kept_ms"] = snappedf(kept_ms, 0.01)
	state["ready_off_thread"] = ready_off_thread
	# How fast the swing was let go, degrees a second: a flick's coast.
	var coasting: Swing = _swinging.swing if _swinging != null else last_swing
	state["coast_deg_s"] = snappedf(rad_to_deg(coasting.flung), 0.1) if coasting != null else 0.0
	# Frames drawn: a drag draws one a move, a swing or a turning view one
	# every frame, so a page's frames apart say nothing of what drawing costs.
	state["drawn"] = Engine.get_frames_drawn()
	var said: String = JSON.stringify(state)
	if said == _told_page:
		return
	_told_page = said
	JavaScriptBridge.eval("window.brickworksGrab = %s" % said, true)


## How often the handles were found, and what the last finding cost, ms.
var handles_found: int = 0
var handles_ms: float = 0.0
## The handles found last, and for what: [revision, eye, view size, its
## place in the window].
var _handles: Array = []
var _handles_for: Array = []
## At most this many of a body's parts, furthest from its joint first, are
## raycast for a handle.
const HANDLE_PARTS := 4


## Parts to find handles over before the bodies' own, each with what it
## is: [[what, brick id]]. The viewer's play names the parts a person would
## take hold of (Playable.read: a steering wheel, a boom), so a browser check
## takes hold where a person would.
var handle_parts: Array = []


## A place on the page over a part of each of the first eight bodies that
## turn on a joint and show, after one over each of [member handle_parts]
## that shows ("play": its what): [{x, y, part, kind, id}].
func _find_handles() -> Array:
	var ratio: Variant = JavaScriptBridge.eval("window.devicePixelRatio", true)
	var per_css: float = float(ratio) if ratio != null and float(ratio) > 0.0 else 1.0
	var to_window: Transform2D = get_viewport().get_final_transform()
	# A CSS pixel in the window's own: the page is told a handle in whole
	# ones, and a press comes back from one.
	var css: float = maxf(1.0, per_css / maxf(0.01, to_window.get_scale().x))
	var out: Array = []
	for wanted: Array in handle_parts:
		var key: int = int(wanted[1])
		var body: int = int(_bodies.body_of.get(key, -1))
		if not _bodies.parent_link.has(body):
			continue
		var spot: Variant = _handle(body, _bodies.parent_link[body], PackedInt64Array([key]), css)
		if spot != null:
			spot["play"] = str(wanted[0])
			out.append(_on_page(spot, to_window, per_css))
	for body: Variant in _bodies.parent_link:
		if out.size() >= 8 + handle_parts.size():
			break
		var spot: Variant = _handle(int(body), _bodies.parent_link[body], PackedInt64Array(), css)
		if spot != null:
			out.append(_on_page(spot, to_window, per_css))
	return out


## A handle's places on the screen as the page's, in CSS pixels.
static func _on_page(spot: Dictionary, to_window: Transform2D, per_css: float) -> Dictionary:
	var at: Vector2 = to_window * (spot["screen"] as Vector2) / per_css
	spot.erase("screen")
	spot["x"] = roundi(at.x)
	spot["y"] = roundi(at.y)
	# Where its joint's line is on the page, to turn it round that.
	if spot.has("pivot"):
		var pivot: Vector2 = to_window * (spot["pivot"] as Vector2) / per_css
		spot.erase("pivot")
		spot["pivot_x"] = roundi(pivot.x)
		spot["pivot_y"] = roundi(pivot.y)
	if spot.has("far"):
		var far: Vector2 = to_window * (spot["far"] as Vector2) / per_css
		spot.erase("far")
		spot["far_x"] = roundi(far.x)
		spot["far_y"] = roundi(far.y)
	return spot


## A point on the screen over a part of [param body], of the
## [constant HANDLE_PARTS] furthest from its joint's line the first the
## pointer lands on, or over one of [param only]: {screen, part, kind, id}.
func handle_on(body: int, link: Bodies.Link, only: PackedInt64Array = PackedInt64Array()) -> Variant:
	return _handle(body, link, only)


func _handle(body: int, link: Bodies.Link, only: PackedInt64Array = PackedInt64Array(),
		margin: float = 1.0) -> Variant:
	# The furthest few by their middles alone, before any ray is cast.
	var order: Array = []   ## [distance off the line, brick id]
	for key: int in (only if not only.is_empty() else _bodies.members.get(body, PackedInt64Array())):
		var brick: BrickWorld.Brick = world.get_brick(key)
		var info: PartLibrary.PartInfo = library.parts.get(brick.part_id) if brick != null else null
		if info == null:
			continue
		var off: Vector3 = brick.transform * info.bounds.get_center() - link.point
		if link.axis != Vector3.ZERO:
			off -= link.axis * off.dot(link.axis)
		order.append([off.length(), key])
	order.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	for entry: Array in order.slice(0, HANDLE_PARTS):
		var key: int = int(entry[1])
		var brick: BrickWorld.Brick = world.get_brick(key)
		var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
		# Its middle, then towards its corners: a turret under an arm shows
		# only its edge.
		for corner: int in 9:
			var spot: Vector3 = brick.transform * (info.bounds.get_center() if corner == 8
				else info.bounds.get_center().lerp(info.bounds.get_endpoint(corner), 0.7))
			if camera.is_position_behind(spot):
				continue
			var screen: Vector2 = camera.unproject_position(spot)
			if _lands_on(screen, key, margin):
				var found: Dictionary = {"screen": screen, "part": brick.part_id, "kind": link.kind, "id": key}
				# Its joint's line where the spot turns about it: the middle of
				# the circle a drag round it draws on the page.
				var middle: Vector3 = link.point
				if link.axis != Vector3.ZERO:
					var way: Vector3 = link.axis.normalized()
					middle = link.point + way * (spot - link.point).dot(way)
				if not camera.is_position_behind(middle):
					found["pivot"] = camera.unproject_position(middle)
				# The part's end furthest from the joint's line, where a turn
				# shows most: what a check that it moved measures (grab_flow).
				# The handle is the first corner the pointer lands on, and the
				# crane arm's was 8 LDU from its hinge: turned 20°, 3 pixels.
				var far: Vector3 = GrabDrag._far_end(brick.transform, info.bounds, link)
				if not camera.is_position_behind(far):
					found["far"] = camera.unproject_position(far)
				return found
	return null


## Whether a press at [param screen], and [param margin] pixels to each
## side of it, lands on [param key]. A press comes back from the page in
## whole CSS pixels, and the steering wheel's handle, 70% out to a corner
## of its box, lay at the edge of its cells between two spokes: the press a
## fraction of a pixel off it came down on the plate behind and held a
## locked loop (play, nightly 2026-11-24).
func _lands_on(screen: Vector2, key: int, margin: float) -> bool:
	for step: Vector2 in [Vector2.ZERO, Vector2(margin, 0.0), Vector2(-margin, 0.0),
			Vector2(0.0, margin), Vector2(0.0, -margin)]:
		var hit: BrickLattice.Hit = builder.lattice.raycast(
			camera.ray_origin(screen + step, CadCamera.MAIN), camera.ray_normal(screen + step, CadCamera.MAIN))
		if not hit.is_valid() or hit.brick_id != key:
			return false
	return true


## The middle of the corners of [param box], where [param at] stands, that
## are furthest from [param link]'s line (from its point, a ball's).
static func _far_end(at: Transform3D, box: AABB, link: Bodies.Link) -> Vector3:
	var way: Vector3 = link.axis.normalized() if link.axis != Vector3.ZERO else Vector3.ZERO
	var corners: Array[Vector3] = []
	var reach: Array[float] = []
	for n: int in 8:
		var corner: Vector3 = at * box.get_endpoint(n)
		var off: Vector3 = corner - link.point
		corners.append(corner)
		reach.append((off - way * off.dot(way)).length())
	var most: float = reach.max()
	var sum := Vector3.ZERO
	var count: int = 0
	for n: int in 8:
		if reach[n] >= most - 0.5:
			sum += corners[n]
			count += 1
	return sum / float(count)


## A joint this far short of where it was asked has stopped, in studs
## (MotionPlayer.SHORT_STUDS).
const SHORT_STUDS := 0.05


## What a turn drove along a rack, said: "the Technic Gear Rack 1 x 4
## (#170) slid 4.4 studs toward +x, and 23 parts with it", by a drag and by a
## motion (MotionPlayer). A session asked to turn the observatory's wheel was
## told only that the wheel turned 612°, and had to work out that the
## telescope slid. Empty when [param held] drives no rack, or its rack stood
## still.
static func slid_words(held: Grab) -> String:
	if held == null or held.linkage == null or held.bodies == null:
		return ""
	var out := PackedStringArray()
	for mesh: Racks.Pinion in held.linkage.racks:
		if not held.placed.has(mesh.rack) or not held.rest.has(mesh.rack):
			continue
		var moved: Vector3 = (held.placed[mesh.rack] as Transform3D).origin \
			- (held.rest[mesh.rack] as Transform3D).origin
		if moved.length() < SHORT_STUDS * BrickLattice.STUD:
			continue
		var with: int = 0
		for key: Variant in held.placed:
			if int(key) != mesh.rack and held.rest.has(key) and ((held.placed[key] as Transform3D).origin
					- (held.rest[key] as Transform3D).origin).distance_to(moved) < 0.5:
				with += 1
		out.append("%s slid %s studs %s%s" % [held.bodies._part_named(mesh.rack),
			Balance.studs(moved.length() / BrickLattice.STUD), toward(moved),
			(Language.count(with, ", and %d part with it", ", and %d parts with it") % with) if with > 0 else ""])
	return ", ".join(out)


## "toward +x", "up": the way [param moved] goes most.
static func toward(moved: Vector3) -> String:
	var most: int = moved.abs().max_axis_index()
	if most == Vector3.AXIS_Y:
		return "up" if moved.y > 0.0 else "down"
	return "toward %s%s" % ["+" if moved[most] > 0.0 else "-", "x" if most == Vector3.AXIS_X else "z"]
