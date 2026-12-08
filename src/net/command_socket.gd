## A way in for a session that is not the one inside the app.
##
## The app already holds a design loop: a model proposes placements, the
## real catalogue and the real collision lattice answer, and what holds
## together goes on the baseplate. All of that is reachable through
## [method Assistant.use_tool]. The only thing tying it to Anthropic is
## who is calling.
##
## So this listens on a local port and hands the same tools to whoever
## connects — in practice a Claude Code session, through
## [code]tools/brickworks_mcp.py[/code], which speaks MCP on its stdin
## and relays to here. A person with a session already open then builds
## in Brickworks without pasting an API key into it, and watches the
## bricks land in the window while they do.
##
## Deliberately small: one JSON object per line, in and out.
##
##   in   {"id": 7, "tool": "search_parts", "input": {"query": "wedge"}}
##   out  {"id": 7, "ok": true, "content": [{"type": "text", ...}]}
##   out  {"id": 7, "ok": false, "error": "..."}
##
## [code]{"tool": "__tools__"}[/code] answers with the tool list and
## [code]{"tool": "__about__"}[/code] with how to design well here, so
## the relay never carries a copy of either that could go stale.
##
## 127.0.0.1 only, and off unless asked for. An open port that drives the
## app is not something to have running by default, and binding the
## wildcard address would offer it to the network.
class_name CommandSocket
extends Node

## Where it listens when no port is given. Chosen high and odd enough to
## be nobody else's default; parallel sessions should pass their own.
const PORT := 8787

## A line longer than this is a client that is not speaking the protocol.
## Without a ceiling, a stray stream of bytes with no newline in it grows
## the buffer until the app dies.
const LONGEST_LINE := 1 << 22

## Raised when a client connects or leaves, so the window can say so.
signal attached(how_many: int)

## What a client asked for, for the status line. Not the answer: an
## answer can be a megabyte of PNG.
signal asked(tool: String)

var assistant: Assistant
## The app itself, for the two things only it can do.
var app: Node = null

## Calls from outside at their work now, on any socket (the port's, and the
## web connector's). What one puts down is the session's, and Main shows it
## whole rather than assembling it (BuildPlayback), so the model on screen
## is the one the answer describes. A design Claude submitted to a tab in
## view went on going up for 2.5 s after Claude was told it was built: on a
## graphics card that is 150 frames (tools/web/arrival_check.mjs, 2026-10-13).
static var _at_work: int = 0


## Whether a call from outside is at its work now.
static func at_work() -> bool:
	return _at_work > 0

## One connection, with everything about it in one place.
##
## Held as objects rather than as parallel arrays indexed by position.
## Position is not stable: a client that goes while another is mid-tool
## shifts every index after it, and the answer to the request in flight
## is then written to whoever moved into that slot — a picture of the
## model arriving on a connection that asked for a search, and nothing
## at all arriving on the one that is waiting.
class Client extends RefCounted:
	var peer: StreamPeerTCP
	var buffer := PackedByteArray()
	## Decided from the first bytes and never revisited: a line of JSON
	## begins with a brace, an HTTP request with a verb. One port serves
	## both, so a shipped app needs no helper process to be an MCP
	## server and the shell tools keep the protocol they had.
	var speaks_http: bool = false
	var decided: bool = false
	## True while a tool is still being awaited for this client. A tool
	## may take seconds — fetching geometry, drawing a picture — and a
	## second request arriving meanwhile must not be answered first.
	var busy: bool = false
	## Set when the connection has gone, so a tool that finishes after
	## that has something to check rather than writing into nothing.
	var gone: bool = false
	## This connection's own name, for what a call on it marks as its
	## session's when it names no chat (AppTools.connection).
	var id: String = "line-" + Crypto.new().generate_random_bytes(8).hex_encode()


var _server := TCPServer.new()
var _clients: Array[Client] = []
var _port := PORT

## One tool at a time, across every client.
##
## Each client already answers its own requests in order. That is not
## enough: a session may open several connections and send a call down
## each at the same moment — Claude Code does, three look_at_model in
## one breath — and the app is one app. One baseplate, one lattice, one
## thing that takes pictures. Two picture takers sharing a viewport
## interleave their waits and at least one never gets the frame it was
## waiting for, so its call sits there until the relay gives up three
## minutes later. That is not a hypothetical: a real design run of the
## USS Voyager reported "the renderer keeps timing out" and spent its
## last ten minutes unable to look at what it had built.
var _in_hand: int = 0
## How long a queued call will wait before saying so. The relay gives up
## at three minutes, and a message is better than its silence. A
## variable rather than a constant so that a probe can shorten it:
## waiting a hundred seconds to watch a deadline fire is not a check
## anybody will run.
var queued_for: float = 100.0


## Start listening. Returns false, and says why, when the port is taken —
## which on this machine usually means another session got there first.
func listen(port: int = PORT) -> bool:
	_port = port
	var error: Error = _server.listen(port, "127.0.0.1")
	if error != OK:
		push_error("command socket: port %d is not available (%s). " % [
			port, error_string(error)]
			+ "Another Brickworks is probably listening; pass --mcp=PORT.")
		return false
	print("command socket: listening on 127.0.0.1:%d" % port)
	return true


func stop() -> void:
	for client: Client in _clients:
		client.gone = true
		client.peer.disconnect_from_host()
	_clients.clear()
	_server.stop()


func port() -> int:
	return _port


func _process(_delta: float) -> void:
	if not _server.is_listening():
		return
	while _server.is_connection_available():
		var client := Client.new()
		client.peer = _server.take_connection()
		# Nagle's algorithm batches small writes, which for a protocol
		# of one small line per answer means the answer sits in a buffer
		# until something else is sent.
		client.peer.set_no_delay(true)
		_clients.append(client)
		attached.emit(_clients.size())
	for i in range(_clients.size() - 1, -1, -1):
		var client: Client = _clients[i]
		if not _pump(client):
			client.gone = true
			_clients.remove_at(i)
			attached.emit(_clients.size())


## Read what a client sent and answer any whole line in it. Returns
## false when the client has gone.
func _pump(client: Client) -> bool:
	client.peer.poll()
	if client.peer.get_status() != StreamPeerTCP.STATUS_CONNECTED:
		return false
	var waiting: int = client.peer.get_available_bytes()
	if waiting > 0:
		var got: Array = client.peer.get_data(waiting)
		if got[0] != OK:
			return false
		client.buffer.append_array(got[1])
	if client.buffer.size() > LONGEST_LINE:
		push_error("command socket: a client sent %d bytes with no newline"
			% client.buffer.size())
		return false
	# One at a time, in order. The rest of the buffer waits.
	if client.busy:
		return true

	if not client.decided and client.buffer.size() >= 4:
		var opening: String = client.buffer.slice(0, 8).get_string_from_utf8()
		client.speaks_http = (opening.begins_with("POST ")
			or opening.begins_with("GET ") or opening.begins_with("OPTIONS ")
			or opening.begins_with("HEAD ") or opening.begins_with("DELETE "))
		client.decided = true
	if client.speaks_http:
		return _pump_http(client)

	var newline: int = client.buffer.find(10)
	if newline < 0:
		return true
	var line: String = client.buffer.slice(0, newline).get_string_from_utf8()
	client.buffer = client.buffer.slice(newline + 1)
	if line.strip_edges().is_empty():
		return true
	client.busy = true
	_answer(client, line)
	return true


# -- MCP over HTTP -------------------------------------------------------
#
# The same tools, spoken the way an MCP client expects, so Claude Code
# attaches to the app directly:
#
#   claude --mcp-config '{"mcpServers":{"brickworks":
#     {"type":"http","url":"http://127.0.0.1:8787/mcp"}}}'
#
# One request, one response: every tool here answers once, which is the
# shape the spec calls a plain JSON response rather than an event stream.
# Except when the tools have changed since the session listed them
# (2026-10-13): the app was updated, and the session, still attached to the
# same port, would go on with the old list for good. Each session is handed
# an id at initialize that carries a short hash of the list it was given
# ([method tools_listed]), so even an app started since knows; its next
# request is answered as an event stream with
# notifications/tools/list_changed ahead of the answer, or, for a client
# that takes JSON alone, with the same said in words at the end of a call's
# answer. Once each time.


## A whole request, or nothing yet. Returns false when the client has gone.
##
## Counted in bytes, because Content-Length is. Counted in characters, a
## body with one accented letter in it is one short for ever: the app
## waits for a byte that never comes, and the session that sent it waits
## ten minutes to be told it timed out. That was a tower of Orthanc whose
## notes put "the palantír" on the summit: every call without an accent
## worked, and both submits with one never arrived.
func _pump_http(client: Client) -> bool:
	var blank: int = _find_bytes(client.buffer, "\r\n\r\n")
	var gap: int = 4
	if blank < 0:
		blank = _find_bytes(client.buffer, "\n\n")
		gap = 2
	if blank < 0:
		return true
	var head: String = client.buffer.slice(0, blank).get_string_from_utf8()
	var wanted: int = 0
	for line: String in head.split("\n"):
		var at: String = line.strip_edges().to_lower()
		if at.begins_with("content-length:"):
			wanted = at.split(":")[1].strip_edges().to_int()
	var body_from: int = blank + gap
	if client.buffer.size() - body_from < wanted:
		return true
	var body: String = client.buffer.slice(body_from,
		body_from + wanted).get_string_from_utf8()
	# Whatever came after this request is the start of the next one.
	client.buffer = client.buffer.slice(body_from + wanted)
	client.busy = true
	_serve_http(client, head, body)
	return true


static func _find_bytes(haystack: PackedByteArray, needle: String) -> int:
	var wanted: PackedByteArray = needle.to_ascii_buffer()
	var first: int = wanted[0]
	var at: int = haystack.find(first)
	while at >= 0 and at + wanted.size() <= haystack.size():
		if haystack.slice(at, at + wanted.size()) == wanted:
			return at
		at = haystack.find(first, at + 1)
	return -1


