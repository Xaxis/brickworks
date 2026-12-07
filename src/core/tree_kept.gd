## What the app keeps for as long as it runs, held by its SceneTree in place
## of a static var: a hub the whole app posts to or connects to, a hook a
## probe swaps.
##
##   static func board() -> Notices:
##       return TreeKept.one(&"notices", Notices)
##
## A static var lives until the engine unloads the scripts, after the tree
## and every node in it are gone. A lambda kept in one (a Callable, a list's
## action, a connection to a static object's signal) is freed then, after
## the script that made it, and that corrupts the heap: "malloc_consolidate():
## unaligned fastbin chunk" or "corrupted size vs. prev_size", the process
## aborted at quit. The bell's list (Notices) kept main.gd's lambda for a
## note's button, and own_file and versions passed every check and then
## died at quit, every run (quitcrash, 12-07). Kept on the tree, it is freed
## with the tree, while the scripts are still loaded. A static that holds
## only a Node, or a method's Callable, is safe; tests/test_static_lambdas.py
## refuses a static that may hold a lambda.
class_name TreeKept
extends RefCounted


## The one [param script] object kept on the tree under [param key], made
## the first time it is asked for. On the main thread only.
static func one(key: StringName, script: GDScript) -> Object:
	var tree: MainLoop = Engine.get_main_loop()
	# get_meta with no default but null prints an error for a key not there.
	if not tree.has_meta(key):
		tree.set_meta(key, script.new())
	return tree.get_meta(key)
