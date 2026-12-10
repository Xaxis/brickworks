## Whether a model stands on what it stands on, by how much, and which stud
## joint gives first.
##
## Asked for by the owner (2026-10-13) after Claude told them "Brickworks
## checks that the parts connect, not physical balance… Neptune's arm still
## reaches about 18 studs past the base edge". The research, the numbers and
## their sources are docs/MECHANISMS.md §4; this is its phase S1.
##
## Tipping
## -------
## The support polygon is the convex hull of where the model touches the
## floor or its baseplate ([url]https://en.wikipedia.org/wiki/Support_polygon[/url]).
## The model stands while its centre of mass is over it, and the tipping
## margin is how far that point is from the nearest edge: positive inside,
## negative past it. The force-angle measure (Papadopoulos and Rey 1996) is
## the same edge weighed against how high the centre of mass stands: the tilt
## that carries it over the edge, so a tall model on a narrow base reads
## nearer tipping than a low one with the same margin. With gravity the only
## force, it is atan(margin / height).
##
## The fix, as a number: a mass m whose centre is d past an edge needs a
## counter-moment m·d, so a counterweight w a lever L inside the edge must
## have w·L ≥ m·d. [member Report.counterweight] is the least w that brings
## every pose back at least [constant SPARE] studs inside, placed where it
## does most good, and [member Report.widen] how far the base would have to
## grow instead.
##
## Stud joints
## -----------
## A stud joint holds a moment about the edge it would turn on by the
## rigid-plastic bound M = Σ F·dᵢ, each stud pulling F at its distance dᵢ
## from that edge (a 2x2 at 1 N a stud holds 3.2 N·cm). The LEGO Group keeps
## its clutch figure to itself ("the ideal strength's value must remain
## secret", The Secret Life of LEGO® Bricks, p. 22). Where a stud lets go is
## measured from what StableLego built (arXiv 2402.10711) and weighed here
## as it is built (src/dev/stabletruth_probe.gd, docs/RESEARCH.md unit 3):
## [constant ULTIMATE_N] into a part two studs wide or more, and more into
## one a stud wide ([constant ULTIMATE_ONE_WIDE_N]). The working load, the
## line past which the status bar calls a joint weak, is a margin under
## that, not a measure: 1 N a stud.
##
## What a joint carries is everything beyond it: the parts that come off with
## it. That is only well defined where the joint is the one thing holding
## them — a bridge in the graph of what holds what, grown from the floor — and
## those are the joints that fail: a cantilever's root, a tower's foot, a T on
## one stud, a part hung under another. A joint in a bonded wall shares its
## load with its neighbours by an amount statics alone cannot say, and is left
## to Stability's levels. The graph is the studs (Stability.stud_joints) and the
## pins, axles, clips, hinges and turntables (Joints), so an arm on a pin is
## carried by the stud joint under its pin; but only stud joints are checked,
## since a pin's friction torque has not been measured. A part that only
## touches another holds nothing: a touch is in the graph only where what it
## would carry stands on it ([method _stand_on_touches]).
##
## Poses
## -----
## [method measure] weighs the model as it stands and then each pose it is
## given: {"label": String, "transforms": brick id -> Transform3D} for the
## parts that pose moves. Today those are the Pose panel's animation or every
## joint swung through its reach (Poser.sweep); a mechanism's cycle
## (src/assembly/mechanism.gd, P1) will hand over its frames the same way.
## The worst is reported. The support polygon is the one the model stands on
## as it is, and a pose that would put a part through the floor is not one it
## can reach, so it is left out.
##
## Pure: it reads the bricks, the lattice and the library and changes none of
## them, so it can run on a worker as the design check does.
class_name Balance
extends RefCounted

## m/s².
const GRAVITY := 9.81
const MM_PER_LDU := 0.4
## A stud's working load, N: what the status bar holds a joint to, and calls
## it weak past. A margin, never measured; about half of where a stud lets
## go into a part two studs wide, a third into one a stud wide.
const ALLOWABLE_N := 1.0
## Where a stud lets go, N, levered about the edge it would turn on as
## [method _load] weighs it, into a part two studs wide or more: Tested lets
## a part fall past it. Measured against the structures StableLego built and
## saw stand or fall (stabletruth_probe): stairs of 2 x 4 bricks two studs
## on each, of 19 levels, which stood, needing 1.84 N a stud at their weakest
## joint, of 20, which came apart there at 2.06 N, and 200 g on stairs of 4
## levels, which came apart at 2.00 N. 3 N, the figure this was until then,
## read the 20 levels and the 200 g as standing.
const ULTIMATE_N := 1.92
## ...and into a part a stud wide: each stud is gripped at four points
## round it, not three as in a wider part's tube and walls, and they sit
## further from the edge it turns on. StableLego's contact points, levered as
## [method _load] levers a joint two studs deep (every joint their builds
## broke at), hold 1.6 times as much there. That puts it at 3.07 N, between
## what its stick of 1-wide bricks needed where it held, 2.93 N, and where it
## came apart, 3.21 N; at 1.92 N it read both sticks as coming apart. Both
## are 1.02 N a contact point on that layout, against StableLego's 0.98 N.
const ULTIMATE_ONE_WIDE_N := ULTIMATE_N * 1.6
## Within this of the lowest cell a part counts as standing on the floor, in
## cells: half a plate, so a tyre's rounded foot does and a chassis above it
## does not.
const ON_FLOOR := 2
## The ground's cell: the top of the floor where no baseplate is. On the grid
## and on no floor parts rest on the ground at y = 0 (ModelFloor), and what
## reaches under it is in it, as what is under a plate's top is in the
## plate: on the grid 6043-1's halberd, whose turned box reaches 7.7 LDU
## under its trebuchet, was the lowest course, and the status bar said the
## Dragon Defender leaned (setfloor, 2026-11-04).
const GROUND := 0
## What the advice leaves to spare, in studs: following it puts the centre
## of mass at least this far inside every edge.
const SPARE := 0.5
## A counterweight goes within twice this of the far edge, its middle this
## far in, in studs.
const WEIGHT_IN := 2.0
## A 2x4 brick, for saying a weight in bricks (BrickLink, 2026-10-13).
const BRICK_GRAMS := 2.32

## The part library: read on a worker, the version that work reads
## (PartLibrary.here). A drag's judge, prepared ahead on a worker, is held
## with the live library, so no version is kept past its reader
## (GrabDrag._adopt).
var library: PartLibrary:
	get:
		# A version given (the reading's own) is read as it is, and so is the
		# library on the main thread: no look-up at each part read.
		if _part_library == null or _part_library._live != null \
				or OS.get_thread_caller_id() == OS.get_main_thread_id():
			return _part_library
		return PartLibrary.here(_part_library)
	set(value):
		_part_library = value
var _part_library: PartLibrary
var lattice: BrickLattice
## Bricks that are the floor and not the model: the baseplate under it.
var floor_ids: Dictionary = {}
## Where each stud joint's studs are, and where each touch meets, by the
## pair's ids (Vector2i(lower, upper) -> [method _overlap]): kept from one
## weighing to the next when a caller hands the same dictionary to each, as
## Tested does weighing a model at every step. Comparing the two parts' boxes
## was most of a weighing: 2.6 s of 2.65 for 75060's 2,014 parts, many of
## them turned; and of weighing 42029-1 where it lay at the steps it tipped,
## 0.46 s each for its 40 touches.
var overlaps: Dictionary = {}
## What each brick is, by id ([part id, grams, the middle of its shape, its
## mesh, its sub-model's path, whether it has studs], or [] for one with no
## part to weigh): kept from one weighing to the next when a caller hands the
## same dictionary to each, as Tested does. Read afresh each step it was a
## quarter of weighing the castle's 2,497 parts at its 400 steps (2026-10-23).
var known: Dictionary = {}
## Parts that stand as the floor does (id -> true), for weighing only the
## part of a build that is not yet held fast (Tested.Weighing): each is held
## to the floor two ways or more by what always holds it (no touch), so no
## joint inside them is a bridge, and a bridge outside them carries what it
## would carry in the whole build. Weighed whole at each of its 1,420 steps,
## the Wizard's Tower took ten minutes, 0.6 s a step at its end (orthsteps212).
var rigid: Dictionary = {}
## The floor's cell, when the parts weighed are not the whole build: what is
## within ON_FLOOR of it stands on the floor, and the weighing goes on with
## no support polygon of its own (the caller has the whole build's).
var floor_cell: int = 0x7FFFFFFF
## The top cell of the floor the build stands on: a baseplate's, [member
## floor_ids]'s parts' unless the caller says, and the ground's ([constant
## GROUND]) with none. What is below it is in it, so a part sunk into it or
## a string hanging through it stands on it as the rest does: walk256's
## lighthouse was read as standing on the lowest bead of a slack mooring
## rope, which hung through its baseplate, and the status bar said it
## tipped 19 studs over.
var floor_top: int = 0x7FFFFFFF
## Once [method prepare] has read the joints, the parts held to the floor two
## ways or more by what always holds them, id -> true: what a caller may weigh
## as [member rigid] from then on. Found only when [member finds_core].
var finds_core: bool = false
var core: Dictionary = {}
## Where it touches the floor, when the caller knows it better than the
## parts' boxes do (support_of's {"hull", "floor_y", "grounded"}): a build
## weighed lying where it fell (Tested), whose boxes are of it standing.
var support: Dictionary = {}
## On a worker, what ends [method prepare] early when the main thread asks
## (WorkerTasks.Stop): it then returns false, and its reading is not kept.
## 42082-1's took three seconds, and the next model opened waited for them
## (corefix, 2026-10-31).
var stop: WorkerTasks.Stop = null
## The model swung as one (SwingTest): what [method weigh_moving] and [method
## ring_of] weigh with in place of gravity alone; null for a model held
## still, which every other weighing is.
var moving: Moving = null


## A model moving as one rigid body about a point that does not move, a
## child's shoulder (SwingTest), at one moment, all in the model's own frame.
## Each part is pulled by m·(g − a) at its middle, a the acceleration there
## (α × d + ω × (ω × d), d from the pivot): d'Alembert's sum, so a joint
## carries what is past it as it carries its weight held still. And each is
## turned by its own spin, −(I α + ω × I ω), I a solid box of its shape's
## size and weight.
class Moving extends RefCounted:
	## Gravity, m/s², the way it points in the model's frame at this moment.
	var gravity := Vector3(0.0, -GRAVITY, 0.0)
	## The point that does not move, LDU.
	var pivot := Vector3.ZERO
	## The spin, rad/s, and how fast it changes, rad/s², about the pivot.
	var spin := Vector3.ZERO
	var spin_rate := Vector3.ZERO

	## The pull on a gram at [param at] (LDU), m/s²: gravity less the
	## acceleration there.
	func pull_at(at: Vector3) -> Vector3:
		var d: Vector3 = (at - pivot) * (MM_PER_LDU / 1000.0)
		return gravity - (spin_rate.cross(d) + spin.cross(spin.cross(d)))

	## What a part of [param inertia] (kg·m², [method box]) is turned by
	## about its middle, N·LDU: −(I α + ω × I ω).
	func couple(inertia: Basis) -> Vector3:
		if spin == Vector3.ZERO and spin_rate == Vector3.ZERO:
			return Vector3.ZERO
		var torque: Vector3 = -(inertia * spin_rate + spin.cross(inertia * spin))
		return torque * (1000.0 / MM_PER_LDU)

	## A solid box's inertia about its middle, kg·m²: [param grams], [param
	## size] LDU across in its own frame, turned by [param basis].
	static func box(grams: float, basis: Basis, size: Vector3) -> Basis:
		var s: Vector3 = size * (MM_PER_LDU / 1000.0)
		var local := Basis.from_scale(Vector3(s.y * s.y + s.z * s.z, s.x * s.x + s.z * s.z,
			s.x * s.x + s.y * s.y) * (grams / 1000.0 / 12.0))
		var turn: Basis = basis.orthonormalized()
		return turn * local * turn.transposed()