func _serve_http(client: Client, head: String, body: String) -> void:
	var first: String = head.split("\n")[0].strip_edges()
	var session: String = _header(head, "mcp-session-id")
	var streams: bool = _header(head, "accept").contains("text/event-stream")
	if _from_a_web_page(head):
		_http(client, 403, JSON.stringify({"error": "This port is for programs "
			+ "on this computer, such as Claude Code. Web pages may not use it."}))
		return
	if first.begins_with("OPTIONS"):
		_http(client, 204, "")
		return
	if first.begins_with("GET") and streams:
		# A client asking for a stream of its own, which the spec answers
		# with 405 when there is none: the word that the tools changed
		# comes with an answer instead.
		_http(client, 405, "")
		return
	if not first.begins_with("POST"):
		# A browser pointed at the port, or a health check.
		_http(client, 200, JSON.stringify({"app": "brickworks",
			"mcp": "post JSON-RPC here"}))
		return

	var parsed: Variant = JSON.parse_string(body)
	if not (parsed is Dictionary):
		_http(client, 400, JSON.stringify({"jsonrpc": "2.0", "id": null,
			"error": {"code": -32700, "message": "not JSON"}}))
		return
	var request: Dictionary = parsed
	var method: String = str(request.get("method", ""))
	# The session a call came on, by the id it was handed at initialize, or
	# this connection when it keeps none.
	var answer: Variant = await answer_rpc(request,
		"mcp-" + session.get_slice(".", 0).left(32) if not session.is_empty() else "http-" + client.id)
	if answer == null:
		# A notification has no id and wants no answer.
		_http(client, 202, "")
		return
	if client.gone:
		return
	var listed: String = tools_listed()
	if method == "initialize":
		# The id says which list this session is about to be given.
		session = "%s.%s" % [Crypto.new().generate_random_bytes(12).hex_encode(), listed]
		_given[session] = listed
		_http(client, 200, JSON.stringify(answer), "Mcp-Session-Id: %s\r\n" % session)
		return
	if session.is_empty():
		_http(client, 200, JSON.stringify(answer))
		return
	if method == "tools/list":
		_given[session] = listed
		_told[session] = listed
	elif _to_be_told(session, listed) and (streams or method == "tools/call"):
		_told[session] = listed
		if streams:
			_http_events(client, [{"jsonrpc": "2.0", "method": "notifications/tools/list_changed"},
				answer])
			return
		var result: Variant = (answer as Dictionary).get("result")
		if result is Dictionary and (result as Dictionary).get("content") is Array:
			((result as Dictionary)["content"] as Array).append({"type": "text", "text": CHANGED_WORDS})
	_http(client, 200, JSON.stringify(answer))


## Whether a request came from a web page rather than a program here.
##
## The port answered every origin, so any page open in a browser while the
## app listened could drive it — clear the baseplate, or save over a file
## anywhere it liked. A browser puts an Origin on every request a page
## makes and Claude Code, curl and Python put none, so an Origin is the
## page. And a Host that is not this machine is a name pointed at it
## (DNS rebinding), which is a page too.
static func _from_a_web_page(head: String) -> bool:
	for line: String in head.split("\n"):
		var at: String = line.strip_edges().to_lower()
		if at.begins_with("origin:"):
			return true
		if at.begins_with("host:"):
			var host: String = at.substr(5).strip_edges()
			if host.begins_with("["):
				host = host.substr(0, host.find("]") + 1)
			elif host.contains(":"):
				host = host.substr(0, host.find(":"))
			if not host in ["127.0.0.1", "localhost", "[::1]"]:
				return true
	return false


## One JSON-RPC request answered, or null for a notification, which wants
## none. The desktop's HTTP port and the web's connector relay
## (src/net/claude_connector.gd) both come here, so the two cannot answer the
## protocol differently. [param caller] names an in-app caller that sends
## neither a chat nor a connection ([constant DESIGNER], [constant TOGETHER]):
## a session of its own to a look's gate ([method asked_of]).
func answer_rpc(request: Dictionary, connection: String = "", caller: String = "") -> Variant:
	var method: String = str(request.get("method", ""))
	var sent_id: Variant = request.get("id")
	var params: Dictionary = request.get("params", {}) as Dictionary
	if sent_id == null:
		return null
	# Sent back as it came. JSON.parse_string makes every number a float, and
	# an id of 1 went back as 1.0, which a strict client (GitHub Copilot's CLI,
	# Codex's: Rust's rmcp) cannot read as an answer to anything: it gave up
	# on the port with "data did not match any variant of JsonRpcMessage".
	if sent_id is float and float(sent_id) == floorf(sent_id):
		sent_id = int(sent_id)

	if method == "initialize":
		var wanted: Variant = params.get("protocolVersion")
		return _result(sent_id, {
			"protocolVersion": wanted if wanted is String else PROTOCOL,
			# The list changes when the app is updated: see "MCP over HTTP",
			# and the relay's own (api/mcp.js) for the web.
			"capabilities": {"tools": {"listChanged": true}},
			"serverInfo": {"name": "brickworks", "version": "1"},
			"instructions": assistant.guidance() if assistant != null else "",
		})
	if method == "ping":
		return _result(sent_id, {})
	if method == "tools/list":
		return _result(sent_id, {"tools": served_tools()})
	if method == "tools/call":
		var name: String = str(params.get("name", ""))
		var input: Dictionary = params.get("arguments", {}) as Dictionary
		if name.is_empty() or assistant == null:
			return _result(sent_id, {"isError": true, "content": [
				{"type": "text", "text": "no tool named"}]})
		# The viewer's own, from the card in Claude (ViewerTools): read at
		# once, whoever has the app, and none of the app's tools.
		if ViewerTools.handles(name):
			await _until_whole()
			return _result(sent_id, await _viewer().answer(name, input,
				jobs.running() != null or _in_hand > 0))
		asked.emit(name)
		var call := ToolJobs.Entry.new()
		# The edit door's counts before (ModelDocument): what moved while the
		# call worked is said after it.
		var edits_before: Array = ModelDocument.counts()
		var called: Array = await _call(name, input, call, chat_of(params), who_of(params), connection,
			caller)
		if not bool(called[1]):
			return _result(sent_id, {"isError": true, "content": [
				{"type": "text", "text": QUEUED_OUT}]})
		var content: Array = _as_content(called[0])
		# A change of the call's refused because another model was opened while
		# it worked, or one made outside the model's edit (a fault of the app's,
		# ModelDocument.trip_outside): said to the session, unless its answer
		# said the refusal already.
		var edits: String = ModelDocument.said_since(edits_before)
		if not edits.is_empty() and not (str(called[0]).contains(ModelDocument.last_refusal)
				and ModelDocument.tripped == int(edits_before[0])):
			content.append({"type": "text", "text": edits})
		# A run kept to a list of parts (PartsOnly): whatever laid a part off
		# it, the session hears of it after the call that left it there.
		var barred: String = PartsOnly.on_model(assistant.world, assistant.scenery,
			assistant.library)
		if not barred.is_empty():
			content.append({"type": "text", "text": barred})
		# A newer build is live than this tab's (NewerBuild): Claude is told
		# once, as the person is by the banner.
		if not _told_newer and not NewerBuild.live().is_empty():
			_told_newer = true
			content.append({"type": "text", "text": NEWER_WORDS})
		var result: Dictionary = {"content": content, "isError": false}
		# For a client that shows the model beside the call (ModelViews),
		# asked for by the relay: the content above is the same either way.
		if ModelViews.asked(params):
			var meta: Dictionary = await _viewer_meta(name, input, call)
			if not meta.is_empty():
				result["_meta"] = meta
		return _result(sent_id, result)
	if method in ["resources/list", "prompts/list"]:
		return _result(sent_id, {"resources": [], "prompts": []})
	return {"jsonrpc": "2.0", "id": sent_id,
		"error": {"code": -32601, "message": "no method %s" % method}}


var _views := ModelViews.new()
var _viewer_tools: ViewerTools = null

## Where a call's _meta says which job it is, for the card in Claude: {id,
## tool, done, input (its from and name)}. On the answer that started one,
## so the card beside that call follows it to its end, and on the job
## tool's.
const JOB_KEY := "brickworks/job"


## What a viewer is given with [param name]'s answer (asked for by the
## relay, for a client that shows pages). A call that became a job carries
## nothing of the model yet, only which job; the job tool's answer, once
## the job is done, carries what the call's own would have (ModelViews),
## drawn once for that job. [param call] is the call's own entry: its id is
## set when it became a job.
func _viewer_meta(name: String, input: Dictionary, call: ToolJobs.Entry) -> Dictionary:
	if name == ToolJobs.TOOL:
		var job: ToolJobs.Entry = jobs.asked_about(input)
		if job == null:
			return {}
		var meta: Dictionary = {JOB_KEY: _job_said(job)}
		if job.finished and job.answer != null and ModelViews.TOOLS.has(job.tool):
			if job.shown.is_empty():
				job.shown = await _shown(job.tool)
			if not job.shown.is_empty():
				meta[ModelViews.KEY] = job.shown
		return meta
	if not ModelViews.TOOLS.has(name):
		return {}
	if call.id > 0:
		return {JOB_KEY: _job_said(call)}
	var shown: Dictionary = await _shown(name)
	return {ModelViews.KEY: shown} if not shown.is_empty() else {}


## Of what the call was asked, only what the card shows (the side a picture
## is from, the model's name): a design's bricks are no business of _meta's.
static func _job_said(job: ToolJobs.Entry) -> Dictionary:
	var asked: Dictionary = {}
	for key: String in ["from", "name"]:
		if job.input.get(key) is String:
			asked[key] = job.input[key]
	return {"id": job.id, "tool": job.tool, "done": job.finished, "input": asked}


