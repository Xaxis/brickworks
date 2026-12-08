## The window's documents ([ModelDocument]) and its tabs onto them ([DocView]):
## one per window, Main's "Documents".
##
## Its first document holds Main's BrickWorld, Builder and ModelStore ([method
## hold]), and one tab of the whole model onto it. What reads "the model" from
## outside Main reads it here ([method active_doc]), so that a window holding
## several answers each with its own.
##
## With document tabs on ([method tabs_on]: always, but for a check that turns
## them off; docmodel.md section 4, step 4), Open and New go to a document of
## their own ([method add]), each with its own world, builder, lattice and store
## under this node, and [method show_view] switches the window between them:
## Main's model fields, its panels and whatever follows "the model" move to the
## one shown ([signal active_changed], Main._show_document), and the hidden one
## stays as it was, still autosaving, changed only by an actor that holds it
## (a design run, Build together).
class_name DocumentManager
extends Node

## The tab shown changed from [param was] to [param view]: what follows "the
## model" moves to [param view]'s document (Main._show_document).
signal active_changed(view: DocView, was: DocView)
## [param view], shown still, is about to be left ([method show_view]): what
## the window holds of it is put away while it is the model shown
## (Main._leave_document), before [signal active_changed].
signal leaving(view: DocView)
## Every document's work was just written ([method write_all]): what the next
## start reads of the window's tabs is written too (Main._keep_tabs).
signal wrote_all

## Document tabs off for this run: a check of the window that holds one model,
## replaced in place (editrev5 --er5-flag=off), set before the window is made.
static var off: bool = false

var docs: Array[ModelDocument] = []
## In the order the tabs stand.
var views: Array[DocView] = []
var _active: DocView = null


## Whether Open and New go to a document of their own, and the strip's + and ×
## open and close tabs: always, but for a check that turns them [member off].
##
## Not a setting. It was ShellPrefs' "doc_tabs", which no Settings row ever
## showed, and ShellPrefs.put wrote every default to shell.cfg with whatever
## it was saving: each browser that used rel-m396 or rel-m397, while the
## default was false, kept doc_tabs=false and read it back as a choice. There
## the + and × were the bar's New in place, a "Start a new model?" or the
## model emptied, never a tab (the owner, 12-07: "the new tab and close tab
## features in the app dont work at all"; tabfix).
static func tabs_on() -> bool:
	return not off


## The tab shown: the model the person sees, and what "the model" is to
## whatever holds no document of its own. Null before the window holds one.
func active() -> DocView:
	return _active


## Every open document's working model written now (ModelStore.write_now),
## the hidden ones' as well as the one shown, then [signal wrote_all]: what
## the window does as it goes (quit, a page hidden, the browser taking its
## drawing back, an update). Writing only the shown one lost a hidden
## document's edit still in its autosave's wait (editrev5 F2). The files
## that hold them, for a caller that waits for them to be stored.
func write_all() -> PackedStringArray:
	var out := PackedStringArray()
	for doc: ModelDocument in docs:
		if not doc.is_open or doc.store == null or not is_instance_valid(doc.store):
			continue
		var path: String = doc.store.write_now()
		if not path.is_empty():
			out.append(path)
	wrote_all.emit()
	return out


## The window's model as Main holds it, [param world], [param builder] and
## [param store] (null until Main makes it: [member ModelDocument.store]), held
## as its one document and shown in its one tab.
func hold(world: BrickWorld, builder: Builder, store: ModelStore = null) -> ModelDocument:
	var doc := ModelDocument.new(world, builder, store)
	var view := DocView.new(doc)
	docs.append(doc)
	views.append(view)
	ModelDocument.open_count = docs.size()
	_active = view
	# What an intent begun now acts on (Builder.Intent).
	ModelDocument.show(doc)
	return doc