## One stud joint and what it carries.
class JointLoad extends RefCounted:
	## The part on the side that would come off, and the part it is held by.
	var beyond: int = 0
	var held_by: int = 0
	var beyond_part: String = ""
	var held_part: String = ""
	var studs: int = 0
	## Everything past the joint, g.
	var grams: float = 0.0
	## About the edge it would turn on, N·cm, against what its studs hold
	## there at the working load and at the most.
	var moment: float = 0.0
	var capacity: float = 0.0
	var ultimate: float = 0.0
	## Straight off its studs, N: a part hung under another.
	var pull: float = 0.0
	var hangs: bool = false
	## moment / capacity: past 1 it is over the working load.
	var ratio: float = 0.0
	## The pose it was worst in; empty as it stands.
	var pose: String = ""
	var at: Vector3 = Vector3.ZERO
	## What makes it: "studs", or pins and axles (_pin_load): "axle" (one in
	## its axle hole), "two lines" (pins or axles not all on one line), and on
	## one line "friction pin" or "free pin" (no friction pin among them: a
	## pin without friction ridges, an axle in a round hole); and how many
	## pins and axles.
	var kind: String = "studs"
	var pins: int = 0
	## A friction joint weighed against what its kind was measured to hold
	## (PoseHold: "friction_pin", "technic_ball"), "" for any other. A posed
	## joint holds or droops, with no margin to design to: its working load
	## ([member capacity]) is where it lets go ([member ultimate]), what the
	## median one measured held, so past its working load, red, it droops.
	var hold: String = ""
	## What every one of its kind measured held, N·cm: past it a loose one
	## may droop, though the median holds.
	var loose: float = 0.0

	## Whether it droops: a friction joint turned past what one of its kind
	## holds.
	func droops() -> bool:
		return not hold.is_empty() and moment > ultimate

	## Whether a loose one of its kind would: past what every one measured
	## held, but not past the median's.
	func may_droop() -> bool:
		return not hold.is_empty() and moment > loose and moment <= ultimate

	## What it holds over what hangs on it: under 1 it droops.
	func share() -> float:
		return ultimate / moment if moment > 0.000001 else INF

	## What it is held on, in words: "on 4 studs", "on a friction pin", "on 2
	## frictionless pins or axles in a line".
	func held_on() -> String:
		if hold == PoseHold.TECHNIC_BALL:
			return "on a Technic ball joint"
		match kind:
			"studs":
				if studs == 0:
					return "on no stud"
				return Language.count(studs, "on %d stud", "on %d studs") % studs
			"axle":
				return "on an axle keyed in its hole"
			"two lines":
				return "on pins or axles on two lines"
			"friction pin":
				return "on %s" % ("a friction pin" if pins == 1 else "%d friction pins in a line" % pins)
		return "on %s" % ("a frictionless pin or axle" if pins == 1
			else "%d frictionless pins or axles in a line" % pins)

	## What it hangs from, in words, each a whole line every language says:
	## "hanging from no stud", "hanging from a friction pin". "hanging from"
	## put before held_on's words was "hanging from%s" to each language,
	## which took any line that begins so (langfix).
	func hung_from() -> String:
		if hold == PoseHold.TECHNIC_BALL:
			return "hanging from a Technic ball joint"
		match kind:
			"studs":
				if studs == 0:
					return "hanging from no stud"
				return "hanging from 1 stud" if studs == 1 else "hanging from %d studs" % studs
			"axle":
				return "hanging from an axle keyed in its hole"
			"two lines":
				return "hanging from pins or axles on two lines"
			"friction pin":
				return "hanging from a friction pin" if pins == 1 \
					else "hanging from %d friction pins in a line" % pins
		return "hanging from a frictionless pin or axle" if pins == 1 \
			else "hanging from %d frictionless pins or axles in a line" % pins

	## Whether nothing holds it against what it carries, so there is no
	## working load to divide its load by: a contact of no studs, or pins
	## with no friction ridges (or an axle in a round hole) on one line,
	## free to turn about it. Divided by nothing, a steering arm on its axle
	## read "0 studs carry about 3801304x" (drivereview F9, drvcheck A).
	func holds_nothing() -> bool:
		return (kind == "studs" and studs == 0) or kind == "free pin"


class Report extends RefCounted:
	var grams: float = 0.0
	## In the worst pose, LDU; and as it stands.
	var centre: Vector3 = Vector3.ZERO
	var rest_centre: Vector3 = Vector3.ZERO
	var floor_y: float = 0.0
	## Where it touches the floor, x and z in LDU, in order round the edge.
	var support: PackedVector2Array = PackedVector2Array()
	## Studs from the nearest edge, in the worst pose and as it stands:
	## positive inside, negative past it.
	var margin: float = 0.0
	var rest_margin: float = 0.0
	## That edge: its name ("front" is +z) and its two ends in LDU.
	var edge: String = ""
	var edge_ends: PackedVector2Array = PackedVector2Array()
	## The force-angle measure in the worst pose, degrees: the tilt that
	## carries the centre of mass over that edge.
	var tilt: float = 0.0
	## How many poses were weighed besides the model as it stands, how many
	## were left out as through the floor, and the worst one's label (empty
	## when the worst is as it stands).
	var poses: int = 0
	var unreachable: int = 0
	var worst_pose: String = ""
	var worst_index: int = -1
	## The least that brings every pose SPARE studs inside, g, and where it
	## goes; 0 when nothing is needed or nothing placed on the base would do.
	var counterweight: float = 0.0
	var counterweight_at: Vector2 = Vector2.ZERO
	var counterweight_where: String = ""
	## Or the base grown this many whole studs toward [member widen_toward].
	var widen: int = 0
	var widen_toward: String = ""
	## Bridge stud joints, most loaded first, each at its worst pose.
	var joints: Array = []
	## How many are past the working load.
	var over: int = 0
	## The friction joints whose hold nobody has measured (PoseHold: a small
	## ball, a click hinge, a hinge, a turntable, a clip), each alone holding
	## what is past it, as the model stands: {beyond, held_by, kind, grams,
	## moment}, its turning load in N·cm about its line, -1 where its line
	## is not known. Named, never weighed.
	var unweighed: Array = []
	## Parts the graph does not reach from the floor (held by something it
	## does not read): weighed, but in no joint.
	var adrift: int = 0
	## How each part no bridge stud joint holds is held, as View, Stress says
	## it (StressView): id -> "floor" for a part standing on the floor, "other"
	## for one a pin, an axle, a clip or a hinge alone holds, "rests" for one
	## standing on a touch alone, its weight over it, "tips off" for one on
	## touches alone with its weight past them, and "nothing" for one adrift.
	## A part held more than one way is in none of them.
	var held: Dictionary = {}
	## The pieces held by no joint that stand on touches alone, their weight
	## past where they touch, heaviest first: {"ids", "grams", "past" (studs;
	## a million for touches that make no area), "on" (the part under)}.
	var tipping: Array = []
	## Nothing in it touches anything: an empty model.
	var empty: bool = true

	func stands() -> bool:
		return not empty and margin >= 0.0

	func needs_help() -> bool:
		return not empty and margin < Balance.SPARE

	## Whether it stands, in a sentence a builder says, and what to do where
	## it needs it: the status bar's line (uxfixK, uxaudit6 item 6). Simulate
	## said "Stands, 15.4 studs inside the right edge (a 39° tilt tips it)
	## with Crank 273.92 turns in, its worst of 73 poses" there; the studs,
	## the tilt and the poses are [method words]' (Balance's fold, a session).
	func plain() -> String:
		# One sentence each, so each is one entry in a language's words.
		if empty:
			return "Nothing to weigh."
		if margin < 0.0:
			return "Tips over to the %s: add weight on the other side." % edge if counterweight > 0.0 \
				else "Tips over to the %s." % edge
		if needs_help():
			if counterweight > 0.0:
				return "Stands, only just: add weight on the other side."
			if widen > 0:
				return "Stands, only just: widen it to the %s." % widen_toward
			return "Stands, only just."
		return "Stands all the way round." if poses > 0 else "Stands."

	## Check stability's verdict on a model with nothing to fix (FixOffer's
	## line where Fix it would be, uxaudit8 #7): whether it stands and by how
	## much its weakest joint holds what hangs on it, then what the colours
	## drawn mean (BalanceMark: the floor's shape, the ring dropped from the
	## centre of weight, the parts tinted on joints carrying half or more).
	## "Stands." in the status bar's foot and a green plinth nobody explained
	## were the whole answer. One line of parts joined by " · ", as the status
	## line's are, each part one entry in a language's words.
	func verdict() -> String:
		if empty:
			return "Nothing to weigh."
		var said := PackedStringArray()
		# Most loaded first; a joint nothing levers carries nothing.
		var weakest: JointLoad = joints[0] if not joints.is_empty() else null
		var loaded: bool = weakest != null and weakest.ratio > 0.01 and not weakest.holds_nothing()
		if margin < 0.0:
			said.append("Tips over to the %s" % edge)
		elif needs_help():
			said.append("Stands, only just")
		elif loaded and poses > 0:
			said.append("Stands in every pose: its weakest joint holds %sx what hangs on it" % Balance.studs(
				1.0 / weakest.ratio))
		elif loaded:
			said.append("Stands: its weakest joint holds %sx what hangs on it" % Balance.studs(1.0 / weakest.ratio))
		elif poses > 0:
			said.append("Stands in every pose: no part hangs out past what holds it")
		else:
			said.append("Stands: no part hangs out past what holds it")
		if margin < Balance.SPARE:
			if counterweight > 0.0:
				said.append("add weight on the other side")
			elif widen > 0:
				said.append("widen it to the %s" % widen_toward)
		# What the floor shows, in the colour it is drawn (BalanceMark.colour).
		if support.size() >= 3:
			if margin < 0.0:
				said.append("red on the floor is what it stands on, and the ring, its centre of weight, is past its edge")
			elif needs_help():
				said.append("amber on the floor is what it stands on, and the ring, its centre of weight, is near its edge")
			else:
				said.append("green on the floor is what it stands on, and the ring its centre of weight")
		# And the parts tinted (Shell._tints), where any are.
		if loaded and weakest.ratio >= 0.5:
			said.append("parts in amber or red are on joints carrying half what they hold or more")
		return " · ".join(said)

	## The margin in plain words, for the person: the status bar's line, so
	## short enough to be read there whole.
	func words() -> String:
		if empty:
			return "Nothing to weigh."
		var out: String
		if margin >= 0.0:
			out = "Stands, %s studs inside the %s edge (a %d° tilt tips it)" % [
				Balance.studs(margin), edge, maxi(roundi(tilt), 0)]
		else:
			out = "Tips over, %s studs past the %s edge" % [Balance.studs(-margin), edge]
		if poses > 0:
			out += (" with %s, its worst of %d poses" % [worst_pose, poses + 1]
				if not worst_pose.is_empty() else " as it stands, its worst of %d poses" % (poses + 1))
		out += "."
		if counterweight > 0.0:
			out += Language.count(widen, " Add %d g (%d 2x4 bricks) %s, or widen it %d stud to the %s.",
				" Add %d g (%d 2x4 bricks) %s, or widen it %d studs to the %s.") % [
				ceili(counterweight), ceili(counterweight / Balance.BRICK_GRAMS),
				counterweight_where.replace("within %s studs of" % Balance.studs(
					Balance.WEIGHT_IN * 2.0), "near"), widen, widen_toward]
		elif needs_help() and widen > 0:
			out += Language.count(widen, " Widen it %d stud to the %s.", " Widen it %d studs to the %s.") % [
				widen, widen_toward]
		# Joints, not stud joints: a pin or an axle among them has no studs
		# (drvrecheck F4).
		# A friction joint that droops is over too, and said on its own, once.
		var droops: Array = PoseHold.drooping(self)
		var others: int = over - droops.size()
		if others > 0:
			out += Language.count(others, " %d joint overloaded, in red.", " %d joints overloaded, in red.") % others
		if droops.size() == 1:
			out += " 1 friction joint droops, in red, holding %d%% of what hangs on it." % PoseHold.percent(
				(droops[0] as JointLoad).share())
		elif droops.size() > 1:
			out += " %d friction joints droop, in red, the worst holding %d%% of what hangs on it." % [
				droops.size(), PoseHold.percent((droops[0] as JointLoad).share())]
		return out

	## How to make the joints past their working load hold, by their kind:
	## more studs only for those on studs; a pin tied in with a second off
	## its line, as Brace this asks (StressView.brace_words).
	func over_words() -> String:
		var on_studs: int = 0
		var on_pins: int = 0
		var on_balls: int = 0
		for one: JointLoad in joints:
			if one.ratio > 1.0:
				if one.kind == "studs":
					on_studs += 1
				elif one.hold == PoseHold.TECHNIC_BALL:
					on_balls += 1
				else:
					on_pins += 1
		var them: String = "it" if over == 1 else "them"
		if on_balls > 0 and on_studs == 0 and on_pins == 0:
			# A ball has no second line to tie it in by: it turns any way.
			return "brace %s, shorten or lighten what hangs on %s, or pose %s nearer upright" % [them, them, them]
		if on_pins == 0:
			return "brace %s, give %s more studs, or move weight back over what holds %s" % [them, them, them]
		if on_studs == 0:
			return "brace %s, tie %s in with a second pin off %s line, or move weight back over what holds %s" % [
				them, them, "its" if over == 1 else "their", them]
		return ("brace them, give those on studs more studs and tie those on pins in with a second "
			+ "pin off their line, or move weight back over what holds them")

	## The numbers for a Claude session (check_design), compact, with what to
	## do about them. [param namer] says a brick id the way the session
	## knows it.
	func said(namer: Callable = Callable()) -> String:
		if empty:
			return ""
		var lines := PackedStringArray()
		var where: String = "the %s edge %s" % [edge, Balance.edge_words(edge_ends)]
		var head: String
		if margin >= 0.0:
			head = "Balance: stands; centre of mass %s studs inside %s, force angle %d°" % [
				Balance.studs(margin), where, maxi(roundi(tilt), 0)]
		else:
			head = "Balance: TIPS OVER; centre of mass %s studs past %s, at x=%s z=%s" % [
				Balance.studs(-margin), where, Balance.studs(centre.x / BrickLattice.STUD),
				Balance.studs(centre.z / BrickLattice.STUD)]
		if poses > 0:
			head += ("; worst of %d poses: %s" % [poses + 1, worst_pose]
				if not worst_pose.is_empty() else "; worst of %d poses: as it stands" % (poses + 1))
			if not worst_pose.is_empty():
				head += " (as it stands: %s studs %s)" % [Balance.studs(absf(rest_margin)),
					"inside" if rest_margin >= 0.0 else "past"]
		lines.append(head + "; %.0f g." % grams)
		if counterweight > 0.0:
			lines.append(("To stand with %s studs to spare: add at least %d g (about %d 2x4 "
				+ "bricks) %s, centred x=%s z=%s, or widen the base %d stud%s toward the %s. "
				+ "Then check again.") % [Balance.studs(Balance.SPARE), ceili(counterweight),
				ceili(counterweight / Balance.BRICK_GRAMS), counterweight_where,
				Balance.studs(counterweight_at.x / BrickLattice.STUD),
				Balance.studs(counterweight_at.y / BrickLattice.STUD), widen,
				"" if widen == 1 else "s", widen_toward])
		elif needs_help() and widen > 0:
			lines.append("To stand with %s studs to spare: widen the base %d stud%s toward the %s." % [
				Balance.studs(Balance.SPARE), widen, "" if widen == 1 else "s", widen_toward])
		if not joints.is_empty():
			var shown := PackedStringArray()
			var name_of: Callable = namer
			if not name_of.is_valid():
				name_of = func(id: int) -> String: return "#%d" % id
			for one: JointLoad in joints.slice(0, 3):
				# Each joint by its kind (held_on): a pin or an axle has no
				# studs to count (drvcheck B).
				var who: String = "%s %s %s" % [str(name_of.call(one.beyond)),
					"hanging from" if one.hangs else "on", str(name_of.call(one.held_by))]
				var line: String
				if one.kind == "studs" and one.studs == 0:
					# No stud in contact: nothing to divide its load by.
					line = "%s with no stud in contact: nothing holds it there" % who
				elif one.holds_nothing():
					line = "%s %s: it turns with nothing holding it%s" % [who, one.held_on(),
						", %s N·cm about its line" % Balance.tidy(one.moment) if one.moment > 0.0 else ""]
				elif is_inf(one.capacity):
					line = "%s %s: it does not turn there" % [who, one.held_on()]
				elif not one.hold.is_empty():
					# A friction joint against what its kind was measured to hold.
					line = "%s %s: %s N·cm; the median one measured holds %s, the loosest %s: %s, it %s" % [
						who, one.held_on(), Balance.tidy(one.moment), Balance.tidy(one.ultimate),
						Balance.tidy(one.loose), "DROOPS" if one.droops() else (
							"may droop" if one.may_droop() else "holds"), PoseHold.share_words(one.share())]
				else:
					line = "%s %s: %s N·cm against %s (%sx; lets go at %s)" % [who, one.held_on(),
						Balance.tidy(one.moment), Balance.tidy(one.capacity), Balance.tidy(one.ratio),
						Balance.tidy(one.ultimate)]
				if one.hangs:
					line += ", pulled %s N" % Balance.tidy(one.pull)
				if not one.pose.is_empty():
					line += ", %s" % one.pose
				shown.append(line)
			# What a stud holds said only where one of them is on studs.
			var studded: bool = joints.slice(0, 3).any(func(one: JointLoad) -> bool:
				return one.kind == "studs" and one.studs > 0)
			lines.append("Most loaded joints%s: " % ((" (%s N a stud working; it lets go at %s N, "
				+ "%s N into a part a stud wide)") % [Balance.tidy(ALLOWABLE_N),
					Balance.tidy(ULTIMATE_N), Balance.tidy(ULTIMATE_ONE_WIDE_N)] if studded else "")
				+ "; ".join(shown) + ".")
			if over > 0:
				lines.append("%d past the working load: %s." % [over, over_words()])
		var hold_lines: String = PoseHold.pose_words(self, namer if namer.is_valid()
			else func(id: int) -> String: return "#%d" % id, 8)
		if not hold_lines.is_empty():
			lines.append("Pose: " + hold_lines.replace("\n  ", " ").replace("\n", " "))
		return "\n".join(lines)