## What the viewer is shown of the model after [param name]'s call: {} when
## the call became a job (the model is still being built) or the app is
## another call's, rather than wait for it. [param whole]: the turntable,
## for a viewer that cannot draw in 3D.
func _shown(name: String, whole: bool = false) -> Dictionary:
	if assistant == null or jobs.running() != null or _in_hand > 0:
		return {}
	_in_hand += 1
	var shown: Dictionary = await _views.of(assistant, name, whole)
	_hand_back()
	return shown


func _viewer() -> ViewerTools:
	if _viewer_tools == null:
		_viewer_tools = ViewerTools.new()
		_viewer_tools.pictures = func() -> Dictionary: return await _shown("look_at_model", true)
	_viewer_tools.assistant = assistant
	_viewer_tools.app = app
	_viewer_tools.scenes = _views.scene
	return _viewer_tools


var _told_newer: bool = false
const NEWER_WORDS := ("Brickworks has been updated since this tab opened. The tab goes on "
	+ "working, but saves nothing to the person's saved models until it reloads: ask them to "
	+ "press Reload, above the model, when it suits them. The model comes back as it is, and "
	+ "the new version's tools with it.")


static func _result(sent_id: Variant, result: Dictionary) -> Dictionary:
	return {"jsonrpc": "2.0", "id": sent_id, "result": result}


## The tools, as tools/list gives them. The title twice, as MCP has it:
## the tool's own (Tool.title, what Anthropic's quickstart sets and a
## directory's scan may read) and its annotations' (2026-11-03, claudedir).
func served_tools() -> Array:
	var listed: Array = []
	for one: Dictionary in catalogue():
		var hints: Dictionary = one.get("annotations", {})
		listed.append({
			"name": one.get("name", ""),
			"title": str(hints.get("title", one.get("name", ""))),
			"description": one.get("description", ""),
			"inputSchema": one.get("input_schema", {}),
			"annotations": hints,
		})
	return listed


## Every tool a session is served, in the app's own shape, each with its
## MCP annotations ([constant HINTS]): what __tools__ answers, and so what
## tools/mcp_tools.json and tools/brickworks_mcp.py carry.
func catalogue() -> Array:
	var listed: Array = []
	if assistant == null:
		return listed
	for tool: Variant in assistant.tool_catalogue() + _own_tools():
		var one: Dictionary = (tool as Dictionary).duplicate()
		one["annotations"] = annotations(str(one.get("name", "")))
		listed.append(one)
	return listed


## What each tool does to the person's work, said to every client with the
## list as MCP's tool annotations: a title, and whether it only looks
## (readOnlyHint), can take work away (destructiveHint), does no more when
## called twice alike (idempotentHint) and fetches from outside Brickworks
## (openWorldHint). Claude reads them in deciding what to ask the person
## about; what the person has chosen in Claude stands over them. One row
## per tool served — mcp_sync_probe fails on a tool without one — and
## read_only_probe calls every tool that looks and holds it to changing
## nothing. The relay's own two, tabs and select_tab, say theirs in
## api/mcp.js.
##   look    changes nothing: not the model, not a file
##   file    writes a file (a picture, an export); the model is unchanged
##   add     changes the model, taking nothing the person built away
##   remove  can take parts away, or put something in the model's place
## And after the kind: "again", called twice alike it does no more than
## once; "world", it fetches from outside Brickworks.
const HINTS := {
	"search_parts": ["Search the parts", "look"],
	"check_design": ["Check a design", "look"],
	"read_guide": ["Read the design guide", "look"],
	"show_technique": ["Show a technique", "look"],
	"find_techniques": ["Find how real sets built it", "look"],
	"find_parts_like": ["Find parts by their look", "look"],
	"place_technique": ["Place a real set's piece", "add"],
	"settle_feature": ["Settle a feature's piece", "add"],
	"plan_scale": ["Plan the scale", "look"],
	"find_reference": ["Find pictures of the real thing", "look", "world"],
	"how_real_sets_build_this": ["What real sets of its kind use", "look"],
	"attachment_points": ["Where a part attaches", "look"],
	"search_gear_ratio": ["Find a gear train", "look"],
	# Lays the person's plain bricks again as ribs, bands and panels.
	"restyle_model": ["Restyle the walls", "remove"],
	"add_rooms": ["Add furnished rooms", "add"],
	"edit_model": ["Edit the model", "remove"],
	"look_at_model": ["List what is built", "look"],
	"view_model": ["Look at the model", "look"],
	"settle_surface": ["Settle the surface pass", "add"],
	"submit_design": ["Build a design", "remove"],
	"add_minifig": ["Add a minifigure", "add"],
	"make_part": ["Make a new part", "add"],
	# It replaces what is on the baseplate.
	"make_art": ["Lay a picture as Brick Art", "remove"],
	"look_at_picture": ["See the chosen picture", "look"],
	"selection": ["What is selected", "look"],
	"edit_selection": ["Change the selection", "remove"],
	"where_to_attach": ["Where a part can go", "look"],
	"choose_sketch": ["Choose a sketch", "remove"],
	# The feature and surface passes lay pieces, for settle_feature and
	# settle_surface to keep or take off again.
	"review_model": ["Review the model", "add"],
	"clear_model": ["Clear the baseplate", "remove", "again"],
	# A file, and the next feature's piece laid: never over the person's.
	"save_model": ["Save the model", "add"],
	"set_floor": ["Set what it stands on", "add", "again"],
	"edit_steps": ["Edit the build steps", "add"],
	"booklet_layout": ["Read the booklet's pages", "look"],
	"edit_booklet": ["Set how a booklet step is printed", "add"],
	# pagesetup: the booklet's page, set the same again does nothing more.
	"page_setup": ["Set up the booklet's page", "add", "again"],
	"lay_flex": ["Lay a hose, tube or chain", "add"],
	"pose_model": ["Pose a joint", "add", "again"],
	"move_part": ["Move a part on its joint", "add", "again"],
	"animate_model": ["Animate the model", "add"],
	"list_motions": ["List the model's motions", "look"],
	# Its motions are lines in the model's file: one step to undo. One of a
	# name the model has is put in its place (its camera keys too), and
	# remove=true takes one out.
	"define_motion": ["Keep a motion in the model", "remove", "again"],
	"play_motion": ["Play a motion", "add", "again"],
	# A file; and camera= keys the motion's camera first, in place of the
	# keys it had, one step to undo (camreview M1: said to change nothing, it
	# replaced three hand-made keys, its step unmarked).
	"render_motion": ["Render a motion", "remove"],
	# program= puts a program in place of the model's, one step to undo: said
	# to leave the model as it was, its step went unmeasured and unmarked, and
	# the session's own undo then left it as the person's (d43save).
	"simulate_mechanism": ["Simulate the mechanism", "remove"],
	"undo": ["Undo or redo", "remove"],
	# In place of the model, and with discard_changes its unsaved changes.
	"open_model": ["Open a model", "remove"],
	"parts_list": ["List the parts", "look"],
	# mybricks: adds loose lots to the person's collection, marked as the
	# chat's; takes off only the chat's own.
	"edit_collection": ["Add to the person's collection", "add"],
	"render_model": ["Render a picture", "file"],
	# Queued pictures, drawn in turn and written where Render writes.
	"render_queue": ["Queue renders", "file"],
	# mcpsee3: a view kept with the model, as View › Viewpoint › Save this
	# view… keeps it; the same name again replaces it.
	"save_view": ["Save the view", "add", "again"],
	"export_model": ["Export the model", "file"],
	"brickify": ["Brickify a 3D model", "add", "world"],
	"print_part": ["Print on a part", "add", "world"],
	"make_unique": ["Make a copy unique", "add"],
	"suggest_sections": ["Suggest sections", "look"],
	"make_sections": ["Make the sections", "add"],
	# Moves a section's parts away from the model, or back; one step each.
	"break_out_section": ["Break out a section", "add"],
	"evaluate_section": ["Evaluate a section", "look"],
	"weakest_joints": ["Weigh the weakest joints", "look"],
	# setcheck: the model against a set's own model from the library.
	"compare_with_set": ["Check the model against its set", "look"],
	# Recolours parts nobody sees, after the person says yes; one step.
	"colour_hidden_parts": ["Colour the hidden parts", "add"],
	"gallery": ["Search the gallery", "look", "world"],
	# The window's hand tools (HandTools): Mirror, Split, Merge and Measure,
	# and what the person sees. Each change one step.
	"mirror_parts": ["Mirror parts", "remove"],
	"split_parts": ["Split parts", "remove"],
	"merge_parts": ["Merge parts", "remove"],
	"measure": ["Measure between connectors", "look"],
	"in_view": ["What the person sees", "look"],
	# What a session sees as a person does (SeeTools): boards of views, parts
	# picked out or seen through, and a booklet page as a picture.
	"view_board": ["Look from several sides", "look"],
	"booklet_page": ["See a booklet page", "look"],
	# Edit, Pattern…'s grid (PatternTool): copies added, nothing taken off.
	"pattern_parts": ["Lay copies in a grid", "add"],
	# mcppalettes: the person's palettes (PaletteTool). Read, and changed: a
	# palette deleted or an entry taken out (after the person's yes), or a
	# sub-assembly put down in the model.
	"palettes": ["List the person's palettes", "look"],
	"edit_palette": ["Keep parts in a palette", "remove"],
	# lights (APP_UX5 #7): the lights kept with the model; one taken out is
	# the person's own placing gone, and it is no undo step.
	"light_model": ["Place the model's lights", "remove"],
	# cancel=true stops only the session's own job.
	"job": ["Follow a long job", "look"],
	"fresh_eyes": ["Say what it reads as", "look"],
	"fresh_eyes_final": ["Say what it reads as now", "look"],
	"check_reads": ["Say whether each feature reads", "look"],
	# pointat (APP_UX8 #17): shows the others in a Build together session a
	# part for 5 seconds; nothing of the model or a file changes.
	"point_at": ["Point a part out to the others", "look"],
	# swapfind (APP_UX8 #9): parts swapped for others or painted, in every
	# sub-model; a second call alike finds none left to change.
	"replace_parts": ["Find and replace parts", "remove", "again"],
}
const KINDS: Array[String] = ["look", "file", "add", "remove"]


