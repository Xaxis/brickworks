## What follows the document shown, moved from one document to another as the
## window switches tabs (documents step 4, docmodel.md 3.1 and 3.3).
##
## Main hands its world, builder and store to some 75 panels, tools and layers
## as it makes them (`x.world = _world`), and they connect to the model's
## signals (`store.loaded.connect(...)`). A window holding several documents
## must move all of that to the one shown, or a panel that still holds the
## hidden one edits it, or saves it, while the person looks at the other: the
## silent failure this step exists to rule out. Listed by hand, one holder
## missed is that failure; so this finds them: every object of the window's
## tree, and every object those hold, whose field holds the document left's
## world, builder, store, lattice or scenery is given the shown one's, and
## every connection between the document left and anything outside it is moved
## to the shown one ([method move]). [method holders] lists whatever still
## holds a document not shown: what docs_probe wants empty.
##
## Two kinds of holder are left where they are:
## - a document's own parts (its world, builder, store and lattice, and the
##   nodes under its world and builder), which belong to it for good;
## - an actor working in a document ([method holding]: a design run, a Build
##   together session), which holds the document it began in until it ends,
##   wherever the window goes meanwhile (docmodel.md 3.3).
class_name DocRebind
extends RefCounted

## Per script, the names of its fields that can hold a document's part or
## lead to an object that does: Objects, untyped ones, Dictionaries (the
## scenery) and Callables. Read once a script, kept by the script's instance
## id: a static holding the scripts themselves is freed after them at quit.
static var _names: Dictionary = {}


## The pairs moved from [param from] to [param to]: each of [param from]'s
## parts that other objects hold, to [param to]'s.
static func pairs(from: ModelDocument, to: ModelDocument) -> Dictionary:
	var out: Dictionary = {from.world: to.world, from.builder: to.builder}
	if from.store != null and to.store != null:
		out[from.store] = to.store
	if from.builder.lattice != null and to.builder.lattice != null:
		out[from.builder.lattice] = to.builder.lattice
	return out


## Whether [param object] is an actor working in a document now, which keeps
## it: what it holds is its own, not the window's ([method holding]).
static func holding(object: Object) -> ModelDocument:
	if object == null or not object.has_method(&"holds_document"):
		return null
	return object.call(&"holds_document") as ModelDocument


## Everything of [param docs] that is a document's own: never changed here, and
## never looked inside.
static func _owned(docs: Array) -> Dictionary:
	var out: Dictionary = {}
	for doc: ModelDocument in docs:
		for part: Object in [doc.world, doc.builder, doc.store,
				doc.builder.lattice if doc.builder != null else null]:
			if part != null:
				out[part.get_instance_id()] = true
	return out


## The scripts whose objects name one document on purpose, whichever is shown:
## a document, a tab, the window's list of them, a ticket or an intent of the
## model it began on, a world's ledger of one call's changes. Never walked.
static func _keeps_their_own() -> Array:
	return [ModelDocument, DocView, DocumentManager, ModelDocument.Ticket, Builder.Intent, BrickWorld.Ledger]


## What the walk needs of [param script], read once: [its fields worth reading
## ([method _names_of]), whether its objects keep their own document
## ([method _keeps_their_own]), whether they can be actors ([method holding])].
##
## Whether its objects can be actors is asked of [param object], one of them
## (Object.has_method): each script's whole method list, read for one name,
## was half the reading (docedit8, F8).
static func _kind_of(script: Script, object: Object) -> Array:
	var known: Variant = _kinds.get(script.get_instance_id())
	if known != null:
		return known
	var keeps: bool = false
	var own: Array = _keeps_their_own()
	var at: Script = script
	while at != null:
		if own.has(at):
			keeps = true
		at = at.get_base_script()
	var kind: Array = [_names_of(script), keeps, object.has_method(&"holds_document")]
	_kinds[script.get_instance_id()] = kind
	return kind


static var _kinds: Dictionary = {}


## The reading of the window's scripts a walk needs ([method _kind_of]), and
## the first reading of each field it follows (a lazy getter's), begun from
## [param root] before any switch needs them: {} state for [method
## warm_step]. The window's first switch did it all in its frame, 1.7 to 2.8 s
## (editrev5 F8); later ones 25 to 45 ms.
static func warm_begin(root: Node, docs: Array) -> Dictionary:
	return {"queue": [root.get_instance_id()], "seen": {}, "owned": _owned(docs)}


