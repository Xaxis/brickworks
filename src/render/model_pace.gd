## Slices of work that reads the model, a frame between them, where there are
## no threads (paceweigh, 2026-12-10): GrabDrag's joints read ahead
## (GrabDrag._read_paced) and the weigh's margins (Stability.check_stepped).
## Each slice is Stability.step_us() long (8 ms, an eighth of a slow frame up
## to 50 ms), and named in the frame's laps
## (FrameLaps). After any frame in which the model, its lattice or the model
## open changed, the work's [WorkerTasks.Stop] is asked, so it ends at its next
## look before it reads anything of a model that is no longer the one it
## began on.
class_name ModelPace
extends FramePace

## When this slice began: each slice is the frame's lap of [member lap].
var slice_began: int = 0
var _lap: StringName
var _world: BrickWorld
var _lattice: BrickLattice
var _stop: WorkerTasks.Stop
var _revision: int
var _lattice_revision: int
var _generation: int


func _init(world: BrickWorld, lattice: BrickLattice, stop: WorkerTasks.Stop, lap: StringName) -> void:
	super(Stability.STEP_US, Stability.STEP_SHARE)
	_world = world
	_lattice = lattice
	_stop = stop
	_lap = lap
	_revision = world.revision
	_lattice_revision = lattice.revision if lattice != null else 0
	_generation = world.generation()
	slice_began = Time.get_ticks_usec()


func next() -> void:
	FrameLaps.add(_lap, slice_began)
	await super.next()
	slice_began = Time.get_ticks_usec()
	if not is_instance_valid(_world) or _world.revision != _revision \
			or _world.generation() != _generation \
			or _lattice != null and _lattice.revision != _lattice_revision:
		_stop.ask()


## The last slice's share, named, once the work is done.
func ended() -> void:
	FrameLaps.add(_lap, slice_began)