## [param name]'s annotations, from its row in [constant HINTS]; {} for a
## tool with none.
static func annotations(name: String) -> Dictionary:
	var row: Array = HINTS.get(name, [])
	if row.size() < 2:
		return {}
	var kind: String = str(row[1])
	var said: Dictionary = {"title": str(row[0]), "readOnlyHint": kind == "look",
		"openWorldHint": "world" in row}
	# Meaningful, MCP says, only for a tool that changes something.
	if kind != "look":
		said["destructiveHint"] = kind == "remove"
		said["idempotentHint"] = "again" in row
	return said


## Whether a call to [param name] leaves the model as it was (it looks, or
## writes a file), so no record of the model is taken for it.
static func leaves_the_model(name: String) -> bool:
	var row: Array = HINTS.get(name, [])
	return row.size() >= 2 and str(row[1]) in ["look", "file"]


## Which tools this app serves, in short: a hash of [method served_tools],
## compared and never shown. Worked out once a frame at most.
func tools_listed() -> String:
	var frame: int = Engine.get_process_frames()
	if _listed_on != frame or _listed.is_empty():
		_listed_on = frame
		_listed = JSON.stringify(served_tools()).sha256_text().substr(0, 16)
	return _listed


var _listed: String = ""
var _listed_on: int = -1
## Each HTTP session's list as it was last given it, and as it was last
## told it had changed to, by its id.
var _given: Dictionary = {}
var _told: Dictionary = {}

const CHANGED_WORDS := ("Brickworks has been updated since this session listed its tools, "
	+ "and its tools have changed. List them again to see the new ones; in Claude Code, /mcp "
	+ "reconnects.")


## Whether a session is to be told its tools have changed: the list it was
## given (as its id says, for one this app did not hand out) is not the one
## served now, and it has not been told of this one.
func _to_be_told(session: String, listed: String) -> bool:
	var given: String = str(_given.get(session, session.get_slice(".", 1) if session.contains(".") else ""))
	return not given.is_empty() and given != listed and str(_told.get(session, "")) != listed


## One header's value from a request's head, or "".
static func _header(head: String, name: String) -> String:
	for line: String in head.split("\n"):
		var at: int = line.find(":")
		if at > 0 and line.substr(0, at).strip_edges().to_lower() == name:
			return line.substr(at + 1).strip_edges()
	return ""


## Messages as an event stream: the spec's way for a server to say
## something of its own before its answer.
func _http_events(client: Client, messages: Array) -> void:
	var events: String = ""
	for message: Variant in messages:
		events += "event: message\ndata: %s\n\n" % JSON.stringify(message)
	_http(client, 200, events, "", "text/event-stream")


func _http(client: Client, code: int, body: String, extra: String = "",
		type: String = "application/json") -> void:
	var reason: String = {200: "OK", 202: "Accepted", 204: "No Content",
		400: "Bad Request", 403: "Forbidden", 405: "Method Not Allowed"}.get(code, "OK")
	var bytes: PackedByteArray = body.to_utf8_buffer()
	var head: String = ("HTTP/1.1 %d %s\r\n" % [code, reason]
		+ "Content-Type: %s\r\n" % type
		+ "Content-Length: %d\r\n" % bytes.size()
		+ extra
		+ "Connection: keep-alive\r\n\r\n")
	if not client.gone:
		client.peer.put_data(head.to_utf8_buffer())
		if bytes.size() > 0:
			client.peer.put_data(bytes)
	client.busy = false


## The MCP version this speaks when a client does not name one.
const PROTOCOL := "2025-06-18"


# -- the line protocol ---------------------------------------------------


func _answer(client: Client, line: String) -> void:
	var asked_for: Variant = JSON.parse_string(line)
	if not (asked_for is Dictionary):
		_reply(client, -1, false, "that line is not a JSON object")
		return
	var request: Dictionary = asked_for
	var id: int = int(request.get("id", -1))
	var tool: String = str(request.get("tool", ""))
	var input: Dictionary = request.get("input", {}) as Dictionary

	if tool == "__tools__":
		if assistant == null:
			_reply(client, id, false, "the app has no assistant")
			return
		_send(client, {"id": id, "ok": true, "tools": catalogue()})
		return
	if tool == "__about__":
		if assistant == null:
			_reply(client, id, false, "the app has no assistant")
			return
		_send(client, {"id": id, "ok": true,
			"instructions": assistant.guidance()})
		return
	if tool == "__ping__":
		_send(client, {"id": id, "ok": true, "app": "brickworks",
			"port": _port, "clients": _clients.size()})
		return
	if assistant == null:
		_reply(client, id, false, "the app has no assistant")
		return
	if tool.is_empty():
		_reply(client, id, false, "no tool named")
		return

	asked.emit(tool)
	var called: Array = await _call(tool, input, null, "", CLAUDE, client.id)
	if not bool(called[1]):
		_reply(client, id, false, QUEUED_OUT)
		return
	# The client may have gone while a tool was drawing a picture.
	if client.gone:
		return
	_send(client, {"id": id, "ok": true, "content": _as_content(called[0])})


const QUEUED_OUT := ("Another call is still running — the app does one at a time. "
	+ "Send them one after another.")

## The long calls a session made: see src/net/tool_jobs.gd.
var jobs := ToolJobs.new()


## One tool call, from either protocol: [its answer, whether it ran]. It
## did not run only when another call held the app for longer than
## [member queued_for].
##
## A call that can outlast the session's wait is a job (ToolJobs): one
## known to be long at once, any other once it has run for 20 s. It keeps
## the app until the work ends. While a job holds the app every other call
## is told so at once, and [code]job[/code] says how it is going.
func _call(name: String, input: Dictionary, entry: ToolJobs.Entry = null, chat: String = "",
		who: String = CLAUDE, connection: String = "", caller: String = "") -> Array:
	if name == ToolJobs.TOOL:
		return [await jobs.answer(input), true]
	# The check a new design's first build asked for, the fresh look its
	# first save asked for, and the final look after the creative pass:
	# answered first.
	if assistant != null:
		if name == FreshEyes.CHECK_TOOL:
			return [assistant.fresh_eyes().check_answered(input), true]
		if name == FreshEyes.TOOL:
			return [assistant.fresh_eyes().answered(input), true]
		if name == FreshEyes.FINAL_TOOL:
			return [assistant.fresh_eyes().final_answered(input), true]
		# Held for the session it was asked of, every call of its own alike
		# but those that only say (FreshEyes.SAYS_ONLY).
		var asking: String = asked_of(chat, connection, caller)
		var not_yet: String = assistant.fresh_eyes().check_not_yet(name, asking)
		if not_yet.is_empty():
			not_yet = assistant.fresh_eyes().not_yet(name, asking)
		if not_yet.is_empty():
			not_yet = assistant.fresh_eyes().final_not_yet(name, asking)
		if not not_yet.is_empty():
			return [not_yet, true]
	if entry == null:
		entry = ToolJobs.Entry.new()
	entry.input = input
	var holding: ToolJobs.Entry = jobs.running()
	if holding != null:
		return [jobs.busy(holding), true]
	# A change asked of a model the session has not read: refused and said,
	# never made in the other model by its numbers.
	var elsewhere: String = read_elsewhere(name, actor_of(chat, connection))
	if not elsewhere.is_empty():
		return [elsewhere, true]
	# A review or a save reads Claude's parts before any tool of the
	# assistant's runs (Assistant._run_tool follows them too).
	if assistant != null:
		assistant.follow_renumbering()
	_doing = ""
	if assistant != null and not assistant.progress.is_connected(_heard):
		assistant.progress.connect(_heard)
	var doing: Callable = func() -> String:
		return ((_doing.left(1).to_upper() + _doing.substr(1)) if not _doing.is_empty()
			else "Working on %s's %s" % [who, name]) \
			+ ("; drawing its picture…" if ModelShot.drawing > 0 else "…")
	if name in ["clear_model", "save_model", "review_model"]:
		return [await jobs.call_tool(name, {}, func(_work: Working.Job) -> Variant:
			# One step too: a review lays a feature's piece, saving can hand
			# the next feature back laid, and clearing takes everything off.
			await _until_whole()
			var actor: String = actor_of(chat, connection)
			var before: Dictionary = _before_change(name, actor)
			var held: Dictionary = _held()
			_at_work += 1
			_working(before, true)
			assistant.chat = chat
			assistant.who = who
			# Not queued, so it runs beside another call: whose it is goes in
			# the call itself, never in a member the other call also sets.
			var asks: String = asked_of(chat, connection, caller)
			var call: Builder.Intent = Builder.begin(actor)
			var said: Variant = await _by(call, func() -> Variant:
				return await _run_own(name, input, call, asks))
			assistant.chat = ""
			assistant.who = CLAUDE
			_working(before, false)
			_at_work -= 1
			var followed: Array = _one_step(name, before, call, who)
			# Said of the model as the copies that followed it left it, as
			# _run's answers are: a review lays a piece with edit_model.
			assistant.chat = chat
			said = followed[2] if followed.size() > 2 \
				else await assistant.followed_answer(said, int(followed[0]), int(followed[1]))
			assistant.chat = ""
			_hand_and_view_back(held)
			return said, doing, entry), true]
	if not await _take_a_turn():
		holding = jobs.running()
		return [jobs.busy(holding), true] if holding != null else [null, false]
	var long: Dictionary = ToolJobs.long_call(name, input, app)
	# Refused before it began (a model shared to look at, the designer busy):
	# the refusal is the answer.
	if _the_app_tools().has(name) and not _the_app_tools().refusal(name, input).is_empty():
		long = {}
	return [await jobs.call_tool(name, long, func(work: Working.Job) -> Variant:
		# Cancelled in the moment before it began: a renderer told to stop
		# before it starts forgets it was told.
		var answer: Variant = "Cancelled before it began: nothing was done."
		await _until_whole()
		if work == null or not work.cancelled:
			answer = await _run(name, input, work, chat, who, connection, caller)
		_hand_back()
		return answer, doing, entry), true]


