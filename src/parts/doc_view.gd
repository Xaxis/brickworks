## One tab onto a document ([ModelDocument]): the whole model, or a lens onto
## one of its submodels, with a camera of its own.
##
## While a window holds one model it has one of these, of the whole model:
## its lens and its camera are what a second tab will need (docmodel.md,
## sections 3.1 and 3.2), kept here so that nothing else grows a copy.
class_name DocView
extends RefCounted

var doc: ModelDocument
## The submodel the tab shows, by its definition; "" for the whole model,
## which is all a tab shows yet.
var lens: String = ""
## Where the tab looks from (CadCamera.state), kept while another tab is
## shown and put back when it is shown again (CadCamera.put_state); {} for
## a tab that has not been left.
var camera: Dictionary = {}


func _init(onto: ModelDocument) -> void:
	doc = onto
