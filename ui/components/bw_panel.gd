## A panel over the model, held by a kept BwDialog (a BwSheet on a phone):
## Share, Settings and the keys, Account, the Library, My collection.
##
## The panel (a Control the app keeps, with what was typed and chosen in
## it) is the dialog's body. Showing it opens the dialog and hiding it
## closes it, so whatever showed or hid it before (a menu, a key, a press
## over MCP, a check, HudFront.show_panel) opens and closes it now; and the
## dialog's own close, its × and Escape, hides it. Each of these panels had
## a Close of its own, at its foot in some and at its top in others, and
## Escape closed some and not others: there is one law now
## (docs/APP_DESIGN_SYSTEM.md, Closing).
##
##   _share = BwPanel.hold(self, "Share this model", share_panel, 560.0, 720.0)
##   share_panel.visible = true      # opens it, as its × closes it
##
## Opened, it is a dialog or a sheet as the window is then: a window turned
## or narrowed since it was last open gets the other, the panel moved into
## it with everything it holds.
class_name BwPanel
extends RefCounted

## Meta on the panel naming its BwPanel ([method of]).
const META := &"bw_panel"

## The panel held.
var content: Control
## The kept dialog (or sheet) that holds it now.
var dialog: BwDialog
var title: String
var wide: float
var tall: float
var _host: Node


## [param panel] held over [param host]'s window, titled [param words],
## [param wide_units] wide and [param tall_units] tall at most (0: as tall
## as it is). Hidden until it is shown.
static func hold(host: Node, words: String, panel: Control, wide_units: float = 520.0,
		tall_units: float = 0.0) -> BwPanel:
	var made := BwPanel.new()
	made._host = host
	made.content = panel
	made.title = words
	made.wide = wide_units
	made.tall = tall_units
	panel.visible = false
	if panel.get_parent() != null:
		panel.get_parent().remove_child(panel)
	made._make()
	panel.set_meta(META, made)
	panel.visibility_changed.connect(made._follow)
	return made


## The BwPanel holding [param panel], or null.
static func of(panel: Control) -> BwPanel:
	return panel.get_meta(META) as BwPanel if panel != null and panel.has_meta(META) else null


## Whether it is up.
func is_open() -> bool:
	return dialog != null and dialog.is_shown()


## Whether it is a phone's sheet now: a panel lays itself out for a finger.
func on_phone() -> bool:
	return dialog is BwSheet


## Its title, as what it shows changes (Settings: AI).
func set_title(words: String) -> void:
	title = words
	dialog.set_title(words)


## Its size, as what it shows changes (the keys sheet is wider than
## Settings).
func set_size(wide_units: float, tall_units: float) -> void:
	wide = wide_units
	tall = tall_units
	dialog.width = wide_units
	dialog.height = tall_units


func _make() -> void:
	dialog = BwDialog.panel(_host, title, content, wide, tall)
	dialog.answered.connect(_answered)
	# Its answers in the dialog's foot, under its body as that scrolls: the
	# foot it built (BwDialog.foot), carried along from the dialog it was in.
	if content.has_method(&"dialog_foot"):
		dialog.hold_foot(content.call(&"dialog_foot") as Control)


## Closed by its × or Escape: the panel hidden, as its own Close did.
func _answered(_said: BwDialog.Result) -> void:
	content.visible = false


## The panel shown or hidden by anything: the dialog follows. Not while it
## is being moved into another (taken out of the tree, a shown panel says
## it was hidden), nor while it is lent out of its dialog: Account's menu
## lives in a popover under the face while open (AccountPanel), and the
## engine tells a panel it changed whenever anything round it is shown or
## hidden. As the popover went, its panel heard so with its own flag still
## on, and this opened the "Your account" dialog behind it: an empty sheet
## and its dim over the whole window, the panel's move home failing in the
## popover's busy column and the panel freed with it (contrast2, 12-09).
func _follow() -> void:
	if _moving or not dialog.is_ancestor_of(content):
		return
	if content.visible and not is_open():
		_open()
	elif not content.visible and is_open():
		dialog.close(BwDialog.Result.DISMISSED)


## Moving the panel into a dialog of the other kind.
var _moving: bool = false


func _open() -> void:
	# In points, as BwDialog.create chooses (uxaudit): in units a phone's
	# browser (735 units across 390 points) read as wide, and every opening
	# made its sheet again.
	var narrow: bool = BwTheme.narrow(_host.get_viewport().get_visible_rect().size.x
		/ BwTheme.surface_scale_now())
	if narrow != (dialog is BwSheet):
		_moving = true
		var old: BwDialog = dialog
		content.get_parent().remove_child(content)
		_make()
		# What it laid over itself (an editor) goes with it.
		for laid: Control in old.covers():
			dialog.cover(laid)
		old.queue_free()
		content.visible = true
		_moving = false
	# Laid out for a finger (a phone's sheet, a tablet's dialog), everything a
	# finger presses a fingertip each way and no words under 12, by the app's
	# TouchSizing (found by its group, so the component needs none of it), as
	# it made the HUD's panels before they were dialogs. Only in a sheet, a
	# tablet held sideways had the builder's 17-point swatches (uxaudit2).
	if dialog is BwSheet or BwTheme.touch or BwTheme.surface_touch:
		var sizing: Node = _host.get_tree().get_first_node_in_group(&"touch_sizing")
		if sizing != null and sizing.has_method(&"fingers"):
			sizing.call(&"fingers", content)
			if dialog.held_foot() != null:
				sizing.call(&"fingers", dialog.held_foot())
		# And on a phone no wider than its sheet: a desk's rows flow, its long
		# lines wrap (My collection's What I own ran 300 points past a 390
		# phone).
		if dialog is BwSheet and sizing != null and sizing.has_method(&"fit_sheet"):
			sizing.call(&"fit_sheet", content, dialog)
	# A menu off the app bar stands under its control (BwDialog.anchor).
	dialog.anchor = anchor_to.call() as Control if anchor_to.is_valid() else null
	dialog.ask()


## Where it stands, for a menu off the app bar (Your account under the
## account's button): a Callable giving that control as it opens, which the
## dialog stands under where it is shown (BwDialog.anchor). Unset: centred.
var anchor_to: Callable