## [param doc] held as another of the window's documents, its tab put to the
## right of the one shown; not shown yet ([method show_view]). Its tab.
func add(doc: ModelDocument) -> DocView:
	var view := DocView.new(doc)
	docs.append(doc)
	views.insert(views.find(_active) + 1 if _active != null else views.size(), view)
	ModelDocument.open_count = docs.size()
	return view


## [param view] shown: the window's model from now ([signal active_changed]).
## Nothing when it is shown already.
func show_view(view: DocView) -> void:
	if view == _active or not views.has(view):
		return
	var was: DocView = _active
	if was != null:
		leaving.emit(was)
	_active = view
	ModelDocument.show(view.doc)
	active_changed.emit(view, was)


## The tab at [param from] moved to stand at [param to] (a drag along the
## strip); the tab shown stays shown.
func move_view(from: int, to: int) -> void:
	if from < 0 or from >= views.size() or to < 0 or to >= views.size() or from == to:
		return
	var view: DocView = views[from]
	views.remove_at(from)
	views.insert(to, view)


## [param view] taken off the strip, not shown (DocumentManager.show_view
## another first): its document closed for good ([method ModelDocument
## .is_open] false, its world and builder freed), or, for the window's first
## document ([param keep]), kept hidden and empty for the next new tab to
## take: Main's own world, builder and store, which the tab's autosave and
## the scene's paths are of.
func remove(view: DocView, keep: bool = false) -> void:
	if view == _active or not views.has(view):
		return
	views.erase(view)
	if keep:
		return
	var doc: ModelDocument = view.doc
	docs.erase(doc)
	ModelDocument.open_count = docs.size()
	doc.is_open = false
	for node: Node in [doc.world, doc.builder]:
		if node != null and is_instance_valid(node):
			node.queue_free()


## The window's first document, Main's own (hold), while it is off the strip
## ([method remove] keep): the next new tab's; null while it is on it.
func parked() -> ModelDocument:
	if docs.is_empty():
		return null
	return docs[0] if view_of(docs[0]) == null else null


## [param doc], kept off the strip ([method remove] keep), put back on it to
## the right of the tab shown, not shown yet. Its tab.
func unpark(doc: ModelDocument) -> DocView:
	var view := DocView.new(doc)
	views.insert(views.find(_active) + 1 if _active != null else views.size(), view)
	return view


## The tab of [param doc], the whole model's; null for none.
func view_of(doc: ModelDocument) -> DocView:
	for view: DocView in views:
		if view.doc == doc:
			return view
	return null


## The document whose parts [param world] is; null for none (a copy, a stage).
func doc_of_world(world: BrickWorld) -> ModelDocument:
	for doc: ModelDocument in docs:
		if doc.world == world:
			return doc
	return null


## The tab [param step] tabs along from the one shown (1 the next, -1 the one
## before), round the ends; the one shown when it is the only one.
func view_along(step: int) -> DocView:
	if views.is_empty():
		return null
	var at: int = maxi(views.find(_active), 0)
	return views[posmod(at + step, views.size())]


## Whether [param doc] is nobody's work yet: a new model, untitled, bound to no
## file, nothing built and nothing to undo. What Open and New replace in place
## rather than open beside (docmodel.md 3.4).
static func untouched(doc: ModelDocument) -> bool:
	if doc == null or doc.store == null or doc.world == null or doc.restoring:
		return false
	var store: ModelStore = doc.store
	# The first visit's example car, untouched, is nobody's either (ModelStore
	# .unkept): Simple's plate and an open take its place, as they always did.
	if store._unkept_now():
		return true
	return store.title == ModelStore.UNTITLED and store.own_file().is_empty() \
		and doc.world.brick_count() - store.scenery.size() <= 0 and doc.builder.history_depth() == 0


## The document the window [param app] (Main) shows: the model a tool, a panel
## or a layer acts on when it acts on "the model". Read by its name, as they
## read the window's other fields.
static func active_doc(app: Object) -> ModelDocument:
	return (app.get("_docs") as DocumentManager).active().doc