## A number of studs as said: one decimal, no trailing ".0".
static func studs(value: float) -> String:
	var rounded: float = snappedf(value, 0.1)
	if is_equal_approx(rounded, roundf(rounded)):
		return "%d" % roundi(rounded)
	return "%.1f" % rounded


static func tidy(value: float) -> String:
	if absf(value) >= 10.0:
		return "%.0f" % value
	if absf(value) >= 1.0:
		return "%.1f" % value
	return "%.2f" % value


## An edge's ends as a session reads them: "(z=8)" when it runs along x.
static func edge_words(ends: PackedVector2Array) -> String:
	if ends.size() < 2:
		return ""
	var a: Vector2 = ends[0] / BrickLattice.STUD
	var b: Vector2 = ends[1] / BrickLattice.STUD
	if absf(a.y - b.y) < 0.05:
		return "(z=%s)" % studs(a.y)
	if absf(a.x - b.x) < 0.05:
		return "(x=%s)" % studs(a.x)
	return "(x=%s z=%s to x=%s z=%s)" % [studs(a.x), studs(a.y), studs(b.x), studs(b.y)]


## Which edge a way out is: +z the front, +x the right.
static func edge_name(way: Vector2) -> String:
	if way.length() < 0.0001:
		return "nearest"
	var degrees: float = rad_to_deg(atan2(way.y, way.x))
	var names: Array = ["right", "front-right", "front", "front-left", "left",
		"back-left", "back", "back-right"]
	var sector: int = posmod(roundi(degrees / 45.0), 8)
	return names[sector]


## The way over [param edge] (edge_name's) a model tips, as said: "to the
## left". Each its own words, whole, so a language says it as a way to go,
## not as an edge's name: an edge's "left" is the bord gauche and the borde
## izquierdo, and tipped over to it the model "bascule vers gauche" and "se
## vuelca hacia izquierdo" (drvcheck3 W). "vers la gauche", "hacia la
## izquierda" now.
const TOWARD: Dictionary = {"left": "to the left", "right": "to the right", "front": "to the front",
	"back": "to the back", "front-left": "to the front-left", "front-right": "to the front-right",
	"back-left": "to the back-left", "back-right": "to the back-right"}


static func toward(edge: String) -> String:
	return str(TOWARD.get(edge, "to the %s" % edge))


static func opposite(name: String) -> String:
	var swap: Dictionary = {"front": "back", "back": "front", "left": "right",
		"right": "left"}
	var parts: PackedStringArray = name.split("-")
	for n: int in parts.size():
		parts[n] = swap.get(parts[n], parts[n])
	return "-".join(parts)


# -- weighing ------------------------------------------------------------------


## The model's parts, as [method measure] reads them.
var _ids := PackedInt64Array()
var _parts: Array[String] = []
var _mass := PackedFloat64Array()
## The grams of the parts read whose shape is not to hand (a reader on a
## worker, before it has loaded): in the weight, from the catalogue, though
## not in the balance, which needs a part's shape to place it.
var _unshaped_grams: float = 0.0
var _middle: Array[Vector3] = []
var _rest: Array[Transform3D] = []
## Each part's geometry, for how low a pose takes it (Lbm.PartMesh.lowest_at).
var _meshes: Array[Lbm.PartMesh] = []
## The sub-model each is in (Assemblies.path_of), for what holds it otherwise.
var _paths: Array[String] = []
## Whether each has studs: 1 or 0.
var _studded := PackedByteArray()
var _index_of: Dictionary = {}
## The graph: node per part and one for the floor, edges both ways.
var _edge_a := PackedInt32Array()
var _edge_b := PackedInt32Array()
var _edge_stud := PackedByteArray()
## For a stud edge, which end is the lower: the one with the studs.
var _edge_lower := PackedInt32Array()
## Stud joints whose studs point sideways or down, by pair
## (Stability.stud_joints' "sideways"): where their studs are.
var _sideways: Dictionary = {}
var _adjacent: Array = []
## Depth-first from the floor: each node's parent, its parent edge, and the
## nodes in the order they were reached.
var _parent := PackedInt32Array()
var _reached := PackedInt32Array()
## The stud joints that are bridges, each {edge, child, lower, upper,
## centre, normal, studs: PackedVector3Array, corners: PackedVector3Array}
## at the model as it stands.
var _bridges: Array = []
var _hull := PackedVector2Array()
var _floor_y: float = 0.0


## Weigh [param bricks] as they stand and in each of [param poses], and say
## how it stands at the worst. [param links] are pairs of brick ids held by
## something other than studs — a pin, an axle, a clip, a hinge, a sticker's
## glue, a string's braids — when the caller has them already (the design
## check does); found here otherwise. [param contacts] is what rests on
## what (Stability.contacts) in a model these bricks are part of, read once
## for many of its parts weighed in turn (BrickifySteps: each step's partial
## build); worked out here otherwise.
func measure(bricks: Array, poses: Array = [], links: Variant = null,
		contacts: Dictionary = {}) -> Report:
	return _measured(poses, prepare(bricks, links, contacts))


## [method measure] as it stands, its reading a slice a frame
## ([method prepare_paced]), from [param contacts] the caller read: the weigh's
## margins where there are no threads (Stability.check_stepped), in one frame
## 2 to 3 s of Orthanc's Check stability and Stress (paceweigh).
func measure_paced(bricks: Array, contacts: Dictionary, paced: FramePace) -> Report:
	pace = paced
	var ready: bool = await _prepare(bricks, null, contacts)
	pace = null
	return _measured([], ready)


## [method measure] once its reading is done ([param ready]: whether there is
## anything to stand), as it stands and in [param poses].
func _measured(poses: Array, ready: bool) -> Report:
	var report := Report.new()
	report.grams = _weight()
	if not ready:
		return report
	report.empty = false
	report.support = _hull
	report.floor_y = _floor_y

	# As it stands, then each pose.
	var weighed: Array = []         ## [centre, margin, edge index, ...] per pose
	var worst_at: Dictionary = {}   ## joint index -> JointLoad
	var began: int = Time.get_ticks_usec()
	var rest: Dictionary = _weigh({}, "", worst_at)
	FrameLaps.add(&"balance.weigh", began)
	report.unweighed = rest["unweighed"]
	weighed.append(rest)
	report.rest_centre = rest["centre"]
	report.rest_margin = float(rest["margin"]) / BrickLattice.STUD
	var worst: Dictionary = rest
	for n: int in poses.size():
		var pose: Dictionary = poses[n]
		var placed: Dictionary = pose.get("transforms", {})
		if _through_floor(placed):
			report.unreachable += 1
			continue
		report.poses += 1
		# A ball is weighed as the model stands: it holds the pose it is put
		# in, and a sweep through its reach is no pose it is left in.
		var here: Dictionary = _weigh(placed, str(pose.get("label", "pose %d" % (n + 1))), worst_at,
			false)
		weighed.append(here)
		if float(here["margin"]) < float(worst["margin"]):
			worst = here
			report.worst_index = n
	report.centre = worst["centre"]
	report.margin = float(worst["margin"]) / BrickLattice.STUD
	report.edge = worst["edge"]
	report.edge_ends = worst["ends"]
	report.tilt = worst["tilt"]
	report.worst_pose = worst["label"]

	for one: Variant in worst_at.values():
		report.joints.append(one)
	report.joints.sort_custom(func(a: JointLoad, b: JointLoad) -> bool:
		return a.ratio > b.ratio)
	for one: JointLoad in report.joints:
		if one.ratio > 1.0:
			report.over += 1
	for n: int in _ids.size():
		if _parent[n] == -2:
			report.adrift += 1
			report.held[_ids[n]] = "nothing"
	for n: Variant in _held_otherwise:
		report.held[_ids[int(n)]] = "other"
	for n: Variant in _held_resting:
		report.held[_ids[int(n)]] = "rests"
	for one: Array in _tipping:
		var ids: Array = []
		var grams: float = 0.0
		for n: int in one[0]:
			ids.append(_ids[n])
			grams += _mass[n]
			report.held[_ids[n]] = "tips off"
		report.tipping.append({"ids": ids, "grams": grams,
			"past": float(one[1]) / BrickLattice.STUD if is_finite(float(one[1])) else 1000000.0,
			"on": _ids[int(one[2])] if int(one[2]) >= 0 else 0})
	report.tipping.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["grams"]) > float(b["grams"]))
	# The floor, too, is joined to what stands on it by no stud joint.
	for n: Variant in _grounded:
		report.held[_ids[int(n)]] = "floor"

	if report.margin < SPARE and floor_cell == 0x7FFFFFFF:
		_advise(report, weighed, worst)
	return report


## Read [param bricks] and the joints between them once, so that poses can
## then be weighed one at a time as they come ([method weigh_pose]): a part
## being dragged about its joint (GrabDrag), weighed every frame. False for a
## model with nothing to stand on.
func prepare(bricks: Array, links: Variant = null, contacts: Dictionary = {}) -> bool:
	# A coroutine only where it is paced ([method prepare_paced]): with no
	# [member pace] it never waits, so it is done when the call returns.
	return bool(call(&"_prepare", bricks, links, contacts))


## [method prepare] a slice a frame on the window's own thread, where there
## are no threads (GrabDrag._read_paced): its joints were 0.15 s of one frame
## on the corner shop after every edit and 2.9 s on Orthanc (paceweigh). The
## frame given back whenever [param paced]'s slice is spent; ended early by
## [member stop] as [method prepare] is.
func prepare_paced(bricks: Array, paced: FramePace) -> bool:
	pace = paced
	var ready: bool = await _prepare(bricks, null, {})
	pace = null
	return ready


## Where it is read a slice a frame ([method prepare_paced]): the slices.
var pace: FramePace = null


## The frame given back, [member pace]'s slice spent: whether it was stopped
## meanwhile, and so ends here.
func _paused() -> bool:
	await pace.next()
	return _stopping()