## The model each session's last call ran in, by its actor ([method
## actor_of]): {"doc": a WeakRef of its ModelDocument, "title"}.
var _read_in: Dictionary = {}


## Why a call of [param name]'s by [param actor] is refused because the model
## shown is not the one the session's last call ran in, or "": a window with
## document tabs holds several models, every one numbering its parts from 1,
## and a session that read part numbers in one and then changed "parts 1 and
## 2" after the person pressed another's tab recoloured that model's parts
## (editrev5 F4). A call that only looks (or writes a file) is never refused,
## and is how a session takes the model shown as its own again; any other is,
## until it has. The model a call runs in is the session's from then on: the
## one shown, or the one a design run holds while it works in it
## (DocRebind.holding), whose calls go on there whatever tab is pressed.
func read_elsewhere(name: String, actor: String) -> String:
	var docs: DocumentManager = app.get("_docs") as DocumentManager if app != null else null
	if docs == null or docs.active() == null:
		return ""
	var held: ModelDocument = DocRebind.holding(assistant)
	var shown: ModelDocument = held if held != null else docs.active().doc
	var was: Dictionary = _read_in.get(actor, {})
	var read: ModelDocument = (was["doc"] as WeakRef).get_ref() as ModelDocument if not was.is_empty() else null
	if was.is_empty() or read == shown or leaves_the_model(name):
		_read_in[actor] = {"doc": weakref(shown), "title": shown.store.title if shown.store != null else ""}
		return ""
	var now: String = shown.store.title if shown.store != null else ModelStore.UNTITLED
	return ("Nothing was changed: the model shown is “%s” now, not “%s”, which your last call read%s. "
		+ "Part numbers are each model's own. Look at the model shown (look_at_model) before changing it.") \
		% [now, str(was["title"]), " (the person changed tabs)" if read != null and read.is_open
			else " (its tab is closed)"]


## What the assistant last said it was doing, for the words of a call that
## becomes a job part way.
var _doing: String = ""


func _heard(note: String) -> void:
	_doing = note


## A tool that takes the app's turn: the window's commands (AppTools), told
## the Working job it reports to when it is a job, or the assistant's. What
## it changes is one step of the history (see [method _one_step]).
func _run(name: String, input: Dictionary, work: Working.Job, chat: String = "",
		who: String = CLAUDE, connection: String = "", caller: String = "") -> Variant:
	# A design going down on the example a first visit opens on: the example
	# off first, before the call's step begins (Assistant.make_room), so the
	# design is a model of its own and its Undo leaves that model empty. What
	# that did is this call's alone, to give back if its design is refused.
	var room: Dictionary = {}
	if name == "submit_design" and assistant != null:
		room = assistant.make_room(str(input.get("name", "")))
	# A part the person lifted, back where it was before the change is
	# measured (AppTools.put_back_first): put back inside the call, its step
	# took the part as one the call put down, and its undo took it away.
	if _the_app_tools().has(name):
		_the_app_tools().put_back_first(name, input)
	# A session's call that may change the model, past the history or in it,
	# done or refused: a save works the model out after it, never writes the
	# file as it was opened (ModelStore._moment). Before and after, so a save
	# made while it works is not taken for the model it leaves. An open's own
	# moment is the open's, and a save changes nothing.
	_outside(name, true)
	var actor: String = actor_of(chat, connection)
	var before: Dictionary = _before_change(name, actor)
	var held: Dictionary = _held()
	var answer: Variant
	_at_work += 1
	_working(before, true)
	assistant.chat = chat
	assistant.who = who
	# Whose the call is and the model it is for go with it (Builder.Intent),
	# begun here and handed down to every writer under it, past every wait:
	# no member says it, for a call not queued (save, review, clear) to set or
	# clear meanwhile, and no writer enters it again by its name.
	var call: Builder.Intent = Builder.begin(actor)
	if _the_app_tools().has(name):
		var tools: AppTools = _the_app_tools()
		tools.chat = chat
		tools.connection = connection
		answer = await _by(call, func() -> Variant: return await tools.run(name, input, work, call))
		tools.chat = ""
		tools.connection = ""
	else:
		answer = await _by(call, func() -> Variant: return await assistant.use_tool(name, input, call))
		# The parts its findings name, pictured (SeeTools, APP_UX5 seeing2).
		if name == "check_design":
			answer = await _the_app_tools().findings_pictured(answer, input)
	assistant.chat = ""
	assistant.who = CLAUDE
	_working(before, false)
	_at_work -= 1
	var followed: Array = _one_step(name, before, call, who)
	# Counted and judged as the copies that followed it left the model; its
	# sizes as told to the chat that asked.
	assistant.chat = chat
	answer = followed[2] if followed.size() > 2 \
		else await assistant.followed_answer(answer, int(followed[0]), int(followed[1]))
	assistant.chat = ""
	# A design refused: the room this call made given back, past its step so
	# the example car comes back untouched, and the model said as it is. The
	# room ends with the call, refused or not.
	if name == "submit_design":
		answer = assistant.give_room_back(answer, room)
	# A design held to the person's own parts: what it uses against what
	# they own, said with it (AppTools.held_to_mine, ownlimit).
	if name == "submit_design" and bool(input.get("mine", false)):
		answer = await _the_app_tools().held_to_mine(answer)
	# A design held to one set's parts, checked the same way (mcpreach2).
	if name == "submit_design" and not str(input.get("pool", "")).strip_edges().is_empty():
		answer = await _the_app_tools().held_to_pool(answer, str(input["pool"]))
	# A motor's mount, before Simulate (mcpreach3): how real sets mount one,
	# and one whose case swivels on single studs named at the check.
	if name in ["attachment_points", "check_design", "edit_model", "submit_design"]:
		answer = await _the_app_tools().motor_mount_said(name, answer, input)
	# A subject's first design stands: its two first-seen views, to check
	# each feature it was said to be known by (FreshEyes.after_build).
	if name in FreshEyes.CHECKED_AFTER:
		answer = await assistant.fresh_eyes().after_build(answer, asked_of(chat, connection, caller))
	_outside(name, false)
	_hand_and_view_back(held)
	return answer


## A call to [param name] that may change the model moves the world's count
## of changes past the history (BrickWorld.outside), as it begins
## ([param first]) and as it ends; one that only looks or writes a file does
## not, nor a save, nor an open as it ends.
func _outside(name: String, first: bool) -> void:
	if assistant == null or assistant.world == null or leaves_the_model(name) \
			or name == "save_model" or (not first and name == "open_model"):
		return
	assistant.world.outside += 1


## What the person holds and sees as a call begins (Main.hand_and_view), {}
## with no window.
func _held() -> Dictionary:
	return app.call("hand_and_view") if app != null and app.has_method("hand_and_view") else {}


## Nothing of the call's left in the person's hand, and a model it changed
## in view (Main.after_session_call).
func _hand_and_view_back(held: Dictionary) -> void:
	if not held.is_empty():
		app.call("after_session_call", held)


## The ones whose change is no step of the history: undo walks it, and
## opening a model begins another.
const NOT_A_STEP: Array[String] = ["undo", "open_model", ToolJobs.TOOL]


## The history as it stood before a call, for its own steps to be one step,
## and of a call that may change the model a mark of [param actor]'s
## (ClaudeStep.mark), for what its code changes with no step of its own to be
## one; {} for an undo, an open and a clear, which keep their own
## (Main.clear_model). Whose a step is was never the hints' to say: each step
## says it ([constant Builder.BY]). A tool said to leave the model as it was
## took no record, so what it kept stayed the person's (render_motion,
## simulate_mechanism); its steps are its own now, and only what it changed
## with no step goes unmeasured.
func _before_change(name: String, actor: String = NO_SESSION) -> Dictionary:
	if assistant == null or assistant.builder == null or assistant.world == null \
			or name in NOT_A_STEP or name == "clear_model":
		return {}
	var builder: Builder = assistant.builder
	var last: Dictionary = builder.last_step()
	var before: Dictionary = {"last": last, "size": (last.get("steps", []) as Array).size(),
		"kept": builder.steps_now()[0]}
	if not leaves_the_model(name):
		before["mark"] = ClaudeStep.mark(builder, assistant.world, assistant.scenery, "", actor)
	return before


## A call with a mark ([method _before_change]) at work ([param working]) or
## done, its code naming its changes as its mark's maker's (Builder.by_wait):
## while it works, a change named as theirs with no ledger of theirs open is
## said and counted as in no step (BrickWorld.at_work).
func _working(before: Dictionary, working: bool) -> void:
	var mark: Dictionary = before.get("mark", {})
	if mark.is_empty() or assistant == null or assistant.world == null:
		return
	var ledger: BrickWorld.Ledger = mark["ledger"]
	if working and not before.has("working") and assistant.world.ledger_open(ledger):
		before["working"] = ledger.by
		assistant.world.at_work(ledger.by, true)
	elif not working and before.has("working"):
		assistant.world.at_work(str(before["working"]), false)
		before.erase("working")


