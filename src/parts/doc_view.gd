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
## Whether its model had changes not saved when it was last shown: its dot on
## the strip while another tab is shown (the model shown says its own).
var dirty: bool = false
## A tab brought back at a start from tabs.json whose work is read from its
## journal the first time it is shown (Main._load_journal): {"journal",
## "said", "title"}; {} once read, or for any other tab.
var pending: Dictionary = {}
## The file on the computer its model's Save writes (ModelBar.disk), kept
## while another tab is shown: the bar holds the shown model's alone, and a
## Save in another tab of the same name wrote over this one's file.
var disk: FileBinding = null
## Its number among the open Untitled tabs (Main._title_of): 1 for
## "Untitled", 2 for "Untitled 2"; 0 while its model has a name. Kept while it
## stays open and Untitled, so a tab's words never change under the pointer.
var untitled: int = 0
## What the tab says in Untitled's place while it holds nothing because the
## model it was opened for did not come (Main._link_led_nowhere: "No model at
## this link"); "" as a rule. Its model's own name stays Untitled.
var trouble: String = ""


func _init(onto: ModelDocument) -> void:
	doc = onto