func _prepare(bricks: Array, links: Variant, contacts: Dictionary) -> bool:
	var reading: int = Time.get_ticks_usec()
	_read(bricks)
	FrameLaps.add(&"balance.read", reading)
	if _ids.is_empty():
		return false
	var graph: Dictionary = contacts
	var boxes: Dictionary = {}
	reading = Time.get_ticks_usec()
	if contacts.is_empty():
		var judge := Stability.new()
		judge.library = library
		judge.lattice = lattice
		if stop != null:
			judge.stop = stop
		var model: Array = []
		for item: Variant in bricks:
			var brick: BrickWorld.Brick = item
			if _index_of.has(brick.id):
				model.append(brick)
		if pace != null:
			# What rests on what a part at a time (Stability.Contacts), as
			# Stability.contacts reads it in one go.
			var read: Stability.Contacts = Stability.Contacts.new(judge, model)
			while not read.step(Time.get_ticks_usec() + Stability.step_us()):
				if await _paused():
					return false
			graph = read.graph()
		else:
			graph = judge.contacts(model)
		boxes = graph["boxes"]
	else:
		# Only these bricks' boxes: what they stand on is the lowest of them.
		var all: Dictionary = contacts["boxes"]
		for id: int in _ids:
			if all.has(id):
				boxes[id] = all[id]
	var top: int = floor_top
	if top == 0x7FFFFFFF and not floor_ids.is_empty():
		top = top_of(bricks.filter(func(item: Variant) -> bool:
			return floor_ids.has((item as BrickWorld.Brick).id)), contacts.get("boxes", {}))
	FrameLaps.add(&"balance.contacts", reading)
	reading = Time.get_ticks_usec()
	_ground(boxes, top if top != 0x7FFFFFFF else GROUND)
	FrameLaps.add(&"balance.ground", reading)
	if (_hull.size() < 3 and floor_cell == 0x7FFFFFFF) or _stopping():
		return false
	if pace != null and pace.due() and await _paused():
		return false
	var began: int = Time.get_ticks_usec()
	# Paced, a few joints at a time (Stability._stud_joints), kept with the
	# contacts as stud_joints keeps them.
	var joints: Dictionary = await Stability._stud_joints(graph, library, lattice, true, pace) \
		if pace != null else Stability.stud_joints(graph, library, lattice)
	FrameLaps.add(&"balance.stud_joints", began)
	if _stopping():
		return false
	if pace != null and pace.due() and await _paused():
		return false
	began = Time.get_ticks_usec()
	Stability.beside(graph, library, lattice)
	FrameLaps.add(&"balance.beside", began)
	if _stopping():
		return false
	_sideways = joints["sideways"]
	if pace != null and pace.due() and await _paused():
		return false
	began = Time.get_ticks_usec()
	var linked: Array = links if links != null else _links()
	FrameLaps.add(&"balance.links", began)
	if _stopping():
		return false
	if pace != null and pace.due() and await _paused():
		return false
	began = Time.get_ticks_usec()
	_join(joints, linked)
	_grow()
	if finds_core:
		_find_core()
	FrameLaps.add(&"balance.join_grow", began)
	if _stopping():
		return false
	if pace != null and pace.due() and await _paused():
		return false
	began = Time.get_ticks_usec()
	await _stand_on_touches(boxes)
	FrameLaps.add(&"balance.touches", began)
	if _stopping():
		return false
	if pace != null and pace.due() and await _paused():
		return false
	began = Time.get_ticks_usec()
	_find_bridges(boxes)
	FrameLaps.add(&"balance.bridges", began)
	return not _stopping()


## Whether [member stop] has been asked.
func _stopping() -> bool:
	return stop != null and stop.asked()


## One pose weighed against what [method prepare] read: the parts [param
## placed] names (brick id -> Transform3D) where it puts them, the rest
## where they stand. The margin, the edge and each stud joint's load in that
## pose alone; no advice, which is for a whole motion.
func weigh_pose(placed: Dictionary, label: String = "") -> Report:
	var report := Report.new()
	if _ids.is_empty() or _hull.size() < 3 and floor_cell == 0x7FFFFFFF:
		return report
	report.empty = false
	report.support = _hull
	report.floor_y = _floor_y
	report.grams = _weight()
	var worst_at: Dictionary = {}
	var here: Dictionary = _weigh(placed, label, worst_at)
	report.unweighed = here["unweighed"]
	report.centre = here["centre"]
	report.rest_centre = here["centre"]
	report.margin = float(here["margin"]) / BrickLattice.STUD
	report.rest_margin = report.margin
	report.edge = here["edge"]
	report.edge_ends = here["ends"]
	report.tilt = here["tilt"]
	for one: Variant in worst_at.values():
		report.joints.append(one)
	report.joints.sort_custom(func(a: JointLoad, b: JointLoad) -> bool:
		return a.ratio > b.ratio)
	for one: JointLoad in report.joints:
		if one.ratio > 1.0:
			report.over += 1
	return report


## Each joint's load with the model swung as [member moving] has it at one
## moment, once [method prepare] has read the joints (SwingTest): what is
## past a joint pulls it with F = Σ mᵢ(g − aᵢ) and turns it by Σ (rᵢ − J) ×
## mᵢ(g − aᵢ) + Σ cᵢ, each part where it stands. The joints alone, as
## [method weigh_pose] weighs them; no margin, no advice.
func weigh_moving(label: String = "") -> Report:
	var report := Report.new()
	if _ids.is_empty() or moving == null:
		return report
	report.empty = false
	report.grams = _weight()
	var count: int = _ids.size()
	var sum_m := PackedFloat64Array()
	sum_m.resize(count + 1)
	var force: Array[Vector3] = []
	force.resize(count + 1)
	force.fill(Vector3.ZERO)
	var turning: Array[Vector3] = []
	turning.resize(count + 1)
	turning.fill(Vector3.ZERO)
	var spun: Array[Basis] = _spin_inertia()
	for n: int in count:
		var middle: Vector3 = _rest[n] * _middle[n]
		var pulled: Vector3 = moving.pull_at(middle) * (_mass[n] / 1000.0)
		sum_m[n] = _mass[n]
		force[n] = pulled
		turning[n] = middle.cross(pulled) + moving.couple(spun[n])
	for k: int in range(_reached.size() - 1, -1, -1):
		var v: int = _reached[k]
		var p: int = _parent[v]
		if p >= 0 and p < count:
			sum_m[p] += sum_m[v]
			force[p] += force[v]
			turning[p] += turning[v]
	var still := Transform3D.IDENTITY
	for b: int in _bridges.size():
		var bridge: Dictionary = _bridges[b]
		var child: int = bridge["child"]
		var grams: float = sum_m[child]
		if grams <= 0.0:
			continue
		var sums: Array = [force[child], turning[child]]
		var one: JointLoad
		if bridge.has("hold"):
			one = _hold_load(bridge, still, grams, Vector3.ZERO, sums)
		elif bridge.has("pins"):
			one = _pin_load(bridge, still, grams, Vector3.ZERO, sums)
		else:
			one = _load(bridge, still, grams, Vector3.ZERO, sums)
		one.pose = label
		report.joints.append(one)
	report.joints.sort_custom(func(a: JointLoad, b: JointLoad) -> bool:
		return a.ratio > b.ratio)
	for one: JointLoad in report.joints:
		if one.ratio > 1.0:
			report.over += 1
	return report


## Each part's own inertia (Moving.box), by its index, worked out once for
## the parts read: the same at every moment of a swing.
func _spin_inertia() -> Array[Basis]:
	if _inertia_ids != _ids:
		_inertia.clear()
		for n: int in _ids.size():
			_inertia.append(Moving.box(_mass[n], _rest[n].basis, _meshes[n].bounds.size))
		_inertia_ids = _ids.duplicate()
	return _inertia


var _inertia: Array[Basis] = []
var _inertia_ids := PackedInt64Array()


## What the parts read weigh: every part the catalogue knows, its shape
## to hand or not. Summed from the shapes alone, a part read before its shape
## came was in no weight: the same model weighed less on a worker that had
## not loaded it (docs/APP_UX6.md, weighsure).
func _weight() -> float:
	var grams: float = _unshaped_grams
	for n: int in _mass.size():
		grams += _mass[n]
	return grams


func _read(bricks: Array) -> void:
	_ids = PackedInt64Array()
	_parts.clear()
	_mass = PackedFloat64Array()
	_unshaped_grams = 0.0
	_middle.clear()
	_rest.clear()
	_meshes.clear()
	_paths.clear()
	_index_of.clear()
	_studded = PackedByteArray()
	for item: Variant in bricks:
		var brick: BrickWorld.Brick = item
		if floor_ids.has(brick.id) or _index_of.has(brick.id):
			continue
		var it: Array = known.get(brick.id, [])
		if it.is_empty() or it[0] != brick.part_id:
			var info: PartLibrary.PartInfo = library.parts.get(brick.part_id)
			var part: Lbm.PartMesh = library.mesh_for(brick.part_id)
			if info != null and part == null:
				_unshaped_grams += Stability.grams(info)
			if info == null or part == null:
				continue
			# Weighed at the middle of its shape, as Stability does: LDraw
			# puts a part's origin on top of its body.
			it = [brick.part_id, Stability.grams(info), part.bounds.get_center(), part,
				Assemblies.path_of(brick), info.stud_count > 0]
			known[brick.id] = it
		_index_of[brick.id] = _ids.size()
		_ids.append(brick.id)
		_parts.append(brick.part_id)
		_mass.append(float(it[1]))
		_middle.append(it[2])
		_rest.append(brick.transform)
		_meshes.append(it[3])
		_paths.append(it[4])
		_studded.append(1 if it[5] else 0)


## Where it touches the floor: every box within ON_FLOOR of the lowest cell
## of the model, or of the top of the floor [param top] under it, and the
## hull round them.
func _ground(boxes: Dictionary, top: int = 0x7FFFFFFF) -> void:
	var found: Dictionary = support if not support.is_empty() \
		else Balance.support_of(boxes, floor_cell, top)
	_hull = found["hull"]
	_floor_y = found["floor_y"]
	_grounded = {}
	for id: Variant in found["grounded"]:
		_grounded[_index_of[int(id)]] = true


var _grounded: Dictionary = {}


## Where a model touches the floor, from its parts' boxes (id -> boxes, the
## floor's own left out): every box within ON_FLOOR of the lowest cell, and
## the hull round them. {"hull": x and z in LDU in order round it,
## "floor_y": LDU, "grounded": id -> true for each part touching}. [param
## lowest] is the floor's cell when these are not the whole build; [param
## floor_top] the top of the floor they stand on ([member floor_top]), when
## they stand on one: no part below it is the floor.
static func support_of(boxes: Dictionary, lowest: int = 0x7FFFFFFF,
		floor_top: int = 0x7FFFFFFF) -> Dictionary:
	if lowest == 0x7FFFFFFF:
		for id: Variant in boxes:
			var packed: PackedInt32Array = boxes[id]
			for at: int in range(0, packed.size(), 6):
				lowest = mini(lowest, packed[at + 1])
		if floor_top != 0x7FFFFFFF and lowest != 0x7FFFFFFF and lowest < floor_top:
			lowest = floor_top
	var grounded: Dictionary = {}
	if lowest == 0x7FFFFFFF:
		return {"hull": PackedVector2Array(), "floor_y": 0.0, "grounded": grounded}
	var points := PackedVector2Array()
	for id: Variant in boxes:
		var packed: PackedInt32Array = boxes[id]
		for at: int in range(0, packed.size(), 6):
			if packed[at + 1] > lowest + ON_FLOOR:
				continue
			grounded[id] = true
			var x0: float = packed[at] * BrickLattice.CELL
			var z0: float = packed[at + 2] * BrickLattice.CELL
			var x1: float = packed[at + 3] * BrickLattice.CELL
			var z1: float = packed[at + 5] * BrickLattice.CELL
			points.append_array([Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1),
				Vector2(x0, z1)])
	var hull: PackedVector2Array = Geometry2D.convex_hull(points)
	if hull.size() > 1 and hull[0].is_equal_approx(hull[hull.size() - 1]):
		hull.resize(hull.size() - 1)
	return {"hull": hull, "floor_y": lowest * BrickLattice.CELL, "grounded": grounded}


## The top cell of [param bricks], the floor's parts, by their boxes ([param
## boxes] where it has them, read off each part's shape otherwise): what
## [member floor_top] is for a build standing on them, or unset for none.
func top_of(bricks: Array, boxes: Dictionary = {}) -> int:
	var shapes := Stability.new()
	shapes.library = library
	var top: int = 0x7FFFFFFF
	for item: Variant in bricks:
		var brick: BrickWorld.Brick = item
		var packed: PackedInt32Array = boxes[brick.id] if boxes.has(brick.id) \
			else shapes._derive_boxes(brick)
		for at: int in range(0, packed.size(), 6):
			top = packed[at + 4] if top == 0x7FFFFFFF else maxi(top, packed[at + 4])
	return top


## Pairs held by pins, axles, clips, hinges and turntables, and by glue and
## by being one thing (Joints.held_otherwise), as the design check joins them.
func _links() -> Array:
	var entries: Array = []
	for n: int in _ids.size():
		entries.append([_ids[n], _rest[n], library.mesh_for(_parts[n]), _parts[n], _paths[n]])
	var out: Array = []
	# The pins and axles by their lines, kept for weighing a joint they alone
	# make (_pin_load), and given to both_ways rather than found again.
	var lines: Array = Joints.through(entries)
	_pin_lines.clear()
	for one: Array in lines:
		var key := Vector2i(mini(int(one[0]), int(one[1])), maxi(int(one[0]), int(one[1])))
		var listed: Array = _pin_lines.get(key, [])
		listed.append([str(one[2]), one[3], one[4], int(one[0])])
		_pin_lines[key] = listed
	for held: Dictionary in [Joints.both_ways(entries, lines), Joints.rounds(entries, false),
			Joints.held_otherwise(entries, library)]:
		for one: Variant in held:
			for other: Variant in held[one]:
				out.append([int(one), int(other)])
	return out


