## The window's documents ([ModelDocument]) and its tabs onto them ([DocView]):
## one per window, Main's "Documents".
##
## A window holds one model yet, replaced in place as it always was
## (docmodel.md, section 4, step 1): one document holding Main's BrickWorld,
## Builder and ModelStore ([method hold]), and one tab of the whole model onto
## it. What reads "the model" from outside Main reads it here
## ([method active_doc]), so that a window holding several can answer each
## with its own.
class_name DocumentManager
extends Node

var docs: Array[ModelDocument] = []
## In the order the tabs stand.
var views: Array[DocView] = []
var _active: DocView = null


## The tab shown: the model the person sees, and what "the model" is to
## whatever holds no document of its own. Null before the window holds one.
func active() -> DocView:
	return _active


## The window's model as Main holds it, [param world], [param builder] and
## [param store] (null until Main makes it: [member ModelDocument.store]), held
## as its one document and shown in its one tab.
func hold(world: BrickWorld, builder: Builder, store: ModelStore = null) -> ModelDocument:
	var doc := ModelDocument.new(world, builder, store)
	var view := DocView.new(doc)
	docs.append(doc)
	views.append(view)
	_active = view
	# What an intent begun now acts on (Builder.Intent).
	ModelDocument.show(doc)
	return doc


## The document the window [param app] (Main) shows: the model a tool, a panel
## or a layer acts on when it acts on "the model". Read by its name, as they
## read the window's other fields.
static func active_doc(app: Object) -> ModelDocument:
	return (app.get("_docs") as DocumentManager).active().doc