## Some of [param state]'s warming ([method warm_begin]), for at most
## [param budget_us]: true once all of it is done. The walk's own path, so
## what it reads is what a switch would.
static func warm_step(state: Dictionary, budget_us: int) -> bool:
	var until: int = Time.get_ticks_usec() + budget_us
	var queue: Array = state["queue"]
	var seen: Dictionary = state["seen"]
	var owned: Dictionary = state["owned"]
	while not queue.is_empty():
		if Time.get_ticks_usec() >= until:
			return false
		var object: Object = instance_from_id(int(queue.pop_back()))
		if object == null or not is_instance_valid(object):
			continue
		var key: int = object.get_instance_id()
		if seen.has(key) or owned.has(key):
			continue
		seen[key] = true
		var script: Script = object.get_script() as Script
		var kind: Array = _kind_of(script, object) if script != null else []
		if not kind.is_empty() and (bool(kind[1]) or bool(kind[2]) and holding(object) != null):
			continue
		if object is Node:
			for child: Node in (object as Node).get_children(true):
				queue.append(child.get_instance_id())
		if kind.is_empty():
			continue
		for called: StringName in kind[0]:
			var value: Variant = object.get(called)
			if typeof(value) == TYPE_OBJECT and value != null and is_instance_valid(value):
				queue.append((value as Object).get_instance_id())
	return true


## Whether [param node] stands under one of [param docs]' worlds or builders.
static func _under_a_doc(node: Node, docs: Array) -> bool:
	for doc: ModelDocument in docs:
		if (doc.world != null and doc.world.is_ancestor_of(node)) \
				or (doc.builder != null and doc.builder.is_ancestor_of(node)):
			return true
	return false


## Properties read through an accessor (`var x: T:` and `get:`), by script:
## never read by a walk. Most make what they give the first time they are read
## (Main's _assistant, Shell's pattern_dialog): read by a switch, the window's
## first switch made every lazy panel there is, Pattern's fields stood over
## the model (fit_check at 1600), and the switch held the window 1.7 to 2.8 s
## (editrev5 F8). What each gives is kept in a field of its own (_assistant_made,
## _pattern_dialog), which a walk reads. tests/test_doc_rebind_accessors.py
## keeps the list whole.
const READ_THROUGH: Dictionary = {
	"res://src/ai/assistant.gd": [&"library"],
	"res://src/assembly/balance.gd": [&"library"],
	"res://src/assembly/bodies.gd": [&"library"],
	"res://src/assembly/grab.gd": [&"library"],
	"res://src/assembly/motion_player.gd": [&"library"],
	# The kinds of build, read from their own file the first time on the web,
	# after the start's late code (PartLibrary.KINDS).
	"res://src/parts/part_library.gd": [&"kinds"],
	"res://src/main.gd": [&"_chat", &"_connector", &"_together", &"_share_panel", &"_page_editor",
		&"_inventory", &"_mosaic", &"_brickify", &"_elements", &"_studio", &"_controls", &"_figures",
		&"_render", &"_pose", &"_motions", &"_simulate", &"_hidden_colours", &"_saved_models", &"_exports",
		&"_assistant", &"_hud_front"],
	"res://src/ui/edit_verbs.gd": [&"_naming", &"_name_field", &"connect_tool", &"pattern"],
	"res://src/ui/grab_drag.gd": [&"library"],
	"res://src/ui/render_dialog.gd": [&"_preset_name"],
	"res://src/ui/save_to.gd": [&"open_with", &"show_with"],
	"res://src/ui/shell.gd": [&"sections", &"collection", &"library_dialog", &"stud_map", &"versions",
		&"compare", &"pattern_dialog", &"feedback", &"palette", &"context", &"toolbar"],
	"res://src/ui/steps_bar.gd": [&"_naming", &"_naming_field"],
}


## The fields of [param script] (and the scripts it extends) worth reading:
## never one read through an accessor ([constant READ_THROUGH]).
static func _names_of(script: Script) -> Array[StringName]:
	var known: Variant = _names.get(script.get_instance_id())
	if known != null:
		return known
	var out: Array[StringName] = []
	var seen: Dictionary = {}
	var at: Script = script
	while at != null:
		for skipped: StringName in READ_THROUGH.get(at.resource_path, []):
			seen[skipped] = true
		for property: Dictionary in at.get_script_property_list():
			if int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
				continue
			var type: int = int(property["type"])
			if type != TYPE_OBJECT and type != TYPE_NIL and type != TYPE_DICTIONARY and type != TYPE_CALLABLE:
				continue
			var called: StringName = StringName(str(property["name"]))
			if seen.has(called):
				continue
			seen[called] = true
			out.append(called)
		at = at.get_base_script()
	_names[script.get_instance_id()] = out
	return out