## The graph: a node per part and one for the floor, an edge for each pair
## studs join ([param joints], Stability.stud_joints), each pair [param
## links] names and each part on the floor. A pair seated one in the other
## (joints' "seated") is joined but by no stud joint: a cone threaded on an
## antenna carries its weight to it, but it has no studs to weigh. Left out,
## 8466-1's 1,197 parts were in no joint, held by pins nothing reads. So is
## a pair the lift reads only across covers that overlap (joints'
## "overlapped"), held by its pin, axle, hinge or turntable, or seated: as
## stud joints, a Technic beam on its pin was 9.6 times its working load on
## 8272-1 and an axle in a motorcycle's wheel 150 times on 42036-1.
func _join(joints: Dictionary, links: Array) -> void:
	var count: int = _ids.size()
	_edge_a = PackedInt32Array()
	_edge_b = PackedInt32Array()
	_edge_stud = PackedByteArray()
	_edge_lower = PackedInt32Array()
	_adjacent.clear()
	for _n: int in count + 1:
		_adjacent.append([])
	var seen: Dictionary = {}
	var under: Dictionary = joints["under"]
	var overlapped: Dictionary = joints["overlapped"]
	# And so is a pair whose part under has no studs: the lift stood one on
	# the other, and no stud grips. 10264-1's Technic axle through a cross block
	# was weighed as 7.4 g on one stud, past its working load (2026-10-22).
	for key: int in joints["studs"]:
		var one: int = key >> 32
		var other: int = key & 0xFFFFFFFF
		if _index_of.has(one) and _index_of.has(other):
			var lower: int = _index_of[int(under[key])]
			var by_studs: bool = not overlapped.has(key) and _studded[lower] == 1
			_add_edge(seen, count, int(_index_of[one]), int(_index_of[other]), by_studs,
				lower if by_studs else -1)
	# A pair that only touches (joints' "beside": a face on a face, turned
	# covers side by side) holds nothing: kept aside, for what stands on it
	# ([method _stand_on_touches]).
	var touching: Dictionary = joints["beside"]
	var resting: Dictionary = joints.get("resting", {})
	_touches.clear()
	_touch_seen = seen
	for key: int in joints["seated"]:
		var one: int = key >> 32
		var other: int = key & 0xFFFFFFFF
		if not _index_of.has(one) or not _index_of.has(other):
			continue
		if touching.has(key):
			var low: int = int(resting.get(key, -1))
			_touches.append([int(_index_of[one]), int(_index_of[other]),
				int(_index_of[low]) if _index_of.has(low) else -1])
			continue
		_add_edge(seen, count, int(_index_of[one]), int(_index_of[other]), false, -1)
	for pair: Array in links:
		if _index_of.has(int(pair[0])) and _index_of.has(int(pair[1])):
			_add_edge(seen, count, int(_index_of[int(pair[0])]), int(_index_of[int(pair[1])]), false, -1)
	for n: Variant in _grounded:
		_add_edge(seen, count, int(n), count, false, -1)


## The edge between nodes [param a] and [param b] of the graph [method _join]
## builds, once ([param seen]: the pair's key -> its edge), a stud joint when
## either time says so.
func _add_edge(seen: Dictionary, count: int, a: int, b: int, stud: bool, lower: int) -> void:
	if a == b:
		return
	var key: int = mini(a, b) * (count + 1) + maxi(a, b)
	if seen.has(key):
		var e: int = seen[key]
		if stud and _edge_stud[e] == 0:
			_edge_stud[e] = 1
			_edge_lower[e] = lower
		return
	var e: int = _edge_a.size()
	seen[key] = e
	_edge_a.append(a)
	_edge_b.append(b)
	_edge_stud.append(1 if stud else 0)
	_edge_lower.append(lower if stud else -1)
	(_adjacent[a] as Array).append(e)
	(_adjacent[b] as Array).append(e)


## Depth first from the floor, without recursion: each node's parent and
## low point, and the bridges, which are the edges nothing else spans.
var _bridge_edges: Dictionary = {}


func _grow() -> void:
	var count: int = _ids.size()
	var ground: int = count
	var found := PackedInt32Array()
	found.resize(count + 1)
	found.fill(-1)
	var low := PackedInt32Array()
	low.resize(count + 1)
	_parent = PackedInt32Array()
	_parent.resize(count + 1)
	_parent.fill(-2)
	var by_edge := PackedInt32Array()
	by_edge.resize(count + 1)
	by_edge.fill(-1)
	var next := PackedInt32Array()
	next.resize(count + 1)
	_reached = PackedInt32Array()
	_bridge_edges.clear()
	var clock: int = 0
	found[ground] = clock
	low[ground] = clock
	_parent[ground] = -1
	var stack := PackedInt32Array([ground])
	# The parts that stand as the floor are reached with it, as one with it.
	if not rigid.is_empty():
		for n: int in count:
			if rigid.has(_ids[n]):
				found[n] = clock
				low[n] = clock
				_parent[n] = ground
				_reached.append(n)
				stack.append(n)
	clock += 1
	while not stack.is_empty():
		var v: int = stack[stack.size() - 1]
		var mine: Array = _adjacent[v]
		if next[v] < mine.size():
			var e: int = int(mine[next[v]])
			next[v] += 1
			if e == by_edge[v]:
				continue
			var w: int = _edge_b[e] if _edge_a[e] == v else _edge_a[e]
			if found[w] == -1:
				found[w] = clock
				low[w] = clock
				clock += 1
				_parent[w] = v
				by_edge[w] = e
				_reached.append(w)
				stack.append(w)
			else:
				low[v] = mini(low[v], found[w])
		else:
			stack.resize(stack.size() - 1)
			var p: int = _parent[v]
			if p >= 0:
				low[p] = mini(low[p], low[v])
				if low[v] > found[p]:
					_bridge_edges[by_edge[v]] = v


## What [member core] says, from the tree [method _grow] grew of the joints
## alone: the parts no bridge stands between and the floor.
func _find_core() -> void:
	core.clear()
	var count: int = _ids.size()
	var past: Dictionary = {}
	for e: Variant in _bridge_edges:
		past[_bridge_edges[e]] = true
	var inside := PackedByteArray()
	inside.resize(count + 1)
	inside[count] = 1
	# Reached in turn: each after the part it was reached from.
	for v: int in _reached:
		var p: int = _parent[v]
		if p >= 0 and inside[p] == 1 and not past.has(v):
			inside[v] = 1
			core[_ids[v]] = true


## Pairs that only touch ([method _join]): [one, other, the one under or -1],
## as nodes; the edges made of those that carry what stands on them; the
## graph's seen pairs, for making them; and the pieces left standing on
## touches past where they touch: [nodes, how far past, LDU, the node under].
var _touches: Array = []
var _touch_edges: Dictionary = {}
var _touch_seen: Dictionary = {}
var _tipping: Array = []


## Let a touch carry what stands on it, and nothing else.
##
## A touch is one face on another, joined by nothing (Stability.stud_joints'
## "beside"). It carries weight straight down into what is under it, and only
## that: nothing hangs from it, and nothing levers on it, so it holds what
## would stand on it alone. So a touch joins the graph where what it would
## carry stands on it: a piece the joints do not reach from the floor (a
## brick on a tile, a tower on a tile), or everything past one joint (the
## bridges [method _grow] found), whose centre of mass is over where its
## touches below it meet what is under them. Then the joint carries none of
## it, as before touches were told apart. Where the centre is not over them,
## the touch would only be a fulcrum, and the joint carries it all: walk180's
## tug hung its 66 g forecastle on four studs of a 2x8 plate, and the ladder's
## foot on the deck, short of the forecastle's centre of mass, had shared
## that joint's load, so the bow read safe at 0.85 of its working load
## (2026-10-23). Each touch let in can let in more, so it goes round until
## none is. A piece the joints do not reach that stands on touches past them
## falls off them ([member Report.tipping]).
func _stand_on_touches(boxes: Dictionary) -> void:
	_touch_edges.clear()
	_tipping.clear()
	if _touches.is_empty():
		return
	var count: int = _ids.size()
	# Each touch that something could stand on: [upper, lower, where they
	# meet, worked out when asked: two turned covers' boxes against each other
	# were 3.5 s of 21318-1's 2,002 touches, most of which carry nothing].
	_boxes_of = boxes
	var under: Array = []
	var lowest: Dictionary = {}          ## node -> its lowest cell
	for touch: Array in _touches:
		var a: int = touch[0]
		var b: int = touch[1]
		var low: int = touch[2]
		if not boxes.has(_ids[a]) or not boxes.has(_ids[b]):
			continue
		if low < 0:
			for n: int in [a, b]:
				if not lowest.has(n):
					lowest[n] = _lowest(boxes[_ids[n]])
			low = a if int(lowest[a]) < int(lowest[b]) else b
		under.append([b if low == a else a, low, null])
	var weighted: Array[Vector2] = []
	for n: int in count:
		var middle: Vector3 = _rest[n] * _middle[n]
		weighted.append(Vector2(middle.x, middle.z) * _mass[n])
	for _round: int in 16:
		# Paced (prepare_paced), the frame given back between rounds and in
		# their longest loops: Orthanc's rounds were 0.5 s natively.
		if pace != null and pace.due() and await _paused():
			return
		# What is past each part in the tree, and where, as it stands; and
		# where each part comes in the tree's order, its own past it after it.
		var mass := PackedFloat64Array()
		mass.resize(count + 1)
		var at: Array[Vector2] = []
		at.resize(count + 1)
		at.fill(Vector2.ZERO)
		var size := PackedInt32Array()
		size.resize(count + 1)
		size.fill(1)
		var pos := PackedInt32Array()
		pos.resize(count + 1)
		pos.fill(-1)
		for n: int in count:
			mass[n] = _mass[n]
			at[n] = weighted[n]
		for k: int in _reached.size():
			pos[_reached[k]] = k
		for k: int in range(_reached.size() - 1, -1, -1):
			var v: int = _reached[k]
			var p: int = _parent[v]
			if p >= 0 and p < count:
				mass[p] += mass[v]
				at[p] += at[v]
				size[p] += size[v]
		# Each touch, from the part on it up the tree's joints to the first
		# whose far side has the part under it too: the joints between are
		# those whose far side it could carry. Asked of every joint for every
		# touch, 21318-1's 393 joints and 2,002 touches took 3.5 s.
		var past_joint: Dictionary = {}  ## node whose way to the floor is a joint -> true
		for e: Variant in _bridge_edges:
			past_joint[_bridge_edges[e]] = true
		var nearest := PackedInt32Array()  ## the first such node at or over each, or -1
		nearest.resize(count + 1)
		nearest.fill(-1)
		for v: int in _reached:
			var p: int = _parent[v]
			nearest[v] = v if past_joint.has(v) else (nearest[p] if p >= 0 and p < count else -1)
		var carries: Dictionary = {}     ## such node -> the touches under its far side
		if pace != null and pace.due() and await _paused():
			return
		for t: int in under.size():
			if pace != null and pace.due() and await _paused():
				return
			var high: int = under[t][0]
			var low: int = under[t][1]
			if pos[high] < 0 or pos[low] < 0:
				continue
			var child: int = nearest[high]
			while child >= 0 and (pos[low] < pos[child] or pos[low] >= pos[child] + size[child]):
				if not carries.has(child):
					carries[child] = []
				(carries[child] as Array).append(t)
				var p: int = _parent[child]
				child = nearest[p] if p >= 0 and p < count else -1
		var taken: Dictionary = {}       ## index in under -> true
		for child: int in carries:
			if pace != null and pace.due() and await _paused():
				return
			var corners := PackedVector2Array()
			for t: int in carries[child]:
				corners.append_array(_patch(under[t]))
			if mass[child] > 0.0 and _over(corners, at[child] / mass[child]) >= -1.0:
				for t: int in carries[child]:
					taken[t] = true
		# And each piece the tree does not reach from the floor.
		var by_upper: Dictionary = _by_upper(under)
		for piece: Array in _unreached():
			if pace != null and pace.due() and await _paused():
				return
			var standing: Array = _standing_on(piece, under, weighted, by_upper)
			if not (standing[0] as Array).is_empty() and float(standing[1]) >= -1.0:
				for t: int in standing[0]:
					taken[t] = true
		if taken.is_empty():
			break
		var left: Array = []
		for t: int in under.size():
			var one: Array = under[t]
			if not taken.has(t):
				left.append(one)
				continue
			var before: int = _edge_a.size()
			_add_edge(_touch_seen, count, int(one[0]), int(one[1]), false, -1)
			if _edge_a.size() > before:
				_touch_edges[before] = true
		under = left
		_grow()
	# What is left on touches past them falls off them, unless something the
	# graph does not read holds it: a bar, a clip, a pin or a hinge. 21318-1's
	# leaves on clips, 10264-1's container door on its hinge and 10270-1's
	# flowers on bars read as falling off what they touch. So only a piece
	# whose every part joins others by studs alone is said to; any other is
	# held where it touches, by the joint nothing reads, as it was before
	# touches were told apart. 21318-1's branch of leaves clips onto a bar by
	# a clip no connector names, and so that bar's side stud carries it, at
	# 1.35 times its working load, and not the bar alone at 0.13.
	var held_there: Dictionary = {}      ## node -> true
	var on_top: Dictionary = _by_upper(under)
	for piece: Array in _unreached():
		if not piece.all(_studs_only):
			for n: int in piece:
				held_there[n] = true
			continue
		var standing: Array = _standing_on(piece, under, weighted, on_top)
		if not (standing[0] as Array).is_empty():
			_tipping.append([piece, -float(standing[1]), standing[2]])
	if held_there.is_empty():
		return
	for touch: Array in _touches:
		if held_there.has(int(touch[0])) or held_there.has(int(touch[1])):
			_add_edge(_touch_seen, count, int(touch[0]), int(touch[1]), false, -1)
	_grow()