## Whatever a call from outside changed, as one step of the history, named
## as [param who]'s: Claude's, or the model's on the person's key, and kept as
## [param actor]'s ([method actor_of]). An edit_model from a session went into
## no history at all, so the person's Undo after it took back their own last
## part and left Claude's edit standing. A call that keeps its own history
## (the window's commands, an edit about a selection) has its own steps
## folded into one, with whatever its code changed that no step names; any
## other has what its code changed made one step. Only the call's own: what
## anyone else changed while it was at work, a part of the person's panel
## design laid meanwhile or another chat's, is never in it (ClaudeStep.mark).
## A step anyone else kept meanwhile, the person's own above all, stays theirs
## and where it was kept: the call's own on each side of it are a step each
## side (Builder.fold_since). Returns what followed it ([method _copies_follow]).
## [param call] the call's intent ([method _by]): its actor's steps are the
## call's, and a call whose model is no longer open keeps no step on the one
## open now, where every change it tried was refused.
func _one_step(name: String, before: Dictionary, call: Builder.Intent, who: String = CLAUDE) -> Array:
	if before.is_empty():
		return [0, 0]
	var actor: String = call.actor
	var mark: Dictionary = before.get("mark", {})
	var builder: Builder = assistant.builder
	var kept: Array = before["kept"]
	var history: Array = builder.steps_now()[0]
	# Where the history parts from the one the call found: the person's own
	# Undo while it worked takes it below the depth the call began at, and a
	# step kept since is under it.
	var from: int = 0
	while from < mini(kept.size(), history.size()) and is_same(kept[from], history[from]):
		from += 1
	var own: int = -1
	for k: int in range(from, history.size()):
		if Builder.whose(history[k]) == actor:
			own = k
			break
	var last: Dictionary = builder.last_step()
	# Nothing kept or taken back since, and the newest step grown: what
	# followed it was folded into it (Assemblies.after_edit), named there.
	var untouched: bool = from == kept.size() and from == history.size()
	if untouched and not last.is_empty() and is_same(last, before["last"]) \
			and (last.get("steps", []) as Array).size() != int(before["size"]):
		ClaudeStep.drop(assistant.world, mark)
		return [0, 0]
	if not mark.is_empty():
		# A session's first design lays its parts with no step and then keeps
		# the floor it chose as one: only the floor's was folded, so undoing
		# everything after two small designs left 55 and 8 parts on the bare
		# baseplate. Named by the steps kept since only, not by the redo they
		# cleared, which names a design laid again part for part. Kept below
		# the call's own, as it came first: redone after the floor, the floor
		# was laid round nothing, and a baseplate part of the build came back
		# scenery. No part a step kept since names is in it, so it stands
		# apart from the person's steps on either side. Every part by its
		# number, none paired off: a call that took a part off and put the
		# same down is a re-lay it asked for, and its undo gives the old
		# number back (copyfaults twin_relaid).
		var call_mark: Dictionary = mark.duplicate()
		call_mark["steps"] = [kept, builder.steps_now()[1]]
		call_mark["words"] = "%s's %s" % [who, name.replace("_", " ")]
		# Another model open in its place: what the call made went with the
		# model it was for, and nothing since landed here, so its mark is let
		# go of with no step, and nobody is told again.
		if not call.holds():
			ClaudeStep.drop(assistant.world, mark)
		else:
			Builder.by(call, func() -> bool:
				return ClaudeStep.record(builder, assistant.world, assistant.scenery, call_mark, own, false))
	builder.fold_since(from, "", actor)
	var now: Array = builder.steps_now()[0]
	var made: bool = false
	# Who laid its parts each part says (Builder.maker_now: a session's are
	# Claude's), and the model with them (ModelStore.made_with). Every part the
	# call's own steps laid is Claude's, one its code laid after a wait too
	# (ClaudeStep.own_laid).
	for k: int in range(from, now.size()):
		if Builder.whose(now[k]) == actor:
			made = true
			if not actor.is_empty():
				ClaudeStep.own_laid(builder, assistant.world, assistant.scenery, now[k],
					Assistant.MAKER)
			# The name its design gave a bare model (make_room, above),
			# so its undo leaves the model as it found it (Main.named_in).
			if name == "submit_design" and app != null and app.has_method("named_in"):
				app.named_in(now[k])
	# A design that kept no step: its name stays, and goes into no later work's.
	if name == "submit_design" and app != null and app.has_method("named_in"):
		app.named_in({})
	if not made or Builder.whose(builder.last_step()) != actor:
		# Nothing of the call's, or a step of someone else's is newer than the
		# call's: the copies of a sub-model followed each of the call's steps as
		# it was kept (Main._on_model_edited), and a step can follow only while
		# it is the newest.
		return [0, 0]
	var followed: Array = _copies_follow()
	if followed.size() > 2:
		return followed
	# The copies of a sub-model laid following the call's edit, in its step.
	if not actor.is_empty():
		ClaudeStep.own_laid(builder, assistant.world, assistant.scenery, builder.last_step(),
			Assistant.MAKER)
	_looks_follow()
	return followed


## The other copies of each sub-model the call changed take the change too,
## in its step, as they take one made by hand (Assemblies.after_edit). Kept
## here after the edit, the step was never one after_edit saw: a session's
## edit_model to one of two posts left the other as it was (copyfaults2).
## Returns how many copies followed and the parts they put down less those
## they took off, for the call's reply (Assistant.recounted); and a third,
## the reply itself, where a copy could not take the call's change and the
## whole of it was taken back (Assemblies.refused): a lock or no room in one
## copy refuses it in all, as by hand.
func _copies_follow() -> Array:
	if assistant.assemblies == null:
		return [0, 0]
	var had: int = assistant.world.brick_count()
	var followed: int = assistant.assemblies.after_edit()
	if not assistant.assemblies.refused.is_empty():
		# Nothing the call's edit said of the model stands, and nothing of it
		# is written (ModelStore.unchanged), as by hand.
		assistant._judged_said = {}
		var store: ModelStore = DocumentManager.active_doc(app).store if app != null else null
		if store != null:
			store.unchanged()
		return [0, 0, refused_answer(assistant.assemblies.refused)]
	return [followed, assistant.world.brick_count() - had]


## A session's change no copy of its sub-model could take, answered: nothing
## of it was made, why in the words the person's window says it
## (Assemblies.refused), and what the session can do: the make_unique tool
## is the window's Build › Make this copy unique.
static func refused_answer(why: String) -> String:
	return ("Not done, and nothing changed: %s. A sub-model's copies are one definition, "
		+ "so a change to one is made in every copy or in none. The make_unique tool makes one "
		+ "copy its own sub-model (the window's Build › Make this copy unique), to change it "
		+ "alone; a part the person locked is theirs to unlock.") % why


## A step the call took the last part off goes with its booklet look, in the
## same undo, as one by hand does (ModelStore.looks_follow_edit).
func _looks_follow() -> void:
	var store: ModelStore = DocumentManager.active_doc(app).store if app != null else null
	if store != null:
		store.looks_follow_edit()


## Which Claude chat made the newest step (the relay names the chat on a
## call's _meta, api/mcp.js): with two chats in one tab, one chat's undo
## does not take back the other's (AppTools._undo). Kept in the step
## itself, which is the history's own record of it.
const CHAT_KEY := "brickworks/chat"


## Who a call is from, by name, for its step in the history and the words
## of its job: the model on the person's key names itself on the call's
## _meta (DesignerLoop); a call that names no one is Claude's, as every
## other client of these tools has been (docs/PROVIDERS.md, P8).
const WHO_KEY := "brickworks/who"
const CLAUDE := "Claude"


static func who_of(params: Dictionary) -> String:
	var meta: Variant = params.get("_meta")
	var named: String = str((meta as Dictionary).get(WHO_KEY, "")).strip_edges().left(60) \
		if meta is Dictionary else ""
	return named if not named.is_empty() else CLAUDE


static func chat_of(params: Dictionary) -> String:
	var meta: Variant = params.get("_meta")
	if not meta is Dictionary or not (meta as Dictionary).get(CHAT_KEY) is Dictionary:
		return ""
	return str(((meta as Dictionary)[CHAT_KEY] as Dictionary).get("chat", ""))


## Whose the steps a call keeps are (Builder.BY): its chat, else the
## session it came on (the desktop port's, by its session; the line
## protocol's, by its connection), else a session's that names neither (the
## designer on the person's key, DesignerLoop). Never "", which is the
## person's: a session's undo with no chat took the person's own step
## (savereview2 U3).
const NO_SESSION := "session"


static func actor_of(chat: String, connection: String) -> String:
	if not chat.is_empty():
		return chat
	return connection if not connection.is_empty() else NO_SESSION


## The in-app callers that send neither a chat nor a connection
## ([method answer_rpc]'s caller): the designer on the person's key
## (DesignerLoop) and Build together's checks (Together.run_tool).
const DESIGNER := "designer"
const TOGETHER := "together"


## Which session a look (FreshEyes) asked of a call waits on, and whose calls
## it holds: [method actor_of]'s, and for a call with neither a chat nor a
## connection, its in-app caller's as a session of its own. All three were
## one "session" to the gate, so a check asked of the designer on the
## person's key held Build together's calls and a chat-less connector's
## until it answered (tfrev F4). Whose steps a call keeps stays
## [method actor_of]'s.
static func asked_of(chat: String, connection: String, caller: String) -> String:
	var actor: String = actor_of(chat, connection)
	return "%s/%s" % [actor, caller] if actor == NO_SESSION and not caller.is_empty() else actor


## [param act] run as the call [param call] (Builder.by_wait), awaited: begun
## as the call takes the app (Builder.begin), on the model open then, and
## handed to every writer under it, which enters it again past any wait.
## Refused anywhere (another model opened while it worked), its answer is the
## refusal: nothing of it is on the model open now, whatever its code said.
static func _by(call: Builder.Intent, act: Callable) -> Variant:
	var answer: Variant = await Builder.by_wait(call, act)
	if call.ticket == null or not call.ticket.told:
		return answer
	var words: String = ModelDocument.refusal_words(call.ticket, call.ticket.called)
	return answer if answer is String and (answer as String).contains(words) else "Not done: %s" % words