## Every object the walk reaches from [param root]: the tree under it, and
## whatever their fields hold, but never a document's own parts or what is
## under them ([param docs]), and never inside an actor holding a document.
## [param visit] is called with each (object, its field names); it returns
## the objects that field values lead to, to be walked in turn. What it
## walked: instance id -> true, the objects that follow the document shown.
static func _walk(root: Object, docs: Array, visit: Callable) -> Dictionary:
	var owned: Dictionary = _owned(docs)
	var seen: Dictionary = {}
	var walked: Dictionary = {}
	# Nodes reached as children (tree), and objects reached through a field
	# (held). A document's world and builder are owned, so the walk never goes
	# down into them as children: only a node reached through a field needs
	# asking whether it stands under one.
	var tree: Array = [root] if root is Node else []
	var held: Array = [] if root is Node else [root]
	while not tree.is_empty() or not held.is_empty():
		var as_child: bool = not tree.is_empty()
		var object: Object = tree.pop_back() if as_child else held.pop_back()
		if object == null or not is_instance_valid(object):
			continue
		var key: int = object.get_instance_id()
		if seen.has(key) or owned.has(key):
			continue
		seen[key] = true
		var script: Script = object.get_script() as Script
		var kind: Array = _kind_of(script, object) if script != null else []
		if not kind.is_empty() and (bool(kind[1]) or bool(kind[2]) and holding(object) != null):
			continue
		var node := object as Node
		if node != null and not as_child and object != root and _under_a_doc(node, docs):
			continue
		walked[key] = true
		if node != null:
			tree.append_array(node.get_children(true))
		if kind.is_empty():
			continue
		for next: Object in visit.call(object, kind[0]):
			if not seen.has(next.get_instance_id()):
				held.append(next)
	return walked


## Everything that follows the document shown moved from [param from] to [param
## to], under [param root] (the window), [param docs] all the window's
## documents: fields, Callables and connections, as the header says. What was
## moved, counted: {"objects": walked, "fields": n, "connections": n, "left":
## connections that could not be moved (a lambda made by a document's own part
## and connected outside it)}.
static func move(root: Node, from: ModelDocument, to: ModelDocument, docs: Array) -> Dictionary:
	return _move(root, from, to, docs)


## [param object] (an actor that held [param from] while it worked, and has
## let go) following the document shown, [param to], as [method move] moves
## the window: its fields, what it holds and its connections.
static func rejoin(object: Object, from: ModelDocument, to: ModelDocument, docs: Array) -> Dictionary:
	if from == null or to == null or from == to:
		return {}
	return _move(object, from, to, docs)


static func _move(root: Object, from: ModelDocument, to: ModelDocument, docs: Array) -> Dictionary:
	var map: Dictionary = pairs(from, to)
	var scenery_was: Dictionary = from.store.scenery if from.store != null else {}
	var scenery_now: Dictionary = to.store.scenery if to.store != null else {}
	var counts: Dictionary = {"objects": 0, "fields": 0, "connections": 0, "left": 0}
	var walked: Dictionary = _walk(root, docs, func(object: Object, names: Array[StringName]) -> Array:
		var next: Array = []
		for called: StringName in names:
			var value: Variant = object.get(called)
			match typeof(value):
				TYPE_OBJECT:
					if value == null or not is_instance_valid(value):
						continue
					if map.has(value):
						object.set(called, map[value])
						counts["fields"] += 1
					else:
						next.append(value)
				TYPE_DICTIONARY:
					if from.store != null and is_same(value, scenery_was):
						object.set(called, scenery_now)
						counts["fields"] += 1
				TYPE_CALLABLE:
					var moved: Variant = _moved_callable(value, map)
					if moved != null:
						object.set(called, moved)
						counts["fields"] += 1
		return next)
	counts["objects"] = walked.size()
	for part: Object in map:
		var other: Object = map[part]
		# Theirs on the document's signals: a panel told the model changed.
		for signal_info: Dictionary in part.get_signal_list():
			var signal_name: StringName = StringName(str(signal_info["name"]))
			for connection: Dictionary in part.get_signal_connection_list(signal_name):
				var callable: Callable = connection["callable"]
				var target: Object = callable.get_object()
				if target == null or not walked.has(target.get_instance_id()):
					continue
				part.disconnect(signal_name, callable)
				if not other.is_connected(signal_name, callable):
					other.connect(signal_name, callable, int(connection["flags"]))
				counts["connections"] += 1
		# The document's on theirs: a panel's signal changing the model.
		for connection: Dictionary in part.get_incoming_connections():
			var heard: Signal = connection["signal"]
			var emitter: Object = heard.get_object()
			if emitter == null or not walked.has(emitter.get_instance_id()):
				continue
			var callable: Callable = connection["callable"]
			var moved: Variant = _moved_callable(callable, map)
			if moved == null:
				counts["left"] += 1
				continue
			heard.disconnect(callable)
			if not heard.is_connected(moved):
				heard.connect(moved, int(connection["flags"]))
			counts["connections"] += 1
	return counts