## Whether part [param n] joins others only by studs and what takes them: no
## bar, pin, axle, clip or hinge the graph might not read, and some studs.
func _studs_only(n: int) -> bool:
	var connectors: Array[Lbm.Connector] = _meshes[n].connectors
	if connectors.is_empty():
		return false
	for connector: Lbm.Connector in connectors:
		if connector.kind != "stud" and connector.kind != "tube":
			return false
	return true


## Each of [param under]'s touches by the part on it: node -> the touches'
## indices, in order.
static func _by_upper(under: Array) -> Dictionary:
	var out: Dictionary = {}
	for t: int in under.size():
		var high: int = under[t][0]
		if not out.has(high):
			out[high] = []
		(out[high] as Array).append(t)
	return out


## What [param piece] (nodes) stands on of [param under]'s touches: [the
## touches' indices, how far its centre of mass is inside where they meet,
## LDU (negative past it), the node under the largest]. [param by_upper]
## is [method _by_upper] of them: each piece asked of every touch, a tower's
## thousand pieces resting on tiles were most of a weighing (orthsteps212).
func _standing_on(piece: Array, under: Array, weighted: Array[Vector2],
		by_upper: Dictionary) -> Array:
	var members: Dictionary = {}
	var grams: float = 0.0
	var centre := Vector2.ZERO
	var asked: Array = []
	for n: int in piece:
		members[n] = true
		grams += _mass[n]
		centre += weighted[n]
		if by_upper.has(n):
			asked.append_array(by_upper[n])
	# In the touches' order, as every touch was asked in turn.
	asked.sort()
	var used: Array = []
	var corners := PackedVector2Array()
	var most: int = -1
	var widest: float = -1.0
	for t: int in asked:
		var one: Array = under[t]
		if not members.has(int(one[0])) or members.has(int(one[1])):
			continue
		var patch: PackedVector2Array = _patch(one)
		if patch.is_empty():
			continue
		used.append(t)
		corners.append_array(patch)
		var area: float = (patch[2] - patch[0]).x * (patch[2] - patch[0]).y
		if area > widest:
			widest = area
			most = int(one[1])
	if used.is_empty() or grams <= 0.0:
		return [[], -INF, -1]
	return [used, _over(corners, centre / grams), most]


## Where a touch of [method _stand_on_touches] meets, x and z in LDU round
## it: the cells the part under, lifted one, shares with the part on it;
## empty when none. Kept in the touch once asked.
var _boxes_of: Dictionary = {}


func _patch(touch: Array) -> PackedVector2Array:
	if touch[2] == null:
		var pair := Vector2i(_ids[int(touch[1])], _ids[int(touch[0])])
		var met: Variant = overlaps.get(pair)
		if met == null:
			met = Balance._overlap(_boxes_of[pair.x], _boxes_of[pair.y])
			overlaps[pair] = met
		var lo: Vector3i = met[0]
		var hi: Vector3i = met[1]
		touch[2] = PackedVector2Array() if lo.x == 0x7FFFFFFF else PackedVector2Array([
			Vector2(lo.x, lo.z) * BrickLattice.CELL, Vector2(hi.x, lo.z) * BrickLattice.CELL,
			Vector2(hi.x, hi.z) * BrickLattice.CELL, Vector2(lo.x, hi.z) * BrickLattice.CELL])
	return touch[2]


## How far [param point] is inside the hull of [param corners], LDU: negative
## past it, and -INF when they make no area to stand on.
func _over(corners: PackedVector2Array, point: Vector2) -> float:
	var hull: PackedVector2Array = Geometry2D.convex_hull(corners)
	if hull.size() > 1 and hull[0].is_equal_approx(hull[hull.size() - 1]):
		hull.resize(hull.size() - 1)
	if hull.size() < 3:
		return -INF
	return float(Balance.margin_in(hull, point)["margin"])


## The pieces of the graph the floor does not reach, each its nodes.
func _unreached() -> Array:
	var count: int = _ids.size()
	var seen: Dictionary = {}
	var out: Array = []
	for n: int in count:
		if _parent[n] != -2 or seen.has(n):
			continue
		var piece: Array = [n]
		seen[n] = true
		var k: int = 0
		while k < piece.size():
			var v: int = piece[k]
			k += 1
			for e: Variant in _adjacent[v]:
				var w: int = _edge_b[int(e)] if _edge_a[int(e)] == v else _edge_a[int(e)]
				if w < count and not seen.has(w):
					seen[w] = true
					piece.append(w)
		out.append(piece)
	return out


static func _lowest(boxes: PackedInt32Array) -> int:
	var lowest: int = 0x7FFFFFFF
	for at: int in range(0, boxes.size(), 6):
		lowest = mini(lowest, boxes[at + 1])
	return lowest


## Each bridge that is a stud joint, with where its studs are; and the parts
## past each that is not, held by what it is.
var _held_otherwise: Dictionary = {}
## The bridges a friction joint whose hold is not known makes: {child,
## lower, hold (PoseHold.joint_between)}.
var _unweighed_bridges: Array = []
## ...and of those, the parts past a touch that carries what stands on it.
var _held_resting: Dictionary = {}


func _find_bridges(boxes: Dictionary) -> void:
	_bridges.clear()
	_unweighed_bridges.clear()
	_held_otherwise.clear()
	_held_resting.clear()
	for e: Variant in _bridge_edges:
		if _touch_edges.has(int(e)):
			# A ball in its socket is a ball joint, though their covers only
			# touch: 5764-1's arms, each a 57909 in a 62712, read as resting.
			var seated: Dictionary = _friction_joint(int(e), true)
			if not seated.is_empty() and PoseHold.known(str(seated["kind"])):
				var ball_child: int = _bridge_edges[e]
				_bridges.append({"child": ball_child, "upper": ball_child, "hold": seated,
					"lower": _edge_a[int(e)] if _edge_b[int(e)] == ball_child else _edge_b[int(e)]})
				continue
			_held_resting[_bridge_edges[e]] = true
			continue
		if _edge_stud[int(e)] == 0:
			# A pin's or an axle's: weighed where its lines are known (pins and
			# axles found here, not handed in), as a friction pin slips. The
			# floor's node, past the parts', has none.
			var on: Array = []
			if _edge_a[int(e)] < _ids.size() and _edge_b[int(e)] < _ids.size():
				var a: int = _ids[_edge_a[int(e)]]
				var b: int = _ids[_edge_b[int(e)]]
				on = _pin_lines.get(Vector2i(mini(a, b), maxi(a, b)), [])
			if on.is_empty():
				# A ball, a hinge, a turntable or a clip: weighed where its kind's
				# hold is measured (PoseHold), named where it is not, and held
				# otherwise as before either way but the first.
				var friction: Dictionary = _friction_joint(int(e))
				var held_child: int = _bridge_edges[e]
				var held_lower: int = _edge_a[int(e)] if _edge_b[int(e)] == held_child else _edge_b[int(e)]
				if not friction.is_empty() and PoseHold.known(str(friction["kind"])):
					_bridges.append({"child": held_child, "lower": held_lower, "upper": held_child,
						"hold": friction})
					continue
				if not friction.is_empty():
					_unweighed_bridges.append({"child": held_child, "lower": held_lower,
						"hold": friction})
				_held_otherwise[held_child] = true
				continue
			var pin_child: int = _bridge_edges[e]
			var pin_lower: int = _edge_a[int(e)] if _edge_b[int(e)] == pin_child else _edge_b[int(e)]
			# A click rotation joint's pin (47455 in 48171) turns on its teeth, not
			# its ridges: a click joint, whose hold nobody has measured. Weighed
			# as a friction pin, 21303-1's neck read 3 times over on the shelf.
			if PoseHold.clicks(_name_of(int(_edge_a[int(e)])), _name_of(int(_edge_b[int(e)]))):
				_unweighed_bridges.append({"child": pin_child, "lower": pin_lower, "hold": {
					"kind": PoseHold.CLICK_HINGE, "at": on[0][1], "way": on[0][2]}})
				_held_otherwise[pin_child] = true
				continue
			_bridges.append({"child": pin_child, "lower": pin_lower, "upper": pin_child,
				"pins": on})
			continue
		var child: int = _bridge_edges[e]
		var lower: int = _edge_lower[int(e)]
		var upper: int = _edge_b[int(e)] if _edge_a[int(e)] == lower else _edge_a[int(e)]
		var side: Variant = _sideways.get(Stability.pair_of(_ids[lower], _ids[upper]))
		if side != null:
			_bridges.append(Balance._bridge_of_studs(child, lower, upper, side[0], side[1]))
			continue
		var pair := Vector2i(_ids[lower], _ids[upper])
		var met: Variant = overlaps.get(pair)
		if met == null:
			met = _overlap(boxes[_ids[lower]], boxes[_ids[upper]])
			overlaps[pair] = met
		var lo: Vector3i = (met as Array)[0]
		var hi: Vector3i = (met as Array)[1]
		if lo.x == 0x7FFFFFFF:
			continue
		var y: float = lo.y * BrickLattice.CELL
		var x_from: float = lo.x * BrickLattice.CELL
		var z_from: float = lo.z * BrickLattice.CELL
		var wide: float = (hi.x - lo.x) * BrickLattice.CELL
		var deep: float = (hi.z - lo.z) * BrickLattice.CELL
		var across: int = maxi(1, roundi(wide / BrickLattice.STUD))
		var along: int = maxi(1, roundi(deep / BrickLattice.STUD))
		var studs := PackedVector3Array()
		for i: int in across:
			for k: int in along:
				studs.append(Vector3(x_from + (i + 0.5) * wide / across, y,
					z_from + (k + 0.5) * deep / along))
		var corners := PackedVector3Array([Vector3(x_from, y, z_from),
			Vector3(x_from + wide, y, z_from), Vector3(x_from + wide, y, z_from + deep),
			Vector3(x_from, y, z_from + deep)])
		_bridges.append({"child": child, "lower": lower, "upper": upper,
			"centre": Vector3(x_from + wide * 0.5, y, z_from + deep * 0.5),
			"normal": Vector3.UP if child == upper else Vector3.DOWN,
			"studs": studs, "corners": corners})


## A bridge whose studs point sideways or down, from where they stand
## ([param feet], LDU, pointing [param way]): its plane square to them
## through their feet, half a stud round them, and its normal toward
## [param child], as a stud joint lying flat has its normal up when what is
## on it is the part beyond.
static func _bridge_of_studs(child: int, lower: int, upper: int, feet: PackedVector3Array,
		way: Vector3) -> Dictionary:
	var normal: Vector3 = way.normalized()
	var u: Vector3 = normal.cross(Vector3.UP)
	if u.length() < 0.1:
		u = normal.cross(Vector3.RIGHT)
	u = u.normalized()
	var v: Vector3 = normal.cross(u).normalized()
	var origin: Vector3 = feet[0]
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for foot: Vector3 in feet:
		var at := Vector2((foot - origin).dot(u), (foot - origin).dot(v))
		lo = lo.min(at)
		hi = hi.max(at)
	var half: float = BrickLattice.STUD * 0.5
	lo -= Vector2(half, half)
	hi += Vector2(half, half)
	var corners := PackedVector3Array([origin + u * lo.x + v * lo.y,
		origin + u * hi.x + v * lo.y, origin + u * hi.x + v * hi.y,
		origin + u * lo.x + v * hi.y])
	return {"child": child, "lower": lower, "upper": upper,
		"centre": origin + u * (lo.x + hi.x) * 0.5 + v * (lo.y + hi.y) * 0.5,
		"normal": normal if child == upper else -normal, "studs": feet, "corners": corners}


## Where a stud joint's studs are: the cells [param lower]'s boxes lifted one
## cell share with [param upper]'s, as [lowest corner, highest corner].
static func _overlap(lower: PackedInt32Array, upper: PackedInt32Array) -> Array:
	var lid: PackedInt32Array = BrickLattice.moved_by(lower, Vector3i(0, 1, 0))
	var lo := Vector3i(0x7FFFFFFF, 0x7FFFFFFF, 0x7FFFFFFF)
	var hi := Vector3i(-0x7FFFFFFF, -0x7FFFFFFF, -0x7FFFFFFF)
	for i: int in range(0, lid.size(), 6):
		for j: int in range(0, upper.size(), 6):
			var x0: int = maxi(lid[i], upper[j])
			var x1: int = mini(lid[i + 3], upper[j + 3])
			var y0: int = maxi(lid[i + 1], upper[j + 1])
			var y1: int = mini(lid[i + 4], upper[j + 4])
			var z0: int = maxi(lid[i + 2], upper[j + 2])
			var z1: int = mini(lid[i + 5], upper[j + 5])
			if x1 <= x0 or y1 <= y0 or z1 <= z0:
				continue
			lo = Vector3i(mini(lo.x, x0), mini(lo.y, y0), mini(lo.z, z0))
			hi = Vector3i(maxi(hi.x, x1), maxi(hi.y, y1), maxi(hi.z, z1))
	return [lo, hi]