## Wait until no other tool is running, then take the app.
##
## Returns false if the wait ran out, in which case nothing was taken
## and the caller must answer rather than carry on.
##
## Measured in seconds and not in frames. A headless app runs frames in
## microseconds, so a frame count is no wait at all there and a long one
## in a window — the same mistake cost a day on the reference finder.
func _take_a_turn() -> bool:
	if _in_hand == 0:
		_in_hand += 1
		return true
	var until: float = Time.get_unix_time_from_system() + queued_for
	# Frames, not the signal. Waiting on _handed_back alone looks
	# tidier and silently drops the deadline: if whoever holds the app
	# never finishes, the signal never comes, the line above is never
	# reached again and the queue waits for ever — which is the hang
	# this was written to stop, moved one layer down. A frame always
	# comes.
	while _in_hand > 0:
		# A job holds the app for minutes: said at once, not waited out.
		if Time.get_unix_time_from_system() > until or jobs.running() != null:
			return false
		await get_tree().process_frame
	_in_hand += 1
	return true


## A model being laid over frames (ModelStore.laying), waited for until it is
## all down: no tool reads half of it as the model, or changes it. A call
## that waits long becomes a job (ToolJobs.call_tool).
func _until_whole() -> void:
	var store: ModelStore = DocumentManager.active_doc(app).store if app != null else null
	while store != null and store.laying:
		await get_tree().process_frame


func _hand_back() -> void:
	_in_hand = maxi(0, _in_hand - 1)


## The rest of the window's commands, for a session: src/net/app_tools.gd.
var _app_tools: AppTools = null


func _the_app_tools() -> AppTools:
	if _app_tools == null:
		_app_tools = AppTools.new()
	_app_tools.app = app
	_app_tools.assistant = assistant
	return _app_tools


## Tools an outside session needs and the design loop does not.
##
## The loop clears the baseplate itself when a design begins, and never
## saves — the person does that from the window. A session driving from
## outside has neither moment, so without these it would build into
## whatever was already standing and leave no file behind. And the rest
## of what the window does (AppTools): the floor, the build steps, hoses,
## posing, undo, opening, the parts list, rendering, exporting.
func _own_tools() -> Array:
	return _socket_tools() + _the_app_tools().definitions() + [ToolJobs.definition(),
		FreshEyes.check_definition(), FreshEyes.definition(), FreshEyes.final_definition()]


func _socket_tools() -> Array:
	return [
		{
			"name": "review_model",
			"description": ("Look a built model over the way Brickworks' own "
				+ "designer does after a design stands: with no assembly, the "
				+ "whole model measured against real LEGO® sets of its size and "
				+ "kind — shapes, colours, the one-off pieces, how coarse — and "
				+ "what to check it for; with an assembly named in "
				+ "submit_design, that one close up, measured, with the parts "
				+ "real sets of the kind use that it has none of; with a feature "
				+ "(eyes, beak, wheel arches, grille), the best real set's piece "
				+ "for it laid by the app where it goes, with a picture, to settle "
				+ "with settle_feature; with surface, the surface pass — the app "
				+ "tiles the open stud fields, slopes the staircases (plate steps "
				+ "two at a time), rounds a body's hard top edges, skins its plain "
				+ "flanks and textures a building's plain walls on the model, to "
				+ "settle each with "
				+ "settle_surface; with creative, the creative pass — three touches "
				+ "proposed for this subject and the best one or two added. Call it "
				+ "after submit_design, then once per feature, then once per "
				+ "assembly, working each before the next, then surface, then "
				+ "creative last."),
			"input_schema": {
				"type": "object",
				"properties": {
					"assembly": {"type": "string", "description":
						"an assembly's name as given in submit_design; omit "
						+ "for the whole model"},
					"feature": {"type": "string", "description":
						"a feature the subject is known by, as listed in "
						+ "submit_design's features"},
					"surface": {"type": "boolean", "description":
						"true for the surface pass, once the features and "
						+ "assemblies have had their turns"},
					"creative": {"type": "boolean", "description":
						"true for the creative pass, after the surface pass"},
				},
				"additionalProperties": false,
			},
		},
		{
			"name": "clear_model",
			"description": ("Take everything off the baseplate and start "
				+ "from bare ground. Do this before building something "
				+ "new, or the new thing is built into the old one."),
			"input_schema": {
				"type": "object", "properties": {},
				"additionalProperties": false,
			},
		},
		{
			"name": "save_model",
			"description": ("Write what is on the baseplate to an LDraw "
				+ ".ldr file in this app's models, where its Open finds it "
				+ "and other LDraw tools can read it. A name, not a path; "
				+ "it writes over a saved model only when the model on the "
				+ "baseplate was opened from it or saved to it, and never "
				+ "over a save made elsewhere since."),
			"input_schema": {
				"type": "object",
				"properties": {
					"name": {"type": "string", "description":
						"the file's name, such as orthanc.ldr"},
				},
				"required": ["name"],
				"additionalProperties": false,
			},
		},
	]


## Every tool name this port serves, the assistant's and its own.
##
## Used to tell Claude Code what it may call: a headless session is
## allowed exactly these and nothing else, so it cannot read or write a
## file, and a design run has no reason to.
func tool_names() -> PackedStringArray:
	var names := PackedStringArray()
	if assistant != null:
		for tool: Variant in assistant.tool_catalogue():
			names.append(str((tool as Dictionary).get("name", "")))
	for tool: Variant in _own_tools():
		names.append(str((tool as Dictionary).get("name", "")))
	return names


## [param file] as a model's name is said whatever its letters' case and
## however its spaces are written (" ", "_" or "-"): red_house.ldr is
## "Red House.ldr" so.
static func _loose(file: String) -> String:
	return file.to_lower().replace("_", " ").replace("-", " ")


## A file name for a model out of whatever was asked for: the last part of
## a path, in characters a file system takes, ending .ldr. Empty if there
## is nothing usable left.
static func _model_file(asked: String) -> String:
	var name: String = asked.strip_edges().replace("\\", "/").get_file()
	var kept: String = ""
	for character: String in name:
		kept += character if (character.is_valid_identifier() or character in "0123456789 -_." \
			or character.unicode_at(0) > 127) else "-"
	kept = kept.strip_edges().lstrip(".")
	if kept.to_lower().ends_with(".ldr"):
		kept = kept.substr(0, kept.length() - 4)
	if kept.is_empty():
		return ""
	return kept + ".ldr"