## [param to]'s hooks (its Callable fields) set as [param from]'s are: each
## made on one of [param from]'s document's parts made on [param to]'s
## ([param map], [method pairs]), each made by anything else (a panel, the
## window) as it is; one made by [param from]'s document's own parts that
## cannot be made on [param to]'s (a lambda) left as [param to] has it. How a
## new document's builder is set as the window set its first.
static func copy_hooks(from: Object, to: Object, map: Dictionary) -> void:
	var script: Script = from.get_script() as Script
	if script == null:
		return
	for called: StringName in _names_of(script):
		var value: Variant = from.get(called)
		if typeof(value) != TYPE_CALLABLE or not (value as Callable).is_valid():
			continue
		var moved: Variant = _moved_callable(value, map)
		if moved != null:
			to.set(called, moved)
		elif not map.has((value as Callable).get_object()):
			to.set(called, value)


## [param callable] made on the other document's part ([param map]), the same
## method and arguments; null when it is not one of the parts' or cannot be
## made so (a lambda).
static func _moved_callable(callable: Callable, map: Dictionary) -> Variant:
	if not callable.is_valid():
		return null
	var object: Object = callable.get_object()
	if object == null or not map.has(object):
		return null
	var method: StringName = callable.get_method()
	var other: Object = map[object]
	if method == StringName() or not other.has_method(method):
		return null
	var made := Callable(other, method)
	var unbound: int = callable.get_unbound_arguments_count()
	if unbound > 0:
		made = made.unbind(unbound)
	var bound: Array = callable.get_bound_arguments()
	if not bound.is_empty():
		made = made.bindv(bound)
	return made


## What under [param root] still holds [param doc] while it is not shown,
## [param docs] the window's documents: each field, Callable and connection
## that would act on it as though it were, "Class.field" or "signal -> what".
## Empty when only its own parts and actors working in it hold it.
static func holders(root: Node, doc: ModelDocument, docs: Array) -> PackedStringArray:
	var mine: Dictionary = {}
	for part: Object in [doc.world, doc.builder, doc.store, doc.builder.lattice]:
		if part != null:
			mine[part] = true
	var scenery: Dictionary = doc.store.scenery if doc.store != null else {}
	var out := PackedStringArray()
	var walked: Dictionary = _walk(root, docs, func(object: Object, names: Array[StringName]) -> Array:
		var next: Array = []
		for called: StringName in names:
			var value: Variant = object.get(called)
			match typeof(value):
				TYPE_OBJECT:
					if value == null or not is_instance_valid(value):
						continue
					if mine.has(value):
						out.append("%s.%s" % [_called(object), called])
					else:
						next.append(value)
				TYPE_DICTIONARY:
					if doc.store != null and is_same(value, scenery):
						out.append("%s.%s (scenery)" % [_called(object), called])
				TYPE_CALLABLE:
					var callable: Callable = value
					if callable.is_valid() and mine.has(callable.get_object()):
						out.append("%s.%s (a Callable)" % [_called(object), called])
		return next)
	for part: Object in mine:
		for signal_info: Dictionary in part.get_signal_list():
			var signal_name: StringName = StringName(str(signal_info["name"]))
			for connection: Dictionary in part.get_signal_connection_list(signal_name):
				var target: Object = (connection["callable"] as Callable).get_object()
				if target != null and walked.has(target.get_instance_id()):
					out.append("%s.%s -> %s" % [_called(part), signal_name, _called(target)])
		for connection: Dictionary in part.get_incoming_connections():
			var heard: Signal = connection["signal"]
			var emitter: Object = heard.get_object()
			if emitter != null and walked.has(emitter.get_instance_id()):
				out.append("%s.%s -> %s" % [_called(emitter), heard.get_name(), _called(part)])
	return out


## [param object] named for a list: its class and, for a node, its name.
static func _called(object: Object) -> String:
	if object == null:
		return "null"
	var script: Script = object.get_script() as Script
	var kind: String = script.get_global_name() if script != null else ""
	if kind.is_empty() and script != null:
		kind = script.resource_path.get_file().get_basename()
	if kind.is_empty():
		kind = object.get_class()
	return "%s(%s)" % [kind, (object as Node).name] if object is Node else kind