## Whether a pose puts a moving part through the floor.
func _through_floor(placed: Dictionary) -> bool:
	for id: Variant in placed:
		if not _index_of.has(int(id)):
			continue
		var n: int = _index_of[int(id)]
		var at: Transform3D = placed[id]
		if at.is_equal_approx(_rest[n]):
			continue
		# By its shape: a turned part's box hangs below it, and a wheel swung
		# round on its axle went through the floor by its box.
		if _meshes[n].lowest_at(at) < _floor_y - BrickLattice.PLATE * 0.5:
			return true
	return false


## The centre of mass and the margin in one pose, and each bridge's load,
## kept in [param worst_at] where it is the worst yet.
func _weigh(placed: Dictionary, label: String, worst_at: Dictionary, friction: bool = true) -> Dictionary:
	var count: int = _ids.size()
	var at: Array[Transform3D] = []
	at.resize(count)
	var sum_m := PackedFloat64Array()
	sum_m.resize(count + 1)
	var sum_x := PackedFloat64Array()
	sum_x.resize(count + 1)
	var sum_y := sum_x.duplicate()
	var sum_z := sum_x.duplicate()
	var total: float = 0.0
	var weighted := Vector3.ZERO
	for n: int in count:
		var here: Transform3D = placed.get(_ids[n], _rest[n])
		at[n] = here
		var middle: Vector3 = here * _middle[n]
		sum_m[n] = _mass[n]
		sum_x[n] = middle.x * _mass[n]
		sum_y[n] = middle.y * _mass[n]
		sum_z[n] = middle.z * _mass[n]
		total += _mass[n]
		weighted += middle * _mass[n]
	var centre: Vector3 = weighted / maxf(total, 0.000001)
	var flat := Vector2(centre.x, centre.z)
	var standing: Dictionary = _margin(flat)
	var height: float = maxf(centre.y - _floor_y, 1.0)
	var out: Dictionary = {"centre": centre, "flat": flat, "margin": standing["margin"],
		"edge": standing["edge"], "ends": standing["ends"], "label": label,
		"tilt": rad_to_deg(atan2(float(standing["margin"]), height))}

	# What hangs past each joint: everything under it in the tree.
	for k: int in range(_reached.size() - 1, -1, -1):
		var v: int = _reached[k]
		var p: int = _parent[v]
		if p >= 0 and p < count:
			sum_m[p] += sum_m[v]
			sum_x[p] += sum_x[v]
			sum_y[p] += sum_y[v]
			sum_z[p] += sum_z[v]
	for b: int in _bridges.size():
		var bridge: Dictionary = _bridges[b]
		var child: int = bridge["child"]
		var lower: int = bridge["lower"]
		var grams: float = sum_m[child]
		if grams <= 0.0:
			continue
		var carried := Vector3(sum_x[child], sum_y[child], sum_z[child]) / grams
		var moved: Transform3D = at[lower] * _rest[lower].affine_inverse()
		var one: JointLoad
		if bridge.has("hold"):
			if not friction:
				continue
			one = _hold_load(bridge, moved, grams, carried)
		elif bridge.has("pins"):
			one = _pin_load(bridge, moved, grams, carried)
		else:
			one = _load(bridge, moved, grams, carried)
		one.pose = label
		var kept: JointLoad = worst_at.get(b)
		if kept == null or one.ratio > kept.ratio:
			worst_at[b] = one
	# The friction joints nobody has measured: what each carries, named.
	var unweighed: Array = []
	for bridge: Dictionary in _unweighed_bridges if friction else []:
		var child: int = bridge["child"]
		var grams: float = sum_m[child]
		if grams <= 0.0:
			continue
		var carried := Vector3(sum_x[child], sum_y[child], sum_z[child]) / grams
		var lower: int = bridge["lower"]
		var moved: Transform3D = at[lower] * _rest[lower].affine_inverse()
		var hold: Dictionary = bridge["hold"]
		var moment: float = -1.0
		if not hold.get("lineless", false):
			moment = _turning(moved * (hold["at"] as Vector3), moved.basis * (hold["way"] as Vector3),
				grams, carried)
		unweighed.append({"beyond": _ids[child], "held_by": _ids[lower], "beyond_part": _parts[child],
			"held_part": _parts[lower], "kind": hold["kind"], "grams": grams, "moment": moment})
	out["unweighed"] = unweighed
	return out


## A joint's moment about the edge it would turn on, against what its studs
## hold there: M = Σ F·dᵢ. [param sums], when given, is what is past it
## swung (weigh_moving): [the force on it, N, its moment about the origin,
## N·LDU], in place of its weight at [param carried].
func _load(bridge: Dictionary, moved: Transform3D, grams: float, carried: Vector3,
		sums: Array = []) -> JointLoad:
	var joint: Vector3 = moved * (bridge["centre"] as Vector3)
	var normal: Vector3 = (moved.basis * (bridge["normal"] as Vector3)).normalized()
	var studs: PackedVector3Array = bridge["studs"]
	var corners: PackedVector3Array = bridge["corners"]
	var weight: float = grams / 1000.0 * GRAVITY
	var force := Vector3(0.0, -weight, 0.0)
	# N·LDU about the joint's middle, the part of it that bends the joint
	# rather than twisting it, and how hard it presses the two together.
	var turning: Vector3
	if sums.is_empty():
		turning = (carried - joint).cross(force)
	else:
		force = sums[0]
		turning = (sums[1] as Vector3) - joint.cross(force)
	var bending: Vector3 = turning - normal * turning.dot(normal)
	var pressed: float = -force.dot(normal)
	# The edge it would turn on: the way the far side tips, in the joint's
	# plane. Straight off, on the joint's narrower way, where it holds least.
	var way: Vector3
	if bending.length() > 0.000001:
		way = bending.cross(normal).normalized()
	else:
		var side_a: Vector3 = moved.basis * ((corners[1] as Vector3) - (corners[0] as Vector3))
		var side_b: Vector3 = moved.basis * ((corners[3] as Vector3) - (corners[0] as Vector3))
		way = (side_a if side_a.length() < side_b.length() else side_b).normalized()
	var reach: float = -INF
	for corner: Vector3 in corners:
		reach = maxf(reach, (moved * corner - joint).dot(way))
	var lever: float = 0.0
	for stud: Vector3 in studs:
		lever += reach - (moved * stud - joint).dot(way)
	var one := JointLoad.new()
	var lower: int = bridge["lower"]
	var upper: int = bridge["upper"]
	var child: int = bridge["child"]
	var held: int = lower if child == upper else upper
	one.beyond = _ids[child]
	one.held_by = _ids[held]
	one.beyond_part = _parts[child]
	one.held_part = _parts[held]
	one.studs = studs.size()
	one.grams = grams
	one.hangs = pressed < 0.0
	one.pull = maxf(-pressed, 0.0)
	var to_cm: float = MM_PER_LDU / 10.0
	one.moment = maxf(bending.length() - pressed * reach, 0.0) * to_cm
	one.capacity = ALLOWABLE_N * lever * to_cm
	# The studs are in the upper part's underside, or pointing into it from
	# the side (_find_bridges): how wide it is says how hard they are held.
	one.ultimate = lets_go(_meshes[upper] if upper < _meshes.size() else null) * lever * to_cm
	one.ratio = one.moment / maxf(one.capacity, 0.000001)
	one.at = joint
	return one


## Where a stud lets go into a part of [param mesh], N: [constant
## ULTIMATE_ONE_WIDE_N] into a part a stud wide across its own footprint,
## [constant ULTIMATE_N] into any other or one with no shape.
static func lets_go(mesh: Lbm.PartMesh) -> float:
	if mesh != null and minf(mesh.bounds.size.x, mesh.bounds.size.z) < BrickLattice.STUD * 1.5:
		return ULTIMATE_ONE_WIDE_N
	return ULTIMATE_N


## A joint pins or axles alone make, weighed as one fails (docs/MECHANISMS.md
## §4): by bearing a pin is no weak point, so a joint keyed (an axle in an
## axle hole) or on two lines does not turn and holds; on one line it turns
## unless its friction pins hold the turning moment about that line: each
## [member PIN_N_CM], what the median of 18 pins measured held (PoseHold;
## data/joint_hold.json), working and where it slips at once, since a posed
## pin holds or droops. Until posehold they were 0.75 working and 1 where it
## slips, the middle and the top of a range no one had measured. A pin with
## no friction ridges, or an axle in a round hole, holds nothing about its
## line.
func _pin_load(bridge: Dictionary, moved: Transform3D, grams: float, carried: Vector3,
		sums: Array = []) -> JointLoad:
	var lines: Array = bridge["pins"]
	var child: int = bridge["child"]
	var lower: int = bridge["lower"]
	var one := JointLoad.new()
	one.beyond = _ids[child]
	one.held_by = _ids[lower]
	one.beyond_part = _parts[child]
	one.held_part = _parts[lower]
	one.grams = grams
	var origin: Vector3 = moved * (lines[0][1] as Vector3)
	var way: Vector3 = (moved.basis * (lines[0][2] as Vector3)).normalized()
	one.at = origin
	var gripped: bool = false
	var apart: bool = false
	var friction: int = 0
	for line: Array in lines:
		var o: Vector3 = moved * (line[1] as Vector3)
		var w: Vector3 = (moved.basis * (line[2] as Vector3)).normalized()
		gripped = gripped or str(line[0]) == "grips"
		apart = apart or absf(w.dot(way)) < 0.99 \
			or ((o - origin) - way * (o - origin).dot(way)).length() > BrickLattice.CELL
		if _friction_pin(int(line[3])):
			friction += 1
	one.pins = lines.size()
	one.kind = "axle" if gripped else ("two lines" if apart
		else ("friction pin" if friction > 0 else "free pin"))
	if gripped or apart:
		# Held by bearing: weighed, and nowhere near what it holds.
		one.capacity = INF
		one.ratio = 0.0
		return one
	var force := Vector3(0.0, -grams / 1000.0 * GRAVITY, 0.0)
	var to_cm: float = MM_PER_LDU / 10.0
	if sums.is_empty():
		one.moment = absf((carried - origin).cross(force).dot(way)) * to_cm
	else:
		one.moment = absf(((sums[1] as Vector3) - origin.cross(sums[0])).dot(way)) * to_cm
	one.capacity = PIN_N_CM * friction
	one.ultimate = PIN_LETS_GO_N_CM * friction
	one.ratio = one.moment / maxf(one.capacity, 0.000001) if one.moment > 0.000001 else 0.0
	if friction > 0:
		one.hold = PoseHold.FRICTION_PIN
		one.loose = PIN_LOOSE_N_CM * friction
	return one


## The friction joint edge [param e] is, between two parts no stud and no
## pin joins (PoseHold.joint_between), its point and line where they stand;
## {} for none, and for the floor's edge.
func _friction_joint(e: int, balls_only: bool = false) -> Dictionary:
	var a: int = _edge_a[e]
	var b: int = _edge_b[e]
	if a >= _ids.size() or b >= _ids.size() or library == null:
		return {}
	var one: Array = [_parts[a], _rest[a], _meshes[a]]
	var other: Array = [_parts[b], _rest[b], _meshes[b]]
	return PoseHold.ball_between(one, other, library) if balls_only \
		else PoseHold.joint_between(one, other, library)


## Part [param n]'s name, "" for the floor's node and a part not in the library.
func _name_of(n: int) -> String:
	if n >= _ids.size() or library == null:
		return ""
	var info: PartLibrary.PartInfo = library.parts.get(_parts[n])
	return info.name if info != null else ""


## A turning load about a joint at [param at], N·cm: the weight [param
## grams] at [param carried] levered about [param way], or about the point
## whichever way where [param way] is zero (a ball).
static func _turning(at: Vector3, way: Vector3, grams: float, carried: Vector3) -> float:
	var force := Vector3(0.0, -grams / 1000.0 * GRAVITY, 0.0)
	var turning: Vector3 = (carried - at).cross(force)
	var to_cm: float = MM_PER_LDU / 10.0
	if way.length() < 0.000001:
		return turning.length() * to_cm
	return absf(turning.dot(way.normalized())) * to_cm


## A friction joint weighed against what its kind holds (PoseHold): a
## Technic ball turned by what is past it, any way.
func _hold_load(bridge: Dictionary, moved: Transform3D, grams: float, carried: Vector3,
		sums: Array = []) -> JointLoad:
	var hold: Dictionary = bridge["hold"]
	var child: int = bridge["child"]
	var lower: int = bridge["lower"]
	var one := JointLoad.new()
	one.beyond = _ids[child]
	one.held_by = _ids[lower]
	one.beyond_part = _parts[child]
	one.held_part = _parts[lower]
	one.grams = grams
	one.hold = str(hold["kind"])
	one.kind = PoseHold.said(one.hold)
	one.at = moved * (hold["at"] as Vector3)
	if sums.is_empty():
		one.moment = _turning(one.at, moved.basis * (hold["way"] as Vector3), grams, carried)
	else:
		var turning: Vector3 = (sums[1] as Vector3) - one.at.cross(sums[0])
		var line: Vector3 = moved.basis * (hold["way"] as Vector3)
		one.moment = (turning.length() if line.length() < 0.000001
			else absf(turning.dot(line.normalized()))) * (MM_PER_LDU / 10.0)
	one.capacity = PoseHold.holds(one.hold)
	one.ultimate = one.capacity
	one.loose = PoseHold.every_held(one.hold)
	one.ratio = one.moment / maxf(one.capacity, 0.000001) if one.moment > 0.000001 else 0.0
	return one