## A coroutine: reviewing the whole model checks it, which a big model does
## on a worker thread (Assistant._checked) while the app goes on drawing.
## The window's other commands (AppTools) are not these: they wait their
## turn as the assistant's tools do (_call), since a render, a hose and a
## pose all draw or change the one model. A String, or the blocks of an
## answer with a picture in it. [param by] the call ([method _by]), else the
## intent acting as it begins (Builder.carry): handed to every writer under
## it, which enters it again once it has waited. [param asks] the session a
## look this save asks for waits on ([method asked_of]), else [param by]'s.
func _run_own(tool: String, input: Dictionary, by: Builder.Intent = null, asks: String = "") -> Variant:
	by = Builder.carry(by)
	var actor: String = by.actor
	var asker: String = asks if not asks.is_empty() else actor
	if tool == "review_model" and assistant != null:
		if bool(input.get("surface", false)):
			return await assistant.surface_review(by)
		return await assistant.review(str(input.get("assembly", "")),
			str(input.get("feature", "")), bool(input.get("creative", false)), by)
	# A bench's save waits on what its judge is told, as it did: BrickBench
	# reads the file at once and scores it (Assistant.BRICKBENCH_FLAG), and
	# realset saves each held-out session's model at its end and scores that
	# ([method bench_run]). A person's save is never refused, and the gate
	# asked after its file is written only speaks (below): parts come off
	# only here, before a bench's file is written.
	if tool == "save_model" and assistant != null and bench_run():
		var held: Variant = await assistant.save_gate(true, by)
		if not (held is String and (held as String).is_empty()):
			return held
	if app == null:
		return "This app cannot do that from outside."
	match tool:
		"clear_model":
			# The person asked about part of their model: clearing it is not
			# an answer to that, and cannot be undone.
			if assistant != null and assistant.asked_about_selection():
				return ("Not now — the person asked about the parts they selected, "
					+ "and clearing would take their whole model off. Change those "
					+ "parts with edit_selection.")
			# One undo puts it back, the model whole (Main.clear_model): the
			# person's model, cleared by a session, was gone for good.
			var taken: int = assistant.world.brick_count() - assistant.scenery.size() \
				if assistant != null and assistant.world != null else 0
			# Its step the session's, as it is kept ([method _by] in _call).
			app.clear_model(true, "%s's clear model (%d taken off)" % [
				assistant.who if assistant != null else CLAUDE, taken])
			return "The baseplate is bare. undo puts it back."
		"save_model":
			# A name in the app's own models, never a path. It wrote
			# wherever it was told: a design run put orthanc.ldr in the
			# directory the app was started from, and anything able to
			# reach the port could have written over any file at all.
			var file: String = _model_file(str(input.get("name",
				input.get("path", ""))))
			if file.is_empty():
				return "Give the model a file name, such as orthanc.ldr."
			var path: String = ModelStore.SAVE_DIR + file
			# The model's own name in other letters or with _ or - for its
			# spaces (orthanc.ldr for "Orthanc", as this tool's own example
			# asks; red_house.ldr for "Red House") is the model's own file, while
			# that is nobody's yet or this session's: written there, the model
			# is that file, and the person's Save writes over what the session
			# saved. Written beside it, the model was bound to no file, and
			# Save wrote a second one, "Tower D.ldr" beside the session's
			# "tower d.ldr" (tfrev R3). A file of the person's is never this,
			# nor is a model not yet named ("untitled.ldr" names no model).
			var own_store: ModelStore = DocumentManager.active_doc(app).store
			# The model's own file (ModelStore.binding), whatever its name: the
			# one file a save of the model writes over (docmodel.md, step 2), and
			# only while it holds what this window knew (WriteGate). Else the
			# file its name is (ModelStore.save_target) while it has none.
			var own: String = own_store.own_file() if own_store != null else ""
			if own.is_empty():
				own = own_store.save_target(own_store.title) \
					if own_store != null and own_store.title != ModelStore.UNTITLED else ""
			# What the model knows of a file: its own, or one it wrote apart
			# (ModelStore.knows_file), each by the bytes written there, kept and
			# put back with the model. A table of the session's own, by the
			# document's id, was lost at a Clear and its undo.
			var knows: bool = own_store != null and own_store.knows_file(own)
			if not own.is_empty() and own != path and _loose(own.get_file()) == _loose(file) \
					and (not FileAccess.file_exists(own) or knows):
				path = own
				file = own.get_file()
			if FileAccess.file_exists(path) and not (own_store != null and own_store.knows_file(path)):
				return ("There is already a model called %s, which this "
					+ "session did not write. Choose another name.") % file
			# Its named assemblies go into the file as sub-models, as this
			# app's own run tags them as it ends: a stand named to stand
			# apart is an item the person sees, and a check of the file
			# takes it as one.
			var left: String = assistant._tag_assemblies() if assistant != null else ""
			if not app.save_model(path):
				var why: String = own_store.refused if own_store != null else ""
				return "Could not write %s.%s" % [file, (" " + why) if not why.is_empty() else ""]
			var written: String = "Written to %s, with the app's models (%s)." % [file,
				ProjectSettings.globalize_path(path)]
			if not left.is_empty():
				written += " " + left
			# A joint of a motion whose part is gone, written as it was.
			var store: ModelStore = DocumentManager.active_doc(app).store
			if store != null and not store.motions_gone_words.is_empty():
				written += " %s%s." % [store.motions_gone_words.left(1).to_upper(), store.motions_gone_words.substr(1)]
			# Never refused (mcpreach3): the file is the model as it stood, and
			# what is not finished is said after it. A save held until a design's
			# features were settled kept a person's car unsaved, and a session
			# asked to keep it before opening a set stopped to ask the person
			# which of three ways to go (APP_UX10's walk, g1). The features not
			# settled are named and nothing is laid: the gate's piece, laid
			# after the file was written, left the model 6 parts on from its
			# file and unsaved (m3review M1).
			if assistant != null and not bench_run():
				var unsettled: String = _unsettled_said(assistant)
				var held: Variant = ""
				if unsettled.is_empty():
					held = await assistant.save_gate(false, by)
				if not unsettled.is_empty() or not (held is String and (held as String).is_empty()):
					assistant.progress.emit("saved %s; not finished yet" % file)
					return Assistant._joined(written + " The model as it stood is kept; saving "
						+ "again writes over this file.", unsettled if not unsettled.is_empty()
						else _finished_not(held))
				# What the Share panel's Tested mark finds of the file just
				# written, said while there is a design to fix: the ski lodge's
				# skis on two hinge tops passed every check a design asks and
				# failed Tested's whole test, which nobody told its designer
				# (designtested, 12-07).
				var marked: String = await _tested_said(assistant, store, path)
				if not marked.is_empty():
					assistant.progress.emit("saved %s; Tested would refuse it" % file)
					return Assistant._joined(written + " The model as it stood is kept; saving "
						+ "again writes over this file.", marked)
			if assistant != null:
				written = Assistant._joined(written, assistant.save_advice())
			# A run's last act is to save: so saving hands back the next
			# assembly it has not looked at closely, if there is one. A new
			# design's first save hands back its pictures for a fresh look
			# instead (FreshEyes), and the close looks at the next; the first
			# save after the creative pass, a final look after what it says.
			var more: Variant = ""
			if assistant != null:
				more = await assistant.fresh_eyes().after_save(asker)
			if assistant != null and str(more).is_empty():
				more = await assistant.fresh_eyes().reviewed(by, asker)
			# The designer's last save as the chain counts it (every step
			# handed), or a bench's own save after its session ("finish"):
			# the app finishes the design's plain faces itself, in this call's
			# one step, and writes the file again (FacesFinish). Rounds 52 and
			# 53 told the designer in words what showed plain, and the
			# outside got plainer.
			if assistant != null and (bool(input.get("finish", false)) or assistant.design_done()):
				var reminded: String = assistant.surface_pass().reminder()
				var finish: FacesFinish = assistant.faces_finish()
				await finish.run(by)
				var line: String = finish.said()
				if not line.is_empty():
					if not app.save_model(path):
						line += " Could not write %s again: the file is the model before it." % file
					# What the reminder asked of the surface pass, the finish did.
					if more is String and not reminded.is_empty():
						more = (more as String).replace(reminded, "").strip_edges()
					written = "%s %s" % [written, line]
			return Assistant._joined(written, more)
	return "No tool called %s." % tool


## A bench's run, whose saves wait on the gate (Assistant.save_gate): a
## BrickBench design (--brickbench), or a run that holds a set out
## (DesignMemory.holding: realset starts each tab with --held-out=, never
## --brickbench), as AppTools.refusal treats one. Its unsettled saves were
## written where pre261 refused them, against every earlier baseline
## (m3review H1).
static func bench_run() -> bool:
	return Assistant.brickbench or DesignMemory.holding()


## A person's design saved with features not settled (as Assistant.save_gate
## counts them), named with what settles each, and nothing laid; "" when
## every one is settled, or no design from outside stands.
static func _unsettled_said(assistant: Assistant) -> String:
	if assistant._busy or not assistant._outside_standing:
		return ""
	var left: Array[String] = assistant._features_left()
	if left.is_empty():
		return ""
	return ("Not finished yet: %d of its %d features %s not settled (%s), and nothing was laid for them: "
		% [left.size(), assistant._outside_features.size(), "is" if left.size() == 1 else "are",
			", ".join(left)]
		+ "the file is the model as it was when the save was asked. review_model {\"feature\": \"%s\"} "
		% left[0] + "lays the best real set's piece for the %s where it goes; settle_feature then " % left[0]
		+ "accepts it (adjusted if need be), asks for the next, rejects it with a reason, says you built it, "
		+ "or skips it; built and skip settle several in one call (\"feature\": \"all\"). Then save again.")


## The save gate's words (Assistant.save_gate) said of a file written: "Not
## saved yet" read as the save refused, so it is "Not finished yet".
## The Tested mark's finding on the design file at [param path], as a share
## makes it (SharedPages.attach_tested), in words for its designer: "" when it
## passes, or once [member Assistant.tested_refusals] has said it twice for
## this design, so a session that cannot fix a test is not held for ever.
func _tested_said(assistant: Assistant, store: ModelStore, path: String) -> String:
	if assistant.tested_refusals >= Assistant.MOST_TESTED_REFUSALS or store == null \
			or not assistant.designing_from_outside():
		return ""
	var text: String = FileAccess.get_file_as_string(path)
	if text.is_empty():
		return ""
	var found: Dictionary = (await SharedPages.attach_tested(text, store.world.library, store)).get("tested", {})
	var tests: Dictionary = found.get("tests", {})
	var failed := PackedStringArray()
	for test: String in ["whole", "stands", "steps", "parts"]:
		var one: Dictionary = tests.get(test, {})
		if not one.is_empty() and not bool(one.get("ok", false)):
			failed.append("%s: %s" % [test, str(one.get("why", ""))])
	if failed.is_empty():
		return ""
	assistant.tested_refusals += 1
	return ("Not finished yet: the Share panel's Tested mark, which a person reads as buildable, "
		+ "would refuse this file. %s. Fix each with edit_model (a part that falls off goes on studs or "
		% "; ".join(failed) + "a joint that hold it; a part hidden or in the air at a step, edit_steps), "
		+ "then save again.")


static func _finished_not(held: Variant) -> Variant:
	var said: Callable = func(text: String) -> String:
		for was: String in ["Not saved yet: ", "Not saved yet. "]:
			if text.begins_with(was):
				return "Not finished yet" + was.substr(13) + text.substr(was.length())
		return text
	if held is Array:
		var out: Array = (held as Array).duplicate()
		if not out.is_empty() and out[0] is Dictionary and str((out[0] as Dictionary).get("type", "")) == "text":
			out[0] = {"type": "text", "text": said.call(str((out[0] as Dictionary)["text"]))}
		return out
	return said.call(str(held))


## What a tool handed back, as content blocks.
##
## Tools answer with a String, or with the array of blocks Anthropic
## accepts in a tool result — which carries a picture as
## [code]{"type": "image", "source": {"data": ...}}[/code]. MCP wants
## [code]{"type": "image", "data": ..., "mimeType": ...}[/code], so the
## shapes are translated here rather than in the relay: the relay should
## not have to know how this app happens to talk to Anthropic.
func _as_content(answer: Variant) -> Array:
	if answer is String:
		return [{"type": "text", "text": answer}]
	if not (answer is Array):
		return [{"type": "text", "text": str(answer)}]
	var blocks: Array = []
	for block: Variant in answer as Array:
		if not (block is Dictionary):
			blocks.append({"type": "text", "text": str(block)})
			continue
		var one: Dictionary = block
		if str(one.get("type", "")) == "image":
			var source: Dictionary = one.get("source", {}) as Dictionary
			blocks.append({
				"type": "image",
				"data": str(source.get("data", "")),
				"mimeType": str(source.get("media_type", "image/png")),
			})
		else:
			blocks.append({"type": "text", "text": str(one.get("text", ""))})
	return blocks


func _reply(client: Client, id: int, ok: bool, message: String) -> void:
	_send(client, {"id": id, "ok": ok, "error": message})


func _send(client: Client, answer: Dictionary) -> void:
	if not client.gone:
		var line: PackedByteArray = (
			JSON.stringify(answer) + "\n").to_utf8_buffer()
		# Said, not swallowed. A client that cannot be written to is one
		# whose request is never answered, and the only sign of it from
		# the other end is a session that waits for three minutes.
		var sent: Error = client.peer.put_data(line)
		if sent != OK:
			push_error("command socket: could not answer (%s)"
				% error_string(sent))
	client.busy = false