## Whether brick [param id], the shaft of a pin joint, holds by friction, as
## Bodies reads a pin's name: "Technic Pin with Friction" (2780, 43093,
## 6558), not "Technic Pin Long without Friction" (32556).
func _friction_pin(id: int) -> bool:
	var n: int = _index_of.get(id, -1)
	if n < 0:
		return false
	var info: PartLibrary.PartInfo = library.parts.get(_parts[n])
	return info != null and Bodies._has_friction(info.name)


## A friction pin's working load and where it slips, N·cm a pin: one, what
## the median of 18 pins measured held (PoseHold), since a posed pin holds or
## droops. And what every one of them held, past which a loose one may.
## Read when the class loads.
static var PIN_N_CM: float = PoseHold.holds(PoseHold.FRICTION_PIN)
static var PIN_LETS_GO_N_CM: float = PIN_N_CM
static var PIN_LOOSE_N_CM: float = PoseHold.every_held(PoseHold.FRICTION_PIN)
## The pins and axles between two parts, by their lines (Joints.through):
## Vector2i(lower id, higher id) -> [[how, a point on it, its way, the
## shaft's brick id]].
var _pin_lines: Dictionary = {}


## How far a point is inside the support polygon, LDU (negative past it),
## the nearest edge's name and its ends.
func _margin(point: Vector2) -> Dictionary:
	# Weighing a build's loose parts (floor_cell), whose caller has the margin.
	if _hull.size() < 3:
		return {"margin": 0.0, "edge": "", "ends": PackedVector2Array(), "way": Vector2.ZERO}
	return Balance.margin_in(_hull, point)


static func margin_in(hull: PackedVector2Array, point: Vector2) -> Dictionary:
	var count: int = hull.size()
	var middle := Vector2.ZERO
	for corner: Vector2 in hull:
		middle += corner
	middle /= float(maxi(count, 1))
	var inside: bool = true
	var least: float = INF
	var nearest: int = 0
	var closest: float = INF
	var nearest_out: int = 0
	var touch := Vector2.ZERO
	for n: int in count:
		var a: Vector2 = hull[n]
		var b: Vector2 = hull[(n + 1) % count]
		var along: Vector2 = (b - a).normalized()
		var inward := Vector2(-along.y, along.x)
		if (middle - a).dot(inward) < 0.0:
			inward = -inward
		var depth: float = (point - a).dot(inward)
		if depth < 0.0:
			inside = false
		if depth < least:
			least = depth
			nearest = n
		var on: Vector2 = Geometry2D.get_closest_point_to_segment(point, a, b)
		var gap: float = on.distance_to(point)
		if gap < closest:
			closest = gap
			nearest_out = n
			touch = on
	if inside:
		var a: Vector2 = hull[nearest]
		var b: Vector2 = hull[(nearest + 1) % count]
		var along: Vector2 = (b - a).normalized()
		var outward := Vector2(along.y, -along.x)
		if (middle - a).dot(outward) > 0.0:
			outward = -outward
		return {"margin": least, "edge": Balance.edge_name(outward),
			"ends": PackedVector2Array([a, b]), "way": outward}
	var away: Vector2 = point - touch
	return {"margin": -closest, "edge": Balance.edge_name(away),
		"ends": PackedVector2Array([hull[nearest_out], hull[(nearest_out + 1) % count]]),
		"way": away.normalized()}


## The counterweight that brings every pose SPARE studs inside, and how far
## the base would have to grow instead.
func _advise(report: Report, weighed: Array, worst: Dictionary) -> void:
	var spare: float = SPARE * BrickLattice.STUD
	var standing: Dictionary = _margin(worst["flat"])
	var way: Vector2 = standing["way"]
	report.widen = maxi(1, ceili((spare - float(worst["margin"])) / BrickLattice.STUD))
	report.widen_toward = report.edge
	# Two places to try: within 2·WEIGHT_IN studs of the far edge, straight
	# back from the edge it tips over; and the middle of the base, which is
	# better when the poses tip more than one way.
	var middle := Vector2.ZERO
	for corner: Vector2 in _hull:
		middle += corner
	middle /= float(_hull.size())
	var places: Array = [[middle, "in the middle of the base"]]
	var exit: float = _exit(middle, -way)
	if exit > WEIGHT_IN * BrickLattice.STUD:
		places.push_front([middle - way * (exit - WEIGHT_IN * BrickLattice.STUD),
			"within %s studs of the %s edge" % [Balance.studs(WEIGHT_IN * 2.0),
				Balance.opposite(report.edge)]])
	var best: float = INF
	for place: Array in places:
		var w: float = _counterweight(weighed, place[0], spare)
		if w < best:
			best = w
			report.counterweight = w
			report.counterweight_at = place[0]
			report.counterweight_where = place[1]
	if best == INF:
		report.counterweight = 0.0


## How far from [param from] along [param way] the support polygon ends.
func _exit(from: Vector2, way: Vector2) -> float:
	var furthest: float = 0.0
	var count: int = _hull.size()
	for n: int in count:
		var hit: Variant = Geometry2D.segment_intersects_segment(from,
			from + way * 1000000.0, _hull[n], _hull[(n + 1) % count])
		if hit != null:
			furthest = maxf(furthest, from.distance_to(hit as Vector2))
	return furthest


## The least weight at [param place] that brings every pose [param spare]
## inside, g; INF when none would.
func _counterweight(weighed: Array, place: Vector2, spare: float) -> float:
	if float(_margin(place)["margin"]) < spare:
		return INF
	var total: float = 0.0
	for m: float in _mass:
		total += m
	var holds := func(w: float) -> bool:
		for pose: Dictionary in weighed:
			var flat: Vector2 = (pose["flat"] as Vector2 * total + place * w) / (total + w)
			if float(_margin(flat)["margin"]) < spare:
				return false
		return true
	var high: float = 1.0
	while not holds.call(high):
		high *= 2.0
		if high > 10000000.0:
			return INF
	var low: float = 0.0
	for _n: int in 40:
		var mid: float = (low + high) * 0.5
		if holds.call(mid):
			high = mid
		else:
			low = mid
	return high


## What comes off with the joint that alone holds [param id] (its
## JointLoad.beyond), [param id] among them, once [method prepare] has read
## the joints: the part's side of the tree grown from the floor, which past a
## bridge is everything that joint alone holds up. What Strengthen ties back
## to the rest. Empty for a part not read.
func past(id: int) -> PackedInt64Array:
	var out := PackedInt64Array()
	var from: int = _index_of.get(id, -1)
	if from < 0 or _parent.size() <= from:
		return out
	var inside := PackedByteArray()
	inside.resize(_parent.size())
	inside[from] = 1
	out.append(id)
	# Depth first from the floor, so a part's parent comes before it.
	for v: int in _reached:
		var p: int = _parent[v]
		if v != from and p >= 0 and inside[p] == 1:
			inside[v] = 1
			if v < _ids.size():
				out.append(_ids[v])
	return out


## The joints at part [param id] weighed together, once [method measure] has
## read them: as one joint, every stud of each, carrying everything the tree
## reaches past that part. What the part a model is lifted by holds
## (LiftTest): each of its joints alone is no bridge when the parts under it
## are joined beyond it, a deck plate on two towers, and then none of them is
## weighed, though between them they hold the whole model up. [param boxes]
## is each part's boxes (Stability.contacts); [param carried], when given,
## is filled with the ids of what it carries. Null when one joint alone
## joins it (a bridge, weighed already), when anything but studs joins it (a
## pin, a clip, a hinge or a seat holds what is not weighed, as it holds in
## [method _find_bridges]), or when its studs point sideways or both ways.
func ring_of(id: int, boxes: Dictionary, carried: Array = []) -> JointLoad:
	var n: int = _index_of.get(id, -1)
	if n < 0 or _adjacent.size() <= n:
		return null
	var count: int = _ids.size()
	var edges: Array = []
	for e: Variant in _adjacent[n]:
		var w: int = _edge_b[int(e)] if _edge_a[int(e)] == n else _edge_a[int(e)]
		# The ground's edge, and what only stands on it by a touch: carried
		# pressed down, as a touch carries.
		if w >= count or _touch_edges.has(int(e)):
			continue
		if _edge_stud[int(e)] == 0:
			return null
		edges.append(int(e))
	if edges.size() < 2:
		return null
	var on_top: int = -1
	var studs := PackedVector3Array()
	var corners := PackedVector3Array()
	var holds := PackedFloat64Array()
	var beyond: int = -1
	var most: int = 0
	for e: int in edges:
		var lower: int = _edge_lower[e]
		var upper: int = _edge_b[e] if _edge_a[e] == lower else _edge_a[e]
		if on_top == -1:
			on_top = 1 if upper == n else 0
		elif (on_top == 1) != (upper == n):
			return null
		if _sideways.has(Stability.pair_of(_ids[lower], _ids[upper])) \
				or not boxes.has(_ids[lower]) or not boxes.has(_ids[upper]):
			return null
		var pair := Vector2i(_ids[lower], _ids[upper])
		var met: Variant = overlaps.get(pair)
		if met == null:
			met = _overlap(boxes[_ids[lower]], boxes[_ids[upper]])
			overlaps[pair] = met
		var lo: Vector3i = (met as Array)[0]
		var hi: Vector3i = (met as Array)[1]
		if lo.x == 0x7FFFFFFF:
			return null
		var y: float = lo.y * BrickLattice.CELL
		var x_from: float = lo.x * BrickLattice.CELL
		var z_from: float = lo.z * BrickLattice.CELL
		var wide: float = (hi.x - lo.x) * BrickLattice.CELL
		var deep: float = (hi.z - lo.z) * BrickLattice.CELL
		var across: int = maxi(1, roundi(wide / BrickLattice.STUD))
		var along: int = maxi(1, roundi(deep / BrickLattice.STUD))
		var hold: float = lets_go(_meshes[upper])
		for i: int in across:
			for k: int in along:
				studs.append(Vector3(x_from + (i + 0.5) * wide / across, y,
					z_from + (k + 0.5) * deep / along))
				holds.append(hold)
		corners.append_array([Vector3(x_from, y, z_from), Vector3(x_from + wide, y, z_from),
			Vector3(x_from + wide, y, z_from + deep), Vector3(x_from, y, z_from + deep)])
		var other: int = lower if upper == n else upper
		if across * along > most:
			most = across * along
			beyond = other
	# Everything the tree reaches through these joints, where it is: not
	# what only stands on the part by a touch, pressed onto it.
	var through: Dictionary = {}
	for e: int in edges:
		through[_edge_b[e] if _edge_a[e] == n else _edge_a[e]] = true
	var inside := PackedByteArray()
	inside.resize(count + 1)
	var grams: float = 0.0
	var weighted := Vector3.ZERO
	# Swung (moving), what it carries pulls and turns it as weigh_moving sums.
	var pulled := Vector3.ZERO
	var turned := Vector3.ZERO
	var spun: Array[Basis] = []
	if moving != null:
		spun = _spin_inertia()
	for v: int in _reached:
		var p: int = _parent[v]
		if v == n or v >= count or p < 0:
			continue
		inside[v] = 1 if through.has(v) else (0 if p == n else inside[p])
		if inside[v] == 1:
			grams += _mass[v]
			var middle: Vector3 = _rest[v] * _middle[v]
			weighted += middle * _mass[v]
			carried.append(_ids[v])
			if moving != null:
				var each: Vector3 = moving.pull_at(middle) * (_mass[v] / 1000.0)
				pulled += each
				turned += middle.cross(each) + moving.couple(spun[v])
	if grams <= 0.0:
		return null
	var centre: Vector3 = weighted / grams
	var joint := Vector3.ZERO
	for stud: Vector3 in studs:
		joint += stud
	joint /= studs.size()
	# The parts past it hang under it when it is on top, and stand on it
	# when it is under them, as one stud joint's do (_find_bridges).
	var normal: Vector3 = Vector3.DOWN if on_top == 1 else Vector3.UP
	var force := Vector3(0.0, -grams / 1000.0 * GRAVITY, 0.0)
	var turning: Vector3 = (centre - joint).cross(force)
	if moving != null:
		force = pulled
		turning = turned - joint.cross(force)
	var bending: Vector3 = turning - normal * turning.dot(normal)
	var pressed: float = -force.dot(normal)
	var way: Vector3
	if bending.length() > 0.000001:
		way = bending.cross(normal).normalized()
	else:
		var low := Vector2(INF, INF)
		var high := Vector2(-INF, -INF)
		for corner: Vector3 in corners:
			low = low.min(Vector2(corner.x, corner.z))
			high = high.max(Vector2(corner.x, corner.z))
		way = Vector3.RIGHT if high.x - low.x < high.y - low.y else Vector3.BACK
	var reach: float = -INF
	for corner: Vector3 in corners:
		reach = maxf(reach, (corner - joint).dot(way))
	var lever: float = 0.0
	var ultimate: float = 0.0
	for k: int in studs.size():
		var arm: float = reach - (studs[k] - joint).dot(way)
		lever += arm
		ultimate += holds[k] * arm
	var to_cm: float = MM_PER_LDU / 10.0
	var one := JointLoad.new()
	one.beyond = _ids[beyond]
	one.held_by = id
	one.beyond_part = _parts[beyond]
	one.held_part = _parts[n]
	one.studs = studs.size()
	one.grams = grams
	one.hangs = pressed < 0.0
	one.pull = maxf(-pressed, 0.0)
	one.moment = maxf(bending.length() - pressed * reach, 0.0) * to_cm
	one.capacity = ALLOWABLE_N * lever * to_cm
	one.ultimate = ultimate * to_cm
	one.ratio = one.moment / maxf(one.capacity, 0.000001)
	one.at = joint
	return one
