# Web

The same app, in a browser, at brickworks.diy — plus the small server behind
it: where the parts are, signing in, the owner's account list, and the Claude
connector's relay. Everyone signs in (see [account](account.md)); the assistant
runs on the person's own key, sent only to Anthropic, or on their own Claude
plan with Claude as the client.

<!-- covers: api:GET /api/account, cli:console browser flow, api:POST /api/mcp, cli:web build and deploy, cli:the parts bucket's copy for checks, cli:key leak browser flow, cli:the visit counter served from the site, cli:first visit load check, cli:two builds' first visits at an equal load, cli:browser check, cli:freeze check, cli:progress check, cli:arrival check, cli:redraw check, cli:idle check, cli:each thread's CPU in a browser, api:GET/POST /api/share, cli:share probe, ui:shared model viewer, ui:shared model page and card, cli:share view probe, cli:share browser flow, ui:gallery page, cli:seed the gallery, cli:showcase gate, ui:landing page, ui:changelog page, ui:404 page, ui:FAQ page, ui:compare page, cli:compare media, ui:open your own file from a page of the site, cli:open file browser flow, ui:open a Studio file page, ui:open an LDD file page, ui:open an LDraw file page, ui:Brickworks on Linux page, ui:a picture into a mosaic page, ui:a 3D model into bricks page, ui:building instructions from your model page, ui:a parts list to buy page, ui:privacy page, cli:put the website together, cli:site check, ui:build it step player, ui:build along, cli:buildalong probe, cli:buildalong browser flow, ui:where does this part go, cli:partstep probe, cli:partstep bench, lib:build pages, cli:build steps probe, cli:step count probe, cli:build browser flow, cli:share steps browser flow, ui:build party, cli:build party browser flow, cli:versions browser flow, lib:versions of a shared model, lib:steps carried with a shared model, cli:share pages probe, cli:flow models probe, lib:directory, lib:model kinds, cli:part facts, cli:function packaging, cli:list load test, api:GET/POST /api/people, ui:profile and collection pages, ui:collections directory, cli:collections browser flow, ui:plans page, api:POST /api/plans, cli:plans browser flow, cli:plan interest counts, lib:plans from Admission, lib:the Admission client, api:GET /api/plans, api:paying for Pro, ui:your plan on settings, cli:billing browser flow, cli:the stand-in Admission, api:a deleted account's plan ended at Admission, ui:your profile page, ui:model page action bar, ui:change a model with your Claude, cli:claudelink bench, ui:model page pictures and tabs, lib:site sign-in, cli:people browser flow, lib:names filter, ui:report it, ui:takedown page, cli:moderation browser flow, cli:tabs probe, ui:this tab and its claude chats, cli:two chats probe, cli:two chats browser flow, cli:two windows probe, ui:newer build banner, lib:newer build, cli:update probe, cli:reload browser flow, cli:oldtabs browser flow, cli:list changed check, cli:page places probe, ui:open a tab by link, ui:terms and guidelines, ui:age question, cli:age browser flow, cli:report digest browser flow, lib:the Tested mark's four tests, cli:tested probe, lib:the Tested mark kept and shown, cli:tested browser flow, lib:real builds: finishes counted and photos of builds, lib:a build photo made safe, cli:builds browser flow, lib:comments on a shared model, ui:comments on a step, cli:comments browser flow, lib:follows and the feed, ui:your feed page, ui:follow a person and the count on Account, ui:the account menu, ui:the app's Account count, cli:follows browser flow, lib:notifications apart from the feed, ui:notifications page, cli:notifications browser flow, lib:latest on Brickworks and designers to follow, cli:feed browser flow, lib:Top builds and this week's pick, ui:the gallery's front shelves, lib:the gallery's daily choice, lib:the weekly look at the OMR, cli:the weekly AI showcase, ui:choosing this week's pick, lib:build with what I own, lib:what you own of every model, cli:canbuild probe, cli:canbuild browser flow, cli:needs backfill, cli:parts count backfill, cli:discovery browser flow, lib:designers' numbers, ui:a designer's page, ui:your models as a designer, cli:designers browser flow, cli:profile browser flow, cli:gallery browser flow, ui:play in a shared model, lib:what moves in a model, lib:what moves on a gallery card, cli:share play probe, cli:play browser flow, ui:a link that opens playing, cli:playlink probe, ui:design system, cli:design browser flow, cli:accessibility browser flow, cli:keyboard browser flow, ui:theme choice, cli:theme browser flow, cli:what a frame costs in a browser, cli:what the pointer moving costs in a browser, lib:the monthly challenge's rules, ui:this month's challenge page, ui:enter this month's challenge, ui:setting the monthly challenge, cli:challenges browser flow, ui:component kit, ui:model card, cli:picture themes check, cli:card check, lib:more by and similar models, ui:a model's parts and its download, cli:parts page probe, cli:model page browser flow, ui:your settings page, cli:account page browser flow, lib:replies to a comment, ui:comment threads on a model page, ui:open a shared model at a step, cli:step link probe, cli:buildturn probe, ui:first steps after a first sign-in, lib:the house's profile, lib:who modelled a shared model, cli:first steps browser flow, ui:your own picture as your avatar, ui:likes on a profile, cli:avatar browser flow, lib:challenges between months, ui:achievements on a profile, ui:LDraw library page, ui:an LDraw set's page, cli:LDraw library browser flow, ui:every set's page, lib:a set's picture drawn from its parts, cli:set catalogue, cli:sets browser flow, cli:set parts probe, ui:documentation, cli:put the documentation together, cli:docs browser flow, cli:the menus written for the docs, cli:the docs' pictures, cli:every picture and clip of the app, cli:relay timing, cli:ask to leave timing, lib:a request asked of the page, ui:beta page, ui:the beta bar, ui:the homepage's open beta, cli:the beta's homepage and bar browser flow, api:applying to the beta, lib:the beta's spots and months, ui:the beta's owner queue, cli:beta browser flow, ui:a list's pages, cli:paging browser flow, ui:send feedback, ui:send feedback in the app, api:sending feedback, lib:feedback kept and answered, ui:the owner's feedback inbox, ui:your feedback on settings, lib:early features for beta testers, cli:feedback browser flow, cli:feedback probe, cli:the feedback stand-in, lib:achievements with levels, lib:challenge notices, lib:what a model is based on, cli:based on browser flow, ui:the embed in 3D, cli:embed browser flow, ui:your achievements tab, ui:a model in 3D on its page, lib:mentions in comments, cli:mentions browser flow, lib:blocking a person, ui:block a person, cli:block browser flow, ui:the gallery's builds tab, lib:builds in the gallery, cli:gallery builds browser flow, lib:more like a designer, ui:more like on a profile, cli:more like browser flow, api:a set's own picture, cli:set pictures, cli:browse browser flow, cli:browse pages, api:POST /api/account?op=fetch, cli:link browser flow, ui:the model in your room, cli:room GLB probe, cli:room browser flow, lib:joining the beta's testers, ui:the beta's welcome at sign-up, ui:the beta's welcome in the app, cli:betajoin browser flow, cli:betajoin probe, ui:report a bug in the app, ui:report a bug on the site, cli:bugreport browser flow, cli:bugreport probe, cli:console2 browser flow, cli:Resend's webhook set up, lib:your sets and lists, ui:own want and save, ui:your lists page, ui:the sets you own on a profile, cli:lists browser flow, cli:console3 browser flow, ui:the site notice, lib:the social desk, lib:the social desk's Reddit adapter, ui:the owner's social desk, cli:socialdesk browser flow, ui:a phone asked before a big model opens, ui:the loader's words for a phone and a browser without WebGL 2, endpoint:the numbers a phone is warned by, ui:the engine an iPhone or iPad starts, cli:which engine each browser starts, cli:phonewarn browser flow, cli:phonetruth measures, cli:phonespeed touch answers and frames, lib:the counter's route and its reads, ui:the counter and its ask, ui:the owner's Analytics, ui:what is counted page, cli:insights browser flow, cli:the start by phase, lib:Claude in the console, lib:Claude's read-only tools, lib:the Claude API client, ui:Claude in the owner's console, cli:adminclaude browser flow, lib:the owner's notifications, lib:each server error kept, lib:work after the answer, ui:the owner's notifications page, cli:ownernotify browser flow, lib:announcements, ui:an announcement on a person's Notifications, cli:announce browser flow, lib:a designer's numbers against last month, cli:designer period browser flow, lib:judges and a fan vote and honours, ui:this month's challenge on the home page, cli:challenge home check, cli:week's pick check, ui:the model turning in its link's preview, cli:turntable browser flow, ui:share a model file from the site, lib:a BrickLink Studio file read in the browser, lib:a file's private lines left out of a shared model, cli:share model browser flow, ui:installing the site, lib:the site's service worker, ui:offline page, ui:this device's notifications, lib:push sent to devices, lib:push subscriptions, cli:homescreen browser flow, lib:talk threads and posts, ui:the talk forum, ui:a thread in talk, ui:the latest in talk on the home page, ui:talk in the owner's console, cli:talk browser flow, cli:the talk stand-in, lib:talk's pages unread and answers, ui:talk pages and sorts, ui:talk unread for members, ui:talk answered questions, cli:talk2 browser flow, lib:the loop's read, cli:the loop as JSON, cli:the loop's card check, lib:what a remix changed, ui:what a remix changed and the remix tree, cli:remix browser flow, cli:remix backfill, cli:a page's LCP in two checkouts, lib:comments pinned to parts, ui:comment on a part in 3D, ui:comments on parts in the studio, cli:partpins probe, cli:partpins browser flow, cli:pin version pairs, lib:ask the builders in talk, ui:ask the builders from the studio, cli:askhelp probe, cli:askhelp browser flow, lib:ask a set's builders, ui:ask the builders on a set's page, cli:hubask browser flow, ui:a kit to post a model elsewhere, cli:postkit browser flow, ui:show your build, cli:makes probe, cli:makes browser flow, lib:alternate builds counted, cli:altbuilds probe, cli:alternate builds backfill, cli:alternate builds index, cli:altbuilds set page paint, lib:the weekly quick build, lib:the weekly quick build's house work, lib:the weekly quick build's stack, ui:the weekly quick build's page, ui:the weekly quick build on the home page, ui:a quick build's notice, cli:prompts check, lib:the quick builds written ahead, cli:plan the challenges, cli:the challenge plan stand-in, cli:prompt pictures, cli:prompts browser flow, cli:prompt start pair, ui:the fan vote two at a time, ui:Share your entry and cheers, cli:cheers browser flow, cli:challenge pair check, cli:challenge rules check, lib:work in progress kept and ranked, ui:work in progress shared by version, ui:a model's log, cli:wip probe, cli:wip browser flow, cli:the log's largest paint, cli:sharelink probe, ui:the home page's feed, ui:the home page's search, cli:home shelf at deploy, cli:homefeed check, cli:feedsize check, ui:open in brickworks for a stranger, ui:a copy's first acts, cli:firstminute browser flow, cli:firstminute probe, cli:firstacts probe, cli:guestkeep browser flow, ui:the loading page, cli:loading page browser flow, lib:what you hear of and where, ui:what you hear of in settings, ui:mute a model's notifications, ui:notifications done, ui:the account menu's newest five, cli:inbox browser flow, cli:set3d browser flow, cli:sethub browser flow, lib:a set's versions, ui:an object's page and its tabs, ui:the studio's first screen, cli:studiostart browser flow, cli:returnvisit browser flow, cli:studio start probe, cli:start out probe, cli:continue once probe, lib:the gallery's card as a photograph, cli:card probe, cli:card judge, ui:saying something in place, cli:socialloop browser flow, ui:a minifig of your own as your avatar, cli:minifig avatar layers, cli:card after probe, cli:card sweep, cli:firststart probe, cli:minifig maker tiles, cli:minifig maker probe, lib:your own moulds on your account, ui:hair of your own in the site's minifig maker, cli:sitehair browser flow, route:a model's or a set's steps on their own page, cli:steps page browser flow, cli:start scale probe, cli:settle guard, cli:layout settle probe, lib:the one mail template, ui:the owner's mail desk, cli:mail desk browser flow, endpoint:a mail's picture from the site, lib:this week's Monday draft, ui:news asked at sign-up, api:unlisted links with no account, api:email about a link, cli:tabs floor browser flow, cli:recipient browser flow, cli:personstart browser flow, cli:personfirst browser flow, ui:the loading page when the engine stops, ui:the loading page when a file of the start does not come, api:a crash told by the studio's page, ui:the owner's crash list, cli:wasm frames named, ui:the host's desk, cli:hostdesk browser flow, lib:the welcome note, ui:a remix's thanks line, lib:a response reaches the member, ui:the ask at the first public act, cli:responses browser flow, cli:loading counter browser flow, cli:loading count browser flow, cli:sitepress browser flow, ui:the launch board, lib:the launch list, cli:launch facts, cli:launch status, cli:launch browser flow, ui:a month's way in with no entries, ui:the month offered after a publish, cli:challengedoor browser flow -->

## Sub-features

- `GET /api/account`: what the app asks first. Without a token, the same for
  everybody and cacheable: `{enabled, url, key, assistant: "own_key",
  parts_url, signed_in: false}` — `enabled` (accounts configured, so everyone
  signs in), `url` and `key` (the Supabase project and its publishable key,
  where codes are redeemed), and `parts_url`, the project's `PARTS_URL` (null
  means beside the app). With `Authorization: Bearer`, also `signed_in`,
  `email` and `master`, never cached. The client is `src/net/deployment.gd`;
  `main.gd` hands `parts_url` to `PartLibrary.remote_parts`, and on the web
  part fetches wait for it; `Account` reads the rest. The desktop asks
  brickworks.diy, or `BRICKWORKS_API` when set; a probe's, check's or agent's
  run asks `http://127.0.0.1:9` instead unless `BRICKWORKS_ALLOW_LIVE=1`
  (`liveguard probe`, [release](release.md)). `/api/otp` and `/api/admin`
  are in [account](account.md). **The person's own key never reaches the
  server** — there is nothing on it that could take one.
- `web build and deploy`: `tools/deploy.sh` exports the WebAssembly build, puts it
  under `/b/<sha>/`, serves its page at `/app` and then proves it in a browser.
  The engine's own files (`index.js`, `index.wasm` and the audio worklets) go
  to `/e/<hash of their bytes>/` instead (`tools/web/place_build.py`, which
  also makes the page's names absolute and gives its `GODOT_CONFIG` an
  `engine` the shell starts from), so a person back after a release keeps
  the 6.9 MB wasm while the engine is the same, as every release of one Godot
  is (webstart10, 2026-11-16): before, every release was a new `/b/<sha>/`
  and a return after it fetched the whole engine again. `/e/` is sent as
  `/b/` is: the app's policy and isolation (each engine thread runs by the
  policy its script came with), cached for good, brotli. Proves it: the
  deploy log's "deploy: the engine at /e/<hash>/, the build at /b/<sha>/";
  `site_check.mjs` HEADs `/e/<hash>/index.js` and `index.wasm` (200,
  immutable, `Content-Encoding: br`, the app's policy, COEP); the page's
  `<script src="/e/...">`; `python3 tools/minitest.py tests/test_place_build.py`
  (5 passed). A release also carries the last `KEEP_BUILDS` (4) builds that
  were live, as brotli (~21 MB each), so a studio open across it still finds
  what it fetches after its start under its own `/b/<sha>/` (oldtabs,
  2026-12-22: every earlier sha answered 404 and an open tab broke at its next
  late pack). `tools/web/keep_builds.py` reads the live `/version.json`
  (`commit`, and `kept`, the builds it carries), takes each from
  `~/.cache/brickworks/builds` (every non-unit deploy leaves its own there) or
  once from the live site, and writes `kept` into the new `/version.json`;
  generic routes send `/b/<any>/` and `/e/<any>/` brotli. Never in `--unit`.
  Proves it: the deploy log's "earlier builds kept for the tabs still running
  them: SHA ..."; `curl -H 'Accept-Encoding: br' -I <deployment>/b/<earlier
  sha>/index.fonts.bin` answers 200 br; `tests/test_keep_builds.py`. A tab
  older than those meets its build gone: see `newer build banner`. With
  `--prod` it ends only once brickworks.diy/app names the new sha: the domain
  lagged `vercel promote` by up to a minute, twice, and checks run on "done"
  measured the previous build. It first runs `tools/storage_parts.py`, which
  uploads any part mesh the catalogue names that object storage lacks, and
  fails the deploy if it cannot: the web build fetches meshes from there, and
  a catalogue of 2,376 rebuilt meshes once went live before they were up, so
  every long Technic beam failed to load. Proves it: the deploy log's "part
  meshes in object storage" line ends "to upload : 0". A listing that finds
  every mesh up is written down (`~/.cache/brickworks/storage_parts.json`,
  keyed by the bucket and each mesh's name and size), and a run for the very
  same meshes within a day lists nothing ("not listed again"); `--check` and
  `--all` always list (`python3 tools/minitest.py tests/test_storage_stamp.py`,
  8 passed). The export keeps each `.br` by the sha256 of its input
  (`tools/web/brotli.mjs --cache`, `~/.cache/brickworks/brotli`, unused ones
  gone after two days; `BROTLI_CACHE=` keeps none), used only when it
  decompresses to the input's bytes, so an unchanged engine and pack say
  "brotli: ... from the cache" (`tests/test_brotli_cache.py`, 7 passed); it
  makes no `.gz`, which nothing read. The three browser checks (check.mjs,
  fit_check.mjs --quick, landing_check.mjs) run side by side after the
  upload, said in their old order with their old words, the others stopped
  at the first that fails (`tests/test_deploy_checks.py`, 9 passed, with
  stand-ins for Vercel and the browsers). `--no-fit` leaves out the fit
  check alone ("deploy: no fit check (--no-fit)"), for the web lane, whose
  app brickworks.diy already serves. `DEPLOY_TIMES=1` prints each step's
  seconds ("deploy time: ...", "export time: ...").
  `tools/export.sh web` mends the engine before anything is compressed
  (`tools/web/wasm_proxy_fix.py`, househang 2026-11-07). Godot 4.7.2's web
  template is built with Emscripten 4.0.20, whose main thread finishes a
  worker's call by unlocking it and only then signalling it; the worker could
  return in between, and the main thread signalled stack bytes it had
  reused and spun at 100% for good, every worker asleep (play_flow's house
  link froze 2 runs in 8 on rel-m271). Both places get Emscripten 5.0.5's
  order, signal then unlock; a template laid out any other way fails the
  export ("export FAILED: build/web/index.wasm not mended"), so a new engine
  is read before it ships. Proves it: the export log's
  `wasm_proxy_fix: build/web/index.wasm: mended 2 places` line, and
  `python3 tools/minitest.py tests/test_wasm_proxy_fix.py` (5 passed).
  The web engine is our own template, not Godot's stock one (speed2,
  2026-12-11): `tools/web/engine_template.sh build` builds both (threads and
  no threads) from the pinned 4.7.2-stable source with Emscripten 4.0.20,
  under heavy, into `~/.cache/brickworks/engine/templates/<key>/`, the key the
  pins, the options and `tools/web/engine/profile.json` (Godot's build
  profile: 21 modules and 7 options off, the scene and resource classes no
  shipped file names) and our engine patches, `tools/web/engine/patches/*.patch`,
  applied to the cached source for the build alone (it refuses a source
  with changes of its own, and takes them out again when it ends).
  `gles3_lazy_variants.patch` (startfast, 2026-12-30): a GLES3 shader
  compiles only the variants a draw binds, not every variant at the default
  specialization first. `gdscript_compile_lookups.patch` (scriptcut,
  2026-12-30): the analyzer finds a builtin type's method by its name, not
  by making the type's whole method list and searching it; the parser makes
  an error message only when it says one, not before every `consume()`; the
  compiler takes a global class whose path the script cache holds for a
  GDScript without asking every loader (the importer's `.import` file
  first). The same results; the first screen's compile, most of the start's
  main-thread wait, is shorter (bench/results/scriptcut-2026-12-30).
  `gdscript_reuse_parse.patch` (scriptcut, parsekeep, 2026-12-30):
  `GDScript::reload` compiles from the parse the script cache already made
  when another script named it (raised to fully solved), not from a second
  parse and analysis of the same tokens (Godot parses each first-screen
  script twice); a parse with errors, of other tokens, solved fully already
  or whose raise is under way higher on the stack is not reused. Once the
  compile is done it lets go of what the body's analysis added to that tree
  (`GDScriptParserRef::let_go_of_body`: the depended_parsers and
  external_class_parser_cache entries made after the interface was solved),
  as Godot lets go of its own throwaway tree; without that the start kept
  every parse tree alive, +111 MB of heap (bench/results/parsekeep-2026-12-30).
  A cached solve that fails is said in the console (`brickworks: the cache's
  parse of ... solved with an error`) and the script parses its own. Proves
  them: a local web export reaching the studio (load_check,
  first_build_flow, latecode_flow, console with no `Parser bug`, `Parse
  Error` or `brickworks:` line), and the nothreads heap 20 s after the
  window against the base engine's
  (bench/results/parsekeep-2026-12-30/tools/mem_nt.mjs).
  Proves all: `tests/test_engine_profile.py` (each patch
  applies to the pinned source, and is in the key), and load_check's line
  `shaders before the bin usable: N programs linked` (the patched engine
  links fewer before the studio is usable; see
  bench/results/startfast-2026-12-30/FINDINGS.txt). `tools/export.sh web` first runs `engine_template.sh
  ensure`, which copies them to `build/engine/`, where both web presets'
  `custom_template/release` point; with no cached build for the recipe the
  export fails, naming `build`. A class the web engine is without, named
  outright by a shipped script, would stop that script compiling on the web
  (and the start with it): `python3 tools/web/engine_profile.py --check` and
  `tests/test_engine_profile.py` hold every shipped script, scene and import
  to the profile's `absent` list; name such a class by string
  (`ClassDB.class_exists`, `is_class`), as `mesh_file.gd` does FBX and
  `access_tree.gd` TouchScreenButton, or `--write` the profile again from the
  engine source and build. The threaded wasm is 4.88 MB brotli (the stock one
  6.89). Proves it: the export's wasm size line, a local export's studio
  (check.mjs, studiostart_flow), and the studio's first screen from the stock
  engine and ours, pixel for pixel, in de/fr/es
  (bench/results/speed2-2026-12-11/tools/lang_pair.mjs: 0 pixels apart in the
  bars, the parts column, the status line and the view cube). That picture
  caught brotli off: the engine's own default font is WOFF2, and the view
  cube's labels came out as boxes.
  `--unit` (unit_preview.sh's) sets `OC_SIGNING_SECRET`, `OC_CONNECT_KEY`
  (orangecheck Connect's, 2026-10-24), `RESEND_API_KEY` and
  `ANTHROPIC_API_KEY` to nothing for that deployment alone, since it runs
  unreviewed code: its log says "a unit's preview, without ...", its
  `/api/account` says `orangecheck.connect` false, and
  `POST /api/orangecheck?op=signin` with `{}` there answers 503 "not set up
  here", where a release's preview answers 422 for the missing token.
  A release goes through `tools/release/` (README there): a staging
  worktree, each ready unit merged as the user with a parse gate, then
  `ship.sh WORKTREE TAG CHECK...` (preview, its browser checks, that very
  preview promoted with `tools/deploy.sh --promote=URL`, the live site).
  Checked by running it: `ship.sh` says `SHIP: deploy: brickworks.diy serves
  <sha>` and the live site check and share probe pass. A promotion that
  fails falls back to `deploy.sh --prod`; a production deploy that fails,
  or a site that does not serve `/b/<sha>/` after it, fails the ship before
  the live checks (m174's deploy lost a size to a timed-out connection and
  its ship still said done 0, 2026-10-26). `--promote` refuses a deployment
  whose `/version.json` names another commit than its checkout's HEAD:
  `tools/deploy.sh --promote=<unit preview>` says "deploy FAILED: ... is a
  build of <sha>, not <sha>" and promotes nothing. The battery's timing
  checks (preview_checks.sh `SOLO`) run as `heavy --solo`; each one's line
  in `<tag>_calm.log` says the load it began at and beside what.
  The policies (keysafe, 2026-11-03): `deploy.sh` writes two. The site's
  pages: `script-src 'self'`, no inline script, `connect-src` the site, the
  counter's `https://overlook.technology`, Wikimedia, Rebrickable and
  Brickognize, and no AI provider. `/app` and `/b/*`: `script-src 'self'
  'unsafe-eval' 'wasm-unsafe-eval'` and the hashes of the inline scripts it
  ships, `connect-src` as the site's plus every preset's host in
  `src/ai/provider_settings.gd` (read from it at deploy) and
  `http://127.0.0.1:*`/`localhost:*` for servers on the person's computer.
  Both `object-src 'none'; base-uri 'none'; form-action 'none';
  frame-ancestors 'none'`. No script from another origin on any page: the
  visit counter is Overlook's own s.js and v.js served from `/ov/`
  (`tools/web/overlook_copy.sh` refreshes them), posting to
  `https://overlook.technology/e`. No Trusted Types: the engine's
  `JavaScriptBridge.eval` (about 90 places) and the booklet's
  `document.write` into its own tab would need a pass-through policy, which
  protects nothing. `tools/web/key_leak_flow.mjs` (preview_checks.sh
  `keysafe`) reads both policies from the headers and runs the app, `/` and
  `/gallery` with nothing refused.
- `what a first visit waits for` (load250, 2026-10-24): a browser taking
  brotli is sent the build as `tools/export.sh` compressed it, brotli 11
  (`deploy.sh` routes `index.wasm`, `index.pck`, `index.js`,
  `index.data.pck`, `index.parts.bin`, `index.primitives.bin`,
  `index.hdri.bin` and `index.fonts.bin` under `/b/<sha>/` to the `.br` beside each, with
  `Content-Encoding: br`, `Vary` and the file's own type; any other browser
  gets the file, compressed by Vercel as before, which sent 9.6 MB of wasm
  and 21 MB of pack where 11 makes 6.9 and 7.4). The web presets leave
  `src/dev/` out and keep scripts as plain binary tokens
  (`script_export_mode=1`), which brotli squeezes to 2.9 MB where Godot's
  own compressed tokens stayed 4.9. The pack carries the first screen's
  geometry alone (`tools/web_pack.py`: the sample car, the palette and the
  essentials, 48 meshes); the rest of the working set, 1,525 meshes, is
  `index.parts.bin` beside the build ("BWP1", web_pack.py's docstring),
  fetched by a worker of the page's once the engine and pack are in and
  written into the engine's files at `/later/` once it has started
  (`src/boot/shell.html`, "The rest of the parts"), where
  `PartLibrary._on_disk` reads it as it reads the pack, offline too; a part
  of it wanted before then is fetched from the store on its own. The page
  preloads the wasm and pack from its head. `window.brickworksLater` says
  when it was asked, came, began to be written and was written, and how
  many files; `window.brickworksBoot` when each stage of the start was
  reached (`Main._boot_mark`: compiled, made, ready, data, catalogue, ui,
  model, on the page's clock). "compiled" is Main's `_static_init`, once
  main.gd and every script it names are compiled. That was all 308 at
  once, since about 200 of them named each other in one cycle (webstart,
  2026-10-30: 3.6 s of a warm start's 8.2 at load 12, the engine's setup
  0.4 s before it, the catalogue 1.0, the interface 1.1, the first frames
  1.3 after). Since lazystart (2026-10-30) the features the first screen
  does not need are reached by name through `Later` (`src/later.gd`,
  `Later.PATHS`: the assistant and the rest of `src/ai` it names, the
  assistant's panel and Claude's connector, the dialogs and tool panels,
  render, motions, the booklet's makers) and loaded the first time
  something asks; main.gd's members for them are made by their getters
  (`_make_*`, `_X_made` for a look that makes nothing), and the start
  compiles 215 of 313 scripts (2026-10-31, three rounds against live at
  load 18-25: compiled at +3.0 s cold and +3.6 warm where live's scripts
  took +6.8 and +5.6; interactive 12.2 s cold and 7.4 warm against 17.5
  and 10.2; the first pick 1.2 s against 1.5). Two copies of the assistant's rules keep the core
  off it (`Nests`, `Footprint`), and the bin's Techniques tab says its
  count from `PartsBin.TECHNIQUES_COUNT`. A command whose first run loads
  its feature says so first, as a slow one does (`Shell.FIRST_USE`; the
  command probe's `--judge` fails a first Render or Simulate held unsaid,
  400 and 254 ms on Orthanc before it). `python3 tools/minitest.py
  tests/test_later.py` fails when a script the first screen compiles names
  one of Later's classes, with the chain from main.tscn that reaches it,
  or when a copy or the count differs from the assistant's, or `FIRST_USE`
  names a class Later does not load or a member main.gd does not make; `lazystart_probe`
  (headless) fails when one is loaded once the window has settled or a
  signed-in person's collection has come, or is made twice or out of its
  place, and prints what each first load took. On an iPhone or iPad the
  first screen is compiled a cycle at a time before main.tscn
  (`BrickworksLoop.compile_first_screen`, from `assets/web/first_order.txt`,
  which `tools/export.sh web` writes with `tools/web/start_closure.py
  --order` and `pck_split.py` keeps in index.pck; the loads after main.gd's
  cycle in one batch, `--` ending each, `compile_batch`; `python3
  tools/minitest.py tests/test_start_closure.py` fails when a batch outgrows
  the largest load or the loads after main's cycle load alone (phonefit2:
  each parsed main's 81 scripts again); webstart12, 2026-11-19:
  the Wasm's height 432 -> 360 MB, WebKit working 19.4 -> 17.3 s; in
  Chromium it cost 11-13% of the scripts' phase, so Chromium compiles as
  one). `start_phases.mjs --config=iphone13` shows it as "Wasm memory at
  its largest"; `src/dev/start_uses.gd` under `-d --profiling` with
  `tools/web/start_uses.py` says which first-screen scripts never ran
  before a press, and `src/dev/start_cost.gd [--pre=FILE]` times and weighs
  the compile headless. With the assistant shown,
  Claude's connector is made as the window is built (`_make_connector`,
  its code 55 KB: it names no other Later class, which test_later checks),
  so it asks whether to listen, and the page runs its frames out of view
  meanwhile, from before the window is first drawn: made with the panel
  at that draw, a new tab put out of view as its window was built was
  heard 5 times in 8, and made with the window 8 in 8
  (`hidden_start_flow`, 2026-11-01). Its panel and what answers it
  (`CommandSocket`, the assistant) come as the first frame is drawn, and headless (no frame is
  ever drawn) deferred, the connector waiting for them before it says
  hello to the relay: `shown_assistant_probe` fails when they are not made
  unasked, as the relay bench's tab never switched its connector on
  (d8surf-smoke, 2026-11-01). On the web the page is
  told each first load (`window.brickworksLoaded`: name -> [when, ms]),
  and load_check prints "loaded on first use", each before interactive,
  under the first pick, or after: anything before the pick is a compile
  the person waited on (the collection's arrival making the assistant
  held a first pick 3.5 to 9 s, 2026-10-31). What the first pick draws and
  the first screen does not, the ghost's shader and the connection points'
  marks (fifteen programs, drawn in software each a sync wait), is drawn
  once out of sight, in one frame, as soon as the model is back and the
  page has been told the bin is usable (Main._warm_first_pick, `firstpick`
  probe; smalls8, 2026-11-19). A first visit has the bin usable about 5 s
  before the model is drawn, so a warm that waits longer is still running
  at the first click. A pick slower than 600 ms cold, with no part file
  fetched, is a shader the warm does not draw yet, or a warm still running
  at the click: find which by wrapping WebGL2's linkProgram in an init
  script and timing its links against the click. The pack Godot exports is cut in four after it (webload,
  2026-10-30, `tools/web/pck_split.py`, its docstring), so the engine
  waits for the code alone: `index.pck` keeps the scripts the first
  screen compiles, shaders and scenes (2.2 MB brotli), and the two tables
  read as their classes load, before the data pack is mounted
  (`gears.json`, `known_fits.json`: `AT_CLASS_LOAD`); `index.data.pck`
  (the catalogue and the rest of `assets/web/`, `models/`, LDraw's tables,
  and the 101 scripts the first screen does not
  compile, Later's classes and what only they name, as
  `tools/web/start_closure.py` reads the sources, walked from every entry
  point `project.godot` names, the main loop, each autoload and the main
  scene (a main loop left in the data pack never started the app,
  2026-11-07; one it cannot place stops the export,
  `tests/test_start_closure.py`): 1.6 MB of the code
  pack's 3.9 that the engine waited for, webstart2, 2026-11-05; 4.6 MB) is
  fetched by the page's worker as soon as the engine's files are in,
  before `index.parts.bin`, and mounted by `Main._ready` before the
  catalogue (`WebPacks.here`; the tree paused and nothing drawn while it
  waits, `GpuFence.hold`, since a frame drawn in software under the
  page's screen made the wait 0.4 s where it is 0.1). On a return visit,
  whose engine pack came from the cache (its Resource Timing), the
  shell's `startEngine` waits for the data pack, at most a second
  (`HAND_OFF_MS`), and hands it to the engine beside its pack, so
  `_ready` waits for nothing: left to chance it lost that race in 8
  return visits of 10 and the parts then came in under the assistant's
  first compile (webstart2). `window.brickworksPacks.data.handed` says
  which way it went and `waited` how long; load_check prints both. A
  first visit does not wait; a data pack that fails lets the start go at
  once. `index.primitives.bin` (LDraw's primitives, 1.0 MB) is
  asked for the first time a part is built from LDraw's text
  (`PartForge`, `CustomParts._primitives_here`, which says "Fetching
  LDraw's primitives…") and `index.hdri.bin` (Studio's six panoramas,
  0.9 MB) the first time Studio lights a picture by one
  (`StudioRender._prepare`, "fetching the photographed light"), and
  `index.fonts.bin` (the booklet's type, LiberationSans and Noto Emoji,
  1.0 MB, which had grown the data pack from 5.06 to 5.93 MB; webfaults,
  2026-11-14) the first time a booklet PDF or its pages are made
  (`Main.save_booklet_as`, "Fetching the booklet's type…", `_pdf_file`,
  `SeeTools._booklet_page`; `WebPacks.font` names the imported `.fontdata` there).
  Those three are BWP1 bundles written as files under `/packs/<name>/`, since a pack
  mounted while workers open files is not safe. The scripts no first visit
  runs before its Welcome (`start_closure.late_code`: every Later class
  but `START_LATER`'s, and what only they name, minus anything a scene
  holds or a kept script loads by a path string; 308 files, 2.6 MB brotli
  of the data pack's 5.9; speed1, 2026-12-11) are `index.code.bin`, the
  same kind of bundle, fetched by the worker after the data pack and
  before `index.parts.bin`, and written at `/` where `res://` finds a file
  no pack holds (Godot reads the file system when the packs miss), with
  `/packs/code.here`. `Main` waits for it after the data pack
  (`_start_needs_code`, boot mark `code`) unless the start is a person's
  plain one (`/app`, `?start`, `--lang`/`--utm_`; not a check's quiet start,
  `?check=quiet`), and `Later.script` calls
  `WebPacks.code_for`, which on the page's thread asks
  `window.brickworksCodeNow(path)` (a synchronous request the browser answers
  from the worker's fetch under way; the path it was asked for is kept as
  `brickworksPacks.code.by`) and on a worker waits up to 30 s for
  it. `Later.script_in_background` never holds the page for it: it awaits
  `WebPacks.code_soon` a frame at a time first (the booklet maker's warm-up
  as a stranger's Welcome laid the bare plate held the page for the whole
  late code, speed5, 2026-12-12). `tools/web/latecode_flow.mjs` (local only, a throttled local export):
  the Welcome before the code is written, Ctrl+, (Settings, a late class)
  opening at once, the worker's copy not written twice,
  `/app?assistant=on` waiting for it, the first part put down without
  bringing it at once, and the parts list opened (P) before
  the code has come: its CSV carries the element numbers.
  `firstpart_probe` holds the first part's put-down to Later classes of
  `START_LATER` only. The elements to
  order (`assets/web/elements.json`, 0.45 MB brotli; speed4, 2026-12-12)
  ride in `index.code.bin` too (`pck_split.AFTER_THE_START`):
  `PartLibrary.elements_here` says whether they have come, an
  `Inventory.Lot` made before then asks for its numbers when they are read
  (the start's lists never wait for the code; inventory_probe's late
  table), and any other ask waits for them through `WebPacks.code_for`. Each
  language's words are a file of their own, `index.de.bin`/`.fr.`/`.es.`
  (`locale/<code>.po` as a BWP1 bundle, 0.19 MB brotli each, out of the
  engine's pack; `GODOT_CONFIG.languages` names them): the page fetches
  the one its `?lang=` or `localStorage["brickworks.lang"]` names as it
  opens and writes it at `/` with `engine.preloadFile` before the engine
  starts (`window.brickworksLanguageState`), and `Language.apply` calls
  `WebPacks.words`, which asks `window.brickworksLanguageNow` (a synchronous
  request) for any other language chosen later. Proved by
  `bench/results/speed3-2026-12-11/tools/lang_flow.mjs` on a local
  export: de/fr/es from the address and from the site's choice, the
  first frame held pixel by pixel to the build before, and Settings
  switching to a language never fetched. `window.brickworksPacks`
  says when each was asked, came and was written; the data pack that
  never comes after three tries stops the start with "Brickworks could
  not fetch its parts catalogue". Before the engine starts: 10.3 MB
  where it was 15.4 (the pack 3.3 where it was 8.4). A file Godot
  imported goes where its source does (`imported_from`). Measured with
  `load_check --runs=1 --warm` against 13557e53's export in turn, four
  pairs at 20 Mbps/40 ms and load 10-18, medians: the banner 4.75 s where
  it was 6.70 (each pair 1.8 to 2.0 s sooner), the scripts the same
  (4.40), the data pack's wait 0.1 s, the bin usable 12.9 s where it was
  14.95; a return visit at `Main._ready` 4.8 s where it was 5.1, fetching
  nothing more. `python3 tools/minitest.py tests/test_pck_split.py`
  (10 tests) splits a pack made in Godot's format and reads every file
  back, byte for byte, from the one place it went, and holds main.gd with
  the engine and the assistant with the data pack.
  The bin's All listing ranks each part once before sorting
  (`PartsBin._sort_for`): the same order in 0.44 s natively, where it
  took 1.2. On the web it is not sorted at all (webload, 2026-10-30):
  (And `src/dev/write_part_names.gd` beside each web build, below: a
  parts list's names in the visitor's language.)
  `tools/export.sh` runs `src/dev/write_all_order.gd` after web_pack.py, which
  writes All's order for the web pack's catalogue to
  `assets/web/all_order.txt` with the bin's own code
  (`PartsBin.write_all_order` / `all_unasked`), and the bin reads it on the
  web (`PartsBin.all_as_packed`: 19 ms natively against 789 to work out),
  set aside for a catalogue of another size, a part it does not know, or
  a library holding parts made in the app. The superseded parts it leaves
  out are one locked read (`PartLibrary.superseded_ids`), where a part
  took the lock 30,000 times: the page's thread cannot sleep on a lock, and
  spun 0.4 s on the search index's while the bin filled. `tools/probe.sh all_order_probe` (headless, 10 checks, "all
  order probe: all passed") reads the order back part for part against
  the bin's own and each case it is not read.
- `first visit load check` (`tools/web/load_check.mjs`, `[load]` in
  preview_checks.sh, alone): three cold loads of `/app` on broadband (20
  Mbps, 40 ms), each in a browser on a profile of its own on disk, signed
  in: every file as sent with its encoding and cache header, and the
  medians of when the engine started, its first frame, when the page's own
  screen had faded off the window as painted (`shown`: a frame drawn under
  that screen is not seen), when the bin was
  usable (its search and first tile told to the page, and `found`), when the
  build's last byte came (net), the main thread's CPU before then (Chrome's
  ThreadTime, which the load stretches too, if less than the wall clock), and the bytes before it.
  `--profiles=broadband,slow --warm` for the full table (and `fast4g`, 9
  Mbps/150 ms, and `cable`, 50 Mbps/20 ms); `--stranger` times a stranger's
  first visit (not signed in, `?start`) to the Welcome's doors told, at a
  desk or with `--phone` (speed1); `--member` a returning member's (signed
  in, no quiet start, `/app`) to Welcome back up (`studio_start.shown`),
  with `--warm` its return from the browser's cache (speed7); `--laps` prints
  every `brickworksBoot` mark; `--assistant` opens `/app?assistant=on` and
  counts it usable at the assistant's panel (its brief, or Connect Claude
  or the key field; at 1280 the bin is folded beside it); each median row is followed by the
  start's parts (banner, scripts to `Main._ready`, of which the engine's
  own start to its last line, "Build configuration", and the compile from
  there to Main's "compiled", data, catalogue, interface, model, first
  frames) and by the shaders before the goal (programs linked, shaders
  compiled, and the ms the page waited on their status, startfast: a count
  the box's load cannot move); data is the wait for index.data.pck once the scripts are made,
  and each run says when that pack and the rest of the parts were asked,
  came and were written). Locally, serve the export with `serve.py
  --accounts --compressed --cached` (the header's form): `--cached` sends
  the deployment's cache headers (the page no-cache, the build immutable),
  without which every file is no-store and `--warm` timed a second first
  visit. Exit 1 over `--max-bytes` or
  `--max-interactive`, or a `--pick` over `--max-pick`. In a release it is a
  timing check (ship.sh `TIMING`, 2026-12-28): failing on the preview, it
  runs by turns with brickworks.diy (`live_ab.sh`) and `timing_judge.py`
  reads its ceiling lines (bytes, interactive, each cold's pick, the colds
  one measure); keep those lines' "X, ceiling Y unit" form, or the judge
  reads nothing. Not a flow's incognito context: its cache keeps no
  file over a few MB, so a warm load there fetched the pack again; and the
  visit counter is blocked, not routed, since a route turns the cache off.
  Each engine frame runs as a promise reaction (`instrument`), so a file the
  engine does not find costs what it costs a person: under Playwright's
  inspector V8 records the stack at every caught throw, and a miss in a
  frame cost 300 us against a person's 5 (lazycompile, 2026-11-05);
  `--inspector-frames` times frames as every load before that was timed.
  `--phone` loads it in a phone's window (390 x 844 at 3x, by touch), timed
  to its first frame, since a phone keeps the bin behind a button. Each
  load says what the start waited for, file by file (`startAccount`, and
  `start` in load.json): the engine's script, wasm and pack, which the
  engine cannot start without, with its banner after; the data pack, when
  it came over the wire, when it was handed to the page (the page's thread
  is the compile's until it ends) and how long Main waited for it; the rest
  of the parts, which nothing waits for; and the rest.
  `--after=URL` makes each cold load a return after a release: its profile
  first visits URL (relative to `--url`, another build of the same
  deployment) to its goal, so what the two builds share comes from the
  cache, as the engine at `/e/<hash>/` does (`place_build.py`); the run says
  "each cold load after a visit to ...", and "before N" for each first visit.
  `--trace=DIR` writes a Chrome trace of each load (V8's sampled CPU
  profile of every thread, GC, wasm tiers) with its marks beside it, and
  `tools/web/trace_window.py TRACE --compile` (or `--later=NAME`, or
  `--from=MS --to=MS` on the page's clock) says where that stretch went:
  by thread, wasm against the engine's JS against GC, the functions with
  the most self time, and the trace's events in it.
  Measured live m167 against load250's preview, three cold loads each
  taken in turn (2026-10-24, load 12-35): 31.1 MB before interactive
  against 17.0 (14.4 to start, the later parts 2.6 during it); net 14.5 s
  against 6.6; interactive 30.3 s against 20.2, the bin drawn 28.0 against
  17.7; the main thread 13.4 s on a CPU against 10.5. What is left is the
  start itself: from the engine's banner to `Main._ready` 4-7 s (scripts),
  the catalogue 1-2 s, the interface 2-3 s, then the frames on SwiftShader.
  `[load]` holds 20 MB and 28 s, and `--pick=3039 --max-pick=6`: a part of
  index.parts.bin taken from the bin as soon as it is usable, in hand with
  its ghost within 6 s of the click (a part of it asked for before it is
  written in waits for it, `PartLibrary._later_coming`, 15 s at most).
  After m168, five rounds by `tools/release/timing_ab.sh` with
  `load_check --warm --pick=3039` against live m168 and 6e3fb3f9's preview
  (2026-10-25, load 14-40), medians (ranges): cold 33.8 s (24.3-36.9)
  against 22.4 (17.4-24.8); warm 16.8 (9.6-20.2) against 11.0
  (10.4-18.0); the first pick 1.2 s (0.6-1.4) against 1.3 (0.6-2.2) cold
  and 0.3 (0.3-1.3) against 1.2 (0.7-1.6) warm, the later parts written
  0.1 s after the bin was first drawn in all ten, so no pick waited for
  them and none fetched 3039 alone.
- `two builds' first visits at an equal load` (`tools/web/start_abba.mjs`,
  webstart9, 2026-11-09): load_check's `--runs=1 --warm` on two or three
  builds in turn, each block forward and back (A B B A, or A B C C B A),
  the box's load read before and after each run, so a busy box weighs on
  each alike. An arm is a build folder (a locked snapshot's `build/web`,
  served by serve.py `--accounts --compressed --cached` on its own port,
  one at a time and only for its own run) or a URL (live, or a preview
  with `BW_BYPASS`). It says each run's bin usable, compile and main
  thread, cold and warm, then each arm's median and range, then each arm
  against the first, paired by block (each block's mean over the base's):
  over `--bar` per cent (10) on the bin usable or the compile, cold or
  warm, is a FAIL, exit 1, as is an arm with fewer than half its runs.
  A13's target (10 s cold, 4 s warm) is said beside, not judged. For a
  build folder in a checkout, the first screen's source is said too
  (start_closure.py's reading of that tree). Run it as one heavy job:
  ```sh
  set -a; . ./.env; set +a
  ~/.claude/claude-core/bin/heavy node tools/web/start_abba.mjs \
    --arm=m276=../snapA/build/web --arm=pre261=../snapB/build/web --blocks=6 --out=DIR
  node tools/web/start_abba.mjs --summary --out=DIR   # the table again
  python3 tools/minitest.py tests/test_start_abba.py  # the order and the verdict
  ```
  About 37 s a run at load 35-45 (two arms, six blocks: 15 minutes).
  Measured rel-m276 (de20e50df) against pre261 (858b82bca), local exports,
  six blocks at load 33-43: pre261 x1.02 cold and x0.96 warm usable, the
  compile x1.07 cold and x1.00 warm (plain medians x0.99 and x0.97), every
  one within 10% (`bench/results/webstart9-2026-11-09/abba`). The same
  m276 build read 16.9 s cold, 11.2 s warm and a 4.0 s compile here,
  where APP_UX7 read 10.2, 6.0 and 2.2 s at load 18-31: the box.
  `--pairs=N` times the arms at the same moments instead (webstart10,
  2026-11-16; memory same-moment-pairs): in each pair every arm's
  load_check starts at once, each in a browser of its own, the second a
  quarter second after the first, who goes first alternating; `--phone`
  runs each pair again in a phone's window, judged by its first frame. The
  pairing is by pair, and each arm is said against APP_UX9's target (the
  bin usable 12 s cold and 6.5 s warm, a phone's first frame 11 s cold):
  met in how many pairs. Then each arm's medians of what the start waited
  for (load_check's account), cold and warm.
  ```sh
  heavy node tools/web/start_abba.mjs --arm=live=https://brickworks.diy/app \
    --arm=mine=SNAP/build/web --pairs=3 --phone --port=10452 --out=DIR
  ```
  About 3 minutes a pair at load 40 (desktop and phone). Measured live
  m304 (c5571c305) against pre261's export (2fcd2967e), three pairs at
  load 37-51 (`bench/results/webstart10-2026-11-16/measure`): the export
  x0.98 cold and warm usable, x1.01 and x0.97 a phone's first frame, so a
  local export stands for live. Live's medians: usable 22.0 s cold and
  13.6 s warm, a phone's first frame 20.2 s cold and 11.8 warm. Cold, the
  engine's files (9.29 MB: wasm 6.89, pack 2.33, script 0.06) were on the
  wire to 6.6 s, its banner at 7.7; the data pack (4.95 MB) came over
  the wire 6.6-10.5 s, during the compile, was handed to the page at 15.3
  s, when the compile let the page's thread go, and Main waited 0.3 s for
  it; the rest of the parts (2.62 MB) came by 13.4 s and nothing waited.
  Warm, all of it from the cache by 0.9 s, the banner at 1.5. After the
  banner, cold and warm: the engine's own start 1.0 and 0.7 s, the
  compile 5.9 and 4.9, the catalogue 2.1 and 1.8, the interface 1.6 and
  1.0, the model 0.3, the frames to the bin usable 4.2 and 1.8 (SwiftShader
  compiles the first frame's shaders; a warm profile keeps them).
  A return after a release, the engine at `/e/<hash>/` against every file
  under `/b/<sha>/` (two releases of one export in each layout, served
  locally; `-- --after=../aaaaaaa/index.html`, three pairs at load 44-62,
  `bench/results/webstart10-2026-11-16/lever_after`): the bin usable
  19.7 to 14.9 s (x0.76, every pair 0.74-0.79), a phone's first frame 17.7
  to 13.2 s (x0.74), 16.87 to 9.91 MB, the banner at 2.0 s where it was
  5.7; returns within a release and first visits as before (warm x1.01;
  against live m304 at load 28-35, two pairs, `lever_live`: x1.02 cold,
  x0.99 warm, x0.99 a phone's first frame).
- `POST /api/account?op=fetch` (`api/_link.js`, urlfetch 2026-11-03) — a link
  fetched for the app in a browser, signed in: brickify `url=` and
  print_part `picture_url=` (`AppTools._fetch_through_site`). The page's
  connect-src names few hosts and most sites send no CORS headers, so a link
  came back "Could not fetch … (error 4)" from almost anywhere. http(s) on
  ports 80/443/8080/8443, no name and password, nothing of the person's sent
  on, a fixed User-Agent; every address of the host checked and the request
  made to the address checked (rebinding never reaches its second answer),
  each redirect (5 at most) checked again; no private, loopback, link-local,
  metadata, CGNAT, multicast or reserved address. What came back sniffed
  from its bytes: a picture or a 3D model Brickify reads, and an OBJ's .mtl
  or a glTF's .bin. At most 4 MB in 20 s, 60 an hour and 300 a day an
  account (may_act); every refusal a sentence ({error, why}). Served as
  octet-stream, nosniff, an attachment, sandboxed, and to the app's own page
  alone (no CORS). The log says the host, never the link.
  `python3 tools/minitest.py tests/test_link_fetch.py` (46: each refusal,
  a good picture, a rebinding name, the log); `[link]`
  (`tools/web/link_flow.mjs`) on a preview: over the connector, brickify
  from Wikimedia and from a site with no CORS, print_part from both, and a
  14 MB photograph refused in words.
- `POST /api/mcp` — the Claude connector relay: someone on a Claude plan adds
  Brickworks to Claude as a connector (claude.ai and the Claude apps, or
  `claude mcp add --transport http`), and asks Claude to build. **Two ways
  in** (2026-10-11): `https://brickworks.diy/api/mcp`, one address for
  everybody, which Claude signs in to with OAuth (`api/oauth.js`, see
  [account](account.md)) — each call then goes to that account's open tab on
  any device (`accountTabs`; which tab, exactly, is below; the handshake and
  tool list from that tab once it has said hello, else the tools of the app
  build the deployment serves, `tools/mcp_tools.json` put beside the function
  by `deploy.sh` (`ownTools`), with the guidance of a hello of that same list
  (`guidanceOf`, found by the `list` hash kept beside each hello, and never
  waited on past half a second: a lookup that fails or is slow leaves that
  handshake without guidance, not failed, 2026-11-10,
  `tests/test_relay_hello.py`), so Claude can add it before the app is opened; never
  another tab's list, which had been a test build's: 69 tools for 68,
  2026-10-29, `tests/test_relay_hello.py`) — and one tab's private
  address (`/api/mcp?t=<token>`), the way from 2026-10-09, still answered for
  everyone who added one (`oneTab`).
  **Several tabs, one account** (2026-10-13): each tab is a connector of its
  own (its token is kept in its own session, see [model-io](model-io.md), "a
  session per tab"; one token per browser had made a second tab take the
  connector from the first), registered with its short id and its model's name
  (`&tab=` on `op=hello`, `&model=` and `&used=` with `op=state` and
  `op=next`, the model as each answer left it from the answer's `_meta`;
  columns `tab`, `model`, `used_at` of `relay_tabs`). The relay answers two
  tools of its own beside the app's, and every tool of the app's takes one
  more argument (`toolsWithTabs`): `tabs` lists the open tabs (id, model, in
  view or not or paused, used how long ago, which one this session's calls go
  to); `select_tab` moves this session to another; `target` does one call in
  the tab named. With no choice, a session's first call went to the tab the
  person used most recently (the page counts presses and focus,
  `brickworksUsedAgo`; the desktop, the window having focus); since
  2026-10-17 that holds only with one tab open, and with several a change
  waits for a choice ("Two chats, two tabs", below). Once chosen the session
  stays there (`relay_picks`, keyed by the `Mcp-Session-Id` handed out at
  initialize, or by the connection for a client that sends none, for two
  hours), so the person clicking into another tab while Claude works does not
  split the work between two models. Every answer from a tab begins "Tab k7qd,
  “House”." and, when there are others, "2 other tabs are open; tabs lists
  them." A target no tab has, or a session's tab that has closed, is refused
  saying so with the open tabs listed, nothing done anywhere; told once, the
  session's next call goes to the tab used most recently, named.
  **`open a tab by link`** (2026-10-15, `src/boot/shell.html` `claimTab`):
  `/app?tab=<id>`, which Open in Brickworks in the model in Claude opens. Kept
  in this browser and not open, the page takes that session up (its model
  comes back); open in another tab of this browser, the page starts no engine,
  says "Your model is open in another Brickworks tab in this browser", and
  that tab is asked over `BroadcastChannel("brickworks-tabs")` to come forward
  (`window.focus()` where allowed; its title says "● Your model is here" at
  once and every other 600 ms for six seconds, a title the app sets meanwhile
  held and put back after: the app puts its own title back at every frame,
  which had cut each "here" to one frame, smalls7 2026-11-19); kept nowhere here (another computer), the link opens
  Brickworks as `/app` does. Prove it in a browser: open `/app`, read
  `window.brickworksTab`, open `/app?tab=<it>` in a second page of the same
  context — that page has `window.brickworksElsewhere` set and no engine, and
  the first page's title flips, each "here" lasting about 600 ms (a
  MutationObserver on `<title>` in the first page times it; one frame long
  means the app's title is cutting it again); close the first, reload the second, and it
  takes the same id. The relay
  tables are in `supabase/relay.sql` (applied 2026-10-13). `src/dev/tabs_probe.gd`
  proves it (below). With no `t` and no good token: 401 and a
  `WWW-Authenticate` naming the protected resource metadata. Claude
  is the client, on the person's own plan; Brickworks never sees a login, a
  Claude token or a key, and never calls a model — Anthropic's terms allow exactly
  this (a product may not offer Claude.ai login or route plan credentials;
  an end user using Anthropic's own apps is ordinary use). The function only
  carries JSON-RPC between Claude and the tab through `supabase/relay.sql`
  (rows keyed by the token's SHA-256, swept after ten minutes, row security on
  with no policies, public keys refused). The tab answers with
  `CommandSocket.answer_rpc`, the code behind the desktop's MCP port, so tools
  added later reach Claude unchanged.
  **A browser pauses a tab it is not showing, and the person is in claude.ai
  while Claude works.** Found on the first real use (2026-10-10), and again by
  the owner the same night: Claude said Brickworks was not connected while it
  was, and a tab brought back into view did not resume. Three causes, all
  fixed: the relay judged a tab open only by the app's own requests for work,
  so a tab building a large design, or just woken, was "not open" after 45 s;
  a tab out of view stopped the app, so every call failed; and a request for
  work in flight as the page slept never completed, so the woken tab stayed
  deaf. Now, while the connector is on, the page keeps the app running out of
  view (`ClaudeConnector._watch_the_page`): the engine asks the page for each
  frame, and out of view the page gives it one from a worker's clock — one at
  a time, 33 ms after the last has run (a clock that ticked regardless ran
  frames back to back and starved the replies carrying the answers). It does
  so too while the connector, as the tab starts, finds out whether Claude is
  connected and it should listen (`ClaudeConnector.resume`): a tab opened and
  left for claude.ai at once asked with no frames and was heard only once the
  person came back. `tools/web/hidden_start_flow.mjs` puts a tab out of view
  as it starts (`--hide=ui|model` at the app's boot mark, `--reload` for a tab
  that was on) and passes when a call is answered out of view; `--hide=start`
  fails by design, since out of view from the first byte no frame runs the
  engine's own start (a known gap, 2026-11-01). The same
  worker sends `op=state` every ten seconds, which also counts as seen, so the
  relay judges a tab by its page: alive is ready, in view or not; a page that
  stopped altogether is "paused" if it was out of view and "not open" if not,
  and a call nobody takes says so after 30 s instead of four minutes.
  **A working tab is busy, not closed** (bigedit, 2026-11-06): the Charger of
  design19 lost its build when its desktop tab, which then spoke only as it
  asked for work, held a job's 45 s poll, answered, and the session's next
  call a second later found its last word 48 s old and was told the tab had
  closed. Now an answer counts as seen (`op=answer` writes `seen_at`), the
  desktop window sends `op=state` every ten seconds too
  (`ClaudeConnector._say_alive`, `BEAT_MS`), and a tab in view silent over
  45 s is "quiet" (`stateOf`), listed "busy: not answered for 50 s": its call
  waits up to 30 s for it (`QUIET_WAIT_MS`) and is then told it is busy,
  nothing done, the chat kept in it. Closed is `op=close` or 3 min of silence
  (`TAB_LOST_MS`), and a closed tab's chat is told the model comes back from
  its autosave when the tab or the app is opened again (`KEPT_WORDS`).
  `tests/test_relay_busy.py` holds it on the real handler;
  `tools/bench/busy_tab.py --app=CHECKOUT --calls=FILE --stall` plays a
  session's calls through a local relay to a headless tab whose pictures
  never come (every edit a long job), reading `relay_tabs.seen_at` every half
  second, and fails on an answer saying closed, a silence of 15 s, a job that
  never said what it was doing, or an undo that does not take the last call
  back; `freeze_check.mjs --watch [--hide]` does the same for a browser tab. A
  request for work outstanding over 45 s is replaced (`STALLED_MS`). The tab
  still sends its initialize and tools/list answers when it switches on
  (`op=hello`) and the relay answers those itself; `op=close` goes by
  `sendBeacon`; a call taken and not answered is handed out again on the next
  ask; the newest page load to switch on (`&i=`) takes over and an older one
  gets 409. The address is kept with the tab's session (`ClaudeConnector._file`) and the
  connector resumes on load, so it is added to Claude once. The relay is the
  page's own site on the web, and on the desktop `Deployment.api_base()` — the
  live site or `BRICKWORKS_API`, the deployment the account signs in to (it was
  always the live site, so a desktop signed in to another deployment said
  hello to the live one with a session it could not know).
  **A connector belongs to an account** (2026-10-11): `op=hello` carries the
  session's access token (`ClaudeConnector._hello`, from `Account.access_token`)
  and is verified with `api/_auth.js` (Supabase's ES256 JWKS); without it, 401,
  and the tab switches off saying to sign in. The account becomes
  `relay_tabs.owner` (a column, `supabase/relay.sql`, applied to the live
  project 2026-10-11); an address another account owns gets 403, and the tab
  says to make a new address. `op=next` hands no work to a channel with no
  owner (401, and the tab says hello again), and a tab with no owner counts as
  closed to Claude, so rows from before the change read as switched off until
  a signed-in page switches them on. The tab resumes the connector only once
  somebody is signed in, and Sign out switches it off. The owner is what a
  call signed in to an account is routed by. **And it ends with that sign-in**
  (2026-11-18, smalls6): the hello's `session_id` is kept as
  `relay_tabs.session` (`supabase/relay_session.sql`, applied to the live
  project 2026-11-18; a hello whose token names none is 401), and once
  Supabase no longer has that session (Sign out everywhere, a sign-out on that
  device, the account deleted, or for an orangecheck session `sessionStanding`
  refusing it) the relay (`signedOut`, the same 5 s read as `api/_auth.js`)
  closes the tab, answers Claude's calls through the address with "Nothing was
  done: the person was signed out of Brickworks … switch the connector on
  there, under "Or with your Claude plan"" and queues nothing, passes on no
  answer that came after (or a call's wait ends at its next 5 s look), and
  answers the tab's `op=next` 401 (asked again every 5 s while it waits, so a
  waiting tab is told within about 10 s, not at the end of its 25 s), so the
  tab says hello again, which only a new sign-in passes. A row from before the column (no session) gets 401 "say
  hello again" and its hello writes it. It never fails open (s6review): the
  column is always read (no ask whether it is there), and a sign-in Supabase
  cannot be asked about (`rpc/oc_session_of` failing or over 3 s, twice) refuses the
  call for now, "Nothing was done: Brickworks could not check just now …",
  passes on no answer, hands the tab nothing (`op=next` 503, the tab asks
  again still on) and closes nothing. An account's ended tabs are set aside
  before one is chosen, so a call goes to a tab of the account still signed
  in; one named, or the chat's own, is told it was signed out. Before: a tab switched on before Sign out everywhere served its
  address for as long as the page stayed open (live, 18 of 18 calls in the
  20 s after). `tests/test_relay_signed_out.py` (the handler over the
  stand-in); on a deployment, with `.env` sourced, from a worktree: `node
  bench/results/smalls6-2026-11-18/relay/relay_signout.mjs <preview>` (a
  throwaway signed in, a stand-in tab, `admin_sign_out`, a call every ~1 s for
  20 s: none reaches the tab after 5 s, the tab's next 401 within 11 s, its old hello 401,
  and a new sign-in's hello on the same address answered). Prove it: `node
  tools/web/relay_server.mjs 8790` (the real handlers, real queue, needs
  `.env`; it serves every route in `api/`) and `godot --headless --path .
  --script src/dev/connector_probe.gd -- 8790`: refused signed out (by the app
  and by the relay: hello without a token or with a made-up one 401, next for
  a tab that never said hello 401), signed in and switched on with the owner
  recorded, handshake, takeover, another account's hello 403, out of view and
  alive (answers), busy past the relay's patience with its page alive (not
  called closed — the owner's bug), a page frozen out of view (told paused, in
  under a minute), dropped and re-taken, closed, and off after Sign out; then the same through
  the account's address — Claude signed in with OAuth as the probe's account
  (registration, a code approved with the session, PKCE, tokens), its calls
  answered by the app's own tab with no address of the tab's ever given to
  Claude, a call told no tab is open once the tab is off, and refused after
  Disconnect. `tools/web/oauth_probe.mjs` covers the OAuth endpoints
  ([account](account.md)).
  **`tabs probe`** (`src/dev/tabs_probe.gd`, the same relay and `.env`, `--
  8790`): one throwaway account with three tabs open in one process (three of
  the app's own connectors, each with its own world, assistant, answering
  socket, tab id and model: House, Castle, Lighthouse) and Claude signed in
  with OAuth. All three switch on, none taking another's place; initialize
  hands out an `Mcp-Session-Id`; the tool list has `tabs` and `select_tab`
  and every app tool takes `target`; `tabs` lists the three with their
  models and says a first call goes to the tab used last (the probe says each
  tab's use as its page would, `op=state&used=`); the first call goes there
  and names it, and the session stays there when the person clicks into
  another; an edit with `target` lands in the house alone, read back from
  every tab's world and over the relay; a target no tab has is refused;
  `select_tab` moves the session; a second session keeps its own choice; and
  the lighthouse's tab switched off mid-session makes the next call say it has
  closed, with nothing done anywhere, and the call after go to the tab used
  last, named. Against the relay of before (`api/` as it was at cc5294e,
  served by that commit's `relay_server.mjs`, 2026-10-13) 25 of its 31 checks
  fail: no session id, no tabs tool, no names in the answers, and the edit
  meant for the house landed in the lighthouse. A headless app says nothing
  of being used (`ClaudeConnector._used_ago` is -1: a headless window claims
  focus, and every tab then looked used just now). A tab's long poll that
  takes a call as its page closes hands it back (`nextForTab`), and a call
  waiting on a tab that has said it closed is answered at once, not after
  four minutes. Real Claude Code went through the private address
  first (2026-10-09): `claude -p` with
  `--mcp-config` naming the address (type http), `--strict-mcp-config` and
  `--tools ""`, asked for a 2x4 brick's part number, initialized, listed,
  called `search_parts` in the tab and answered 3001. On a deployment,
  `tools/web/connector_flow.mjs` does it for the private address, as a person and as Claude: Private address, its switch
  and Copy in a real browser, the address off the clipboard, then initialize,
  tools/list and real calls through the deployed relay; then the page out of
  view with its frames stopped (a browser driven from a test never hides a
  page — Playwright launches Chromium never to — so an init script gates
  requestAnimationFrame the way a hidden tab's browser does; faked with
  document.hidden alone it passed while the real thing failed): a search and
  a design answered out of view, still answering after more than a minute,
  and at once back in view; then a reload, after which the same address
  answers with nothing pressed. Against the build before the fix it fails all
  four out-of-view checks.
- **Two chats, two tabs** (2026-10-17, `api/mcp.js` "Two chats, two tabs";
  `docs/CONNECTING.md` "Several tabs"). A chat that has chosen no tab, with
  several open, is answered "Nothing was done: 2 Brickworks tabs are open and
  this chat has not chosen one" before its first change, with the tabs, which
  chat holds each and for how long, and how to choose; a look (`readOnlyHint`
  in the tab's list, or the viewer's own) goes ahead in the most recent tab no
  other chat holds and says so, binding nothing. One tab open: it works there.
  `select_tab` and `target` take an id or a model's name ("the castle tab":
  `plain`, `named`; two matches are listed, never guessed), and a target binds
  a chat that had not chosen. Each chat's pick keeps `called_at`, `did` and
  `moved_at` (`relay_picks`, `supabase/relay.sql`, additive); a chat holds its
  tab for 10 min after its last call (`HELD_MS`; 30 until mcpreach2, when
  each resumed `claude -p` turn of a walk was still "working" half an hour on,
  and the window's `ClaudeConnector.HELD_S` the same). The tab is told its chats
  (`brickworks/chats`, sent when one chooses or leaves it; the chat on each
  call's `_meta` as `brickworks/chat`; `op=chats` as it switches on), and
  `op=keep&chat=` moves every other chat off: the other's next untargeted call
  is answered "The person moved this chat off tab …", nothing done, until it
  chooses. An answer in a tab another chat has called in since this chat
  began says "Careful: another chat has been working in it…, on this same
  model since this chat began; the tab shows both chats" ("N other chats …,
  the first for …", "every chat" for more; the time the longest there's).
  One heard from only before this chat began may be its own earlier self (a
  resumed Claude Code chat is a new session, and nothing says so), so it is
  not counted: "Before this chat's first call here, another chat called in
  this tab, last heard …; none has called since", and that if this
  conversation called Brickworks earlier that was its own call (`header`, `quietWords`;
  `python3 tools/minitest.py "$PWD/tests/test_relay_chats.py"` holds the
  words to fabricated picks, mcpreach2). With more than one tab open, `select_tab`'s answer
  and `target`'s description ask Claude to pass `target` on every call
  (`SAY_TARGET`): claude.ai is reported to reuse one `Mcp-Session-Id` across
  chats, and two chats on one key are one chat here. Real Claude Code
  (`claude -p` with `--mcp-config` naming the local relay and a token,
  `--tools ""`, two at once, each told one stand-in tab's first message and to
  add a brick) called `select_tab` with its tab's id, then targeted every
  call, each building only in its own tab (2026-10-17; the run's log is in
  `bench/results/tabpair-2026-10-17/claude_pair2`). Undo per chat: a step is the
  person's unless a session's own code kept it. CommandSocket runs each call's tool
  inside `Builder.by_wait` as an intent begun for `CommandSocket.actor_of(chat,
  connection)` (`Builder.begin`) and hands that intent to the call itself
  (`AppTools.run(..., by)`, `Assistant.use_tool(..., by)`, `_run_own(..., by)`); a tool
  carries it (`Builder.carry` at its entry, before any wait) to the step it keeps after
  waiting (`Builder.by(by, ...)`: each AppTools tool, `GrabDrag.for_session`,
  `EditVerbs.press`, `Working.attend`, `MotionPlayer.pace`, the Assistant's tools; the
  panel's run begins it once as Send is pressed, `Assistant._run`, the person's ""). No
  shared member says who acts, so a
  call not queued (save, review, clear) running beside another cannot change whose a
  step is (`savereview4_attack_probe` F1/F3). Such a step holds `by` (`Builder.BY`), and
  nothing is read off the clock. A call's own change with no step of its own is kept by
  number (`ClaudeStep.record(..., pair = false)`): a re-lay it asked for comes back
  under its old number on Undo (`copyfaults_probe` twin_relaid). The `undo` tool takes back only this chat's steps and
  stops at another chat's, saying so (`AppTools._undo`), and at one with no `by`, the
  person's own, made at any time, the call's own time too (`saved_without_attack_probe`
  C1: "is the person's own, made in the tab, so it was left"; `savereview3_attack_probe`,
  `savereview3b_attack_probe`, `savereview2_attack_probe`). A call's own steps fold into
  one, and a person's step kept between stays where it was (`Builder.fold_since`).
  A call's or a run's step holds only what its own code changed, never the model's
  difference over the time it worked: the world notes each part a maker's code puts
  down, takes off, moves or paints inside `Builder.by` in that maker's ledger
  (`BrickWorld.Ledger`, `BrickWorld._ledger_note`, opened by `ClaudeStep.mark`), and
  the step is made from it part by part (`ClaudeStep.steps_of`). Code that names no
  maker (the person by hand, an Open, Together) is noted in none. So a chat's
  review_model, save_model or clear_model while the person's panel design lays its
  576 parts keeps none of them, and another chat's design beside a review stays its
  own (savereview5 F1: a review took 916). A clear during a design starts the design's
  ledger again, so what it lays after the clear is in its step, never in none
  (`BrickWorld.clear`; F2). A feature or surface piece's parts are the ones its own
  edit laid (`Ledger.laid`, `FeaturePass.lay`, `SurfacePass._edit`). A tool that puts
  parts down after a wait names its caller as it does (`FigureTool.add`'s figure:
  unnamed, add_minifig's parts were in no step, `claude_undo_probe`).
  `savereview5_attack_probe` (headless, API stand-in on 13080-13089;
  `--sr5=pr,ps,pc,cr,cc`): pr/ps/pc the person's panel design beside their chat's
  review, save and clear; cr/cc a chat's design beside another chat's review and
  clear. Each says every designed part standing is in a step and the other's undo
  takes none of them.
  A run's maker has one source, the ledger its mark opened: `Assistant._run_by` reads
  `_run_ledger.by` and nothing sets it; `choose_sketch` hands its mark to `_start`, and
  every caller of `_start` names its maker at its own entry. Read from `Builder.acting`
  after a wait it was "", and a design from a sketch the chat chose, once putting the
  sketch down waited for a part (the web), was in no step (savereview6 F1). A run or a
  call that keeps a step is at work as its maker while it runs (`BrickWorld.at_work`,
  from `Assistant._busy` and `CommandSocket._working`); a change named as a maker at
  work with no ledger of theirs open is counted (`BrickWorld.in_no_step`) and said as
  `IN NO STEP:` (push_error), which `tools/probe.sh` fails any probe on.
  `savereview6_attack_probe` (headless, API stand-in on 13160-13164;
  `--sr6=skc,skp,skw,skf,stop,nos`, also skb, skbp, ord): a sketch chosen by the chat
  (skc), the person (skp), after a frame (skw), with a part fetched first (skf); the
  person's Ctrl+Z takes every part; `nos` makes the tripwire go off on purpose and
  sees it counted.
- `this tab and its claude chats` (`src/ui/claude_tab_view.gd`, in Account's
  Your AI part and the assistant panel's "Connect your AI"; the
  toolbar's line from `ClaudeTabView.badge`, `ModelBar.show_claude_tab`):
  "This tab is k7qd (“Castle”). Say it to Claude to work here." (to the
  assistant chosen in Connect your AI, from 2026-11-02); "No chat is working
  in this tab." / "A Claude chat is working here: since 14:05,
  last: changed the model at 14:07." (a time of day, so nothing on it runs on
  a timer: `chat_probe`) / "2 Claude chats are working in this
  tab…" with Keep this one beside each (`ClaudeConnector.keep_chat`). New chat
  for this tab opens `https://claude.ai/new?q=` with
  `ClaudeConnector.first_message` ("Use my Brickworks tab k7qd (“Castle”) for
  this chat."), and copies it; the Claude app `claude://claude.ai/new?q=`
  (followed in place on the web, so no empty tab is left); Claude Code
  `claude-cli://open?q=` and the command line `claude "…"` to copy. The
  toolbar reads `Tab k7qd`, `Claude working · tab k7qd` or `2 Claude chats ·
  tab k7qd`, and opens Account. Each chat is named for whoever the relay
  says calls (`_meta["brickworks/who"]`): `ChatGPT working · tab k7qd`, "A
  ChatGPT chat is working here", and `2 chats · tab k7qd` with each row
  "ChatGPT, since …" when two apps share it (`connect_any_probe`). The page says it all in
  `window.brickworksClaude` (`tab`, `chats`, `badge`, `account_says`,
  `first_message`, `opened`).
- `two chats probe` (`tools/web/tabpair_probe.mjs`, `--url=` a local relay or
  a preview): two stand-in tabs (the relay's side of a tab only) and six
  sessions: a new chat stopped before its first change with
  neither tab asked anything, a look made and binding nothing, `select_tab
  "the castle tab"`, a target by id binding chat B, chat C told "Careful" in
  the held castle, the castle hearing two chats (`op=chats` and
  `brickworks/chats`), `op=keep` moving C off and C told so twice with the
  castle asked nothing, `select_tab "cast"` matching two and choosing
  neither, and two chats on one session each landing in its own tab by
  `target`; then a resumed chat (a new session, as Claude Code makes one on
  `--resume`) stopped and told it is a new chat here that cannot undo what it
  did before, as chat B's first choice is and chat A's, the account's first,
  is not, and `server/discover` answered "method not found" by the relay
  with no tab asked. Then a tab that has closed stays closed (2026-10-29,
  relay338): an ask for work that reaches the relay after the close (a long
  poll still on its way as the page went) is answered 401, say hello again,
  and opens nothing; the tab is not listed, and its fresh hello lists it
  again. It used to mark the tab open, and a chat's next call waited on a
  gone tab or was asked to choose between two; against that relay those two
  checks fail. 41 checks, seconds; deletes its throwaway account.
- `relay timing` (`tools/web/relay_timing.mjs`, `--url=` a local relay or a
  preview, `--rounds=4`): what a call through the relay costs when the tab
  answers at once. A throwaway account (deleted at the end), a stand-in tab
  saying hello with the app's real 248 KB tool list, Claude signed in with
  OAuth; tabs, search_parts, edit_model and look_at_model each round, the
  first round a warm-up; median and p90 from Claude's side. A measure with
  no verdict. The relay's per-call cost (2026-10-29, relay338): a call's
  reads go out together, beside the token's check once this instance knows
  whose the token is (`owners`); the call is queued with its bookkeeping
  writes beside it; the answer is taken and deleted in one step; and each
  side naps on a wake (`nap`/`wake` in api/mcp.js), so one instance serving
  both hands each over at once, else Claude's call looks from 40 ms up to
  350 ms and the tab's ask for work every 350 ms, or every 100 ms while it
  answered a call in the last minute (`relay_tabs.answered_at`,
  `supabase/relay_cost.sql`). A call reads which tools its tab serves from
  the tab's row (`relay_tabs.list`, written beside the hello, nulled by a
  trigger when a hello is written without it), not the 248 KB hello. Both
  columns only once that file is applied: whether they are there is asked
  once an instance (`columns()`), and again a minute after a no, so until
  then the relay runs as it did without them. The same answers: 42 of 42
  identical to the relay before, for a scripted 40 calls with the headless
  app as the tab.
- `a request asked of the page` (`src/net/page_fetch.gd`, `PageFetch.ask`):
  every request the app makes of a server but Together's and a part's
  (which ask the page their own way) and the few kept by
  `tests/test_page_fetch.py`, which fails on any other HTTPRequest or
  HTTPClient under `src/`: made (`.new()`, `ClassDB.instantiate`), named
  (a type, an alias), a node in a scene, or handed out by a kept file
  (only `RESULT_*` and `METHOD_*` may be named anywhere). In a browser the page's own fetch is asked at once and its
  answer handed back from the page's callback between frames, so a request
  waits for no frame; an HTTPRequest is polled once a frame and took one
  frame per state (resolving, connecting, then the fetch) and two or three
  more to read its answer. Off the web it is an HTTPRequest. Same
  `[result, code, headers, body]` as `request_completed`, a timeout, a
  most-bytes limit, and `PageFetch.cancel(tag)`, whose asker wakes after
  it returns. Sent as the engine's fetch sent it: the body handed over as
  an argument, not escaped into a script (6 MB held the asking frame 198
  ms, from 370, on a loaded box), its UTF-8 bytes or none, so no
  Content-Type the app did not give; headers as pairs, so one given twice goes twice; a refused
  or offline fetch `RESULT_CONNECTION_ERROR` (ffreview's rig, 2026-11-14,
  `bench/results/ffreview-2026-11-14/rig`).
- `ask to leave timing` (`tools/web/framefetch_flow.mjs`, `--url=` a local
  relay run with `--arrivals`, `--busy=250`, `--rounds=8`): how long a send
  waits in the tab before it leaves, with every frame made 250 ms long by
  work added after the app's own (a software-drawn or phone frame). The
  page notes when each send was asked (`window.brickworksSends`, from
  `PageFetch.asked` and `Together._ask_page`), the relay when it came
  (`/__arrived`); Together's place and chat sends, then a Claude call
  (`gallery`) and its `/api/people` fetch, op=answer and op=next. Fails on
  any path whose p95 is half a frame or more. 2026-11-14 (framefetch), 250
  ms frames: pre261 with the old harness 254-282 ms for Together's sends,
  510 for op=answer, 780 for op=next and the gallery's fetch, all red. Two
  causes: the checks' own `context.route` held every request of the page
  to the frame's end (Playwright's Fetch domain waits for the renderer's
  requestWillBeSent, sent as the task ends), now `pageRoute`
  (`tools/web/page_routes.mjs`) on the patterns it fulfils only; and each
  HTTPRequest state took a frame, now `PageFetch`. After both: 2-5 ms,
  5-16, 2-7 and 2-9, all green, and a call as Claude saw it from a p50 of
  4934 ms to 2396. A check that routes requests itself still holds them
  all (Playwright's routes stop every request): its first route hands
  `pageRoute`'s over as Playwright routes beneath its own, so fetch_retry
  still cuts a part before the mirror answers it. `pageRoute` stops them
  on a session of the whole browser, so a tab the page opens is stopped
  from its first request (a page's own session joined too late for a
  popup's first two), and each page of a routed context keeps no HTTP
  cache, as under a Playwright route.
- `two windows probe` (`src/dev/tabpair_probe.gd -- 8790`): the desktop's side
  — two windows as two of the app's connectors in one process, each with its
  own world and socket and a fresh `TabSession` id: the three links and the
  command line name the window; a chat stopped, chat A in the castle by name
  and chat B in the truck by id, each model alone growing; each connector
  hears its chat and `ClaudeTabView.badge` says so; a third chat makes two,
  `keep_chat` moves it off, its next call changes nothing. 19 checks.
- `two chats browser flow` (`tools/web/tabpair_flow.mjs`): the app in two
  Chromium tabs of one throwaway account (house renamed Pair Castle, kart
  renamed Pair Truck), Claude signed in with OAuth, three sessions. Each
  toolbar reads `Tab <id>`; chat A's first change is stopped and neither model
  changes; Account's New chat for this tab in each tab opens
  `claude.ai/new?q=` (claude.ai is routed to a stub page, so no test reaches
  it) with that tab's first message, and the Claude app's and Claude Code's
  links name it, the page staying put; A chooses "the pair castle tab", B
  reads the truck's id off its first message and targets it, each change
  landing in its own page alone; each tab's toolbar and Account then name its
  one chat; C chooses the castle, whose toolbar says 2 Claude chats, C's
  `undo` leaves A's change standing, Keep this one beside A is pressed in
  Account, and C's next call is told it was moved
  off with the castle unchanged, A building on. Pictures `1_castle.png`,
  `1_truck.png`, `2_two_chats.png`, `3_kept.png`. In
  `tools/release/preview_checks.sh` as `tabpair` and `tabpair_probe`; both
  passed on preview brickworks-otcd0v1a2 (2026-10-17), with `tabs`,
  `list_changed` and `oauth`. And by real Claude in real tabs: on that
  preview, two tabs (Castle, Fire Truck) each pressed New chat for this tab,
  and two `claude -p` sessions run at once were each given its tab's first
  message and asked for a brick: each called `select_tab` with its own id,
  targeted every call after, and built in its own model alone (71→72,
  44→45), each toolbar reading `Claude working · tab <its id>`
  (`bench/results/tabpair-2026-10-17/claude_tabs`).
- `two real chats walk` (`tools/web/tabwalk_flow.mjs`, local only: it spends
  the Claude plan for about 15 minutes, marked so in `preview_checks.sh`).
  Start a local relay with the web export (`node --env-file=.env
  tools/web/relay_server.mjs 8920 --static=build/web`), then `node
  --env-file=.env tools/web/tabwalk_flow.mjs --url=http://127.0.0.1:8920/app
  --out=DIR`. One Chromium, one throwaway account with Claude Code signed in
  by OAuth; tab A emptied by File > New, tab B by File > New tab; each tab's
  New chat for this tab gives the first message. Two `claude -p` sessions on
  the subscription (stream-json in and out, Brickworks their only tools) are
  sent "<first message> Build a small house" and "... a small car" at once,
  then "change one small thing", then "Undo that change"; a third, told no
  tab, "Add a tree to my Brickworks model", then "The house tab." Checks:
  every answer each chat got names its own tab and never the other's; each
  tab's toolbar says one chat, different chats; both undos leave the stored
  model's parts as built; the third chat changes nothing and asks; the tree
  lands in A only, whose toolbar then says `2 Claude chats`; both tabs
  reloaded keep every part shown. Transcripts `chat1_house.jsonl`,
  `chat2_car.jsonl`, `chat3_tree.jsonl`, pictures `<stage>_<tab>.png` (and
  `_account.png`), `stages.json`. The first walk (2026-10-19) found a
  minifigure Claude stood up lost on reload (`CommandSocket.model_changed`).
- `progress check` (`tools/web/progress_check.mjs`, 2026-10-12): presses each
  slow thing in Chromium on SwiftShader and times it against the press's own
  time in the page. Judged, as the app's own work on a CPU (each engine
  frame and input handler's `tdur` in Chrome's trace, found by a stamp of
  the page's clock; 2026-10-22, since by the page's clock m145 and m146
  both failed at load 26-52): `said`, its work from the press through the
  frame the status bar's bar (`Working`) was begun in (`window.brickworksWork`'s
  first drawing less its `ms`), and `own`, its longest piece of work in one
  go (a press can be handled outside a frame, and Timeline's was). Said and
  not judged: `heard`, how long before the bar was drawn by the page's clock
  (a build without the bar is read by its page state, polled, and marked ~;
  on a busy box that frame waits seconds on the software drawing before it),
  `own`'s page-clock figure less WebGL or the slowest frame by the app's own
  clock (`brickworksState.slow`, labelled with what `Working` said), the
  longest engine frame callback (as `render_open_check` times them, WebGL
  calls included) and the longest the page ran no timer; the total; and that
  the bar is gone.
  That last is why the bar is not redrawn until the card has drawn its last
  change (`GpuFence`): every 250 ms regardless, as first written, Orthanc's
  timeline took 77 s instead of 8, software drawings of the whole tower
  queued up behind each other. The parts bin is timed until the page has gone
  quiet after it, since it opens at once and then draws its pictures (the
  quiet is the engine's frames, not the pictures: with them read back after
  the card's fence the next press can come while the bin is still drawing,
  and its bar then waits for the card too). Each time a picture read back
  holds the drawing (`GpuFence.finished`), the page is told when and for how
  long (`window.brickworksHolds`, [engine ms, ms held], the last 200): the
  parts bin's previews are drawn a screenful a frame
  (`PartThumbnails.STAGES`, 32), and after Orthanc opens in Chromium on
  SwiftShader at load 40, where a frame of it takes the card 12 to 14 s, the
  drawing was held until 53 s after the open eight at a time, and is until
  23 s (fences timed in the page, 2026-10-15). Each hold is one frame of the
  whole model drawn in software: a preview is drawn in a frame of the
  window. A first visit's car: the parts bin's first open,
  Instructions, Render, LEGO Art's Build of art_flow's galaxy at 48 across,
  Brickify of the bunny; then Orthanc opened from a file: Timeline, Save
  (the toolbar's), File > Export > LDraw (typed into the menus, as a person
  finds them; a space in a menu presses the item it is on, so only words), the toolbar's Select by > Same colour from one part, Shift-M Mirror
  and Shift-E of all of it, Tools > Check stability, Delete of all of it,
  Undo, and New's "Save, then start new" (`brickworksControls.new_save`; the
  owner's freeze, 2026-10-13; a build without that control is not
  measured, and plain New is then, as `--only=new` asks). The commands after
  Timeline are the ones `src/dev/command_probe.gd` found holding the window
  longest. Fails when one that should show the bar does not, or does over
  `--said` ms (150, `Working.SAY_FIRST_MS`) of its own work first, when
  Timeline, the booklet, Art or Brickify has work of its own over `--budget`
  ms (300) in one go, or a bar is left up. Six runs of m145's and m146's
  builds at load 26-52 did at most 82 ms before a bar and 241 ms in one go;
  CPU time stops growing with the load once all 24 threads are busy. An
  Export that worked out its file before beginning its bar failed with
  6,970 ms before it.
  `--model=FILE --parts=N` opens FILE (N parts) where Orthanc is opened:
  with `--only=timeline` and a model whose author's steps are taken out, the
  timeline's total is the planner's time in the browser
  (`Instructions.plan_paced`; planspeed, 2026-10-17, 76161 without its
  `STEP` lines, `bench/results/planspeed-2026-10-17/`).
  What the long frames at a job's end were, which no timer had caught
  (2026-10-15): Brickify put the whole bunny down in its last frame (its
  slice was asked before each part but spent only by putting them down); the
  hover asked whether a 170-part Brick Art panel under the pointer was a
  figure and threw the answer away (`Builder.takes`), the first such question
  building the figures' index in one go (`Minifig.index_paced` now, for the
  Timeline); and Brickify's bar came a second late because the pointer leaving
  a part let go of the outline's window-sized render targets in the frame of
  the press, and a browser waits for the card to finish before it makes new
  ones. `SelectionOutline._size_targets` now tells the RenderingServer a size
  of nothing, which frees them and makes none; let go of four seconds later
  instead, it was a frame drawn for nothing that held Mirror's press 2.7 to
  10.8 s on Orthanc (`outline_probe` checks the memory goes at once and no
  frame is drawn after). A frame
  that waits in WebGL is named by the call it waited in: wrap the context's
  methods and sum by name, as `instrument()` does by frame; `checkFramebufferStatus`
  is a render target made. `--report-only` prints
  the table for a build from before. Leaves `progress.json` and a picture
  after each press in `--out` (shots/progress).
- `GET/POST /api/share` (`api/share.js`, `supabase/shared_models.sql`, applied
  to the live project 2026-10-12): a model shared by link (2026-10-12). POST
  with a session publishes `{name, author?, model, image?, id?}` and answers
  `{id, url: <origin>/m/<id>, image, viewer, embed, parts}` (201; 200 and the
  same id when `id` is the caller's own, which also republishes a link taken
  down). Checked at the edge before anything is counted or stored: LDraw text
  only (every line one of the six line types and well formed, no control
  characters, at least one part, no sub-model inside itself), at most 2 MB
  (413), a PNG picture of at most 600 KB, a name; the part count is the
  server's own, through sub-models (`.dat` sections are parts, and so is a
  sub-model of nothing but one flexible part's segments, `FLEX_PIECES`, as the
  parts list counts it; `inventory_probe` runs `checkModel` on a file the app
  wrote). Refusals 415
  with the line that failed, 403 for another account's link, 404 for none, 401
  signed out, 429 past 20 publishes an hour or 60 a day for one account
  (`may_publish`, counted in Postgres). `POST ?op=unpublish&id=` (the owner):
  the row stays, unpublished, and both files are deleted. `GET ?id=` is the
  viewer's one request (name, author, parts and the `.mpd`, `no-store`); 410
  `unpublished: true` once taken down, 404 for a link that never was. `GET
  ?op=mine` (session): the account's links, and `credit`, whom Show who made
  it credits (`{name, handle}` of their profile shown in public, or null),
  which the app's Share panel offers. A credit is the profile: published by
  an account with one, `author` is kept as the profile's name whatever was
  sent; with none, a name made from the sign-in address (the app before
  m157 offered "Delivered+walk 180 Web") is refused 422. Every page and
  answer says the credit by the profile's current name (`creditName`): the
  licence line with its `@handle` link, the description, the JSON-LD author
  with the profile's url, the embed card and the viewer's `author`. `/m/<id>` (`op=page`) is the
  link's page: og/twitter tags (title, the part count and author, the picture),
  the picture and the way in, and `web/share-page.js` sends a person straight
  on to `/app?view=<id>`; its own CSP, not frameable. `/m/<id>.png`
  (`op=image`): the picture the app rendered, `Cross-Origin-Resource-Policy:
  cross-origin`. `/m/<id>.cutout.png` (`op=cutout`, 2026-10-24, docs/SOCIAL.md
  U15): the same with nothing behind the model, posted as `cutout`, which the
  page's picture shows on `--picture-ground`; the PNG itself for a model
  published without one (an app before, or every model before that day), and
  `/m/<id>/v/<n>.cutout.png` a version's, copied to `<id>.v<n>.cutout.png` on
  a republish, deleted with the rest; a republish with none deletes the old
  one. `made_with` (U16, `supabase/made_with.sql`, the server's alone): hand,
  assistant or brickify, as the app says (400 for anything else), kept by a
  PATCH of its own that never stops the publish (nothing before the file is
  applied) and answered as `made_with`; not said, it stays as it was.
  `share_probe` checks both. `made_with_shown` (2026-11-23, the owner: not
  "unless a user wants to share it that way"; `supabase/made_with_shown.sql`,
  false for every model): whether its owner chose to say how it was made,
  true or false on a publish (400 otherwise; not said, kept as it was), and
  `?op=made&id=X` the owner's own GET `{made_with, way, by, made_with_shown,
  ready}` and POST `{shown}`. Until it is true nothing public says it:
  `web/card.js madePublic` takes `made_with` and the `ai-designed`/`brickify`
  tags off in `cardOf`, `modelPage` (its fact, its tags, its keywords,
  similar models) and the viewer's JSON (`publishedRow` reads the column
  where it is, and without it before the file); the feed's way pill is only
  Designed with the assistant or Made with Brickify, shown (no Built by
  hand, which would tell the rest apart); Made's With the assistant and
  `tag=ai-designed` list only shown models (gallery_models, and the API
  drops a row not shown), Hand-built every other; With the assistant is
  offered in Made only while a public model is shown (`madesOffered`,
  asked of gallery_models, kept 5 minutes apart for test models), so it
  never leads to an empty list; `gallery_flow` checks it offered over the
  stand-in crowd's seeded shown tenth and lists none of the rest. A search
  never finds a model by those two tags unless shown
  (`supabase/search_shown.sql`: directory_models and gallery_models recheck
  a hidden row's words without them; dry run `tools/search_shown_try.sql`,
  "ai-designed" finds the shown try model alone, 19 hidden live models
  before, 0 after; `sql_compare` 17/17). A challenge's track is
  the entrant's own and unchanged. `node tools/web/made_shown_check.mjs`
  (stand-in, no browser: HouseMod01 tagged and not shown, HouseMod02
  shown; 5 FAIL on base 919471139). The owner's choice on the model page
  (web/model-page.js `madeChoice`): signed in as its owner, More has **Say
  it was made with the assistant** (Brickify's: **with Brickify**), or
  **Stop saying it...** once shown, from `?op=made` (none for a hand-built
  model, or before the column); pressed, it POSTs `{shown}` and puts the
  page's `li.pill.made` fact in or takes it out at once. On the real
  functions and database: `node tools/web/made_shown_relay.mjs
  --url=<a local relay_server.mjs>` (a run's own throwaway publishes as the
  app does for Claude's model, a stranger reads its page and JSON, its owner
  shows it and takes it back; 7 ok on 11-23 once the SQL was applied). Every answer here was `no-cache` or `no-store` until the directory (now `SHARED_CACHE`, below): the picture was
  `public, max-age=60` until the probe on a preview found Vercel's CDN still
  serving it after the model was taken down. `/m/<id>/embed` (`op=embed`): a card for an iframe
  (`frame-ancestors *`) whose links each open a tab — the threaded engine
  cannot run in somebody else's page, which cannot be cross-origin isolated:
  its picture and name the model's page, **Build it** (`.cta.small`) the
  guided build at step 1 (`/app?view=<id>&build`, as the page's Build it),
  and View in 3D a quiet `a.link` to the viewer, hidden in a frame under
  400 px. The picture stands on `--picture-ground`, as a card's frame does,
  and a line parts it from the bar. `model_page_flow` step 15 holds the links at 560 px and the bar
  whole at 340 px; `share_probe` the links in the markup.
  **Who can do what:** a visitor's read asks, as the server, for a published
  row's public columns alone (`api/share.js` `publishedRow`; until oc205 it
  went through the publishable key and `shared_models_read_published`, and
  `supabase/no_client_access_models.sql` takes that away once oc205's release
  is live: the key a page holds then reaches nothing in the database,
  `supabase/no_client_access.sql`); the bucket `shared-models` is private with no policies, and the
  function reads a file with the secret key only after that read; every write
  is the function's, after the session is verified and the row found to be the
  caller's. Rows (and the publish log) go with the account. Its files cannot
  (Supabase refuses to delete storage objects from SQL), so Vercel's cron calls
  `/api/share/sweep` (`op=sweep`) at 04:17 UTC daily with `CRON_SECRET`, and it
  removes every file an hour old or more that no published row owns, and
  every `build-photos` file (a photo or its card copy) whose id has no row
  or a removed one (`api/_builds.js` `sweepPhotos`, a failure logged,
  `photos` in its answer). Unasked, neither takes more than a quarter of
  what it looked at (four files at least): rows read back empty would
  otherwise delete every file, so such a run removes none, logs `sweep:
  models' files held: ...` or `sweep: build photos held: ...`, and says
  `held` in its answer (`api/_cron.js` `sweepHeld`;
  `tests/test_gallery_builds.py`
  `test_a_sweep_that_would_take_most_of_what_it_saw_takes_nothing`).
  A model's row deleted, however (an account's deletion, every check's
  throwaway), leaves its link in `shared_models_gone` (`supabase/models_gone.sql`,
  applied 2026-11-22: an after-delete trigger, RLS on, service role only):
  those links' files go whatever their number, outside the quarter, and the
  notes are pruned after 7 days (`test_a_deleted_links_files_go_however_many`).
  An account's own deletion removes its models' files at once (`api/_erase.js`
  `modelFilesGone`; `tests/test_account_erase.py`).
  `?only=<id,...>&photos=<id,...>` scopes it to those models' and photos'
  files alone, all of them (views, `act_log` and uploads left for the
  cron): a hand-run check always scopes it, never the whole sweep.
  **The gallery** (2026-10-13, `supabase/gallery.sql`, applied to the live
  project that day with `tools/apply_sql.mjs`: columns `listed` boolean not
  null default false, `listed_at`, `remixed_from` → `shared_models(id)` on
  delete set null, `barred` boolean not null default false; select granted on
  the first three to `anon` and `authenticated`, never `barred`; index
  `shared_models_gallery` on `(listed_at desc, id desc) where listed and
  published`; table `share_listings` and `may_list` (6 an hour, 20 a day,
  `service_role` only), as `share_publishes` and `may_publish`; no existing row
  changed). The POST also takes `listed` (true or false, else 400) and
  `remixed_from` (a link's id, else 400; one that is not there is stored as
  none; once said it is kept on a republish that does not say), and answers
  `listed`, `remixed_from` and `gallery`. Going into the gallery is counted
  (429 past the limit, before the publish is), staying in it is not;
  unpublishing takes a model out of it. `GET ?op=list&page=1..400` (400
  otherwise): the listed, published rows through the publishable key, newest
  listed first, 24 a page and `more`, each `{id, name, author, parts,
  listed_at, url, image}` (`image` null with no picture), `no-cache` then (`SHARED_CACHE` since the directory). `/m/<id>`
  says "Remixed from <a href=/m/X>title</a>" while X is published, and `GET
  ?id=` gives `remixed_from: {id, name, url}`. The site's owner takes a model
  out (`POST /api/admin?op=unlist&id=`, [account](account.md)): `listed` off
  and `barred` on, its link untouched; its owner listing it again is refused
  409 (not 403, which the app answers by publishing at a new link). A name is
  one printable line of at most 80 characters (the table's own check too),
  escaped by every page that shows it and put in as text by `gallery.js` and
  the admin page.
  **Test models** (2026-10-17, `supabase/test_models.sql`, applied to the live
  project that day with `tools/apply_sql.mjs`, dry-run first; the project has
  no migration table, so it is recorded here): column `test` boolean not null
  default false, never granted to the publishable key. A publish from a session
  at a Resend test address (`@resend.dev`, `isTestAccount` in `api/_auth.js`:
  every probe and flow signs in at one, nobody else can) writes `test: true`.
  No public list shows a test model: `directory_models` leaves them out
  unless the query says `tests` (or `private`, an owner's own view);
  `profile_page(wanted, tests)`, `collection_page(list, tests)` and
  `collection_count(list, private, tests)` are new forms beside the old,
  which are now those forms without tests; `sitemap_pages` never lists one,
  nor a profile or a collection with nothing else; a model's page lists a
  test remix only when it is a test itself (`directory_model`). `?tests=1` on
  `?op=list`, `/api/people?op=profile|collection`, `/u/<handle>` and
  `/c/<id>` (anything else but 0 or false: 400) shows them, answered
  `private, no-store` so the CDN never keeps it; the parameter is in the
  address the CDN keys on, so a visitor's list is never that answer. A test
  model's own page and link work as any other. Rows from before the release
  that marks them are all false: the live site shows that release's probe
  models until it ships.
  **The directory** (2026-10-13, `supabase/directory.sql`, applied to the
  live project that day with `tools/apply_sql.mjs`, dry-run first with
  `--dry --try=FILE`, which rolls back): columns `description` (1 to 1000
  characters), `tags` (`text[]`, at most 8 of 2 to 24 characters, lower case,
  `directory_tags_ok`), `licence` (`cc-by-4.0`, `cc-by-sa-4.0`,
  `all-rights-reserved`, or null for a model shared before there was a
  choice — its page says no licence was chosen), `kind`, `steps`,
  `own_steps`, `technic`, `has_thumb`, and `search`, a stored tsvector
  (`directory_words`: the name and tags A, the credit B, the description C,
  the 'simple' configuration); select granted on all but `search`; GIN
  indexes on `search` and `tags`, and indexes on `kind` and `remixed_from`;
  tables `model_stats` (views, likes per model) and `model_views` (a model, a
  day and a 32-hex visitor key, kept two days by the sweep), both closed to
  the publishable key; functions `count_view`, `directory_card`,
  `directory_models(query jsonb)` and `directory_model(model_id)`, all
  security definer and `service_role` only, each saying for itself that a
  model is listed, published and not barred; a private bucket
  `shared-thumbs` (WebP only, 64 KB), so `shared-models` was left as it was.
  No existing row was changed. The POST also takes `description`, `tags` (a
  list, or words between commas), `kind`, `licence` and `thumb` (base64 WebP),
  each refused 400 (415/413 for the picture) when it is not one, each kept as
  it was on a republish that does not say it, and answers them with `steps`,
  `own_steps` and `technic`, which the server counts from the file
  (`checkModel`: the main file's steps split by `0 STEP`/`0 ROTSTEP`; its
  builder's own when the file has steps and either `0 !BRICKWORKS
  AUTHORED_STEPS` or an `0 Author:` other than Brickworks; Technic or a
  mechanism when two or more parts make it move or a quarter of it, ten parts
  at least, is Technic, by `partFacts`). A version of a CC BY-SA model must be
  CC BY-SA, and one of an all-rights-reserved model cannot be listed: 422,
  never 403. `GET ?op=list` takes `q` (at most 100 characters; each word of
  two letters or more a prefix, a plural its singular, nothing but letters
  and digits reaching the query), `kind`, `size` (`small` under 200 parts,
  `medium` 200 to 999, `large` 1,000 or more), `instructions=1`,
  `technic=1`, `tag`, `sort` (`newest`, `views`, `likes`, `remixes`) and
  `page`, each 400 when it is not one, and answers the question as
  understood, `more`, the cards (`directory_card`: name, author, parts,
  kind, tags, licence, steps, `own_steps`, `technic`, `views`, `likes`,
  `remixes`, `url`, `image`, `thumb` as `/m/<id>.webp?v=<updated>`; never the
  owner or the description) and the `kinds`, `sizes` and `sorts` it knows.
  `POST ?op=seen&id=` counts a view of the page: once per visitor per day
  (an HMAC of the day, the model, the address and the browser, so nobody can
  be followed from one day or one model to the next), only for a browser's
  own fetch from this site (`sec-fetch-site: same-origin`) whose user agent
  is not a robot's, a link preview's, a command line's or a headless
  browser's; it answers `{counted}` and nothing else. `/m/<id>.webp`
  (`op=thumb`) is the small picture (480 x 360). `/m/<id>.webp?v=V&w=240|320`
  is a card's narrower copy (seo2, `thumbCopy`): made from the thumb as this
  deployment serves it (its own address, through the CDN; never the bucket),
  kept a day (`CUTOUT_CACHE`) and tagged `m-<id>`; any other `w`, or no `v`,
  is a 400; a thumb it cannot read, or a host not ours, is a 302 to the
  whole thumb. A card in the gallery's grid (`FEED_SIZES`) or a profile's or
  list's `.models` grid (`GRID_SIZES`) names them in its `srcset` with that
  grid's `sizes`, never `auto` (a script-made card chose before it was in the
  page, so Chrome read `auto` as the whole window; `web/card.js
  thumbAttrs`); every other card keeps the one picture. Check: `tests/test_card_widths.py`; in a browser,
  each grid card's `naturalWidth` is at most ~1.25x its drawn width x DPR.
- `GET/POST /api/people` (`api/people.js`, `supabase/people.sql`, applied to
  the live project 2026-10-13 with `tools/apply_sql.mjs`, dry-run first; the
  first dry run found `public.profiles` already there — schema.sql's, a row
  per account with its address — so the profile is `public.people` and that
  table was left exactly as it was): tables `people` (account, handle 3 to 24
  of a-z 0-9 and single hyphens, name 1 to 40, bio up to 300),
  `model_likes`, `model_favourites`, `model_collections` (a 10-character id,
  name, description, public), `model_collection_items`; all closed to the
  publishable key; a trigger keeping `model_stats.likes`; `directory_card`
  answering `by` {handle, name} for a credited model whose sharer has a
  profile; `directory_models` taking `owner` (listed and credited only),
  `collection`, `favourites`, `private` (set by the API for its owner's own
  lists only, letting in models shared by link) and sort `added`;
  `profile_page`, `collection_page`, `collection_count`. Ops: `me`
  (session: profile or null — nothing is made from the address — and lists
  with counts), `profile` POST (handle lower-cased and checked, a few kept
  for the site 409, taken 409, name cleaned, bio cleaned), `profile` GET by
  handle (name, bio, since, models_count, likes, public lists, a page of
  models; never the account), `page` (`/u/<handle>`), `marks` (session:
  liked, favourite, each list and whether it has the model), `like` and
  `favourite` (session, `{on}` true or false else 400, a link that never was
  404, idempotent; a like answers the count), `favourites` (session, sort
  added), `collection` POST (made or changed, 50 a person), `uncollection`,
  `collect` (500 a list), `collection` GET (a private one answers anybody
  else 404, as none; anybody sees only listed models in a public one, its
  owner every published one), `list_page` (`/c/<id>`, public only). HEAD as
  GET. Pages made with the site's header and footer (`siteChrome`, `_site.html`
  beside the function too), cards server-made (`cardHtml`), no script.
- `profile and collection pages`: `/u/<handle>` (rebuilt 2026-10-22,
  docs/SOCIAL.md U5, `api/people.js` `profilePage`, `web/person.js`) — a
  person-shaped page, the same for everybody it shows (the house account
  too, no special case): a banner (`.banner`, one of their models' pictures,
  chosen: its cut-out, `/m/X.cutout.png`, on `--picture-ground` as a card's
  picture is, the PNG itself for a model published before cut-outs; also
  `/profile`'s `#banner-shown`) if any; the head across the page
  (profilepolish 2026-12-28; `section.profile-head`, no longer an object
  page's aside: `.avatar.huge` made from
  the handle by `web/card.js` `avatarHtml` through `api/_card.js`, then `.who`:
  `h1`, `@handle · [data-role] Designer|Builder · since`, the bio,
  links (`ul.links`, https, `rel="ugc nofollow noopener"`, said as their
  domain), one quiet line of numbers (`ul.numbers li[data-stat]`: builds,
  remixes, models, likes, followers `[data-followers]`, following, each
  `hidden` at none, words, not links), wins and levels as pills (one line
  under 700 px, clipped at a finger's room, "+N" for the
  rest); `.acts` at its end, its width held from the first paint: Follow,
  Share `button[data-share]` (the `share sheet`, on the page's link, its
  banner the picture Pinterest pins), More `details.more-menu` with Report
  it); Pinned (`.pinned .models.scroller`, up to
  three, their order); then `nav.tabs` Models · Builds · Lists, those
  that hold something (Models alone where nothing does; one section left is
  its heading and count, `h2.work-head`, no row of one tab; pagefinish), each
  a page of its own (`?tab=`; the default the first with something in it),
  a count `.n` once there is one, `.tab-panel[data-panel]`: Models 24 a page
  (`#models[data-models]`, the gallery's grid at the page's width, its first
  card on page 1 `.lead` over two columns and two rows when nothing is
  pinned, however few (under 600 px the last card alone in its row takes
  the row: never a lone half-width card), the person's own byline left off;
  under 700 px the tabs closer, four and their counts across 390 px in de;
  paged by the site's one pager, `ui:a list's
  pages`: `?page=N` drawn by the server with its numbered links, Show more
  reading the next page's own HTML), Builds
  (`.builds-made`, `.builds-of`, photos in `.build-grid` columns),
  Collections (`a.list-card`, a `.mosaic` of up to four pictures); a tab
  known to hold nothing is not on somebody's page (pagefinish, 2026-12-28:
  a dead end, and a crawled address with nothing on it; one not read is
  offered), Models alone when nothing is in any and saying what goes there
  (`.obj-empty`); one section left drawn as its heading, two or more as tabs
  (profile_flow's house and new; people_flow's lists-only visitor);
  `tests/test_profile_tabs.py`; whom they follow (`section.follows`,
  `a.person-row` each, the models grid's columns, no Follow: one API ask
  each)
  only when they chose to show it, never their followers; More like
  (`.alike .person-row`, two to a row from 900 px, its line one line). Links, banner and
  pins: `supabase/profile_shows.sql` (one row an account, cascades from
  auth.users, 13+ by trust.sql's profile trigger; applied to the live
  project 2026-10-22 for m145 with `tools/apply_sql.mjs`, dry-run first, and
  recorded here as the project has no migration table; before it the page
  had none and `POST ?op=showcase` said 503 "not open yet", after checking
  what it is sent); chosen in Edit profile on `/profile`
  (`#showcase` in `#edit-dialog`, shown once `?op=me` says
  `showcase.ready`; a save sends only what was changed);
  `/c/<id>` — a public collection's name, "N models,
  collected by <their profile>", its description and its listed models in the
  order they were put there. Every word escaped; og tags and a canonical link.
- `your profile page` (`web/profile.html`, `web/profile.js`): `/profile`,
  noindex, titled Your profile (2026-10-22, docs/SOCIAL.md U6: your account
  as your profile). Signed out: one line of what an account gives, and Sign
  in (the dialog of `site sign-in`). Signed in with no profile: `#start`,
  the form's two fields (name, handle; `#save` says Make my profile), and
  the tabs Saved · Sets · Insights; under 13 the fields off and `#young`
  says why. With a profile: `#me`, the head `/u/<handle>` draws (banner,
  `.huge` avatar, `#title`, `#handle-line` "@handle · Designer/Builder ·
  building here since", `#bio-shown`, `#links-shown` ugc nofollow,
  `#numbers` with no count of none, `#pinned`), read from `?op=profile`
  with `tests=1` (only ever your own), and Edit profile (`#edit`), Settings
  (`#to-settings`; under 700 px its gear alone, a 44 px button with Edit
  profile's corners (design_flow's regular buttons), its name kept for a
  reader, so the four are one row at 390 in every language: pagefinish),
  Share (`#share`: the `share sheet` for your `/u/` page,
  made by `web/share-sheet.js` `sheetFor`) and More (`#view` your page as others see it,
  `#to-feed`). Then, under the head and over the tabs (toolsB 2026-12-18,
  uxaudit15 #7), `#yours` "In your studio" (not "Your models": under "1
  model" and the tab "Models 1" those are the gallery's): what your account keeps from the
  studio, GET `/api/models` with your own sign-in (private, no-store; the
  page itself carries none of it), newest first, at most 24, one
  `.models.scroller` row of `.model` cards, each its name and "N parts" as
  the API counted them, the build mark where a picture would be (the account
  keeps none), and the whole card a link to the studio's own open of that
  saved model, `/app?model=user://models/<name>.ldr` (Main._open; appAt adds
  the language), named "Open <name> in the studio"; signed out, under 13, or
  with none (the checks' shared account's `off`) it is not there
  (`<html data-yours>` is how many). On a device the studio has not run on
  signed in, the file is not there at start: the studio leaves a plain plate,
  waits for CloudModels' look (`Main._open_saved_coming`, at most
  `SAVED_COMING_S`) and opens it then, never "There is no model at this link"
  first; signed out, or not among the account's, it says that. Opened by
  ?model=, a saved model takes its file's name, the account's
  (`ModelStore.named_as_saved`), not its first line ("0 Boat" kept as Harbour
  boat), so Save writes that file and no copy. Check:
  `tools/web/your_models_flow.mjs` on a local export (serve.py `--site`, the
  stand-in's Sam keeping Red kart and Harbour boat as their files are;
  `design_stand_in.mjs` answers `/api/models`; case 5 a fresh browser), and
  `profile_flow.mjs`'s "your page" row case. Over it, with a profile and
  nothing in the gallery (never under 13), `#first-act` (uxaudit16 #8: 5
  people made a profile and none listed a model), a `.card`: "Put your first
  model where builders see it", the founding number still open while you
  have none (`op=me`'s `founder: {no, next}`, in your own numbering: a
  check's account among the checks'), Share a model (`/app?share`) and
  Build your house in the village (`/app?tour`); the empty Models tab
  (`#no-models`) has the same two. `<html data-first-act>`: none, shown,
  founder-N. Check: `profile_flow.mjs` case 6 (a fresh person makes the
  profile at both widths and themes, and in German; Sam's own page has none).
  Then `#tabs`, each a `?tab=` of the address, drawn when
  first opened: Models (8 cards at a time, `#models-more`), Builds (yours
  and others' of your models), and, only yours, Saved (`#favourites` with
  Let it go, `#lists` the collections with Public, Save, Delete, Its page
  and What is in it, `#following`), Sets (`#owned-*`: `/api/collection`,
  `/api/share?op=shelves&mine=1`) and Insights (`#designs`, `designs.js`).
  Edit profile (`#edit-dialog`, or `/profile?edit=1` from Settings and
  from `[data-edit-own]` on your own `/u/<handle>`, which `web/follow.js`
  shows where Follow would be):
  avatar (made from the handle), name, handle, about you, two links, the
  banner and three pins; Save posts `?op=profile`, then `?op=showcase` with
  only what changed, and redraws the page with no reload.
- `your settings page` (`web/settings.html`, `web/settings.js`):
  `/settings`, noindex (the account page's settings until 2026-10-22).
  Its sections a click apart (uxfixJ, uxaudit5: one 3,600 px page): the
  `.page-toc` names Account, Appearance, Notifications, Privacy,
  Assistant, Beta (while open) and Your reports (`a[data-section]`, the
  current one `aria-current="true"`); every `.setting[data-section]` not of
  the address's `#section` is `.elsewhere` (display none; `showSection`, on
  load and `hashchange`; `documentElement.dataset.section` says which), an
  older `#row-id` (`#email-part`, `#delete-part`) opens its row's section at
  the row, anything else Account. Each row one line of words; an on/off
  choice is `input[type=checkbox].switch` (site.css), the grid of what you
  hear of keeps its boxes.
  Signed out: Sign in. Signed in, one `.settings` panel: Profile (`#profile-line`,
  Edit profile to `/profile?edit=1`), Appearance (`#theme-part`), Email
  (`#who`, `#mail-comments` and `#mail-kinds`), Privacy (`#age-said`,
  `#shows-follows`), Claude (`/api/oauth?op=connections`, Disconnect with a
  confirm), Sign out, and Delete this account (`api/account.js ?op=delete`,
  their address typed to confirm: while billing is on, their plan erased at
  Admission first, nothing deleted if it cannot; then the files of their
  build photos and of photos of their models deleted, then the account,
  every row of theirs cascading; the site owner's refused). people_flow and account_page_flow
  delete their accounts this way; `documentElement.dataset.settings` says
  `ready` or `signed-out`.
- `model page action bar` (`web/model-page.js`, `api/share.js` `actionBar`,
  2026-10-22, docs/SOCIAL.md U4): on `/m/<id>`, `#marks.action-bar`, the
  kit's icon buttons drawn by the server: Like (`[data-mark="like"]`,
  aria-pressed, its count beside it and in its label, "Like, 96 likes"),
  Save (since lists2a the card's control, `web/card.js` `keepHtml`
  `.keep[data-keep="model:<id>"]`, one in the bar, its icon alone there
  with "Save it" its tooltip and "Save <name>" its label: `[data-keep-main]` keeps
  it in Saved at a tap, `[data-keep-more]` opens the same `dialog.keep-panel`
  a card opens, Saved first, then each list saying who sees it; the same
  `POST op=keep`; no `#save-panel` and no `[data-mark="save"]` any more),
  Share (`[data-share]`: `navigator.share` with the page's address where
  the browser has it, else the address copied and the toast "Link
  copied"), Comment (`[data-mark="comment"]`, its count set once the
  comments are listed, the ones everybody sees; to the comments, the box
  focused; hidden where comments are not open), I built it
  (`[data-mark="built"]`, the builds count; to Built by people, opening
  the photo form) and More (`details#more.more-menu`: Copy the embed code
  `[data-embed]`, Report it `[data-report]`, Takedown requests; for the
  model's owner, comments off or on and their numbers instead of Report).
  Like, Save and Comment signed out open the sign-in dialog first and go
  on once signed in. Never a count of none. The page's policy lets it
  reach the sign-in service (`SUPABASE_URL`) as well as itself.
- `change a model with your Claude` (claudelink, 2026-11-23; docs/MASTERPLAN.md
  "What only Brickworks can do" 6; opt-in since uxfixF, 12-09: the owner's
  "AI off by default, never a button in the default UI"): Open in the studio
  stands alone; "Change it with your Claude" is `button[data-open-claude]` in
  More (drawn hidden by `api/share.js` `claudeButton`, shown by
  `web/model-page.js` `startClaude` only while `localStorage`
  `brickworks.assistant` is "on", `web/kit.js` `assistantOn`: the one choice
  the site's Settings, Assistant, Show the assistant and the studio's share in
  a browser; aria-expanded). It opens `#claude-panel` (`claudePanel`) under
  the row: What should it change? (`#claude-ask`, optional), Copy for Claude
  (the form's submit: the message of `claudeMessage`, the model's name,
  designer and link, "call open_model with link=<id>", the ask as one line,
  Unicode spaces made spaces and zero-width ones gone, over 500 characters
  refused in words and nothing copied; where the copy is refused,
  `.claude-message` shows it selected), Share to Claude (`[data-claude-share]`,
  `navigator.share({text})` on a coarse pointer with a share sheet) and No
  connector yet? Connect Claude (`[data-claude-connect]`, to
  `/docs/connect#with-your-claude`, the message kept in `localStorage`
  `brickworks.claude.ask`, which `web/docs.js` shows on /docs/connect and
  /docs/connect-claude for a week, Copy it, Back to the model, Forget it).
  Escape closes it, back on the button. `<html data-claude>`: open, copied,
  shared, kept, refused, failed. Check: `node tools/web/model_page_flow.mjs`
  (its 19, signed out, every page at 390 and 1280, light and dark,
  `*_claude.png` in --out). The MCP side: `gallery open=` ends with the one
  call (`open_model {"link": "<id>"}`), `open_model link=` says the copy is
  credited when published, and a connector chat whose first call opens a
  model hears CHANGING SOMETHING THAT IS ALREADY BUILT, not the design method
  (`ClaudeConnector._opens`; `tools/probe.sh cad_sitting_probe`). End to end,
  `claudelink bench`: `heavy python3 tools/bench/claudelink.py --out=DIR`
  (three gallery models, a recolour, a part added and a stand with a
  nameplate, each a Claude Code session on the subscription given only the
  message the page copies, `tools/web/claude_copy.mjs`, through this
  checkout's relay with `--instructions=none`; the tab
  `src/dev/claudelink_tab.gd` publishes as the person once the session ends;
  each must be credited, `remixed_from` the original, its page "Remixed from",
  changed as asked, in 12 calls or fewer with no tool or part there is not;
  DIR/SUMMARY.txt).
- `more by and similar models` (`api/share.js` `nextOf`, 2026-10-22): the
  end of `/m/<id>`: `#more-by` (the designer's other listed, credited
  models, `directory_models` with `owner`, by Top builds) and `#similar`
  (`directory_models` by its kind and by each of its first three tags,
  ranked by tags shared, then kind, then Top builds; never what anybody
  looked at), each a `.models.scroller` of cards drawn only with three, six at
  most, and no card the page shows already (the model, its listed
  remixes, More by's); with neither row, `#from-gallery`, More in the
  gallery: the gallery's Top, however few, so the last screen always has
  another model to open. A test model's page offers test models too. A
  database error is no row, never a 500. No new SQL.
- `model page pictures and tabs` (`api/share.js` `mediaStrip`, `pageTabs`,
  `web/model-page.js` `startPictures`, `startTabs`, 2026-10-22,
  docs/SOCIAL.md U4): under the picture, `#pictures.media-strip.scroller`: the
  published picture first (`aria-current`), then its owner's own photos
  (`data-own`; build photos posted by the model's owner, through the same
  pipeline, so no new table), then photos of real builds, newest first,
  each a link to its figure under Builds; chosen, it is shown whole in the
  picture's place (`.picture.photo`), which stays the way into the viewer.
  With no photo the strip is drawn hidden, and shown to the model's owner
  alone with `[data-add-picture]` Add a picture, which opens the photo
  form (three an account on a model, as for any builder). Under it,
  `#page-tabs`, real tabs since pagekit (2026-11-23, `api/_tabs.js`,
  `web/tabs.js`, the owner: comments the second tab, and the page far more
  organised): Overview (`#overview`, also `#about`: its words, tags,
  licence and the collections it is in), Comments (counted once listed;
  hidden where comments are off and none show), Parts, Builds, Remixes
  and, with two or more, Versions, each with its count, never one of
  none; one panel shown, its key in the address (Back goes to the tab
  before; `/m/<id>#comments` and `#comment-12` open on Comments), the
  arrow keys, Home and End choosing. Nothing yet is one line and the way
  in: "Nobody has commented yet." and the box or Sign in to comment,
  "Nobody has built it yet. Built it? Add a photo of yours." and I built
  it: add a photo, "Nobody has remixed it yet." with Open it in
  Brickworks. Prove the tabs: `heavy node
  bench/results/pagekit-2026-11-23/tabs_check.mjs --root=TREE` (the
  stand-in's pages: the model's at 1280 and 390, a set's, a challenge's;
  press, keys, Back, deep links, Skip to content, nothing sideways).
  `tests/test_model_page.py` makes the stand-in's pages with the real
  handler (no browser): the rows, their order, the bar's names and counts,
  and the page drawn when `directory_models` answers 500. Since 2026-10-26
  (site277) the page is `.wrap.wide` (1,600 px): from 1200 px the column
  is 420 px and the picture the rest (1,140 x 598 at 1920); under 600 px
  the picture's frame is square (358 px tall at 390, 188 before) and
  `model-page.js` `fitPicture` reads the model's columns from a 120 px
  copy of the picture and draws it by `object-fit: contain` and a
  `transform` (no layout shift): cropped round the model when it is no
  wider than the square, else scaled until all of it is in, the picture's
  own sky and ground carried on above and below as the frame's
  background. A photo from the strip is shown whole as before. On the
  live models: the owl and the rocket at x1.9, the rover x1.25, the
  dragon (86% of the picture's width) x1.08. Since sitepolish
  (2026-11-23) the frame from 900 px is 4:3 (16:10 from 1600 px), as tall
  as the column beside it (520 px at 1280, 380 before), the picture drawn
  into it the same way (`fitPicture` takes any frame's shape, `FITTED`,
  and fits again when the frame's width changes); `.view3d`, `.room-over`
  and `.room` take the same shape so 3D and the room open in place. The
  facts under the column are one line of words, not pills
  (`.model-page .facts`). Check by eye: `bench/results/sitepolish-2026-11-23/shots.mjs`
  at 1280 and 390, and `tools/web/model_page_flow.mjs`.
- `a model's parts and its download` (`api/_parts.js`, `api/share.js`
  `partsSection`, `download`, `web/model-page.js` `startParts`, 2026-10-26,
  site278, docs/SOCIAL.md): on `/m/<id>`, a Parts tab (with the count) and
  `#parts`: "N parts in M lots", Colour · Kind (`[data-group]`), the
  shops' lists in `.parts-shops` (links that download: BrickLink XML,
  Rebrickable CSV and LEGO® Pick a Brick CSV, sitepickabrick 2026-11-08),
  `p.pab-note` under them only when Pick a Brick leaves something off, and
  `ul.lot-list`, asked
  for (`/m/<id>/parts.json`) as the section comes within 800 px of the
  screen or its tab is chosen, drawn into a `min-height` kept for its first
  12 rows of 60 px, `li.group` (a colour's or kind's swatch, name and
  count) over `li.lot` (picture, name, part and element number, colour,
  `× n`), Show all (`[data-all]`) for the rest, in the page from the start
  where the rows are more than 12, counted as lots plus their colours
  (`api/_parts.js` `listRows`, a model's page and a set's: a set of 12
  lots or fewer can have more rows, 30476-1's 12 lots in 7 colours are 19;
  checkdrift 2026-11-23); `<html data-parts="drawn">`
  once drawn. The list is the app's Inventory.of, ported (`inventoryOf`:
  sub-models expanded, a sticker counted, a Brickworks-laid hose once as
  the straight part nearest its length, an LDCad hose one flexible part,
  a carried part a custom element, a ~ piece, a primitive and a reference
  to nothing not), from the version's stored file, kept per instance by
  file; the facts pill and the tab say its count, so they agree with the
  app. `wantedList` and `rebrickableCsv` are `ShopLists`' two exports, a
  made part or an unnumbered colour left off and counted (`left_out` in the
  JSON). `pickABrick` is its third (`ShopLists.pick_a_brick`):
  `/m/<id>/parts-pab.csv` (`?op=parts&as=pab`; `/m/<id>/v/<n>/parts-pab.csv`
  for an older version) is `elementId,quantity` joined by `\r\n` with none
  after the last line, an element a line (two lots of one element, a tyre
  in Rubber Black and in Black, one line; a direct colour as the element of
  the colour it stands in as), 999 of an element at most, 400 lines a file:
  past that `parts-pab-2.csv` and on (`as=pab-2`), one link each ("LEGO®
  Pick a Brick CSV, 1 of 2"), named `<name>-pickabrick.csv` or
  `-pickabrick-<n>.csv` each where there are more; a file past the last,
  or a list with no element number known at all, is a 404. A lot with no
  element number known, or a made part, is not on it: counted in
  `left_out.pickabrick` and `pickabrick.left_out_pieces` (the JSON's
  `pickabrick` is `{files, lines, pieces, left_out_pieces, over}`) and in
  `p.pab-note` ("Not on the Pick a Brick list, with no LEGO® element number
  known: 2 lots (5 parts)."), with each element past 999 and how many more
  to add by hand. Checked by `parts page probe` (each file word for word
  the app's, on `src/dev/fixtures/pickabrick_big.ldr` too: 432 elements in
  two files, 1,005 of one), `tests/test_pick_a_brick_page.py` (the page,
  the route and the note through the real handler) and `model_page_flow`
  step 16. `?op=file` is the stored file as it is, `application/x-ldraw`,
  `attachment; filename="<name>.mpd"` (`-v<n>` for an older version);
  `?op=parts&as=json|xml|csv` likewise named; both signed out, kept by the
  CDN as the page (`SHARED_CACHE`), 404/410 as the viewer's answer. The
  table it needs (`partsTable`): `_parts_table.json` beside the function
  (deploy.sh, `part_facts.mjs --parts`, 4.0 MB with each part's geometry
  hash and each colour's alpha) or the checkout's `assets/generated`.
  Pictures (site304, `web/part-pictures.js`): each lot's `.pic` starts as
  its colour's swatch and, as the row comes within 300 px of the screen,
  the part is drawn over it on a `<canvas>` from the geometry the app
  draws it from (`lot.mesh`, fetched from `root`, the store, at most six
  at once; `web/lbm.js` reads it): WebGL off the page, orthographic from
  the app's parts bin's corner and lights, each surface in its colour
  (`colours`, every code's `rrggbb[aa]`; 16 the lot's), LDraw-style lines
  from each pixel's normal and depth, drawn at twice its pixels and scaled
  down, a few each frame within 8 ms. Kept by part and colour for the
  page's life, so Kind and back draw nothing again.
  `.pic[data-picture="drawn"]` once drawn, `"none"` where it keeps the
  swatch (a part the file carries, a failed fetch, no WebGL). No image is
  loaded: the policy's `img-src` stays `'self'`; `connect-src` names the
  store's origin (PARTS_URL, today the Supabase project already there).
  The module (`/part-pictures.js`) is asked for beside `parts.json`, so a
  visit that never nears the list loads neither, and the list is drawn
  without waiting for it: the pictures come over the swatches once it is
  here. On 10243-1 (393 lots, Parts clicked at load, the stand-in, five
  runs) the list is drawn in a median 46 ms at 1280 and 51 at 390 (42 and
  43 before; single runs 22-126 either way) and the first screen's
  pictures by 271 and 323 ms; scrolling Show all to the end draws 386 (7
  carried parts keep their swatches) with no frame over 100 ms (before:
  the one Show all frame, 88-92 ms). Download is `.side .actions a[download]`. Like and I
  built it are `.icon-btn.labelled` (their word in `.word`). Checked by
  `parts page probe` (against the app: each lot's geometry the app's own,
  read into triangles in its colour) and `model_page_flow` step 16 (the
  page, the files, the space kept, each lot's picture read pixel by pixel
  and the policy).
- `a model in 3D on its page` (viewer369, 2026-10-30; `tools/viewer/inline.js`,
  `web/start3d.js` `start3d`, `web/view3d.css` `.view3d`, docs/DESIGN_SYSTEM.md
  "3D view"): View in 3D on a model's picture (/m/<id>, /library/<id>, and
  /library/set/<n> with an LDraw model) turns it in 3D in the picture's
  frame, nothing on the page moving (never opened by the page itself:
  uxaudit12 #8, the live view is flatter than the render; loop2's turn on
  its own and inline.js's `how: "auto"` are gone), from where the picture was taken (a
  gallery model's from the app's opening view, a library set's from
  ModelShot's corner: `inline.js` LOOKS). `/viewer3d.js` (built by
  `tools/viewer/build.mjs` beside the card, from the same
  `tools/viewer/view.js`; about 580 KB, 150 KB gzipped) is imported only
  then; its scene is named by the version the page shows, the newest's too
  (`/m/<id>/v/<n>/scene.json`, `api/share.js` `sceneAt`; `/m/<id>/scene.json`
  is kept by the CDN as long as the page, and a page drawn after a publish
  opened the version before's model and pinned on it: partpins), and a page
  the CDN kept from before a publish asks for `?newest=N` once its comments
  say a newer version (`web/model-page.js` load, then the address is put
  back; `tests/test_model_page_fresh.py`); `/library/<id>/scene.json` for a
  set (`api/share.js` ?op=scene and set_scene,
  `api/_parts.js` `sceneOf`, the stored file packed as the app packs the
  card's scene, every part through the sub-models, carried copies as their
  part, a retired number turned as its stub turns it (the table's
  `moved`, `PartLibrary.moved_by`); `_scene_table.json` beside the function, written by
  `tools/web/part_facts.mjs --scene`), its parts' `.lbm` from the part
  store. Over 3 million triangles on a phone (9 on a computer) it asks
  first. Checked by `model_page_flow` step 17 (no 3D code before it is
  asked for; the frame, a pixel-read first frame, keys, Reset, Full screen,
  a phone's swipe up scrolling the page and across turning it; its costs
  printed). Measured (SwiftShader, 2026-10-30): the Fox (679 parts) 9 KB
  scene and 603 KB of geometry, first frame 1.2-2.3 s after the click; the
  Millennium Falcon (5,246 parts, 5.1 M triangles) 61 KB and 5.3 MB, first
  frame 1.5-2.6 s at 1280, asking first at 390.
  **A card's 3D** (pillroom2, 2026-12-04): where the view is one card of
  many (the home feed's post, `web/landing.js` `turn`; the gallery's pick,
  `web/turn3d.js`; a quick build's entries, `web/challenge.js` `turning`,
  `start3d(picture, {card: true})`), `open3d` `card: true` draws its tools,
  Open in the app and the hint only while it is touched, hovered or focused
  and puts them to rest 3 s after (`.view3d[data-rest]`: opacity 0 and no
  pointer events, never hidden, so Tab and a screen reader reach each; a
  press that wakes them presses none of them, `pressWoke`); at rest the
  model is framed in the whole card (`over` returns none while not full
  screen), so nothing re-fits as they come and go; full screen keeps them
  and frames clear of them. `window.brickworks3d.card` and `.tools()`
  ("rest" or "shown") say which. Prove it with
  `bench/results/pillroom2-2026-12-04/measure_cards.mjs --url=<preview>`
  (pre261, pillroom and this tree routed in at the same moment: the share
  of the model's box under a drawn control at rest and touched, its fill at
  the home camera, and `refit` false).
- `the embed in 3D` (docs/SOCIAL.md section 7, item 4, 2026-10-30;
  `web/embed.js`, `api/share.js` `embedCard`, `embedCsp`): `/m/<id>/embed`'s
  picture says View in 3D and turns the model in 3D in the frame, with the
  page's own way in (`web/start3d.js`) and view (`/viewer3d.js`,
  `web/view3d.css` under `main.embed`, edge to edge over the picture).
  Before it is asked for the frame loads `theme.js`, `embed.js` and
  `start3d.js` (about 8 KB) and nothing of the 3D view; then the model's
  `/m/<id>/scene.json` and its parts from the part store, which the embed's
  policy lets it reach (`connect-src 'self'` and the store's origin). The
  same budget (3 million triangles under a coarse pointer asks first) and
  touch rules (a finger up or down scrolls the page around the frame until
  the model is taken hold of). Every link opens a tab of its own (`<base
  target="_blank">`), the 3D view's Open in the app too, since the app
  cannot run in a frame. The share sheet's embed code and oEmbed's iframe
  carry `allowfullscreen`, so Full screen is the screen's.
- `embed browser flow` (`tools/web/embed_flow.mjs`, preview check `embed`):
  the embed in a blog's page (`http://blog.test`, routed) as the share
  sheet's code puts it: at 1280 light nothing of the 3D view before View in
  3D, the frame's scripts listed and weighed; then the model drawn whole in
  the picture's box, its tools, a drag and Reset, Full screen the screen's
  and back, Open in the app a tab of its own with the frame unmoved, Back to
  the picture; at 1280 dark the same drawn on dark; at 390 dark by touch a
  swipe up the picture scrolls the blog and asks nothing, a swipe across
  opens it, a swipe up then still scrolls the blog, across turns it; at 390
  a model said to be 4.2 million triangles asks first and its Open in the
  app is a tab of its own, Turn it anyway draws it. No policy refusals, no
  script errors. With no `--url` the stand-in's watchtower; with one, the
  deployment's first model, signed out.
- `the model turning in its link's preview` (unit turntable, docs/SOCIAL.md
  rank 2, 2026-11-22, fixed by ttfix; `web/turntable-clip.js`,
  `web/model-page.js` `clipOwn`, `tools/viewer/clip_worker.js` built into
  `web/turntable-worker.js` by `tools/viewer/build.mjs`, `api/share.js`
  `clipNeed`/`clipPut`/`clipAnswer`/`clipShown`/`clipCurrent`/`dropClip`/
  `pageHead`/`embedCard` and the sweep, `api/_clip.js` `readClip`,
  `api/_erase.js`, `web/embed.js`, `supabase/model_clips.sql`): the
  designer's own visit to their model's newest page asks `?op=clip_need`
  (not when its head names an MP4 clip already, nor once this browser knows
  the account is not its owner); with no clip of that version (or only a
  WebM where this browser records MP4), once the page has settled and only
  while it is shown, a worker (`/turntable-worker.js`) fetches that
  version's own scene (`/m/<id>/scene.json?v=N&at=<when it was made>`,
  refused unless it says `m:<id>:N`), draws it on an OffscreenCanvas at 768
  x 432 with the 3D view's own View (framed for all its turns, at most 1.5
  million triangles on a phone and 3 million elsewhere), 96 frames each
  exactly i/96 of a turn (so it loops with no seam), on a light backdrop
  with `brickworks.diy` in the corner, and encodes them with WebCodecs
  (H.264 in an MP4 written here, moov first; else VP9 or VP8 in a WebM with
  its Duration); nothing of it on the page's thread, paused while the page
  is hidden, stopped past 2 minutes of drawing. The page posts `?op=clip`
  {version, at, clip}. A failure is remembered in localStorage for that
  version and not tried again. The server reads the file itself (one
  picture track, H.264/VP9/VP8, 16-1920 px, 1.5 MB or less, 4 s or less by
  the longest of its headers and its frames' own times: stts and ctts, a
  WebM's blocks; a fragmented MP4 refused), only for the newest version by
  number and time and the model's owner, 20 an hour (`may_act` "clip"),
  keeps `<id>.mp4` or `<id>.webm` in the private `shared-clips` bucket and a
  `model_clips` row. A clip counts only while it is of the newest version
  and made after it (`clipCurrent`). `/m/<id>.mp4|.webm?v=N&c=K` (`op=clip`,
  K when it was made) answers the whole file with 200, kept 10 minutes by
  the CDN, which answers every Range from it; any other address as briefly
  as the pages. `/m/<id>`'s head, while the clip is current: `og:type
  video.other`, `og:video` (+ `secure_url`, `type`, `width`, `height`),
  `twitter:card summary_large_image` with `twitter:player` (the embed with
  `?autoplay=1`, 560 x 420) and `twitter:player:stream` beside it;
  `og:image` stays. `/m/<id>/embed?autoplay=1` plays it muted and looping
  in the picture's place (`preload="metadata"`, `media-src 'self'`) with
  Pause and Play (icons `pause`, `play`) in its corner; still for reduced
  motion until Play; View in 3D still opens the 3D view and stops it; with
  no `?autoplay=1` nothing of the clip is read. A model with no clip keeps
  today's picture card. Its row and then its files go on unpublish and
  wherever its versions start again (a republish after a takedown), with
  the account (`api/_erase.js`, by name), and with the daily sweep where no
  published model owns the file or its row names the other kind.
  `<html data-clip>`: kept, not-open, cannot, save-data, tried-<how>,
  recording, cannot-draw, slow, stale, failed, made, refused-<status>;
  `data-clip-of` the version the scene drawn said it was.
- `turntable browser flow` (`tools/web/turntable_flow.mjs`, preview check
  `turntable`; needs `supabase/model_clips.sql` applied): throwaway
  designer and stranger; the model shared with no clip is today's card;
  the designer's first visit says `data-clip=made` (timed) and
  `data-clip-of=m:<id>:1`; the page names the clip at `?v=1&c=`; two cold
  `bytes=0-` asks of it, the second a 206 with `x-vercel-cache: HIT`; the
  clip 200, its type, 1.5 MB or less, 4 s or less by `readClip`, decoded by
  ffmpeg: half a turn on unlike frame 0, its last frame no further from its
  first than a frame from the next; `bytes=0-1` a 206 HIT; Discordbot,
  Slackbot and Twitterbot each get the tags (summary_large_image with the
  player's tags) and the clip 200; the embed in a blog at 390, 768, 1280,
  light and dark plays it muted and looping, Pause and Play, reduced motion
  waits; the second visit records nothing; republished while the CDN keeps
  version 1's unversioned scene, the next visit records version 2 from
  `m:<id>:2`; 401, 403, 415 (not a video, 5 s), 413, 409 (another version,
  and the newest number with another time); unpublished, gone from storage
  (listed with the secret key) and the address its page named 404 past the
  CDN. Pictures and `clip.*`, `loop.json`, `head.json`, `ranges.json` in
  `--out`. `account_flow` deletes an account with a clipped model and finds
  its file gone from storage.
- `a kit to post a model elsewhere` (unit postkit, 2026-11-23;
  `web/post-kit.js` `startPostKits`/`openKit`, `web/post-rules.js` the
  rules, plans and words, pure; `web/card.js` `postPlaces` and
  `shareSheetHtml({post})`; `api/share.js` `postFacts` (the page's
  `#post-facts` JSON) and `rebrickable_csv` in `parts.json`;
  `web/model-page.js` `postKitsOwn`, run from `basesOwn` when the bases
  op says `mine`; `web/turntable-clip.js` `easel` and `recordClip`'s
  `shape`; `tools/viewer/clip_worker.js`'s `{kit}` message, bundled into
  `web/turntable-worker.js`): Share's sheet on a model's page shows Post
  it elsewhere to its designer only, one button per place (r/legomoc,
  r/lego, Instagram, LEGO® Ideas, Rebrickable, Flickr). Pressed, a dialog
  makes the kit in the browser: stills drawn in the worker from the same
  scene and `.lbm`s its View in 3D loads (kept there, so a second kit
  asks for nothing), the page's own picture, Instagram's 1080×1920 turn
  (drawn at half size and scaled when a full frame takes over 50 ms), the
  parts CSV from the page's own `parts.json` answer. Each place's rules are
  `checksOf`, each with its page (`PAGES`), shown fails first; `keeps`,
  `fails` (with what fails) and `yours` (said once, such as r/lego's 1 in
  10). `<html data-kit>`: making, made, failed; `window.brickworksKit` what
  was made; `data-kit-taken` `<place>:zip|share`, counted as
  `share.kit_<place>` (`web/tally.js` `KIT_ACTS`). A phone with Web Share
  for files gets Share the files; everything gets Save the kit, a stored
  zip under 50 MB with `post.txt`. Brickworks posts nothing.
  `tests/test_post_kit.py` holds each rule to its page.
- `postkit browser flow` (`tools/web/postkit_flow.mjs`, under heavy, on the
  design stand-in; nothing leaves the box): LDraw's 10183-1 (558 pieces) as
  Sam's model; hidden signed out and on somebody else's model, its code
  never asked for; each kit at 1280 (20 s or less) and 390 with touch (60 s
  or less), its rules kept but Instagram's MP4 where Chromium records
  WebM; the zip saved, read by zipfile, under 50 MB, its files the kit's,
  `post.txt` naming each rule's page; every caption with `/m/<id>`; the
  kits' requests only the scene and the geometry its View in 3D asks for,
  each once; with a picture on the page it leads, Ideas' main picture drawn
  with nothing on it but the model and its ground, Instagram's cover the
  wordmark; Tab and Enter make the first, its heading focused, Escape
  gives the focus back. `sheet_*`, `kit_*` pictures, the zips and
  `timings.json` in `--out`.
- `the model in your room` (APP_UX5 #13, arview, 2026-11-07; `web/room.js`
  `openRoom`, `web/glb.js`, `web/model-page.js` `roomWay`/`offerRoom`,
  `web/view3d.css` `.room-go`, `web/room.css`): on a phone or tablet whose
  browser can place a model in a room (AR Quick Look: an iPhone or iPad,
  Safari or a browser on it but the Google app; WebXR immersive-ar with hit
  tests: Chrome on Android, a headset), In your room on the picture's foot,
  opposite View in 3D. Never on a computer. Tapped, it asks for
  `/room.js`, `/room.css`, the model's plan (`/m/<id>/room.json`,
  `/m/<id>/v/<n>/room.json`, `/library/<id>/room.json`: `api/share.js`
  ?op=room and set_room, `api/_parts.js` `roomOf`) and, once the plan's
  size guess is under `MOST_BYTES` (32 MB), each shape's `.lbm` and
  `/model-viewer-4.4.0/model-viewer.min.js` (Google's 4.4.0, pinned by
  sha512 and committed by `tools/web/vendor_model_viewer.sh`; about 1 MB,
  290 KB gzipped); then writes the GLB Export writes (`writeGlb`, a port of
  `MeshExport._gltf`: each shape once, every part a node in its assembly,
  materials by finish, metres, stood on the ground as `ModelStore.lift_for`
  stands it) and shows it in `<model-viewer>` over the picture, with Place
  it in your room (WebXR, or Quick Look from a USDZ `<model-viewer>` makes
  of the same GLB). A part the file carries as a copy of a catalogue part
  ("8880 - 168315i") is drawn as that part; one with no geometry in the
  store is left out and said. Over the size, it says so before fetching a
  shape. The page's policy lets `<model-viewer>` fetch the GLB's `blob:`
  address (`connect-src ... blob:`, the share pages' and the site's) and
  refuses its meshopt decoder's WebAssembly, as meant (no
  `wasm-unsafe-eval`). Checked by `room GLB probe` and `room browser flow`.
- `room GLB probe`: `tools/probe.sh arview_probe` (headless, about two
  minutes): opens the example car, 6040-1, 10243-1, 42080-1 and 8880-1 in
  the app, writes each with Export's own writer (`MeshExport.write("glb")`),
  and `tools/web/arview_check.mjs` reads it against the page's GLB of the
  same file node by node: every part the same part, colour, place (basis to
  1e-5 of itself, origin to 2 micrometres) and assembly path; each mesh,
  material, position (to the bit), triangle and normal (to 2e-3) the same;
  each shape once; what the page leaves out exactly the app's parts it has
  no geometry for; and the size guesses (`glbSize`, `guessBytes`) within 10
  and 15 per cent. Measured 2026-11-07: all five equal, 0.52-9.19 MB.
- `room browser flow` (`tools/web/arview_flow.mjs`, preview check `arview`):
  at 1280 x 720 and 1400 x 900 not offered and nothing of it asked; an
  Android phone (Pixel 7, a WebXR stub that has immersive-ar and refuses
  the session, having no camera), an iPhone 14 (a stub for Safari's
  rel="ar") and an iPad (a Mac with a touch screen): offered on the
  picture's foot, nothing of it asked before the tap; tapped, the model
  shown, its GLB fetched back from the page byte for byte `web/glb.js`'s,
  every part and colour in it, under 32 MB; Place it in your room asks for
  an immersive-ar session in the tap (Android) or hands Quick Look a
  `model.usdz` whose materials and placed surfaces are the GLB's (iPhone);
  Back to the picture and again asks nothing more; a plan over the size
  refused before a shape or the viewer is asked for. `--before=<checkout>`
  weighs the first load against it: the same requests, none of the room's.
  Pictures in `--out`; with no `--url` the stand-in's watchtower made of
  `models/car.ldr`.
- `a model's or a set's steps on their own page` (`api/_steps_page.js`,
  `web/steps.js`; pagesteps): `/m/<id>/steps` and `/library/<id>/steps`
  (and `/de/...`, `?step=N`). The page carries the scene and each part's
  step (`stepsOf`: the studio's carried steps, `carriedSteps`, where the
  file has them, else its STEP lines, `authoredSteps`) and draws the model
  at the step in the model page's 3D view (`open3d` given `steps` and
  `sceneData`), the step's new parts with pictures and counts beside it.
  Back/Next, the step bar, the arrows, space, Home/End and a swipe across
  the parts go from step to step; the step is in the address and kept on
  the device (`bw-steps:<kind>:<id>`); Build it in the studio carries
  `&step=N` for a model (a set's opens the studio's own Build it); Print
  makes a page a step. Checked by `steps page browser flow`. By hand:
  `node --input-type=module -e` importing `api/_steps_page.js` `stepsOf` on
  a file gives `{steps, from, at}`; `from` is `app` for a shared model.
- `steps page browser flow` (`tools/web/pagesteps_flow.mjs`, preview check
  `pagesteps`): at 390 and 1280, light and dark, step 1 in 3D with nothing
  of the studio fetched; Next, Back, the keys, the bar and a swipe each show
  the step they say on the page, in the 3D view and in the address, with
  the parts the server says it adds; the step kept, `?step=2` opens at 2;
  44 px controls at 390; Print a page a step; a set's page; `/de` in
  German. Pictures in `--out`; with no `--url` the stand-in's watchtower
  made of `tests/fixtures/flow_models/versions_v1.ldr` (six carried steps).
- `parts page probe`: `tools/probe.sh parts_page_probe` (headless, about a
  minute once its class list is current): opens 6040-1, 10243-1, 42080-1,
  8880-1 and `src/dev/fixtures/pickabrick_big.ldr` in the app (or the files
  given after `--`), takes each one's `Inventory.of` and `ShopLists`
  exports (BrickLink's, Rebrickable's and each Pick a Brick file, with the
  lots and pieces it leaves off and those past 999), and runs
  `node tools/web/parts_check.mjs --app=<their JSON>`, which lists the same
  files with `api/_parts.js` and prints the app's and the page's pieces and
  lots side by side, every lot that differs, and whether each export is
  word for word the app's. And `--names=<dir>`: each lot's part, colour and
  kind in German, French and Spanish as the app says them (the bin's
  `PartsBin.said_name`, the palette's `PartWords.colour`, the chips'
  `Language.says`) against the page's (`api/_parts.js` `namesOf`, from the
  names `src/dev/write_part_names.gd` writes, as deploy.sh ships them); a
  part the file carries the page names as its maker did. Exits non-zero on
  any difference. languages3, 2026-11-01: every lot of the four, 1,606
  names said in the language as the app says them.
- `model page browser flow` (`tools/web/model_page_flow.mjs`, preview check
  `[model_page]`): below.
- `site sign-in` (`web/account.js`): the app's own session in this browser
  (`localStorage` `brickworks.session`), renewed when an access token kept for
  the tab (`sessionStorage`) has run out and put back for the app, once a
  page however many scripts ask (the header, the theme, the page; `/admin`
  too), and asked again after a wait when Supabase refuses it for the rate
  (429) or a 5xx; `challenges browser flow` counts each page's renewals; a dialog
  asking for an address, sending a code (`/api/otp`), and redeeming it with
  Supabase — so signing in on the site signs the app in, as
  `web/authorize.js` does; `call()` for the site's API with the token.
- `people browser flow` (`tools/web/people_flow.mjs`): below.
- **Moderation** (2026-10-13, `supabase/moderation.sql`, applied to the live
  project that day, dry-run first; additions only): tables `reports` (one of a
  model, a handle or a collection; a reason of spam, offensive, sexual,
  violent, copied, trademark, personal, other; a note up to 1000; a contact;
  the reporter's account or a visitor's day key; when it was settled and how),
  `barred_accounts`, `barred_models` (a file's SHA-256), `act_log` and
  `may_act(actor, act, per_hour, per_day)`; `is_barred`; `sitemap_pages`; and
  `directory_models`, `profile_page` and `collection_page` again, showing
  nothing of a barred account; all closed to the publishable key. What a
  person may do, an hour and a day (`LIMITS` in `api/people.js`): a profile
  saved 20/60, likes and favourites 300/2000, a collection made 20/60, models
  put in lists 300/3000, reports 6/20 (by the account, or signed out by the
  visitor's key); publishing and listing as before (`may_publish`,
  `may_list`). The daily sweep lets `act_log` rows older than a day go.
- `names filter` (`api/_names.js`): words compared with their disguises off
  (case, accents, doubled letters, digits and symbols for letters, letters
  spaced out), whole words with simple stems, so "Scunthorpe", "assassin",
  "Dickens" and "peacock" pass. Abuse refused anywhere (a title, a credit, a
  tag, a description, a handle, a profile's name or about-you, a
  collection's name or description); names somebody else owns — the LEGO
  Group's marks and the licensed names its sets are made under, run together
  too ("StarWars") — refused in a title, a credit, a tag, a handle, a
  profile's or a collection's name, but not in a description, which may say
  what inspired it; not the names of kinds of part (Technic, minifigure).
  Handles kept for the site itself (`RESERVED`). Refusals say what to do
  instead, the mark written as `docs/TRADEMARKS.md` asks.
- `report it` (`web/report.js`): Report it on a model's, a profile's and a
  collection's page (hidden until the script runs), a dialog with the
  reasons, a note, a way to reach the reporter, Send and thanks; signed in
  (`account.js`) or not. `POST /api/people?op=report` (one thing named, a
  reason that is one, 404 for what is not there, 429 past the limit).
  **Emailed to the owner** (2026-10-18, `api/_trust.js` `sendDigest`,
  `supabase/trust.sql`): to `MASTER_EMAIL` from the sign-in codes' sender,
  within the hour and at most one email an hour of the clock — the first
  report in a quiet hour at once, later ones in the next — each report
  linking `/admin#report-<id>` (marked and scrolled to on the admin page).
  The hourly send is `POST /api/people?op=digest` (needs no secret; the
  database's pg_cron knocks a minute past each hour). A report about or by a
  test account (`@resend.dev`) is its own stream, never sent: rendered and
  recorded in `report_digests` (state `dry`), and the report's answer says
  `digest: {state: "dry", id}`. `REPORT_MAIL=off` sends nothing.
- `takedown page` (`web/takedown.html`, `web/takedown.js`): `/takedown`, in the
  gallery's footer ("Press Report on its page, or see takedown requests"),
  every server-made page's footer with it and beside each Report it; says how,
  and has a form taking the page's address (a model's, a profile's or a
  collection's), what is wrong, what is theirs and how to reach them, sent as
  a report. For a copy of somebody's work it also asks a signature and the
  two statements a copyright notice needs (2026-10-18). A counter-notice
  form (`#counter`: the model's address, why it was a mistake, name,
  address and phone, email, the perjury and court statements) sends
  `counter: true`, which may name a model already taken out, as reason
  `other` with a note starting "Counter-notice". `#agent` is the DMCA
  designated agent's place, marked for the owner to fill in.
- `terms and guidelines` (`web/terms.html`, `web/guidelines.html`, 2026-10-18;
  `docs/COMMUNITY.md` says where each rule is enforced): `/terms` and
  `/guidelines`, linked from every site page's footer (and the 404's and the
  Claude sign-in page's), from the server-made pages through the gallery's
  footer, and from the Share panel beside Publish. `/terms` has the
  operator's line (`#operator`) marked for the owner to fill in, and
  `#paid-plans` (2026-10-29): Free and Pro when they open, sold by Atypic
  through Link, renewal, cancelling and refunds as Atypic's policy says,
  mirroring Bookwright's terms. The FAQ's "Is Brickworks free?" (`#free`),
  "Is AI limited on any plan?" (`#ai`: never, on any plan; people bring
  their own) and "I made my account before 29 October 2026" (`#had-account`)
  say the same as /plans (the download page's `#pro-note` did, until it said
  the desktop app is coming soon, 2026-11-07). The terms, the privacy page,
  the guidelines and /takedown share one row of `.tabs` in their head
  (site359, 2026-10-29).
- `age question` (`web/account.js` `askAgeIfAsked`, `src/ui/sign_in_gate.gd`,
  `api/account.js` `?op=age`, `api/_trust.js`, `supabase/trust.sql`): asked
  once, after a first sign-in, on the site and in the app — "When were you
  born?", month and year, nothing about 13 before the answer. Accounts are
  for 13 and over (2026-11-03): under 13 the account is deleted at once,
  with its address's code count, the dialog says so with a parent line, and
  the browser keeps `brickworks.age_refused` ("1", nothing personal), so a
  retry there is told at once and an account new there deleted unasked. A
  row from before that says under 13 is refused (422, in words) a listing,
  a credit, a profile and a public collection, and the database's triggers
  refuse them again; an account not asked yet is told to answer first
  before anything new goes public.
- `age browser flow` (`tools/web/age_flow.mjs`) and `report digest browser
  flow` (`tools/web/digest_flow.mjs`): below.
- `design system` (`web/site.css`, `docs/DESIGN_SYSTEM.md`, 2026-10-19;
  rebuilt by site356, 2026-10-29: deeper grounds, three elevations, the
  accent as words and as a tint, and the landing kit: `.badge`, `.callout`,
  `.glyph`, `.features`, `.steps`, `.split`, `.ba`, `.tier` and `.ticks`,
  `.table.matrix`, `.closing`, `.halo`, `.section` with `h2.title` at
  `--t-section`; the footer five columns (Product, Tools, Community, Help,
  Legal; Tools since toolsB 2026-12-18), then (sitefoot, 2026-12-10) a
  bar under a hairline, "© 2026 Brickworks" at its start in the build's
  years (`tools/site_shell.py` `dated`, re-dated by `tools/site.py` and
  `tools/package_api.sh` at deploy; `tests/test_site_shell.py`), the theme
  and language at its end, and the LEGO/LDraw notice under it, no AI app
  named (`tests/test_assistant_pages.py`; their makers at /terms#notices).
  Look: `heavy node tools/web/page_shot.mjs --file=web/faq.html --full
  --sizes=390x844,1440x900 --scheme=dark|light`, the page's foot (sitefoot's
  pictures: bench/results/sitefoot-2026-12-10/); `_kit` shows each, and
  `design_flow` judges them there): the
  site's controls, in one place and both schemes: a field (every input,
  select, textarea and file picker, styled by element at zero specificity,
  so none is the browser's; a dropdown is the text box with its own arrow),
  a checkbox and radio (`label.choice`), the buttons the site uses (`.cta`,
  `.cta.ghost` and any bare button, `button.link`, `.small`, `.big`), the
  `dialog` (sign-in, age, report), a date (`fieldset.date`: day, month
  and year dropdowns, /admin's challenge days) and `.card`; tokens `--field`,
  `--control-h` 44, `--control-radius` 10. The copies in `web/directory.css`,
  `web/gallery.html`, `web/download.html`, `web/takedown.html`,
  `web/admin.html` and `web/authorize.html` are gone; the last two now link
  `/site.css`. The owner's example was the age question's bare month
  dropdown beside a full-size year box. Since 2026-10-20 also the shell (one
  header of four things and one footer, `web/_shell.html`,
  `tools/site_shell.py`), one type scale (`--t-*`) and rhythm (`--s-*`,
  `--page-top`, `--section`), the page template (`.page`, `.page-head`,
  `.prose`), the one model card (`.model`, in `.models`, `.models.compact`
  or `.models.scroller`), `.state`, `.subnav`, `.settings`/`.setting` and
  `.danger`. Since 2026-10-22 (docs/SOCIAL.md U2) only the token scale:
  every font size `var(--t-*)`, every corner `var(--r-*)` (or
  `--radius`, `--control-radius`, `0`, `50%`), every colour a token, in
  site.css, directory.css, each page's `<style>` and the embed's; tokens
  are made only in `:root`. And no count of none on a page ("0 likes",
  "following 0"): a count a press can change is on the page `hidden`.
  Since 2026-10-24 (copy252) `.table`, a table of facts in a named region
  that scrolls inside itself (the FAQ's dimensions, moved off its own
  copy), and `.table.wide`, /compare's field, whose row names stay in view
  as a phone scrolls it; design_flow and a11y_flow judge both on /faq and
  /compare. Since 2026-10-26 (site276) one size an h2 (`--t-h2`, now 22-26
  px) and an h3 (`--t-h3` 18) wherever it is, which `design_flow` fails
  otherwise (red on a planted `.prose h2 { font-size: var(--t-h3) }`);
  four breakpoints, 600/900/1200/1600, in range form (`width < 600px`);
  the header 44 px throughout (the regular `.cta`, Menu, the avatar's
  button; the mark's word wraps out of sight where there is no room, no
  389 px query) and from 600 px the laptop's; the footer's links and, under
  600, every `.segmented` button 44; a link alone on its line 30-32 px by
  padding (site.css "targets"); by finger (pointer: coarse) a page's crumbs
  (`.crumbs a`, `.talk-crumbs a`) and a link beside a head (`.feed-head >
  a`, `.section-head > a`, `.scroller-head > a`) take a touch over a
  44-point square drawn round the word out of the flow (walk4, appwalk3
  F8: a set page's crumbs and the feed's See the gallery were 32). Measured with site273's scripts (copied to
  site276's scratch): `report.mjs --bars` over `measure.mjs` at 320, 390
  and 1280.
  Since 2026-10-26 (site275, docs/DESIGN_SYSTEM.md "Motion" and
  "Steady loads"): every control and card eases over `--motion` (150 ms),
  sinks on `:active`, a card lifts 2 px under a mouse, a dialog and a menu
  fade in (`--motion-open`), and none of it under reduced motion; `main`
  fills the window under the header (`--head-h`); a script's part starts
  as a skeleton (`.skeleton`, `.bone`, `.skeleton-card` from
  `web/card.js` `skeletonHtml`) and is drawn whole when its answers are in
  (the gallery's first page with its pick and challenge line, the landing
  strip, /profile, /settings, /feed, /notifications; each copy in a page's
  HTML is `skeletonHtml`'s, which `card_check` fails otherwise; the strip
  holds eight, as many as its cards, and a skeleton's designer line is two
  lines only on a card under 190 px, by a container query); the first screen's
  card pictures are `eager` + `fetchpriority="high"` (`cardHtml`'s
  `eager`, `FIRST_SCREEN` = 12 since site277's grid of up to six a row on
  the server's pages; the gallery counts the skeletons on its first
  screen, 18 at 1920, and `designs.js` makes a row's picture eager once it
  is laid out on the first screen; a collection's cover and first four
  collection cards, `api/_lists.js` `mosaicHtml`/`listCardHtml` `eager`;
  a model's strip's first five); a designer's own numbers on /u/ sit under
  the work; the gallery's challenge line is the grid's first row
  (`#feed > #challenge-line`), drawn with the cards, and under the week's
  pick on a phone (`.feed > .pick { order: -1 }` under 600 px: the first
  picture 314 px down, 360 at most in `gallery_flow`); the feed is one
  to a row on a phone, two from 600 px, three from 900 and four from 1200
  (`gallery_flow` checks one at 390 and four at 1280), and one to a row a
  card's picture (and its skeleton's, and the pick's) is 16:10, not the
  grid's 4:3, under 600 px (sitereds390: the pick's name and two cards'
  on the first two screens of a 390 x 844 phone in en/de/fr/es; the
  third's was 1 px past at 4:3); a model page's
  comments are held by `#comments-hold` (bones, the height of an empty
  section and its box) until drawn, its "I built it" box is shown from
  the server, and its owner's Add a picture sits over the picture
  (`.on-picture`) while there is no strip (`model_page_flow` accepts
  either place); Like on /m/ and Follow are drawn at once and roll back
  with why if refused. Measured with site273's scripts (CLS at load and after
  scrolling, the footer's bottom against the window's, lazy pictures in
  the first screen, every control's transition with and without reduced
  motion, an `:active` rule per kind, Like and Follow's time to draw).
  Since sitepolish (2026-11-23, docs/DESIGN_SYSTEM.md "Width", "Empty",
  "Gate", "Own, Want and Save"): every page keeps `--gutter` from the
  window's edge (16, 24 from 600 px, 32 from 1200 px); `.state` is a quiet
  panel, centred, its line solid (uxfixJ); a list with nothing in it is
  the one empty state, `.state.empty` (`web/card.js` `emptyHtml`, or the same
  markup in a page: `.state-pic` with the list's icon, one line, at most one
  `.cta` way on): Notifications' inbox, Done and a kind with none, the feed
  following nobody and quiet, a list of yours, a search that found nothing,
  a challenge's quick build with no entries; Settings and Notifications signed out are a `.gate`
  panel; a card's Save shows with a mouse only on the card's hover or
  focus, or while kept (always on touch), and only its icon in a phone's
  two-up grid; the feed is `--page` wide as Notifications is. Seen by eye:
  `bench/results/sitepolish-2026-11-23/` (shots.mjs, pair.py, LOOK.md).
- `model card` (`web/card.js`, 2026-10-22): one renderer, `cardHtml(model,
  {earned})`, a pure string function; `modelCard` parses it in the
  browser (gallery, landing strip, /profile), and the server's pages
  draw with it through `api/_card.js` (a pass-through in a checkout;
  `tools/deploy.sh` copies web/card.js over it in each function): /u/
  (earned on a designer's page), /c/, and a model's remixes on /m/ (in
  `.models.compact`; the `.mini` card is gone). Its picture is 4:3: since
  2026-10-24 the app's own 480 x 360, nothing behind the model, on the
  frame's `--picture-ground` (the theme's: a lit dark grey, or the light
  ground the app drew before), an older one the 1200 x 630 cut by
  `object-fit: cover`; Tested is a `.pill.good`. The Assistant or Brickify
  mark is `madeOf(model)`: `made_with` as the app said (`cardOf` passes it
  from `directory_card`), else the `ai-designed`/`brickify` tags; its title
  says which, and only where its owner chose to show it (`madePublic`,
  `made_with_shown`, below). `card_check` holds a hand-built model tagged
  ai-designed unmarked, an untagged one of Claude's marked (red on base),
  and the model page's fact on HouseMod02 (shown) alone, never HouseMod01
  (tagged, not shown). Since
  2026-10-26 (site277, from site273's review) the marks are one row
  (`.marks` one pill tall; a mark that does not fit is left off whole),
  and a mark 90% or more of a page's cards carry (four cards or more) is
  not shown: `quietMarks` names it on `<body data-quiet>`, the server's
  /u/, /c/ and /m/ pages as they are made, and in a browser again
  whenever cards come onto the page (a MutationObserver the first
  `modelCard` starts; the landing strip puts its cards in frames after it
  made them), before the page is drawn, and site.css
  hides it. The gallery's cards (`like: true`) end in `.social` since
  sitebold (2026-11-23): Like (`button[data-like]`), Comments
  (`/m/<id>#comments`) and Remix (`/app?copy=<id>`), icons with a count,
  0 as a quiet `.n.zero`, then builds; elsewhere likes, builds and comments are
  `.tally`s in `small.acts` on the designer's `.by` line. Titles 16 px at every width. `.models` is 2/3/4/5/6 a row at
  0/600/900/1200/1600 px; card pages are `.wrap.wide` (`--page-wide`
  1600 px, as the header and footer on every page). On the live gallery
  before: marks over 30.7% of a phone's picture in three rows, Tested and
  Assistant on 100% of the cards, 216 cards ending in a lone heart, a
  one-line card 348 px at 1280, 4 a row and 8 cards on the first screen
  at 1920, 2 a row and no header links at 768.
- `picture themes` (`tools/web/picture_themes.mjs`, 2026-10-24, U15): a
  model's card (found by a word in the gallery's search) and page at 390 and
  1280 in each theme, pictured, a corner of each measured on screen: dark in
  the dark theme (under 0.3), light in the light one; the card's picture
  4:3 and clear at its corners, the page's clear. `share_flow` runs it on its
  model; standalone `--url --id [--tests] [--old] --out`. On the live fox
  before U15: 0.83 and 0.93 bright in the dark theme, 480 x 252 opaque.
- `card check` (`tools/web/card_check.mjs`, local only): below.
- `component kit` (`web/kit.js`, `web/icons.svg`, site.css "the kit",
  2026-10-22): `.pill` (`a`/`button`/`summary.pill` 32 px; `.good`,
  `.new`, `.tag`; rows in `.pills`) for a model's facts and tags, its
  Tested mark, the gallery's tag filter (`#chips`), a comment's "its
  builder", the feed's New and whom you follow on /profile; `.tabs`;
  `.avatar` (`avatarHtml`: a tile of `--avatar-1..8` by FNV-1a of the
  handle, the first letter; sizes `.small`, `.big`, `.huge`), on /profile's
  head (`#initial`); `.icon` and `.icon-btn` (`iconButtonHtml`: label
  "Like, 12 likes", the count shown only when not zero, `aria-pressed` for
  a toggle); `toast()`; `details.more-menu` with the header's
  `.menu-list`, closed by a click elsewhere or Escape, and closed with the
  focus in it the focus goes to its summary, never the page's body (a feed
  card's More > Follow, its sign-in ask closed by Not now: feedfix,
  bench/results/feedfix-2026-12-06/followwalk.mjs --close=notnowkey). `web/_kit.html` at
  `/_kit` (served by the stand-in, never deployed: tools/site.py skips
  "_" names) shows each.
- `scroller` (`web/scroller.js`, site.css "the scroller",
  docs/DESIGN_SYSTEM.md "Scroller", scroll367, 2026-10-30): every row
  that scrolls sideways is one primitive: `.models.scroller` (the landing
  strips, the gallery's shelves, Pinned on /u/ and /profile, a model
  page's More by / Similar with a See all in `.scroller-head`),
  `.pills.scroller` (the gallery's and library's kinds, `.inset` in a
  toolbar, a person's badges on `/u/<handle>` under 900 px, wrapping
  beside the page: `awardsHtml(..., { row: true })`), `#pictures.media-strip.scroller`, `.build-strip.scroller`,
  `nav.tabs`, an inner page's `.page-toc ul.scroller` under 900 px, and
  the boxes `.table`, docs `.code > pre` and /admin's `.card.scroller`. It
  scrolls inside itself (`overscroll-behavior-x: contain`, never the
  page), a row snaps to its items' starts and bleeds into the 16 px
  gutter, `data-more` fades only the sides with more, Previous and Next
  (`.icon-btn.small.scroller-go`, after the row, anchor-positioned at its
  ends) page by what is in view for a mouse and hide at their own end, a
  row is named (`role="group"` + its heading; a table `role="region"`,
  `tools/docs_site.py` `named_tables` for the docs), one with nothing
  inside to focus takes `tabindex="0"` while it overflows, the scrollbar is
  thin and shown on hover and focus, smooth only without reduced motion.
  `/_kit` shows a row of cards and a row of pills. `design_flow` judges
  every one on every page at start and end (below).
- `design browser flow` (`tools/web/design_flow.mjs`, preview check
  `[design]`): every page and dialog, below. Its pages and the states it
  opens are `tools/web/site_pages.mjs`, shared with the accessibility flow.
  Since 2026-10-30 (scroll367) also every scroller: named, contained,
  thin bar, a row snapped, reachable by keyboard when it overflows, and
  scrolled to each end its `data-more` and fade right, its Previous or
  Next hidden at its own end, shown to a mouse only, never over the view.
  Since 2026-11-23 (homefix) also every page's width: its first drawn
  `main .wrap` at the header's left and right edges within a pixel (one
  page width, site.css `.wrap`), named page by page; Talk's server-made
  pages, which it does not visit, held by tests/test_page_width.py.
- `one card, one set of ways into the studio` (sitefixC 2026-12-11, sitewalk
  #7; `web/card.js` `goHtml`): every model's card (`article.model[data-id]`,
  gallery, profile, More by, lists, the kit) and home build post
  (`article.post.build`) ends in `.go` (the gallery's pick `.pick-go`):
  **Build it** (`[data-verb=build]`, `/app?view=ID&build`, only where
  `steps > 1`) then **Open in the studio** (`[data-verb=open]`,
  `/app?copy=ID`, a model page's words and place), small ghost buttons
  (the pick's Build it alone yellow); never a bare "Studio". They share a
  row while both labels fit (`flex: 1 1 0; min-width: fit-content`) and
  take a row each where not; on a card whose words are under 200 px (two a
  row on a phone, `@container card-words`) they are the card's underlined
  links, same words and order (design_flow judges an underlined, unboxed
  `.cta` as a `.link`). `design_flow` "cards" compares each model's set
  on home, gallery, profile and More by; `homefeed_check`, `canbuild_flow`
  and tests/test_gallery_shelf.py read it.
- `label fit` (sitefixC, sitewalk #10; `tools/web/design_flow.mjs`
  `labelFit`): at 390 every button's words (its text's own boxes, not an
  icon or a `::before` finger room) inside its box less padding, on every
  page and dialog in English and, pass "langs", every page with a copy in
  de/fr/es with each tab chosen. The buy bar (`api/_sets.js` `buyHtml`,
  `web/directory.css` `.parts-buy`) wraps to a button a row where a label
  does not fit; its More lists files are menu items, not buttons.
- `French spacing` (sitefixC, sitewalk #9; `tools/site_lang.py`
  `french_spaced`): every French word has U+202F before ? ! : ; that end a
  clause (never in a tag, `<code>`, a `{placeholder}` or an entity);
  `site_lang --check` fails on an entry without it.
- `one name and one yellow button` (onecta, 2026-12-06; `tools/web/primary_flow.mjs`,
  preview check `[primary]`; the count is `tools/web/yellows.mjs`, which
  `design_flow` runs on every page too): the studio's way in is "Open the
  studio" everywhere ("Open in the studio" for a model; de/fr/es from
  web/_lang), and a screen shows at most one yellow button: the header's
  Open the studio steps back to a secondary button by site.css "One yellow
  a screen" (`body:has(main .cta:not(.ghost …))`) on a page whose content
  has its own primary (a model's Build it, the home's Open the studio,
  signed in Share a build); feed posts' verbs, the gallery's Share yours,
  a picture's View in 3D and the beta bar are never yellow. The flow
  visits the home, the gallery, a model's page, a profile, Talk, the docs
  and /de at 390 and 1280, light and dark, signed out and in, scrolls each
  a screen at a time, and fails a screen with two yellows, a header door
  not named in the page's language or on two lines from 320 px (where the
  bar is short the Brickworks word gives way to the cube first; under
  320 the words may wrap; site_lang_flow holds the same on every page it
  opens in four languages), any link or button saying "Open the
  app", "Start building", "Open in Brickworks" or "Open Brickworks", and a
  beta bar over 32 px at the top (at 390: not after the footer, or any of
  the top held). `node tools/web/primary_flow.mjs [--root=DIR]
  [--only=home,model] [--out=DIR]` ("primary flow: N passed, 0 failed");
  with `--root=<pre261's tree>` it shows the before (the gallery's phone
  screen: Join, Open the app, Share yours). `tests/test_one_door.py` holds
  the words in web/, api/ and the three tables. The model page's "With
  your Claude" has its one line under the buttons (`.claude-line`, shown
  with the button by web/model-page.js), and the home's studio tiles name
  Build together (`#together`).
- `one page layout` (listkit, 2026-11-23; `tools/web/layout_audit.mjs`,
  run at the end of `design_flow`, so by `[design]`; `--no-layout` leaves
  it out): every list, signed-in and words page on the one head
  (`.page-hero` > `.page-head`: h1 and one lede left, `.page-acts` right,
  `.tabs` on the band's foot), list pages on `.list-layout` (the list
  from the left edge, a 320 px aside on every list page, its column kept
  while empty, so the list is the feed's width on every list page; and
  pages sharing a tab bar, the head's tabs or Talk's boards, with their
  main column at one x and width, within a pixel) with `.list-row` rows, `.state` empty
  and `.pager` more: /feed, /notifications, /talk, /talk/b/<board>,
  /talk/new, /lists, the gallery's five addresses and its search,
  /settings, /faq, the legal pages, /takedown, /changelog, /compare,
  /share-model; object and landing pages held to the width only. Run
  alone: `node tools/web/layout_audit.mjs [--out=DIR] [--root=OLD]
  [--url=<preview>]` ("layout audit: all ok"). Each fault is named and the
  page measured on past it; every h1 is held to the tokens (32 px under
  the head's top, 16 on a phone) as well as to the feed's. On rel-m323
  (630700306) it fails /notifications four ways at 1280: its h1 111 px
  under the head's top, the head padded 72, the h1 outside a
  .page-title, its list not the site's; on 237645b19, before the
  notifications' aside, it fails /notifications' list at 1216 px against
  the feed's 864. Talk's lists and its new thread
  are drawn here by `design_stand_in.mjs` (three threads, the boards'
  counts).
- `accessibility browser flow` (`tools/web/a11y_flow.mjs`, preview check
  `[a11y]`) and `keyboard browser flow` (`tools/web/keyboard_flow.mjs`,
  `[keyboard]`): axe and the accessibility tree's names on every page,
  and the site's journeys by keyboard alone; below, "The site for
  everyone" (docs/DESIGN_SYSTEM.md "Accessibility"). At a touch width
  (a phone's, or `--widths=820t`, an iPad's) a11y_flow also fails every
  target under 44 x 44 where a finger lands (`tools/web/finger_targets.mjs`,
  the device walk's own measure; `--targets` for that alone, a sweep of
  every page in minutes: `node tools/web/a11y_flow.mjs --targets
  --widths=375,820t --themes=light`). The room round a pill, a card's
  designer, a word-link and Save's halves is `site.css` "A finger's
  target" (touchfit, 2026-12-04). The sweep measures the whole page,
  each target scrolled to where a finger's reach round it shows, and a
  FAIL names what cut it ("X over it": two rooms meet, grow the gap
  between them; "its own box ending": no room yet) (touchfit2). A target
  cut by a pinned bar (a sticky or fixed header) is scrolled to the middle
  and measured again, as a finger scrolls it out from under the bar
  (phonewalk2: the model page's Save under the header read 39 to 41).
- `ask dialog` (`web/kit.js` `ask` and `tell`, `dialog.ask` in
  `web/site.css`; dialogkit, 2026-11-23): the site's own question before an
  act, where the browser's `confirm()` and `alert()` were (32 of them, on
  /admin, /settings, /profile, a model's page, Talk and Block), with its
  `ask flow` (`tools/web/ask_flow.mjs`, preview check `[ask]`); flows
  answer it with `tools/web/asks.mjs` `answerAsks`; `tools/check.sh
  --lists` names any `confirm(`, `alert(` or `prompt(` that comes back.
  Below, "The site's own ask" (docs/DESIGN_SYSTEM.md "Ask").
- `theme choice` (2026-10-22, docs/SOCIAL.md U1): System, Light or Dark,
  a `.segmented` row of three buttons, the chosen one `aria-pressed` and
  edged in `--accent-edge` (the yellow in dark, `#a67c00` in light: the
  yellow was 1.33:1 there). In the footer of every page, on Menu at a
  phone's width (inside `details.menu`, under the links; the header keeps
  its four things) and in Settings › Appearance on /settings (`#theme-part`). The light
  set in `web/site.css` is keyed on `<html data-theme="light">` and, with
  no choice, on `prefers-color-scheme: light`; the two copies must be equal
  (`tests/test_site_contrast.py`, which also measures every text token on
  every surface at 4.5:1 and the edges at 3:1, in both themes, and that the
  browser bar's colours are the page's). `web/theme.js`, a plain script in
  every page's `<head>` before `site.css` (static pages by
  `tools/site_shell.py` from `web/_shell.html`, the server's by
  `siteChrome().head`), sets `data-theme` and the two `theme-color` lines
  from `localStorage["brickworks.theme"]` before the first paint, follows
  another tab's choice (`storage`), and handles any `[data-theme-choice]`
  button. Signed in it loads `web/theme-account.js`: once a tab it asks
  `GET /api/account?op=theme` (`{theme, chosen, ready}`) and applies the
  account's; an account with none takes the browser's; each choice goes
  `POST /api/account?op=theme {theme}` (`{theme, kept}`). Column
  `profiles.theme` (`supabase/theme.sql`, **not applied to the live
  project** until the lead applies it): before it, GET answers `system`,
  `ready: false` and POST `kept: false`, never an error. Deleted with the
  account (profiles cascades). /m/<id>/embed keeps following the system:
  it sits in somebody else's page and runs no script.
- `theme browser flow` (`tools/web/theme_flow.mjs`, preview checks
  `[theme]` and `[theme_account]`): below.
- `the site in German, French and Spanish` (2026-11-01): the landing page
  and the download page at /de, /de/download, /fr, /fr/download, /es and
  /es/download, and then the plans, the FAQ (its JSON-LD's questions and
  answers too, as search results show them), the comparison, the gallery's
  chrome and the LDraw library (/de/plans, /de/faq, /de/compare,
  /de/gallery, /de/library...; `tools/site_lang.py` PAGES), each the English
  page with its words from
  `web/_lang/<code>.json`, written into `web/de/`, `web/fr/` and `web/es/` by
  `tools/site_lang.py` (`--check` in `tests/test_site_lang.py`, which also
  fails on an English run with no words, and on a `say("...")` or
  `counted(n, "...")` in a script a copy loads, or a label the API hands the
  gallery and the library, with none; `--missing=de` lists both). The
  gallery and the library keep their own address when they rewrite it
  (`location.pathname`). Served
  by `tools/deploy.sh`'s overrides for a folder with an `index.html`, with
  308s from `.html` and a trailing slash. The language: the one chosen in the
  footer's Language (`select[data-lang-choice]`, `web/_shell.html`, showing
  the kept choice on every page) or the
  app's Settings (`src/ui/language.gd` keeps it in `localStorage`
  "brickworks.lang" too), else the browser's first the site has, else English
  (`web/theme.js` `brickworksLang`): an English page with a copy gives way to
  it before it is drawn (its `link rel=alternate hreflang`), and every link to
  `/app` carries `?lang=<code>`: the page's own by theme.js's `carry()`, one a
  script draws later (the home's feed, a set's, a challenge's, the 3D
  frame's) through `web/card.js` `appAt`, which asks `brickworksLang.app()`
  for the same language; `tools/site_lang.py --check` (`unapped`) fails a
  script under `web/` that writes `/app` by hand (sitefix325, 2026-11-23).
  A studio link with the page's own query (`?view=<id>`, `?copy=<id>`,
  `?new=1&parts=<set>`, `?new=1&library=<id>`, steps, asks, cards, the
  feed) is served as `href="/app"` (or `?lang=xx`) `rel="nofollow"` with the
  whole address in `data-app` (`web/card.js` `studioAttrs`/`toStudio`, read
  with `studioOf`; the server's pages through `api/_directory.js`), and
  theme.js makes it the href on a press, focus, key or click, never a hover
  (a crawler's headless Chrome fires a trusted pointerover at 0,0 on load).
  Crawlers took ~20,600 studios in 6 hours from these links (crawlcut,
  2026-12-20); `web/robots.txt` disallows `/app` and `/e/`, and every path
  ending in `/parts.csv`, `/parts.xml` or `/parts-pab*.csv`, whose links are
  `rel="nofollow"` (PerplexityBot took both for every set it read,
  robotsparts, 2026-12-24; `tests/test_seo.py` reads the rules as RFC 9309
  does). Check:
  `tests/test_sets.py`, `test_model_page.py` and `test_home_shelf.py` (no
  `href="/app?` with a query), and
  `bench/results/crawlcut-2026-12-20/links_check.mjs` against a relay (set,
  model, steps and embed pages, served and in a browser: focus, right click,
  click, Enter and a tap open the studio at the whole address, en and de).
  A copy's link to a page the server makes in each language (`SERVED`: /u/,
  /m/, /c/, /library/, /talk, /village) opens its copy; `--check` (`unserved`)
  fails when `tools/deploy.sh` serves a `/($langs)/<where>` from the API that
  SERVED does not name (uxaudit13 #9: /de's "Zum Dorf" opened /village; the
  week's Start is `appAt`, `tests/test_home_shelf.py`).
  The home's first posts, written at deploy for every language at once
  (`tools/web/home_shelf.mjs`), say their lines as each is drawn
  (`web/home-feed.js` `buildPostHtml`), never while composing. The scripts' words (`web/download.js`,
  `web/card.js` `say`/`number`, the header's account in `web/follow.js`) come
  from the language's one words file, `/<code>/words.js?v=<its bytes>`
  (`tools/site_lang.py` `words_at`; server pages `api/_directory.js`
  `wordsScript`), deferred ahead of the page's own scripts and kept a year
  (`tools/deploy.sh`; sitefixA: the inline `#site-words` made each copy
  7-27x its English page; `web/theme.js` still reads one on a page kept
  from before). The app's loading page (`src/boot/shell.html`)
  says its words in `?lang` or the kept language. The sign-in's dialogs
  (`web/account.js`: the way in, the code's step, the server's answers from
  `api/otp.js` and orangecheck's, orangecheck's own words, the age question
  with its months by `Intl`) say every word through `say()`: from the copy's
  words file, or on a page with no copy (/profile, where the header's
  Sign in and the app's orangecheck go) from `/<code>/words.json`, which
  `tools/site_lang.py` writes beside the copies; a literal with an English
  word left in account.js fails `--check` (`SAID_ALL`), and so does one in
  First steps (`web/first-steps.js`, opened after the age question; its
  Follow buttons, `web/follow.js` `followButton`, say Follow, Following,
  their titles and answers through the same `say`) or what
  the profile API refuses a handle with (`TOLD_IN`: `api/people.js`
  `saveProfile`, `api/_names.js` `handleTrouble`). **A set's page in each
  language** (`/de/library/set/<number>`, `/fr/...`, `/es/...`; deploy.sh's
  route sends `&lang=` to `?op=catalog_set`, the stand-in and the relay map
  it too): `api/share.js` writes it inside `inLanguage` (`api/_directory.js`),
  so `api/_sets.js` `setPage`, `facts` and `structured` say every word
  through the same `say`/`counted`/`themeSaid`/`number` (their words a
  `SAID_ALL` scope), with the copy's chrome (`_site_<code>.html`, the
  gallery's copy) and its words (`_words_<code>.json`, the copy's
  words.json, and its `_words_<code>.js` named in the page for `web/set-page.js` and
  the parts list in `web/model-page.js`); `<html lang>`, a canonical and
  og:url of its own, hreflang en/de/fr/es and x-default (English) on every
  set page, English too, links to the library and other sets in the
  language. The set's name is as LEGO® publishes it. Another language is a
  404.
- **A model's page in each language** (languages4, 2026-11-01:
  `/de/m/<id>` and `/de/m/<id>/v/<n>`, `/fr/...`, `/es/...`; deploy.sh's
  routes send `&lang=` to `?op=page`, the stand-in and the relay map them):
  `api/share.js` writes `sharePage`, `noVersionPage` and `gonePage` inside
  `inLanguage`, every word of its chrome through `say`/`sayHtml`/`counted`/
  `number` (`tools/site_lang.py` `SAID_ALL`: those and their sections, the
  version lines of `api/_versions.js`, the step counts of `api/_steps.js`,
  the cards and Share's sheet of `web/card.js`, and the page's scripts
  `web/model-page.js`, `start3d.js`, `share-sheet.js`, `scroller.js`,
  `report.js`, `follow.js`), its dates as the language writes them, a
  version's lots in the parts list's colours, `<html lang>`, a canonical
  and og:url of its own, hreflang en/de/fr/es and x-default (English) on
  the English page too. What its builder wrote stays as written: its name,
  description, tags, notes, photo lines and comments. A card on a copy
  (`web/card.js` `cardHtml`, `buildCardHtml`) links to the model's copy,
  so the gallery's copy opens `/de/m/<id>`; a profile (English) opens
  `/m/<id>`, which `web/theme.js` sends a German visitor on to by its
  alternates. Another language is a 404. `/sitemaps/models-de.xml`
  (`-fr`, `-es`; `?op=sitemap_models`) lists each listed model's copy,
  and `/sitemaps/index.xml` names them. A copy of a catalogue part carried
  in a model's own file (`8880 - 3001.dat`, a sub-file titled `0 3001`) is
  named from the catalogue in its parts list, as the part is
  (`api/_parts.js` `copy_of`); one the catalogue does not know keeps the
  file's name. The guard: a capitalised literal outside `say()` in any of
  those scopes fails `tools/site_lang.py --check`, `say(a ? "x" : "y")`
  counting as said; a key's name (`"Escape"`) and a reason to sign in,
  which `web/account.js` says, are not English left.
- **Where a model's copy leads, in its language** (languages5, 2026-11-01):
  a designer's profile (`/de/u/<handle>`, `/fr/...`, `/es/...`;
  `api/people.js` `profilePage` draws `profileHtml` inside `inLanguage`; `/api/people?op=page&lang=`) and
  an LDraw set (`/de/library/<id>`; `/api/share?op=set&lang=`,
  `api/_library.js` `setModel`), each with `<html lang>`, a canonical and og:url of its own,
  hreflang en/de/fr/es and x-default, and every link in the language (a
  copy's links to a profile, its designer's, More by, a build's, a comment's
  and More like's, open the profile's copy: `${langAt()}/u/`); the
  embed (`/de/m/<id>/embed`; `/api/share?op=embed&lang=`), whose snippet on the copy
  opens it and names its frame in the language; the inline 3D view's own
  words (`tools/viewer/inline.js`, bundled into `web/viewer3d.js`). deploy.sh's
  routes, the stand-in and the relay map all three. What the server tells a
  visitor is said in the page: an answer's `error` and `why_not` through
  `told()` (each sentence an entry: `tools/site_lang.py` `TOLD`), a
  challenge's rules and what a model breaks of them from the rules themselves
  (`rules`, `check`: `web/card.js` `rulesSaid`, `brokenSaid`), the app's
  reasons a model is not Tested a piece at a time (`web/model-page.js`
  `whySaid`; a piece it has no words for marked `lang="en"`), and More like's
  line from its pieces (`api/_alike.js` `alikeOf`, `web/card.js`
  `alikeHtml`: three themes and "+N", the tags `lang=""`, wrapping, never
  cut). What people wrote stays as written, marked `lang=""` where the page
  cannot know its language (a motion's name, a tag); `site_lang_flow`'s
  `readable` reads neither that nor `lang="en"` as English left. The guard: an `error` or
  `why_not` shown not through `told()`/`say()` fails `tools/site_lang.py
  --check` (`untold`), as does a link to a profile written `/u/` (`unled`),
  a word left between two templates, a
  `"Brickworks <lowercase>"` sentence outside `say()`, and a server sentence
  (`API_WORDS`: `_tested.js` SAID and FAILED, `_trust.js` UNDER_13) with no
  entry.
- **The last pages the site links to, in its language** (languages6, 2026-11-02):
  `/challenge` (`web/de/challenge.html` and the rest; a challenge's own
  link `/de/challenge?id=N`, `api/_challenges.js` `challengeHead` with its
  title, words, canonical and alternates in the language, deploy.sh copying
  each copy to `_challenge_<code>.html`), `/collections` (the gallery on
  its Collections tab, a page of `tools/site_lang.py` PAGES) and a
  collection's `/c/<id>` (`/de/c/<id>`; `api/people.js` `listHtml` inside
  `inLanguage`, `?op=list_page&lang=`),
  your own `/profile` (what you earned said by the server in the page's
  language: `?op=profile&lang=`) and `/settings`, each with hreflang
  en/de/fr/es and x-default. What the server tells you there (why you may
  not vote, a handle taken, a picture refused, an account deleted, a
  feedback's thanks: `api/_feedback.js` `THANKS`) has an entry and is shown
  through `told()`. The Tested reasons on a model's page name each part
  and colour as its parts list does (`web/model-page.js` `namesSaid`,
  from the list's `said` and `colour_said`; a name it has none for marked
  `lang="en"`), German writes a capital after a colon (`afterColon`) and
  French a narrow space before a colon or semicolon (`stop`); each French
  and Spanish reason is worded so no word agrees with a part's gender.
  What people wrote stays as written. The guard: `tools/site_lang.py
  --check`'s `unled` reads every script a copied page loads (an English
  link to any page with copies fails), `untold` reads accounts, avatars,
  plans and feedback (`TOLD`, `TOLD_IN`), and `API_WORDS` holds
  `_feedback.js`'s `THANKS`. The relay answers `/challenge?id=N` as
  deploy.sh routes it.
- **Every page the site links to, in its language** (languages7, 2026-11-02):
  the account menu's `/feed`, `/notifications`, `/builds`, `/feedback`,
  `/beta` (the beta's hub; `/beta-hub` answers 308 there); the footer's `/terms`, `/privacy`,
  `/guidelines`, `/takedown` and `/changelog`; the page not found and the
  connector's consent page (`/de/oauth/authorize`, `web/de/oauth/
  authorize.html`). The docs have copies too, their words English (below). The feed's and the
  notifications' lines are said whole by the server in the language asked
  (`?op=feed&lang=`, `?op=notifications&lang=`: `api/_follows.js`
  `feedSaid` and `api/_notifications.js` `noticeSaid` return `line` with
  `{who}` where the language puts the name; the page fills it in), their
  dates as the language writes them. A notice has no `did` any more (a
  piece of an English sentence no language could finish): the flows that
  read one (notifications, comments, mentions, challenges) read `line`.
  The feed keeps `did` for the English email digest (`api/_comments.js`). Each rule page's copy opens with one
  line that the English text binds (`tools/site_lang.py` `BOUND`,
  `BINDING`, `.binding` in `web/site.css`), linking to `/terms?lang=en`,
  which `web/theme.js` honours once without changing the choice. The
  changelog's copies are filled by `tools/site.py --changelog=<code>`: heads,
  dates and links in the language, each release's notes as written,
  `lang="en"`. The page not found (`web/404.html` `data-missing`) has a copy
  at the address asked for under `/de` (deploy.sh routes `/de/<anything>`
  to `/de/404.html` with a 404; theme.js sends a German visitor there from
  the English one). A beta hub card is our note, `lang="en"`. The guard:
  `SAID_ALL` reads feed, notifications, builds, beta, beta hub, takedown,
  the consent page and the server's notice and feed lines; `TOLD` adds
  `_beta.js`, `_notifications.js` and `oauth.js`; `unled` catches an
  English link to any of these pages, the server's pages' links to the
  takedown page and the guidelines included; and a page with no
  `</head>` to carry its scripts' words stops the copy (the consent page
  had none, and said everything in English).
- **A parts list's names in the visitor's language** (languages3,
  2026-11-01): a set's page, a model's and an LDraw set's ask their list
  with `?lang=<code>` (the page's language, or on a page with no copy the
  visitor's: `brickworksLang.chosen()`), and `api/share.js` `partsAnswer`
  adds to each lot `said`, `colour_said` and `category_said` where the app
  has words for them (`api/_parts.js` `partNames`/`namesOf`), the shops'
  lists keeping the shops' names. The names are the app's own:
  `tools/export.sh web` runs `src/dev/write_part_names.gd`, which writes
  `<build>/part_names/part_names_<code>.json` from `PartsBin.tile_name`
  through `PartWords.part`, `PartWords.colour` and the category's entry
  in `locale/<code>.po`; deploy.sh puts each beside `/api/share` as
  `_part_names_<code>.json` and fails without them; a checkout reads its
  own `build/web/part_names`. `web/model-page.js` shows the said name (the
  LDraw name on its tooltip) and the said colour and kind heads, each
  marked `lang` where the page is not in it, and a name the app cannot
  say whole as LDraw writes it, marked English. `cli:parts page probe`
  proves the names are the app's; `cli:site language flow` the pages. The library's and the gallery's themes are the app's (`locale/<code>.po`, context "theme", by
  `web/card.js` `themeSaid`, LEGO® and LEGOLAND® marked as the app draws
  them), and `tests/test_site_lang.py` fails on a theme of the catalogue
  with no entry.
- `site language flow` (`tools/web/site_lang_flow.mjs`, preview check
  `[site_lang]`): below. A unit proves its site pages before a release
  with no `--url` (this checkout's `web/` and `api/` served by
  `design_stand_in.mjs` as the deployment's routes serve them), plus
  `--app=http://127.0.0.1:PORT/index.html` from a relay's export for the
  loading page; a `--url` whose `/` is a web export (a relay's
  `--static`) is refused at once (exit 2, reds22: speed2 and speed3 read
  every site page's FAIL off the app there). Its `--pages=words` (sitefixA): each page in
  de/fr/es at most 1.5x its English bytes, its words file asked before its
  scripts, no script word drawn in English first (a watcher from the
  document's first byte; a text the served page itself holds, such as the
  name "Studio", is the page's, not a flash), the share sheet's
  link/targets/embed the bare `/m/<id>`, the challenge in the language
  where it has words (English marked `lang="en"` where not), and a second
  page taking `words.js` from the cache (`tools/web/serve.py --cached`, or
  the deployment). The model and designer it opens, as the model and lead
  checks do (`subjects()`): the stand-in's, or a deployment's first listed
  model and its designer (reds18: the stand-in's own were asked of live,
  "no model"). A model's page leads with Make your own version and Build it
  (loop2), its embed code opens `/m/<id>/embed` in no language (TEN #4),
  /library's every-theme list (`.set-themes`, a deployment's) its themes'
  names. The parts lists' names need an export's `build/web/part_names`
  (api/_parts.js partNames): copy one in for a local run. Python:
  `tests/test_site_lang.py` (copies' bytes and order), `tests/test_pagecache.py`
  (one name for copies and server pages, the immutable route).
- `a challenge in other languages` (`supabase/challenge_words.sql`, sitefixA,
  **not applied**: additive, the lead applies it): `challenges.words`
  `{de|fr|es: {title, brief}}`, `challenge_words(ids)` read by
  `api/_challenges.js` `challengeWords` (404 before the file: no words, the
  pages as before), `challenge_words_set` by /admin > Challenges > a
  challenge > In other languages (`op=challenge_words`, audited) and by
  `op=challenge`'s `words`. `web/card.js` `challengeSaid`/`challengeInto`
  say it on the home card, the gallery's strip, `/challenge` (title, brief,
  next, past) and the head of `/challenge?id=N`. Proof: `tests/test_challenge_words.py`,
  `bench/results/sitefixA-2026-12-11/sqlcheck.mjs` on a throwaway local Postgres.
- `comments on a shared model` (`supabase/comments.sql`, `api/_comments.js`,
  `api/people.js`, 2026-10-18; **not applied to the live project**: the
  owner applies it at release, after `trust.sql` and before the deploy;
  `docs/COMMUNITY.md` "Comments" has the rules). `model_comments` (model,
  version, step or none, author, body 1 to 1,000 plain characters, `at`,
  `edited_at`, `hidden_at`, `removed_at`/`removed_by`), `comment_settings`,
  `mail_choices` (off by default), `comment_digests`, and `reports.comment`;
  no grant on the new tables to anybody, the service role too: only the
  functions (`comment_trouble`, `comments_on`, `add_comment`,
  `change_comment`, `set_comments`, `admin_comments`,
  `admin_remove_comment`, `mail_choice`, `claim_comment_digest`,
  `finish_comment_digest`, `comment_digest_kept`, `comment_model`), and a
  trigger refusing under 13, barred and closed whatever writes. `GET
  /api/people?op=comments&id=X&v=N` (oldest first; each `said` "on step 7 of
  version 2", `older`, and `on_step`, the step of version N it shows on, or
  null once a version between changed that step or one before it; `you`:
  `may_write` and `why_not` in words); `POST ?op=comment` (10 an hour, 50 a
  day), `?op=comment_change` (edit, remove; hide, show for the owner),
  `?op=comments_open&id=X`, `?op=mail`; `?op=report` takes `comment`; the
  knock also sends each owner's day's email, a test's dry. The model's
  page draws them (`web/model-page.js`, the section from `api/share.js`
  `commentsSection`, the step picker of the version shown); `/profile` has
  the email box; `/admin` lists the newest and the reported, with Remove
  (`?op=uncomment&comment=N`). Before comments.sql: none shown, "not open
  yet", the admin page as before.
- `comments on a step` (`src/ui/step_comments.gd`, `StepComments`; wired in
  `src/main.gd` `_load_comments`, `_comments_opened`, `_send_comment`): in
  the viewer, a count above the timeline for the step it is on (0, the
  whole model, at either end or with it away); in the step player, a count
  in the top bar for the page. Tapped, the step's comments (`on_step`) and
  a box, or the server's `why_not` and a way to the model's page to sign
  in. The viewer reads no account until a step's comments are opened on a
  device that keeps a session: then an `Account` of the comments' own,
  `keeps = true`, renews it as the site's pages do. `page_state` has
  `comments`, `comments_open`, `comments_shown`, `comment_why_not`,
  `comment_can_write`, `comment_pill`; controls `view_comments`,
  `build_comments`, `*_comment_box`, `*_comment_send`, `*_comment_sign_in`.
  Proved by `share_view_probe` (no network: FakeShared) and the flow.
- `comments browser flow` (`tools/web/comments_flow.mjs`): below. Since
  2026-10-22 it proves replies too (once the list says `replies: true`; on
  a deployment without `replies.sql`, that nobody is offered Reply and the
  API says not open yet): locally on a relay with `--hold=replies` over the
  live project, throwaway accounts deleted at the end.
- `replies to a comment` (`supabase/replies.sql`, 2026-10-22, docs/SOCIAL.md
  U8; **not applied**: apply after comments, follows, challenges,
  designers, gallery_tabs and notifications, whose functions it replaces,
  each marked REPLACED LATER and guarded in `tools/apply_sql.mjs`).
  `model_comments.parent` (nullable, cascades with its comment), `add_reply`
  (a reply to a reply joins its thread; on the comment's version and step;
  a comment's rules and limits), and `comment_parent_shown`, the one rule:
  a reply is shown only where its comment is (page, cards' counts, a
  designer's numbers, the day's email, notifications). `notification_rows`
  tells a comment's author of each reply, and whoever replied in the
  thread of each reply after theirs (kind `reply`, `yours`), on any model.
  `POST /api/people?op=reply {id, body}`; the list says `parent` on each
  and `replies: true`. Proved by `tools/replies_try.sql` in a rolled-back
  dry run (the command in the feature map), and the comments flow.
- `comment threads on a model page` (`web/model-page.js` `startComments`,
  `web/directory.css`): the newest thread first, its replies oldest first
  under a line; each with its writer's avatar (`avatarHtml`), Designer on
  the model's owner's, a step comment's step as `a.pill.step` to
  `/app?view=<id>[&v=<n>]&step=<n>`; Reply under each comment opens
  `form.reply-new`; the box is shown signed out ("Sign in and add it"),
  sending asks to sign in and keeps the words. Hiding or removing a
  comment hides its replies. `model_page_flow` checks it on the stand-in's
  watchtower at 390 and 1280, light and dark, in and out
  (`*_comments.png`).
- `open a shared model at a step` (`src/main.gd` `_viewing_step`, from
  `--step=<n>`): taken up as Build it pressed while the steps were being
  worked out (`_build_wanted`), so the step player opens at page n.
  `step_link_probe` proves it (no network: a stand-in for the link).
  Build it on the model's page is `?build` (`_viewing_build`, from
  `--build`, viewer218 2026-10-24): the step player at step 1 in one press,
  or at the page this device was building it at (`BuildSteps.recall`
  building); it was the viewer on the finished model, its own Build it,
  then Start on the cover (walk180 W3). The picture (View in 3D) is still
  the plain viewer. `viewer_steps_probe` (windowed) proves both, and
  `share_flow` on a deployment presses Build it on a real page.
- `follows and the feed` (`api/_follows.js`): `supabase/follows.sql`,
  2026-10-18. `GET ?op=follows&handle=X` (counts, and with a session
  whether the caller follows and may, why not in words), `POST ?op=follow`
  `{handle, on}`, `GET ?op=following&handle=X` (whom X follows, only when
  X chose to show it), `POST ?op=follow_choice` `{shows}`, `GET ?op=feed`
  (`&before=`; the first page marks the feed opened), `GET ?op=feed_count`;
  `POST ?op=mail` takes `models`, `versions`, `photos`, `remixes` beside
  `comments` (`mail_kinds`), and the day's email has a feed section
  (`renderCommentDigest`, `feedSaid`). Before the file is applied every one
  answers as "not open yet" and nothing else changes.
- `your feed page` (`web/feed.html`): with `web/feed.js`, `/feed`, signed in,
  newest first, one link a row, New on what came since the last opening and
  after the follow that brought it (`isNew` in `api/_follows.js`, from
  `supabase/feed_new_rows.sql`'s `feed_followed_at`, 2026-10-25, walk256's W7:
  a new follow's backlog was marked New; `since_follows` in the answer says
  the rule is in force, and before the file New is by the last look alone;
  `first_steps_flow` checks Cy's feed right after the follow, and
  `tools/feed_new_rows_try.sql` the function in a dry run),
  Older for the page before; signed out, Sign in. Since 2026-10-22
  (docs/SOCIAL.md U7) what the people you follow made (`follow_page`),
  Notifications a tab beside it (`.tabs`, each with what is new in it);
  before `supabase/notifications.sql` it is the feed of before, your
  models' news in it too. Since U9 (docs/SOCIAL.md, 2026-10-22) a feed you
  look at: `ol#rows` of `li.feed-row[data-kind]` (`.new`), each a post:
  `.post-head` (the avatar and `a.who` to `/u/`, `.what` the sentence with
  `a.go` the thing's link, New, a `time`), the `q` said (a version's note,
  a photo's words), then the gallery's card (`article.model`, `cardHtml`)
  or `.feed-photo` (the photo, "A build of" its model). `#designers`
  (`.feed-rail`, `ul#people` of `li.person-row[data-handle]` with Follow,
  `followButton` given its state) beside it from 1100 px, under it on a
  phone, leaving out whom you follow and you; `#latest` (Latest on
  Brickworks: `#latest-models` cards, `#latest-photos` a `.build-grid`)
  when signed out (`#signed-out`, Sign in), following nobody (`#nobody`)
  or with nothing in 90 days (`#quiet`). `html[data-feed]` is `ready`,
  `signed-out`, `not-yet` or `failed`. The 60-word lede is gone. Since
  feedself (2026-11-26, `supabase/feed_self.sql`, from sitewalk3's newcomer
  who posted and found the feed empty) your own work is in it too:
  `own_page` beside `follow_page`, put together in time order to the
  microsecond (`withOwn`), each row `mine` and said "You ..." (`feedSaid`;
  one listed without your name says it is on no profile and in no
  follower's feed), never New (`isNew`) and never counted
  (`feed_new_count` unchanged); `li.feed-row.mine[data-mine=yes]`. Rows
  that are all yours count as empty: `#nobody` (now under `#rows`) and
  Latest still show. The home's Following tab draws them with
  `data-mine="yes"` and no Follow (`feedItem`, `buildPostHtml` `mine`),
  and says how to fill it while nobody else is in it. Before the file is
  applied the feed is as it was. Proof: `tools/feed_self_try.sql` (dry
  run: only the viewer's listed work, not link-only, unpublished or taken
  out, nor anyone else's), `tests/test_feed_self.py`, and `feed_flow` step
  4b (Ada's own feed at 390 and 1280, and her nameless sketch kept out of
  Bob's).
- `follow a person and the count on Account` (`web/follow.js`): loaded by
  every page with the site's header, the model page and `/u/`, `/c/`.
  `button[data-follow]` shown once `?op=follows` answers (Follow, Following,
  hidden on your own; signed out it opens the sign-in dialog; a refusal is
  said beside it), and `a[data-account]` in the header: Sign in until you
  are, then hidden for your avatar (below), which carries the count. One
  click on it (bar or phone Menu) opens the sign-in dialog over the page
  where the person is (signinux, 2026-11-14; its `/profile` href is for a
  new tab or a page whose scripts did not run): Not now leaves the page as
  it was; signed in, the page stays, the header becomes the avatar with no
  reload, and `brickworks:signed-in-done` has each page draw what a
  signed-in person sees there (follow buttons, the model page's comments
  and photos, Saved and lists buttons (`web/keep.js`), /lists, /challenge,
  the gallery's Following, /notifications, /settings, /profile). The page
  stays where it was scrolled and the focus on the avatar, a late answer to
  the header's count too. `/profile` opens the dialog by itself only when
  asked (`/profile?sign-in`, the header's link without scripts, or `?then=`
  / `?with=`, which still go back to the app); a sign-out there shows its
  own Sign in. A sign-in or sign-out in one tab reaches every tab
  (`web/account.js`, the `storage` event on `brickworks.session`): the
  avatar drawn with no reload, or the tab loaded again signed out, but for
  one holding words typed and not sent, which keeps them (a page may
  cancel `brickworks:signed-out`, as /admin does to shut behind its gate).
  `/admin` has Sign in at the right of its bar and in its gate, signed in
  in place, still on /admin (sifix 2026-11-15). A read of how a model or
  person stands that answers after Like or Follow went through is dropped
  (`model-page.js`, `follow.js`, counted). Flow: `tools/web/signin_flow.mjs` (local stand-ins;
  `--url=` a deployment, `--web=` an older web/ to see it fail): one click
  at 1280, 430 and 390 (phone Menu), Not now, signed in on the same URL
  with no reload, the scroll and focus kept, the code boxes, orangecheck's
  window's states, /profile signed out, two tabs, /admin, the lockout's
  time, a field's edge 3:1, the connector's page's partial and refused
  codes and stale reads (the last two on `design_stand_in.mjs`).
  `tools/web/sirev_standin.mjs` (the sign-in review's attacks, stood in)
  and `sirev_deployed.mjs --url=` (the same on a deployment) too.
- `the account menu` (`web/follow.js` `showFeedCount`, 2026-10-22,
  docs/SOCIAL.md U7, D10): signed in, `details.more-menu.end.account-menu`
  after the hidden `a[data-account]`, the last thing in `.nav`, after Open
  the app at the far right (2026-10-23; `design_flow.mjs` fails another
  order, and `keyboard_flow.mjs` the Tab to it): its summary `.account-btn`
  is your avatar (`avatarHtml`, 36 px) with `.count` over its corner (what
  is new: notifications and the feed together, as `?op=feed_count`'s
  `count`), labelled "Your account, N new"; its `.menu-list` holds
  `.account-part` (`.menu-who`: avatar, name, @handle; then `nav` links
  `data-place` profile, models, settings, row for row the studio's
  account menu (`src/ui/account_panel.gd`; uxfixJ, uxaudit5: eight rows
  here, four there): for a beta tester `beta-hub`, while the beta is open
  Report a bug, `a[data-report-bug]`, for everyone; notifications and the
  feed are the bell's, Saved and lists the profile's, the theme, Plans,
  Desktop app and Send feedback the footer's),
  for the site's owner alone `.menu-owner` (Admin, the gauge icon, to
  /admin: drawn only from `?op=feed_count`'s `admin: true`, which no other
  answer has, not even false, and kept with who you are; bugbar,
  2026-11-13; `tests/test_menu_admin.py`, console browser flow's section
  11) and `button.sign-out`. Under 600 px (860 and under before 2026-10-26) the avatar menu is hidden and
  `details.menu`'s summary becomes the avatar (`.account-btn`), its list
  the site's links, the same `.account-part`, the theme and Sign out. An
  account with no profile wears `minifigOf(address)` (`avatarOf`), and so
  does the studio's account button since uxfixJ (BwFace `picture_of(person,
  said)`: the same recipe from `minifig_of`, its `/minifig/256/` layers laid
  together, cached by recipe; it drew the address's letter before;
  `tests/test_face_minifig.py` holds its lists and hash to card.js's,
  `avatar_probe` its recipe and the face it draws). Open,
  a header menu is over the beta bar and at most the window's height,
  scrolling in itself past it: Sign out in the window and nothing over it
  at 390x844 and 375x667 with the bar shown (betahome browser flow, back;
  Report a bug had put it under the bar, and at 375x667 it was past the
  window before that; bugbar, 2026-11-13). Who
  you are and the counts come from `GET ?op=feed_count` (`me`,
  `notifications`, `feed`), kept in `localStorage["brickworks.me"]` (for
  the signed-in address) so the next page, a new tab and the next visit
  draw at once (cleared by `signOut()`); /feed and /notifications ask only
  once they have opened. With nothing kept the avatar is a blank circle
  (`.avatar.unknown`, no letter or tone) and `.menu-who` two `.bone` bars
  until the answer: the address's letter only for an account with no
  profile, never before the name's (avatar368, 2026-10-30;
  `account_page_flow.mjs` records every letter the header shows, cold, in
  a new tab and on a return visit).
- `notifications apart from the feed` (`api/_notifications.js`,
  `supabase/notifications.sql`, **not applied to the live project** until
  the lead applies it): `GET ?op=notifications` (session; marks them
  seen) answers `{ready, kept, seen_at, groups: [{model, name, picture,
  link, at, new, unread, rows: [{kind, at, who, by, did, said, link, new,
  unread}]}], unread, fresh}`: comments, photos of builds of your models,
  remixes, `likes` a row a model a day ("10 new likes today", never who),
  `result` a challenge's end (won, or see who did); grouped by the model
  they are about, newest group first (`noticeGroups`, pure). Since
  `supabase/achievements.sql`, `achievement` a level reached ("You reached
  Designer · 3 models, level 2 of 6", a row a track a time levels were
  written down), in a group of their own (`achievements: true`, `model`
  "", no picture, link `/profile?tab=achievements`, unread until opened:
  each row's `read`); `?op=notifications` and `?op=feed_count` write down
  any level reached first (`achievement_mark`, so it is counted at once).
  Since `supabase/challenge_notices.sql`, `challenge_open`,
  `challenge_closing` and `challenge_won` ("“X” is open: enter by the end
  of 31 October", "The last two days to enter “X”: it closes at the end of
  31 October", "“X” has ended, and a model you voted for won" or "…: see
  who won"), a group a challenge (`challenge` its id, `model` "", no
  picture, name "Challenge: X", link `/challenge?id=N`, `&tests=1` for a
  test one, unread until opened: each row's `read`).
  `POST ?op=notifications_read {model}` (that group read), `{achievements:
  true}` (the achievements' group read, `achievement_read`), `{challenge:
  N}` (that challenge's, `challenge_read`; no such 404, not a number 400;
  `kept: false` before the file) or `{all: true}` (Mark all read; also
  clears the count); a model not yours 404, not an id 400.
  `GET ?op=feed_count` adds `notifications`, `feed` and `me`; `count` is
  the two together (the app's Account reads only `count`). The feed's count
  is only what came after each follow (`feed_new_count`,
  `supabase/follow_counts.sql`, applied 2026-10-24; the count of before
  while it is missing): a new account that followed the house in First steps
  had 7 on its avatar at once for the house's old models (walk180 W7). Tables
  `notification_marks` (seen_at, read_at; an account without a row has its
  feed's) and `notification_reads` (account, model, at), both cascading;
  functions `notification_rows` and `follow_rows` (the live `feed_rows`
  split by kind), `notification_list`, `notification_read`,
  `notification_counts`, `follow_page`; `feed_of`, `feed_count`,
  `feed_rows` and the day's email unchanged. Before the file: the rows
  from `feed_of` and `model_likes`, the feed's seen_at the only mark (read
  is seen), `kept: false`, no challenge results.
- `notifications page` (`web/notifications.html`, `web/notifications.js`):
  `/notifications`, `ol#groups` of `li.notice` (`data-model`; `.unread`
  edged and dotted in `--accent-edge` until a link in it is followed,
  which posts `notifications_read` with `keepalive`), each `.pic` (4:3) and
  `h2` name (both open the newest line's place, a comment at
  `#comment-N`, as the account menu's entry does; `web/notice-view.js`,
  sitewalk2), `ul.lines` (`li[data-kind]`, an avatar for a person, the like
  or award icon otherwise, New since the last opening, the time); the
  achievements' group `li.notice[data-achievements]`, "Your achievements",
  the award icon in its `.pic.award`; a challenge's
  `li.notice[data-challenge]`, "Challenge: X", the brick icon in its
  `.pic.challenge`, its rows the brick (open, last days) or award (who
  won) icon; `#all-read`
  while any is unread; `#empty` with its ways in; `#not-yet`; signed out,
  Sign in. `html[data-notifications]` is `ready`, `signed-out` or
  `failed`.
- `notifications browser flow` (`tools/web/notifications_flow.mjs`,
  preview check `[notifications]`): below.
- `what you hear of and where` (`supabase/notification_prefs.sql`,
  `api/_notifications.js`, **not applied to the live project** until the
  lead applies it; inbox, 2026-11-23): one `notification_prefs` row an
  account (cascading from `auth.users`, no key but the server's functions
  reads it): `here`, `push`, `email` (null = the default: here all eleven
  kinds, push `reply`,`mention`, email none of the seven below; an account
  with a device turned on before the file is given a row pushing the seven
  kinds pushed then, `notification_prefs_keep_devices`, run once), `muted`
  (model ids, at most 500), `done` (`{group: at}`, pruned after 91 days),
  `done_all`. The eleven kinds (`KINDS`): comment, reply, mention (and
  `talk_mention`), photo, remix, likes, talk (`talk_reply`), challenge
  (`challenge_open`, `challenge_closing`), result (and `challenge_won`),
  achievement, news (`announcement`). By email, comment/photo/remix stay
  the day's email's own choices (`op=mail` comments/photos/remixes) and
  news `op=news`; the other seven (`notification_mailed_here()`) are this
  row's, said in the day's email under "For you since the last email:"
  (`claim_comment_digest`'s `notices`, `renderCommentDigest`). Push:
  `push_collect` hands over only the kinds chosen, of models not muted;
  `push_mark_chosen` (cron `brickworks-push-chosen`, every 5 minutes) marks
  due those who chose a kind with no trigger of its own (likes, challenge,
  result, achievement, news). The bell: `GET ?op=notifications` drops the
  kinds off here and muted models' rows (`keptRows`), `&view=done` lists
  what was marked done (marks nothing seen), `&most=1..20` the first N
  groups a row each (the account menu; marks nothing seen); the answer's
  `chosen` says whether this is open. `?op=feed_count`'s `notifications`
  is `notification_count_kept` once the account has a row. `GET
  ?op=notification_prefs` `{ready, kinds, mailed_as, here, push, email,
  muted: [{model, name, link, picture}]}`; `POST ?op=notification_prefs
  {kind, channel: here|push|email, on}` (400 for anything else, and for
  the four kept elsewhere by email; 503 before the file); `POST
  ?op=notification_mute {model, on}` (`{muted, count}`; 404 no such model,
  409 at 500); `POST ?op=notifications_done {group, at}` or `{all: true,
  at}`, `undo: true` to put `at` back (`{group, at, before}`; a mark only
  moves later unless undone). Proved: the dry runs
  (`tools/notification_prefs_try.sql`;
  `tools/notification_prefs_matrix_try.sql`, every kind on and off on each
  channel against the database's own push_collect, claim_comment_digest and
  notification_count_kept, the muted model's rows pushed or mailed 0), and
  `tests/test_inbox.py` (the API behind `tests/fixtures/inbox_world.mjs`).
- `a response reaches the member` (`supabase/responses_reach.sql`,
  **not applied to the live project** until the lead applies it; commfixA,
  uxaudit16 #1-#3): `follow` is the twelfth kind (`notification_kinds`,
  `notification_mailed_here`), its rows from `follows` (a follower who may be
  seen in public, named by `feed_who`) only for an account that hears of
  follows (`notification_follows_on`: asked at its first listing, either
  answer, or a follow chosen here or by email; `notification_here_default`
  leaves it out of the default here until then, and `notification_choose`
  starts from that, so the live API and apps of before the file never count
  one), each day's in one group
  `follows-YYYY-MM-DD` (`notification_group`, `notification_done`'s pattern,
  `api/_notifications.js` `groupKey`/`noticeGroups`: read once the list was
  seen after it, nothing kept server-side). `responses_mail(account, on)` is
  the ask's answer (mail_choices comments+remixes, notification_prefs.email
  `follow`, `mail_asked_at`) and its read ({asked, comments, remixes,
  follow, email}); `digest_stop(account)` turns every kind of the day's email
  off. API: `?op=responses_mail` GET/POST (session), POST `/api/share`
  `responses_mail: bool` (kept only when listed; the answer says
  `responses_mail` and, on a publish that put it in the gallery, `founder`),
  `?op=digest_stop&a&t` (POST stops, GET 303 to `/settings?stop=a.t`, which
  asks; signed with NEWS_UNSUB_SECRET as `digest-stop:<account>`, so no stop
  link where it is unset and the foot says Settings). Proved: the dry run
  (`tools/responses_reach_try.sql`: Ada's yes, Bob's follow and comment, her
  digest claims `notices ["follow"]`, Cy's no and never-asked Bob claim none).
- `the ask at the first public act` (`src/ui/share_panel.gd` `_follow_mail`,
  `_look_mail`, `_publish_on`): signed in, List it in the gallery ticked, an
  account the server says was never asked: `share_mail_ask` under it,
  ticked; Publish sends `responses_mail`; the line under the link
  (`share_mail_said`, "On: once a day we email you at …") with Turn off
  (`share_mail_off`). The status adds "You are founding builder no. N." with
  `share_founder` (opens `/village#founders-h`). `brickworksShare.panel.mail`
  {state, offered, ticked, said} and `.founder`. Before the SQL the state is
  `closed` and nothing is offered. share_flow checks both.
- `a model featured, told` (`supabase/featured_notices.sql`, **not applied to
  the live project** until the lead applies it; featuredtell, APP_UX16 F7):
  `featured_notices` (model, slot featured|pick, owner, day; key model+slot)
  written by `featured_notice_make(slot, model, day, house)` from the daily
  cron (`api/_featured.js` `tellMaker` after the keeps, every run: today's
  featured model, and the week's pick as `gallery_pick` shows it, the
  owner's open choice first) and the owner's `/api/admin?op=pick`
  (`maker_told`). Refused: a model `gallery_shows` does not show, a maker
  whose handle is one of `SHOWCASE_HANDLES`, one told already. Telling never
  fails the run (404 before the SQL: `refused: missing`); `said.told` is
  kept with the cron run. `notification_rows` + `featured` rows under the
  model while it is published and not barred; `notification_kind`: chosen
  as `achievement` (Settings' row "Levels you reach, and your models
  featured"). Words: `noticeSaid` "Featured on Brickworks {day}" (today,
  yesterday, on 3 October) / "This week's pick on Brickworks" / "The pick of
  the week of {day}", under the model's name (its group, a push's title, the
  email's card), never repeating it; the award icon on the site, Show ›
  Achievements keeps them. Proved: the dry run
  (`tools/featured_notices_try.sql`: Ada told once a slot, never twice nor
  four weeks on, the house's hall and an unlisted shed refused, her count 2,
  read once her group opens, nothing once unpublished; production's 30 days
  tell nobody), `tests/test_featured_notices.py`, `featured browser flow`.
  Counted with `tools/featured_notices_counts.sql` (made and read, 7 days and
  ever, counts only) through funnel-2026-12-10's `ro_sql.mjs`.
- `featured browser flow` (`tools/web/featured_flow.mjs`, local only, the
  stand-in's Sam with `state.featured_today`): the bell's newest row and
  /notifications at 1280 light and 390 dark, the German line; `env -u
  PARTS_URL -u SUPABASE_URL heavy node tools/web/featured_flow.mjs --out=DIR`.
- `responses browser flow` (`tools/web/responses_flow.mjs`, preview check
  `[responses]`): writes, so on a relay it is `--live-db` under
  `tools/release/live_db.sh`; give the relay NEWS_UNSUB_SECRET (any value)
  for the stop's steps. Fails at its first check until the SQL is applied.
- `what you hear of in settings` (`web/settings.html` `#kinds-part`,
  `web/settings.js` `kinds`, `drawMuted`): `table.kinds#kinds`, a
  `tr[data-notice=KIND]` a kind with `th#kind-KIND`, each `td label.cell`
  (44 px) holding `input[data-channel=here|push|email]` named by
  `aria-labelledby="kind-KIND col-CHANNEL"`; the email boxes of comment,
  photo, remix and news are `#mail-comments`, `#mail-photos
  [data-kind=photos]`, `#mail-remixes [data-kind=remixes]` and
  `#mail-news` (their own ops, as before); `#mail` "Your feed by email"
  keeps models and versions; what a box did is said in `#mail-said`.
  `#muted-part`: `ul#muted` of muted models with their picture and Unmute,
  `#muted-none` when there are none, `#muted-said`. Before the file every
  box but email's is disabled and `#mail-said` says choosing is not open.
- `mute a model's notifications` (`web/notifications.js` `actsOf`,
  `web/model-page.js` `muteItem`): a model's group's `.acts details.more-menu`
  holds `button[data-mute]` "Mute this model" (every group of it goes,
  the count with it, a toast "Muted: X" with Undo) and a link to Settings'
  Muted models; a model's page's `#more` menu, signed in and once the file
  is applied, `button[data-mute]` "Mute notifications" / "Unmute
  notifications" before Takedown, said in `.marks-said`.
- `notifications done` (`web/notifications.html`, `web/notifications.js`):
  each group's `.acts [data-done]` (the check icon) posts
  `notifications_done {group: its data-key, at: its data-at}` and the group
  goes at its answer, no list asked again; "Done: X" with Undo. `#all-done`
  "Mark all done" (everything shown, up to its newest). `#views` Inbox and
  Done (`?view=done`, `#empty-done`); Done's groups have no Done. Something
  newer about a group done brings it back with only what is new.
- `the account menu's newest five` (`web/follow.js` `latestAsk`,
  `latestPart`, `latestInto`): the first time a page's account menu (or a
  phone's Menu) opens, `GET ?op=notifications&most=5` (marks nothing seen)
  and `.account-part .menu-latest` under your places: "Newest", each
  `a[data-latest=KEY]` (a group's key) its picture (48 px, 4:3) or icon,
  name and newest line, edged while unread; following one posts
  `notifications_read` for it (`keepalive`).
- `inbox browser flow` (`tools/web/inbox_flow.mjs`): throwaways Ada (five
  models) and Bob; the grid at 390 and 1280, light and dark (33 boxes,
  each named and 44 px, nothing sideways); the menu's five against the
  list's first five; once the file is applied: likes off here, replies
  and likes by email kept across a reload; the shed muted from its
  notification and in Settings; the day's email (dry, `comment_digest_kept`)
  saying only the reply and the tower's like; unmute; the barn's page
  mute; Done in one request, a second tab, a reload, Undo, Mark all done,
  something new back. Pictures `docs_*` in `--out`. Push per kind is
  `homescreen_flow.mjs`'s push part (comments ticked in the grid). Each
  browser after the first signs in by itself (`mintSession`): the minted
  refresh token replayed after two renewals is refused by Supabase
  (`refresh_token_already_used`), which ends every session of that
  sign-in (checkdrift 2026-11-23).
- `latest on Brickworks and designers to follow` (`api/_follows.js`
  `latest`, `designersFrom`, docs/SOCIAL.md U9): `GET ?op=latest`, anybody,
  `{models, photos, designers}`: the 8 newest listed models as the
  gallery's cards (`gallery_models` sort newest), the 6 newest photos of
  builds of listed models by builders shown in public (`photosWhere`), and
  8 designers read from Top builds' first 49 cards, each credited one
  with a public profile (a card's `by`, D1), never the house's account
  (`HOUSE_HANDLE`: LDraw's sets and the site's seeds; uxaudit16 #4: it was
  half of the home's Builders to follow and /feed's Designers to follow;
  `tests/test_community_true.py`), most first by the sum of
  their models' score (a build 3, a remix 2, Tested 5), then builds, then
  the newest: `{handle, name, score, builds, models: [{id, name}]}`.
  `s-maxage=30` for everybody; `&tests=1` test models too, `no-store`. No
  SQL of its own. And `GET ?op=feed` gives each row `card` (directory_card
  read as a column, `shared_models?select=card:directory_card`) and a
  photo row `photo` `{id, url, width, height}`; its first page
  `following`, the handles the caller follows (`follow_list_mine`).
- `feed browser flow` (`tools/web/feed_flow.mjs`, preview check
  `[feed]`): below.
- `first steps after a first sign-in` (`web/first-steps.js`, docs/SOCIAL.md
  U10): `web/account.js` `askAgeIfAsked`, once the age question is
  answered 13 or over (a first sign-in, from the dialog or a page that asks
  on load), imports it and opens `dialog.first-steps` at once from a page's
  own Sign in, and from the header's on the home page, `/profile` and
  `/feed`; signed in to do something (a like, a follow: `pending`), or from
  the header's on any other page (`askToSignIn`'s `later`, set in
  `web/follow.js`; sitewalk2: five dialogs stood between the code and Share
  it), what was pressed is done first and First steps are offered after it in a
  snackbar (`offerFirstSteps`, kept in localStorage
  `brickworks.first_steps_due` until offered, also on the next page if that
  one went; checkdrift 2026-11-23). It waits for two quiet looks in a row:
  no `call()` on its way (20 s at most after the last dialog closed) and no
  dialog open (however long a person takes in it); `age()` and `nameFirst` (its look-up, its script and
  its Make your profile) count as calls, so after a comment the offer comes
  once the comment is posted, never under its name step (firststeps,
  2026-11-26: homefeed 9 failed so on 11-25/26): `[data-step]` `profile` (`#first-name`, `#first-handle` made from the
  name until typed in, the `.face-row` avatar from it, `#first-make` posts
  `?op=profile`; left out with a profile already), `kinds` (the gallery's
  kinds from `?op=list&sort=top` as `button.pill[data-kind]`,
  `aria-pressed`; `#first-next`), `start` (`ul.people-list` of up to three
  `li.person-row[data-handle]` from `?op=latest`'s designers, those with
  most models of the kinds chosen first, each Follow `followButton`; six
  cards, the kinds chosen first, each kind from its own
  `?op=list&sort=top&kind=K` asked as its pill is pressed (`suggestionsFor`,
  two kinds merged in Top's order; greenreds2: Top's first page alone held
  3 of live's 7 castles, then a robot; `tests/web/first_steps.test.mjs`);
  `[data-step]` is set once the step is drawn, so `start` waits for those
  lists); `#first-skip` on the first two;
  `#first-feed` See your feed (`/feed`, `?tests=1` kept) unless the sign-in
  was asked for something on the page (`askToSignIn(why)`: then only
  `#first-done`, and the like or follow goes on after). Escape closes it.
  Nothing of the kinds is kept. The page's own Sign in is `askToSignIn()`.
- `the house's profile` (`supabase/house.sql`): the studio's account, the
  one whose listed models are credited "Brickworks" at a brickworks.diy
  address, given its age answer, `people` (`brickworks`, Brickworks, words
  saying its models were made with the assistant) and `profile_shows` (the
  castle as banner, three pins), each only if not there; then, a step
  apart, `ai-designed` appended to the seven house models' tags (named by
  id, once), so the gallery's Made filter finds them and their own pages
  say With the assistant (no card says how a model was made since
  2026-11-02); nothing else on any model. `/u/brickworks` is drawn as every person's page is. The lead
  applies it. `supabase/house_shelf.sql` (gallery261) says its words again
  once it shares the shelf from the LDraw library ("Its own models were
  designed with the assistant… The collection From the LDraw library holds
  real sets as LDraw's builders modelled them"), only while they are still
  house.sql's, since the API refuses a profile save of the reserved handle;
  dry-run with `tools/house_shelf_try.sql` (296 characters, no other
  profile changed). The lead applies it with the shelf's first slice.
  `supabase/house_words.sql` (aiprivate, 2026-11-23, the owner: nothing
  says a model was made with the assistant unless its owner shows it) says
  the bio and 21 house models' descriptions again without who or what
  designed them, each only while it is still the words it replaces,
  updated_at kept; the seeds (`tools/web/gallery_seeds/seeds.json`) and the
  stand-in say the same. Dry-run with `--again=supabase/house_words.sql
  --try=tools/house_words_try.sql` (saying 0 of 56, the search words too,
  none moved up New).
- `who modelled a shared model` (`supabase/modelled_by.sql`,
  `supabase/modelled_by_changed.sql`, `api/_omr_credit.js`
  `libraryCredit`): a model its sharer did not make, the shelf from the
  LDraw library (gallery261, 2026-10-25). The app keeps
  `0 !BRICKWORKS CREDIT {by, licence, page, from}` with a model its Library
  opened (`ModelLibrary.credit_of`), and the Share panel puts that line in
  the file it publishes (`SharePanel.publish`, before its steps are worked
  out and tested, so a Tested finding is of the file sent). The server
  never takes a name from it, which anyone can type: it reads only its page,
  finds that page's models in the Library the parts store holds
  (`library/index.json`, 10 minutes kept), fetches each one's own file
  (`library/omr/<file>.mpd`), and holds the shared file to it: the same name
  inside (an .mpd's first FILE, or a single model's `0 Name:`), and at
  least half of each one's parts, by part and colour, in the other. Then
  `{name, page}` from the index, and `changed: true` when the parts are not
  exactly the library model's, go in `shared_models.modelled_by`
  (`keepModelledBy`, after the row), and the licence is the index's
  (`cc-by-2.0` for CCAL 2.0, `cc-by-4.0`) whatever was chosen: somebody
  else's CC BY work is not licensed again. No match is nobody. All 30 of
  the shelf's bodies matched the live store, unchanged (2026-10-25). Then
  the card's who-line is "Modelled by <name>" (`web/card.js`,
  `[data-modelled-by]`, words that wrap on a phone's card) in place of the
  sharer's profile; since sitebold (2026-11-23), where a sharer shares it,
  the modeller's initial and name lead (`.who.modeller`) and `small.via`
  says "Shared by" the sharer, and the model's and the set's pages lead
  with them too (`.shared-by.credit`: their avatar, `.from.modelled-by`,
  then `p.shared-via` with the sharer's link and Follow; `api/_sets.js`
  `modellerHtml`); else the page has `.from.modelled-by` under `.shared-by`
  ("Modelled by **name** for LDraw's Official Model Repository", linked to
  its LDraw page, and ", changed by <sharer>" when changed); the licence
  words credit them with that link (and ask to say who changed it), the
  head's description and schema.org's author name them, and `/api/share?id=`
  says `author` and `modelled_by` from the row, so the gallery tool over
  MCP credits them too. The SQL also lets a licence be `cc-by-2.0` (LDraw's
  CCAL 2.0 is CC BY 2.0, `vendor/ldraw/CAreadme.txt`), which the Share panel
  does not offer. Held by `tests/test_modelled_by.py` (against
  `tests/fixtures/omr_credit`: 346-2 credited from the index even when its
  line names somebody else; a forged line over a model of one's own, the
  library model's name over other parts, a page not in the index, no line,
  or under half its parts: nobody; a tenth taken out: changed; the copy of
  made_with.sql's `directory_card` keeps every key; the licence ids are one
  list in the SQL, the site and the gallery tool; the card and the page as
  driven) and on a deployment by `share_probe` (`theLibrary`: credited,
  CC BY 2.0 kept when CC BY 4.0 or all rights reserved is chosen, changed,
  forged). Dry-run with `tools/modelled_by_try.sql` and
  `tools/modelled_by_changed_try.sql` (changed: true allowed; false, a
  word, another key, no name refused; no row refused after; no client
  reach) and `tools/sql_compare.mjs supabase/modelled_by.sql modelled_by`
  (17 of 17 the same). The lead applies them.
  **A file of the Library's opened from disk** (filecredit, 2026-12-27,
  APP_UX15 F7): From a file…, a drop (`ModelBar.opened_from_file`) and a
  file given on the desktop (`Main._open_given`) go through
  `Main._credit_from_disk`: a Library credit the file says of itself is let
  go of, then `LibraryCredit.find` (`src/net/library_credit.gd`) holds the
  file to the Library by the server's own rules (candidates: the index entry
  its file is named for, then the set its name inside begins with, among
  the first 8 of their page's; each one's file read as a Library open reads
  it, kept on the desktop; byte for byte the same, or the same name inside
  and half the parts each way, counted as `checkModel` counts needs, a slice
  of lines a frame), and a match gets the Library open's credit
  (`ModelLibrary.credit_of`, which carries the Library's name too:
  `"name":"10283-1 NASA Space Shuttle Discovery"`). Only a file named as the
  repository names its files (its name inside or its own name begins with a
  set number) reads the index. Nothing marks the model changed: an unedited
  Save writes the person's file byte for byte, an edited one their edit
  alone (no line of the app's in their file: the credit is the Library's at
  each open). Nor is it in the app's own copies (`ModelStore.credit_given`,
  `credit_written`: the tab's autosave, KeepByName's copy, which `keepable`
  now keeps credited when it goes by its file's name); only a Library open's
  Save carries the CREDIT line, and what Share publishes. So it is given
  again at each open: of the app's copy of a brought file (FROM_FILE,
  `ModelStore.brought_opened`) and of a tab or work brought back from its
  autosave (`ModelStore._restored`, and `_load_journal` bound). Written
  into the app's copies, 10179-1.mpd kept, opened again and exported came
  back with the app's CREDIT line (`filename_probe` back and renamedback,
  which also check the repository tabs credited again at a restart). A
  credit line typed into the person's own file stays as they typed it in
  their Save, crediting nobody.
  Share holds the model as it is to the credit's Library model again
  (`ModelStore.credit_needs`, `SharePanel._check_hold` at open, and the text
  itself at Publish, which waits for `LibraryCredit.under_way`): changed
  past holding, it is the person's own form and says so before anything is
  sent; the form follows `ModelStore.credit_changed`. The server refuses a
  publish said to be a Library model (`library_page`) or under CC BY 2.0
  that it cannot hold there (`libraryClaimUnheld`, 422). A CREDIT line the
  file says of itself is left in every copy (`credit_left`), crediting
  nobody. Cost: `LibraryCredit.find` reads the index first: its `inside`,
  `sha16` (its SHA-256's first 16 hex) and `needs` (tools/library_build.py, tools/library_needs.mjs) skip
  every fetch they can; on the web a file over the 2 MB publish cap fetches
  only the model its name is for; reads and counts run on a worker; the
  desktop keeps the index a day. Only names shaped as the repository's ask
  the index at all (`file_named`, `set_said`).
  The server stays the judge. Held by `filecredit_probe` (disk, desk, changed,
  nomatch, forged, library, kept, hold, follow, bytes, published, cost),
  `tests/test_library_credit.py` (the app's needs, names and holds against
  the site's own functions on 30+ real files; the server's refusal) and `tests/test_modelled_by.py`
  (the app's rules the server's; 346-2 from disk as Share publishes it,
  `tests/fixtures/omr_credit/346-2.from_disk.ldr`, credited as the Library
  open is; renamed, thinned, or as LDraw has it with no line: nobody; a
  typed line: nobody). 10283-1 itself (2.9 MB) is over the 2 MB a shared
  model may be, so its publish is refused whoever made it.
- `first steps browser flow` (`tools/web/first_steps_flow.mjs`, preview
  check `[first_steps]`): below.
- `the app's Account count` (`src/ui/account_panel.gd`): `ask_feed`, and
  `src/ui/model_bar.gd` `show_feed_count`. The count is on the bell (as on
  the site since uxfixF), whose list has "N new in your feed" with Open
  (control `notice_act_feed`); the face opens the account menu, a popover
  (`account_profile`, `account_models`, `account_settings`,
  `account_sign_out`; a sheet from More on a phone). Asked at sign-in, on
  opening Account, on the window's focus and every five minutes.
  `brickworksState.feed`: `count`, `account`, `panel`.
- `follows browser flow` (`tools/web/follows_flow.mjs`): below.
- `following a collection` (`supabase/collection_follows.sql`,
  `api/_lists.js`, docs/SOCIAL.md U11): `GET ?op=list_follows&id=X`
  (followers, and with the session `you_follow`, `may`, `why_not`) and
  `POST ?op=list_follow` `{id, on}` by follows.sql's rules (13 or over, not
  taken out, not your own, counted with following people); table
  `collection_follows`, read by no key; `list_rows` in `follow_rows`, so a
  model put in a followed collection is in the feed (kind `collection`,
  `feedSaid`'s `list`) and the avatar's count; `model_lists`, the public
  lists a model is in, on its page as "In N lists" (Collections until
  lists2a), a tab "Lists N" and `#collections` (`listsOf`, `listCardHtml`
  with covers by `coversOf`). The list's page `/c/X` (`api/people.js`
  `listPage`; with `?link=<key>` a list shared by its link, below): its cover
  (`mosaicHtml`), Follow (`web/follow.js` `followButton` with
  `data-follow-list`), its counts, Share (`web/person.js`), More.
- `collections directory` (`supabase/collection_directory.sql`,
  `api/_lists.js` `directoryOf`, `api/people.js` `collections`,
  `web/collections.js`, W12): the gallery's Lists tab (Collections until
  lists2a), `/gallery-lists` (`?sort=followed`, `?q=`, `?page=N`,
  `?tests=1`; `data-tab="collections"` inside the page still), switched in place
  (`ui:gallery page`): the public collections with a model in the gallery
  whose owner may be followed, 24 a page from `GET
  /api/people?op=collections` (`{ready, searched, total, pages,
  collections: [{id, name, count, followers, by, covers}]}`), `#orders`
  Recently added to · Most followed (`aria-pressed`), `#models` of
  `article.model.collection-card` (`web/card.js` `collectionCardHtml`: the
  cover `.mosaic` in the `.frame`, `a.open` its name to `/c/<id>`, owner
  `a.who` with an avatar, "N models", "N followers" when any, Follow);
  `html[data-collections]` `ready` or `none` (`#collections-empty`). A
  search asks `collection_directory_search` (`supabase/collection_search.sql`,
  applied to the live project 2026-11-02): every word in the name, the
  description, the owner's handle or name; where it is not there (the
  design stand-in) every one is listed and `#found-said` says collections
  cannot be searched yet (`searched: false`). Follow by `web/follow.js`, the cards' states in one
  `GET ?op=list_follows&ids=A,B` (48 at most). `web/gallery-lists.html` is
  the gallery's copy (`cli:browse pages`); linked from every page's footer.
  `/collections`, `/collections.html`, `/collections/` and `/<de|fr|es>/collections`
  go to `GET /api/people?op=moved&to=gallery-lists[&lang=]` (`tools/deploy.sh`),
  a 301 to `/[lang/]gallery-lists` with every query kept (no database
  asked), so every old link lands; `/docs/collections` is a 308 to
  `/docs/lists` (`docs-site/_moved.json`). `tests/test_collections_tab.py`.
- `collections browser flow` (`tools/web/collections_flow.mjs`, preview
  check `[collections]`): below, under "The collections directory".
- `your sets and lists` (`api/_mylists.js`, `supabase/lists.sql` applied
  to the live project 2026-11-13, docs/LISTS.md): `model_collections`
  `kind` (`want`, one an owner), `sort`, `cover`, `taken_down_at`;
  `collection_sets`; `profile_shows.owned`; `list_items`,
  `list_model_cards`, `list_place`, `list_directory` (service role only).
  `GET /api/people?op=keeps&sets=A,B&models=X,Y` (60 each: `{signed_in,
  lists, want, sets: {set: {own, lists}}, models: {id: {saved, lists}}}`),
  `?op=lists` (`{lists, owned: {sets, unique, pieces, shown}, saved,
  profile}`), `?op=list_items&id=owned|want|saved|<id>&page=N` (24 a page,
  `{..., total, sets, models, more, items: [{key, kind, card}]}`; anybody's
  public list, a private one 404 but to its owner), `?op=list_csv&id=`
  (Rebrickable's columns; the built-ins and private lists with the
  session); `POST ?op=keep {key: "set:6080-1"|"model:X", list:
  "want"|"saved"|<id>, on}`, `?op=list_order {id, keys, sort}`,
  `?op=owned_choice {shows}`; `POST /api/collection {op: "own", set, was,
  qty}` (the hand copies of one set made qty, held to `was`; a 409 says
  `owned`). `POST /api/admin?op=list_down&id=` (docs/ADMIN.md).
  Shared by a link (lists2a, `supabase/lists_link.sql`, its dry run
  `bench/results/lists2a-2026-11-23/lists_link_dry.txt`):
  `model_collections.link` (22 characters, `newLink`, 16 random bytes) and
  `link_at`; the trigger `model_collections_link_guard` clears the key on a
  public or taken-down list. Each list said has `visibility` (`public`,
  `link`, `private`) and `link` (its URL, or null). `POST ?op=list_link
  {id|"want", on}` (owner only, 404 to anybody else; may_act; the age rule
  as for public; 503 before the SQL) makes a new key (on) or takes it away
  (off): the page `/c/X?link=<key>` (and `list_items&link=`, `list_csv`,
  Report it) opens it for anybody with the key, answered `private,
  no-store` with `X-Robots-Tag: noindex, nofollow`, no Follow, no other
  languages, no structured data; without the key or with another, 404. It
  is private to every reader that lists lists (profile, directory and its
  search, sitemap, a model's or set's In N lists). `POST ?op=import_preview
  {into: "owned"|"want"|<id>, sets}` (`previewSets`): `{matched, already,
  missing, counts}`, nothing written; for the sets you own `POST
  /api/collection {..., preview: true}` answers `{preview: {matched,
  already, missing, gone, lots, left_out, wanted}, written: false}` and `{...,
  as_shown: true}` brings in only what that showed (`asShown`). Typed
  numbers and files are read by `web/set_numbers.js` (`setNumbersIn`,
  `kindOf`). `tests/test_lists_import.py` holds both previews to three real
  files in `tests/fixtures/lists/`.
- `own want and save` (`web/keep.js`, `web/card.js` `keepHtml`,
  `api/_sets.js` `keepBarHtml`): `.keep` over a card's picture's foot on
  every set card (`/library`, a profile's Sets tab, a list) and gallery
  model card (`modelCard(..., {keep: true})`): `[data-keep-main]` Own or
  Save (`aria-pressed`; the words never change), `[data-keep-more]` the
  chevron (`data-in` when in a list); a set's page `.keep-bar` Own, Want,
  Add to a list. What the caller has comes in one `op=keeps` for the page's
  cards. The chevron opens `dialog.keep-panel` (`.at-foot` under 600 px, never the site's `.sheet`):
  `.keep-row` boxes I own it (with `.keep-qty` One fewer, How many you
  own, One more), I want it, or Saved, then each list, `.keep-new-open`
  New list… with its `form.keep-new`, Manage your lists; each box saves at
  once and says so in `.said`. Every tap's toast has Undo (`web/kit.js`
  `toast(words, {undo})`). Signed out, `askToSignIn` and then the press.
- `your lists page` (`web/lists.html`, `web/lists.js`, the account menu's
  Your lists): `?list=owned|want|saved|<id>`; `nav.lists-rail` from 900
  px, `#pick` below; `#view-h`, `#view-meta`, `#share`, `#edit`,
  `#unshare` (Stop sharing, a link-only list), `#import` (Add sets: the
  inputs, then See what it adds, `details.import-group` with
  `[data-import-count="matched|already|missing|gone|lots|wanted"]`, Add N
  sets, Back, Cancel), `#download`; Edit and a new list's
  `fieldset.who-sees` radios `private`, `link`, `public`; Share on a
  private list asks first, Anyone with the link chosen; `#order` Newest first · Your order
  (`.moves` arrows, drag); `#select` then `#bulk` Copy to, Move to, Take
  out; `#shows-owned` (I own: Show on my profile); `dialog.lists-dialog`
  for New list, Edit (Delete list with a nine-second Undo) and Add sets.
  `html[data-lists]` `ready`, `signed-out` or `failed`. In
  `tools/web/site_pages.mjs` (design and a11y, Sam's "Castles to build").
- `the sets you own on a profile` (`api/people.js` `ownedPanel`,
  `ownedAsked`): `/u/<handle>?tab=sets` only once its owner shows them;
  `.owned-stats` (sets, parts, minifigures, themes), the theme owned most,
  `form.owned-filters` (`q`, `theme`, `decade`, `size`, `sort`) and the
  cards, 24 a page by `web/pager.js`.
- `lists browser flow` (`tools/web/lists_flow.mjs`, preview check
  `[lists]`): below, under "Your sets and lists".
- `ownedparts browser flow` (`tools/web/ownedparts_flow.mjs`, preview check
  `[ownedparts]`) and `ownedparts probe` (`tools/web/ownedparts_probe.mjs`):
  below, under "What you own and lack".
- `what you own of every model` (`web/owned.js`, canbuild 2026-12-10):
  signed in with a collection, every `article.model[data-id]` card and
  `article.post.build[data-id]` post drawn without a share gets "You have
  N%" (`small.owned` / `p.post-owned`, `[data-share]`), put over the card's
  own Build it (`.go`, below; sitefixC took the line's "· Build it" off) from
  one `/api/share?op=owned&ids=...` (at most 60;
  401 signed out; `{collection:false}` with none; the account is the
  session's, never a parameter). The home feed's For you and New draw it
  from their `mine=1` lists (`landing.js` `freshen`, `home-feed.js`
  `postOwnedHtml`). A model's page: `#owned-line` under `.actions` ("You have
  N% of its parts (M% in any colour) · Missing K parts", `[data-missing]`
  opens Parts with Missing chosen, `html[data-parts-shown=missing]`),
  `html[data-owned-line]` = `have/pieces` or `none`. The gallery's Filters
  `#can` "I can build now" (`?can=1`, offered once the list's answer has
  `mine`): 90% and up, the most complete first (`api/_directory.js`
  `CAN_BUILD`, cut from `sort=owned`). SQL: `supabase/canbuild.sql`
  (`owned_shares` + `owned_shares_of`, dry run `tools/canbuild_try.sql`:
  49 gallery cards counted the same as `gallery_models`, cache hit and
  invalidation on the pool's and the needs' `at`). Proof: `tools/probe.sh
  canbuild_probe` (the site's count = `Collection.coverage` and
  `SetRanking.rank` on 20 models and 23 sets) and `canbuild browser flow`
  (`tools/web/canbuild_flow.mjs`, a relay with `--hold=owned_shares`). One
  way of counting a set's box as what somebody has: `api/_owned.js`
  `setHolds`/`heldLots` (a moulding the catalogue does not name, 3001a, as its
  part), called by `poolOf`, `api/_alts.js` `indexFrom`, `api/admin.js`
  `setChallenge` and `api/_challenges.js` `setLotsOf`;
  `tests/test_set_holds.py` fails if any counts 3001a otherwise than 3001.
  A set's minifigures count nowhere yet (no figure inventories).
- `share sheet` (`web/card.js` `shareSheetHtml` and `shareTargets`,
  `web/share-sheet.js`, docs/SOCIAL.md U14 and section 7): Share on a
  model's, a set's, a person's (`/u/`), your own (`/profile` `#share`), a
  collection's (`/c/`) and the challenge's page (`/challenge` `#share`, its
  own `/challenge?id=N`) opens one `dialog.share-sheet`: `#share-link` with
  `[data-copy]`, `.share-to` `a[data-to]` reddit, bluesky, pinterest (only
  with a picture), x, facebook, email (each the network's own share page
  with the link, a new tab, `noopener`), `#share-embed` where the page has
  one (a model's), `[data-share-app]` (More ways to share, with the share
  icon) where `navigator.share` is;
  `html[data-shared]` `open`, `copied`, `embed`, `sheet`, a network's key
  or `failed`. The server's pages draw it in their markup, `/profile` and
  `/challenge` with `sheetFor`. The embed `/m/X/embed` loads
  `web/theme.js` (`<html data-embed>`: never the account).
- `oembed` (`api/share.js` `oembed`, `/oembed?url=<a model's link>`):
  oEmbed's JSON for `/m/X` (also `/m/X/`, `/m/X/embed`, `/m/X/v/N`, on this
  site or brickworks.diy): `type` rich, the embed's iframe at 560 x 420, made
  four to three within `maxwidth`/`maxheight`, `title`, `author_name` and
  `author_url` as the page credits, `thumbnail_url` its PNG; 501 for
  `format=xml`, 404 for any other link or a model not shared. A model's
  page names it in its head (`link[rel=alternate][type="application/json+oembed"]`).
  `curl -s 'https://brickworks.diy/oembed?url=https://brickworks.diy/m/<id>'`;
  `model_page_flow.mjs` step 16.
- `list follows browser flow` (`tools/web/list_follows_flow.mjs`, preview
  check `[list_follows]`): below, under "A collection followed".
- `Top builds and this week's pick` (`supabase/discovery.sql`, 2026-10-19):
  `gallery_score` (a build finished 3, a remix 2, the Tested mark 5; views
  nothing), `directory_models` with sort `top` (and `owned`, a pool's
  shares, `buildable`; the page cut before its cards are made),
  `gallery_week` / `gallery_week_counts` / `gallery_week_of` (the past seven
  days), `gallery_pick` (the owner's newest open choice still in the
  gallery, or the week's best), `gallery_choose_pick`, `gallery_end_pick`,
  `gallery_choices`; tables `gallery_picks`, `model_needs`,
  `model_needs_kept`, `collection_pools`, `collection_pools_kept`, read by no
  key. `api/_directory.js` `SORTS.top` "Top builds", `MINE_SORTS.owned`
  "Parts I own", `SCORE`, `SHELF` (8); `api/share.js` `?op=shelves` (pick,
  small builds under 200 parts by Top builds, and with `mine=1` You can
  build now) and `?op=list&mine=1` (each card's `owned: {pieces, have,
  share}`, sort `owned`, `ready=1`), never kept by the CDN with `mine=1`.
- `the gallery's front shelves` (`web/gallery.js`): on `/gallery` with
  nothing asked, This week's pick (a row of its own across the grid, its
  why: "Built twice this week", "New this week, and Tested", "Chosen by
  Brickworks"; from 900 px its picture large beside its words, Build it
  and Open in Brickworks, and with a mouse resting on its picture the
  model turning in 3D, `web/turn3d.js`, sitebold 2026-11-23), You can
  build now (signed in: the shelf, or how to tell Brickworks what you own),
  Small builds (sideways inside itself on a phone, See every small build
  past eight); a card's "✓ You have every part" / "You have N of its M
  parts · P%"; under Sort › Top builds the line saying how it weighs.
  `document.documentElement.dataset.shelves` is `ready` once drawn. Today
  in the gallery (`#spotlight`, gallery362): the featured model and the
  set from the LDraw library the daily cron kept, each card's `data-slot`
  `featured` or `library`, a mark and a why ("2 likes, 1 build finished in
  the past 30 days"; "Castle, 1980s"); hidden while the cron has kept none.
  The featured model's why is the API's `featured.said` (`featuredSaid`:
  "New in the past 30 days" only for a model listed in them, "Tested" only
  when it is, no line when neither); the set's card has no like.
  gallery_flow checks both on the stand-in's Gatehouse Starter and King's
  Castle.
- `the gallery's daily choice` (`api/_featured.js`, `supabase/gallery_crons.sql`,
  gallery362): `curl -H "Authorization: Bearer $CRON_SECRET" <preview>/api/share/feature`
  answers `{outcome: done, pick, featured, library}` (each `{item, made}`) the
  first time on a day and `unchanged` with the same three after; without the
  secret 401. `?op=shelves` then has `featured`, `library` and the kept
  `pick` (`kept: <Monday>`), the owner's own pick still first; with tests=1
  the pick stays the week's worked-out one. Each run is a row of
  `cron_runs` (`select * from cron_runs_of('gallery_feature', 5)`, through
  apply_sql's pooler); `cron_locks` holds a run's lease (300 s). The rules
  and the lock: `tests/test_gallery_crons.py`; the SQL:
  `tools/gallery_crons_try.sql` in a dry run.
- `the weekly look at the OMR` (`api/_omr_watch.js`): `.../api/share/omr?dry=1`
  with the secret asks LDraw's OMR (its front page's Latest Models, then the
  pages past the highest known, a second apart, stopping after three
  missing) and lists `found` without writing; without dry=1 it writes them
  to `library_arrivals` (`found`). A staged arrival shows on
  `/library?tests=1` and its page with tests=1, never to a visitor.
- `the weekly AI showcase` (`tools/showcase.py`): `run --dry-run` prints the
  gates (heavy's queue, Claude's limits) and the next brief; `run` designs
  it on the owner's path in a heavy slot, renders it in the Product look on
  the GPU and writes `bench/results/showcase/<date>-<brief>/draft.json`,
  `render.png` and a line in `showcase.log`; `drafts`; `publish RUN` shares
  one unlisted as the showcase account (listed later only by
  `owner_publish.mjs --list` after a PASS line, `showcase gate`). The timer:
  `tools/install_showcase_timer.sh` then `systemctl --user list-timers
  brickworks-showcase.timer` (installed, not enabled). `tests/test_showcase.py`.
- `choosing this week's pick` (`web/admin.js`, `api/admin.js`): This week's
  pick on `/admin` (what visitors see, the open choices with End, the
  week's best five with Make it the pick), and Make it the pick beside every
  model in the gallery's table; `?op=pick&id=X&days=N`, `?op=unpick&pick=N`.
  A build of the house's without `PASS FEATURED` is refused, 422 with why
  (`showcase gate`); the panel says that why in place of its Make it the
  pick, "no: why" in a held choice's Shown, and "Not shown:" over a held pick.
- `build with what I own` (`api/_owned.js`): `ownedFacts` (from
  `_part_facts.json`, which `tools/web/part_facts.mjs` now writes with every
  part number anybody owns on its own, the moved ones and the colours' plain
  codes; `ownable` leaves out stickers, links of a hose or chain drawn link
  by link and LDraw's ~ pieces, a moved number judged by its target, as
  `Collection.ownable` does, 2026-10-19), `keyed`,
  `familyOf` (a mould letter left off, as the app lets another moulding
  stand in), `shardOf`, `readShard`, `poolOf`, `freshPool` (a pool counted again the
  first time it is asked after the collection changed); `checkModel`'s
  `needs` in `api/share.js`, kept on publish.
- `needs backfill` (`tools/web/needs_backfill.mjs`): below.
- `parts count backfill` (`tools/web/parts_backfill.mjs`, web295): the
  count a published model keeps for its card, as its page counts it
  (`piecesIn` in `api/share.js`, which a publish keeps since web295):
  reads every published model's versions and files, and writes
  `supabase/parts_counted.sql`, one update a count that differs, each held
  to the row as read. Proved by `tools/apply_sql.mjs supabase/parts_counted.sql
  --dry --try=<a select of the rows it names>`: on 2026-10-26, 39 published,
  4 models and 4 versions changed (6085's 983 to 748), rolled back. And
  `share_probe` lists 10243-1 and reads its card and page: 2458 and
  "2,458", not its 2,479 part lines.
- `discovery browser flow` (`tools/web/discovery_flow.mjs`): below.
- `designers' numbers` (`supabase/designers.sql`, 2026-10-19): table
  `model_opens` (a model, a day, how many opened its page: kept by the
  trigger `model_opens_count` after each insert into `model_views`, so
  `count_view` is not replaced; read by no key), `designer_said(model_ids,
  since)` (the comments each earned: shown to a visitor, in this life of
  the link, not the owner's), `designer_page(wanted, tests)` (models,
  builds, remixes, comments, tested, likes, builders, each card's comments,
  the newest twelve photos by others; each the sum of the cards'),
  `designer_mine(designer, days)` (each published model's last 1 to 90
  days and in all, and up to six photos by others). Replaces no function.
  `api/_designers.js`: `designerOf`, `designs` (`GET ?op=designs`, session;
  `&handle=X` answers `{mine: false}` unless X is the caller's), `DAYS`
  (30), `MINE_CACHE` (`private, no-store`, on every answer, a 401 too).
  Before the file is applied the page is as before and `?op=designs`
  answers `ready: false`.
- `a designer's page` (`api/people.js` `profilePage`, `numbersHtml`,
  `stripHtml`, `cardHtml(card, {earned})`): `/u/<handle>` with a model in
  the gallery says Designer (`[data-role]`) and its numbers are what the
  models earned (builds finished and remixes first, `[data-followers]`,
  which `web/follow.js` counts again); on the Models tab the first card,
  the most built, leads (`.model.lead`, two columns and two rows on page 1
  with any and none pinned; its way in the card's own, `goLink`:
  Build it to `/app?view=<id>&build` where its steps are known, else Open
  in the studio to `/app?copy=<id>`, as designers_flow's file has), the cards by
  Top builds; Built by others (`.builds-of`) on the Builds tab; the cards
  (`a.model[data-builds]
  [data-remixes][data-comments]`, "3 built · 1 remix · 1 comment", Tested,
  never views). `?op=profile` gives `designer` and each card's `comments`.
  The page is the same bytes for everybody; `#designs-mine` is empty and
  hidden in it.
- `your models as a designer` (`web/designs.js` `showDesigns`): on your own
  `/u/<handle>` (How your models are doing) and on `/profile?tab=insights`
  (Your models, as a designer; `web/profile.js`): totals (`.mine-totals`, opens and
  builds finished leading), then a row a model (`li.design-row[data-id]`,
  its numbers `dd[data-kind]`, the last 30 days large and in all beneath,
  who built it with their photos). `document.documentElement.dataset.designs`
  is `ready`, `empty`, `not-yet`, `not-mine`, `signed-out` or `trouble`.
  With `designer_period_2.sql` applied (`dataset.period` `ready`, else
  `none` and the panel as before), `drawPeriod`: `.period-days` (the 30
  whole UTC days ending yesterday), six tiles (`.mine-totals.period
  li[data-earned][data-now][data-before][data-ever][data-from][data-now-days]
  [data-before-days][data-change]`, the change `.change.up|down|new|none`,
  or `.change.short` "Counted since <day>" with no arrow or per cent where
  either window was counted for under 30 days), the two dropdowns
  (`#designs-kind`, `#designs-sort`: most, gaining, fading, ever; Gaining and
  Fading leave the short out, last, `.design-row[data-compared=false]`, and
  say so in `.period-left`), the chart (`figure.period-chart[data-kind]
  [data-first]`, a `.hit` column a week from the first week counted, one Tab
  stop, its table under As a table), What each number counts
  (`details.period-what`, with Counted since), and each row's six
  (`dd[data-kind]` as the tiles) and its weeks from the first counted
  (`.design-weeks[data-kind][data-weeks]`, `role="img"`, `--ink-faint`).
- `designers browser flow` (`tools/web/designers_flow.mjs`): below.
- `a designer's numbers against last month` (`supabase/designer_period_2.sql`,
  which replaces `designer_period.sql`'s one function, i2fix, 2026-11-22):
  `designer_period(designer)`, service role only, each of `designer_mine`'s
  models' views, builds, likes, saves, comments and remixes in the last 30
  whole UTC days (ending yesterday), the 30 before, 8 weeks (the newest
  ending yesterday, null before counting began) and in all, each from the
  day its counting began (`from`: the kind's start, `starts`, views' read
  from real models only, and the day the model was shared) with the whole
  days of each window (`now_days`, `before_days`); `api/_designers.js`
  `periodOf`, `PERIOD_KINDS`, `WEEKS` put it on `?op=designs` as `period`
  (null before the file, for the first file's answer, or on any error:
  orUnknown). docs/COMMUNITY.md "Against last month" says what each counts.
  `supabase/later.tsv` keeps designer_period.sql from going on again alone.
- `designer period browser flow` (`tools/web/designer_period_flow.mjs`,
  preview check `[designer_period]`): below.
- `profile browser flow` (`tools/web/profile_flow.mjs`, preview check
  `[profile]`): below.
- `your own picture as your avatar` (`web/picture.js`, `api/_avatars.js`,
  `api/_faces.js`, `supabase/avatars.sql`, 2026-10-22): Edit profile's
  Choose a picture opens `dialog#crop-dialog` (`.cropper`: a 640 px canvas,
  `#crop[data-zoom]`, the zoom's `[data-zoom=in|out]`, `[data-crop=use]`);
  the square sent as `{picture: base64, type}` to POST `?op=avatar` (at most
  2 MB; 401 signed out, 409 no profile, 413, 415, 422 under 120 px, 503
  before the file), kept as `avatars/<id>.jpg` at most 400 px, served by GET
  `?op=avatar&id=` while it may be shown (404 else). `withFaces` gives every
  `{handle}` in an answer or page `picture`; `avatarHtml` draws only this
  site's `/api/people?op=avatar&id=` (`.avatar.pictured`), else the tile.
  POST `?op=avatar_remove` takes it off; `/admin` shows it on a report about
  the profile (`tr[data-picture]`, `img.reported-avatar`) and
  `?op=remove_avatar&handle=` takes it out; deleting the account deletes
  its file (`deleted.avatars`).
- `a minifig of your own as your avatar` (`web/minifig-maker.js`,
  `web/card.js` `MINIFIG`/`minifigOf`/`minifigShape`/`minifigHtml`,
  `api/_minifig.js`, `supabase/avatar_minifig.sql`, avatarkit 2026-11-23):
  everybody without a picture is shown the minifig made from their handle:
  `avatarHtml` draws `.avatar.minifig.cN` with its layers as inline
  `background-image` (`/minifig/128/` up to 40 px, `/minifig/256/` for
  `.big`/`.huge`; hair, face, print, torso, legs), no request of the API.
  Edit profile's `#avatar-make` (Make a minifig / Change your minifig)
  opens `dialog#minifig-dialog`, the live 3D maker (figmaker 2026-11-24):
  `web/minifig-maker.js` draws it into `#minifig-body` and imports
  `/minifig3d.js` (built by `tools/viewer/build.mjs` from
  `tools/viewer/minifig.js`) and `/minifig/figure.json` only once opened;
  each part's `.lbm` from `parts_url` (`/api/account`), only the parts the
  figure has. `#mf-stage` turns by a drag or the arrow keys (Home back), a
  press on a part opens its tab; `dataset.figure` is `ready` once drawn
  (`dataset.firstFrame` its ms) and `dataset.recipe` what it is made of.
  Tabs `[role=tab][data-tab=skin|face|hair|torso|arms|legs|extras|pose|ground]`,
  skin first; each a search (`#mf-q`), tiles `label.mf-tile` (radio
  `input[name=mf-<key>]`, pictures from `web/minifig/tiles`), colours
  `label.mf-swatch`; `#mf-lock` keeps a tab when surprised; `#mf-undo`,
  `#mf-redo` (Ctrl+Z / Ctrl+Shift+Z), `#mf-turn`, `#minifig-surprise`,
  `#mf-starters` (eight figures, its list placed by the window so a row
  that scrolls never cuts it off); `#minifig-light`/`#minifig-dark` the
  picture at byline, card and profile sizes. `#minifig-save` draws a 400 px
  PNG (head and shoulders, or the whole figure) and POSTs
  `?op=avatar {picture, type: "image/png", minifig}`: the recipe v 2
  (`web/minifig-parts.js` `figureShape`, through `api/_minifig_parts.js`)
  or v 1 (`web/card.js` `minifigShape`), 400 for anything else; a v 1
  recipe opens as the same figure (`fromLayers`). Kept as the picture, its
  recipe in `profile_avatars.minifig` (`?op=me` `avatar.minifig`). GET
  `?op=avatar&handle=X` is the handle's minifig as a 256 px JPEG (layers
  from `_minifig/` beside the function, `tools/package_api.sh`), cached a
  day / a month at the CDN. Proof: `tools/web/minifig_maker_probe.mjs`
  under `heavy` (the maker on the checkout's files, no sign-in: every check
  at 1280 and 390, light and dark, pictures of each tab; nothing wider than
  the dialog, every starting figure pressable) and
  `tools/web/minifig_flow.mjs` (preview_checks `minifig`; on a local relay,
  which serves `web/minifig/` as a deployment does, `--pictures` for all four
  sizes and themes): it saves a new figure, reloads, reopens it, opens a
  kept v 1 recipe as the same figure, and says yes in the site's own
  dialog (`dialog.ask [data-answer=yes]`) to remove a picture.
- `minifig maker tiles` (`tools/web/minifig_tiles.mjs`): each group of
  `web/minifig-parts.js` drawn by three.js from the parts' `.lbm` into two
  pictures, `web/minifig/tiles/<group>-<hash of its list>-b.webp` (the
  part's own colour drawn white, which the maker multiplies by the colour
  chosen) and `-p.webp` (its print), and `web/minifig/figure.json` (each
  part's mesh hash, every LDraw colour); run it under `heavy` with
  `--deps=DIR` after changing a list, and commit `web/minifig/`.
- `minifig maker probe` (`tools/web/minifig_maker_probe.mjs`): above;
  ends `minifig_maker_probe: N of N passed`.
- `your own moulds on your account` (`api/_moulds.js`,
  `supabase/own_moulds.sql`, sitehair 2026-11-25): a mould saved in the
  studio's figure builder, signed in, is POSTed to `?op=mould {id, slot,
  text}` (`src/account/moulds_on_account.gd`) and kept in `own_moulds`
  (account, id; RLS on, nothing granted to `anon` or `authenticated`, so
  only the API reads it). `mouldOf` refuses at the edge, in words: an id
  not `bw-<part>-m-<20 hex>`, a slot not `Minifig.SLOTS`, over 2 MB (413),
  a control character, a line not type 0, 2 or 3, `0 FILE`, a number not
  finite or past 400 LDU, more than 18,000 triangles, no `Moulded by
  Brickworks: from=`, a `Name:` not its id, and an id not the digest of its
  own text (`idOf`, as `CustomParts.named` makes it). At most 40 moulds and
  24 MB an account (409 `code: room`, saying where to remove one, and the
  table's trigger `own_moulds_cap`, told apart from any other 400 by its
  words, `db()`'s `said`); the same id replaced; `replaces` (a remake) takes
  the one it was shaped from off unless the avatar wears it. Every refusal
  has a `code` the studio words itself. The list name is cut at a whole
  grapheme (`cutAtGrapheme`, hairreview M2) and a lone surrogate refused.
  POST `?op=mould_remove {id}` takes one off (404 for none of yours); one
  the avatar wears leaves the avatar's recipe on the part it was shaped
  from (`removeMould`). GET `?op=moulds` is yours without text, with `most`
  (the room); GET `?op=mould&id=M` is yours alone (hairreview M1), counted
  (`mould_read`), `private, max-age=31536000, immutable` (an id is its
  text), else 404 `no-store`. `?op=avatar` refuses a recipe whose `hd` is a
  mould not kept on the caller's account (403). An avatar is the picture
  the maker drew, so no page view reads a mould; the maker reads one once a
  browser.
- `hair of your own in the site's minifig maker` (`web/minifig-maker.js`
  `ownHair`/`ownTile`/`drawOwn`, `tools/viewer/minifig.js`
  `mouldSurfaces`/`part`, `web/minifig-parts.js` `ownMould`): Hair and
  hats lists Your own first (`label.mf-tile.own`, `[data-filter=own]`),
  each drawn from its triangles (`img[data-own]`) in the colour chosen;
  worn, it comes in the colour of the hair it was shaped from and is seated
  as that part is; `dataset.own` the count. None yet: a line
  (`.mf-own-none`) to Make a mould… in the studio. One of your own chosen,
  `#mf-own-remove` ("Remove “name” from your account") asks, then
  `op=mould_remove`: gone from the list, and from the figure and its undo
  steps, which wear the part it was shaped from; a saved avatar that wore
  it is told to `makeMinifig`'s `avatarChanged` (web/profile.js). A worn
  hair no longer listed (removed in another tab) opens as none, in words.
- `sitehair browser flow` (`tools/web/sitehair_flow.mjs`, preview check
  `[sitehair]`): on a preview, Ada makes a mould in the studio at `/app`
  (the figure builder, Headgear, Make a mould…, a pull, Save mould) and her
  account has it unasked; Bo cannot list, read or wear it, nor reach the
  table with his own sign-in; hostile moulds refused in words; she wears it
  in the site's maker and saves; its text read once, then from the
  browser's cache; her profile, comment and page show it at 1280 and 390,
  each view's bytes measured and no mould read; worn, Bo and a visitor
  still get 404 for its text, Bo's copy is his own; a title cut through an
  emoji kept; Remove in the maker at 390 (one not worn) and 1280 (the worn
  one: figure and saved avatar on 3901, the maker opens whole again). `beside_1280.png`/`beside_390.png` put
  each picture beside the studio's. On a relay (no web build), `--mould=FILE`
  keeps the text `src/dev/sitehair_probe.gd` wrote (`BW_MOULD_OUT`), and
  `--probe` runs that probe as the studio (`tools/web/sitehair_studio.mjs`,
  apart so the preview's check starts no engine: ENGINE_CHECKS).
- `minifig avatar layers` (`tools/web/minifig_layers.mjs`): every layer of
  `MINIFIG` drawn by three.js from the parts' `.lbm` on SwiftShader, the
  other layers' parts there in depth alone; run it (under `heavy`, with
  `--deps=DIR` holding three 0.186.1) after changing a list in `MINIFIG`,
  and commit `web/minifig/`.
- `likes on a profile` (`supabase/avatars.sql` `profile_choices`,
  `profile_likes`, `profile_likes_count`): `/settings` `#shows-likes`
  (POST `?op=likes_choice {shows}`, off by default); then a Likes tab
  (`data-tab="likes"`) on `/u/<handle>` and `/profile`, and GET
  `?op=likes&handle=X&page=N` (404 while not shown). `?op=profile` says
  `liked_count`, null while not shown.
- `avatar browser flow` (`tools/web/avatar_flow.mjs`, preview check
  `[avatar]`): below.
- `the monthly challenge's rules` (`supabase/challenges.sql`, 2026-10-19):
  tables `challenges` (title, brief, `starts_on`/`ends_on` whole UTC days,
  `most_parts`, `set_number`/`set_name`, `tested`, `test`, `ended_at`,
  `settled_at`), `challenge_set_parts` (the set's lots, keyed as
  `model_needs`), `challenge_entries` (model, owner, `way` hand or
  assistant), `challenge_votes` (one per challenge, way and voter),
  `challenge_winners`; read by no key. Functions, the service role's alone:
  `challenge_state`, `challenge_open(tests)`, `challenge_shown(tests)`,
  `challenge_check(challenge, model)` (`{ok, parts, set: {short,
  short_lots, counted}, tested}`), `challenge_keeps`, `challenge_set`
  (refused `past`, `overlap` naming the other, `set_empty`),
  `challenge_end`, `challenge_list`, `challenge_enter` (refused `no_model`,
  `not_yours`, `under_13`, `not_asked`, `barred`, `not_in_gallery`,
  `no_challenge`, `entered`, `three`, `rules` with its check),
  `challenge_withdraw`, `challenge_for_model`, `challenge_vote` (refused
  `not_open`, `under_13`, `not_asked`, `barred`, `no_entry`, `own`,
  `breaks`, `voted`), `challenge_settle`, `challenge_page(tests)`,
  `challenge_mine(account, challenge)`, `challenge_wins(owner, models,
  tests)`. Replaces no function. `api/_challenges.js` has the words
  (`rulesSaid`, `brokenSaid`, `ENTER_SAID`, `VOTE_SAID`) and the routes;
  `withWins` adds `won` to a page of cards (`api/share.js` list and
  shelves, `api/people.js` designer page), `challengeLine` the gallery's
  line (`?op=shelves` `challenge`).
  A test challenge is deleted by `challenge_test_delete(challenge)`
  (`supabase/challenge_test_delete.sql`, chalclean 2026-12-22, **not
  applied**: additive, the lead applies it): the service role's alone, it
  refuses `not_test` (any challenge whose `test` is false) and `none`, and
  deletes its entries, votes, shortlist, winners, set parts, notice reads
  and Talk threads (`{deleted, entries, votes, threads}`).
  `tools/web/session.mjs` `deleteTestChallenges(ids)` calls it with the
  server's key at the end of challenges_flow, cheers_flow and prompts_flow,
  which say what is left ("the run's 5 test challenges are gone ...: none
  left"); before the file is applied they say the challenges stay.
- `Share your entry and cheers` (cheers, 2026-12-09, growth1's PLAN § 4): once
  entered (`web/challenge.js` `enterDialog`, `web/model-page.js` `enterDialog`)
  the dialog's `.actions` are `[data-share-entry]` Share your entry and Close;
  it opens Share with the entry's `/m/<id>` and words naming the challenge
  (`sheetFor` on /challenge; the page's own sheet re-worded by
  `web/share-sheet.js` `sheetWords` on the model's page) and says the act
  `share.entry` (`saidAct` pushes it to `window.brickworksActs`, `web/tally.js`
  PAGE_ACTS, `api/_loop.js`). The
  entry's page: `api/_challenges.js` `enteredIn(id, tests)` reads
  `challenge_page` (the model's own test flag), `api/share.js` `enteredLine`
  draws `#entered[data-challenge][data-ends]` under the designer row
  (Entered in <a lang=en>, `[data-cheers]` hidden at none, `[data-left]`)
  and `actionBar` makes the like `data-cheer="<designer>"` Cheer; the
  model-page script says the days by the browser's clock, the cheers as the
  like counts (`likeCount`), drops both after the last day, and signed out
  asks "Sign in to cheer for <name>’s entry". Entering or withdrawing purges
  the model's kept page (`forgetPages`). /challenge while open: `#sort`
  `cheers` (Most cheered, the default), `newest`, `oldest`; a card's like
  tally says cheers; `#numbers [data-number="cheers"]`. Cheers never reach
  the vote or the pair. Proof: `tools/web/cheers_flow.mjs` on a local relay
  whose MASTER_EMAIL is a test address, under `live_db.sh --alone` (it
  refuses any other owner or a deployment).
- `the fan vote two at a time` (challengestudio, 2026-11-23; `web/challenge.js`
  `drawPair`): `/challenge?pair=hand|assistant`, or `#pair-link` ("Compare
  them two at a time, in 3D", `#pair-go`) over the cards while votes may be
  cast and the group has two entries one may vote for (not one's own, keeping
  the rules, shortlisted in rounds). `#pair-two .pair-one[data-entry]
  [data-side]` each an iframe of `/m/<id>/embed?blind=1&autoplay=1` (api/share.js:
  no maker, no bar, COEP require-corp so the isolated page shows it), its
  name and `.pair-keep` (This one); side by side, stacked under 640 px. The
  kept one stays, the next comes beside it, in this browser's order
  (`localStorage` `brickworks.pair_order`); then `#pair-vote` (Vote for
  "<name>", `confirmVote`, `POST op=vote`), `#pair-again`, `#pair-back`. No
  card, numbers, past or week is drawn on it: no maker's name or count in the
  DOM. Drawn again with the same two (the challenge read again, as each 1.5 s
  past its clock's end), a side keeps its frame and only its words are new
  (`drawSides`), never reloading both embeds; the embed shows a wide model's
  picture whole (`object-fit: contain`). `tools/web/challenge_pair_check.mjs`
  proves it on a local relay.
- `this month's challenge page` (`web/challenge.html`, `web/challenge.js`):
  `/challenge`, drawn from `GET /api/people?op=challenge` (with the sign-in
  `you`: `voted`, `entries`, `may_vote`, `why_not`; then `private,
  no-store`, else 30 s at the CDN). Laid out as the best contest pages are
  (challengepage, 2026-11-13): the head `.challenge-head` has `#status` (a
  badge: Open, Opens soon, Ended), `#title`, `#brief`, the rules as ticks
  (`#rules li`), `#enter` (Enter a model: signed out `askToSignIn`, else a
  `dialog.enter-pick` of your models in the gallery from `op=me`
  `showcase.models`, radios `model` and `way`, `POST op=enter`; a refusal
  lists `[data-rule]` and sets `dataset.challengeRefused`, once in
  `dataset.challengeEntered` the model) beside `#share`; and `#clock`:
  `#clock-h` (Ends in, Opens in, Final results), `#countdown` (`role=timer`,
  four `b[data-unit]` days/hours/minutes/seconds ticking each second, its
  `aria-label` "Ends in N days, N hours"), `#days` ("… · day N of M",
  "Ran …"), `#reach` and `#numbers li[data-number]` (entries, designers,
  votes once ended; never a nought). Then `#winners` once ended (each
  `.winner[data-entry][data-way]`, `.winner-h` "Winner, built by hand" and
  its votes, over the winner's card), before `#entries`: `#sort`
  (`.segmented`, `data-sort` newest/oldest, votes/newest once ended;
  `?sort=`), `#group-tabs` (`role=tablist`, `#tab-hand`/`#tab-assistant`
  with `span.n` counts, arrows/Home/End; `?group=assistant`; the assistant's
  group, its tab, the way radios in Enter and "each built by hand or with the
  assistant" under it only where `localStorage brickworks.assistant` is "on"
  (`WAYS`, kit.js `assistantOn`; polish6, uxaudit5: AI opt-in and quiet):
  else the hand group alone with no tab row, an entry by hand, and "Up to
  three of your models."; challenges_flow's phone visitor checks it), `#vote-said`
  (your vote named, or what you may do), `#groups` with
  `.group#group-hand`/`#group-assistant` panels (both drawn, one shown;
  each paged by `web/pager.js`, `?hand-page=`/`?assistant-page=`), each
  entry the gallery's card `.model[data-entry][data-way]` (classes `voted`,
  `mine`, `won`) with a `.vote-line` at its foot: badges Winner, Your vote,
  Your entry, `small.votes` once ended, `small.broken`, or
  `button.vote` (Vote, then `dialog.vote-confirm` before it is cast);
  `.why-not` once over the groups. Then `#how` (three `ol.steps`, two
  `details.qa`), `#next` (`.next-one`) and `#past` (`article.past-card
  [data-past]`: a mosaic of its winners, `h3 a` to its own page, days and
  entries, `.past-won span[data-entry]`). `tools/web/challenge_page.mjs`
  reads it (`drawn`) and says what each state should show (`judged`).
  `dataset.challenge` is `open`,
  `upcoming`, `ended`, `none` (Start building), `not-yet`, `gone` (a
  number with none: This month's challenge) or `broken` (`#again`, Try
  again, in the head's actions). The gallery's front
  line is `#challenge-line` (`web/gallery.js` `sayChallenge`); a card that
  won has `small.won` (`data-won`). `/challenge?id=N` (tools/deploy.sh routes it,
  after the site's own headers, to `/api/people?op=challenge_page`; the
  function holds the page as `_challenge.html`) is the same page with
  challenge N's own head (`api/_challenges.js` `challengeHead`): title
  "X · Brickworks challenge", its brief and days ("Open …", "From …", "Ran
  …: see who won."), its own canonical and `og:url`, its own picture
  (`pictureFor`: its cover, a winner, a shortlisted entry, its newest entry;
  else `/share.png`); a test one `noindex`, and only with
  `tests=1`; one not there keeps the page's own head. The challenges browser
  flow reads it raw.
- `enter this month's challenge` (`web/model-page.js` `challengeEntry`,
  `enterDialog`): for the model's own designer, signed in, `#challenge-entry`
  after `#marks`: Enter this month's challenge (`button[data-enter]`), a
  `dialog.enter` with the rules, radios `way` hand or assistant, Enter it;
  a refusal lists `[data-rule]` items (`parts`, `set`, `tested`) and sets
  `dataset.challengeRefused`; once in, "In this month's challenge, …, built
  by hand. Take it out" (`dataset.challengeEntry` `entered`). With no rules and
  the assistant off it enters at once (challengedoor: `model_enter_month`, the
  dialog saying what came of it and a founding number the entry gave).
- `setting the monthly challenge` (`web/admin.html`, `web/admin.js`
  `drawChallenges`): This month's challenge, a table `#challenges
  tr[data-challenge][data-state]` with End it now, and `#challenge-form`
  (title, brief, first and last day each as three dropdowns in a
  `fieldset.date[data-date]`, `select[name=starts_on_day|_month|_year]`
  and the same for `ends_on`, this year and next; three ticks: at most N
  parts, only the parts of set N, marked Tested); `/admin?tests=1` lists
  and sets the flows' test ones. The table is at most 24 rows, the ones not
  yet ended first, open then upcoming by their first day, then the ended,
  the one that ended last first (`supabase/challenge_list_order.sql`, 2026-10-25: newest
  first, a year planned ahead and the ended test challenges runs leave in
  coming months filled all 24, and the open one and a run's own were in
  none; `tests/test_challenge_list_order.py`,
  `tools/challenge_list_order_try.sql`). Then `#year-form` (`drawYear`, Set a year
  of themes): the first month (`select[name=year_from_month|_year]`, by
  default the month after the last challenge not ended) and twelve
  `#year-months fieldset[data-month]`, each `theme_N_title` and
  `theme_N_brief`; empty months skipped; POST `/api/admin?op=plan {themes:
  [{month, title, brief}]}`, all or none, refused in words naming the month
  (`#year-note`). An upcoming row's State says `to come, told from <day>`
  until its `announced_at`. Before challenge_year.sql, `#year-not-yet`
  shows and Set the year is disabled (`year: false` in GET /api/admin).
- `challenges between months` (`supabase/challenge_year.sql`, 2026-10-24,
  docs/SOCIAL.md U12): `challenges.announced_at` (null: told at once);
  `challenge_announced(c)`, `challenge_opened(c)`, `challenge_next(tests,
  after)`, `challenge_past(tests)` (the 24 that ran, last first, winners
  with `directory_card`, a test one only while it has an entry),
  `challenge_page_at(id, tests)` (null for one not told, not opened, or a
  test one unasked), `challenge_plan(themes, lead_days 31, test)` (refused
  `none`, `words`, `days`, `past`, `overlap` with `at` and `with`). Replaces
  challenges.sql's `challenge_shown` (an upcoming one once told),
  `challenge_page` (`challenge_page_at` of the shown one) and
  `challenge_list` (+`announced_at`), each guarded in `tools/apply_sql.mjs`
  LATER. Applied live 2026-10-24; before it, GET `?op=challenge` said
  `year: false`, no `next`, `past: []`, and `&id=N` answered `ready:
  false`, as a project without it still would. On `/challenge`: `#next[data-next]`
  (`#next-title`, `#next-days`, `#next-brief`) and `#past article.past-one
  [data-past]` (`h3 a` to `/challenge?id=N`, `.note` days and entries,
  winners as `.kept[data-entry]` with `.challenge-said` "Winner, built by
  hand · 2 votes"); `/challenge?id=N` shows `#crumbs` to the hub,
  `dataset.challenge` `gone` for a number not shown; `dataset.year` yes or
  no. Held by `tools/web/challenges_stand_in.mjs` (`--hold=challenges`).
- `judges and a fan vote and honours` (`supabase/challenge_rounds.sql`,
  2026-11-22, challengehonours, docs/SOCIAL.md rank 3): a challenge may run
  in rounds, `challenges.entries_until` (the last day of entries) and
  `votes_from` (the fan vote's first day, after it, on or before its last),
  both or neither; between them the judges choose a shortlist
  (`challenge_shortlist`, up to five in each group, each an entry shown that
  keeps the rules, deleted with its entry and so with the account), and the
  fan vote opens on `votes_from` once it is out (`shortlisted_at`).
  `judge_name` (the owner's words) or `judge_account` (on delete set null: a
  profile, its own name read live) name the guest judge on the page, named
  and linked only while that profile is shown; `cover_model`
  (a model in the gallery) is its picture where it is shared. Functions, the
  service role's alone: `challenge_round(c)` (entries, judging, vote; null in
  one round), `challenge_rounds_set` (refused `no_challenge`, `ended`,
  `days`, `voting` for days moved in the fan vote, `votes` for rounds put on
  a challenge already voted in, `shortlisted` (entries opened again or
  rounds taken off with a shortlist out),
  `no_judge`, `judge_name`, `cover`), `challenge_shortlist_set` (refused
  `not_rounds`, `entries_open`, `voting`, `ended`, `too_many` with `way`,
  `not_entry`/`breaks` with `model`), `challenge_rounds_of(id)`,
  `challenge_enter_round` (refused `closed` once entries close, said only
  of the caller's own published model, else
  `challenge_enter`), `challenge_vote_round` (refused `not_yet` before the
  fan vote, `not_shortlisted`, else `challenge_vote`: the blind vote and the
  rules unchanged), `challenge_settle_rounds` (`challenge_settle`'s count,
  the shortlist alone in rounds, then the winners This week's pick the week
  after it ended, `gallery_picks`, the most voted first, a week each) and
  `challenge_settle_due(tests)` (asked by `challengeLine`, so the pick comes
  on time without the page). Replaces no function; the API asks the new ones
  and, before the file (404), the old ones. The owner sets them on the
  challenge's panel (`/admin#challenges/N`, `web/admin-challenges.js`
  `roundsPart`, `shortlistPart`; POST `/api/admin?op=challenge_rounds` and
  `?op=shortlist`, `api/_console_challenges.js`). On `/challenge`: `#status`
  Entries open / Judging / Fan vote, `#clock-h` Entries close in / Fan vote
  opens in / Fan vote ends in, `#rounds li[data-round]` with
  `aria-current="step"`, `#judge` ("Guest judge X chooses the shortlist",
  `a` to `/u/<handle>`), `.model.shortlisted` with a Shortlisted badge, Vote
  only on those in the fan vote; the head is held unseen until drawn
  (`:root:not([data-challenge]) .challenge-top`), so it moves nothing as it
  loads. `/challenge.png` (tools/deploy.sh, relay_server.mjs) redirects to
  the shown challenge's picture (`pictureFor`: cover, winner, shortlisted,
  newest entry, else `/share.png`), the hub's `og:image`. Proven by the dry
  run (`tools/challenge_rounds_try.sql`) and the challenges browser flow's
  part 7 once applied (before it, the panel says not open yet and
  `challenge_rounds` answers 503).
- `this month's challenge on the home page` (`web/index.html`
  `#challenge`, `web/landing.js` `challenge`, `standing`): in the first
  screen, beside the search from 900 px and under the shelf on a phone. Its
  name, brief and days are written in at the deploy
  (`tools/web/home_shelf.mjs`, `lang="en"`: its makers' words), then said
  again at once from GET `/api/share?op=shelves` (`challenge`:
  `challengeLine`, with `brief` and, in rounds, `entries_until`,
  `votes_from`, `shortlisted`): `#challenge-when` This month / Entries open
  / Judging / Fan vote / Coming next, `#challenge-left` "10 days left",
  "Last day", "Entries close in 3 days", `#challenge-h`, the brief,
  `#challenge-days`, `#challenge-go`; `dataset.challenge` open / next /
  none. Since homefeed (2026-11-23) it is a post of the feed
  (`web/home-feed.js` `challengePostHtml`, `#challenge`, the same ids),
  third at the latest, with up to four entries (`/api/people?op=challenge`'s
  groups); This week's pick (`pick`) is the feed's first post, marked
  Week's pick (`.post[data-pick]`).
- `a month's way in with no entries` (challengedoor, 2026-12-27; `web/card.js`
  `challengeDoor`): an open month with no entries draws, in its picture's box,
  its cover (`challenge.cover`, `aria-label="Cover"`, `data-press="challenge_cover"`),
  else the open week's template (`prompt_now.start`) as `ul.post-entries.start`
  (`data-door` `linked` where the plan runs the week beside it, `c.beside`,
  else `week`) marked `.entries-mark` A start, with `#challenge-start`
  (`.cta.ghost.entries-start`, secondary: the home's screen has one yellow,
  its own Start building or Share a build, design_flow's `yellowScreens`,
  rel-m540; Start with <week>, `studioAttrs` so the copy is in
  `data-app`, `data-press="challenge_start"`; the picture `challenge_start_picture`),
  else `.post-entries.none`; `#challenge-go` Enter stays. `compose` carries
  `prompt_now` as the item's `week`, and a test month only with `tests`
  (the home asked with `?tests=1`). On `/challenge` the empty group's
  `.state` has `.door-pic` and Start with <week> (`challenge_page_start`) beside
  Enter a model (`challenge_page_enter`); the no-model Enter dialog the same
  (`challenge_dialog_start`, else Open the studio `challenge_dialog_studio`); the
  hub's week Start carries the page's language. Proof: `tests/test_challenge_door.py`,
  `challengedoor browser flow`; pictures `bench/results/challengedoor-2026-12-27/shots.mjs`.
- `the month offered after a publish` (`src/ui/share_panel.gd` `month_offer`,
  `_follow_month`, `enter_month`; `api/share.js` answer `month` from
  `api/_challenges.js` `monthOffer`): a listed, finished publish while a month
  takes entries, the model keeps its rules (`challenge_for_model`'s check), is
  not in it and its maker has under three in it, is answered with
  `{id, title, words, ends_on, page}`; Share then shows `share_month_enter`
  (Enter <month>) and, with the assistant on, `share_month_way` under the
  status and the founders' link, also for a copy of a week's template (Enter
  under More options hides while it shows), with `_month_said` under it saying
  what the press does. `_month_as_published` (listed with a name, `_link_now`
  "current"): one press, `POST ?op=enter` with the offered `challenge` number,
  no publish; else the first press only opens More options (`_month_confirm`,
  "Publish and enter"), the second lists it, ticks Show who made it, publishes
  again (`up` empty: stops) and enters. The status adds "Entered in <month>,
  built by hand. It is on the challenge's page: …" and, when the answer's
  `founder` says this entry gave it, "You are founding builder no. N."; refused
  `moved` (the month turned over) drops the offer and says the server's words.
  `page_state().month` {offered, shown, entered, said, does, confirm, button};
  `page_state().credit`. Server (`api/_challenges.js`): `monthOffer` null for a
  model credited to its LDraw modeller (`modelled`); `enter` refuses such a
  model (`modelled`, 422) before writing, refuses before writing when the month
  open for the model (`challenge_for_model`) is not `challenge` (`moved`, 409;
  never `challenge_withdraw`, which empties every open challenge of the model,
  the week's entry too), and says `founder` only
  when this entry gave it (`founderEarned`: `rpc/founder_claim_said`'s `new`,
  `supabase/founder_claim_said.sql`, **not applied**: additive, the lead applies
  it; before it the founders read found none, a failed read says nothing);
  `challengeEntry` answers `made` (`madeOf`) and no challenge for a credited
  model. On a model's own page (`web/model-page.js` `challengeEntry`) Enter is
  `model_enter_month` and enters at once (`enterDialog(said, {now: true})`) in
  the group `said.made` names when the month has no rules, else
  `model_enter_ask` opens the dialog (its hidden way `said.made` with the
  assistant off); an unreachable server is said, Enter it back on. The home
  card's start only while `challengeEntering` (open, its round of entries,
  the shelves' `entries_until`). Proof: `tests/test_challenge_door_api.py`,
  `challengedoor browser flow`.
- `challengedoor browser flow` (`tools/web/challengedoor_flow.mjs`, local only,
  through `tools/web/challengedoor_run.sh PORT OUT`): the site (`tools/site.py`)
  and `build/web` on one relay with `--live-db` (the export's page served at
  `/app` as `app.html`, `relay_server.mjs`), its `MASTER_EMAIL` a resend.dev
  throwaway; under `live_db.sh --alone`. A test month and week, the run laying
  the template; a fresh account on `/?tests=1` at 1280: the card's start and its
  height beside its row, Start into the copy, Ctrl+A Ctrl+D a part, Share, List
  it in the gallery, Publish, the month offered saying her name goes on it; an
  edit to the name: the press publishes nothing, keeps listed and credit, says
  Publish and enter; the edit taken back, one press enters as published (no new
  version), the hub's groups holding it, the card then showing its picture; two
  more models by the API, each offered the month, each entered from its page in
  one tap in its own record's group (hand, then made with the assistant with the
  browser's switch off); ends and deletes the month, the week, the models and
  both throwaways. `RELAY_TREE=<a copy of the code before,
  with this relay_server.mjs and a build/web>` walks the old code.
- `week's pick check` (`tools/web/weekpick_check.mjs`, weekpick 2026-11-28):
  locally, this checkout's pages (or `--web=DIR`'s) with the stand-in's
  shelves given each case's pick: shared 24 Oct and quiet says "Shared 24 Oct,
  and Tested" and never "new this week"; shared two days ago "New this week";
  built twice "Built twice this week"; the home's first post marked Week's
  pick, its head "shared a build · 24 Oct", never "this week's pick";
  "Featured today" only when the cron kept it today. With `--url` of a
  protected preview and `BW_BYPASS` (read only, the bypass as Vercel's
  cookie alone, never a header): the deployment's own pick said truly, and
  View in 3D draws on `/library/set/6208-1` and on the pick's page at 1280
  and 390 (the 3D view's own scene asked with `credentials: "same-origin"`,
  `tools/viewer/inline.js`).
- `challenge home check` (`tools/web/challengehome_check.mjs`, preview check
  `challengehome`): read only; the home page's `#challenge` post (its days
  left while one is open) third in the feed at the latest, and the pick
  the feed's first post (`.post[data-pick]`, its picture drawn, whenever
  `op=shelves` has a pick) begun in the first screen, at 390 and 1280,
  light and dark; `/challenge` moves at most 0.1 as it loads
  (layout shifts without input, the largest burst) at 390, 768 and 1280;
  the head's `og:image` is `/challenge.png`, which redirects to the shown
  challenge's own card (`/challenge/N.png?v=`, seorender: its title beside
  its model's picture), the site's picture only with none shown; `--admin` the panel of the
  checks' own test challenge (`/admin?tests=1#challenges/N`) with How it
  runs at the three widths. Pictures in `--out`.
- `saying something in place` (`web/composer.js`
  `makeComposer`, `wireComposer`, `commentsInCard`, `replyInCard`;
  feedinline, 2026-11-23): one composer wherever something is said, so
  nobody leaves a page to reply. A build's post of the feed shows its newest
  two comments (`saidLineHtml`, from `talk_talking`), "n more" opening the
  rest in the post, and Add a comment opens the composer there; a Talk post
  of the feed and each row of `/talk` lists (`api/_talk.js` `threadRowHtml`,
  `a[data-reply-thread]`, the thread's `#reply` without a script) open it in
  place, the reply under the latest, the count one more. The model page's box
  and a comment's Reply (`web/model-page.js`) and a thread's reply box
  (`web/talk.js`) are the same composer. The same everywhere: Enter is a new
  line, Ctrl+Enter (Cmd+Enter) or Post posts, a second press while it goes
  sends nothing; Escape closes one opened in place, the focus back on what
  opened it; under the box the guidelines and the keys (not on a phone), the
  count near the most; signed out, Post asks to sign in in the house's
  dialog and then posts the kept words from the same place (the feed keeps
  its posts across the sign-in, `draw({kept})`); a person who may not post
  (under 13, barred, comments off, a locked thread) is told why in the
  server's words, and no box. In a card the line shows at once (`.pending`),
  then the server's; refused, it goes and the words are back in the box;
  posted, the box empties and folds back to the button that opened it, the
  focus on it, and a hidden `.said-heard` (`role=status`) says "Posted."
  (the new line is the proof; no visible Posted line). Prove it with
  `tools/web/homefeed_check.mjs --url=<relay or preview> --signed-in`
  (4, 8, 9), `tools/web/talk_flow.mjs` (1, 8b) and
  `tools/web/comments_flow.mjs`.
  **A name before the first public act** (socialloop, 2026-11-24;
  `web/account.js` `nameFirst`): signed in, 13 or over and with no profile
  (`/api/account` says `profile: null`; left out when it could not be read,
  and then nobody is asked), Post first opens First steps' Make your profile
  alone (`firstSteps({profileOnly: true})`, `dialog.first-steps[data-step=profile]`,
  `#first-name`, `#first-handle`, `#first-make`, `#first-skip`) over the page,
  the words still in the box under it; made, the act goes credited (a
  comment's name a link to `/u/<handle>`; earlier ones by the account too),
  and no later act asks; Skip or Escape lets it go as "A builder", and the
  next act asks again. The same before Talk's new thread (`web/talk.js`
  `newPage`) and Share it (`web/share-model.js`, which sends the name made
  as the credit). An account under 13 (or not answered) is never asked and
  meets the words it met before. A flow whose account posts through a page
  needs a profile first (`op=profile`), or must answer the ask: comments_flow
  and homefeed_check (9) do. **Reply where you read**: on `/notifications`
  a comment's, a reply's, a mention's or a Talk post's line has Reply
  (`.notice-acts button.post-say`, 44 px under a finger), which opens this
  composer in place (`replyInCard(line, thread, {comment})`, the script
  loaded on the first press): a model's to the comment by `op=reply` (into
  its thread), Talk's by `op=talk_reply`. Posted, the line says Replied
  (`.pill.answered`), the reply under it with See your reply (`.said-see`,
  `/m/<id>#comment-<n>`), the group read, the focus back on Reply; the model
  page has it at once. Prove both with `tools/web/socialloop_flow.mjs
  --url=<relay or preview>` (pictures at 1280 and 390; de, fr, es).
- `the home page's feed` (`web/home-feed.js` `postHtml`, `compose`,
  `feedItem`, `saidLineHtml`; `web/landing.js` `draw`, `freshen`, `showMore`, `like`,
  `talkIn`, `liven`, `turn`, `tryHere`; `web/index.html` `#stream`;
  docs/HOME.md, docs/SOCIAL.md section 11): one stream of posts, each
  `article.post.<kind>` (build, talk, challenge, try, people, photo) in the
  order `compose` takes (For you: builders' own newest first, `realBuild`,
  never the house's account, `LEAD` of them, then the week's pick, the
  rest of theirs, then Top and New in turn, the house's seeds among
  them; the challenge third, a Talk thread fifth, Try it here sixth; Talk's
  posts never a month's challenge thread `folds` would fold), the first six
  written into the page at the deploy (`data-stream="served"`), the rest
  asked once the page is idle and put in under them, Show more for the
  next page. A served post is told its counts in place (`freshen`), never
  moved, while the builds leading the served page still lead the feed as
  composed now (`ledOtherwise`); once a build shared since the deploy leads
  (or the gate moved one), the first page is drawn again in the order of
  now, unless the person is in a served post (its 3D turning, a control
  focused) (homelead, rel-m540; `challengehome_check` "the first ... wanted
  <the newest real build>"). The deploy bakes by its own `GATE.txt`
  (`home_shelf.mjs` `gated`), never the tier the deployment before gave a
  card (`tests/test_gatefix.py`); `<html data-feed-live>` same / changed / none, `data-feed-tab`.
  A post's head (`headHtml`): the name and the day beside it
  (`.post-name`, the name giving way to an ellipsis, the day whole), what
  they did under it (`.post-line`): at the line's end the day was cut at
  390 in German and French (reds22; `site_lang_flow` "nothing cut short",
  `weekpick_check` reads both). The line has 272 px at 390 and 242 at 360
  whatever the name or the day; each language's words fit it (wordsfit,
  12-28: "hat ein Modell aus der LDraw-Bibliothek geteilt" took 286, now
  "hat ein LDraw-Modell geteilt"; French and Spanish "un modèle LDraw",
  "un modelo de LDraw"; the studio's "im Browser, nichts zu installieren").
  `site_lang_flow` pins the home's feed to lead with that longest head
  (`pinFeed`: an LDraw model as it is, a 20-character name, the longest
  time ago), so it reads it at any hour ("the feed's longest head drawn").
  homefeed_check step 3 wants the made pills the post's own model owes, read
  from the feed's reply (`tools/web/feed_made.mjs`, `tests/test_feed_made.py`):
  none for one built by hand of one step with nothing that moves.
  A build's card at rest (feedcards, APP_UX13) is its head, picture, name,
  one quiet line of how it was made and its size, and four controls: like,
  comments, Open in the studio and More (`details.more-menu.post-more`:
  Remix, Build it, Parts, Share, Follow its builder); 3D over the picture
  shows under a mouse only with the pointer or the keyboard in the post;
  no count says 0 (a Talk post's 0 replies neither); what was said shows
  only once its comments are opened (`.post.build .post-talk` hidden until
  `.open`, and kept once its composer is made). **An equal grid**
  (foryougrid, 2026-12-06, bench/results/foryougrid-2026-12-06/FINDINGS.txt):
  1 column under 700 px, 2, 3 from 1100, 4 from 1560, every post one cell.
  **Every post one box** (samecards, 2026-12-25, the owner's second ask;
  site.css `.post` `--post-head` 68, `--post-line` 24, `--post-foot` a
  control's height): a head of one height (a glyph face for the studio, the
  challenge and builders to follow), a 4:3 picture area for every kind (a
  thread with no picture: its first words as a quote on its board's glyph,
  `.post-tile`; the challenge: its entries one to four in the box,
  `.entries-pic`, See the entries over them, or the empty state; builders to
  follow: their rows in the box, `.people-media`), a title with two lines'
  room (clamped, its whole in the link), one line under it (`.post-meta` /
  `.post-made`: how it was made, a thread's latest reply or first words or
  "Be the first to reply", the challenge's days and brief, a photo's words,
  a founder's mark), and the controls one line at the foot (Open in the
  studio wraps inside its button, never past the row). The pick's note is a
  caption over its picture's foot, what you own a pill over its top corner,
  so neither adds a line; the phone's 4:5 studio is gone; Building now's
  shows are posts leading the stream itself (`web/live-now.js` `post`,
  `lead`, `data-live-as="posts"`: put in at `#stream`'s head, "brickworks:
  live" said; its heading over the stream; a profile keeps its row of small
  cards), the stream's posts filling the rest of their row: `web/landing.js`
  keeps the stream's posts, the live ones counted, a multiple of `PAGE`
  (12, whole rows at 1 to 4 columns) while there is more to show (`toWhole`,
  `even`: what waits put in, or with too little waiting the posts past the
  last whole page given back to it for Show more; a draw, Retry and the
  skeletons keep the live posts), so no row has a hole with 0 to 12 shows
  building now, the stream's own end aside. Opening a card's
  comments or a thread's reply still grows that card (and its row) while
  open. `tools/web/feedsize_check.mjs` measures every post of every kind
  (below); homefeed_check step 3 measures these at 390 and 1280 (and two
  builds' pictures in a phone's first two screens).
  On a build: Like (`POST /api/people?op=like`), the comment button (its box in
  place, `GET op=comments` for the version, `POST op=comment`) and Follow
  in More (`web/follow.js` `followButton`, a visitor's drawn without asking)
  each ask a visitor to sign in on the spot (`account.js` `askToSignIn`)
  and go on after, a new person's First steps offered only once it is
  done (a snackbar), the like put on the stream as drawn again for them
  (`signedInDraw`), and the post they pressed held where it was on the
  screen as the visitor's band gives way to the search row (318 px to 76
  at 1280); the Following tab waits on a Follow still being sent
  (`follow.js` `followsSettled`; checkdrift 2026-11-23, homefeed_check
  steps 8 to 10, which measure the post on the screen, not scrollY);
  Share (`navigator.share`, else the link copied); 3D
  (`data-feed-turn`, `web/viewer3d.js` `open3d({spin: true})` in the
  picture's place on a 0.7 s hover with a fine pointer or a tap); Open in
  the studio `/app?view=<id>`, Remix `/app?copy=<id>`, Build it
  `/app?view=<id>&build`, Parts `/m/<id>#parts`; a link per how it was
  made to its docs page (`MADE_DOCS`, `a.made`). Try it here (`data-feed-try`) puts
  `/app?view=<id>` in an iframe on the tap only; the app there starts the
  engine without threads (`src/boot/shell.html`: `crossOriginIsolated`
  false), and deploy.sh's `app_closed` lets the site's own pages frame it;
  its ways out take the whole window (`src/main.gd` `WHOLE_WINDOW`). Signed
  in (`<html data-signed="in">`, web/theme.js before the first frame): the
  band is its search row alone, `#find-q` with Share a build (`/app?share`,
  `main.gd` `_maybe_share`) and Share a file beside it (`.home-acts >
  .mine`), over the tabs For you, Following (`op=feed`) and New
  (homefix, 2026-11-23; homefeed_check step 7: the search in view, level
  with Share a build, "/" focusing it, the first post over the foot).
  Prove it with `tools/web/homefeed_check.mjs --url=<a served site>
  [--signed-in] [--try-start]` and `tools/web/landing_check.mjs`: a site
  put together by `tools/site.py OUT` and filled by `node
  tools/web/home_shelf.mjs OUT --from=<preview>` (BW_BYPASS for a
  preview), served with the API behind it. Talk's posts need
  `talk_latest&reply=1` (`api/_talk.js` `lastReply`): a relay with
  `--hold=talk`, or a deployment with talk.sql applied.
- `the home page's search` (`web/home-find.js` `found`, `rowsHtml`,
  `findAsYouType`): two letters ask `op=list&q=` (models, and the builders
  among their makers whose names hold a word typed) and `op=library&q=`
  (sets), four of each, the gallery's and the sets' own search last; the
  field is an ARIA combobox (`aria-expanded`, `aria-activedescendant`),
  arrows move, Enter opens the row moved to or sends the search to
  `/gallery?q=` in the page's language, Escape closes. landing_check's
  `search`.
- `the site's search in every header` (headsearch, 2026-12-06; docs/APP_UX14.md
  block 3): `web/_shell.html`'s `form.site-search[data-site-search]` after the
  mark on every page (`tools/site_shell.py`, the server's pages through
  `siteChrome`), the box from 1100 px, a 44 px magnifier under it that opens
  it across the bar (Cancel, Escape), beside Open the studio on a phone.
  Cancel (`.site-search-close`, 44 px) shows only in the open box; open, the
  mark, the nav and Menu are `visibility: hidden` until it shuts (headsearch2:
  `button.link` outweighed a one-class rule and drew Cancel in every closed
  header). Under 360 px Open the studio's words may take two lines (the cube,
  the magnifier and Menu leave no room); from 360 the bar is one line in
  en/de/fr/es, Menu 16 px from the edge. Signed in on a phone (the bell beside
  your avatar: five things) the three round buttons stand with no gap and Open
  the studio 4 px either side, the cube's picture on the page's edge, so your
  avatar keeps the 16 px gutter at 360 and 375 (designreds; design_flow's
  header gutter at 320, 360 and 390). A sign-in kept draws that bar from the
  first frame (`:root[data-signed="in"]`, site.css): the bell's place held
  at the nav's end under 900 px, and from 900 Sign in's place the bell's and
  the avatar's 92 px, so nothing moves as web/follow.js fills them
  (pagefinish: the cube's word went and the magnifier moved 210 px at 390;
  the links 16 px at 1280); drawSignedOut drops `data-signed` where the
  sign-in kept is gone. The box is 380 px where the bar has
  room (its words whole at 1280), its placeholder ending in an ellipsis
  narrower. On the signed-in home, whose own `.home-acts > form.find` is the
  same search, the header's steps back (`data-ceded="yes"`, `visibility:
  hidden`, hidden from the first frame by CSS) while that box is in view under
  the header and comes back once it has gone under it (`site-search.js`
  `cede`, an IntersectionObserver; never while open or focused): one search
  box a screen, the bar never moved (sitelane; homefeed_check part 7 asserts
  it on a preview).
  `web/site-search.js` (imported by `web/follow.js`): "/" anywhere unless the
  page has its own `[aria-keyshortcuts="/"]` search in view (gallery, home,
  docs); as it is typed `GET /api/share?op=suggest&q=` (`api/share.js`
  `suggest`, `api/_suggest.js` `suggestGroups`): models, builders (makers of a
  listed model whose name holds a typed word), sets, Talk's threads and the
  docs (`/docs/search.json`, read from the deployment past its protection),
  each group ranked by `api/_search.js`, the best group first (tier, quality,
  every word as typed; a handle typed is that builder), `PAGE_KEPT` at the CDN
  under the gallery and talk tags. Answers kept per page; the list's
  `data-for` names whose answer it shows. Enter opens `/search?q=`
  (`web/search.html`, noindex, copies in de/fr/es): the groups as tabs
  (`web/tabs.js`), 24 a group (`&n=all`), each with its place's own search.
  The last six searches on the device (`brickworks.search.recent`), offered on
  an empty box, Clear all. `tools/web/headsearch_flow.mjs` (every page of
  site_check's list at 1280/390/360, light and a few dark: no Cancel, every
  item on the bar's one row, the door one line, 16 px to the edge; "/", the
  phone's open at 390/360 and German 360 with Cancel 44 px and the rest
  hidden, 20 builders'
  queries of `tests/headsearch_queries.tsv` right in the first group on 18,
  rows within 150 ms of a key at p95 from the CDN, the results' tabs, recent,
  axe); `tests/test_suggest.py`.
- `home hero` (herostudio, 2026-11-26; hero, 2026-12-19, the owner's #424:
  "too text heavy ... less text, more show", bench/results/hero-2026-12-19/
  RESEARCH.md section 5; docs/HOME.md "The hero", docs/HERO.md the
  competitors): signed out, `#home` is the h1 "Design LEGO® models in your
  browser", one `.lede` ("A complete CAD with every LDraw part. Free, with
  nothing to install."), `.home-acts` with `a.start` (Open the studio,
  `/app`) and `a.see` (See the gallery, `/gallery`) and no search (`.find`
  is signed-in only), and `.home-counts` ("29,740 parts · 28,441 sets ·
  17,405 minifigures", `tests/test_home_counts.py` holds them to
  docs-site/ldraw-library.md and vendor/rebrickable): under 45 words in
  every language. Beside them from 900 px (a 12-column grid, words 7, loop
  5) `#hero-loop`, no window bar; under 600 px the phone's cut's middle at
  4:3, the content's width, under the actions (the two side by side where
  their words fit), so the feed's first post stays within 1.3 windows with
  the cards and the row under them (`landing_check`, `homefeed_check`); the
  village row there one plot beside its words. Under both `ul.home-cards`, five
  `a.pic-card`s (Renders like a photo `/docs/render`, Instructions like the
  box's `/instructions-maker`, Every real set, in 3D `/library`, What can I
  build? `/docs/collection`, Build together, live `/docs/build-together`),
  each a picture cut from a docs picture by `tools/site/home_cards.py`
  (`web/img/home/`, a light take where the docs have one, the page's theme
  choosing it as the poster's) with its words in a pill over its foot: five
  in a row from 900 px, a scroller row to swipe under it; hidden signed in.
  Under the cards one row (three cells from 900 px, stacked under it):
  `#home-person` (uxaudit16 #6), one line "{name} shared {model} · day" with
  its picture: the newest model of the gallery's newest list by a builder
  with a page, never the house's (`home-feed.js` newestByPerson,
  personLineHtml), written in at the deploy between `<!--person-->` markers
  and again by `landing.js` drawPerson; nobody's, nothing; hidden signed in
  (`landing_check.mjs` "people" asserts it is the server's newest builder's,
  in the window on a laptop and within 1.3 windows on a phone); the village
  row (`#village-row`, three plots there; in a browser whose studio built its
  first house, `landing.js` houseRow from localStorage `brickworks.house`
  (`home-feed.js` houseSaid, src/ui/made_here.gd): "Your house is no. N in the
  village." with See your house `/village?house=N` (`home_house_see`), or
  "Your house is built: put it in the village." with Put it in `/app?village`
  (`home_house_put`) and See the village, in place of Build yours, its line
  held at its drawn height, the village's answer leaving those words; returnnext,
  bench/results/returnnext-2026-12-27/home_row.mjs pictures it); and this week's quick build
  (`#home-now`, a picture, its name and Start, no card round it). Signed in
  the band is the search, the village row and the quick build's card as
  before. `landing_check.mjs` asserts the five cards begun in the first
  screen (all five in its width from 900 px). The loop's poster
  `.loop-poster` is in the HTML (`<picture>`: `web/img/hero/studio-phone-
  {360,720}.webp` under 600 px, else `studio-desktop-{720,1440}.webp`), the
  loop's own frame where its render has faded in (a red car on a wooden
  table; `tools/site/hero_capture.json` poster `{"segment": "render"}`);
  `web/landing.js` `hero()` adds a muted, looping, inline `<video>` after
  the load, at idle, in view, from `/img/hero/studio-{desktop|phone}.{av1|h264}.mp4`
  (AV1 where `canPlayType` says so), begun at that frame (the render cue
  plus its 19 frames' fade) so it takes the poster's place on the same
  picture, faded in on `playing` (`.hero-loop.live`); none under
  prefers-reduced-motion or `navigator.connection.saveData`.
  `<html data-hero>`: poster, still, loading, playing, paused,
  kept-failed. The studio fetched ahead (webstart14, `web/studio-ahead.js`
  `studioAhead`, which `web/landing.js` calls with `{ member: true, band:
  #home }` and, since prestart, `web/model-page.js` with nothing: a model's
  and a set's page fetch on the pointer near their Build it or Open in
  Brickworks, focus or a press only, never for being signed in or
  scrolling; `tools/web/studio_ahead_flow.mjs` proves both pages on the
  design stand-in with a made-up placed `/app`, its three files counted, a
  phone skipped, 0 FAIL, against 9 on pre261's pages), on intent only: for a member signed in, 3 s after the
  load at idle; for anyone else once the mouse comes within 200 px of a
  link into the studio (an `href` of `/app`, bare or with a query: Start
  building, Open the app, a post's Open in the studio), one takes the
  focus or is pressed, or the hero band (`#home`) is scrolled past. A home visit with no intent fetches none of it
  (it was 9.7 MB at every visit). The page reads `/app`'s own
  `GODOT_CONFIG` and fetches its engine's `.js` and `.wasm` (`/e/<hash>/`)
  and its pack (`/b/<sha>/index.pck`) as `<link rel=prefetch>`, at the
  lowest priority and on through the click, so Start building's studio
  takes them from the browser's cache (both immutable; CDP says
  `fromDiskCache` for both, the wasm compiled at 1.2 s, webstart14); not
  on Save-Data, a 2g/3g or cellular connection, a window under 600 px, an
  iPhone or iPad (its engine is the switch's), nor a build not placed.
  `<html data-studio-ahead>`: waiting (for intent), fetching, fetched,
  failed, `skipped <why>` (save-data, slow, cellular, phone, apple,
  unplaced); `data-studio-ahead-by`: member, near, focus, press,
  scrolled. Timed from the click by `tools/web/load_check.mjs --from=/`
  (each cold load reads the page `--from-wait` s, brings the pointer to
  its first link into the studio, holds it `--hover` ms and clicks; the
  attribute at the click is said) against `tools/web/serve.py --site web
  --app /b/<sha>/index.html` on a folder `place_build.py` placed: the home
  sent `same-origin-allow-popups`, the studio `same-origin`, as deployed.
  Not prerendered: a prerendered `/app` starts no worker before the click
  (docs/PHONE.md, prestart). Proven by
  `the start by phase` with `--from=/` (the visit comes from the home page,
  signed in as the checks' pool account, so a member's; the attribute at
  the click is in its table), and the bytes of a home visit with and
  without intent by webstart14's `homebytes.mjs` (bench results); `homefeed`'s check 6 counts
  these apart from the post's studio (the addresses of the page's own
  `link[rel=prefetch]`, read at the check, as Playwright gives a link
  prefetch no type of its own; and its fetch of `/app`). `#loop-say` shows the caption of the moment from
  `data-cues-desktop` / `data-cues-phone` ("seconds;t:word,..."; words in
  `CUE_WORDS`, through say()); `#loop-stop` (aria-pressed) pauses and plays.
  Made by `python3 tools/site/hero_capture.py` (the probe
  `src/dev/hero_capture_probe.gd` plays `tools/site/hero_capture.json` in
  the studio at a fixed 30 fps, windowed on the GPU through tools/probe.sh:
  `tools/site/hero_house.ldr` built by hand on its plate, a set's steps,
  a turn, and its render made off camera and shown full-frame;
  `--frames=DIR` cuts a run's frames, `--out=DIR` a trial elsewhere,
  `--sheets=DIR` 4 x 3 contact sheets of each cut to look at,
  `--check` the files and the page's cues against `web/hero/studio.json`).
  It refuses a cut whose words in sight (the probe's `texts.json`) show a
  path, the session's names, a form's placeholder or work under way:
  `python3 tools/minitest.py tests/test_hero_capture.py` plants one.
  Each language's copy plays the studio in its language (uxaudit9 #9: /de
  played the English studio beside German words): `hero_capture.py
  --lang=de` plays the plan in a studio started with the app's `--lang=`,
  into `web/img/hero/de/`, its record under `web/hero/studio.json`'s
  "languages", refused unless at least 10 of the words it drew were that
  language's and for that language's own words of work under way;
  `tools/site_lang.py` (`hero_loop`) points the copy's poster, `#hero-loop`'s
  `data-loop` (`/img/hero/de/studio`, which `web/landing.js` plays) and
  its cues at them; `tools/site_shots.sh` takes each language's two cuts
  too, and `hero_capture.py --check` wants all of them. `hero_check.mjs`
  opens /de, /fr and /es at 1280 and 390 and fails a poster or a loop not
  from `/img/hero/<code>/`. Each cut has a light take (uxaudit12 #9: a light
  site and studio with a dark loop between them): `hero_capture.py
  --theme=light [--lang=de]` plays the plan in a studio whose System choice
  is answered light (`hero_capture_probe.gd --theme=light`,
  `ThemeChoice.system_said`; the cut says its theme and a wrong one is
  refused), into `studio-<cut>-light.*`, recorded under "light"; the
  poster's `<source data-take="light">`s match `prefers-color-scheme:
  light` and `web/landing.js` (`takeNow`, `posterTake`) plays the take of
  the page's theme, a Light or Dark chosen on the site over the computer's,
  and follows a change; `--check` wants every language's light take with
  the page's cues. `hero_check.mjs` reads the take at each width and theme,
  and a choice against the computer's; `personfirst_flow.mjs` as a person.
  Check: `node tools/web/hero_check.mjs --dir=web` (or `--dir=OUT
  [--from=<preview>]`, or `--url=<deployment>`) `[--out=DIR]`: at 1280 and
  390, light and dark, the width's poster by the load, the loop after it
  and playing (cut, codec, muted/loop/inline, under 1.5 MB), captions
  changing, Pause and Play, CLS 0, no three.js; the header mark; less
  motion, save-data and a slow line (effectiveType 3g, speed6) keeping the
  poster with no loop asked for.
- `header mark` (herostudio, 2026-11-26): `.site-head .mark .chip` on every
  page, 30 px, is `web/icon.svg` at rest and, while `.turning`, the mark
  in bricks stepping through the 30 frames of
  `web/img/hero/mark-turn.webp` (site.css; `tools/site/mark_turn.mjs` draws
  it with `hero3d` `pose()` from `web/hero/mark.json`, after
  `tools/web/hero_mark.mjs` and `node tools/viewer/build.mjs`).
  `web/theme.js` adds `web/mark.js` at the page's load (a page with
  `.site-head .mark`, never under prefers-reduced-motion); mark.js asks for
  the frames, waits for their decode, then adds `.turning` (CSS
  `mark-turn`, steps(30), 1.15 s) once a visit (sessionStorage
  `brickworks.mark`) and on a pointer coming onto it or a focus. Kept out
  of theme.js for the embed's 24 KB script budget. `tools/web/hero_mark.mjs`
  writes `models/brickworks_mark.ldr` (an app example; Tested by
  `src/dev/tested_models_probe.gd`), `web/hero/mark.ldr` and
  `web/hero/mark.json`; `--check` says whether they are what it writes.
  hero_check's `mark` lines prove it.
- `home shelf at deploy` (`tools/web/home_shelf.mjs`, run by
  `tools/deploy.sh` after `tools/site.py`): `--from=` the answers read
  (default brickworks.diy; `ASKS`, as web/landing.js asks them signed
  out), `--save` keeps them in `web/_home.json`, `--offline` reads only
  that. Writes the feed's first six posts (`decide`, home-feed.js
  `compose`) between `<!--feed-->` and `<!--/feed-->` in each language's
  copy (`filled`, the words from `web/<code>/words.json`), one picture eager,
  copies the posts' pictures to `/img/home/`, and says how many posts of
  which kinds and whether each answer was live or kept. Never fails a
  deploy for an answer it could not read. `tests/test_home_shelf.py`
  (minitest) drives `decide` and `filled`: nothing read (the skeletons
  stay), today's answers (the newest builder's own build first, the pick
  heading the house's seeds, the challenge third, the
  studio's verbs and crawlable links on every build, one eager picture,
  every id once), Talk once applied (a thread with its latest reply), words
  typed to break the page (escaped; a thread's address from the answer
  never trusted), the German copy, a test challenge (never written) and
  an open one with its days in French.
  The same run serves the gallery's first card (seo2): this week's pick
  (`galleryPick`, the shelves' pick with the list's own word on it and its
  kinds' names) drawn into each language's `gallery.html` (`galleryFilled`,
  web/card.js `pickParts`, the drawing web/models.js `drawShelves` uses),
  `#pick` shown, the card `data-served`, its picture eager and
  `fetchpriority="high"` from `/img/home/` with the home's, and the
  month's challenge line over it (card.js `challengeLineHtml`, else it
  pushed the pick down at 1280); /library and the gallery's other copies
  left as they are. The log says `the gallery's pick <id> and its
  challenge line on 4 pages` (or `NO pick`). And in every copy of the
  gallery in every language, the Builds and Lists tabs are on the row as
  served where their shelves held somebody's work (`ROOMS`, `roomsShown`,
  pagefinish 2026-12-28; each asked once, `?op=builds&page=1` and
  `?op=collections&page=1`, kept by `--save`): web/gallery.js asks only for
  one still hidden (it came after the first frame and moved the tabs after
  it); the log says `the gallery's builds and collections on its row on N
  pages (builds: live, collections: live)` or `NO room of the gallery's
  shown`. `tests/test_gallery_shelf.py` runs it against a stand-in answer.
  Signed in, Following is on the row from the first frame (gallery.html,
  `:root[data-signed="in"]` until web/models.js sets `data-decided`; the
  list offers it to any sign-in, so `offers.following` starts true): put on
  as the list answered, it moved the tabs after it 98 px. In the browser the served card
  stays until `?op=shelves` answers, then is drawn again around the same
  `<img>` (no picture asked twice, no blank); another tab, a question in
  the address or shelves that could not be read take it away. An address
  that asks for another view (the keys models.js takes it away for: a sort
  but Top, a later page, q, kind, tag, a filter, following) never shows it at
  all, while a link's tracking (utm_*, ref, fbclid, gclid) shows it from the
  first frame: the gallery's one inline script
  (in its head, before the sheets; the copies have none) marks
  `html.asked` before the first frame and its style hides
  `#pick:has([data-served])`; the site's CSP allows that script by its
  sha256 alone (`tools/deploy.sh` `site_hashes`, read from the pages as
  served). Seen at first paint with every module refused:
  `bench/results/seo2-2026-12-10/firstpaint/` (fixed vs unfixed preview) and `firstpaint2/` (tracking vs view keys).
  `tests/test_gallery_shelf.py` (minitest): each language's card, its
  picture's copy and words, nothing to show (the page byte for byte),
  words typed to break it, and a whole `--offline` run on a copy of the
  pages. Its LCP and CLS against the tree before it, at 1280 and 390,
  light and dark: `bench/results/seo2-2026-12-10/feed/`.
- `feedsize check` (`tools/web/feedsize_check.mjs`, under heavy; preview
  check `[feedsize]` with `--url`): the home over the design stand-in with
  every kind of post (worlds full: long titles and names, German words,
  four entries, four builders, two shows building now; live1 and live5 the
  same with one and five; sparse: one-word titles, nothing in them; kept:
  web/_home.json written in as the deploy writes it; `--from=` the public
  site's answers, read once) at 390, 768
  (both touch), 1280, 1440 and 1680, in en/de/fr/es, light and dark, signed
  out and in: every post's box, picture area, head, title's top and
  controls' end against the build cards', a control cut by its card, a row
  short of the columns anywhere but the stream's end, the shows building now
  not leading the stream, Building now's own cards, on the first page (Show
  more still there) and after Show more. Ends "feedsize: 400 measured, 400
  first pages, N cards, 0 FAIL"; `--out=DIR` keeps
  world-lang-theme-who-width.png of the feed (about 16 minutes under heavy).
  On pre261 before samecards (beeb7d7e9) all 240 measurements failed, 4,972
  FAIL lines; after it (3efc0a5b9), 400 measured and 400 first pages,
  18,522 cards, 0 FAIL (bench/results/samecards-2026-12-25/after5.log).
- `homefeed check` (`tools/web/homefeed_check.mjs`): see `the home page's
  feed`. Signed out at 390 and 1280: the served HTML's posts and links, the
  first post within 600 px on a phone, a build's parts, Like / Add a
  comment / Follow each opening the sign-in over the page (the typed words
  kept, the page where it was: Follow is pressed in the card's More once
  its menu has risen in, each press a finger's or pointer's where it is
  drawn, as Playwright's click scrolls a target it finds moving), 3D by the button and by a resting
  pointer, nothing of the studio asked before Try it here and the frame
  after (`--try-start`: the frame's app on the engine without threads, its
  boot done; a deployment with this deploy.sh only). `--signed-in`
  (throwaways Ann, Bea, Cy at resend.dev, deleted after; never
  brickworks.diy): Ann's model in Bea's For you, the tabs and their
  arrows, a like counted and taken back, a comment in place and on the
  model, a follow and Ann's model in Following, New with Ann's first, and
  a visitor signing in from a like in the dialog, the like made, the page
  where it was. Ends "homefeed: all ok".
- `sharelink probe` (`src/dev/sharelink_probe.gd`, headless): `/app?share`
  (`main.gd` `_share_asked`, `_maybe_share`) opens the share panel for the
  model on the baseplate once the account lets them in, keeps the ask
  while signed out, spends it once and never toggles the panel shut.
- `achievements on a profile` (`api/people.js` `achievementsOf`, `levelsOf`,
  `web/card.js` `awardsHtml`, `TRACKS`, `levelName`, `levelAwards`,
  `supabase/achievements.sql`, docs/SOCIAL.md U13 and section 7): `won`
  (each challenge won, `a.pill.new` to the model, `data-won`) first, then
  the level on each track of `achievement_levels` (designer: models listed
  1 3 10 25 50 100; built: builds finished 1 10 50 100 500 1000; builder:
  photos of real builds 1 5 10 25 50; remixed 1 5 25 100; tested 1 5 10 25;
  challenger: challenges entered 1 3 6 12), the highest first, each
  `li[data-award=<track>][data-level]` "Designer · 3 models" / "Built ·
  once" / "Builder · first build", "Level 2 of 6: 4 models listed in the
  gallery" as its title. Before the file (the rpc 404s, `levels` null): the
  marks of before, `ten`, `tested`, `listed`, `built`. `ul.pills.awards`
  after `.numbers` in the head's `.who` on `/u/<handle>` and `/profile`
  (`#awards-shown`; one line under 700 px, the rest behind "+N", `web/card.js`
  `fitAwards`); GET `?op=profile` says `achievements: [{id, name,
  said, model?, level?}]` and `levels: [{track, n, level, of, reached,
  next}]` (null before the file). None for a profile under 13 or taken out
  (404); `/profile` of an account under 13 asks for no public page.
- `achievements with levels` (`supabase/achievements.sql`, **not applied
  to the live project** until the lead applies it; after `replies.sql`,
  whose `notification_rows` it replaces, guarded in `supabase/later.tsv`):
  `achievement_marks` (account, track, level, at, read_at; cascading) holds
  each level once reached, for its notification; a level is kept when a
  number drops. `achievement_ladders()`, `achievement_numbers(account,
  tests)` (designer_page's rules: listed, published, not taken out,
  credited; test models only with tests; none for an account taken out or
  under 13), `achievement_levels(account, tests)`, `achievement_mark(viewer)`
  (writes what is newly reached, a test account counting its test models),
  `achievement_read(viewer)`; the service role alone. Dry run:
  `PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs
  supabase/achievements.sql --dry --try=tools/achievements_try.sql
  --table=achievement_marks`.
- `challenge notices` (`supabase/challenge_notices.sql`, **not applied to
  the live project** until the lead applies it; after `achievements.sql`,
  whose `notification_rows` it replaces, guarded in `supabase/later.tsv`):
  `notification_rows` adds `challenge_open` (at the first day's start, or
  when it was told if later) and `challenge_closing` (the start of its last
  two days; not for an entrant, nor a challenge of two days or fewer), each
  for an account that may enter (`trust_may_go_public`, not taken out), made
  before then, a test account only of test challenges, never once it was
  ended; and `challenge_won` at `settled_at` for a voter who entered nothing
  (`picked` when a model they voted for won); `[model]` null, each `[read]`
  from `challenge_reads` (account, challenge, at; cascading from both).
  `challenge_read(viewer, challenge)` ({read}, or refused `sign_in` /
  `nobody`); the service role alone. Dry run (with achievements.sql while it
  is not applied): `PG_MODULE=<pg>/lib/index.js node --env-file=.env
  tools/apply_sql.mjs supabase/achievements.sql
  --again=supabase/challenge_notices.sql --dry
  --try=tools/challenge_notices_try.sql --table=challenge_reads`. On a
  deployment, the challenges browser flow's Ed (voted, entered nothing) has
  who won in his Notifications once the file is applied.
- `what a model is based on` (`api/_bases.js`, `supabase/model_bases.sql`,
  **not applied to the live project** until the lead applies it): up to
  three per model, each `alternate` (built from a set's parts; a set only),
  `changed` or `inspired`, a set by its number (checked against the
  catalogue, linked to `/library/set/N`) or a work elsewhere by its https
  address, title, author and licence (`rel="nofollow ugc noopener"`).
  `GET /api/share?op=bases&id=X` `{bases, mine, ready}` (`ready` false
  before the file), `POST ?op=bases {model, bases}` the whole list (403 not
  its designer, 400 in words for a wrong one, 503 before the file), `GET
  ?op=set_based&set=N` the gallery's cards based on a set. A model's page
  (`web/card.js` `basedHtml`, `ul#based-on` under the remix line), its
  JSON-LD `isBasedOn` and its JSON `based_on` say them; `web/model-page.js`
  `basesOwn` gives its designer Say what it is based on / Change what it is
  based on (`p#bases-own`) and the dialog (`dialog.bases-dialog`), `<html
  data-bases>` the count, `not-open` before the file. Its box "A set, or a
  link" (`input[name=what]`, a combobox, `web/model-page.js` `pickSet`)
  offers as a set's name or number is typed the sets it may be
  (`ul.pick-list.set-pick`, a listbox, each `li[data-set]` its picture
  (`api/_sets.js` `pictureOf`: its own, else its flat lay; the ground until
  it comes, rows that never overlap),
  number and name, year, parts and theme; arrows, Enter or a click puts the
  number in and `p.set-chosen` says "7140-1 X-wing Fighter, 1999"; Escape
  closes the list alone), from `GET /api/share?op=set_find&q=WORDS`
  (`api/_bases.js` `setsFound`: the library's search, a set of the whole
  name typed first, at most 8, `{set, name, year, parts, theme, picture}`,
  CDN an hour; the stand-in answers it with the real handler). `model_bases_put` (its
  designer, 13 or over, not taken out; a broken base takes the list back,
  22023), `model_bases_of`, `set_based`; the service role alone. Dry run:
  `PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs
  supabase/model_bases.sql --dry --try=tools/model_bases_try.sql
  --table=model_bases`. `tests/test_model_bases.py`.
- `based on browser flow` (`tools/web/based_on_flow.mjs`, preview check
  `based_on`): with no `--url` the stand-in keeps a list as the table does
  (Sam's tram, Robin's watchtower for somebody else's) and the whole flow
  runs: the dialog's refusals, two said, the page as sent, its data and
  JSON, the set's page at 390 px dark, taken away; then "X-wing Fighter"
  typed offers 7140-1, Down to it and Enter picks it, saved as "An
  alternate build of set 7140-1 X-wing Fighter"; at 390 dark the list
  offers it, nothing sideways, Escape closes the list then the dialog
  (pictures `5_found_by_name_1280.png`, `7_found_390_dark.png`). With `--url`, throwaway
  Ivy and Jon; before the file it proves nothing is offered and a list is
  refused in words, and passes.
- `what a remix changed` (`api/_remix_changes.js`, `supabase/remix_changes.sql`,
  **not applied to the live project** until the lead applies it; then
  `tools/web/remix_backfill.mjs` once): a remix counted against the version
  of its original it was copied from (`share_versions.remixed_from_version`,
  else the newest when it was first shared, `inferred`) by the app's
  Compare's rules (`src/parts/model_diff.gd`: same part and colour under
  0.5 LDU and the same turn unchanged, in place another colour recoloured,
  anywhere moved, nearest first; the rest added or taken away), each file
  read as `ModelDiff.parts_of_text` reads it (`api/_parts.js`
  `comparedParts`: Studio's `bl_` names, a retired number as the part it
  became by its stub, a one-colour part by `part_current.json`, which
  `src/dev/write_part_names.gd` writes at export and `tools/package_api.sh`
  puts beside the share function). Counted once, by `api/_remix.js`
  `countRemix`, begun only once the publish's answer is written
  (`afterAnswer`), and kept in `remix_changes` (one row a remix: the four
  counts, turned, both sides' parts, `shown`: the changed parts as runs of
  their packing's indexes and the taken away packed as a ghost scene).
  `remix_tree(model_id)` `{changes, up, down}` for the Remixes tab
  (`remix_counts`), the service role alone. Proof: `python3
  tools/minitest.py tests/test_remix_changes.py` (the 12 pairs of
  `tests/fixtures/remix_pairs` against `expected.json`, which PROBE
  `compare_probe` holds the app's Compare to, text to text and opened in
  the app: "12 of 12 pairs"; a publish through the real handler,
  `tests/fixtures/remix_pairs/publish.mjs`, kept right and after its
  answer). Its time: `node tests/fixtures/remix_pairs/publish.mjs
  --parts=1000 --n=40 --lat=40` against `--plain` (answered p95, and the
  count's own `counted_p95`). Dry run: `PG_MODULE=<pg>/lib/index.js node
  --env-file=.env tools/apply_sql.mjs supabase/remix_changes.sql --dry
  --try=tools/remix_changes_try.sql --table=remix_changes`.
- `what a remix changed and the remix tree` (`api/_remix.js`,
  `tools/viewer/inline.js`, `web/model-page.js`, `web/start3d.js`): under a
  remix's credit `p.remix-changes` "What it changed from version N: ..."
  ("What it changed: ..." where the credit names that version), and `See
  what changed in 3D` (`button.what-changed`) where its row has a ghost
  scene; the picture's `data-changes` is `/m/<id>/changes.json?n=N`
  (`changesAnswer`: 404 for no row, another original or a stale count).
  The 3D view's bar has `What changed` (`[data-act=changes]`,
  `aria-pressed`), off by default, fetched once: the changed parts in their
  colours, the rest faded, the taken away as red ghosts, the legend
  `.view3d-legend`; `window.brickworks3d.changes()` reads back what is
  drawn (`View.drawnChanges`: each part's colour on every surface). The
  Remixes tab's `ol.remix-tree` both ways: up to the first, the page's own
  `div.node-card.self`, three levels down, each card's "A remix of X by Y,
  itself a remix of Z: ..."; before the file the tab is as it was.
- `remix browser flow` (`tools/web/remix_flow.mjs`): on the stand-in, the
  four cottages of `tools/web/remix_world.mjs` counted by `countRemix`; at
  390 and 1280 the credit as before, the line under it, View in 3D with
  What changed off, on (the lit parts the remix's changed lines, by their
  place, the ghost the one taken away), off and on, See what changed in 3D
  opening with it on, the tree both ways from each end, the original's
  Remixes count and the watchtower's as they were. Pictures `line_*.png`,
  `tree_*.png`.
- `remix backfill` (`tools/web/remix_backfill.mjs`): every remix shared
  before the file, counted by the same `countRemix`; `--dry` writes
  nothing; `--current=` a build's `part_names/part_current.json`
  (required).
- `a page's LCP in two checkouts` (`tools/web/page_lcp_pairs.mjs`): the
  stand-in's pages in a base tree (`git archive` of the branch into a
  folder with `assets/generated` linked) and this checkout, a browser each,
  at the same moments, 8 rounds; worse only past the wider spread and 2%.
- `comments pinned to parts` (`supabase/comment_pins.sql`, **not applied to
  the live project** until the lead applies it, after replies.sql;
  `api/_comments.js` `addPin` / `resolvePin` / `pinnedAmong` / `pinFrom`,
  `web/card.js` `pinPlace` / `pinOf` / `pinSaid`, `api/_parts.js` `placesOf`):
  a pin is a comment with every rule of one, and `model_comments.pin` (its
  part as the version's own file had it: `{part, colour, at, turn, section,
  line, near, full, with}`, `pin_shaped` checks it) and `resolved_at`.
  `POST /api/people?op=pin {model, version, step?, body, part: {part, colour,
  at, turn}}` reads that version's file from storage (`<id>.mpd` or
  `<id>.v<n>.mpd`), finds the part of that colour within 2 LDU (409 `no_part`
  else), and calls `add_pin`; `op=pin_resolve {id, resolved}` the model's
  owner only (`resolve_pin`, `may_act` `pin_resolve` 60 an hour). The list
  says `pins: true` once the file is applied, and each comment `pin` and
  `resolved`. Which part of another version a pin is on: `pinPlace` (the
  same part within 2 LDU; else, nothing new where it stood and its
  neighbours of its kind unmoved, the one part of its kind within 20 LDU,
  "moved since"; else none, "on version N"), the app's port
  `src/net/pin_place.gd`. Notifications, a push and the day's email say "on
  a part" (`comment_pins_of`). `tests/test_partpins.py` (the rule on
  `tests/fixtures/pins/pairs.json`, 20 pairs each of move, recolour, remove,
  add beside and swap, `node tools/pin_pairs.mjs --check`).
- `comment on a part in 3D` (`tools/viewer/inline.js`, `view.js`,
  `web/start3d.js`, `web/model-page.js`): with `pins: true`, a right click, a
  long press (500 ms) or Shift+F10 / the ContextMenu key (the part in the
  middle) in the page's 3D view offers **Comment on this part**; the
  composer then says "On the 2 × 4 brick" with **Cancel**, and posts
  `op=pin`. Pins show as numbered dots (`button`s, "Pin N"), numbered oldest
  first over all of the answer's pins, resolved ones folded under **Resolved
  (N)** with no dot; a comment's line ("on the 2 × 4 brick, step 12", "(moved
  since)", or "on version N") turns the view to its part.
  `window.brickworks3d.pins` `{dots, menu, lastPicked, placed, lit,
  turnedTo}`, `window.brickworks3d.pickAt(x, y)`. The app's viewer does the
  same (`src/ui/part_pins.gd`, `src/ui/step_comments.gd`).
- `ask the builders in talk` (`supabase/talk_asks.sql`, `api/_asks.js`):
  dry run `node tools/apply_sql.mjs supabase/talk_asks.sql --dry
  --try=tools/talk_asks_try.sql --table=talk_threads` (anon and signed-in
  keys refused, an ask in Help with its step and two parts, a part with no
  place, another's model, under 13, Eve of the people's pool, a blocked
  answerer, a hidden answer and a blocked one gone from `talk_asks_on`, the
  model removed). `/m/<id>/scene.json?step=N` is the parts built by page N
  (`api/_parts.js stepParts`, `at_step: {asked, drawn}`), drawn false and
  the whole model when the carried steps are not this file's.
- `ask the builders from the studio` (`api/_asks.js`, `web/talk.js`,
  `src/ui/share_panel.gd`, `src/ui/part_pins.gd`): Share, Ask the builders,
  Ask in Talk posts `op=talk_ask` (publishing first if the model changed);
  the thread shows `.talk-ask` with the 3D at the step, the asked parts
  lit (`brickworks3d.pins.asked`), **Answer on this part** in the 3D's menu
  (`[data-on-part]` over the reply box, `op=talk_reply {part}`), each answer's
  `.talk-on-part` line; the studio asks `op=talk_asks&model=X` every 20 s
  while the model has asks and lights each new answer's part. Its 3D's
  first view (`start3d margin: 0.08`, `view.js fitting` in the clear part
  of the room `inline.js over` says its tools, Open in the app, its hint
  (shown only where it costs the model none of its size, `optional`)
  and What changed's line leave, as every page's 3D view is framed,
  pillroom) holds the whole step about 8% clear of each edge and
  clear of all of them: the flow projects all 32 corners (within 0.85 of the
  frame's half, at the stage's own aspect) and hits each with
  `elementFromPoint` (the 3D itself, no button or hint over it); the frame
  is square under 600 px and 16:10 from 900, as a model's page; the ask
  and the posts share one column on the header's edges. Its poster and the
  thread's link preview are the model's own picture (`askPicture`, the
  asked version's), a model with none a plain frame (and its embed's,
  `embedCard`): never `/share.png`, which had stood in as an advert; the
  flow publishes `tests/fixtures/talk/ask_windmill.png` and compares bytes.
  `tools/web/askhelp_flow.mjs` on a relay holding Talk (`--hold=talk`,
  `--keep` leaves its thread for a look on 127.0.0.1);
  `src/dev/askhelp_probe.gd` at 1280x800 and 390x844 (`--pictures=DIR`).
- `ask a set's builders` (`supabase/set_asks.sql`): `node tools/apply_sql.mjs
  supabase/set_asks.sql --dry --try=tools/set_asks_try.sql
  --table=talk_threads` (after talk_asks.sql): Ann asks about step 3 of a
  set two adults published versions of, an under-13's unlisted one, Eve of
  the people's pool: `heard` is the two adults only; the refusals
  (under_13, sign_in, set, no_version, step); `answered` false after the
  asker's own reply, true after a builder's pinned one; a block takes the
  thread off the blocker's list and notices; a studio ask as before; the
  drawn version deleted keeps the library. The thread's columns
  (`ask_set`, `ask_library`, `ask_drawn`) are all or none, and a set's ask
  has no model and no parts (`talk_threads_set_ask_shape`).
- `ask the builders on a set's page` (`web/set-page.js`, `api/_sets.js
  asksHtml`, `api/_talk.js talkSetAsk/talkSetAsks`, `api/_asks.js
  setDrawing/setAskHtml`): the set's page's Ask the builders tab reads
  `op=talk_set_asks` (`<html data-asks>` the count, `closed` before
  set_asks.sql, `broken`); the step picker lists the newest unchanged
  version's steps (`drawn`), `?step=N` picks one, and the box draws it
  with `start3d` from the scene the thread will use; Ask posts
  `op=talk_set_ask` (sign-in, then nameFirst) and goes to the thread.
  `tools/web/hubask_flow.mjs` on a relay holding Talk publishes two
  versions of 346-2 with throwaway accounts (unpublished and deleted at
  the end) and checks the refusals, the box's and the thread's 3D at
  step 3 (parts = `scene.json?step=3`'s count), both publishers' notices
  and nobody else's, an answer on a part, and the list's order and
  Answered; pictures at 1280 and 390 (`hub_ask_`, `thread_3d_`,
  `notice_`, `answered_`, `hub_answered_`).
- `comments on parts in the studio` (`src/ui/part_pins_panel.gd`,
  `src/ui/part_pins.gd`, `main._look_for_pins`): opening a model you
  published (any version) shows "N comments on parts of this model" with the
  other notices, under the studio's frame a line of the bell's list with
  **Show** (`RestoreNotice.tell` posts every button of its row, reds15: the
  strip's Show was the only way in, and the strip stays down); **Show** opens
  the panel in the tool column, its words wrapped to the column so each
  Resolve stays inside the window; each pin lights and frames its
  part, **Resolve** / **Open it again** (`op=pin_resolve`), counted as the
  studio run `pin_resolved` (`window.brickworksPins`, `web/tally.js`).
- `partpins probe` (`src/dev/partpins_probe.gd -- --pictures=DIR`): the
  viewer's menu and pins on a part, the studio's list framing each part, and
  `pin_place.gd` against every case of `tests/fixtures/pins/pairs.json`.
- `partpins browser flow` (`tools/web/partpins_flow.mjs`, against a local
  relay with `--hold=pins`, `tools/web/pins_stand_in.mjs`): the pick bar (5
  models, 20 clicks at 1280 and 20 long presses at 390, each read back by
  `pickAt`), pins on the page, a new version (moved, recoloured), Resolve
  seen on the site within 60 s, and a blocked person's pins gone.
- `pin version pairs` (`tools/pin_pairs.mjs`): writes
  `tests/fixtures/pins/pairs.json` from five example models.
- `alternate builds counted` (altbuilds, `api/_alts.js`,
  `supabase/alt_builds.sql`, **not applied to the live project** until the
  lead applies it): at publish, after the answer (`api/_after.js`), a
  model's needs (`model_needs`, keyed as `api/_owned.js` counts a pool:
  mould letter off, colour by shop code, stickers and made parts out) are
  counted against every set's lots (`api/_alt_index.bin`, packed by
  `alternate builds index` at deploy, ~9 MB, read in ~40 ms once an
  instance): the set holding most (`best`, kept at 80% or more), every part
  from one set (`whole`), else the fewest sets up to five holding all
  (`group`, 60,000 tries at most, `cut` when it stopped), the designer's own
  `alternate`/`changed`/`inspired` set (`declared`) and, for a library
  model, the Library's word (`library` another model of its set, `own` the
  set's own model: listed nowhere). Kept by `alt_keep` in `model_alts` /
  `model_alt_sets`; `alt_of`, `alt_needs_of`, `alt_uncounted(rule)`,
  `set_built(set, tests)` (the set page's cards, `{based, alt: {role, have,
  pieces, with}}`), `gallery_models` with `alt` and `one_set`; the service
  role alone. A model's page says it in its lineage, under its picture
  and on a phone after the column, with what it is based on (`web/card.js`
  `altHtml`, `p#alt-build[data-alt]`; in the column a house built from
  four sets took three lines and pushed a phone's action bar off the first
  screen, rel-m325): "An alternate build of 31009 Small
  Cottage: every part from the set", "of 42115 and 42054", "97% from
  31009", each set a link to `/library/set/N`; said only from 30 pieces
  and a quarter of the set's (the group's) pieces (`altWorthSaying`,
  `LEAST_PIECES`, `LEAST_OF_SET`; siteB: an 8-brick house was "an alternate
  build of 8-2", and all 99 such lines on 12-16 were that small); by finger each such link,
  and each in `ul.based-on`, has a 44-point box in its line's height,
  phonewalk2: "92% from 5140 Bricks, Red" was 23 points tall, too short a
  line for the touch audit to read it as words in a sentence); its designer's `?op=bases`
  answer carries `short` for an alternate set, drawn "(uses 6 parts not in
  the set)" (`span.alt-short`) on their page alone. The set's page:
  `section#built-from` "Built from this set" (`web/set-page.js`, before
  More <theme>), each card's `small.alt-said`; none yet, `div.built-empty`
  and **Build something from it** (`a[data-build-from]`, `/app?new=1&parts=N`).
  `GET /api/share?op=list&alt=31009-1` and `&from_one_set=1` (`api/_directory.js`;
  503 in words before the file). Proof: `tests/test_alts.py`;
  `node tools/web/altbuilds_probe.mjs DIR --library=<library build>/library/index.json`
  (20 pairs, 50 called alternates, the Library's 252 other models of a set
  found, the count's time); `tools/probe.sh altbuilds_probe
  --pairs=DIR/pairs.json` (the app's Collection check, part for part);
  `python3 tools/altbuilds_check.py DIR/precision.json` (a reader of its
  own); the dry run `PG_MODULE=<pg>/lib/index.js node --env-file=.env
  tools/apply_sql.mjs supabase/alt_builds.sql --dry
  --try=tools/alt_builds_try.sql --table=model_alt_sets`, then `node
  --env-file=.env tools/web/alt_sql_compare.mjs <its log>` (the gallery's
  lists as live, card for card); once applied, `alternate builds backfill`
  (`tools/web/alt_backfill.mjs`, `--dry` first). The pages in the docs
  pictures `model-alt-build`, `set-built-from`, `set-built-empty`, and
  `altbuilds set page paint` (`tools/web/altbuilds_lcp.mjs`, two relays at
  the same moment) for the set page's LCP.
- `mentions in comments` (`supabase/comment_mentions.sql`, **not applied to
  the live project** until the lead applies it, after
  challenge_notices.sql; `api/_comments.js` `mention` / `withMentions`,
  `web/card.js` `mentionsIn` / `mentionPieces`): an `@handle` in a comment
  or a reply (a handle as `people.sql` allows it, not inside a word, an
  address or a path) names a profile shown in public, 13 or over, not
  the writer; `comment_mention(account, comment_id, handles)` keeps at most
  three a comment however often it is edited (refused `no_comment` /
  `not_yours` / `under_13`; a writer taken out names nobody),
  `comment_mentions_of(ids)` what the page links, `comment_mentions` (comment,
  account, at; cascading from both). A comment's JSON carries `mentions`
  `[{handle, name}]`; the page draws them as `a.mention` links to `/u/handle`
  and every other word as text. `notification_rows` adds `mention` for the
  one named, as a reply is hidden, never for the model's designer (told of
  the comment) nor in a conversation they are in (told of the reply);
  `api/_notifications.js` says "mentioned you in a comment / a reply", linked
  to `#comment-N`. `web/model-page.js` `pickMentions`: `@` in the comment
  box or a reply box opens `ul.pick-list.mention-pick` (a listbox the box controls,
  the box still a textbox, its marked option the `aria-activedescendant`, a
  `role=status` saying how many: the designer, the commenters, those they
  named, then anybody whose profile may be named from `GET
  /api/people?op=people_find&q=P` (`api/people.js` `peopleFound` /
  `peopleRanked`: a handle typed whole, one it starts, a name, a word of a
  name; at most 6; signed in only (401), each look counted by `may_act`
  `people_find` (600 an hour, 3,000 a day), `q` lower-cased and cut to 23
  characters, under 2 answered [] uncounted; the handles it starts asked
  first (8), the names beside them (40), so a handle typed whole is never
  crowded out; only a profile `shownPublicly`, `trust_may_go_public` and,
  unless `tests=1`, not `trust_is_test_account` (`api/_trust.js`
  `mayBeNamed`, as `comment_mentions.sql` names nobody else); `private,
  no-store`; the stand-in's mirrors it), asked 150 ms after typing pauses
  from 2 characters (`tests=1` passed on when the page has it); arrows,
  Enter or Tab, Escape closes it alone). Before the file a comment names nobody and posts as
  ever. Dry run: `PG_MODULE=<pg>/lib/index.js node --env-file=.env
  tools/apply_sql.mjs supabase/achievements.sql
  --again=supabase/challenge_notices.sql,supabase/comment_mentions.sql --dry
  --try=tools/comment_mentions_try.sql --table=comment_mentions`.
  `tests/test_comment_mentions.py`.
- `mentions browser flow` (`tools/web/mentions_flow.mjs`, preview check
  `mentions`): with no `--url` the stand-in's Sam on the watchtower: a
  comment's link, the picker on a reply (the designer first, narrowed by
  typing, Escape, Enter), the reply's answer naming her, "@mi" in a new
  comment offering Mika (nowhere on the page) and Enter putting him in, a
  mention in Notifications at 390 px dark. Escape on an open picker closes
  it alone, the reply box and the page's box staying with what was typed;
  with none open, Escape takes the reply box away as its Cancel does (the
  composer, `web/composer.js`, hears its keys on its form, after the field's
  own: wired on the field too, it closed the reply box under the picker,
  backpolish). The admin's find and announcement pickers keep the words on
  that Escape too, and an open menu (`web/kit.js`) or the model page's
  panel never takes an Escape a list took. With `--url`, throwaway Pia, Max
  and Lia (`?op=people_find` refused signed out, no `bwm-` test account
  offered without `tests=1`, one letter finds nobody, with `tests=1` finds
  Max by his handle):
  Lia names Max with the picker and a handle nobody has; Max is told (390
  dark), Pia hears a comment and no mention, Lia's reply in their thread
  tells Max once, as a reply. Before the file it proves the comment posts
  with nobody named, and passes.
- `blocking a person` and `block a person` (`supabase/block.sql`, applied live 2026-11-19;
  `api/_blocks.js`, `web/block.js`; docs/SOCIAL.md section 9): Block in a
  profile's More menu (`button[data-block]`, drawn by `web/follow.js`
  from `?op=follows`' `you_block`; Unblock where blocked) and beside a
  comment (`button[data-block-comment]`, `web/model-page.js`), each asked
  first in one line (`blockAsked`); `POST /api/people?op=block {handle,
  on}` and `GET ?op=blocks`; Settings › Blocked people (`#blocked-part`,
  `web/settings.js` `blocked()`), Unblock each. Leaves out the blocked
  person's models from the signed-in gallery and shelves (`api/share.js`
  `withoutTheirBlocked`), feed rows (`api/_follows.js` `feed`), comments
  and their replies on the blocker's models for everyone but their writer
  (`api/_comments.js` `listComments`, `block_hidden`), notifications (by
  them or about their models) and the avatar's count, counted again
  without them (`api/_notifications.js`, `block_counts`,
  `block_row_barred`), the daily mail (`digestShown`), Latest on
  Brickworks as the feed page's rail and First steps ask it signed in
  (`?op=latest&mine=1` with the session, private, no-store; signed out
  everybody's URL, kept by the CDN), the connector's
  gallery search and a model's comments and photos and the app's Library ›
  Community (`src/net/gallery_tool.gd`, `src/ui/library_dialog.gd`: the
  session and mine=1 once signed in; `src/dev/gallery_tool_probe.gd`), More
  like both ways (`api/_alike.js`) and the blocker's @ picker (`peopleFind`;
  the blocked still find the blocker, and are never told); off the
  blocker's model pages for everybody, with their counts: the blocked
  person's remixes, public collections and models beside it
  (`api/share.js` `leaveOffBlocked`); refuses follows, collection follows,
  comments, replies, build photos, likes, new remix links (409, the
  publish's way), collection adds and mentions across it (`refuseFor`, and
  triggers on each table; a remix link a model had stays; a list filled
  many at once leaves the model out), the blocker told why, the blocked
  "You can’t …" only; /admin › People's panel says "Blocked by N"
  (`block_count_against`), the export never who. SQL proof:
  `PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node tools/apply_sql.mjs
  supabase/block.sql --dry --try=tools/block_try.sql --table=blocks`.
  `tests/test_blocks.py`.
- `block browser flow` (`tools/web/block_flow.mjs`, preview check
  `block`): throwaway Ada, Bob and Cy against a preview or a relay on the
  live project (`relay_server.mjs 10981 --static=web`): Ada blocks Bob
  from his profile at 390 x 844, then every rule by the API (gallery
  search, feed, the tower's comments as each of them and a visitor,
  notifications and the count, Bob's answers and pages unchanged, his
  neutral refusals of a like, a collection and a new remix (his remix
  from before republished), Ada told plainly, the @ lists, Latest for Ada
  and for Cy, the feed page asking it as Ada (no-store) and signed out
  (kept), Bob's remix and public collection on the tower's page
  before, left off for everybody once blocked and back after Unblock,
  the edges, the table and functions refused to the
  publishable key and to Bob's and Cy's tokens), Settings › Blocked
  people at 390 x 844 and Unblock (follows not back), and a comment's
  row. Passes when it ends "block: hidden from the one who blocked, never
  told, refused neutrally, undone in Settings".
- `talk threads and posts`, `the talk forum` and `a thread in talk`
  (`supabase/talk.sql`, not applied yet; `api/_talk.js` through
  `api/people.js` `?op=talk_*`; `web/talk.js`, `web/talk.css`; docs/SOCIAL.md
  section 10; docs-site/talk.md): /talk (Latest and the boards Show and
  tell, Help, Ideas, Challenges, News as `nav.talk-boards`; `#talk-list
  .talk-row`; the aside `.talk-aside`, what is said under the models;
  `?q=` search; `/talk/b/<board>`), `/talk/new` (`form[data-start-form]`,
  `?model=ID` a Show and tell thread about your own model), a thread at
  `/talk/t/<n>/<slug>` (server-drawn whole, JSON-LD
  DiscussionForumPosting, `#talk-posts li.comment.talk-post`, a pasted
  model, step, set or challenge link as `.talk-embed`, `@handle` as
  `a.mention`; signed in, drawn again from `?op=talk_thread&html=1` with
  Reply, Edit, Remove, Report (`openReport({post})`), Block, Follow and the
  reply box with one photo), `/talk.rss` and `/talk/b/<board>.rss`, the
  copies under `/de|fr|es/talk`. The house's first threads and each open
  challenge's thread are written by `houseWrites` (`talk_ensure`,
  `talk_seed`; the real pool only on production). Notifications
  `talk_reply` and `talk_mention` (`api/_notifications.js`), each pushed
  where push_2.sql is applied (talk.sql replaces `push_collect` inside a
  guard; `api/_push.js` KINDS, one push a thread, tag `talk-<n>`). A model's page
  links its thread or offers its builder one (`#talk-about`,
  `?op=talk_model`). Deleting an account deletes its Talk photos
  (`api/_erase.js`, `talk_photos_of`). Since sitepolish (2026-11-23): a
  row is the title, two lines of what was said, then its foot (avatar, who
  started it, when, the replies once there is one, the board's pill); a
  thread's page has the boards beside it (`.talk-thread-layout`,
  `boardsListHtml`), its Follow is `button[data-talk-follow]` (the header's
  `follow.js` owns `button[data-follow]` and is on every Talk page now, so
  the header's account shows signed in), and Talk is the header's current
  link. Since sitebold (2026-11-23): a row leads with the picture of the
  model it is about (`a.talk-row-pic`), or its challenge's
  (`challengeCards` in api/_challenges.js: the open one's cover, winner,
  shortlist or newest entry; one that ran by its winner), else a
  challenge's month (`.talk-tile.talk-month.open|soon|ran`: year band,
  month), else its board's icon on the board's colour (`.talk-tile.b-<board>`, `BOARD_ICONS`), and ends in
  `.talk-row-end`: the starter's and the last replier's avatars
  (`.talk-faces`), then the replies and when the last came, or "Be the
  first to reply"; the boards are a row of tiles (`a.talk-board-tile`, an
  icon, the name, the count), and On the models is a grid of pictures
  (`.talk-talking`). SQL proof: `PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js
  node --env-file=.env tools/apply_sql.mjs supabase/talk.sql --dry
  --try=tools/talk_try.sql --table=talk_threads` (grants, row security,
  anon, another account and a banned one refused; the log is
  bench/results/talk-2026-11-22/talk_dry.log).
- `the latest in talk on the home page` (`web/home-feed.js`
  `talkPostHtml`, `api/_talk.js` `talkLatest` with `&reply=1`,
  `lastReply`): since homefeed (2026-11-23) Talk's newest threads are
  posts of the home's feed, each its board, title, first words and latest
  reply once it has one (feedcards: a thread with no reply yet says nothing
  of it, its room hidden), Reply to `#reply`; `&talking=N` gives the
  newest comment under each model for the build posts. None where talk.sql
  is not applied (`ready: false`), never an empty post
  (`tools/web/landing_check.mjs` talk: a reply line where the tally's
  `data-replies` is over 0, no room shown where it is 0, title, link and
  Reply always; `tools/web/talk_flow.mjs` step 1). Its attack:
  bench/results/sheetswipe-2026-12-06/talk_attack_proxy.mjs rewrites Talk's
  threads through a proxy (3 replies, none said; empty rooms shown) and the
  check names both.
  The header (Gallery, Talk, Challenges, Docs), Menu and the footer's
  Community link `/talk` (`web/_shell.html`).
- `the host's desk` (`web/admin-firsts.js`, `api/_console_firsts.js`, `supabase/hostdesk.sql`
  admin_firsts and first_marks; hostdesk, COMMUNITY.txt item 2): /admin#people/firsts as
  MASTER_EMAIL, every newcomer's first comment, Talk post, published model, challenge entry and
  build photo of the last 60 days, oldest waiting first, each with its clock (green under a day,
  late after), See it in place, Mark answered (`POST /api/admin?op=first_mark`, audited) and
  Reply, the one composer posting `/api/people?op=reply`, `talk_reply` (answers the post unless
  it starts the thread) or `comment` (naming a photo's builder) from the owner's own session.
  Answered is read back from the site: the owner's reply where its maker hears of it, or the
  mark. The Overview's Needs you now line and the nav's People count; the sign-up and first-model
  mails open it (`api/_notify.js` sections). Before hostdesk.sql the tab says it is not open.
  The SQL is proven on the project rolled back: `apply_sql.mjs supabase/hostdesk.sql --dry
  --try=tools/hostdesk_try.sql` (Ada's three firsts and Bo's model waiting, oldest first; Oz's
  reply, post and comment answer them and Ada's notification_rows has each; the mark).
- `hostdesk browser flow` (`tools/web/hostdesk_flow.mjs`, preview check `[hostdesk]`): on the
  design stand-in, its owner the stand-in's Sam: the Overview's line, Firsts' three with their
  clocks, a reply under Priya's comment (and on her model's page), Mark answered and back, a
  reply in Mika's thread by Ctrl+Enter, the counts gone; then the week's pick (uxaudit13 #10:
  `api/_console.js pickDue`, the report's `week` from `api/admin.js weekEntries`): Needs you
  now's "The week's pick: 3" leads to `#challenges/pick`, whose form lists the quick build's
  entries (picture, maker); one press fills the link and moves to the note, and Pick it for a
  week posts op=pick; 1280 and 390, light and dark. Ends "hostdesk: all ok". A first model that
  is a village house says "First house" (`_console_firsts.js housesMarked`,
  `tests/test_pick_notes.py`).
- `the welcome note` (`api/_welcome.js`, `web/admin-switches.js` drawWelcome; COMMUNITY.txt item
  6): one plain mail from the owner the day after sign-up, sent once (welcome_notes, claimed
  first). BUILT OFF: /admin#switches, The welcome note, its words (at most 200 characters) and
  a preview; on only by the owner's press, and only with BETA_REPLY_TO set. The daily cron
  (`/api/plans/beta-daily`) reads one setting and sends nothing while it is off.
  `tests/test_welcome_note.py`.
- `the launch board` (`web/admin-launch.js`, `api/_console_launch.js`, `supabase/launch.sql`;
  launchboard, docs/ADMIN.md "Launch"): /admin opens on #launch as MASTER_EMAIL: "N of M done", the
  bar, Waiting on you / Not done, a note to the lead, and each area's steps with their status pill,
  why, next step, an owner's steps and values to paste (never a secret) and how it is known. A
  note, a choice and "I've done my part" each POST ?op=launch_note {item, note?, choice?}, kept in
  launch_notes and the audit (`launch_note`). Before launch.sql the board still draws what it
  reads elsewhere and says the notes are not kept yet. `tests/test_launch.py` (the SQL in a
  Postgres of its own under the API: the gate, refusals, a test's notes apart, grants);
  `node tools/apply_sql.mjs supabase/launch.sql --dry` on the project.
- `the launch list` (`api/_launch.js`): every step's words and how its status is worked out, in one
  list (ITEMS), pure (launchBoard); the console and the terminal draw the same board.
  `tests/test_launch.py` (OAuth keys by name, releases.json Linux alone and all three, signing names,
  choices, counts, the weekly build's line; launch day: the draft waits on the owner linked on
  GitHub's main, a yes counts after the draft's own time, "The site holds a launch day" from the
  lead's reading: you, the lead's or done by what is open and the owner's choice).
- `launch facts` (`tools/launch_facts.py`): `python3 tools/launch_facts.py --dry` says the box's
  facts (signing names in .env, never a value; the weekly build's status line; the newest build of
  each system; the cost guard's day; from docs/LAUNCH_DAY.md, launch.plan (Where, When, drafted)
  and launch.capacity (the Verdict line: first to break, at what number, open the lead's and
  yours); checks.nightly, the night's summary: each kind's counts and the names that ran and
  failed, apart from the not-runs, for the Operations item nightly_reds, the lead's while any is
  red or the night reached under half); without --dry writes them by launch_fact_put.
  A night still under way is never the night's result (searchreach): checks.nightly is the last
  night that ended, with `under_way` {tag, since, line} beside it, and the board says "The next is
  under way since 03:00Z" (a fact written before, holding a running night's counts, reads as under
  way too; one under way past 12 hours is the lead's).
  desktop.sh's nightly, nightly.sh's run and `release.py publish` run it at their end.
  `tests/test_launch.py` (the doc's summary at most 5 lines, every post with the disclaimer word
  for word, a draft of its own parsed, 12-23's night: 17 reds named and none of its 538 not-runs;
  both shapes of summary, under way and ended, and the real ones in bench/results/release-out).
- `launch status` (`tools/launch_status.py`): the board in the terminal for the lead, the owner's
  new notes first (`--since=2h`, else since its last run), then what waits on the owner and the
  lead's; `--all`, `--json`; `--facts-now` the box's facts as this tree's launch_facts.py reads
  them now, over those last written (nothing written). About 1.5 s.
- Search engines: verify brickworks.diy with Google and Bing (`search_verify`, area Web app, the
  owner's; searchreach): read by GOOGLE_SITE_VERIFICATION's and BING_SITE_VERIFICATION's names in
  Vercel's production variables, as the sign-in items are. Waiting on the owner to add the
  property and the value; once Google's is there, waiting on them to press Verify after the next
  release and submit https://brickworks.diy/sitemap.xml in both; done on "I've done my part".
  `tests/test_launch.py`; `python3 -B tools/launch_status.py --all` shows it under Web app.
- `launch browser flow` (`tools/web/launch_flow.mjs`, `tools/web/launch_stand_in.mjs`; local only):
  `relay_server.mjs 17870 --hold=launch --owner=delivered+bw-launch-owner@resend.dev` with .env
  sourced and PG_MODULE/PG_BIN set, then `heavy node tools/web/launch_flow.mjs
  --url=http://127.0.0.1:17870 --owner=delivered+bw-launch-owner@resend.dev --out=DIR`: the gate,
  launch_facts.py into the stand-in, the board at 1280 and 390, OAuth keys set and taken out by
  /__held/launch, a releases.json of Linux alone then all three, a note, a choice and "I've done my
  part" read back by launch_status.py. Ends "launch_flow: all ok".
- A quick build and a monthly challenge set for the week ahead (`quick_builds_ahead`, `challenge_ahead` in
  `api/_launch.js`, area Web app; challengecycle): each is the lead's while nothing is open or starts within 7 days,
  or while what is set runs out within 7 days, and done past that ("Quick builds are set through 21 February
  2027."), read from prompt_list and challenge_list by `_console_launch.js` and `launch_status.py` alike
  (`coveredThrough`, `tests/test_launch.py`).
- `the quick builds written ahead` (`api/_prompt_plan.js`, docs/CHALLENGES.md): fourteen weeks from Monday 28
  December 2026 to 4 April 2027 (Rooftop at midnight, Wheels, Pets, Breakfast, Lighthouse, Tiny town, Flowers for
  someone, Landing site; weeks0222's Treehouse, Little robot, Volcano, Bridge, Maze, Playground), each its own
  subject on a plate of 2×4 to 8×8 (every size between them used), what is on it already, its words in de, fr and es,
  and no date in a brief from 22 February; no house entries (none passed the showcase gate). `MONTHS` holds It moves,
  Tiny homes and Robots and mechs exactly as the owner set them. `api/_prompts.js` lays each template from it
  (`templateText`, `studsOf`, `laid` with `turned` in quarter turns, then `posed`: parts on a joint at an exact place);
  the hourly run publishes only the template for such a week. A week that runs beside a month (`beside`: Wheels and It
  moves, Treehouse and Tiny homes, Little robot and Robots and mechs; one week a month) and the month link each
  other under the brief (`#beside`, `web/challenge.js drawBeside`; `api/_prompts.js besideOfWeek`, `besideOfMonth`),
  in the page's language, while both are set as the plan says and neither has ended. `tests/test_challenge_plan.py`;
  `node tools/prompts_check.mjs OUT` draws each template (`OUT/<seed>-template.png`, opaque: lava's trans-orange shows
  solid) and holds each posed part where it is held: a socket on a ball (Joint-8 14418 on 14417), swung no further than
  joint8socket1.dat says the real socket goes (35° in its plate's plane, 5° out of it), a round tile's foot on a face
  stud facing it (98138 on 11211); `src/dev/week_joints_probe.gd` (headless) reads Little robot's template as a drag
  reads joints: each arm a body of its own on its shoulder's ball (one raised, one at its side), each eye on a stud of
  its head's face, nothing else on a joint, and an arm a stud off its ball on none.
- The owner's yes or no on a sentence for It moves (`it_moves_first_model`, `api/_prompt_plan.js PROPOSALS`, on the
  Launch board): waiting on the owner with the exact sentence and what it changes (only the brief's end); the lead's on
  Add, parked on Keep or once January ended, done once the brief holds it. Nothing writes to challenge 110 by itself.
- `plan the challenges` (`tools/challenges/plan_set.py`): `--dry-run` reads prompt_list, challenge_list and
  challenge_words and prints every row it would add (the exact prompt_set and challenge_words_set bodies) or why it
  holds one (a seed or a day taken, a month already set, with what differs and the proposal for it); it writes nothing, and its Database
  refuses a write in a dry run. Without it, the lead's: prompt_set, challenge_set, and challenge_words_set only on a
  row the run made. Never an update or a delete. Only `--dry-run` against the live project from a unit.
- `the challenge plan stand-in` (`tools/challenges/plan_stand_in.mjs`): a Supabase of this machine's own (PostgREST
  and Storage in memory, the challenge files' functions in JavaScript, the parts bucket from assets/generated/parts),
  with the relay over it under `env -i` so no live key is in reach: plan_set.py sets the weeks into it, `GET
  /api/share?op=prompts` with the cron's key publishes week 1's template (once; a second run is unchanged),
  `/challenge?id=` draws the week and January (each with its line naming the other), and launch_status.py's line goes.
  `--today=2026-12-28` pins its day, so a week is seen open (Start) before its Monday. bench/results/challengecycle-2026-12-25/.
- `a remix's thanks line` (`src/ui/share_panel.gd`, `api/_thanks.js`, `api/_remix.js`, `api/share.js` op=thanks,
  `api/_notifications.js`; COMMUNITY.txt item 7): a remix shared signed in makes its link in
  the press as ever, then shows the Thanks line beside it and Send thanks (no new version); a
  publish carries it too. Shown under the remix's credit (`p.remix-thanks`), on its node of the
  original's Remixes tree (`span.thanks`), and with the remix in the original's maker's
  Notifications. `tools/probe.sh thanks_probe` (windowed), `tests/test_remix_thanks.py` (both
  pages made by the real api/share.js on the stand-in, the notice, keepThanks).
- `talk in the owner's console` (`web/admin-talk.js`, `api/_console_talk.js`):
  /admin#talk as MASTER_EMAIL: Reported (Hide or Show, Remove, Let the
  reports go, Ban for a day, week, month or good), Threads (Pin, Lock,
  Hide, Move, Remove, a title search) and Banned (Unban); `POST
  /api/admin?op=talk_act`, each act in the audit log (`talk_act`).
- `talk browser flow` and `the talk stand-in` (`tools/web/talk_flow.mjs`,
  `tools/web/talk_stand_in.mjs`, `tests/fixtures/talk/world.mjs`): before
  talk.sql is applied, a relay holding it in a Postgres of this machine
  (`relay_server.mjs 11170 --hold=talk`, PG_MODULE and PG_BIN set, an env
  of only the project's URL and keys plus `MASTER_EMAIL` a throwaway at
  resend.dev, never the owner's), then the flow with the same env:
  boards signed out, Ann's model and her Show and tell thread with a step
  and @Bea, Bea told and answering, Ann told, search, RSS, Dee blocked
  (gone for Ann and a visitor, refused neutrally), Cy's report hidden from
  the console (a throwaway's) and kept in the audit, the challenge's
  thread, German, and a phone. On a preview (`preview_checks.sh talk`) once
  applied, the console's step is three reports instead. Passes when it
  ends "talk: all ok". Before talk.sql is applied it checks only the
  waiting page (/talk answers 503 "Talk is not open on Brickworks yet.",
  the homepage leaves #talk-latest out) and ends "talk: supabase/talk.sql
  is not applied here, so only its waiting page was checked". On the
  stand-in its step 8 (the real month's challenge thread) fails: only
  production writes the people's pool's house threads (houseWrites), as
  the nightly preview runs show too.
- `talk's pages unread and answers` (`supabase/talk2.sql`, the lead
  applies it; talk2, 2026-11-27): only adds (`tests/test_talk2.py`):
  `talk_threads.views`, `answer`, `answered_at`, two closed tables
  (`talk_views`, a viewer's hash a day; `talk_visits`), and
  `talk2_list` (a numbered page of 30, sorts latest, new, top with a
  period, unanswered, unread; a search's hit post), `talk2_page` (20 posts
  a page, a post's page found from it, the people, the answer, the first
  not read), `talk_visit`, `talk_read_to`, `talk_view`, `talk_answer`.
  Dry run: `tools/apply_sql.mjs supabase/talk2.sql --dry
  --try=tools/talk2_try.sql --table=talk_threads` ends "rolled back,
  nothing kept". Until it is applied the pages fall back to talk.sql's
  (one page of threads, a thread whole, no pager).
- `talk pages and sorts`, `talk unread for members` and `talk answered
  questions` (`api/_talk.js` listPageHtml, threadPageHtml; `web/talk.js`,
  `web/pager.js`, `web/talk.css`): every page drawn whole on the server
  with its canonical, prev and next and the page in the address; a sort,
  a period or a search is noindex. Signed in, web/talk.js redraws the list
  as the reader sees it (unread dots, n new, the Unread pill's count) and
  a thread's Not read yet line and banner; Quote, Copy link, Mark as the
  answer (the asker's, Help only; anybody else 403), views counted once a
  person a day and never for a bot. Since sitewalk4 (2026-11-30): in a
  list of every board and no search, the challenges to come and the ones
  that ran with no reply are one row (`rowsHtml`, `foldRowHtml`:
  `li.talk-fold[data-fold=n]`, their months and names, to
  `/talk/b/challenges`), each still its own row in Challenges; the open
  month's challenge with no entries says how to enter in one line
  (`p.talk-row-enter`, `thread.challenge.entries` from `challengeCards`);
  by finger (`pointer: coarse`) every way into a row has 44 points of room
  where a touch lands: the title the whole row (its `::after`), the board,
  starter and Reply a 44-point `::before` square out of the flow (the
  row's line spacing as before), Reply above the title's `::after`; the
  sorts' pills and the beta bar's Beta and × are 44 tall, and every
  `.tabs` tab 45 (a scrolling strip clips the 1 px over its line). Count
  it by `elementFromPoint` over a finger's 43 px round, not by a box
  (bench/results/sitewalk4-2026-11-30/shots.mjs `smallControls`).
- `talk2 browser flow` (`tools/web/talk2_flow.mjs`) over the stand-in with
  `--talk-crowd` (`tests/fixtures/talk/crowd.mjs`): Help's 500 threads in
  17 pages, each thread once, page 1 and 17 under 1 s on the server;
  thread 501's 200 posts in 10 pages, `?post=` of #95 opening page 5;
  search marks, Unanswered, Top of the year; Ann and Bea (throwaways)
  in the checks' pool: Ann's unread, the first new post, Quote, Copy
  link, the answer marked, QAPage, Bea refused; views; a phone at 390
  never sideways. Passes when it ends "talk2: all ok".
- `work in progress kept and ranked` (`supabase/wip.sql`, not applied
  yet; the lead applies it): `shared_models.wip_at`, `share_versions.wip`,
  `finished_at`, `talk_post`, `finished_post` and `has_thumb`, added only;
  `gallery_shows`, `directory_card` and `gallery_models` its files' own
  but for one rule each (`supabase/later.tsv` guards them), so a WIP model
  is in Newest (marked) and never in Top, a ranked sort, This week's pick,
  a challenge, a feature or a shelf; `follow_rows` says wip/finished on its
  rows and adds a finish marked on the page (`wip_rows`); `wip_talk` posts
  a version once (talk_start for the first, talk_reply after: Talk's limits,
  bans, age and blocks hold); `wip_finish`. Proven rolled back:
  `PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node --env-file=.env
  tools/apply_sql.mjs supabase/wip.sql --dry --try=tools/wip_try.sql
  --table=share_versions` (every ranked query with a WIP model and a
  finished one; one thread, one post a version, the same version asked
  twice made once; a block hides all of it; finished ranks as any), and
  `node --env-file=.env tools/sql_compare.mjs` the same rows as before for
  the gallery's queries. `python3 tools/minitest.py tests/test_wip.py`:
  the file only adds, each replaced function word for word but its rule.
- `work in progress shared by version` (`api/_wip.js`, `api/share.js`
  publish with `wip`, `?op=finish`; `src/ui/share_panel.gd` Share
  progress; `api/_follows.js` feedSaid; `api/_talk.js` a `/m/X/v/N` link's
  card): in the studio, File › Share… (or the toolbar's Share) and Share
  progress publish the version marked WIP, listed and credited; the
  answer has `wip`, `finished` and `talk` ({thread, post, url} or {refused,
  why}: a refused post never stops the publish). Publish then reads
  Publish as finished, which ends it. Before wip.sql, `wipReady()` is
  false: nothing reads the columns, and Share progress is refused 503 in
  words. `src/dev/wip_probe.gd` (`tools/probe.sh wip_probe`, headless;
  the panel's picture `tools/docs_shots.py --only=sharing-progress`): two presses,
  the body sent, the panel's words, the next version, Publish as finished,
  a WIP link reopened, under 13 off. `tools/web/wip_flow.mjs` end to end
  over a relay (`relay_server.mjs 11440 --static=build/web`) once wip.sql
  is applied (before, it ends "NOT RUN" and exits 2): two throwaways, the
  feed and the Talk thread within 60 s of the press, one post a version
  with the versions' own change line, the gallery's lists, the Log at 390
  and 1280 in both themes, Mark it finished, a block.
- `a model's log` (`api/share.js` versionsSection, `web/model-page.js`
  finishFor, `.earlier.log` in `web/directory.css`; tab `#versions`
  "Log"): every published version newest first, each with its picture
  (`/m/X/v/N.webp`, `?op=thumb&n=N`: the small picture kept at publish,
  else that version's PNG), its date, what changed (the versions' own
  line) and its note, WIP and Finished marked, each opening `/m/X/v/N`;
  the owner gets Mark it finished while it is WIP. `node
  tools/web/log_lcp.mjs --base=DIR` (DIR: the tree before, `git archive`,
  node_modules and assets linked) times the page's LCP against the tree
  before at the same moment, 390 and 1280, light and dark, with the Log's
  pictures in --out.
- `the gallery's builds tab` (`web/builds.js`, `web/card.js`
  `buildCardHtml` / `buildCard`, `.build-card` in `web/site.css`):
  `/builds`, the gallery's tab between New (Following) and Collections,
  switched in place (`ui:gallery page`; `web/builds.html` the gallery's
  copy, `cli:browse pages`), the search asking for builds of models whose
  name has every word (`?q=`), no filters but a line saying what a build
  is. Everybody's
  photos of real builds as `article.model.build-card[data-id][data-model]`:
  the photo's copy (`/api/people?op=photo_file&id=X&size=card`, `web/card.js`
  `photoAttrs` "card": the copy and the whole photo in a `srcset`, cut to
  4:3), `a.open` to
  `/m/<model>#photo-<id>`, `a.who` "Built by <name>" to `/u/<handle>` (a
  span "Built by a builder" with no profile shown), `time.when`, and
  `q.said`. Its name line keeps clear of the designer's link under it
  (`.model .open + .by`): the link's target reaches 4 px above its line,
  and a one-line name over a line that wraps was left 22 px tall (axe's
  target-size at 390, uifix; `a11y_flow --only=builds --widths=390`). Paged by `web/pager.js` (the gallery's one
  `nav[data-pager=models]`, noun build|builds); `html[data-builds]` is `ready`, `none` (then
  `#builds-empty` says what a build is, I built it, and links `/gallery`)
  or `broken` (Retry). `?tests=1` asks for test models' builds.
- `builds in the gallery` (`api/_builds.js` `buildsQuery` / `buildsPage` /
  `galleryBuilds`, `api/people.js` `?op=builds&page=N`): newest first
  (`at.desc,id.desc`), 24 a page and one more to know there is another;
  only a photo not removed nor hidden, of a model published, listed and
  not taken out (a test model's only with `tests=1`), by a builder and an
  owner not in `barred_accounts`, with no unresolved report
  (`report_photos` joined to `reports`), its builder shown in public
  (`shownPublicly`: not under 13). Each `{id, model, model_name, words, width,
  height, at, by: {handle, name, picture} | null, url, page}`. Kept by the
  CDN 30 s (a test's not). `tests/test_gallery_builds.py`.
- `a build photo's card copy` (`api/_photo.js` `cardOf` / `cardPhoto`,
  `api/_builds.js` `photoName` / `cardName` / `cardFile`, `api/people.js`
  `?op=photo_file&id=X&size=card`): each photo kept as `build-photos/<id>.jpg`
  (1,600 px long side at most) and `<id>.card.jpg` beside it, covering a
  480 x 360 card (`web/card.js` `cardSize`: 1,600 x 1,200 gives 480 x 360,
  1,600 x 840 gives 686 x 360, 1,200 x 1,600 gives 480 x 640; never
  larger than the photo), made from the kept pixels when it is posted, or
  the first time a card asks for one posted before or of another size
  (`cardFile` remakes it), and never outliving it: taking a photo out, a
  failed keep, and an account's deletion (`api/account.js`, by name)
  delete both, every failure logged, and the daily sweep takes a
  `build-photos` file whose id has no row or a removed one, an hour old
  or more (`api/_builds.js` `photosGone` / `sweepPhotos`;
  `tests/test_gallery_builds.py`
  `test_a_copy_is_made_once_and_never_outlives_its_photo`,
  `test_the_sweep_deletes_a_photos_files_once_it_is_gone`). Served under
  the same rules as the photo (hidden, taken out, its builder not shown:
  404). Every JSON that names a photo says `url` and `card`
  (`photoUrls`). Every place a photo is drawn offers both
  (`web/card.js` `PHOTO_PLACES` / `photoPicture` / `photoAttrs` /
  `setPhoto`: `srcset "<copy> Nw, <whole> Mw"`, each described by its
  width once cut to the place's shape, `sizes` the place's box, `auto,`
  first only on a lazy image, since Chrome takes `auto` on an eager one as
  100vw), and `sharpPhotos` (a ResizeObserver) gives an image the whole
  photo when the copy would be drawn larger than its pixels (Chrome keeps
  the smaller of two up to their geometric mean): the Builds tab's cards,
  a model's strip thumbs and its Builds figures (`api/share.js`
  `mediaStrip` / `buildFigure`, `web/model-page.js`; a thumb's
  `data-picture` stays the whole photo), a profile's Builds tab
  (`api/people.js` `stripHtml` with `web/photos.js`, `web/profile.js`),
  the feed's photos and Latest (`web/feed.js`), Your models' builders
  (`web/designs.js`). `tests/test_gallery_builds.py`
  `test_every_place_a_photo_is_drawn_offers_the_copy_and_the_whole`,
  `tests/test_account_erase.py`; `builds_flow` checks the copy kept, clean
  and taken out with its photo; `photo_sizes_flow` how large each is
  drawn.
- `photo sizes browser flow` (`tools/web/photo_sizes_flow.mjs`, stand-in
  only, `node tools/web/photo_sizes_flow.mjs --out=DIR`, about 2 min): at
  390 px 3x and 1280 px 2x the Builds tab, a profile's Builds tab, a
  model's page, the feed's Latest (signed out), the feed's photos and Your
  models' builders (signed in as Sam): every photo's real pixels (its
  `currentSrc` decoded apart) against its box, none drawn larger than its
  picture unless that is the whole photo; at 1280 px 1x the Builds cards
  and a model's thumbs still take the copy; no page error. streview
  (2026-11-07) measured 1.5 to 2.26 before the fix.
- `gallery builds browser flow` (`tools/web/gallery_builds_flow.mjs`,
  preview check `gallery_builds`): needs `--url` (a preview or a local
  relay; it seeds the live tables). Throwaway Ann lists a model; Bo, Cy and
  Di post five photos; Ann hides one, Di reports one, Di answers under 13.
  The API and the page (1280 light signed in as Bo, 390 dark signed out)
  show Cy's second then Bo's first, each card's links, photo and words;
  each card's photo the copy, 480 x 360 of the 1,600 x 1,200 posted, kept
  beside it in storage; the model link opens the photo on its page (its
  strip thumb the copy, its picture the whole photo); a copy taken away is
  made again by the first card to ask; with `CRON_SECRET` the sweep
  asked of two photos alone (`?only=<none>&photos=<orphan>,<live>`) takes
  a copy whose photo has no row and leaves the live photo's two files; the
  empty tab (its answer emptied in the browser); Builds before Collections
  on `/gallery` and
  `/library`. Accounts deleted as a person deletes theirs (`?op=delete`),
  and no photo's file nor copy is left.
- `more like a designer` (`api/_alike.js` `closestDesigners` / `alikeHtml` /
  `designersAlike`, `api/people.js` `?op=alike&handle=X`,
  `supabase/designers_alike.sql`, **not applied to the live project** until
  the lead applies it): up to six designers whose listed models share the
  most with the person's: each theme (kind, not `other`) and tag (not
  `ai-designed`, `brickify`) in common one, the parts (colours aside, the
  share of either's parts both use) up to three; close with one theme or
  tag or a third of the parts; ties by followers in common, then account
  id. `designers_alike(wanted, tests)` (service role only) answers the
  parts and followers in common, at most 200; before it, themes and tags
  alone. Never the person, the asker, anybody the asker follows, or a
  profile `follow_state` says may not be followed (under 13, taken out).
  Each `{handle, name, picture, said, kinds, tags, follow}`, and `yours:
  true` when the asker is the person; signed in or with tests `private,
  no-store`, else 30 s at the CDN.
  `tests/test_alike.py`; the dry run: `PG_MODULE=<pg>/lib/index.js node
  --env-file=.env tools/apply_sql.mjs supabase/designers_alike.sql --dry
  --try=tools/designers_alike_try.sql --table=model_needs` (Ben, Cy, Di in
  order; the barred, the unlisted and the uncredited never; 2,000
  designers in about 0.6 s; the service role's alone).
- `more like on a profile` (`api/people.js` `profilePage`
  `section#alike[data-alike=handle]`, shown only with a model in the
  gallery; `web/follow.js` `showAlike` / `personRow`, `.profile .alike` in
  `web/directory.css`): "More like <name>", `ul.people-list` of
  `li.person-row[data-handle]` (avatar and name to `/u/handle`, what they
  share in a line, `button[data-follow]` drawn from the answer's `follow`).
  Hidden with nobody; `html[data-alike]` is `shown`, `none` or `broken`.
  On your own page (the answer's `yours`) it speaks to you: "Designers like
  you", "Their models share the most with yours…", `section#alike[data-yours]`.
  The feed's designers to follow draw the same `personRow`.
- `more like browser flow` (`tools/web/alike_flow.mjs`, preview check
  `alike`): needs `--url`. Throwaway Ann, Bo, Di, Cy and Fay list a model
  of kind other, of parts no other flow uses, tagged with this run's words;
  Ann alone: hidden; Fay under 13, Di follows Bo; signed out at 1280 light
  Bo and Di then Cy, never Ann or Fay, links, words and Follow; as Di at
  390 dark only Cy, her answer `private, no-store`, Follow on Cy in place,
  asked again nobody left; Ann on her own page at 1280 light: "Designers
  like you", Bo and Di then Cy with Follow, her answer `yours: true`, a
  visitor's `false`. It says whether the parts were counted (the SQL
  applied). Accounts deleted after.
- `your achievements tab` (`web/profile.js` `drawAchievements`,
  `web/profile.html` `data-panel="achievements"`, `.achievements-list` in
  `web/directory.css`): `/profile?tab=achievements`, only once `levels` is
  there; `ul#achievements` a tile a track in the tracks' order,
  `li[data-track][data-level]`: the award and the level's name in `h3`
  (the track's name at level 0), "Level 2 of 6" or "Not reached yet", a
  `.reach` bar (aria-hidden, the number over the next level's), the number in
  words, `.to-next` "7 more to reach Designer · 10 models." (or "Every
  level of it reached."), and `.how` the way there, a link where a page
  helps (`/docs/sharing#share`, `/gallery`, `/docs/sharing#tested`,
  `/challenge`); a track at level 0 dashed.
- the feed's entry line (`supabase/challenges.sql` `feed_rows`, which
  supersedes follows.sql's; `api/_follows.js` `feedSaid` kind `challenge`,
  with `after`; `web/feed.js`): somebody you follow entered a model, "Ada
  entered “The house” in the challenge “…”, built by hand", linked to the
  model, `.feed-row[data-kind="challenge"]`; a test challenge's only in a
  test account's feed.
- `challenges browser flow` (`tools/web/challenges_flow.mjs`): below.
- `play in a shared model` (`src/ui/share_view.gd`'s pill, `src/main.gd`
  `_ready_play`, `_play_press`, `_play_touch`, `_play_reset`, 2026-10-19;
  docs/MECHANISMS.md §21): once a shared model is up, its steps worked out
  and its lattice told of every part, the grab reads its joints and the
  pill under the bar says what moves ("Moves: steering"; only when
  Playable names something or the model has motions of its own,
  `ShareView._offers_play`: a car whose wheels only turn on their pins says
  nothing, as its card does, though a drag still turns them and the pill
  then offers Reset; walk180 W5, `viewer_steps_probe`) and how ("Drag a part that moves. Drag anywhere else to turn the
  model."; on a touch screen "Touch a part that moves and drag it…"). A
  left drag on a part that moves moves it on the builder's own joints
  (`GrabDrag.press`, held still 0.4 s first by its chain's end); one that
  does not, or a drag before the joints are read or while the timeline is
  short of the whole model, turns the view as before. A finger: the first
  one down (whatever its index) on a part that moves, or within about 10
  points of one (`_play_brick_near`: a phone's steering wheel is thinner
  than a fingertip; and when the part under it hangs on a joint but its
  loop is locked, 8808-1's Technic plate on a stud at each end, the nearest
  part within the fingertip that moves), and past 14 px takes hold before the camera sees it;
  a second finger lets go and pinches; `brickworksShare.finger` says what
  the last was taken as. The viewer's drag draws no balance marks and does
  not weigh each frame (`GrabDrag.show_marks`), and reads the joints on a
  worker whatever the size (`read_off_thread_from`). The pill says what the drag is
  doing; let go, Reset (`view_reset`) undoes every play's step; Build it
  and the booklet put it back first. Nothing is written (the store is
  read-only). `brickworksShare.view.play`: `ready`, `shown`, `moves`,
  `title`, `says`, `played`, `reset`, `touch`, `motions`, `motions_out`; the
  page that sets `window.brickworksGrabAsk` gets the play's handles first in
  `brickworksGrab.handles` (`play: "steering"`, `GrabDrag.handle_parts`),
  each a place where the same part is under a press one CSS pixel to any
  side (`GrabDrag._lands_on`): the page presses at whole pixels, and a
  handle at the edge of the wheel's cells sent the press to the plate
  behind it (play, nightly 2026-11-24).
  A model with motions of its own (docs/MOTIONS.md, unit 3, 2026-10-20): the
  pill says "Play its motions" with a button each (`view_motion_1`…, Reset's
  face, a fingertip tall on a phone) and "Press one to play it, and again to
  put it back…" ("Tap one…" on a touch screen); pressed, `main._play_motion`
  plays it through `MotionPlayer.play` kept (one step), its frames worked
  out 12 a second and drawn between them every screen frame (`_motion_frame`,
  `_pose_at`, `BrickWorld.set_drawn`), the button lit while
  it stands where it ends; pressed again it plays backwards; Reset undoes a
  motion's step as a drag's and puts every button out. What the last press
  played: `brickworksShare.motion` (`name`, `backwards`, `joints` [name,
  from, to], `stopped`, `frames`, `ms`, `motions`). A sequence (unit 5) is a
  button like any motion: `MotionPlayer.play_in_order` plays its motions
  each from where the one before left the model, one step; again, backwards
  in reverse order.
- `what moves in a model` (`src/assembly/playable.gd`, `Playable.read`,
  `kinds`, `words`, `KINDS`, `MECHANISMS`): steering, turntable, boom,
  doors, gears, pneumatics, actuator, rack, from `Bodies` and the gear
  trains; sent with a publish (`SharePanel.moves_of`, `main._moves_now`).
  A steering wheel spinning alone on its stud is never the steering's
  handle. A boom works something at its end (`Playable.working_end`: a
  crane's arm, hook or basket, a digger's bucket, forklift forks, a grab),
  on it or beyond it on its chain, or is in a sub-model named for a
  machine that lifts (`Playable.lifting_named`: 4096-1's "4096 - EB
  Crane", 8862-1's "boom" and "bucket"); a door is its body's biggest part or
  hangs on the joint itself (moves268: the gallery's King's Castle and
  Dragon Defender both said "boom", the castle's being its drawbridge, and
  ten of the thirty seeds said a boom or a door they do not have).
  `tools/probe.sh moves_probe` opens the thirty seeds, the models that ship
  and two batches held out, sixteen and twenty sets
  (`tests/fixtures/moves/truth.json`, judged from renders and each set's
  steps) and fails a word a set does not move, and a word the seeds
  plainly have and do not say; `-- dump FILE...` tells each
  moving body, its joint, reach and parts. On 2e28f712 it fails 11 seeds
  and 4 held out (castles' drawbridges and walls, a house's garage door,
  wings, a train's door rail); misses that the joints cannot see (five
  small cranes' and diggers' arms) are told, not failed. The shipped kart's wheel drives its front wheels through a
  universal joint, a pinion and the rack that is its track rod
  (docs/MECHANISMS.md, section 38): `tools/probe.sh kart_steer_probe`
  (windowed) takes it where its card says, drags it round its rim each way
  by Grab, checks each stage against the linkage's ratio and undoes it,
  with pictures in `shots/kart_steer/`.
- `what moves on a gallery card` (`supabase/play.sql`, not applied until
  the owner does): `shared_models.moves` (the words, eight at most, `{}`
  for every row before), `moves_mechanism`, `directory_card` with `moves`,
  `directory_models` (discovery.sql's, technic also by moves);
  `api/share.js` `checkMoves` (400 on a word it does not know) and
  `keepMoves` (never stops a publish; `moves: null` in the answer before
  the file is applied), `api/_directory.js` `MOVES`, `movesOf`, `cardOf`'s
  `moves`; `web/cards.js` "Moves: steering, boom" on the card
  (`data-moves`). And a model's own motions (`supabase/motions.sql`, not
  applied until the owner does): `shared_models.motions` (names, 12 at most
  of 60 characters, `motion_names_ok`), `directory_card` with `motions`;
  `api/_directory.js` `motionsIn` (the names read from the text published),
  `motionsOf`, `movesHtml`; `keepMoves` sends both in one request, and
  the words alone when that fails (`motions: null` in the answer before the
  file is applied); the card "Moves: open the dome, extend the telescope"
  (`web/card.js` `motionsHtml`, three and "and N more", `data-motions`; the
  home feed's pill one and "and N more"), the page's facts all of them, or
  the words. A name the app offers (`APP_MOTIONS`) in the page's language;
  a builder's own as written, `lang=""` (sitelang11: `site_lang_flow` reads
  the stand-in watchtower's three, `tests/test_motions.py`).
- `share play probe` (`src/dev/share_play_probe.gd`): below.
- `a link that opens playing` (`src/main.gd` `_viewing_motion`,
  `_open_playing`, `_looped`, `_loop_home`; `Motions.for_link`, `slug`,
  `link_words`; `ShareView.show_looping`, `link_missing`; `SharePanel`
  Opens, `link()`; `web/share-page.js`; APP_UX5 playlink, 2026-11-06): the
  Share panel of a model with motions of its own has Opens, Still or
  Playing “Lift the boom” (`share_opens`, Still by default), and the link it
  copies is then `/m/<id>?motion=lift-the-boom`. The model page sends such
  a link straight on to `/app?view=<id>&motion=…` (its social card stays the
  page's); `/app?view=<id>&motion=` works as well, and the address bar keeps
  it. The name is the motion's own, its slug, or words only one motion's name
  has ("boom"). The joints are read at once instead of 2 s after, and the
  motion plays there and back over and over, a rest of 0.7 s at each end
  (`_looped`), drawn only with nothing kept, so it does not wait for the
  steps (`_link_draws_only`, `MotionPlayer.Paced.keep`; on the web the
  house's took 8 s after it was shown; a sequence, or Reduce motion's
  once, is kept as a press is and waits for them). On the web the exact
  shapes the motion is judged by are asked for as the model is first shown,
  among the parts still on their way too (`_ask_link_shapes`,
  `_motion_parts(motion, true)`, `EARLY_REACH`), fetched by the page itself
  (`PartLibrary._ask_page`); once every part is here its parts are told to
  the lattice in one slice in a browser (`register_later(LINK_REGISTER_US)`;
  a frame at a time elsewhere, as before), the joints
  read once those shapes are here, and the motion, nothing kept, worked out
  whole on a worker at high priority (`MotionPlayer.pace_off_frame`,
  `GrabDrag.hold_still`: a press waits for it) rather than a slice a frame
  (playweb, 2026-11-07, four runs each way: the house's gates moved 2.9 to
  6.5 s after its parts at a laptop's size and 4.4 to 7.4 at a phone's, now
  0.9 to 1.6 and 1.4 to 1.9).
  Its button lit
  and the pill saying "Playing “…” over and over. Press it to stop."; its
  button eases it back to as built from where it is (`_loop_home`), as do a
  drag, Reset, another motion or Build it; turning the view does not. Reduce
  motion plays it once. A name the model has no motion for opens still and
  says "There is no motion called “wings” in this model, so it opened
  still." with the motions it has. `brickworksShare`: `looping`,
  `looping_at`; `view.play.looping`, `missing`; `opened` (the viewer's
  phases, ms from the view starting: `parts`, `registered`, the joints
  `read` with their `reading`, the motion `pressed`, `moving` at the first
  frame drawn off; `asked` [ms, how many] as the model was first shown,
  `shapes_here` [here, of] once every part was, `frames` [frame, drawn] each
  phase came in, `page` the page's clock (performance.now) at each, on the
  web, by which `tools/web/play_flow.mjs` holds the app's own work from
  `parts` to `moving` (its frames less their WebGL, plus `reading` and the
  motion's ms when `off_frame`) under APP_UX5's 2 s, 3 s on a phone, the
  clock said beside it (webfaults, 2026-11-14: brickworks.diy missed 2 s by
  the clock in 3 rounds of 4 at load 30-62 drawing in software), `longest` [ms, phase] the app's longest frame, its drawing
  too, from the parts to 3 s after it moves, `reread`, `needs`); the motion's own
  `off_frame`; the panel's `link`, `playing`, `opens`.
- `playlink probe` (`src/dev/playlink_probe.gd`): below.
- `what a frame costs in a browser` (`tools/web/look_cost.mjs`): serves
  the export with `serve.py --share L00kM0del1=vendor/omr/files/6392-1.mpd
  --share Pl4yFl0w01=vendor/omr/files/8808-1.mpd`, with .env sourced, and
  runs in Chromium on SwiftShader at 1280 x 800 and 390 x 844 (3x).
  `--mode=cuts --rounds=1` pins each cut in the page with "none" between
  every two and times a turn of the view up to a WebGL fence after it
  (SwiftShader draws behind the page, so the page's own frame gaps are
  17 ms whatever a frame costs). A build without FrameBudget measures
  "none" alone (`--base=3`): run the base and the branch in turn, A B A B,
  each row saying the load. The first row of each scene is a warm-up.
  `--mode=acts` (orbit, a part dragged, a brick swept in hand, and Play's
  steering drag) runs on any build; `--gate` fails where the app chose no
  lighter look by the end of the acts, which a build without FrameBudget
  never does. Each act says the cuts in force when it began and any made
  during it. The acts begin once the page is quiet, which comes sooner on
  a build that draws less while loading; `--from=30` begins them 30 s after
  the engine started, so two builds paired are turned at the same moment.
  Numbers: docs/SLOW_DEVICES.md.
- `what the pointer moving costs in a browser` (`tools/web/hover_cost.mjs`):
  the together check's pointer moves (a part's middle, then another's, in
  two steps of the mouse) on one page with no session, in Chromium on
  SwiftShader, after `serve.py build/web 8871 --parts assets/generated/parts
  --delay 0`. Opens MODEL by File, Open (the rich car is the together
  check's `8_in_one_owner.ldr`), and per move says when the page was given
  each step, the frame between them (all of it and its WebGL time, which in
  software is the drawing) and the longest frame; `--floor=none` takes the
  floor away first. A browser hands the page the second step only once the
  first step's frame is drawn, so a hover drawn at the first step holds the
  second, which is when Together says where the pointer is (`ui:the hover
  drawn at the device's pace`). Writes DIR/hover_<label>.json and says the
  box's load; run a build before and after in turn.
- `play browser flow` (`tools/web/play_flow.mjs`): below.
- **The LDraw library** (library333, 2026-10-29): `ui:LDraw library page`
  is `/library`, the gallery's Sets tab since browse (2026-11-02), switched
  in place (`web/library.js` `setsList`; `web/library.html` the gallery's
  copy, `cli:browse pages`), every set of the app's Library as the
  gallery's cards, a page of 24 at a time from `/api/share?op=library`
  (`api/_library.js` `searchSets`, the app's `ModelLibrary.search` in JS),
  under the gallery's head and search, its bar of filters `#set-filters`
  (`#set-sort`, `#set-size`, `#decade` and more) and the themes; `ui:an LDraw set's page` is
  `/library/<id>`, `sharePage` with `model.library` (`setModel`), crediting
  every modeller its file names (`authorsIn`) with LDraw's page and its CC
  BY licence, Open in Brickworks `/app?new=1&library=<id>` as the app's
  Library opens one, Share without an embed, its parts (the shops' lists
  as a model's: `/library/<id>/parts.xml`, `.csv` and `parts-pab.csv`,
  each routed to `?op=set_parts`; the Pick a Brick one was linked and
  unrouted, a 404, until pagerend; `tests/test_library_site.py` asks every
  shop link a set's or a model's page draws for its route); its pictures
  `/library/<id>.webp` (a card's), `.cutout.webp` (its page's) and
  `.cover.webp` (the Library's cover, for a link's preview), from the
  store's `library/cards/`, `library/pages/` and `library/covers/`. Linked
  from every page's footer (Sets); every set is in
  `/sitemap.xml`. `cli:LDraw library browser flow` checks it on a
  deployment (preview_checks.sh `library_site`).
- **Every set in the catalogue** (sets364, 2026-10-29): `/library` lists
  every set Rebrickable's catalogue has (28,441; browsed, the ones with
  parts), `api/_sets.js` `searchCatalog` over `_set_catalog.json`
  (`cli:set catalogue`, `tools/set_catalog.py`, run by deploy.sh), each a
  card to `/library/set/<number>` marked 3D where LDraw modelled it; Filters
  adds the theme inside the theme (`#sub`), year, 3D model and minifigures,
  made by `web/library.js` where the page has none. `ui:every set's page`
  is `/library/set/<number>` (`?op=catalog_set`, kept a day by the CDN;
  `/de/library/set/<number>` and the rest in each language, under "the site
  in German, French and Spanish"): facts, Rebrickable credited, CreativeWork and BreadcrumbList JSON-LD (no
  Product, no price), its parts list from its shard with our pictures, Parts
  you own (`?op=catalog_owned`, signed in, `web/set-page.js`), Open its
  parts in Brickworks (`/app?parts=N`: `cli:set parts probe`), Design with
  these parts (`&assistant=on&brief=`), Build it in 3D and its LDraw
  model's page, which links back, and its steps on a page of their own as
  **Step by step in 3D** (`data-steps-page`; a model's page names it so
  too, `api/share.js` `stepsLink`), so the LEGO Group's are the only thing
  called instructions (uxaudit9 #8: "Instructions" over "Building
  instructions", Bauanleitung over Bauanleitungen; `design_flow.mjs
  --only=setlabels` fails two places a set's side goes sharing a word, at
  1280 and 390 in English and 1024 in de/fr/es); **Building instructions** on every set
  with parts (sitefixB, `api/_sets.js` `instructionsHtml`,
  `p.set-instructions` after the ways in and the keep bar): lego.com's
  `/service/building-instructions/<digits>` first (left out for a number
  of another shape), Rebrickable's `/instructions/<set>/` second, each
  `target=_blank rel="noopener noreferrer"`, "(opens in a new tab)" for a
  screen reader, de/fr/es words (`tests/test_sets.py`, and in a browser
  `model_page_flow.mjs` part 20 for 6080-1 and 21325-1); for everybody, Built from this set
  (`section#built-from`, `web/set-page.js`, `?op=set_based`, `<html
  data-based>` the count), the gallery's models counted or said to be
  built from it (`alternate builds counted`), a row on the scroller before
  More <theme>, or Build something from it when there are none. **A set's picture** (setpics,
  2026-10-30, `api/_sets.js pictureOf`): LDraw's model's render where it has
  one; else `api:a set's own picture`, Rebrickable's, served from here
  (`/library/set/<number>.webp` a card's 640x480, `.page.webp` its page's,
  its own shape: `?op=catalog_photo`, read from the parts bucket's
  `sets/card/` and `sets/page/`, kept a year), the page's frame `.photo`
  (whole, on white) with "Picture: Rebrickable" under it and in About this
  page, the list's "Set pictures: Rebrickable" under the cards; a visitor's
  browser never asks Rebrickable (no `cdn.rebrickable` in any page). Only
  for the sets `_set_catalog.json` marks (its 8th column, from
  `assets/generated/set_pictures.json`). `cli:set pictures`
  (`tools/set_pictures.py`) fetched them once, at most 4 a second,
  resumable, and `tools/fetch_data.sh` runs it after the day's tables for
  new sets; `--check` says what is left. Else `lib:a set's picture drawn
  from its parts`, `/library/set/<number>.jpg`, kept a year, for the few
  Rebrickable has no picture of. The sets' sitemaps are
  `/sitemaps/index.xml` and `/sitemaps/sets-K.xml` (10,000 each), named in
  robots.txt, and each language's copies in files of their own,
  `/sitemaps/sets-de-K.xml`, `-fr-`, `-es-` (`api/_sets.js` `sitemapSets`
  with a language; deploy.sh's route, the relay and the stand-in send
  `&lang=`), each page naming the others itself (hreflang);
  `/sitemap.xml` is as it was. `cli:sets browser flow` checks it
  all on a deployment (preview_checks.sh `sets_flow`). Locally:
  `node tools/web/relay_server.mjs 8364` serves the pages but not LDraw's
  `/library/<id>` ones.
- **A theme's own page, every set three clicks from the home** (seo2,
  2026-12-10): `/library` names every top theme as a plain link
  (`section.set-themes`, "Every theme", each pill `/library?theme=<name>`
  with its count), written into the page at deploy by
  `tools/web/library_themes.mjs` from the shipped catalogue where
  `tools/browse_pages.py` leaves `<!--set-themes-->` (a checkout's page
  shows nothing there). `/library?theme=<path>` and `/de|fr|es/library?theme=`
  go to `api/share.js` `?op=library_hub` (deploy.sh routes it on the query,
  the relay too): `/library`'s own page (`_library.html`, `_library_<code>.html`
  beside the function, tools/package_api.sh) drawn by `api/_sets.js`
  `hubHtml`: the theme's own title, description, canonical, hreflang and
  rel prev/next; its page of 24 set cards in place of the skeletons (the
  same cards `web/library.js` draws over them); the pager's numbered links
  (`?theme=X&page=N`); on page 1 "Every <theme> set, by year", every set of
  the theme with parts as a link; the themes again under it. Another
  question (`&size=`, `&q=`...) keeps the theme page's canonical; an
  unknown theme or a page past the last is a 404 with noindex, said from
  the catalogue before the store is read (unless `&model=3d`); the page and
  those 404s kept by the CDN a day. The last page's pager names no page
  after it (Show more hidden with no href, no rel="next": pagerend, crawlers
  had asked the page after ~600 times a day). `/sitemaps/themes.xml` (named in the index) lists every top
  theme's page in four languages. Proof: `tests/test_library_hubs.py`;
  on a served site (tools/site.py + library_themes.mjs + relay --static)
  `tools/web/seo_audit.mjs` says "within three clicks of the home: 500 of
  500 sampled sets".
- **A set in 3D on its own page** (set3d, 2026-11-23): a set's page whose set
  LDraw modelled (1,323 sets) turns it in its picture's frame with
  `ui:a model in 3D on its page`'s viewer and lazy path (the picture is
  `a.picture[data-scene=/library/<id>/scene.json]`, web/model-page.js calls
  `start3d`; `/viewer3d.js` only on View in 3D; `/library/<id>/scene.json`
  `?op=set_scene`, kept a week by the CDN, its file read from storage once
  per instance by `storeFile`'s memo). A catalogue-only set (no LDraw model,
  every Duplo set among them) keeps its picture and says
  `p.no3d` "No 3D model of this set yet" under it (`.picture-foot`, its
  credit at the right). `cli:set3d browser flow`
  (`tools/web/set3d_flow.mjs`) drives ten modelled sets of 30 to 9,092 parts
  (three Technic) at 1280 and 390 in both themes against a site, two
  catalogue-only ones, a browser without WebGL, and de/fr/es; with the relay
  run as `node --import ./tools/web/store_count.mjs tools/web/relay_server.mjs`
  (its storage reads sent to `storage_mirror.mjs serve` and logged) and
  `--store-log`, the bytes each view read from storage
  (bench/results/set3d-2026-11-23/). tests/test_sets.py holds
  the page's markup. The docs' pictures `set-3d`, `set-3d-phone` and
  `set-no3d` (docs-site/pictures/ldraw-library.json, `"store": true`:
  tools/web/docs_shots_flow.mjs reads the parts store from the machine's
  copy for them).
- **A set's page as the place search sends people** (sethub, 2026-11-23,
  docs/PLAN.md row 2): a set LDraw modelled has, under its name, **Build it**
  (`[data-build3d]`, `/app?new=1&library=<id>&build`: Main's `--library`
  with `--build` opens the model and then its timeline at the first step,
  `_build_from_step_one`, once its parts are in; an app without it opens the
  model as before; `tools/probe.sh sethub_probe`, headless, opens Moon
  Walker both ways from a stand-in store on port 11763) and **Make your own version** (`[data-version]`,
  `/app?new=1&library=<id>`: the studio writes LDraw's credit into the copy,
  and its publish is counted the set's own model, `api/_alts.js` role
  `own`). `lib:a set's versions` (`supabase/set_versions.sql`
  `set_versions(set, tests)`, the lead applies it; before, `[]`) lists those
  copies in `?op=set_based`'s `versions` (`api/_bases.js setVersions`, the
  answer kept 20 s by the CDN and 20 s more stale, so a version is on the
  page within a minute); `web/set-page.js versionsOf` draws
  `section#versions` "Versions of this set" before `#built-from`, each card
  `[data-changed]`, credited by `web/card.js cardHtml`: LDraw's model as
  it is "Modelled by" its modeller (`[data-modelled-by]`) and
  `small.version-said` "LDraw's model, as it is"; a changed one by who
  published it (`a.who` to `/u/<handle>`, their avatar), never "Modelled
  by", with `small[data-changed-from]` "Changed from LDraw's model by
  <modeller>" under it, as on any card and on its own page
  (`api/share.js modelledLine`, under `designerRow`); and a picture of its model (LDraw's as
  it is by `/library/<id>.webp`; a changed one by its own card, else its
  `.cutout.png`, else LDraw's; never "No picture"), or none said with Make your own
  version (`[data-version-empty]`), `<html data-versions>` the count or
  "broken". A version's own page says `#alt-build[data-alt=version]` "A
  version of LEGO® set <set>" (`api/share.js altLine` from its `own` row,
  `web/card.js altHtml`), linking `/library/set/<n>#versions`, which the
  set's page scrolls to once the row is drawn. A set with no model has
  neither button and no row. You own n is
  ownedparts' (the Own button's ×n, You own − n + in Parts you own).
  `cli:sethub browser flow` (`tools/web/sethub_flow.mjs`) drives it;
  `--publish` proves the minute after the SQL is applied (7.6 s on the
  relay, 11-23). `--open-time[=N]` against a deployment times Make your own
  version's address beside the plain studio's in two browsers at once, and
  logs where the version's time went (the app's state as it changed, its
  fetches, the page's frames over 250 ms apart). `--trace` adds every
  WebGL call and each engine frame over 200 ms, to tell the app's own work
  from shader compiles and frames the browser never gave; `--chrome-trace=DIR`
  traces each page whole (the GPU process too: SwiftShader's drawing shows as
  `GLContextEGL::MakeCurrent`), read by window with
  `bench/results/setopen-2026-11-23/open_trace.py`. Each round also says when
  the studio and the set were drawn (the first frame drawn after the app said
  so, up to a WebGL fence). `--viewport=WxH` (390 wide is a phone's),
  `--open=ADDRESS` and `--bricks=N` time another open the same way. Each run
  says the set down and on the screen from the press (its page's clock), and
  `--strip[=MS,...]` presses Make your own version on the set's page and keeps
  the browser's screencast from the loading screen's lift on
  (`strip_frames/<ms from the press>.jpg`, the app's states in
  `strip_states.json`, the press, studio made and lift in `strip.json`).
  The page cannot say when the studio itself is on the screen: the lift's
  fade waits on the page's thread, behind first frames of 2 to 3 s, so
  `bench/results/setopen-2026-11-23/strip_sheet.py PAIR_DIR` finds it (the
  studio's dark header) and lays the screen 0, 0.5, 1 and 2 s after it, each
  with its time from the press, how long it had not changed, and the parts
  down and coming (`strip.png`, `strip.txt`). A set's page keeps its loading
  screen up, saying how many of the set's parts have come, until the studio
  is drawn with the set ("shown"; 6 s past the studio made at most). A local export
  works too: relay --static with each browser signed in as its own
  throwaway account (p50 6.3 s at load ~100, threads and no threads, 11-23,
  before setopen; after it, the loading screen kept up for the set, same-moment
  pairs with pre261 at load 46-82: 1.4 s at 1280 and 0.9 s at 390 against
  pre261's 4.8 and 4.0 s; from the press, the set on the screen 17.7 and
  17.9 s against 20.0 and 21.4 s.
  A model page's Open in the app, `--open=/app?view=ID`, is not changed by
  it: 7.0 s against 8.3 s, the shared model's fetch and then its parts:
  bench/results/setopen-2026-11-23/FINDINGS.txt).
- **Search that finds what a builder means** (search, 2026-10-30):
  `api/_search.js` reads a query word by word (misspelt by edit distance,
  run together or apart, plurals, accents and apostrophes, set numbers and
  their start, years, UCS/LOTR) and ranks best match (number; every word
  in the name, a name typed whole weighed against size; every word
  anywhere; a theme's whole name, "marvel" naming Super Heroes Marvel by
  the words no other theme has, puts that theme's sets first when it holds
  most of what was found ("city", not "dinosaurs"); real sets before Gear,
  Books, Promotional and key chains unless asked; then own parts, the sets
  packed in it not counted, and year, 25 years about twice the parts). A
  set named exactly what was typed (word for word first, then its big words
  alone) goes first among its tier when it is at least a tenth the size of
  the biggest set found ("house with car" is 346-2, "batmobile" still the
  big ones: sitewalk3).
  `searchCatalog` uses it, `askSets` sorts `match` ("Best match") whenever
  `q` is typed and no order is asked, and answers `near` (no set has every
  word: those with the most) and `meant` ("milenium falcon" is millennium
  falcon); `web/library.js` shows Best match in Order while words are typed
  (disabled with none) and "Showing sets for …" / "No set has every word you
  typed. The nearest: …" over the list. The gallery's tsquery
  (`api/_directory.js searchWords`, given the catalogue's words by
  `api/share.js`) adds the same alternatives with `|` and `<->`; its order is
  still its tabs'. Proof: `tests/test_search.py` (each case the owner named,
  and `tests/search_queries.tsv`, 173 searches with the sets meant, 95%
  wanted in the first three and every "theme name" row, p95 under 150 ms), `node
  tools/web/search_score.mjs [--url=<deployment>]` to score one, and
  `library_site_flow.mjs` step 2 in a browser.
  `node tools/web/relay_server.mjs 8364 --static=web` (.env sourced) serves
  the pages and every picture as the deployment does, LDraw's
  `/library/<id>` pages and covers too.
- **The sitemap** (`GET /sitemap.xml`, `api/share.js ?op=sitemap`, routed by
  `deploy.sh`, with `web/sitemap.xml` beside the function as `_sitemap.xml`):
  the site's own pages and every listed model, profile with a model in the
  gallery and public collection with one (`sitemap_pages`), the CDN keeping
  it an hour. **OG cards and structured data**: a model's page has og and
  twitter cards with its description, a canonical link, and JSON-LD
  (schema.org CreativeWork: name, url, description, image, author as
  credited, licence, keywords, what it is based on, views and likes; "<"
  written \u003c); a profile's and a collection's page have cards with
  their first model's picture. **The CDN** keeps the list, a model's page and
  its pictures, and profile and collection pages, for 30 s and serves them 30 s
  more while it asks again (`SHARED_CACHE`, `public, max-age=0, s-maxage=30,
  stale-while-revalidate=30`); a versioned small picture five minutes in a
  browser; the viewer's JSON, everything signed in and anything asked with
  `tests=1` (`TESTS_CACHE`, `private, no-store`), never. A model taken
  down or out leaves within a minute rather than at once; the probes ask past
  the CDN with a query of their own, and the browser flows load a page again
  until it shows what was done, for two minutes at most.
- `moderation browser flow` (`tools/web/moderation_flow.mjs`): below.
- `console browser flow` (`tools/web/console_flow.mjs`): the owner's
  console ([account](account.md) `admin page`), below.
- `console2 browser flow` (`tools/web/console2_flow.mjs`, preview check
  `[console2]`): the console's part B as the owner uses it. Plans, mail,
  connector and site 401 signed out and 404 to anybody else, and Resend's
  op (`/api/otp?op=mail_event`) refusing an unsigned event; playing Resend
  with the deployment's secret (a unit's preview has the checks' own, which
  keeps only resend.dev mail; a release's, `RESEND_WEBHOOK_SECRET` from
  .env), a code delivered and a beta mail bounced shown in Mail with why,
  another product's let go, a forged one 401; a throwaway's tab, a Claude
  let in by OAuth and its conversation's two calls in Connector, its panel
  at `#connector/<id>` and from People; Site's live release, five crons,
  releases and Supabase's three parts answering; Plans off where billing
  is; each section and the panel at 390 and 1280, light and dark, nothing
  sideways. Read only; the throwaways deleted after. Passes on
  "console2: all ok".
- `console3 browser flow` (`tools/web/console3_flow.mjs`, preview check
  `[console3]`, run alone: the notice it sets floats over every page of
  that deployment for a few minutes): the console's part C as the owner
  uses it. Every new op (data, find, challenge_view, switches, unbar_model,
  notice_set, notice_clear, run_cron, export, delete_account, sign_out) 401
  signed out and 404 to anybody else, nothing done for them; a throwaway D
  with a listed model, a public list and a comment, its model reported;
  Moderation's queue with the report (oldest first, sifted by kind), Taken
  out; Challenges' set and year previews and a challenge's panel; Data's
  real rows and egress's why; Switches' variables with no value of the
  secrets in .env anywhere in the op or the page; Find from the bar; the
  list's report (lists1) in the queue and taken down; Run now on
  gallery_feature in Site and its run written down by-hand and audited,
  and asked twice at once one 200 and one 409; the notice set (never on
  brickworks.diy) with words written as markup, seen signed out on
  /gallery in English and /de/gallery in German as words (no element made,
  nothing run), its x hiding it, cleared and gone;
  D's export downloaded, a throwaway S signed out everywhere (its refresh
  token refused), D deleted by its address typed again (a wrong one keeps
  the button asleep) and found in the audit by its address; each section,
  Find and a panel at 390 and 1280, light and dark. Passes on "console3: all
  ok".
- `the owner's social desk` (`web/admin-social.js`, `/admin#social/…`;
  api/_social.js with the Reddit adapter api/_social_reddit.js and its
  stand-in api/_social_mock.js; supabase/social.sql; docs/SOCIAL_DESK.md):
  Brickworks' own accounts. The Inbox (replies, mentions found by search,
  messages, newest first, read here only), Write (a post or a reply, the
  community's rules and the owner's notes beside it, drafts; the site's
  links tagged utm_campaign=bw-<send>), Sent and scheduled (score, comments
  and visits over time), Accounts (Connect, Disconnect; with no Reddit app,
  as on brickworks.diy, "Posting by hand" and why, Write a post and How to
  connect later in place, never a Connect shown off; X, Facebook and
  Instagram not connected yet, with costs). Nothing is sent but by the
  owner's press on the exact words the sheet shows (their hash; changed
  words 409); the database refuses a send past a draft without a press.
  Reddit takes no new API apps since 2026-10-31, so with no
  REDDIT_CLIENT_ID and REDDIT_CLIENT_SECRET posts go by hand: Reddit's
  submit page (the words in its address up to 6,000 characters, else the
  title alone and the words copied), the address pasted back; by hand there
  is no score, only visits. A Reddit post is a link or words, never both
  (400). Reddit's own no is "Did not go"; a lost answer, its 5xx or a send
  cut off five minutes ago is unsure: never sent again on that press, found
  up (paste its address) or back to the drafts (social_unschedule). Two
  Keeps of one new draft are one draft (its id is made from its words and
  its ten seconds, so the database's key decides; both answered with it;
  later, a second). A connect's state is good once (the account's
  connected_at in it; of two finishes, one connects and the other's keys
  are revoked), and Reddit's redirect is always
  `https://brickworks.diy/admin?connected=reddit`. Sent lists the newest
  300 and every send still to go, the rest counted (`unlisted`). Each table
  has a caption, the rules' line is a status, focus goes to a sheet's name
  when it becomes the next and lands on the row or the tab's place after
  an act; by finger links are 44 px tall. On a phone the desk's tables are
  cards. The cron `/api/plans/social-due` every
  15 minutes sends due presses and reads the inbox and results;
  web/theme.js tells of a tagged landing (`social_visit`), counted once a
  visitor a day by the server's own key, at most 1,000 an hour a post, and
  takes the tags out of the address. Proven by `tests/test_social.py` and
  the socialdesk browser flow.
- `socialdesk browser flow` (`tools/web/socialdesk_flow.mjs`, preview
  check `[socialdesk]`): the desk as the owner uses it on `?tests=1`,
  whose Reddit is the stand-in (reddit.com is never reached: the browser
  aborts any request to it). The gate on all 13 ops; before social.sql is
  applied, the section's "not yet" line, writes 503, and Accounts' needs
  and costs at 390 and 1280; after it, Connect through the stand-in's
  consent (no code left in the address), the inbox's three kinds newest
  first with its filters and Mark read, a reply sent, a post with r/lego's
  rules and notes, its draft tagged and nothing sent by keeping it, its
  words changed behind the open sheet refused and then sent as shown,
  Schedule and Unschedule, one pressed for a minute later sent by the
  cron's call (CRON_SECRET), its score in Sent and Details, a visit by its
  tagged link counted once and the tags gone, Disconnect, a link and words
  refused, a long post by hand (said before the press, the title alone in
  Reddit's address, Copy the words first, then Back to drafts and Drop), a
  post by hand (Reddit's page offered with focus on the new sheet's name,
  its address pasted back and focus back on Write's Review), each tab
  at 390 and 1280 light and dark with every row's acts on the screen and
  no button in Accounts shown off, Accounts again with no Reddit app (the
  read answered as the owner's pool answers it: "Posting by hand", no
  Connect, How to connect later opening with the redirect URI, Vercel's
  names, the redeploy and the scopes, its Copy answering, Write a post
  opening Write), a reply by hand to a comment by its pasted address
  (New reply, a Share link refused, its rules beside the box, Reply on
  Reddit offering that comment's page, the reply's address kept), and no
  token in any answer, page or storage. The
  checks' pool is emptied after; it is one for every deployment, so the
  check is in preview_checks.sh's ALONE_DB. If Vercel's own cron (*/15 on
  production) sends the due row in the wait, the step passes only on its
  vercel-cron run in `cron_runs_of`; `SOCIALDESK_VERCEL_CRON=1` on
  production calls no cron and waits up to 17 minutes for Vercel's. Locally
  only against `relay_server.mjs PORT
  --hold=social_accounts,social_tokens,social_items,social_sends,social_results,social_visits,social_rules`
  (restart it between runs: the held rows last as long as it does). Then it
  never touches the project's pool; against a relay not holding all seven it
  exits 2 at once. A local run emptying the project's pool deleted the live
  check's rows twice on 11-18 (cronlive).
  Passes on "socialdesk: all ok", or "socialdesk: all ok (before the
  file)".
- `the counter and its ask` (`web/tally.js`, `web/counting.js`,
  `web/counting-ask.js`; docs/ANALYTICS.md): how the site and the studio
  are used, counted by Brickworks itself. web/theme.js asks for the counter
  once a site page has loaded and gone idle (never /admin, /oauth or an
  embed), src/boot/shell.html two seconds after the studio is up. It does
  nothing at all, not even fetch tally.js or counting.js, with Do Not
  Track or GPC, after No, off in Settings › Privacy (`#counting-on`), or in
  a driven browser without `localStorage["brickworks.counting.check"] =
  "1"` (a check's own ask, sent as `check: true` and kept as the checks'
  own); the desk's `social_visit` follows the same choice. On a European
  clock (Europe/*, the EU's islands and outermost regions) or one naming no
  place (UTC, Etc/*, GMT) it waits for Yes on the ask, a strip at the
  page's top in a room web/theme.js holds from the first frame
  (`<html data-countask>`, site.css `.count-ask`, `--countask-row` the
  strip's own height by width band and language, as pagefinish measured it
  (countask_heights.mjs, 2026-12-28: four lines of words in German at 390
  grew the room 20 px as it came), fit() growing it only past what was
  measured; uxaudit12 #6: the card at the window's foot covered a
  model's description, the feed and a phone's first post), Yes, count and
  No alike, the page's first Tab stop; its × and Escape are later
  (`counting.js` `askLater`, `laterHeld`: not this visit, the tab's or 30
  minutes in any tab, asked on one later visit at most, closed twice never
  again); theme.js repeats asksFirst and laterHeld (page_check.mjs compares
  them); the server drops a beacon from the EU, the EEA, the UK or
  Switzerland (Vercel's country header) without it. A beacon every 15 s
  while something happened and on leaving (sendBeacon): a page's template
  (`/m/:id`, never the id), where the visit came from (the referrer's host,
  utm_*), acts by API name and op, studio tools, panels, commands, runs,
  firsts, timings and frame times, an error's file and line; names only
  a-z 0-9 `_:/#.-`, 60 long, nothing with an @. Never a model, typed words,
  an address or an IP address. On the site's pages, a press (sitepress,
  2026-12-23): a click (a finger, a pointer, Enter on a link, Enter or Space
  on a button; once, never pointerdown and click both) or a middle click on
  a link, of an element carrying `data-press` (the same name in every
  language: a set's page's `set_*` and `parts_*`, the top bar's `top_*` and
  Menu's `menu_*`, the home's `home_*`, the feed's `post_*`, `try_*`,
  `thread_*`, the gallery's tabs, a card's `card_*`, a model's page's
  `model_*`, the steps page's `steps_*`, `/faq`'s `faq_*`, `/3d-to-bricks`'s
  `bricks_*`, `/download`'s `download_*`), or of a link off the site by
  where it goes (`out_lego`, `out_rebrickable`, `out_bricklink`,
  `out_other`). Heard by web/follow.js from the page's first moment (not
  after No, not in an embed) into `window.brickworksPresses`, carried in the
  tab (`brickworks.presses.carried`) when the page goes before tally.js has
  loaded; tally.js holds them apart from its queue (`presses`) and sends them
  only with a beacon that goes anyway: a press alone never sends one. A
  name a page carries is kept only when `tools/insights_names.py` finds it
  (a literal `data-press="..."`, the literals of a `data-press="${...}"`, a
  tab's `press: "..."` in api/_tabs.js, web/follow.js `OUT`):
  `tests/test_site_presses.py` reads every page's names (web/ in each
  language, a set's page drawn in English and German) against the kept list.
- `the counter's route and its reads` (`api/_analytics.js`;
  supabase/analytics.sql): `POST /api/plans?op=tally` always 204 (a GET
  405), kept through `insights_take` (refuses any other name, caps of 80
  rows a beacon, 1,500 a visit, 200,000 a day, one in 8 new signed-out
  visits past 150,000 at a weight of 8, turned-away and sampled visits
  counted; supabase/analytics2.sql over analytics.sql). Only names the
  code has are kept (`api/_insights_names.js`, made by
  `python3 tools/insights_names.py`; `--check` says when it is behind;
  a press's family is its prefix and the words it can take, a node's name
  and a `%d`/`%s` format read too, the rails' tabs and the bell's strip
  notes (notice_act_strip_full_offer) from Main, the parts'
  tiles by a part id's shape: test_every_name_the_studio_tells_the_page_is_kept
  holds the studio frame's names and made-up ones dropped),
  each kind at its most a beacon; one address's bucket of 40 beacons and 60
  new visits an hour. The account only from a bearer that verifies (the
  beacon's `bearer`, or its Authorization header), kept as
  HMAC(VIEW_SECRET), a beacon's `who` ignored; a row is a test's unless
  sent to brickworks.diy or www.brickworks.diy by a production deployment
  and not by an @resend.dev account. `GET
  /api/admin?op=analytics&from=&to=&plan=&device=&lang=&signed=` 401 signed
  out, 404 to anybody else, only sums, each list its top 25 or 50 (at most
  113 kB); before analytics.sql `{ready: false}` and the beacon keeps
  nothing. The cron `/api/plans/tally-daily` (03:27 UTC, CRON_SECRET) rolls
  up each day that is over once, a day a call, then `insights_gone`
  deletes what deleted accounts left unless the listing failed (none, or
  much shorter than the last); an account deleted is forgotten at once
  (api/_erase.js). Claude's tool calls counted in api/mcp.js by tool, ok
  and time, with no account, refused, failed and relayed ones too, on a
  budget of their own. Proven by `tests/test_insights.py` (the SQL in a
  Postgres of its own via tests/fixtures/insights/db_check.mjs, the
  handlers via api_check.mjs, the names via names_check.mjs, the review's
  attacks via attacks_check.mjs, `--big` timing a flooded day) and the
  insights browser flow. Dry runs: `tools/analytics_try.sql`, then
  `tools/analytics2_try.sql` for analytics2.sql.
  A sign-in made in the studio (`Account._signed_in_with`: a code,
  orangecheck, Google, GitHub) tells the page `brickworks:signed-in` and a
  new account's age answer 13 or over `brickworks:signed-up`
  (`Account.tell_page`), as the site's pages do (web/account.js
  `askAgeIfAsked`); web/tally.js counts both on either surface
  (`account.signed_in`, `account.signed_up`), and the studio's surface keeps
  every act the site's does (a publish from Share is `share.post` there):
  until loop1 (2026-12-11) all were dropped as unknown on the studio's
  surface, so 37 accounts made in 28 days showed as 5 sign-ins.
  `tests/test_insights.py` `test_a_sign_in_and_a_sign_up_in_the_studio_are_counted_and_kept`
  runs tally.js in node with the JS the studio evaluates
  (tests/fixtures/insights/signin_check.mjs).
- `the loop's read` (`api/_loop.js`, `GET /api/admin?op=loop`, through
  `public.insights_loop` in `supabase/loop_funnel.sql`; docs/ANALYTICS.md
  "The loop"): each step's person-days (discovered, opened, changed,
  shared, heard back, came back within 7 and 30), Stopped here, Built,
  the kept shares, the heard-back kinds and each `LOOP` name's people,
  for the range and the same number of days before it. 401 signed out,
  404 to anybody else, the same filters as `op=analytics`; `{ready: false}`
  before the SQL. A unit adding an act adds its `[step, surface, kind,
  name]` line in a block of its own at `LOOP`'s end; `python3
  tools/insights_names.py --check` refuses a name the counter does not
  keep. Proven by `python3 tools/minitest.py tests/test_loop.py` (the SQL
  and the op in a Postgres of its own via
  tests/fixtures/insights/loop_check.mjs: twelve people at known steps, two
  back, every number its hand count; `--load=500` times 90 days under 1 s).
  Dry run: `PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node
  --env-file=.env tools/apply_sql.mjs supabase/loop_funnel.sql --dry
  --try=tools/loop_funnel_try.sql --table=insights_visits` (grants, the
  live 30 days' counts, its time).
- `the loop as JSON` (`tools/loop_read.mjs`): `node tools/loop_read.mjs
  [--days=30 | --from= --to=] [--plan=] [--tests] [--port=11390]
  [--out=FILE]` starts tools/web/relay_server.mjs on the port with only the
  three Supabase keys and MASTER_EMAIL the checks' shared account, mints
  that account's session and prints `?op=loop`'s answer with `said`, what
  the read cannot know (no VIEW_SECRET locally: heard back, the kept shares
  and Claude's days 0, the owner not left out). Never as the owner.
- `the loop's card check` (`tools/web/loop_card_check.mjs`, under heavy):
  `node tests/fixtures/insights/loop_check.mjs --card=OUT/card_loop.json`
  keeps the fixture's ?op=loop answer; the check serves the console from a
  local relay (the checks' shared account as MASTER_EMAIL, the three
  Supabase keys only), reads the live answer once (not measured before the
  SQL), then routes ?op=loop to the fixture's and checks the card at 1280
  and 390, light and dark: the six steps, the legend, every table number,
  the names listed, the keyboard (one Tab stop, arrows, Home, End, each
  step's tooltip) and Definitions. Pictures in OUT; ends "loop_card: all ok".
- `the owner's Analytics` (`web/admin-analytics.js`, `/admin#analytics/…`):
  Overview (visitors, visits, sign-ups, active builders, published,
  Claude's calls, each with a sparkline), Funnels (the sign-up and visit
  funnels and the loop: each step this range against the one before as a
  dumbbell and a table, Built beside, each step's names), Retention (a heatmap by
  week), Pages, The studio (firsts, tools, panels, commands, runs, controls,
  where visits stopped, never pressed: not a control whose tool or command
  was used), Sources (channels, sources, the desk's campaigns), Speed (by
  device, rated against Web Vitals), Errors, Claude, Definitions; every
  number's name links to its definition; a day's sampled and turned-away
  visits said. Filters in one row, kept for the tab. Each chart has a
  table too, and is one Tab stop with the arrow keys between days; at 390
  the open tab is kept in view. The page parts are proven by
  `tests/test_insights_page.py` (tests/fixtures/insights/page_check.mjs).
- `sitepress browser flow` (`tools/web/sitepress_flow.mjs`, local only, no
  .env, under heavy: `env -u PARTS_URL -u SUPABASE_URL heavy node
  tools/web/sitepress_flow.mjs --port=17820 --out=DIR`): its own relay
  serves the stand-in site (design_stand_in.mjs: web/, a set's page and the
  steps' made by api/, the stand-in's API answers) and runs api/_analytics.js
  tallyRoute for real, its `rpc/insights_take` kept in memory; every other
  site (lego.com, Rebrickable, BrickLink) answered by the flow. A counted
  person's browser on an American clock, at 1280 x 900 (mouse, Enter, Space,
  a middle click) and 390 x 844 (a finger), in English and German, presses a
  modelled set's page's View in 3D, Build it, Step by step, I have it, I
  want it, More's Add to a list, Make your own version and Open its parts,
  the BrickLink wanted list, More lists' CSV, the instructions on lego.com
  and Rebrickable and Sets in the crumbs; a set nobody modelled's Open its
  parts before tally.js loads (carried); the home's Open the studio, See the
  gallery, the feed's See the gallery, the Sets card, the top bar's Gallery (a phone's Menu, then
  Gallery), its Open the studio and a post's title. Each visit's kept rows
  hold each name as many times as pressed and no other press; its views
  beside them; a beacon's last act a press. At a desk in English too: three
  presses that go nowhere send no beacon in 16 s, and the press to the next
  page's start is no slower counted than with counting off (medians).
  Pictures and rows.json in DIR; passes on "sitepress: all ok".
- `what is counted page` (`web/counting.html`, `/counting` and its de, fr,
  es copies): what is counted, what never is, when you are asked, turning
  it off, how long it is kept, who sees it; linked from the privacy page's
  visit section and from Settings › Privacy.
- `insights browser flow` (`tools/web/insights_flow.mjs`, preview check
  `[insights]`; never on brickworks.diy, which it refuses): the read 401
  signed out and 404 to a stranger, the route's GET 405 and a junk POST 204
  saying nothing; nothing sent or started with DNT, GPC, after No or driven
  without the check's ask, the same page with it sending; a tagged visit
  over /gallery, /plans and /counting: one 16-letter visit, its source the
  link's, every name a row may hold, no address, IP address or page text;
  the ask in German at 430x932 with its words in view, nothing before the
  answer, Yes carrying the yes, No kept and nothing sent; off in Settings;
  beacons posted with Sec-GPC and DNT kept nowhere; every name a beacon
  sent one the server keeps (api/_insights_names.js); the studio's beacon
  with the sign-in's token as its bearer, never an id; once analytics.sql
  is applied, this run's
  sources and pages in the owner's read and the dropped ones nowhere, no
  address or IP address in it; each tab at 390 and 1280, light and dark,
  never wider than the window; `--no-studio` skips /app. Writes
  `<out>/beacons.json` (sizes and rows). Passes on "insights: all ok", or
  "insights: all ok (before the file)".
- `Claude in the owner's console` (`web/admin-claude.js` and
  `web/admin-claude.css`, `/admin#claude` and the panel beside every
  section; api/_claude.js, the client api/_claude_api.js, the tools
  api/_claude_social.js, _claude_people.js, _claude_plans.js, _claude_mail.js,
  _claude_site.js, _claude_feedback.js over api/_claude_data.js, the stand-in
  api/_claude_mock.js; supabase/admin_claude.sql; docs/ADMIN_CLAUDE.md):
  Claude on the owner's own Anthropic key. Claude › Settings: the key pasted,
  checked with the Models API, sealed with AES-256-GCM under
  CLAUDE_KEY_SECRET and kept in a table only the server reads; the page is
  told only `sk-ant-…` and its last four; Check key, Forget key (which says
  to revoke it at console.anthropic.com, linked). The key is opened, and
  Anthropic asked with it, only on brickworks.diy and www (ownOrigin and the
  Host header both): on a preview or this box every op that would open it
  answers 403 "Claude uses your key only on brickworks.diy. Checks use
  ?tests=1." and the page says so; ?tests=1 works anywhere. The model from
  the key's own list (adaptive thinking, and a price in PRICES; any other
  listed as not offered, "no price known to Brickworks yet"), read only
  once Settings or the panel is first opened; the effort, a monthly cap in
  dollars and this month's spend. The panel (the bar's Claude
  button, aria-expanded; docked at 1100 px and wider, open on Social by
  default and as last chosen, the desk's tables as cards beside it under
  1,660 px; over the page and closed on a phone; Escape closes it to its
  toggle): one conversation kept in the tab, streamed
  (SSE) with each tool it read and what the answer cost; Enter asks once,
  Shift+Enter a new line, over 8,000 characters refused with words. On the
  desk: Suggest a post (beside Write's community), Suggest a reply (each
  inbox row), Improve (each draft, the owner's left as it is), Overview by
  Claude; each draft lands among the desk's drafts marked "by Claude" (Open
  it in Write asks first over words of the owner's own), and nothing is
  sent but by the owner's own Send. Its only write is a draft;
  inbox, Reddit and feedback words reach it as `<untrusted>` data, read as
  they read first (invisible characters out, NFKC, entities decoded), so no
  way of writing the tag closes it. The cap is held before each call: every
  attempt a fallback may make (two), each its prompt (a token for every
  three ASCII characters and every other UTF-8 byte) and max_tokens, at the
  dearest model of its chain; settled from the answer's usage, each
  attempt at its own model's price, never above the hold. A call Anthropic
  ended with an error counts its prompt and what it may have written; one
  cut off here, or after a fallback took over, all it held. A turn's tenth
  call, or one with under 40 s left, is sent with tool_choice none and its
  answer kept. Every call goes to the audit (op claude_chat, kind claude:
  model, the model that served it, tokens in and out, cache, cost, tools;
  never the key, never the words); claude_settings records the model,
  effort and cap. Proven by `tests/test_adminclaude.py` (33 passed: the
  checks' pool through `api_check.mjs`, the live pool with a made-up key
  and a scripted api.anthropic.com through `live_check.mjs`) and the
  adminclaude browser flow.
- `Claude's read-only tools` (`api/_claude_social.js` and the other
  `api/_claude_*.js`): see Claude in the owner's console; each reads what
  its console section's own read gives, without an email address.
- `the Claude API client` (`api/_claude_api.js`): plain HTTP, as
  tools/package_api.sh packs no npm module; GET /v1/models paged, POST
  /v1/messages streamed with anthropic-version 2026-10-21. Proven by
  `tests/test_adminclaude.py` against the stand-in.
- `adminclaude browser flow` (`tools/web/adminclaude_flow.mjs`, preview
  check `[adminclaude]`): Claude as the owner uses it on `?tests=1`, whose
  Anthropic and Reddit are stand-ins (the browser aborts any request to
  either). The gate on all 7 ops in both pools; before admin_claude.sql is
  applied, Settings and the panel say so (the panel open beside Social at
  1280, over the page from its toggle at 390) and a key and a question
  answer 503; after it, a key that is none and one refused not kept, the
  stand-in's kept and shown as sk-ant-…AAAA, the models, a model, effort
  and cap kept, Enter twice asking once, Suggest a post and Open it in
  Write (asking first over the owner's own words, No keeping them), a
  hostile reply at most a draft, Suggest a reply, Improve,
  Overview, a refusal and a 429 left out of the conversation, the cap
  reached and said with a way to raise it, the panel by keyboard and by
  its names at 390 and 1280 light and dark with every desk row's acts in
  sight beside it, Forget key and where to revoke it; the key in no
  answer, page, storage or console line. Off brickworks.diy, the live
  pool's read says the key is not used there and its page holds the key's
  form (read only, nothing of it changed); on People the models are not
  read until the panel is opened. Locally, nothing applied and the
  project's checks' pool untouched, both with `--env-file=ENV`, a file of
  SUPABASE_URL, SUPABASE_SECRET_KEY and SUPABASE_PUBLISHABLE_KEY alone and
  MASTER_EMAIL the shared test account (never the whole .env, which holds
  a real Anthropic key): `relay_server.mjs PORT
  --hold=admin_claude_settings,admin_claude_holds,admin_claude_drafts,social_accounts,social_tokens,social_items,social_sends,social_results,social_visits,social_rules`
  then the flow with `--url=http://127.0.0.1:PORT --held` (restart the
  relay between runs). Passes on "adminclaude: all ok" (49 checks on
  acfix, 2026-11-18), or "adminclaude: all ok (before the file)".
- `the owner's notifications` (`api/_notify.js`; `supabase/owner_notify.sql`,
  `supabase/owner_notify2.sql`; docs/OWNER_NOTIFY.md),
  `each server error kept` (`api/_noted.js`, around each of the 12
  functions) and `work after the answer` (`api/_after.js`: each raise and
  5xx row runs after the
  answer, kept alive on Vercel by the request context's `waitUntil`,
  elsewhere on its own for 1.5 s at most): mail to the owner about what
  happens. Raised where it happens: a new account (api/otp.js,
  api/orangecheck.js, with how they came, kept for the tab by web/theme.js
  and sent by the site's sign-in and the studio's), a first model
  (api/share.js),
  feedback (api/_feedback.js), Admission's signed word of a plan or payment
  (api/plans.js); looked at by the cron `/api/plans/owner-notify` every five
  minutes: 5xx in an hour past the owner's number, Supabase's size and
  health (hourly), the social desk's tables (read only). Each kind on or
  off, at once or the digest; a burst one mail (2 minutes quiet, 10 at
  most); the cap an hour, the rest in one "And N more" ("This hour: ..."
  when it is the hour's only mail); quiet hours hold and send as one, a
  digest inside them too, as they end; old rows pruned at each UTC day's
  first run (`pruned_on`); 5 address codes an hour; Pause all; a failed
  send tried 3 times. Every mail
  sent, held or folded is in the audit (actor `notifications`). The site's
  pool mails from the start; a preview's mails nobody until saved (a test
  there leaves it off), and the cron by hand looks only at its own;
  `?tests=1` mails only resend.dev.
  When the database refuses, one alarm a day by Resend's idempotency key.
  Proven by `python3 tools/minitest.py $PWD/tests/test_owner_notify.py`
  (api_check.mjs: each event by its real path against held tables and a
  stand-in Resend, 100 checks, among them the tables hung (each path under
  300 ms) and the digest across 2027's clock changes; db_check.mjs: the
  SQL applied twice to a Postgres of its own, then owner_notify2.sql twice
  over its rows, failing without the Postgres tools/pgwhere.mjs finds).
- `the owner's notifications page` (`web/admin-notify.js`,
  `/admin#notifications/settings`, `#notifications/sent`): a row a kind with
  its switch, At once or Daily digest, its number and its own Send a test;
  the address shown in part (Use another address: a code first; Back to my
  account's address); Pause all, quiet hours, the digest's time, the time
  zone, the cap; what is not mailed from here and why; Sent with the
  hour's count against the cap, what waits, and each mail's words (Read
  it). A mail's one-click link lands at
  `#notifications/off/<kind>/<r|t>/<key>`, acted on before the sign-in gate
  and taken out of the address. A deployment without `RESEND_API_KEY` says
  which variable to set.
- `ownernotify browser flow` (`tools/web/ownernotify_flow.mjs`, preview check
  `[ownernotify]`): the page as the owner uses it on `?tests=1`; it refuses
  brickworks.diy. The gate on the 6 ops in both pools (401 signed out, 404
  to anybody else), the cron's op 401 without its secret, an unsigned off
  link 404; before owner_notify.sql the section's "not yet" line, a change
  503, the 8 kinds and the 4 not mailed from here at 1280 and 430, light and
  dark; after it each setting changed by the page and read back from the
  API (two changes answered out of order still show the one written last),
  wrong numbers refused in words, Send a test and a kind's test,
  another address with a wrong code refused and back to the account's own,
  Check now, Sent and Read it, both tabs at 1280 and 430, light and dark,
  no wider than the screen. The pool's settings are put back after. Locally
  against `relay_server.mjs PORT
  --hold=owner_notify_settings,owner_notify_mails,owner_notify_events,owner_notify_errors`
  it also opens the test mail's own off link signed out. Passes on
  "ownernotify: all ok", or "ownernotify: all ok (before the file)".
- `the site notice` (`web/notice.js`, asked for by `web/theme.js` on every
  page but an embed and the consent page; site.css `.site-notice`): the
  notice the owner sets in `/admin#switches`, read from
  `/api/plans?op=notice` (this deployment's own: a preview's never shows on
  brickworks.diy; a minute at the CDN, then once more stale), drawn at once
  from the last one heard in this browser. In the page's language where
  the owner typed it, else English. A card at the window's foot, above the
  beta bar under 900 px, so nothing in the page moves; its x hides that
  notice in this browser, a new one shows. Proven by the console3 browser
  flow; `tests/test_console3.py` holds it to text, never markup.
  Since announce it can carry an end (Switches' Ends day and time;
  `site_notice_ends`), past which it shows nowhere, and its x hides it for
  the person signed in on every device of theirs (`notice_hide`; another
  browser of theirs is told by the avatar's `feed_count`, whose
  `notice_hidden` lists the ids they hid, and waits for it before drawing,
  so it never shows for a moment; a page without the avatar asks
  `notice_hidden`). Proven by the announce browser flow.
- `a phone asked before a big model opens` (`web/phone-warn.js`, loaded by
  `web/model-page.js` on a model's page and a set's; phonetruth,
  docs/PHONE.md): on a phone (touch only, no fine pointer, shorter side
  under 600 px) a link into the studio with the page's model in it
  (`/app?view=`, `?copy=`, `?library=`: Build it, Open in Brickworks, the 3D
  view's own way in) asks first when the model's `data-parts` is past
  `phone_parts`: "About N parts: on a phone this may close the tab". Not now
  and Escape stay; Open it anyway goes on. The picture, when it opens the 3D
  view in its place, is never asked; nor are a computer, a tablet, a
  smaller model or a click with a key held. A press before the owner's
  number has come waits for it (two seconds at most, then the measured one;
  `html[data-phone-warn-waited]`). Proven by the phonewarn browser flow;
  `html[data-phone-warn]` says asked, stayed or opened.
- `the loader's words for a phone and a browser without WebGL 2`
  (`src/boot/shell.html`): without WebGL 2 the loader says at once, in
  plain words, that this browser cannot draw the studio and what to do
  instead, and lets the engine's files go (`window.stop()`); Godot's other
  missing features are named without its advice to the server, and the
  threads' headers only when isolation is what is missing. A first visit on
  a phone shows `#eta` ("First visit on this phone: about N s to go"): the
  engine's files at the rate they come, then `phone_start_s`;
  `window.brickworksEta` is what it worked out. A return
  (`localStorage brickworks.engineHad` is this engine's `/e/<hash>/`), a
  computer and a tablet are told nothing. A start the browser refuses its
  memory ("Out of memory", as iOS Safari refuses the 2 GB shared one on
  some iPhones) is said as that, with what to do, from the start's promise
  or the window's error (index.js makes the memory as its script runs,
  outside the promise). Proven by the phonewarn browser flow.
- `a finger's gestures are the studio's` (phonefeel, 2026-11-30,
  `src/boot/shell.html`, the first script after `#boot`): the page is never
  zoomed, by a pinch, a tap twice or a field focused (viewport
  `maximum-scale=1`; `html, body` and `#boot` `touch-action` pan only;
  WebKit's `gesturestart`/`gesturechange`/`gestureend` and a touchmove of two
  fingers cancelled; `window.brickworksGestureGuard` true); no words are
  picked up by a finger held and no callout comes (`user-select` and
  `-webkit-touch-callout` none, but a failure's `.note.bad`). The studio's
  drawing taken back (`webglcontextlost` on the canvas, as iOS does to a tab
  left in the background) is never Godot's alert: the loading screen comes
  back, the working model is written (`brickworksKeepNow`), and the page
  says the work is kept, with Reload (`#again`, the site's primary button),
  only while `brickworksUnstored()` is 0, and otherwise that the latest
  changes are not in this browser's storage yet, with Reload anyway; the
  words follow the storage both ways while the screen is up. And the studio
  opens again by itself (reds9, 2026-12-10; before it the reload was only
  the person's, phonefeel3/pfrev2): the moment `brickworksUnstored()` is 0
  and the page is in view it says "Your work is kept: the studio is opening
  again" and reloads, and the studio opens the tab's model from that
  storage. Once a tab in five minutes (sessionStorage
  `brickworks.drawingReopened`, set before the reload): a second loss in
  that time, or a tab whose sessionStorage cannot be written, waits on the
  person's Reload, so a device that takes the drawing at every load never
  loops. Godot cannot rebuild its GL objects in a restored context, so a
  reload is how the drawing comes back. Proven in a browser by
  `tools/web/drawing_back_flow.mjs` (preview check `drawing_back`: the car
  with an edit not yet autosaved, WEBGL_lose_context, the page back by
  itself drawing the same parts and name, then a second loss waiting on
  Reload). A test browser's GPU process dying (SwiftShader SIGSEGV, a
  `coredumpctl` core) is what took rel-m420 and rel-m424's placing:
  `placing_flow` hears `webglcontextlost` and says so rather than failing
  at its next search. A write is stored only once
  IndexedDB's copy hashes the same as the SHA-256 the app told with it
  (`brickworksWrote(path, size, sha)`, `ModelStore._tell_page_wrote`); a
  copy of the same length is not it. With no `crypto.subtle` (no hash) a
  write is said stored only once the store's copy is byte for byte the
  tab's own file, as the engine holds it (below); never by its length. And
  what the tab holds now decides as much (phonefeel4,
  pfrev3 F1): the app puts `window.brickworksFileHeld(path, size)` on the page
  from the engine's scope (`main._PAGE_READS_FILES`: `FS.stat`, then
  `FS.readFile`), and a write whose file the app removed or renamed before
  it landed (a delete then Undo, a Save then a rename) is no longer waited
  on, nor one whose file holds the store's very bytes; never decided from
  the engine's delete, since a write told after its sync read the list is
  on its way. Another tab's save copied in is this tab's stored copy, and
  a tab whose own write has committed copies it in (pull skips a path only
  while its write is still `writing`, or where this tab holds its edit back
  because a newer build is live: that edit is in no storage, so it stays,
  closing still asks, and the app is told of the other save; pfrev4 F2).
  `window.brickworksDrawingLost` is when,
  `window.brickworksDrawingSaid` the English of what it says. de/es say kept
  as the app does (aufbewahrt, se conserva), never Save's words. Proven
  without a browser by `tools/web/pfrev2_watch_check.mjs` (5 writes, none
  said stored before its bytes land) and `tools/web/pfrev2_drawing_check.mjs`
  (11 cases: a reload of its own only once the store holds the latest
  model, once a tab, only in view, never with the storage full or no
  sessionStorage; "kept" never said while the store holds an older copy;
  the words at the end true), both on the shell as written
  over fake-indexeddb (`FAKE_INDEXEDDB=…/fake-indexeddb/auto/index.mjs node
  tools/web/pfrev2_watch_check.mjs src/boot/shell.html`), and
  `tools/web/phonefeel4_store_check.mjs` (pfrev3's store check with the
  app's reader played; 7 cases: a delete then Undo and a Save then a rename
  said stored once every byte is, two tabs saving one model a moment apart
  both heard, a write told after the engine's list never said stored;
  `NO_APP_READER=1` plays a build without the reader); in a browser by
  `tools/web/pfrev2_flow.mjs --steps=same,slow` and `pfrev_flow.mjs
  --steps=lost,loop`. The page put out of view writes the working model and copies
  user:// to IndexedDB in the visibilitychange event itself
  (`Main._keep_on_leaving`, `_store_in_browser`: the engine's `GodotFS.sync`
  by `JavaScriptBridge.eval(…, false)`, asks while one runs queued after it
  by `_SYNCS_IN_TURN`), since a hidden page draws no frame for the engine
  to copy it in. `window.brickworksSafeArea()` gives the safe-area insets in
  CSS pixels. Proven by `tools/web/phonefeel_flow.mjs` (`--steps=surface,
  gestures,left,away`): every point of a 9x15 grid on the loading screen and
  the studio, pinch, double tap, hold, pull and edge swipe through
  Chromium's own gestures (CDP `Input.synthesize*`), a part deleted and the
  tab hidden with no frame after and thrown away a second on, the context
  lost by `WEBGL_lose_context`.
- `a phone's keyboard in the studio's fields` (phonefeel, 2026-11-30,
  `src/ui/web_keyboard.gd` WebKeyboard, `window.brickworksKeyboard` in
  `src/boot/shell.html`): where a finger is the only pointer, a tap on one of
  the studio's LineEdits or TextEdits brings the phone's keyboard up and what
  is typed is the field's. WebKeyboard tells the page where the fields a tap
  may land on are, at most every `every_ms` (100) and the next frame after a
  Window shows or a field comes or goes (`fields()`: CSS pixels, cut to the
  lists that clip them, a Window's in a layer over the studio's), and the
  page focuses a hidden `.keys-in` input (a textarea for a field of lines)
  in the tap's own touchend, where Safari lets the keyboard come; Godot's
  own IME element (`div.ime`) is never focused there. The field
  the studio then edits is shown to it (`show()`: words, caret, keyboard
  kind from `virtual_keyboard_type`), typing comes back through
  `brickworksKeysHeard("text", value, from, to)` as `_set_text(…, true)`
  (text_changed once, max_length kept), Enter, Escape, Tab, Up and Down and
  the other keys with Control or Command go to the canvas as keys, each
  said first as `brickworksKeysHeard("key")` in line with the words, and
  WebKeyboard takes what the page said before it when the engine's key
  reaches the root window (`_key_in`, on `window_input`, ahead of every
  field), so a key never overtakes the letters typed before it (lastletter,
  2026-12-24: the engine hears the canvas's keys at a frame's start, before
  WebKeyboard's `_process`; a name typed and entered within one frame lost
  its last letter, devicewalk's Save "Walk se" kept as "Walk s" at load 80,
  and a word an Android keyboard commits with Enter, CDP `Input.insertText`
  then Enter, was lost whole 6 of 6; proven by `web_keyboard_probe` "Enter
  handed at once…" and `node tools/web/pfrev2_keys_check.mjs
  src/boot/shell.html` K2, both failing on the old code), while
  Control or Command with A, C, X, V, Backspace, Delete, Left, Right, Home or
  End, and a phone's Select All, stay in the element and are told to the
  field (input, select, keyup; a select all before `show()` selects all of
  the field's words when it is shown: livereds373, where Ctrl+A handed to
  the canvas left Save as and Rename "CarTouch…", seen by `dialogs_flow.mjs`
  `--only=save_as,saved` at 390, 430, 768 and 1024), and the keyboard
  put away ends the field's editing (`unedit()`). Only the field being
  edited has its words in the page: the element is blanked on its blur (the
  keyboard's Done, a tap outside), in `hide()` (the field stops editing in
  the studio, its dialog closed) and the other element in `show()` (the next
  field a textarea), so a sign-in address, a Save as name or a secret AI
  key never stays in `.keys-in` after its field (phonefeel2, pfrev F1;
  pfrev's keys step `k5_done`/`k5_next_field`). A computer's browser and a
  tablet with a mouse are untouched: `WebKeyboard.wanted()` (the page's
  `wanted()`) is false and Main makes no WebKeyboard (pffix: one made and
  freed in its own `_ready` ran `_process` once with no page, and a release
  build's call on null trapped, "RuntimeError: null function", a desktop
  viewer of a taken-down link 5/5; to see it, a release web export served
  by `relay_server.mjs --static`, a throwaway account's model taken down,
  `/m/<id>` then `/app?view=<id>` in the same tab at 1280: the console
  stays clear 30 s after the engine starts). The page's way in
  (`window.brickworksKeysHeard`) is deleted in the node's `_exit_tree`.
  `brickworksKeyboard.state()` says what the element holds.
  Proven by `src/dev/web_keyboard_probe.gd` (headless, a stand-in page) and
  `phonefeel_flow.mjs --steps=keyboard` (a tap on the bin's search, or on a
  phone's first screen the model's name, in WebKit as an iPhone and
  Chromium as an Android phone: an input focused inside the touchend, and
  "2x4" typed reads in the field; the model's name, whose words a tap
  selects, reads "2x4", not "Car2x4"). The focus passing between the canvas
  and the page's element is not told to Godot as its window's (the canvas's
  `focus`/`blur` stopped ahead of Godot's listener when `relatedTarget` is
  the element), as Godot does for its own IME element, so the field keeps
  its caret and its selection. Letters typed between the tap and the app's
  `show()` (a hardware keyboard on an iPad, a phone under load) are held by
  the page, not told, and `show()` puts them in the field at its caret, over
  its selection (or keeps the element's words where it held the field's
  own), then tells the app: they reach the field shown, never the one being
  left (phonefeel3, pfrev2 L3; before, `show()` wrote the field's old words
  over them and the next key made the field that one key). Proven without a
  browser by `node tools/web/pfrev2_keys_check.mjs src/boot/shell.html` (the
  bridge as written beside WebKeyboard's frame played: tap and type at once,
  tap from field to field, the same field tapped again), in a browser by
  `pfrev2_flow.mjs --steps=keys` (K1 tap and type at once).
- `the numbers a phone is warned by` (`api/_phone.js`): `phone_parts` and
  `phone_start_s`, site_settings switches for one scope (brickworks.diy's,
  or a preview's own), the measured defaults until set. GET
  `/api/plans?op=phone` (anybody's, a minute at the CDN); POST
  `/api/admin?op=phone_rules` (the owner's, audited; whole numbers in their
  range or all refused with words); `/admin#switches`, Phones, shows each
  with who set it and the measured one. And `phone_nothreads`, a switch
  (default off): POST `/api/admin?op=phone_engine {on: true|false}` (the
  owner's, audited; anything but true or false refused with the switch's
  words), shown in Phones as "iPhones and iPads use the engine without
  threads" with who set it and its why. `tests/test_console3.py` runs both
  on a real Postgres (api3_check.mjs's phone and engine blocks).
- `the engine an iPhone or iPad starts` (`src/boot/shell.html`, nothreads):
  the page names both engines in `GODOT_CONFIG` (`engine`, and `nothreads`
  as tools/web/place_build.py placed it beside) and asks for neither in its
  markup. On iOS or iPadOS (an iPhone, iPad or iPod user agent, or a Mac's
  with `navigator.maxTouchPoints` over 1, as an iPad's Safari says it is)
  it asks `/api/plans?op=phone` first and starts the engine without threads
  while `phone_nothreads` is true, the threaded one while false, unanswered
  or past 2.5 s; every other browser starts the threaded one at once with
  no question. `window.brickworksEngine` says which (`at`, `threads`,
  `apple`, `on`, and `kept`). The first visit's `#eta` reuses that answer:
  one question. Each answer is kept (localStorage `brickworks.phoneEngine`,
  `threads` or `nothreads`, webstart13): a device that last heard off
  starts the threaded engine at once and asks all the same, where a return
  waited 1.6 s for the answer; one that last heard on waits for it. So the
  switch turned on reaches a device a visit late. The pack (as the page is
  read) and the chosen engine's wasm are fetched ahead with fetch
  (`brickworksAhead`), and Godot's loader's own `fetch(file)` of the same
  address is handed that answer once; `brickworksEngine.wasm` is the
  address. It was a `<link rel=preload as=fetch>`, which WebKit never
  matched to the loader's fetch: every Apple browser fetched both twice
  (iphonemem, 2026-11-29). The engine's script is mended at export
  (`tools/web/engine_js_fix.py`, from `tools/export.sh` for the engine
  without threads only: Chromium's start with the threaded one mended read
  1.06-1.16x in same-moment pairs both ways round, A/A 1.02)
  so Godot's `copy_to_fs` tells MEMFS it may keep the bytes it is handed
  (`{canOwn:true}`) instead of copying them: every pack and bundle file was
  in the page twice through the compile, an iPhone's height. So a buffer
  handed to `engine.copyToFS` is the file's from then on: the tabs' sync
  (`pull()`) keeps the bytes it pulls to know them for another tab's, and
  hands the engine a copy of its own (`tabs_flow` 19/19). The export
  stops if a template's copy_to_fs or MEMFS's canOwn branch reads otherwise;
  `python3 tools/minitest.py tests/test_engine_js_fix.py` runs the mended
  write in node (the file is the handed bytes) and mends each installed
  template in one place. In BOTH engines (the threaded one with
  `--threaded`) Godot's loader hands `WebAssembly.instantiateStreaming` the
  wasm's response as it was fetched (`hand_over`, speed7, 12-15): it made a
  Response of its own to count the bytes, which has no URL, and Chromium
  keeps a module's compiled code (V8's code cache, TurboFan's code for what
  ran hot) only against its response's URL, so every return compiled the
  engine again and ran the scripts' compile in Liftoff. The bar's count
  reads a clone. A returning member's Welcome back read 0.90-0.92x warm on
  a desk and a phone, fast 4G and unthrottled, in same-moment pairs
  (`load_check --member --warm`; A/A 0.98-1.04), a first visit 0.99-1.04x
  (unchanged). The test runs the loader in node: before, the module is
  compiled from a response with no address; after, from the fetched one,
  and the bar counts every byte. And the THREADED engine's shared Wasm
  memory is made at 768 MB (`reserve`, androidmem, 12-24; 512, then
  Godot's 32, where a browser will not make that in one piece), not at
  32 MB and grown through the visit (16 times in a phone's walk, to 591):
  on Android V8 has no trap handler, so each thread bounds its accesses by
  a size of its own that another thread's growth reaches only at its next
  interrupt, and two Android phones lost the studio inside malloc on
  12-23. The test makes the memory in node (32 MB before; 768 after,
  shared; 512 or 32 from a browser refusing more; a page's own
  INITIAL_MEMORY still wins) and mends each threaded template in one
  place. In a browser: a phone walk's `window.__mem.made` (the harness
  bench/results/androidmem-2026-12-24/harness/phone_mem.mjs, on an export
  served by relay_server.mjs) says initial 12288 pages and no growth.
  And in both engines
  Godot's `GodotFS.sync` is mended too (startdrops, 12-12):
  Emscripten's IDBFS failed a whole save of user:// to IndexedDB when a
  file it had listed was gone as it read it, the autosave's
  `autosave.ldr.<n>.part` renamed over the autosave in that moment (errno
  44, said as "Failed to save IDB file system: undefined", on every
  Continue and return of a signed-in builder), and the autosave it became
  waited for a later write. Now the save is made again (0.1, 0.5, 2, 5 s);
  only one still failing is said, by its error's name, errno and message,
  and each save's outcome goes to the page (`window.brickworksSaved`, kept
  in `brickworksStorage()` as saves/retried/failing), which the app reads
  (`StorageKeep.save_failing`) to say "Your browser is not keeping your
  latest changes" in the bell with the downloads while it stands
  (`Main._say_save_failing`, start_drops_probe). The test runs the save in
  node: before, one rename fails it and says undefined; after, it is saved
  on the second try, unsaid; a save failing five times is said and told.
  `personstart_flow` fails any visit whose console says "Failed to save
  IDB file system" or "add_child() failed". A first try wrapped copyToFS in the page with
  Uint8Array.prototype.slice set to subarray for the call: as small in
  WebKit, but a built-in's prototype changed at every write. Chromium's
  start in same-moment pairs (bench/results/iphonemem-2026-11-29/harness/
  pairs.sh, pairs.mjs) swings 0.74-1.28x between orders at load 60-145, so
  run both orders and pool them. Proven by `which engine each browser
  starts` (fresh profiles: the question waited for; on WebKit each of
  index.pck and index.wasm requested once) and the stand-in test in
  `bench/results/iphonemem-2026-11-29/engine_kept_test.mjs` (`node
  engine_kept_test.mjs src/boot/shell.html`: 13 checks, each engine's file
  asked for when it should be, the pack once at once, the loader's fetch
  handed the ahead one once, no preload link, what is kept; webstart13's
  version counted preload links). Memory on WebKit as an iPhone:
  `bench/results/iphonemem-2026-11-29/harness/iphone_mem.mjs` (docs/PHONE.md,
  "An iPhone's start in memory").
- `which engine each browser starts` (`tools/web/engine_choice.mjs`): six
  browsers signed out (WebKit as an iPhone 13, an iPad, an iPad that says
  it is a Mac, a Mac's Safari; Chromium as a Pixel 7 and a computer) at
  `--url`, `--expect=on` or `off`: each started the engine it should, asked
  nothing of the other, came up with no script error; `--base=<base's
  page>` holds each browser's requests to base's, each as often. Locally,
  on a tree tools/web/place_build.py placed with both engines,
  `tools/web/serve.py TREE PORT --phone-nothreads on|off --compressed
  --cached` answers op=phone as the switch would; open `/b/<sha>/index.html`.
  Passes on 2026-11-19 (nothreads-2026-11-19/choice-off, choice-on).
- `phonewarn browser flow` (`tools/web/phonewarn_flow.mjs`, preview check
  `[phonewarn]`): each warning in its case and in no other, at 1280x800,
  390x844 touch and 820x1180 touch. The gallery's largest (Wizard's Tower,
  10,101, the measured default) goes straight on at the number the site
  serves; then with `--number` (5,000) routed to the page as the owner's:
  the big-model question on the phone alone (Escape, Not now, Open it
  anyway), in view at 430x932, the 3D view unasked, the small model, the
  computer and the tablet straight on, and a press before the owner's
  number came waited on; `--owner`:
  Switches' Phones set under the small model's parts as the owner, the
  page then asking for it, put back after (never on brickworks.diy); no
  WebGL 2 (taken from the canvas) said on all three within seconds on Fast
  4G with the engine's files not finished; a phone's first visit on Fast 4G
  told how long, with how close the first estimate came in warn.json, and
  a return, the computer and the tablet told nothing; the engine's memory
  refused (WebAssembly.Memory made to throw Safari's RangeError) said on
  the phone and the computer, still said two seconds on, with no time
  given. The question, the time to wait and the console's "Kept" are each
  checked inside the screen. Passes on
  "phonewarn: N passed, 0 failed".
- `the loading page` (`src/boot/shell.html` `#boot`, bootlook and bootlook2
  2026-11-23, bootbricks 2026-11-29): our mark's shape built in its 189 real
  parts (`web/hero/mark.ldr`, the home hero's and the header turn's build),
  as the app's Best draws it: one video (`#mark`, `bootWall`) of its 14
  steps' parts coming down into place, each step's last frame held a few
  frames, then one eased turn round, its cut corner to the camera before and
  after. Made by `tools/site/boot_mark.py --frames=DIR` from one render of
  `src/dev/boot_mark_probe.gd` (StudioRender.animate, Product look, studio
  light, transparent; under `gpu`) into `web/img/boot/`: mark-dark (on black,
  `mix-blend-mode: screen`) and mark-light (on white, `multiply`), each AV1
  and H.264, and `mark.webp` whole with alpha; it writes the shell's
  `const MARK` line (each step's first and held frame, parts down, the
  turn). The page fetches one video, its theme's, in the first codec the
  browser plays; it is the progress bar: `bootWall.lay(share)` lets it play
  to the end of the step that share of the start reaches and pauses there
  on a held frame (2x more than one step behind, 3x more than three, so a
  return visit's instant files are caught up before the engine starts);
  `lay(1, true)` (app up) lays the steps left as the page fades (those
  before the last in a fifth of a second, 16x at most; the last at 1.5x)
  and turns; the video is let go 1.2 s after that frame. A video plays on while the start holds the page's thread
  (compositor; bootbricks), past what the start had reached (pre261: the
  mark whole and turning at "141 of 189"), so the engine starts only once
  the video rests on a held frame (`bootWall.holding`: the step it is in
  laid at 4x, 0.22 s at most), and from then on it plays towards the held
  frame of the step the start has reached no faster than the longest held
  stretch so far, x1.25, could carry it (still through the engine's start),
  so it moves through the app's start and is never past it; it is never sought before the app is
  up (loadcount, 2026-12-25: in Chromium a seek there lost the picture for
  good, readyState 1 and an empty stage, and a video holding a frame 300 s
  before each step showed nothing after its first seek). The share: the engine's wasm and pack are its first 0.35 as their
  bytes come (before the engine's script has come, the main pack's bytes counted from a
  copy of its answer fetched ahead, 4 MB at most, `window.brickworksAheadGot`, never the
  wasm's; then onProgress; its total the build's fileSizes, the loader's or
  summed by the page when the loader has none, `window.brickworksBar.from`
  loader/build), then the start's marks, each told to the page as it is set
  (`brickworksBootMarked`, Main._boot_mark): compiled 0.4, ready 0.42, data
  0.45, catalogue 0.55, ui look 0.62, ui bin 0.7, ui shell 0.75, ui dock or
  ui phone 0.8, ui dock filled 0.9, ui 0.95 (`window.brickworksCount`: the
  share and each mark told); the last step only once the app is up. Main
  gives the page a frame after its marks up to "ui look" (`Main._start_step`,
  web only, 80 ms of work at least between two, the engine's first frame
  inside its start not counted; the tree paused and nothing drawn from the
  first such frame until the window is made, as in the data pack's wait), so
  the count is drawn step by step; the window itself is made in one task
  after it, its marks (ui bin .. ui dock filled, ui phone) set but given no
  frame (loadcount2, 2026-12-26: a frame there laid out, drew and smoothed
  the half-made window again at each step, and laid out a right column whose
  sections and bars did not yet agree). From the app's first mark the count
  shows each step it reaches and fades out by itself when the next is more
  than a second away (`showCount`: a 1.5 s animation the compositor runs
  while a step holds the page's thread, opacity 1 to 70%, then 0;
  `brickworksCount.fadesAt` when it is half gone); the next step brings it
  back, moved (a phone's first visit's time to go, `#eta`, rests and fades
  with it: written each second, it stood at "about 40 s" through a 34 s
  compile), and "Ready" with every part at once at the app up (`bootWall.allCounted`; the steps left laid
  from the page's next frame: the app's "shown" comes from inside the task
  that draws the studio). While the engine's files come the note says their
  per cent, "Fetching parts… N.N%" (`bootPercent`, to a tenth in the page's
  language's decimal, from the first bytes, written 250 ms apart at most).
  Until the first of those bytes is counted, the count rests and "Fetching
  parts…" breathes (`data-first` on `#note`, `bootFirstBytes`: on 2 Mbps the
  first two seconds, where "0 of 189 parts" stood still).
  Before the engine's own
  start (its start and the scripts' compile, one task no page can speak in)
  the note says "Starting the studio…" and breathes (`.note.working`, an
  opacity the compositor animates; none with reduced motion), drawn a frame
  before it begins; then each step's words: "Fetching the parts catalogue…"
  or "Reading the parts catalogue…", "Laying out the studio…", "Sorting the
  bin…", "Drawing the studio…", "Ready" (en/de/fr/es); the catalogue's
  pack still coming after the compile says its MB each second. `#laid` of
  `#total` parts is never more than the share (part by part); while the
  page has its thread and through the engine's start, nor than the frame
  shown (unless the video waits on its own bytes); every part with "Ready"
  at the app up; never back. Proven by the loading count browser flow and the
  loading counter browser flow.
  Through a held stretch the video can be neither steered nor stopped, and
  pre261's rested on one frame through the engine's whole start (16-55 s on a
  phone, CPU/4). So while it rests on a step's held frame (or once it is
  where it plays towards, at the rate set), the next step's parts are laid
  over it in a loop, and where a hold catches it part way through a step
  (a loaded decoder short of the held frame when the rest's 220 ms ran out:
  phonehold2's film at load 70, still through a 51 s start), that step's
  own parts (`bootWall.next`, `#mark-next`, phonehold 2026-12-28): a
  picture of the pixels that step brings (`tools/site/boot_next.py` writes
  `web/img/boot/next-{light,dark}-K.webp` from the committed videos, K 1-13,
  ~12 KB each) comes down 7% of its height and fades, every 2.8 s, a
  transform and opacity animation the compositor runs with the page's thread
  held; it never stays, so the mark claims no step the start has not
  reached. A step's picture is fetched as the share reaches it, the rest
  as the engine starts (`fetchNext`); `bootWall.laying()` is the step laid
  now, 0 for none; stopped at the app up, a stop or a hold. With the still
  (below) the mark breathes instead through the holds (`.breathing`, opacity
  1 to 0.7 over 4 s). On a phone's first start of this engine (`#eta`'s own
  case) the time to go gives way, at the engine's start, to one line written
  once (`eta.hold`): "The first start on this phone takes about a minute."
  (or "about N minutes", "after an update" where another engine came up here
  before), worked out from the files' time and `phone_start_s`, said only
  where that comes to 40 s or more, with " Later starts are quicker." only
  where the files took 8 s or more (a later start has them); it fades in 5 s
  into the hold on the compositor's clock (taken out of the count's rest,
  with no transition: a transition begun a frame before keeps a fade-in off
  the compositor), and the page's first moment after
  a shorter hold takes it back (`eta.settle`); kept, each later step says it
  again where the start has run past it ("about 2 minutes");
  `window.brickworksEta.hold` is what it says. Reduced motion, Settings › Reduce motion (kept for this page
  as localStorage `brickworks.motion` = "reduce" by ShellPrefs, set or taken
  back at each start from what is kept, never by a shared model's visitor), data
  saving, no codec, a refused play() or a load error: the still, no video
  asked for; the count goes on. `bootWall.still` (the page faded) pauses it
  and lets the decoder go (src removed); `bootWall.hold` (a failed start, the
  model in another tab) stands it whole and still. Under it the name,
  Brickworks, in the site's type. Under that a tip (`bootTips`,
  `#tip`, `window.brickworksTips`): 41 tips, a computer's 28 (its keys and
  menus) and a touch screen's 14 (its gestures, the menus through More), every 5 s with a fade in a card of one
  height, each in en/de/fr/es through `loaderSays`, keys drawn as keys (Cmd
  for Ctrl on a Mac); waits under the pointer; a screen reader hears each
  once (aria-live polite, off for the first and for one come round again);
  the next visit starts at the next (`localStorage brickworks.tip`); when
  the start fails or the model is in another tab, the tip goes and the mark
  stops (`bootWall.hold`). The
  site's tokens, dark or light by the system or the site's kept choice
  (`brickworks.theme`); reduced motion: the still, no fade. Locally
  `tools/web/serve.py` answers `/img/boot/` from `web/img/boot/` where the
  build has none, as the deployment serves `web/` at the root. Proven by the
  loading page browser flow.
- `loading counter browser flow` (`tools/web/loadbar_flow.mjs`, local, under
  heavy; loadbar 2026-12-19): `--url=` a `serve.py DIR PORT --compressed
  --cached --site web --app /b/<sha>/index.html` of a `place_build.py`
  folder, the deployment's layout. Each load on a held line (starlink 20
  Mbps 600 ms, slow 2 Mbps 400 ms, cable; Chromium's throttling set once a
  load: set again mid-load it let the files through) at 1280 and a 390
  phone (an Android UA), cold, warm, with the site's service worker (a site
  page first, then the cache emptied) and starved (the mark's video held
  until the screen lifts, as HTTP/2 sends it behind the engine's 8 MB on a
  far line): `#laid` against time, `window.brickworksBar` (each onProgress
  current and total, `from` loader/build), the engine's files and the video
  by CDP. FAIL: no part counted before the screen lifted, a count that went
  back, or every part counted before it lifted. pre261's shell failed the
  starved case 0-then-done (the owner's #425) and every throttled cold load
  at 189 before up. `--frames`: the slow phone's cold load pictured at 25,
  50 and 75%.
- `loading count browser flow` (`tools/web/loadcount_flow.mjs`, local, under
  heavy; loadcount 2026-12-25, the owner: "it will say ... 22 of 189 parts
  ... and then it just hangs on like 22 and then just loads"): `--url=` a
  `serve.py STATIC PORT --compressed --cached --site web --app
  /b/<sha>/index.html` of a `place_build.py` folder with the export's
  web-nothreads placed beside; `--engines=threads,nothreads` (nothreads
  through the flow's own proxy, the isolation headers taken off),
  `--windows=laptop,phone` (1280x800 on Starlink's line; 390x844 touch, an
  Android agent, CPU/4 on 2 Mbps), `--cases=cold,warm`. Each visit keeps, on
  the page's clock, every change of `#laid`, the count's words and `#note`
  (and `.working`), the mark's frame (`bootWall.frame()`), Long Tasks and
  gaps between animation frames, the start's files' bytes (CDP), its marks
  and `window.brickworksCount`; writes DIR/<tag>.timeline.txt and DIR/<label>.json,
  and with `--film` films the window and cuts a picture every half second to
  the studio up and 2 s on (DIR/film/<tag>_sheetNN.png). FAIL: nothing read
  changed for over `--still` ms (1500) before the studio was up while the
  start worked (bytes came, a mark, the thread held), unless the page said
  what it was doing as the held stretch began (`.working` with words) and
  the count was in sight for no more than `--still` of it (a count in sight
  as it began is taken as in sight until its `fadesAt`, the compositor's
  fade, which no row inside a held step can see: the films show it); a count that went back,
  read 189 before the studio was up or never reached it; the mark whole
  before the studio was up, or no turn after it; a long task over `--still`
  ms before up that began with the mark neither playing, nor laying a step
  in a loop (`bootWall.laying()`), nor breathing (phonehold: pre261 failed
  every engine start); the hold's line said on a laptop or a later start, or,
  with `--film`, not in sight in the film half way between its fade-in and
  the end of the hold it was written for, read in the box the page's record
  gives it (phonehold2: phonehold's page wrote it but the count's rest,
  begun a frame before, kept its fade-in off the compositor, so it came in
  25 s late). The engine's console
  errors are said. pre261's page failed every visit (laptop warm: one 26.5 s
  task from the compile to the studio shown, the count at 141 with "Sorting
  the bin…"). `--judge=DIR/LABEL.json [--out=DIR2]` judges a run's saved
  visits again with no browser, its films where they were kept.
- `loading page browser flow` (`tools/web/bootlook_flow.mjs`, local, under
  heavy): `--dir=<build> [--base=<build>] --out=DIR [--port=11651]`, each
  served by serve.py `--compressed --cached`. Pictures at 1280x800 and
  390x844 (3x, touch) in dark and light, early, mid and late in a load held
  to 2.5 Mbps (`--kbps`), each the window (DIR/pictures/); in each load the
  theme's AV1 video with its blend, further on at each look, the still never
  asked for, the layout shifts' sum is 0 and a tip came every ~5 s with its
  card and the mark where they were. Then every tip in each language on a computer and a
  phone stepped through on `page.clock` with the engine's script held: in
  its card (on a 320 x 568 phone too), new each time, in the language, keys
  as keys, aria-live as above; under the pointer it waits; the next visit's
  first; reduced motion (the still drawn, no video asked for, nothing
  moving); with the engine held, the one video asked for and waiting at its
  first frame; the theme kept; the app up behind it with every part counted,
  the video stopped and let go, nothing moving after; its
  tab opened by link in another tab says so, its tip put away and its mark
  stopped; without WebGL 2 the trouble said, the same;
  with `--base`, no address the base did not ask but the one video. Its build need not be an
  export of its own: `python3 tools/web/shell_arm.py BASE OUT` puts this
  checkout's loading page in front of an export's engine and packs, filled
  with the values Godot put in the export's page (BASE's own shell gives
  BASE's page byte for byte, which it says), so the flow and
  start_abba.mjs's pairs time the page alone. "bootlook: N of N passed".
- `phonetruth measures` (`tools/web/phonetruth_flow.mjs`, local only, under
  heavy; `bench/results/phonetruth-2026-11-18/run_measures.sh`): the studio
  on Chromium's phone emulation, Playwright's WebKit as an iPhone 13 and 15
  (WPE on software GL; touch by `tools/web/fingers.mjs`, since WebKit has no
  CDP), and Chromium at a 4x and 6x CPU on Fast 4G: a cold first visit and
  a return, peak memory (the content process's Pss, the Wasm memory, the JS
  heap), frames turning the car and Orthanc by two fingers, and the largest
  gallery model that opens and stays; with `--steps=…,beyond`, Wizard's
  Tower 2, 3 and 5 times over (the share API's reply for `Towers000K`
  routed to the page) past the gallery's largest. `--table` writes DIR/phonetruth.md,
  docs/PHONE.md's table. `tools/web/phonewalk_flow.mjs --engine=webkit
  --device="iPhone 13"` or `--cpu=4 --net=fast4g` walks the studio by
  finger on the same.
- `the start by phase` (`tools/web/start_phases.mjs`, webstart11, local
  servers only, under heavy): two builds timed at the same moment, never in
  turn, each in a browser and a node process of its own, the launch order
  alternating per pair. `--config=desktop` (Chromium on SwiftShader, `--warm`
  adds a return), `cpu4` (CPU/4 and Fast 4G by CDP), `phone` and `iphone13`
  (Playwright's WebKit, which takes no throttle). Each phase's end and
  length from the build's own marks, never a trace: the engine's files
  (Resource Timing), the Wasm compiled and instantiated (compileStreaming
  and instantiate timed apart), the engine's own start (its Build
  configuration line), then main.gd's brickworksBoot marks (scripts, data,
  catalogue, ui, model) and the car's 61 parts drawn. The Wasm memory at
  each mark, the content process's Pss and each thread's CPU from /proc.
  DIR/phases.md is docs/PHONE.md's phase table; DIR/pairs.json every visit.
  Since webstart13 also: on an iPhone or iPad the first screen's cycles
  (BrickworksLoop's `layered` and `layers` marks) as a phase of their own;
  every growth of the heap the page's thread asked for (emscripten's resize
  wrapped: when, what it asked, the size before and after), as the memory's
  size only says which fifth-step the need fell in; `--hold=S` keeps each
  visit S s past working and reads its memory again; the frames from the
  window built to working (how many, their own time, the longest); when the
  engine's wasm was asked for and the shell's `op=phone` answered; and
  which engine the page chose (`brickworksEngine`: threads, apple). A URL
  may be a deployment, so live is timed beside a build at the same moments;
  a protected preview is let in by `BW_BYPASS` (from `.env`'s
  `VERCEL_BYPASS`: without it every visit timed Vercel's login page).
  Its Chromium keeps its HTTP cache under the parts mirror's routes
  (`launchPersistentContext(dir, { keepCache: true })`, page_routes.mjs
  `pageRoute(..., { keepCache })`): before webstart14 every return fetched
  the engine and its pack again (CDP `fromDiskCache` false), which a
  visitor's never does, and 5 s of a desktop return was that.
  Since webstart14, `--from=/` has the first visit come from the home page,
  read `--from-wait` ms (10000) first, as Start building's does, its
  `data-studio-ahead` at the click in the table.

  ```sh
  set -a; . ./.env; set +a
  python3 tools/web/serve.py SNAP_A 10711 --parts assets/generated/parts --delay 0 --accounts --compressed --cached
  python3 tools/web/serve.py SNAP_B 10712 --parts assets/generated/parts --delay 0 --accounts --compressed --cached
  heavy node tools/web/start_phases.mjs --urls=http://127.0.0.1:10711/index.html,http://127.0.0.1:10712/index.html \
    --labels=base,after --config=cpu4 --pairs=5 --out=DIR
  # live, a first visit and a return, held 30 s past working:
  heavy node tools/web/start_phases.mjs --urls=https://brickworks.diy/app --labels=live \
    --config=iphone13 --pairs=3 --warm --hold=30 --out=DIR
  ```
- `announcements` (`api/_announce.js`, `/admin#announcements/…` drawn by
  `web/admin-announce.js`, asked only once the section opens;
  `supabase/announce.sql`, then `supabase/announce2.sql`; docs/ANNOUNCE.md):
  the owner tells the site's
  people something. A title, plain words and an optional link (a page
  here or https) for everyone, a plan, the beta's testers, people who
  signed up since a day, people who published, or one person by handle;
  previewed as their page and menu will draw it (`web/notice-view.js` in a
  shadow root with the site's styles) with its reach now; sent only by the
  owner's press on the words' hash and the version seen (changed words
  409; two presses one send; an edit unschedules); at most the day's most
  (two until set; a test one's counted per deployment); one row each, who
  it reached fixed as it goes as rows of `announcement_to` written by the
  send's own statement (reach is their count; `recipients` stays empty),
  read by account through `notification_rows`; the console's list reads
  only `announcement_counts`; edited (marked edited) or withdrawn (out of
  every list). Barred accounts are in no audience but one person, and never
  mailed. Email only to those who chose news in Settings before it went
  (off until chosen): Resend's batch of 100, at most one request every
  1.1 s and never within 1.5 s of a sign-in code, at most the news mails a
  day the owner sets under the section's News by email (200 until set,
  counted inside the take), stopped until the next UTC day by a quota 429
  (the console says why), with List-Unsubscribe and List-Unsubscribe-Post,
  the footer address when set, and a link in the words to
  `/api/people?op=news_unsubscribe` (GET to Settings, whose Unsubscribe
  button posts; the POST itself unsubscribes), its token signed with
  `NEWS_UNSUB_SECRET` (the old key's still verify; no mail without it).
  The cron `/api/plans/announce-due` at 8, 23, 38 and 53 past each hour
  sends what is due only as pressed, then its mail; a send already gone is
  skipped quietly; off brickworks.diy it sends only test ones and mails
  nobody. On a preview or `?tests=1` only the checks' accounts at
  resend.dev are reached and nobody is mailed. Before the file the section
  says so, its buttons are off and Settings hides news. Proven by
  `python3 tools/minitest.py tests/test_announce.py` (both files in a
  Postgres of its own, a mocked Resend) and the announce browser flow; the
  SQL on the project rolled back by `node tools/apply_sql.mjs
  supabase/announce.sql --dry --try=tools/announce_try.sql` and
  `supabase/announce2.sql --dry --try=tools/announce2_try.sql`; at 50,000
  people by the review's `bench/results/anreview-2026-11-18/tools/attack.mjs
  --scale=50000` (rows under 3 ms, the list under 50 ms).
- `an announcement on a person's Notifications` (`web/notice-view.js`, for
  `web/notifications.js` and the console's preview): a group of its own,
  `#announcement-N`, named by its title, "From Brickworks" (", edited"
  when it was), its words as plain lines, its link (this site's, or https
  opened outside); counted on the avatar and in the account menu; opened
  it is read, its link followed it is clicked (`notifications_read`
  `{announcement, clicked}`). Proven by the announce browser flow.
- `announce browser flow` (`tools/web/announce_flow.mjs`, preview check
  `[announce]`, run alone: it sets a notice and turns the day's most down):
  never on brickworks.diy. The gate on every announce op; before
  announce.sql the section's line, its buttons off and Settings' news
  hidden; after it, a throwaway Ann turns news on in Settings (off until
  then, kept across a reload) and Bea leaves it off; the owner sets the
  day's most to 3, writes one for Ann by handle (its preview by the site's
  own styles, "Reaches 1 person", every control named, Tab alone to Review
  and send), Review shows it, Enter twice on Send now sends once (one row,
  reach 1); Ann's avatar counts it, her Notifications show it unread with
  its words, following its link counts read and clicked; edited for
  everyone, her page says edited; one scheduled for tomorrow then changed
  is a draft; at a most of 1 Send now is refused in words and it stays a
  draft; withdrawn, gone from her page; Write and Sent at 1280, 390 and
  430x932 in light and dark with nothing sideways and every control named;
  the console's first screen never asks admin-announce.js; the notice with
  an end hidden by Ann is never drawn, not for a moment, in her browser
  that showed it before nor in a phone that never did, each told by
  `feed_count` with no notice request of its own; Bea still sees it, the
  Banner tab says its end; cleared after, throwaways deleted. Locally
  before the files: `node --env-file=<only SUPABASE_URL, the two keys and
  MASTER_EMAIL> tools/web/relay_server.mjs PORT --hold=announce`
  (`tools/web/announce_stand_in.mjs`: both files in a Postgres of this
  machine's own; restart it between runs; never the whole .env, and the
  flow refuses this machine's server without the hold). Passes on
  "announce: all ok".
- `the one mail template` (`api/_mail_template.js`, docs/ANNOUNCE.md § One
  template): every mail the site sends is drawn here: the mark
  (`web/mail-mark.png`, make_icons from web/icon.svg) and name over the
  site's white card, one yellow button, a foot with why it came,
  Unsubscribe where it is news, the postal address and brickworks.diy;
  tables in a 600 px column (Outlook's fixed width in its conditional),
  dark rules for prefers-color-scheme and Outlook.com's `[data-ogsc]`, a
  hidden preheader, a plain part from the same blocks. The sign-in code
  (otp.js `letterOf`: big, alone in its box), beta and feedback
  (`framedMail`), news (`announceMail`), the comment and report digests,
  the owner's notifications with their code and alarm, the sign-in
  notices and the canary's alarm. Proven by `python3 tools/minitest.py
  tests/test_mail_desk.py` (its template checks run without Postgres) and
  by eye: `heavy node tools/web/mail_shots.mjs --out=DIR` (every kind at
  1280 and 390, light and dark, a contact sheet; `--mock=FILE` draws a
  console page around a fragment). A test send of each kind to Resend's
  test inbox only: `bench/results/mailer1-2026-12-09/sends/sends.mjs`.
- `the owner's mail desk` (`web/admin-announce.js` Write tab,
  `api/_mail_desk.js`, `supabase/mail_desk.sql`; docs/ADMIN.md § The mail
  desk): People you pick (found by name, handle or email; at most 500;
  barred never; the checks' pool finds only its own), the reach line with
  those who chose news apart and the one-line rule, the email's blocks
  (heading, paragraph with `**bold**` and `[words](link)`, button,
  picture by site path or upload to `mail-pictures`, model by its link,
  divider; moved and taken out), the preview of the server's exact HTML
  (`announce_mail_view`, POST, not audited) at its true sizes, the
  desktop's 600 px column beside a 375 px phone, never scaled, light or
  dark; news by email refused (409) with no postal address set under
  Settings, said first on the desk and in Review; Send me a test (`announce_test`: the owner's own address
  only, [Test], the same words once an hour), and on Sent each mail's
  delivered, opened, clicked, bounced from `mail_events`
  (`announce_mail_stats`). The design is in the press's hash; one with
  none hashes as before. Before mail_desk.sql a draft keeps as before and
  a design or a pick is refused in words. Proven by `python3
  tools/minitest.py tests/test_mail_desk.py` (the ops against the file in
  a Postgres of its own), `node tools/apply_sql.mjs supabase/mail_desk.sql
  --dry --try=tools/mail_desk_try.sql` on the project rolled back, and the
  mail desk browser flow.
- `mail desk browser flow` (`tools/web/mail_desk_flow.mjs`, local only:
  preview_checks.sh says why): over `relay_server.mjs PORT --hold=announce`
  started with only SUPABASE_URL, the two keys and
  `MASTER_EMAIL=delivered+...@resend.dev` (never the owner's), PG_MODULE,
  PG_BIN and a made-up NEWS_UNSUB_SECRET; run `heavy node
  --env-file=<the same> tools/web/mail_desk_flow.mjs
  --url=http://127.0.0.1:PORT --out=DIR`. A throwaway chooses news, is
  found by her address and picked; the email designed, a model read from
  the gallery, a block moved and one taken out; the preview's subject,
  blocks, bold and card, Dark drawing the dark card, the desktop frame 624
  px with its 600 px card and the phone's 375, neither scaled, side by side
  at 1440, a paragraph's marks clean in the plain part; kept and opened again with her chip and every block; Send me a
  test to the owner's own address only; Review and Send now to the one
  picked, on Sent "1 picked"; pictures at 1280 and 390 light and dark,
  nothing sideways, every control named. Passes on "mail_desk: all ok".
- `a mail's picture from the site` (`GET /mail/p/<hash>.<ext>`,
  deploy.sh's route to api/people.js `mail_picture`): an uploaded mail
  picture from the public `mail-pictures` bucket, served from the site so
  the mail shows only the site's own pictures, kept a year (its name is
  its bytes' hash). Proven by tests/test_mail_desk.py.
- `this week's Monday draft` (`api/_weekly.js`, `GET
  /api/plans/weekly-draft` with CRON_SECRET: Vercel's cron, Mondays 06:07
  UTC, and /admin#site's Run now; docs/ADMIN.md § This week): the week's
  builds listed in the gallery, shown only with their own picture (at most
  four, not work in progress, never the share card web/share.png by its
  SHA-256, api/_weekly.js STAND_IN, nor a flat fill under DRAWN_BYTES), the rest counted on the one button
  ("See every new build, and N more"); a model card's picture and name are
  its link, no button (api/_mail_template.js); the open challenge's
  entries (only above 0; else "is open for entries"), this week's of them
  and the days left to enter; Talk's threads begun that week that somebody
  answered, most replies first (else New in Talk, else nothing); two
  buttons in all; read only, from the live pool alone in production
  (`tools/weekly_live_check.mjs`, by hand, never in the suite: the live
  database asked as the cron asks it, read only, failing on any build,
  thread or challenge marked test or made at resend.dev; `--pool=tests`
  shows it failing; run before the first Monday draft and after any change
  to the letter's sources); drafted under /admin#announcements in the desk's template to
  `{kind: "news"}` (supabase/weekly.sql: only those whose news is on),
  made by "This week's draft, <Monday>" so a second run that week makes
  none; a quiet week drafts nothing; a source that fails is left out and
  named. It never sends: the owner's Send does. Proven by `python3
  tools/minitest.py tests/test_weekly.py` (the draft from a made-up week;
  then against the files in a Postgres of its own: the audience before and
  after weekly.sql, the cron once a week, the desk's email, the press
  reaching only those who asked), and `node tools/apply_sql.mjs
  supabase/weekly.sql --dry --try=tools/weekly_try.sql` on the project
  rolled back. In a browser, with pictures of the box at sign-up, the
  draft in the desk and the mail at 390: `tools/web/weekly_flow.mjs`
  (local only) over `relay_server.mjs PORT --hold=announce` started with
  only SUPABASE_URL, the two keys, `MASTER_EMAIL=delivered+...@resend.dev`,
  a made-up CRON_SECRET and NEWS_UNSUB_SECRET, PG_MODULE, PG_BIN (and
  RESEND_API_KEY for the one test to Resend's test inbox); run `heavy node
  --env-file=<the same> tools/web/weekly_flow.mjs --url=http://127.0.0.1:PORT
  --out=DIR`, passing on "weekly: all ok".
- `news asked at sign-up` (`web/sign-in.js` askAge, `#age-news`; the
  app's door `src/ui/sign_in_gate.gd`, control `age_news`, and
  `Account.choose_news`): beside the age question, a new account's box
  "Tell me about challenges and new builds, once a week", unticked until
  ticked; ticked, `POST /api/people?op=news {news: true}` once the age
  answer lets them in (13 or over), never for an account the answer ends;
  hidden for an orangecheck address. Settings › Email shows it as News
  from Brickworks; every news mail's one-click unsubscribe turns it off.
  Proven by tests/test_weekly.py (one who ticked is in the news audience,
  one who did not is not) and by eye at 390 and 1280, light and dark.
- `Resend's webhook set up` (`tools/web/resend_webhook.sh`): run once a
  release with `?op=mail_event` is live, with the full-access key of the
  Resend team that sends brickworks.diy's mail as `RESEND_ADMIN_KEY` in the
  shell (shared by the team's other products: never in a deployment). It
  checks the team holds brickworks.diy and that live takes the op (404 "takes
  no mail events" or 401), makes the webhook to
  `https://brickworks.diy/api/otp?op=mail_event` for sent, delivered,
  delayed, bounced, complained, failed and suppressed (or finds it), and puts
  its signing secret in Vercel's production env and .env; `--check` only
  reads, `--redeploy` redeploys production so it reads it at once.
- `directory` (`api/_directory.js`): what the list, a model's page and
  publishing share — `KINDS` (the same ids, in the same order, as
  `src/net/model_kinds.gd`), `LICENCES`, `SIZES`, `SORTS`; the edge's
  cleaning of a description, tags, a kind and a licence; `listQuery` and
  `searchWords`; `cardOf`; `partFacts` (`./_part_facts.json` in a deployment,
  worked out from `assets/generated/catalogue.json` in a checkout by the same
  `derivePartFacts`; a number LDraw moved, 3648 to 3648b, counts as its new
  one); `looksLikePerson` and `visitorKey`; and `siteChrome`, the site's
  header and footer taken from `web/gallery.html` (`./_site.html` in a
  deployment, a footer of its own with the notice if neither is there), so
  a page made by a function is a page of the site and changes when the
  site's do.
- `model kinds` (`src/net/model_kinds.gd`): `ModelKinds.KINDS` and
  `guess_from(name, tags, about)`, the Share panel's first guess at a kind,
  read with the design loop's vocabularies (`Style.GROUP_WORDS`,
  `Style.TRAITS`) as whole words (`SubjectWords`). The name's subject first,
  the words before what it carries ("with", "and", "carrying", ...), then
  the description's, then any kind the three name, the narrow before the
  broad: a mechanism, space, castles and fantasy, vehicles, architecture,
  town, robots, nature, and figures and art last. Figures came before
  vehicles, so a car tagged "minifigure" was filed under Figures and
  characters (docs5). `tools/probe.sh model_kinds_probe [-- --sets=FILE]`:
  phrases, the three boxes, and the gallery fixture (41 of 50 as their
  makers chose, none filed a figure or art its maker did not call one; 32
  before, smalls1).
- `part facts` (`tools/web/part_facts.mjs`): writes the Technic parts and
  the parts that make a model move (gears, worms, differentials, motors,
  actuators, chain links, pneumatics; never a "~" sub-part or a sticker)
  from the catalogue; `tools/package_api.sh` writes it once, with the owned
  facts below, and puts it beside every function as `_part_facts.json`, and
  fails the deploy if the catalogue gives fewer than 500 and 50.
- `function packaging` (`tools/package_api.sh`): `OUT [--export=DIR]
  [--stand-in] [ROUTE...]`, the serverless functions exactly as
  `deploy.sh` ships them (deploy.sh calls it), each route's folder with every
  shared module, `_part_facts.json` (every one, as rel-m285 gave it to
  `/api/share` alone and `/api/collection`'s and `/api/admin`'s counted 4073
  as 4073, not 6141: lb2check M2) and what each route reads; then
  `tools/web/packaged_facts.mjs OUT ROUTE...` imports each packaged
  function's own `_owned.js` from its folder and fails, naming the route,
  unless it reads the catalogue's parts, moves and plain colours ("packaged
  facts: N functions each read 23142 parts, 1161 moved ..."). Run by
  `tests/test_packaged_facts.py` (ci_gate): the routes whose imports reach
  `_owned.js` (collection, admin, share) packaged and read, 4073/256 read as
  6141/0, and one packaged without the file failing the check. Everything
  but `_part_facts.json` packages byte for byte as the loop it replaced
  (bench/results/lbfix3-2026-11-11/pack_diff.log).
- `list load test` (`tools/web/list_load.mjs`): N requests to the list (200 by
  default, 10 at a time), each a question a person could ask, timed; passes
  with no errors and nine in ten within `--most-ms` (2500).
- `gallery page` (`web/gallery.html`, `web/gallery.js`): `/gallery`, its
  `.html` redirecting to it as every page's does (`deploy.sh`'s page loop; the
  local relay maps `/gallery` itself). Since U3 (docs/SOCIAL.md, 2026-10-22)
  the work first: the title and a search (`#q`, asked 200 ms after typing
  stops, at once on Enter; "/" from anywhere but a field focuses it,
  site357) on one line; the tabs `#tabs [data-tab]` Top · New
  · Following (Following only signed in and once the list says `following:
  true`) · Builds · Collections · Sets, one `aria-current`, each switched
  in place (browse, 2026-11-02, `web/gallery.js`: no new document, the
  address put with `history.pushState`, Back and Forward to the tab and
  where it was scrolled, `html[data-tab]` and `data-browse` `asking`,
  `ready` or `broken`; the models' list `web/models.js`; the search asks
  the tab it is on and keeps its words from tab to tab; the bar of filters
  shows only the tab's own, `[data-list]`); Top over `#window` (All time, This month, This
  week: `window=month` or `week`, offered when the list sends `windows`), at the tabs' end,
  and under 600 px in `#filters` (counted there, and let go of by Clear the filters) so
  the tabs have their row to themselves; the kinds as
  `#kinds button.pill[data-kind]`, one `aria-pressed`, a row that scrolls
  inside itself, beside `#filters` in `#toolbar`, the bar of filters that
  stays under the header over the whole list (`data-stuck` once the tabs
  have gone under it; on Builds, where it holds only a line, it scrolls away); `#filters` (a `.more-menu` whose summary says how many are on)
  holding the order (Top builds, Newest, Most liked, Most built, Most remixed,
  Parts I own signed in; never Most viewed), Size, `#made` (Hand-built, With the
  assistant: offered when the list sends `mades`), Has instructions, Technic,
  Tested only, and Clear the filters; in `#chips` each that is on (a tag,
  an order, a size, made, a box ticked) a pill to take off, and Clear all
  from two. Then the
  cards (`web/card.js`, `like: true`), two to a row under 600 px, three to
  900, four above (the owner, 2026-10-29); on the front (Top, all time,
  nothing asked, page 1) this week's pick first and the shelves after the
  first twelve places (`ui:the gallery's front shelves`, each a
  `.scroller-head` over a `.models.scroller`; Today in the gallery in a
  lit panel). A
  card's heart likes it from the card, signed in, at once
  (`POST /api/people?op=like`), and asks to sign in when not. Paged by the
  site's one pager (`ui:a list's pages`): nothing comes by itself; Show
  more puts the next page after these (asked ahead once it nears the
  screen, a press while it comes kept: #81), the count "Showing models
  1–48", the numbered links; the shelves' cards are lazy; the address keeps
  the question and the last page shown
  (`/gallery?q=castle&kind=space&sort=newest&page=3`), put back with
  `replaceState`, so it can be sent, and opens that page alone with Show
  earlier over it; Back from a card puts its pages back and the card where
  it was (`data-back` its id or `lost`). States: `#empty` (nothing listed,
  with Open the app), `#nothing` (nothing matches, with Clear), `#quiet`
  (Following with nobody, or a quiet week, with its way back), `#broken`
  (with Retry). `data-gallery` on `<html>` is `asking`, `ready` or
  `broken`, `data-pages` the last page shown. An address asking
  what the list does not know gets the whole gallery and its address put
  right; an answer to an older question is thrown away. `tests=1` asks the
  list with test models in on every question. Before `supabase/gallery_tabs.sql`
  is applied `api/share.js` answers from `directory_models` and refuses
  `window`, `following` and `made` in words (400); after, from
  `gallery_models`, its cards carrying `comments`.
- `gallery browser flow` (`tools/web/gallery_flow.mjs`, preview check
  `[gallery]`): below.
- `a list's pages` (`web/pager.js`, site.css `.pager`, site357 2026-10-30):
  the one pager every list has: `/gallery`, `/library`, `/u/<handle>`'s
  Models and Likes, `/c/<id>`, `/collections` and `/challenge`'s two groups
  (`?hand-page=N`, `?assistant-page=N`). Pages of 24; under the list the
  count, Show more (`a.pager-more`, never by itself) and the numbered
  links (`ol.pager-pages`, real links); over a page opened at `?page=N`,
  Show earlier (`[data-pager-earlier]`). `pagerHtml` draws the same markup
  on the server (`api/_pager.js` passes `web/pager.js` through; a
  deployment copies it beside each function, `tools/deploy.sh`) and in
  the browser; a server page's `nav[data-source="page"]` reads its next
  page's own HTML, and its head links the pages either side. After a
  press the keyboard is on the first new card and `[data-pager-said]`
  says "24 more models"; Back restores the pages and the card
  (`history.state.pagers`). Not on shelves. Feed and notifications take it
  with site359. The kit page (`/_kit`) shows it.
- `paging browser flow` (`tools/web/paging_flow.mjs`, site357): the pager
  on two lists, the LDraw library (drawn from JSON) and a person's models
  (drawn by the server, `--profile=/u/brickworks`, 49 in the live
  database): page 1's count, Show more and numbers, nothing by itself at
  the foot; Show more from the keyboard (48 cards, `?page=2`, the keyboard
  on card 25, "24 more ..."); a press while page 3 is held 1.5 s kept
  (skeletons meanwhile, #81); `?page=3` opened afresh with Show earlier,
  and Show more and Next naming page 4 only where there is one (on the
  last page Show more has no href: `web/pager.js`, pagerend);
  Back from card 31 with an unload listener (no back-forward cache) puts
  the pages and the card back within 100 px; page 1's number a real link;
  at 390 one row of numbers, Previous and Next as arrows.

  ```sh
  node --env-file=.env tools/web/relay_server.mjs 8890 &
  node tools/web/paging_flow.mjs --url=http://127.0.0.1:8890 --out=DIR
  BW_BYPASS=$VERCEL_BYPASS node tools/web/paging_flow.mjs --url=<preview> --out=DIR
  ```

  Proves it when it ends "paging_flow: all passed" (locally 2026-10-30:
  the library's 1,575 sets in 66 pages, /u/brickworks's 49 in 3).
- `the gallery's card as a photograph` (`src/render/card_photo.gd`, cardlook
  2026-11-23): a publish sends the card (`thumb`, `/m/<id>.webp`, what the
  gallery, the home feed and every card show) as the cut-out, as before;
  once it has answered the Share panel draws the card as a photograph
  (`SharePanel._card_after`) and puts it on the link with `POST
  /api/share?op=card&id=X {thumb, kind}`, so the publish waits for nothing
  new. Path traced on photoreal10's measured desk in daylight
  (`CardPhoto.LOOK`) where rays are traced, framed from the way the view
  looks, 960 x 720 made 480 x 360, opaque; in a browser the same desk
  frames averaged under the studio's lights (`CardPhoto.RASTER`); a phone
  (`Phone.on()`) keeps the cut-out; drawn 1.8 s at most (`MOST_MS`: a traced
  one keeps its samples, at least 16; a frames-averaged one is given up).
  None is put when the model changed or was published again while it was
  drawn. op=card is the owner's own link only (403 another's, 404 none or
  unpublished, 415 not a WebP, 401 signed out), counts no publish, makes no
  version, and keeps `card_kind`/`card_at` (`supabase/card_kind.sql`; before
  it is applied the card is put all the same). Check: `card_after_probe`
  (windowed, the real panel against a stand-in server: the cut-out sent,
  then one opaque 480 x 360 op=card after the answer, none after a part
  moved), and `node --env-file=.env tools/web/cardput_check.mjs
  --url=http://127.0.0.1:11781 [--dir=CARDS] [--sweep]` against a local
  relay with throwaway accounts. `tools/web/card_sweep.mjs` draws every
  listed model's card not yet traced (card_kind not 'traced', or card_at
  before updated_at) on the box's GPU, newest first, each .mpd read once
  into `bench/results/card_sweep/`, and puts each with the secret key; the
  lead runs it after card_kind.sql, then daily. The bench:
  `src/dev/card_probe.gd` and `tools/bench/cardlook.py` (sheet, judge,
  cards); `tools/web/gallery_seed.mjs --cards` put the house's 49.
- `card probe` (`src/dev/card_probe.gd`): each house model (1-19 from
  `seeds.json`, 20-49 from `ldraw_library.json`) opened and turned as its
  seed says, then its old card (the cut-out, `<n>_old.png`) and CardPhoto's
  (`<n>_<look>.png`, one per look in `--looks`) and the times in
  `times.json`. Under `gpu`, as the command above; every line `ok`.
- `card judge` (`tools/bench/cardlook.py`): `sheet` puts each model's old
  card on both themes' picture grounds beside each look; `judge` asks the
  blind judge (`tools/bench/judge.py`, on the subscription) which of the two
  looks more like a photograph of the real model, both orders. The bar
  (docs/PLAN.md row 4): the new card chosen in both orders for at least 15
  of 20 models. bench/results/cardlook-2026-11-23 has the sheets and the
  verdicts.
- `seed the gallery` (`src/dev/gallery_seed.gd`, `tools/web/gallery_seed.mjs`):
  the project's own showcase models, listed by the project's account
  (`gallery@brickworks.diy`, signed in as the tests are) so the gallery is not
  empty on day one. The Godot half opens each file in the real app and
  publishes it through the real Share panel (Show who made it: Brickworks;
  List it in the gallery ticked) into a `SharedModels` that keeps the body —
  so the pictures are the panel's own; the node half publishes those bodies to a
  deployment's `/api/share`, updating at its link any model that account
  already shares under the same title. The list is
  `tools/web/gallery_seeds/seeds.json`, beside the files that are not in
  `models/`: each model's file, title, what its page says (a sentence or two,
  its tags, its kind, its licence, CC BY 4.0 for all) and, for two, the way
  the view is turned for its picture (`turn`, [yaw, pitch] in degrees: the
  tower from lower down, the car from its front). The Godot half types them
  into the panel's own boxes and menus and checks each body says them, with
  a 480 x 252 card picture. Seeded 2026-10-13: Wizard's Tower
  (`models/orthanc.ldr`) and A castle, from one sentence
  (`models/castle.ldr`), A barn owl and A sports car, and its driver (the
  homepage's renders), A three-core heavy-lift rocket and A small modular
  corner shop (the bench's best, 2026-10-12); re-seeded the same day with
  their words, kinds, licences and card pictures, and Orrery of the Sun and
  eight planets (`models/orrery.ldr`) added, first in the gallery since it
  was listed last (an update keeps its listing time). Titles carry no
  licensed name (films, books, brands): the tower is Wizard's Tower on every
  public page, and since the re-seed its file's figures are named as the
  app's are, not as the book's. A fixed model goes up as its link's next
  version: run the Godot half on a list of just that one (entries copied
  from seeds.json, which carries the ai-designed tag the seven were given
  live, since the panel sends tags every time) and the node half updates it,
  sending the entry's `note` (what changed, shown with the version) and the
  panel's own Tested finding; `--dry` first says `would update <id>`, which
  proves the account is the house's. Republished 2026-10-23 (m158's files):
  the castle and the orrery, each version 2, Tested, 2,497 and 502 parts,
  version 1 kept at `/m/<id>/v/1`. The Godot half waits for the app's own
  sign-in check to give up before it signs the panel in: since that check
  asks again (2026-10-20) its answer signed the panel out after the first
  model. Twelve more seeded 2026-10-24 (seed211), after the seven in
  seeds.json, their files beside them: each designed on the subscription
  by the app's own designer (`--ask-claude-code`), then its steps put in an
  order a person can follow (nothing put down before what holds it, hidden
  behind what is built, or hanging past what its studs hold), a part printed
  here put back as its real part, a colour no part was made in changed, and
  Tested by the panel: 37 to 678 parts across nine kinds. The site lists six
  models an hour from one account (`may_list`, `supabase/gallery.sql`), so
  more than six go up as node-half runs an hour apart, each on a DIR of at
  most six bodies; a seventh is refused 429 and nothing of it is kept.
  The scripts that made them are `tools/house_models/` (each says how in its
  header): `design.sh` (one design on the plan), `finish.sh` (`flatten.py`
  then the step fixer `fixsteps.gd`, which derives an id-naming copy of the
  Tested check from `src/assembly/tested.gd` as it runs), `colours.py
  --check`, `drop.py`, `tested_check.gd`, `preview.sh` (the Godot half and
  each body's Tested finding), `house_listing.mjs` and `compare.py` (the
  read-only before and after) and `live_shot.mjs`. Proved 2026-10-24: the
  committed `finish.sh --steps` on the tractor's design wrote the file the
  published tractor was made from, line for line, and `tested_check.gd` on
  the twelve seed files said TESTED for each. Four of the older seven went
  up as version 2 on 2026-10-24 (house227), Tested: Wizard's Tower as
  `models/orthanc.ldr` stands, and the barn owl, the rocket and the corner
  shop fixed by hand into `models/` (their originals gone from
  `tools/web/gallery_seeds/`). `fixsteps.gd` now names every part of the
  whole test's findings by its line (each pair that passes into the other,
  each loose piece with all its parts), and when a part is hidden even
  beside what holds it, the parts in front of it wait for it (the shop's
  wall studs). The sports car followed as its version 2, Tested
  (`models/sports_car.ldr`; its sub-model original stays in
  `tools/web/gallery_seeds/` for the step count probe): each fender was a
  brick body over a wheel with nothing under it, and now sits a stud in and
  a plate up on the chassis brick, over the hood's grille tiles and the
  rear deck's black slopes it replaced; its floor bricks go in first, so no
  step tips. The shelf from the LDraw library (gallery261, 2026-10-25):
  `tools/house_models/ldraw_shelf.py --table` writes
  `tools/web/gallery_seeds/ldraw_library.json` from the library's index and
  every FILE section of each `vendor/omr/files` model (one person, one
  licence, CCAL 2.0 or CC BY 4.0, under 250 KB, or it stops), each entry
  with its `credit` {by, licence, page}, shared by Brickworks as
  "LEGO® set 6080 King's Castle" under `cc-by-2.0` or `cc-by-4.0`; the
  Godot half keeps the credit in the file as the Library does
  (`store.credit`) and says the licence the panel's menu lacks in the body
  (the server keeps the Library's licence in any case).
  The node half's `--only=A-B` sends a slice of DIR (six an hour, twenty a
  day), and `--collection="From the LDraw library"` puts each in the house's
  public collection of that name, made when it has none. Needs
  `supabase/modelled_by.sql` applied first.
  Since 2026-11-30 it publishes only bodies the showcase gate passed (below).
- `showcase gate` (`api/_showcase.js`, which `tools/web/showcase_gate.mjs`
  passes through, `docs/showcase/GATE.txt`,
  `docs/showcase/BAR.md`, `tools/bench/showcase_gate.py`): the owner, 11-30,
  "make sure the new builds you share dont suck". `owner_publish.mjs --dir`
  and `gallery_seed.mjs` (not `--cards`) refuse a DIR with any body whose
  LDraw text's sha256 has no PASS line in GATE.txt: `REFUSED ...`, exit 3,
  before any key or the network is asked. Since roofbuild (12-07, the owner:
  "the roofs don't physically work") the same file needs an `AUDIT PASS
  <sha256> ...` line too, written by `godot --headless --path . --script
  src/dev/roof_audit.gd -- --gate FILE` (the newest AUDIT line for a file
  counts), and owner_publish refuses a body, or `--list` a newest version,
  whose Tested did not pass whole, stands, parts and steps (`refusedByTested`;
  tests/test_showcase_gate.py, tests/test_gatefix.py). A PASS line is written only after
  `python3 tools/bench/showcase_gate.py judge --ours HERO.png --refs
  bench/results/showcase-2026-11-30/refs/SUBJECT --key K --kind "WORDS"
  --trials 6` earns a tier and the lead looked at hero, side and back. Two
  tiers (gatefix): LISTED, `PASS` (its share in a shuffled lineup with real
  fan MOCs, official sets and a twin of one >= refs' share - the twins' gap,
  and above every official set, CREDITS.txt's "official set" lines, in most
  trials) and FEATURED, `PASS FEATURED` (that and the judge's "front page"
  yes in at least half the trials); the tool prints `K: PASS FEATURED ...`,
  `K: PASS ...` or `K: FAIL ...; why` and keeps `tier` in verdict.json.
  Nothing else lists a build of the house's: the weekly quick build's cron
  publishes its entries and stacks unlisted, and `tools/showcase.py publish`
  its draft. Featuring: the site (`api/_showcase.js` reading the GATE.txt
  `tools/package_api.sh` puts beside each function as `_gate.txt`) never
  makes a build of the house's or BrickManBill's that another did not model
  (`modelled_by`) the week's pick, today's featured model or the first build
  of For you, nor the Try it card's model, unless its link's last line is
  `PASS FEATURED` or `OWN <link> (<account>): why` (the owner's own builds,
  put first on their merits). Its card says `gate: "listed"|"featured"`;
  the featured cron passes the rest over (`runFeatures` `held`), the
  shelves drop them (falling back to the worked-out pick),
  `/api/admin?op=pick` refuses one with 422 and why in words, and
  `tools/web/home_shelf.mjs` (the first posts a deploy bakes, from the
  deployment before it) marks each card from this checkout's GATE.txt.
  `owner_publish.mjs --handle=NAME --unlist=ID` takes a model out of
  the gallery through the Share panel's update path (its newest file,
  pictures, card and Tested sent again with listed false: one version more,
  its words, tags, licence and moves kept); `--list=ID` lists it again,
  refused without a PASS line for its newest file (no way round). Check:
  `python3 tools/minitest.py tests/test_showcase_gate.py tests/test_gatefix.py`
  (refusals, exit codes, GATE.txt well formed; the cron, showcase.py and
  `--list` on stubs; tiers; the featured cron, the shelves and the feed);
  `supabase/prompt_list_listed.sql` dry run (the week's counts are listed
  entries only); an unlist read back from `shared_models`
  (listed false, published, has_image/has_thumb, newest version Tested).
  The 2026-11-30 audit failed 30 of the 31 builds we had made public, and
  every one of the 31 was unlisted. The tractor passes the share bar but was
  unlisted under the first rule, which also asked for "front page" yes.
  bench/results/showcase-2026-11-30/PUBLISHED.txt has every undo.
- `shared model page and card`: `/m/<id>` and `/m/<id>/embed`, rendered by
  `api/share.js` (above) and routed by `deploy.sh` before the catch-all, so the
  app's isolation headers and CSP are not put on them. Since the directory
  (2026-10-13) `/m/<id>` is the model's own page, a page of the site (its
  stylesheet, header and footer, `siteChrome`; `web/directory.css` for what only
  it has). Since U4 (2026-10-22) the picture (a link into the viewer) leads,
  with a column beside it on a laptop that stays on screen as the page
  scrolls (`.side`, sticky) and under it on a phone: the name, the designer
  (`.shared-by`: avatar, name and @handle linking to /u/, Follow), Build it
  (`.actions a.cta`, `/app?view=<id>&build`: the step player at step 1) and
  Open in Brickworks, the action bar
  (below), then facts as pills (Tested first, parts, steps and whether they
  are its builder's, Technic, Moves, views, when it was listed, its version
  and remixes as links), and what it was remixed from while that is listed
  ("a model shared by link" when not); its builds, versions,
  what its owner wrote (escaped, its lines kept), its tags (each a link to
  `/gallery?tag=`), its kind (in the crumbs, a link to `/gallery?kind=`), its
  licence in words with whom to credit and the licence's own page, and its
  remix tree (the line it came from, eight back at most, and the listed
  models made from it as small cards, with how many more are shared by link
  only). A canonical link and the description in its card. Its policy lets it
  load the site's stylesheet and talk to its own origin and nothing else.
  `web/share-page.js` is its one script: it counts the view once a day in
  this browser (`localStorage` `brickworks.seen`), and when a reload finds the
  viewer's mark in the history (`main._set_address` puts
  `{brickworksViewer: id}` there with `/m/<id>`) it `location.replace`s back
  to the viewer, so a phone whose tab reloaded mid-build is not left on the
  page. A link taken down answers 410 "This model is no longer shared" and
  names nothing; one that never was, 404 (both pages of the site too). The
  card is a picture and a View in 3D that opens the link in a tab. Until the
  page's picture is drawn its frame says "Loading its picture…" (`.picture
  .waiting`, the card's no-picture face), and one that fails is asked again
  twice (`web/model-page.js` `startPicture`) before it says "No picture": the
  first view right after publishing was a blank grey frame (walk180 S2).
  `model_page_flow` holds the picture (and fails it once) at 390 and 1280,
  light and dark (`picture_waiting_*.png`, `picture_came_*.png`).
- `shared model viewer` (`src/ui/share_view.gd`, `main._enter_view`,
  `_view_shared`; `src/net/shared_models.gd`): `/app?view=<id>` — the app's page
  itself since 2026-10-12, query and all, so the address bar keeps it (`?copy=`
  likewise) — which the shell hands the app as `--view=<id>`
  (checked against `^[A-Za-z0-9]{10}$` before anything uses it). The same app,
  read-only, no second renderer: one GET of `/api/share?id=` — made by the
  page itself the moment it loads (`src/boot/shell.html`,
  `window.brickworksSharePrefetch`, 2026-10-17), while the engine downloads
  and starts, and taken by `SharedModels.fetch` (on a preview it came 2.4 s
  after the engine's first frame when the app asked) — (asked again, up
  to three times, when nothing at all comes back: on a preview a viewer said
  "Could not reach Brickworks" once in four runs, and the same link opened at
  the next try), the model opened
  through `ModelStore.open_text` (made parts and prints built from the file),
  the parts fetched, then the timeline (`StepsBar`) at the finished model,
  whose Next and Back (and the arrow keys) outline the step's new parts and
  turn and frame the view on them as the step player draws that page
  (`main._light_step`, `StepsBar.stepped`; any other move lets them go;
  walk180 W4, `viewer_steps_probe`); a bar
  along the top with the name, part count and author, Steps, Booklet (in a
  browser, the booklet in a tab of its own to read: `booklet_to("tab")`, never
  the studio Print's hidden frame, reds7), Parts list
  and Open in Brickworks; the part under the pointer outlined in blue and named
  beside it (`_view_hover`, the lattice ray, skipping parts the timeline hides);
  the address put back to `/m/<id>`; a remix's about line ends "· remixed from
  X", and a click on it opens X's link (`view_remixed_from` in the controls,
  `about` and `remixed_from` in `view`). **No sign-in** (no gate) and **no write
  path**: `Shell.can` runs only `Shell.LOOKING` (views, fit, timeline, parts
  list, instructions, full screen, website, about), the mouse goes to
  `_view_input` (a left drag turns the view, Shift slides it; on a part that
  moves, once its joints are read, it moves it: `play in a shared model`) and
  the keys to `_looking_key` (F, Home, End, Space, arrows, 0–7, B, P, Esc),
  `ModelStore.read_only` makes its one writer refuse (autosave, Save, Save as),
  `CustomParts.keeps` off builds carried parts for the visit only,
  `ShellPrefs.frozen` neither reads nor writes the visitor's layout,
  `Account.keeps` off never reads, renews or writes their session, and the
  connector never starts; the builder's bars, panels, toolbar, status bar and
  key strip are hidden. The parts list (`InventoryPanel`) now has BrickLink and
  Rebrickable buttons of its own (`shop_wanted`, also in the builder), since a
  viewer has no File menu. Open in Brickworks goes to `/app?copy=<id>` — see
  [account](account.md). A link taken down or wrong: a card saying so with Go
  to Brickworks. Published to the page as `window.brickworksShare` (`viewing`,
  `read_only`, `keeps`, `view` {state, name, author, parts, title, says,
  hover}, `steps` [shown, total], `parts_open`, `panel`, `title`), with the
  bar's, the timeline's (`steps_*`) and the parts list's (`parts_*`) controls
  in `brickworksControls`. **Not interactive inside somebody else's page**:
  the threaded engine needs cross-origin isolation, which an iframe in a page
  that did not ask for it cannot have — so the app opens in a tab, and the
  embed's picture turns the model in 3D in the frame with the page's 3D view
  (`web/start3d.js`, `/viewer3d.js`; see `the embed in 3D`).
- `build it step player` (`src/ui/build_mode.gd`, `main._enter_build`,
  `_build_go`, `_leave_build`): **Build it**, first and yellow on the viewer's
  bar, turns the viewer into a step player for building the model with real
  bricks, on a phone, a tablet or the desktop. The whole window: along the top
  Close, "Step 3 of 24" (a callout's steps as the timeline says them, "Step 12
  of 40 · Window (2x), 1 of 3") and a progress bar; the model between the bars,
  what earlier steps built drawn **faded** (`BrickWorld.set_faded`: washed pale
  and still solid — x-ray's 4% ghosts left the new parts floating) and the
  step's new parts in their own colours with a yellow outline; along the
  bottom the step's parts on a pale card, a picture and "2x" each, and a Back
  and a bigger red Next. Page 0 is the finished model, "Ready to build", with
  Start; Next past the last step (Finish) is Close. Sized in points, not
  interface units (a phone has ~1.85 units to the point): Next and Back 60 pt
  tall, the step at 24 pt. A swipe across either bar turns the page (left is
  Next) and never turns the model; on the model one finger turns it and two
  pinch, as `CadCamera` already did — `_view_input` now leaves a finger's
  emulated click alone, which turned the view a second time. Keys: Right,
  Space, Page Down, Enter are Next; Left, Page Up, Backspace Back; Home the
  cover, End the last step; Esc Close. Each page opens on the view the booklet
  draws it from, the booklet page's whole turn (APP_UX5 buildturn,
  2026-11-06; `BuildSteps.view` gives `from`, `up` and `turn`): an author's
  ROTSTEP with its roll (`BookletLooks.turn_at`), and in a model without
  one, a step whose parts go on from below seen turned over from under, as
  the booklet draws it (BookletMaker's `OVER_TURN`; which way each brick
  goes on asked of its own `_stud_way` on a dry maker, through `Later`,
  never a copy). That is worked out a little a frame while the model is
  looked at (`BuildSteps.work_out_turns`, from `main._turn_pages_over`: the
  castle's 400 pages in about 2 s, no frame past 60 ms; the parts' exact
  shapes read on a worker first, `main._shapes_off_frame`, where there are
  threads: asked on the frames, 8808-1's viewer read 30 there,
  watched_frames_probe), never in a page's
  view; a page shown before its turn is known is upright until it is, then
  turns (`turned_over`). The camera looks
  from the turn with the turn's up (`CadCamera.look_from(direction, up)`
  turns the turntable by a frame, `is_turned`, `upright`, `aim` carries it
  as `frame`); a drag turns the view about the model's turned up, Next goes
  to the next page's own turn, Close (or letting go of the timeline) puts
  the model upright. While it is turned the lights and the sky turn with it
  (`main._turn_with_view`), so the underside is lit as a top is, and the
  floor and a scenery baseplate (`BrickWorld.batches_only_of`) stand aside,
  as the booklet draws no floor. Otherwise front unless the new parts are
  hidden from there and the back shows them, decided per page; framed between
  the bars (`CadCamera.seen` is the player's free rect while it is up), close
  round the new parts when they are under a fifth of the model across. The
  page is kept per link on the device — `localStorage["brickworks.build.<id>"]`
  = `{"page", "building"}`, the one thing the viewer writes, and only in the
  browser (this run only on the desktop) — so a link opened again goes
  straight back to the step it was on. The steps are the timeline's
  (`StepsBar.steps`); since they break ties by the order parts stand in, the
  viewer opens a link a second time once every part has arrived, so the parts
  stand in the file's order and step 12 is the same step 12 after a reload.
  Published as `brickworksShare.build` (`open`, `page`, `last`, `caption`,
  `note`, `told`, `lots`, `pictures`, `next`, `points` of the buttons,
  `caption_points`, `faded`, `fresh`, `shown`, `from`); controls `build_next`,
  `build_back`, `build_close`, `build_parts`, `build_top`, `build_bottom`, and
  `view_build` (the bar's, or on a window under 1,040 points a big yellow
  Build it over the model, above the timeline: where the timeline's top is or
  will be, from its first frame, so it never moves as the timeline comes once
  the steps are worked out; it rose 46 px then, and a tap meant for it landed
  on the timeline, `builds_flow --first-told`, 2026-10-26). `brickworksState.told_ms` and
  `told_most_ms` say what publishing all this to the page costs a frame,
  twice a second. **A page turn** (2026-10-17) changes the step's parts,
  not the model: a page is a count of the build order (`BuildSteps.order`,
  `count`, shown by `BrickWorld.reveal_upto` with the timeline's own order
  and key when the pages are its steps, so the world the timeline laid out
  is laid out for the player and the cover costs nothing), and only the
  bricks whose fading changes are faded or not (`BuildSteps.fading(from,
  to)`: the two pages' own parts and those of the pages between), each
  written into the buffer its batch was written with and the batch handed
  that buffer again (`BrickWorld.set_faded_in_order`; `_write_in_order`
  packs it and keeps it — a slot written in place is never drawn in a
  browser). It asked every brick whether it was shown and faded and wrote
  every batch holding one that changed again whole: on 4,000 parts on a
  phone slowed four times, 90 to 500 ms a turn and 1.4 s to the last page;
  the turn's own work is now 2 to 10 ms (`turn_last`). A tap on or within
  16 points of the progress bar goes to the step under it (`page_wanted`,
  control `build_progress`; the bar keeps its size, so every picture of a
  step is as it was). Build it tapped while the steps are still being
  worked out is taken up when they are (`_build_wanted`; it did nothing).
  `brickworksShare.build` also has `turn_last`, `turn_frames` (the rest of
  the turn's frame) and `told_laps` (what telling the page cost, piece by
  piece), and the page hears which frame drew a page
  (`window.brickworksBuildDrawn`). **The parts' pictures** along the bottom
  are asked for once the page is drawn (`BuildMode._watch_after_this_frame`)
  and drawn ahead while the page is left alone (`main._draw_ahead`: once the
  page's own are in and a second has passed, the next three pages' parts and
  then every other page's, a stage's worth (`PartThumbnails.STAGES`) at a
  time, each part in a colour once, kept by `PartThumbnails`): drawn only
  when a page asked, a picture took seconds behind the turn on a slowed
  phone, and pictures of the player showed blank tiles. `pictures_ms` in
  `brickworksShare.build`, and `window.brickworksPicturesDrawn` = [page,
  when] the frame every picture of the page is in. Not done: the author's own steps (`0 STEP`, item 1
  of docs/COMPETITIVE.md) are not kept yet, so these are always
  `Instructions.plan`'s; the parts are fetched for the whole model before
  the first page, not page by page; a link shared before steps were carried
  (`SharedPages`, below) still has them worked out on the phone (9 to 12 s
  after the first frame for 1,000 parts slowed four times, 75 to 135 s for
  4,000). The grab's twice-a-second search for handles stalled turns on
  4,000 parts by 180 to 460 ms (found by `share_steps_flow --trace`, in the
  nodes' processing, not Main's); the viewer stops the grab
  (`_grab_drag.set_process(false)`), and the stability weigh, and tells the
  lattice of the parts after the model is up (`ModelStore.lattice_later`,
  `register_later`). Left: on a box at load 30 to 50 a turn's frame now and
  then waits hundreds of ms to seconds inside WebGL calls on SwiftShader
  (the part pictures' fence, the outline's window-sized passes, step 30's
  7,000 calls), however little the app did (see the share steps flow
  below). **A part at a time** (APP_UX4 partbypart, 2026-11-05; BUF3D
  builds so on a phone): under the card, beside the step's words, a choice
  of two, **One part** and **Whole step** (`build_one_part`,
  `build_whole_step`, `BuildMode.choose_by_part`), kept on the device
  (`localStorage["brickworks.build.by_part"]` = "1" or "0"; this run only on
  the desktop). Whole step is where a person starts, as the booklet shows a
  step. One part puts the page down a part at a time (`main._build_part`):
  the part alone in its colours and outlined, everything already on faded,
  the step's later parts not there; its picture on the card with "3 of 8 in
  this step" under it and its name and colour beside. Next (the button, a
  swipe, Right/Space) puts the next part down and from the step's last goes
  to the next step's first (`_build_next`); Back takes one part off, from a
  step's first to the step before finished, at its last (`_build_back`); End
  is the last step's last part. A page that puts a finished sub-assembly on
  puts it down first, whole, then its loose parts. The camera is framed when
  the page changes, never for a part, so a view turned by hand stays. The
  page reached is kept as before (a part is not: a phone that slept comes
  back to the step's first part). Every target of the player is 44 points
  or more each way: Close, Back, Next, the two halves of the choice, the
  comments count and Go to step (the count and Go to step were 38 and 40).
  `brickworksShare.build` adds `by_part`, `part`, `parts`, `part_count` and
  `targets` (each tappable control's size in points). `partbypart_probe`
  (390 x 844) and `partbypart_tablet_probe` (1024 x 768), on the racer's
  first step of five parts, do it with taps and a swipe, reading what the
  world draws: each tap exactly one part in full colour, in its own colour,
  the one before pale. **Build along** (APP_UX12 unit 7 buildalong,
  2026-11-30; `src/ui/build_voice.gd`, `BuildMode.speak_page`,
  `main._build_light`, `main._build_view_tapped`): each page Next or Back
  turns to is said in the app's language (`BuildVoice.words_for`: "Step 3
  of 12", the step's own note, then up to three lots as "2 × Brick 2 x 4,
  Red" and "And 2 more."; sizes said "2 by 4"). On the web this goes
  through the browser's speechSynthesis from a bridge of its own
  (`window.brickworksVoice`, its voice matched to "de-DE", "fr-FR" or
  "es-ES"; iOS is unlocked by the first touch; `window.brickworksSpoken`
  logs each ask with `asked`/`started`). On the desktop it uses
  `DisplayServer.tts_speak` (project setting
  `audio/general/text_to_speech`) when a voice for the language exists. No
  voice: no speaker and nothing said. Under `--script` nothing is said out
  loud: `BuildVoice.heard` keeps it, with when. The speaker (`build_sound`,
  44 points, beside the comments count) is kept per device
  (`localStorage["brickworks.build.voice"]` "0"/"1"; this run only on the
  desktop), on to begin with. Off cancels what is being said and says
  nothing more. The parts card's pictures (`build_lot_N`) tick a lot off on
  a tap, a green check with the tile faded; the first lot not ticked is lit
  with a blue ring (`SelectionOutline.LIT`) and the line round its bricks
  in the view (`BuildSteps.bricks_of`, drawn by the hover outline, which
  Build it has no other use for, over the step's yellow). The ticks start
  again with each page. A tap on the model, not on a panel and not a drag,
  is Next, except on the last page. `page_state().along` = `sound_offered`,
  `sound`, `spoken`, `spoken_at`, `ticks` [{part, colour, count, ticked}],
  `lit`. `buildalong_probe` (390 x 844 by a finger, 1280 x 800 by the
  mouse) checks this on five sets (below).
- `where does this part go` (`src/ui/part_step.gd`, `BuildMode._ask_photo`,
  `main._build_place`, APP_UX11 partstep, 2026-11-22): **Where does this
  go?**, first on the row under the parts card (a camera alone where the
  column is under 520 points, its words beside it wider), a fingertip each
  way. The first press says where the photo goes in the parts bin's own
  words (`Brickognize.TERMS`: Brickognize, a third party, may keep and
  train on it, personal non-commercial use, only the photo and never the
  model, nothing until a photo is chosen), agreed once for the bin and Build
  mode alike (`ShellPrefs` `photo_told`); cancelled, nothing is asked for
  or sent. A photo (the camera on a touch screen, a file on the desktop,
  `PickImage`) goes to Brickognize as the bin's does; its guesses are read
  against the pages' own new parts (`PartStep.place` over
  `BuildSteps.added`): the parts this model has first (a part in hand comes
  from the set's pile; matched by the part made now, the plain part of a
  print and BrickLink's number), the top three offered; the colour the
  model has nearest to the one the photo shows (Brickognize's colour,
  mapped by `PartLibrary.by_bricklink`; the one colour where there is one);
  and the first step at or after the page the builder asked from (the steps
  before it built) that places it. The player goes there with only the
  part's place outlined (`_build_outline`), or, a part at a time, at that
  part itself (`BuildSteps.part_of`); the step is framed below the card
  (`free_rect`). A card under the top bar names the part and colour with
  its picture, says "It goes in at step 12, the first of 3 steps that place
  it; the others: 18 and 25", lists each step as a button (built ones
  dimmed), "Not it?" the other guesses the model has, and Back to step N.
  Every step built: "Every step that places it is built: 4 and 9. It may be
  a spare", the page left. None the model has, or a failure (offline, busy,
  garbled): said on the card, the page left. Hidden in a build party.
  `brickworksShare.build.partstep` {shown, title, where, steps, others,
  back, step, part, colour, options, photo_ms, home}; on the web
  `window.brickworksPartStep` = [page, photo_ms, performance.now()].
  Over MCP, `edit_steps` with `picture_data=` (base64 or a data: URI) or
  `picture_url=`: refused with the terms, nothing sent, until `agreed=true`
  (or the bin's agreement), then in 1 call the top three (the model's parts
  first) and every step that places it, the first from `from=` marked.
  `partstep_probe` (390 x 844; `PROBE_SIZE=1024x768` for the words)
  drives all of it with taps against a stub on port 10830;
  `partstep_bench` measures 30 photos (car and 10179: 10 renders dressed as
  a phone's photo, 5 of Brickognize's own pictures, each) against the real
  Brickognize, mid-build, through `BuildMode.identify`.
- `show your build` (`src/ui/make_card.gd`, `main._post_make`,
  `main._ask_make_sign_in`, makes, 2026-11-23): the last step of Build it
  (Next onto it, `_build_go` ending) and the viewer's timeline stepped onto
  its end (`stepped_to_end`) each show a `MakeCard` (`BuildMode.make` under
  the top bar, or under the part card; `ShareView.make` above the timeline
  or a phone's big Build it): "14 people have built it" (the finish's own
  answer, else the link's count) and **Show your build**, red as Next, a
  fingertip each way; the designer's own model (`?op=photos` owner) says
  **Add a photo of your build**; three of theirs on it and the card says so.
  It opens `PickImage` (`undecoded`: the camera on a touch screen, a file
  elsewhere); the bytes are read on a worker (`MakeCard.read`: JPEG, PNG,
  WebP or BMP by their first bytes, else "That is not a JPEG, a PNG or a
  WebP photo."; under 120 px a side refused; shown upright from the Exif
  orientation as api/_photo.js stands it). A line about it (140 characters
  at most, refused in words, never cut) and **Post**: `?op=photo_start`
  {model, type, size}, the original file PUT to the signed URL (a BMP or a
  file over 8 MB as a JPEG of at most 1,600 px), `?op=photo` {ticket,
  words}; then "Posted: on the model's page" with its link
  (`#photo-<id>`); the server strips the metadata and makes the 480 px copy
  (api/_builds.js) and the designer hears by the `photo` notification.
  Refused at the start (under 13, `may_act`'s limit, three on a model):
  the server's words, nothing sent; no answer to the keep: "look there
  before you post it again" with the page's link. Signed out, Post asks for
  the sign-in in place (`SignInGate` with `purpose` "Sign in to post your
  build", over the step player, **Not now**); signed in, "Signed in: press
  Post to post your photo." with the photo and words as they were. On the
  web the card's photo is kept in sessionStorage (`brickworks.make.<id>`)
  while the gate is up, so orangecheck's round trip (and a reload) brings it
  back (`_bring_back_make`), the step player reopened at its kept page.
  Close or Finish at the end hands the card to the viewer's (`adopt`).
  `brickworksShare.build.make` and `.view.make` are `MakeCard.card_state()`
  {shown, state, count, offer, said, posted, url, words, photo, type, size,
  read_ms, presses, own, left, builds}; `build.make_said` counts the posts,
  sign-ins, starts, sends and keeps; controls `make_show`, `make_words`,
  `make_post`, `make_another`, `make_page`, and `signin_not_now` on the
  gate. `makes_probe` (1280 x 800 and `PROBE_SIZE=390x844`) drives it with
  clicks against a FakeShared; `makes_flow.mjs` with taps at 390 and clicks
  at 1280 against a local relay, throwaway accounts.
- `build party` (`src/net/build_party.gd`, APP_UX5 buildparty, 2026-11-06):
  **Build together** on a shared link's viewer (beside Build it on the bar;
  on a phone a pill over the big Build it, `view_together`) opens a card:
  an optional name, **Start a build** (`party_start`) gives a four-letter
  code ("Code: K7Q2"; no vowels, no 0/O/1/I), and the others, on the same
  link, type it and **Join** (`party_code`, `party_join`); a link with
  `?party=CODE` opens the card with it typed. No account. Up to four phones;
  the one that started presses **Start building: N phones** (`party_deal`)
  and every phone's Build it opens on its own share at once, a part at a
  time (`BuildMode.party_by_part`, not kept as the device's choice). The
  deal (`BuildParty.shares_of`, worked out on each phone from the steps and
  N alone): sub-assemblies whole and the main build, the biggest cut at the
  step that halves it while there are fewer than N, then biggest first to
  the phone with fewest parts; shares numbered by first step.
  `steps_for`: a phone's own steps renumbered, then the joining step with
  everyone else's parts outlined. Along the top every phone in its colour,
  "Mia 4 of 9", "Leo (you) is done", "Ana has left" (`build_party` row).
  Done first, a phone waits on its last page ("Your part is built",
  "Waiting for Mia: 7 of 12", Next held); when all are done each is shown
  "Put it together". Close mid-build gives Back to building and Leave the
  build; the code is kept, and Join again gives back the seat, the share and
  the page and part. The server: `api/together.js` `?op=party_start`,
  `party_join`, `party_send` (one word: `{deal}`, `{at}`, `{left}`),
  `party_poll` (waits up to 15 s), on together.sql's tables under the
  link owner's account (title `party:<link>`, 24 h, 40 live a link); phones
  are random ids the others never see (`who` = a hash). The phone's id, name
  and last code per link in `localStorage["brickworks.party"]`.
  `brickworksShare.view.party` (card: `title`, `seats`, `code_typed`,
  `targets`) and `brickworksShare.build.party` (`on`, `waiting`, `joining`,
  `chips`, `next_held`), `build.party_share` (the dealt brick ids) and
  `build.party_state`.
- `build pages` (`src/assembly/build_steps.gd`): what each page shows —
  `shown`, `fresh`, `faded`, `lots` (by part and colour via `Inventory.key_of`,
  the most first), `caption`, `note` ("Build this on the side", "Put them on",
  "hold this one in place"), `view` — and `recall`/`remember` for the kept
  page, which reads a stored value of the wrong shape as none. A part at a
  time, `parts(page)` (each part it adds, after the sub-assembly it puts on)
  and `shown`, `fresh`, `faded`, `count`, `standing`, `fading` and `lots`
  with a part (0, the page whole, as before); `count(page, part)` is a count
  of the same order, so a part is shown by `BrickWorld.reveal_upto` and
  `set_faded_in_order` as a page is.
- `steps carried with a shared model` (`src/net/shared_pages.gd`,
  `SharedPages`, 2026-10-17): the Share panel works the model's build steps
  out once ("Working out its steps for the link…") and writes them at the end
  of the text it publishes: `0 !BRICKWORKS PAGES {v, model, order, parts,
  mode, steps}` and a `0 !BRICKWORKS PAGE {i, n, b, …}` line a step, every
  field of `Instructions.Step` with bricks as their place in the order the
  viewer puts the text down. They are worked out on a world of their own put
  down as `ModelStore.open_text` puts a file down (flattened, Studio parts,
  unmirrored, resolved, the known parts in turn, lifted alike), by the same
  `Instructions.plan_paced`. The viewer (`main._view_shared`) reads them with
  `SharedPages.read` and starts the timeline from them (`StepsBar.start_from`)
  only when `model` (the text's lines trimmed, blanks and these lines left
  out, SHA-256) and `order` (the parts and colours in the order it put them
  down) match, and works them out as before otherwise — an old link, a
  model edited since, a catalogue that differs. No server or database
  change: api/share.js takes them as LDraw meta lines; a file over 1.9 MB
  with them goes without. `brickworksShare.carried` says which, and
  `window.brickworksStepsReady` when the steps were in. A kept source file
  drops them on save (`ModelStore._without_app_lines`). Proved by
  `src/dev/share_pages_probe.gd` (below) and the share steps flow.
- `versions of a shared model` (`supabase/versions.sql`, `api/_versions.js`,
  `api/share.js`, 2026-10-18; **not applied to the live project yet**, the
  owner applies it at release, before the deploy): publishing a link again
  makes its next version and keeps the one before. Table `share_versions`
  (`model` → `shared_models(id)` on delete cascade, `n`, `at`, `note` 1 to
  280, `parts`, `steps`, `bytes`, `has_image`, `changes` jsonb, `first_changed`,
  `remixed_from_version`; primary key `(model, n)`; row security on, no grant
  to `anon` or `authenticated`: only the server; **applied to the live project
  2026-10-18** with `tools/apply_sql.mjs`, dry-run first, 7 rows), and a version 1 for every
  model published when it is applied. The newest's files stay `<id>.mpd` and
  `<id>.png`; an older one's are `<id>.v<n>.mpd` and `<id>.v<n>.png`, renamed
  when a newer one takes the link (the sweep keys by what is before the first
  dot, so it keeps them while the model is published). What changed is
  worked out by `changesBetween` from the two files, never typed: the parts
  by part and colour; and, when both carry their steps (`SharedPages`) and
  the server's own flattening of each file (`partsOf`, as `LdrModel.flatten`)
  gives the same parts in the same order the steps were counted in (the
  `order` SHA-256), the steps added, taken out and changed, the steps the
  added and removed parts are in, and `first_changed`. A file without
  carried steps has its parts compared and `first_changed` 1 if any changed.
  `saidOf` says it short ("Version 2: 2 parts added and 2 removed in step
  3."). `GET ?id=X[&v=N]` answers `version`, `newest` and `versions` (the
  newest hundred: `n`, `at`, `note`, `said`, `first_changed`, `url`);
  `/m/X/v/N` (`?op=page&v=N`) is an older one's page — "An older version",
  its own picture (`/m/X/v/N.png`), counts and viewer (`/app?view=X&v=N`),
  noindex, canonical the link — and the link's page has a Versions section
  (what changed, the owner's note, "Steps 1–2 are as they were", part by
  part, the others). POST takes `note` and `remixed_from_version`; the
  answer has `version`, `said`, `changes`, `first_changed`. A version counts
  as a publish (`may_publish`). Unpublish deletes every version's files and
  rows. **`tools/deploy.sh` has no route for `/m/<id>/v/<n>` yet** (the
  relay server has). Until it does, Vercel passes a query on through the
  `/m/<id>` route (the gallery's `/m/<id>.webp?v=` relies on it), so
  `/m/<id>?v=<n>` should reach the same page; not yet tried on a
  deployment. The app: the Share panel's What changed? (for a model with a link;
  `brickworksShare.panel.note`, `version`, `said`); the viewer's version line
  (`view.version`, `newest`, `version_line`) and, for a place kept on another
  version where a step at or before it changed (`BuildSteps.changed_since`),
  "This model changed from step J since you were on step K" with Build from
  step J and Keep step K (`view.place_says`, `view_build_from`), and in the
  step player "This model changed from step J." with Go to step J
  (`build.changed`, `build_changed_go`); the kept place has its version
  (`brickworks.build.<id>` = `{page, building, version}`); a copy keeps the
  version it came from (`0 !BRICKWORKS REMIX_VERSION n`) and its page says
  "Remixed from X, version N".
- `content security policy`: every page may connect only to itself, Anthropic,
  Wikimedia, the parts store's origin (from `PARTS_URL`) and the sign-in
  service's (from `SUPABASE_URL`, named on its own since 2026-10-11: it was
  reachable only because the parts store is in the same project); the page's
  one inline script is allowed by a hash computed at deploy, which is why
  `web/admin.html` loads `admin.js` rather than carrying a script; `unsafe-eval`
  stays for Godot's JavaScript bridge. The defence for a key held in a browser
  is that it has nowhere else to go. `assistant_flow.mjs` and
  `account_flow.mjs` fail on any refusal in the console.
- `signed in, in every browser flow`: `tools/web/browser.mjs` gives each
  context a session of the test account, minted on the test side
  (`tools/web/session.mjs`, needs `.env` sourced), so `check.mjs`, `fit_check`,
  `assistant_flow`, `connector_flow` and the rest drive the builder rather than
  the sign-in screen. `deploy.sh` sources `.env`, so its checks are signed in.
  Pages of the site that are not the app launch with `{ signedOut: true }`.
- `instant scrolls, in every browser flow` (flowscroll, 2026-11-07): the site
  scrolls smoothly (`web/site.css`), so a flow that scrolled and then measured
  read the page on its way (model_page_flow's frame at -808 px). Every context
  `launch()` makes gets `instantScroll` (`tools/web/browser.mjs`: a constructed
  sheet, `scroll-behavior: auto !important`, in every document and frame), and
  a script that opens its own browser and scrolls (`compare_media`'s persistent
  context) calls it itself. Not the browser's reduced motion, which also stops
  /compare's clips that `site_check` plays. `tests/test_flow_scroll.py` fails a
  script under `tools/` that scrolls a page in a browser it opened without it,
  and reads where a page is the moment after scrollTo, scrollIntoView, a #part
  jump and a row's scrollLeft in contexts from `launch()` and `instantScroll`
  (and, without either, still on its way). Proved: site_lang_flow's `screens()`
  read 0 then 685 of 900 px 200 ms after its scroll on pre261, 900 with it.
- `which build this is`: the deploy writes `version.json` (commit, UTC time)
  beside the build, and the Help panel finds it beside the engine
  (`GODOT_CONFIG.executable`), not beside the page — at `/app` the page is not
  in the build's directory — and shows "This build: <commit>, updated
  <local time>". The owner, looking at the live site, could not tell when it had
  last been deployed. Desktop builds say "Development build".
- `fits the page at every density`: the layout stretches to the canvas
  (`canvas_items`, expand), device pixels and all, so `Main._match_screen_density`
  adds nothing on a wide window; below `ROOMY` it sizes the interface from the
  window in points (about 720 x 480 units). It multiplied by the device ratio
  too, and at 2x the toolbar ran off at "He…" with the assistant off the page.
  `tools/web/fit_check.mjs` opens 1x, 2x and 3x desktops, a small laptop window
  and a phone both ways and requires every published control (the toolbar's
  Clear included) on the page; the deploy runs its `--quick` pair. On the
  phones it asks for Clear and both panels' rails (`parts_rail`,
  `assistant_rail`, published from 2026-10-11): it asked only for New and
  Save while the one-row toolbar pushed Clear and the assistant's rail off
  every phone. A drawer is sized in the interface's units, not points: in
  points a phone is 390 across where it shows about 720 units, and both
  drawers were cut off down their right edge. It also samples the model's part
  of the window at each size (`window.brickworksLayout`, building's `docked
  panels`): nothing over it but the view cube, and at 1100 x 700, 1280 x 720,
  1400 x 900 and 1440 x 900 at 2x and 3x the model keeps 60% of the width,
  with the assistant's key field and both rails on the page (a first visit
  there shows the assistant). The deploy's `--quick` set is 1400 x 900 at 2x,
  1100 x 700 and the phone. A page whose app never publishes its controls
  within `START_MS` (5 minutes, arrival_check's budget; `--start=<s>`) is
  its own failure, "the app did not start in N s (load L)", and fit_check
  exits 2 when that is the only kind, which `deploy.sh` reports as not
  starting rather than not fitting: a production deploy failed at load 80
  with nothing on the page at one size, reported as every control "not
  shown". Each size that started says how long it took ("up in N s").
  Proved on a local export at load 30 to 45 (2026-10-13): `--quick` passes,
  each size up in 17 to 25 s; `--quick --throttle=30 --start=120` (each
  page's CPU slowed by Chromium's `Emulation.setCPUThrottlingRate`) says
  "the app did not start in 120 s (load 46)" at every size and exits 2. A browser flow after a control in the folded
  column calls `openColumnFor(page, name)` (`tools/web/browser.mjs`), which
  clicks that column's rail as a person would, by `brickworksState.columns`.
- `start scale probe` (`src/dev/start_scale_probe.gd`, windowed, in the suite):
  `tools/probe.sh start_scale_probe` starts the app in a 4200 x 2700 window
  laid out as a browser at 3x, then in a 2800 x 1800 one at 2x in a run of its
  own, both 1400 x 900 in points (`--ratio=N` starts one alone in the window
  given; `Room.device_ratio`, `Main.scaled_as_web`): each built and its first frame drawn within 180 s, drawn at the ratio's density
  with the theme's follower (`BwTheme.Smoother`) at it, no error said on the
  way, and the density taken to 1x and back with none either. rel-m403's
  preview never started at 2x or 3x (startfix, 12-07): lookrules2's
  `BwTheme.centre_words` moved a button face's two margins one at a time with
  its signals live, so the follower re-entered with the face half moved and
  moved it again until the page's stack ran out (a local export: "RangeError:
  Maximum call stack size exceeded" after the "catalogue" mark, the boot page
  at "Sorting the bin…"); headless runs have no follower and every window was
  1x, so only the preview found it. On that merge this probe fails with the
  debug build's "Stack overflow".
- `settle guard` (`src/ui/settle_guard.gd`, on in every debug run of
  `src/main.tscn`, so in every probe; off in a release build): counts, per
  frame, each control's `resized`, `minimum_size_changed`, `sort_children` and
  `theme_changed`, and each time it enters the tree. A frame past a ceiling
  (100 of one signal; a theme change whose call re-entered itself on the
  stack, or 5,000 without; entered 3 times, so re-parented twice) prints one
  line, `LAYOUT LOOP: <control> heard <signal> N times in one frame (frame F):
  in|re-entering <script.function>; the stack ...; heard by ...`: the script's
  call on the stack, or for the engine's own deferred calls (a sort, a size
  update) the script methods hearing the busiest controls, deferred ones
  first. `tools/probe.sh` fails a run that printed it and
  `tools/probe_watch.py` ends the run at once (its frame may never end), in
  the watchdog's words. Three layout loops reached releases on 12-07/08
  (centre_words through the theme's follower at 2x and 3x, ModelBar's fit,
  Main._place_tool_column on a sideways tablet), each found only by a
  release's browser flow or by hand. `SettleGuard.measuring = true` counts
  without a line (`layout_settle_probe --measure`).
- `layout settle probe` (`src/dev/layout_settle_probe.gd`, windowed, in the
  suite): `tools/probe.sh layout_settle_probe` lays the studio out as a
  browser (`Main.scaled_as_web`, `Room.device_ratio`) in a 2880 x 2532 window
  and, in each state (signed out; signed in, told who, her face; each tools'
  panel open; Car, Boat and House in tabs; six tabs; Simple; each side panel
  folded), sizes it 1440 to 760 and back in steps of 24 units (the phone's
  10, under the History chevron's width, ModelBar's old flip band) at 1x and then
  2x, 900 down; then a tablet by finger at 1024 x 768 (900 to 1194, turned
  upright and back) and a phone at 3x at 390 x 844 (360 to 430, turned on its
  side) in runs of their own. Every frame must settle under the guard, and
  each sweep ends with 30 frames in a row with no layout signal. `--layout=`,
  `--states=`, `--ratios=`, `--step=` narrow it; `--measure` prints the most
  one control heard in a frame without failing. Each of the three loops,
  reverted in a scratch commit, fails it naming its function
  (bench/results/layoutloop-2026-12-08).
- `browser check`: `tools/web/check.mjs` loads the real URL in real Chromium and
  waits for the canvas to show something other than the loading colour.
- `the parts bucket's copy for checks` (`tools/web/storage_mirror.mjs`): every
  browser a script under tools/web starts (browser.mjs imports it) reads the
  parts bucket from `~/.cache/brickworks-storage/` (`BW_STORAGE_MIRROR=DIR`;
  `=off` for the bucket itself), each object fetched from Supabase once, which
  bills it as cached egress; while the bucket refuses (402, 5xx) from the
  uploaders' local folders. A run ends with `(storage mirror: N cache, N bucket,
  N local …; the bucket asked N time(s))`, and each answer carries
  `x-brickworks-mirror`. load_check alone reads the bucket (`realStore: true`):
  it times a first visit. Its routes turn each page's HTTP cache off, as
  Playwright's do; `launchPersistentContext(dir, { keepCache: true })`
  leaves it on (start_phases, which times returns: webstart14). `tools/check.sh --network` gives its three probes the
  copy over HTTP (`node tools/web/storage_mirror.mjs serve`, PARTS_URL).
  The site's immutable files the same way (sitemirror, 2026-12-21): the engine
  `/e/`, the build `/b/`, the hashed stylesheets, `words.js?v=` and
  `/model-viewer-*/` of brickworks.diy (with `--live` only) and the project's
  `brickworks-*.vercel.app` deployments, kept under `_site/` as sent (brotli)
  from a whole 200 that says immutable, served decoded with their own headers,
  asked of the deployment once a run with the ETag (a 304; `<sha>-dirty` builds
  share a name). A held line (`Network.emulateNetworkConditions`, `setOffline`:
  phonewarn's Fast 4G), `keepCache` and `realStore` contexts read the site
  themselves. The run's last line adds `(storage mirror, the site's files: N
  cache, N site, N passed; the deployment asked N time(s), N unchanged)`.
  And a deployment's own files (owncut, 2026-12-31: 1.64M of this machine's
  2.19M requests to Vercel in a week): the site's top-level scripts, icons,
  stylesheets and manifest, `img/`, `minifig/`, `docs/img/`, `example/`,
  `hero/`, `sets/` and `/offline` (`ownKey`), never a query, a Range or what a
  function draws (`/m/`, `/library/`, `/village.png`, `/challenge.png`, the
  API), kept under `_own/<host>/` from a whole 200. A preview's own address
  (`brickworks-<9>-xaxis-projects.vercel.app`) is one deployment for good: each
  file asked once for every run on the box (copies let go after 3 days
  unread); an alias (`brickworks-git-…`, brickworks.diy with `--live`) once a
  run with its ETag. `launch({ realSite: true })` (homescreen_flow, which
  proves the service worker's own asks), `realStore`, `keepCache`, a held line
  and `BW_SITE_FILES=off` read them from the deployment.
  `BW_MIRROR_STAND_IN=ORIGIN` takes a stand-in on this machine for a
  deployment, to count against (bench/results/owncut-2026-12-31). The run's
  last line adds `(storage mirror, the deployment's own files: N cache, N site,
  N passed; …)`. site_check asks each file its pages name once a run.
  `tests/test_storage_mirror.py` holds it.
- `freeze check`: `tools/web/freeze_check.mjs` makes the design that froze the
  owner's computer — their 4,242-part Falcon Heavy, `src/dev/fixtures/
  falcon_heavy.json` — in a real browser, playing Claude over the connector
  (check it, submit it, read it back, look at it, recolour a brick, review
  it), and times the page through each call and the build animation after:
  the app's own slowest frame (`Main._watch_own_frames`, published as
  `brickworksState.slow`, from a frame's start to its drawing, or, for a
  frame that draws nothing, to the end of its scripts: `OwnFrames`), long tasks,
  the longest gap between frames, a mouse move's wait, bricks, batches,
  triangles and the WebAssembly heap. Each slow frame carries what the app
  was doing (the tool called, the assistant's last step), and the longest of
  each call is printed with it. With `--dir=build/web` it serves the
  export itself through `tools/web/relay_server.mjs --static`, the deployment's
  real functions; with `--url=` it drives a preview (`BW_BYPASS`). `--calls=`
  replays a run's own calls. `--watch` (`.env` loaded) reads the tab's word to
  the relay every half second and fails on a silence of `--silence` ms (15,000;
  the relay takes 45 s for gone) or an answer saying the tab closed or has not
  answered, and prints what each job said it was doing; `--hide` makes the
  calls out of view, on the page's own frames (bigedit, 2026-11-06).
  Fails when a frame of the app's own work is over
  `--budget` (500 ms: the browser here is niced on a shared box and runs the
  scripts four to eight times slower than the desktop app, whose freeze_probe
  holds 200 ms on a GPU) or a call goes unanswered; a build from before the app
  timed its own frames is judged by its longest task (`--task-budget`, 10 s).
  Long tasks are otherwise printed beside the idle page's and not judged:
  drawn in software (SwiftShader), an idle page's every frame is a task of a
  second here. So is the wait for a picture to be read back
  (`ModelShot.gpu_wait_us`), printed apart: in software it waited on every
  frame queued before it, tens of seconds, until the read waited for a fence
  with the drawing held (`GpuFence`, 2026-10-11); now milliseconds. Still
  over budget then: frames of 670 to 1,750 ms while check_design's design
  went down, and as much drawing every frame as drawing only what changed
  (902 and 973 ms in one build; 1,645 ms on integrate with `IdleDraw` taken
  out). Timed, each was one new batch counting its triangles from its
  mesh's arrays, which are read back off the card: a synchronous
  getBufferSubData that waits for the frame before to be rasterised, once
  for every part new to the page. `BrickWorld._triangles_of` now takes the
  index count the mesh keeps: side by side, check_design's longest frame
  went from 1,754 ms to 413 ms. The longest left is the autosave
  (`ModelStore.tick`, writing the whole model a second after it changed):
  about 200 ms on a quiet box, 450 to 540 ms on a busy one, so a run on a
  loaded machine can still go over on submit_design. The 590 ms once seen
  after edit_model's picture did not come back (edit_model 190 to 350 ms
  in six runs). Leaves `console.log` (what the app printed, as it came)
  and `freeze.json`.
- `redraw check`: `tools/web/redraw_check.mjs --url=…` puts one red brick on an
  empty baseplate in a browser, turns it (`R`), mirrors it (`Shift-M`), nudges
  it three studs (arrows) and lets go, finding the red on the canvas after each:
  it must have moved. In a browser a batch's instance data written over in
  place was never drawn, so a brick turned or nudged stayed where it had been
  while its outline moved on (live site and every build to 2026-10-11) — desktop
  OpenGL drew the same writes. `BrickWorld._fresh_slots` lets a batch's slots go
  and takes them again on every rebuild, so each one writes a new buffer. A
  count raised is a write in place too (the engine writes the slots it adds):
  `BrickWorld.draw_first` hands them over fresh, and `in_view_flow` is its
  browser check (the timeline at step 4, opened five times, Next at once). Run
  it against a local export the way `freeze check` does (`relay_server.mjs
  --static`) or a preview (`--bypass`); pictures in `--out`.
- `the real-set index beside the build`: the index `find_techniques` searches
  (`assets/knowledge/snippets.json.gz`, 3.6 MB with its descriptions) and the part looks
  (`part_looks.json`) are not in the web pack: `export_presets.cfg` keeps
  `assets/knowledge/*` out of both web presets, `tools/export.sh web` copies
  them to `build/web/knowledge/`, and `deploy.sh` serves them at
  `/b/<sha>/knowledge/` (immutable like the rest of the build; it refuses to
  deploy a build without them). `RealSnippets.ensure()` fetches the index from
  `Origin.build()` + `knowledge/` the first time a design asks, once a visit;
  the desktop reads its own files. `tools/web/knowledge_check.mjs` proves it in
  a fresh page: nothing under `knowledge/` is asked for while the app arrives,
  idles and connects Claude; then `find_techniques` fetches the index once and
  answers with credited pieces and a picture, `place_technique` lays one on a
  plate without fetching again, and `find_parts_like` fetches the looks.
  Measured 2026-10-12 on a local export in SwiftShader: nothing asked for in
  arrival, 8 s idle or connecting; the first `find_techniques` 21.9 s, fetching
  3.7 MB once, reading it and drawing five pieces in software.
- `arrival check`: `tools/web/arrival_check.mjs` times what the owner meant by
  "the rendering after Claude reports being done is EXTREMELY SLOW": from
  submit_design's answer to the last brick drawn. It plays Claude over the
  connector in a fresh page per case, for the Falcon's lowest 300 and 2,000
  parts and all 4,242. Each case runs twice: with the tab in view (`shown`),
  and with the tab out of view from before the check until 5 s after the
  answer (`hidden`), as when designing from claude.ai. `--flow=submit`
  submits onto the bare baseplate with no check first, so every brick is new.
  It times every engine frame in the page by wrapping requestAnimationFrame,
  and takes the time spent inside WebGL calls off each one. In software
  (SwiftShader) the page waits a second or more a frame on the rasteriser,
  inside those calls. It counts the instances each frame asks WebGL to draw.
  - `drawn`: the first frame in view from which every frame that draws
    into the window draws what the last one did, to within 1%. A frame that
    draws nothing shows what the last drew: the app draws only what changed
    (`IdleDraw`, 2026-10-11), and a page standing still draws nothing, which
    `settle` counts as settled too. So does a frame that drew only off
    screen (no draw, clear or blit with the canvas's own framebuffer bound):
    Render's set made ready once the window has been idle 3 s
    (`StudioRender.warm_up`) draws 8-pixel viewports alone, and read as
    frames of the model they were 0 or 1 instances after it (m145, m146).
  - `idle`: the last frame in view with over 100 ms of the engine's own work.

  It also prints the slowest own frame, long task and evaluate round trip in
  view, and how many frames ran between the answer and the tab being shown.
  It hides a tab the way `connector_flow.mjs` does: `document.hidden`, plus
  a gate on the browser's frames. A browser driven from here never hides a
  page itself, not even behind another tab (tried 2026-10-11). It reads the
  same way on a build that does not time itself, so the old build is judged
  by the same numbers. Fails when a case is not drawn within three frames of
  being in view (frames that drew; 0 when it was on the screen already as
  the tab was shown), or took more than `--budget` ms (2,000) of the engine's own
  work to get there, or the app said the model was still going up
  (`brickworksState.playing`, asked every 250 ms) after the answer, in view.
  It is judged in frames because in software a frame of a
  4,000-part model is 2 to 3 s of rasterising, which a graphics card does in
  milliseconds. Three frames because the ground is laid wider under a design
  that outgrew it, a frame after it is built. But a build animation is timed
  by the clock: 2.5 s of it was two to five frames here and 150 on a graphics
  card, so counted in frames alone it failed one run and passed the next;
  asked whether it plays, it fails every time. A call still going after 20 s
  answers with a job (`src/net/tool_jobs.gd`): the Falcon's check did at a
  load of 50, and the submit after it was refused as the app being busy. The
  check polls `job` as a session does, and the job's last answer is the
  call's. If a case's tab never answers
  the connector, the case is tried again on a fresh page, up to three pages
  in all. The test account is shared by every check on the machine, and a
  page can come up saying "Sign in to Brickworks again to connect Claude".
  A case that still never answers fails as that, not as a slow model. Leaves
  `<size>_<mode>.png`, `.frames.json` (every frame: start, length, own work,
  instances, draws, slowest WebGL call; and each instanced draw's count
  whenever they changed) and `arrival.json`.

  It caught the status line and the pointer each looking up the part under
  the pointer every frame (since the CAD shell, 1528ccc, and ab356d8). A ray
  that hits nothing marches the whole lattice: 18 to 25 ms on the desktop with
  the Falcon built, several times that in the page, twice a frame. Hidden 4,242
  was never drawn in 600 s on brickworks.diy at 91ae209, and hidden 2,000 idle
  only after 9 s. `EditVerbs.brick_at` now keeps its last answer until the ray
  or `BrickLattice.revision` changes, and answers nothing out of view
  (`Main._watch_view`).

  It caught the build animation outliving the answer (2026-10-13): every
  shown case drawn on frame 4 or 5, 1.5 to 1.9 s after submit_design
  answered, on brickworks.diy and on local exports of da0dd3d. Each frame's
  instanced draws (`changes` in `.frames.json`) showed every batch's count
  rising a step a frame for 2.5 s from the build: `BuildPlayback` raising
  `visible_instance_count`. A check from outside had put the design down as
  a draft, so the submit had nothing new to play; since a8e1aa5 it never
  does, and the submit put all of it down to go up in view. Measured, not
  read: da0dd3d with only that check line put back drew all three shown
  cases on frame 0 or 1, never going up. What a session's
  call puts down is now drawn whole as it answers (`CommandSocket.at_work`;
  see [view](view.md) `build animation`).
- `idle check`: `tools/web/idle_check.mjs` loads the app in Chromium, lets
  it settle (the model, its parts and the bin's pictures in, nothing
  moving), and counts what a page standing still costs for 15 s: the
  engine's frames, those that asked WebGL to draw, the main thread's busy
  share (CDP `TaskDuration`), and the CPU of every Chromium process by kind
  (the page; SwiftShader in the GPU process). Then a wheel notch over the
  model, the - key and the ghost of a part in hand moved over the baseplate
  must each be drawn, and the page go quiet after. The page says where the
  ghost stands (`brickworksState.ghost`), and every move of it must be a
  frame: eight small steps over the example car once aimed every time at its
  windscreen and put the part on the roof, so nothing moved and nothing was
  drawn, rightly, and the check failed live and on every build
  (2026-10-13; the ghost follows the pointer, seen step by step). Fails past one frame drawn a
  second standing still or a tenth of the engine's frames (drawn in
  software a frame of the old build took over a second, so it drew under
  one a second while drawing every frame it had). Measured 2026-10-11 on
  local exports: the build before drew 12 of 12 frames, its main thread
  106% busy and Chromium 587% of a core (the GPU process 498%); now 0 of
  904 drawn and no WebGL call, the main thread 4%. On the CAD shell it drew
  every frame again (16 of 16, Chromium 820%, the GPU process 720%): the
  bin's shimmering tiles below its fold were inside the window (see
  [parts](parts.md) gotchas); with only tiles in sight shimmering, 0 of 657
  drawn and the GPU process 1% (2026-10-12). The main thread was still about
  100% busy in the engine's own frames, which drew nothing: the status line
  and the pointer each looked up the part under the pointer every frame (see
  `arrival check`). Looked up only on change, on the preview of ce4fc09 the
  main thread is 5% busy standing still and 0 of 906 frames drawn. The
  part in hand is taken with Q, as Select is where the app rests. It waits 20 s after
  settling (`--after`) before it measures: in software the GPU process
  rasterises seconds behind the page, and straight after settling it was
  still at 160% on frames drawn before. One of the page's workers (a
  `DedicatedWorker` thread of the renderer) ran at a whole core on every
  build until 2026-11-05: the engine's audio mix thread, whose sleep the
  web's mix rate of 0 made one nanosleep refused (project.godot [audio],
  spinworker). It fails now when any worker passes `--worker-most` (10)%
  of a core standing still, read from `/proc` (`tools/web/proc_cpu.mjs`);
  `each thread's CPU in a browser` names them. Leaves `idle.json` (its
  `workers`) and `idle.png`.
- `each thread's CPU in a browser` (`tools/web/thread_cpu.mjs`): a local
  export's page standing still with its example model for `--idle` (60) s,
  then `--build` (60) s of building as a person does (a part searched,
  taken, put down three times, a drag of one, a wheel notch), each thread
  of the page's renderer and each kind of Chromium process in % of a core,
  as the kernel counts it. A trace cannot say this: V8's sampled profile
  counts a worker parked in `Atomics.wait` as busy in the wasm function that
  waits, so every engine worker looks 100% busy there. Workers are named
  from a 4 s sampled trace taken after (`naming_trace.json`), by wasm
  functions of the 4.7.2 template in their stacks (the audio mix thread,
  WorkerThreadPool's four, the IP resolver; the rest are unused engine
  threads or the shell's pack fetcher). It times the first search, the
  first part in hand and the first drag's longest frame on the way, and
  fails if any worker passes `--most` (10)% standing still. `--profile=phone`
  is 390 x 844 at 3x by a finger (Parts, the search, a tile, taps on the
  baseplate). Spinworker's numbers are in
  `bench/results/spinworker-2026-11-05` and docs/SLOW_DEVICES.md.
- The desktop app's page (`web/download.html`) ships with every deploy like
  the rest of `web/`. Since 2026-11-07 it says the desktop app is coming soon
  and offers Open Brickworks (the owner: "make the downloadable access
  'Coming soon' ... since we can't properly support it yet"); what it does
  and how it is checked is in [release](release.md). Menu and the footer
  link to it as "Desktop app". The release's preview checks run
  `download` (`tools/web/download_check.mjs`) and `coming_soon`
  (`tools/web/coming_soon_check.mjs`, every page in four languages: no
  installer offered anywhere).
- `put the website together` (`tools/site.py OUT`): every file in `web/` (and
  `web/img/`) but working ones named `_…` and `img/manifest.json`, with
  `changelog.html` filled from `CHANGELOG.md` and `releases.json`. Every
  stylesheet, every page's `<style>` and every script of `web/` (not the vendored
  model-viewer nor `ov/`) is written **without its comments**
  (`tools/web/strip_comments.py`, speed6, 2026-12-13: they were 43% of the home's
  first-visit text, 196 -> 111 KB brotli); `tools/export.sh` writes the studio's
  page (`index.html`) so too, before compressing it (50 -> 31 KB). The checkout
  keeps them. Check: `python3 tools/minitest.py tests/test_strip_comments.py`, and
  `python3 tools/web/strip_comments.py --check web` (each file printed the same
  program by esbuild, from the viewer's cached deps) and `--check-page
  build/web/index.html` after an export. The deploy runs
  it into `.vercel/output/static`; run it into a scratch directory to look at the
  changelog. **Clean addresses** (2026-10-12, the owner: "pages at brickworks.diy
  shouldn't end in .html"): every top-level page but `index`, `404` and
  `authorize` is served at its bare name by a Build Output `overrides` entry
  (`/download`, `/changelog`, `/admin`), and `/<name>.html` answers 308 to it,
  query and all (`/index.html` to `/`, `/authorize.html` to `/oauth/authorize`);
  `/download/` and `/app/` lose the slash; `/challenges` (and with a slash)
  answers 308 to `/challenge`, query and all (2026-10-24, walk239's W10: it
  was a 404). **`/app` is a rewrite**, not a redirect:
  the page under `/b/<sha>/` is served at `/app`, `no-cache`, with every file it
  names made absolute by the deploy (`src="/b/<sha>/index.js"`,
  `GODOT_CONFIG.executable` and `fileSizes`), because the CSP's `base-uri 'none'`
  rules out a `<base>`. The CSP's script hash is of that served copy. **An unknown
  address answers 404 with `web/404.html`**, at any depth and inside `/b/<sha>/`;
  it used to 308 to `/`. `/parts/` and `/sets/` keep their plain-text 404s.
- `the challenge among the site's places` (2026-10-24, walk239's W10): every
  page's footer list of places ("More") starts with Challenge, `/challenge`,
  which shows the month's challenge or the next told (Coming next). The
  landing page linked neither `/challenge` nor `/challenges`. `site_check`
  asks that `/` links it there, and the three `/challenges` redirects (red
  on m166).
- `landing page` (`web/index.html`, `web/landing.js`, `web/home-feed.js`,
  `web/home-find.js`, `tools/web/home_shelf.mjs`, `web/site.css`'s `.post`;
  docs/HOME.md): the feed first since homefeed (2026-11-23, the owner:
  "turn the landing into our lego 'social media' as it simultaneously
  advertises and integrates the CAD"). Signed out: `#home`, one band (see
  `home hero`: the h1, one line, Start building, free and See what people
  build, `#hero-loop` beside or under them; herostudio, 2026-11-26), then
  `#feed`: `.feed-head` (its h2, the tabs hidden) and `#stream`, the posts
  (see `the home page's feed`), the first just under the fold; Show more
  (`#feed-more`). Signed in: the band is `.home-acts` alone, `form#find`
  with `#find-q` (a combobox whose `#find-list` lists models, builders and
  sets as it is typed) with Share a build and Upload a model file
  (`.mine`) beside it, and the tabs. The band's foot: `--s-7`
  under its last line and over the feed's heading, `--s-5` on a phone
  (landing_check's "room", each at least 24 px, the two within 8 px;
  homefix, 2026-11-23). Then `#beta`, `#why` (the studio, `#sets-models`
  four real sets live) and `#start`. `tools/web/landing_check.mjs` checks at
  390 x 844 and 1280 x 800, light and dark: the band's actions exactly
  `/app` then `/gallery`, both whole in the first screen, no search for a
  visitor; `#hero-loop` whole on a laptop, begun on a phone; the feed's
  first post within `BELOW` (1.3) windows of the top (the window down to
  the beta bar), its pictures drawn, CLS 0.01 at most on a served page, no
  tabs for a visitor; Show more adding posts, none twice; the search (as
  signed in) its rows, arrows, Escape and Enter; the challenge's post
  third at the latest; Talk's posts only with Talk; the four sets.
  Before that, homefeed's band (2026-11-23): "Build, share and find LEGO®
  models", the search and Start building signed out too, beside
  `#hero-mark`, the mark in bricks in 3D (hero3d), and a laptop's first
  row of builds 60% in the first screen.
  `--file=web/index.html` (no server) wants the skeletons to give way to
  words, never stand empty.
  Before that, landing (2026-11-22): the community first: `#challenge`
  beside the search, `#shelf` (tabs Top, New, Real sets in 3D, a row of
  the gallery's cards each), `#talk-latest`, `#community`.
  Before that, landing's first rebuild (2026-11-03): the opening (a badge
  to /compare, "A CAD for LEGO® models, in your browser", the app's picture
  as LCP), `#made` (five gallery models path traced, `img/show-*`, retired
  with it 2026-11-22), `#why`, `#community` with `#top` and `#now`
  (challengehonours' challenge and pick), and `#start`; the first model was
  2,380 px down a phone (docs/SOCIAL.md R8).
  Before that, site356's page: How it works, six features, the strips,
  the assistant's section, the web and desktop's panels and the plans'
  cards (docs/HOME.md "What was wrong with ours"). The chameleon before
  and after (`img/fresh-*`) left the page with fresh eyes as its headline;
  /docs/fresh-eyes tells it.
  Before that, rebuilt 2026-10-20 (the owner: "complete garbage";
  before that, 2026-10-13, "overly wordy and verbose and none elegant ...
  brickworks is much more than an ai tool, its also a fully advanced expert cad
  system"). It shows rather than says: the hero is one line ("A complete CAD
  for LEGO® models", `h1.display`), one sub-line (in your browser, on a computer,
  tablet or phone; nothing to install, free), one primary action (Open Brickworks), and since
  2026-11-07 "A desktop app is coming soon" where it offered the download, over the builder at work on the castle
  (`img/hero-*.webp`) under a window's bar with the app's address; `#features`,
  six pictures from the app of what a Studio or LDD user cannot do there, one
  line each (Will it stand?, gears at their real ratios on the orrery,
  grabbing a boom on its hinges, Studio `.io` both ways, booklets, every part
  at true size) and one sentence of the rest (building together, models on
  every device, worked constructions, 3D export, renders, what your sets can
  build; 2026-10-24, each a feature in this map), with a link to /compare;
  `#made`, a strip from the live gallery (`landing.js`: Top builds from
  `/api/share?op=list&sort=top`, asked as it nears the screen, a card put in
  only once its picture has decoded and the strip shown only once three are,
  so it can never show a dead card; `data-strip` on `<html>` says how many,
  `none` when hidden). Its cards come from `card.js` `modelCard`, which must
  give an element of the page's own document: made in a `<template>` they
  never loaded a picture, `decode()` refused all seven and the strip never
  showed (walk180, 2026-10-23). `tools/web/landing_check.mjs` (run by every
  deploy) scrolls to it at 390 and 1280, light and dark: shown with every
  card's picture drawn when the gallery has three with pictures, else
  hidden; `--out=DIR` keeps `strip_<width>_<theme>.png`);
  `#assistant` low and short, off until you turn it on. Claim only what ships:
  gear trains went on the page the day Tools, Simulate mechanism merged, not
  before. Every
  page shares `/site.css` (every text colour 4.5:1 or better on its background
  in both schemes), a skip link, a sticky bar (Gallery, Docs and Plans,
  then Open the app and Sign in, since site356) with a `<details>`
  menu under 900 px (no script: the CSP runs none inline) whose last item keeps the 16 px
  gutter at every phone width (under 390 px the mark is the cube alone, its
  name still Brickworks), and one footer: the header and
  footer are `web/_shell.html`, written into every page by `tools/site_shell.py`
  (`tests/test_site_shell.py` fails on a page that differs). Pictures are WebP at
  the widths a laptop and a phone need (the landing page's six at 400, 720 and
  full, `sizes` the tile's own width, not the screen's: a phone at twice its
  density took 310 KB of 1200s when it said 100vw), taken from the live app at
  a device ratio of two (`tools/web/app_shot.mjs --ratio=2`, or `BW_RATIO=2`
  before any flow that launches through `browser.mjs`), with `srcset`, `width`
  and `height`; all but the hero load lazily. Weigh a change to it by what the
  page fetched (`encodedBodySize`), scrolled to its foot, at 390 and 1280 px
  against the live one (2026-10-20: 206/264 KB at load/scrolled on a phone and
  146/204 on a laptop, where the page before took 228/418 and 195/234). `img/manifest.json` says where each came from and holds
  its alt text. `FAQ page` (`web/faq.html`): the three ways to bring your
  own AI (your Claude plan, Claude Code, your own key), each as numbered
  steps with what it costs (`#claude`), then the questions in groups (Plans
  and price `#plans`, Your AI, Your account, Sharing, Files and parts,
  About), each group listed in the `.page-toc` beside them (FAQPage JSON-LD,
  the same answers), the dimensions (a `.table`). Since 2026-10-24:
  signing in (`#sign-in`: `ui:sign in with orangecheck`, and on the desktop
  `ui:sign in with orangecheck on the desktop`, from 0.8.0), building
  together (`#together`, `ui:build together`; the desktop from 0.8.0),
  Tested (`#tested`, `lib:the Tested mark's four tests`), a tablet or a
  phone (`phone layout`, `tablet layout` in [building](building.md)), a
  booklet saved as PDF or PNG pages ([view](view.md)), and a screen reader
  or the keys alone (`#access`, `ui:accessibility`: desktop 0.8.0, never
  the browser's canvas). `privacy page` (`web/privacy.html`): what an account
  holds and what Brickworks never sees — each claim is in
  `src/account/account.gd`, `api/otp.js`, `api/mcp.js`, `src/ai/own_key.gd` and
  the CSP in `deploy.sh`; change one, change the page. `changelog page`
  (`web/changelog.html`, each release's name and date in a `.release-head`
  beside its `.release-notes`, sticky from 900 px; tools/site.py writes
  them) and `404 page` (`web/404.html`, `noindex`, with four ways on) use
  the same bar and foot. Every page that is not a landing page (these, the
  docs' start, settings, the legal pages, /compare, /feed, /notifications,
  /admin) opens on site.css's `.page-hero` and, where it has parts, keeps
  a `.page-toc` beside them in a `.page-grid` (site359, 2026-10-29; see
  docs/DESIGN_SYSTEM.md "An inner page"). `robots.txt` keeps `/admin`, `/api/`, `/oauth/` and `/b/` out and
  names `sitemap.xml`, which lists `/`, `/download`, `/changelog`, `/faq` and
  `/privacy`. The mark is `web/icon.svg`, a cube with a corner cut away
  (no brick, no studs: docs/TRADEMARKS.md, Decisions); `tools/web/make_icons.mjs`
  draws the favicons, the manifest's icons, `assets/icon.png` and the
  desktop's boot splash `assets/splash.png` from it (`make_icons.mjs FILE`
  draws that one alone),
  `tools/web/make_share.mjs` the share card, and every header shows it as `.chip`
  in `site.css`. Judge it at 390, 1280 and 1920 px:
  `node tools/web/page_shot.mjs --file=web/index.html --width=1920 --full`.
  Lighthouse (performance and accessibility at least 95), on a preview:
  `CHROME_PATH=~/.cache/ms-playwright/chromium-1248/chrome-linux64/chrome npx
  lighthouse@12 <preview>/ --extra-headers='{"x-vercel-protection-bypass":"…"}'
  --chrome-flags="--headless=new --use-angle=swiftshader" --only-categories=performance,accessibility`.
- `site check` (`tools/web/site_check.mjs --url=<deployment>`): every page 200 at
  its bare name with its title, description, canonical link and an Open Graph
  card whose picture answers; every old `.html` 308 to its bare name; `/app` 200
  with its build's engine named under `/b/<sha>/`, COOP/COEP and the app's CSP, not
  cached, and the build's files immutable; unknown addresses the 404 page with a
  404; the sitemap's pages 200 and robots keeping `/admin` out; each page of
  `web/sitemap.xml` linked from its language's home, header and footer
  included (a gallery tab or a page's own part from that page, `PART_OF`;
  toolsB 2026-12-18: the four search pages had no such link, uxaudit15 #4,
  now the footer's Tools and the home's "Start from one brick, a real set, a
  photo, a 3D model or your own Studio, LDD or LDraw file"); every link,
  picture, clip, poster, script and `#fragment` on every page resolving (external
  links fail only when gone, 404 or 410); and in a browser, no page logging an error or scrolling
  sideways at 390 px, with a full-page shot of each at 390 and 1280 px in `--out`,
  and `/app` booting with the address bar still `/app` and its `version.json`
  found; and `/docs/connect` with every AI app's page (one a row of
  `assets/assistants.json`) at 390 and 1280 px, light and dark, each 200 with its
  five headings, in the theme's colours, nothing sideways, no error, the hub,
  Claude's and ChatGPT's shot whole in each (`connect-claude-390-dark.png`).
  About four minutes on SwiftShader.
- `open your own file from a page of the site` (`web/open-file.js`,
  `src/boot/shell.html` ?handed=, `TabSession.handed_file`, filepages
  2026-12-16): the pages for a model file in hand (/open-io, /open-lxf,
  /open-ldraw, /linux) take a file dropped on them, anywhere on the page, or
  chosen; it is kept in the site's own IndexedDB (`brickworks-handed`,
  store `files`) and the page goes on to `/app?handed=<id>` in its
  language. The loader reads it as the page opens and writes it into the
  engine's files with its own pack, before the engine starts, at
  `/handed/<id>/<its name>`; the studio opens it as a file double-clicked on
  the desktop (`Main._open_given`): a tab of its own named after the file,
  beside the work left there, "opened /handed/…: N parts" on the console.
  Read once, then taken out of the store and, as the engine starts, the
  address, so a reload never opens the file twice (what comes back is what
  the tab kept: a model changed since its open, as after File › Open). Until
  the engine's arguments were read the address had to keep it: taken out
  sooner, a quick store left the start with no `--handed` and the file
  unopened. No account is asked to open it; Save
  asks, as always. A file that is no model, an empty one or one past 16 MB (the most the studio opens, ModelFilePicker.MAX_BYTES)
  is refused in words on the page. Check: `open file browser flow`
  (`tools/web/open_file_flow.mjs` on a local export served with `--site`,
  each page's real test file dropped at 1440 and 390, a person's browser;
  `--pictures` retakes the pages' pictures, `web/img/open-*.webp`).
- `open file browser flow` (`tools/web/open_file_flow.mjs`): the recipe.
  `heavy tools/export.sh web`, `python3 tools/site.py SITE`, then
  `python3 tools/web/serve.py build/web PORT --parts assets/generated/parts
  --delay 0 --site SITE --compressed` and `heavy node
  tools/web/open_file_flow.mjs --url=http://127.0.0.1:PORT --out=DIR
  --sizes=1440,390 [--pages=open-io,...] [--pictures]`. Signed out, a new
  visitor each time, navigator.webdriver false. Per page and width: the
  answer and the drop zone on the first screen, nothing wider than it; the
  file dropped (at 1440, a drop event carrying it; at 390, Choose a file's
  chooser); the studio's tab named after the file with its parts and none on
  their way (`window.brickworksState`), its console line "opened
  /handed/<id>/<file>: N parts", `window.brickworksHanded` written before the
  start, the address and the store emptied; a reload never opening it twice.
  Then a picture dropped on /open-io refused in words. Passes as "open_file:
  every page opened its file in the studio (8 drops)" (filepages 12-16:
  bay_2025.io 6 parts, 49311_test.lxf 16, telescope.mpd 48, car.ldr 61).
  Local only (tools/release/preview_checks.sh says why).
- `open a Studio file page` (`web/open-io.html`): "open io file", "io file
  viewer", "open bricklink studio file online" (bench/results/
  filepages-2026-12-16/QUERIES.md). The answer and the drop zone on the first
  screen at 1440 and 390, a picture of the house's corner shop (797 parts)
  opened from `tools/site/open_files/corner_shop.io` (StudioIo.pack),
  what comes over (sub-models, steps, prints and stickers, Part Designer
  parts, locked files) and what does not (Save writes LDraw, our `.io` never
  opened in Studio, Instruction Maker pages, a part neither library nor file
  has), three steps, the other file pages. JSON-LD SoftwareApplication and
  HowTo; de/fr/es copies (`tools/site_lang.py` PAGES); in the sitemap;
  linked from /compare's files point and the docs' formats table.
- `open an LDD file page` (`web/open-lxf.html`): "open lxf file", "lxf
  viewer", "open lxf without lego digital designer". LDD retired in 2022 (as
  /compare says); the drop zone on the first screen, a picture of the
  house's fire station (535 parts) opened from `tools/site/open_files/
  station.lxf` (tools/site/ldraw_to_lxf.py: Brickworks' own LDD table run
  backwards, every part read back as it went in); what comes over (each part LDraw has a
  twin for by ldraw.xml's table, colours, a bare `.lxfml`) and what does not
  (decorations, a part the table cannot place, named; an unknown colour drawn
  light bluish grey; Save writes LDraw; LDD's building guide), from
  `src/parts/ldd_lxf.gd`. JSON-LD, copies, sitemap as /open-io.
- `open an LDraw file page` (`web/open-ldraw.html`): "ldraw viewer online",
  "open mpd file", "ldr file viewer". What ranks is viewers; this says "more
  than a viewer". A picture of the house's castle (2,497 parts, ten
  sub-models) opened from `tools/site/open_files/castle.mpd` in the
  studio; what comes over (the library at true size, sub-models and carried
  parts, `0 STEP` steps, renumbered parts drawn as their target, files from
  LDCad, LeoCAD, MLCad, Bricksmith, Studio's export) and what does not (a
  part the library lacks: listed, not drawn; a browser saves to the account
  and File › Export gives the file back). JSON-LD, copies, sitemap as
  /open-io. Under the answer, on the first screen at 1280x800 and 390x844
  in all four languages (ldrawdoor 12-25, APP_UX15 F5: the LDraw forum
  post links this page), two `.ticks` lines an LDraw person checks first:
  the round trip (unchanged, byte for byte; an edit changes only its
  lines; seven real files, 59,847 lines, uxplan15's `trips.txt`) and the
  library (official parts to Parts Update 2026-11, the Parts Tracker's
  unofficial parts as of 23 October 2026). Help › About's LDraw credit
  names the same (`src/ui/credits.gd` `LDRAW_UPDATE`, `LDRAW_UNOFFICIAL`);
  `tests/test_update_parts.py` holds the page to About and About to the
  library's newest release notes (`vendor/ldraw/models/NoteYYRRCA.txt`).
  Look: bench/results/ldrawdoor-2026-12-25/shots (door_shots.mjs).
- `Brickworks on Linux page` (`web/linux.html`): "bricklink studio linux",
  "lego cad linux" (never "LEGO CAD" on the page, tools/trademarks.py: a CAD
  for LEGO® bricks), "lego digital designer linux". Studio has no Linux
  version and LDD never had one; the studio in any browser on Linux, and the
  desktop app in `data-desktop` spans, so it says "out for Linux" only while
  web/releases.json offers Linux (tests/test_desktop_claims.py) and offers
  no installer itself, only /download's (coming_soon_check). The drop zone,
  a picture of the house's barn owl (1,032 parts) opened from
  `tools/site/open_files/barn_owl.ldr` in Chromium on Linux, what it is not (Studio),
  and the three file pages. SoftwareApplication JSON-LD (Linux, Web
  browser), copies, sitemap; linked from /download.
- The pages for what people search before they hold a model (searchpages,
  2026-12-17; bench/results/searchpages-2026-12-17/QUERIES.md), each a drop
  zone whose file goes to one of the studio's tools (`data-open-for` on the
  zone, web/open-file.js: `/app?handed=<id>&for=<tool>`, the loader drops
  `for` from the address with `handed`; `TabSession.handed_tool` reads it,
  `Main._open_handed` opens it, `window.brickworksState.handed` says
  `{for, file, open, why}`; console "handed /handed/<id>/<file> for <tool>").
  Each refuses in words a file its tool does not read, and one past the size
  the tool takes in a browser. Same frame, JSON-LD (SoftwareApplication and
  HowTo), copies, sitemap, links as /open-io; each from /compare, the
  docs section it mirrors, the footer's Tools and the home's closing line
  (toolsB). Each head as a results page shows it (toolsB 2026-12-18,
  uxaudit15 #5): a title of at most 60 characters with "LEGO®" as an
  adjective of what is made ("Mosaic maker: your photo in LEGO® bricks,
  free", never "LEGO® Mosaic Maker", the LEGO Group's own app), a
  description of at most 155 leading with what it does and saying "Free, no
  account", og:title and og:description the same words, in all four
  languages; `tools/site_lang.py --check` holds every listed page so
  (`MOST_TITLE`, `MOST_DESCRIPTION`) but those in `LONG_HEADS`, which only
  shrinks (`--long-heads` lists what is long). Look:
  `bench/results/uxaudit15-2026-12-18/walk/serp.py` (the live heads) and
  `bench/results/toolsB-2026-12-18/serp.py` (a checkout's). Check: `open file browser flow` with
  `--pages=<slug>` (and `--result` for the first two), and
  `tools/probe.sh handed_tools_probe` (headless: each kind to its tool, a
  model with no tool opened as a model, a picture never one, bad ids none).
- `a picture into a mosaic page` (`web/mosaic-maker.html`): "lego mosaic
  maker", "photo to lego mosaic". A PNG, JPEG, WebP or BMP up to 24 MB
  (PickImage.MAX_BYTES) opens Build this picture with it (the first
  visit's car cleared, or a tab of its own beside work); its picture is
  the house's fox (its render, tests/fixtures/docs/show-fox-720.webp) in
  that panel: 48 x 48 studs, 1,486 parts; `--result` presses Build it.
- `a 3D model into bricks page` (`web/3d-to-bricks.html`): "3d model to
  lego converter", "stl to lego converter". OBJ, STL, PLY, 3MF, VOX, FBX,
  glTF or GLB up to 32 MB (MeshFile.WEB_MAX_BYTES; one file, so a .gltf
  with buffers beside it goes as .glb) opens Brickify with it
  (BrickifyDialog.take_file); its picture is the glTF sample fox
  (tests/fixtures/brickify/fox.obj, CC0 model) brickified: 250 parts.
  What it does poorly is said (thin parts, colour, part counts).
- `building instructions from your model page`
  (`web/instructions-maker.html`): "lego instructions maker", "how to make
  lego instructions for my moc". A model opens in its tab with its Booklet
  beside it (Main.toggle_booklet; on a phone, whose Booklet is the
  timeline's More, the timeline alone at the first step);
  its picture is the corner shop (`tools/site/open_files/corner_shop.io`)
  a third of the way along its 132 steps, its page drawn. With no file
  (makerpages): See it with an example lays a real booklet out in the
  picture's place (`web/maker-example.js`): the Ice Cream Cart (set 6601,
  Robert Paciorek's OMR model, CCAL 2.0), made by the studio's own booklet
  on a local export (`tools/web/booklet_flow.mjs --model`, its PNG pages as
  `web/example/ice-cream-cart-N.webp`, its PDF as
  `web/example/ice-cream-cart-instructions.pdf`), Back/Next, arrow keys, a
  swipe, Save the PDF; "No model yet?" goes to /app. Each act is counted
  (`maker.instructions_example|file|pdf|studio`, the studio's
  `studio.booklet_made|pdf`). The siblings (/parts-list, /mosaic-maker,
  /3d-to-bricks, /open-io) hand their own example (`data-open-example`,
  `web/example/`) to the studio as a chosen file. On a touch screen the
  chooser asks for any file (iOS greyed out a .io). Check:
  `tools/web/makerpages_flow.mjs` on a local export with the site
  (serve.py --site), 390 and 1440, light and dark.
- `a parts list to buy page` (`web/parts-list.html`): "pick a brick csv
  upload", "bricklink wanted list to pick a brick". A model opens in its
  tab with its parts list over it (Main._toggle_parts), Buy or export's
  lists; its picture is the fire station (`tools/site/open_files/
  station.lxf`): 535 pieces, 45 lots.
- `compare page` (`web/compare.html`, `web/compare.js`, `img/compare-*`): the
  answer to "Studio exists, LDD exists… why?" (a builder on Reddit), linked from
  the home page's features ("How it compares") and the FAQ's first question
  (`#studio`). Since 2026-10-24 (copy252) three parts, each short. Six points,
  each one claim on a real model with what Studio (or LDD, or LDCad) does.
  Then the field, row by row (`.table.wide`, site.css): Brickworks, Studio,
  Mecabricks, LeoCAD and LDCad, from docs/COMPETITIVE.md's matrix, "—" where
  none was found, which the note says is not counted as a lead. Then where
  the others still lead, plainly: a desktop app (none offered), prices, an
  `.io` taken back to Studio (never opened there), instruction pages (no flip
  marks, page tools parked), renders (both path traced, never judged side
  by side), years. Since 2026-12-06 (comparefix, from studiogap's matrix in
  bench/results/rethink-2026-12-06/studiogap.md) every row and point has an
  HTML comment naming its evidence (a docs page, a feature, a file, or a
  Studio help article), the table and the leads say "as of 6 December
  2026", and each row where we lead links its Brickworks cell to a page a
  visitor can check (a docs page, or the gallery). It closes on the CAD ("Try it on a
  model of yours"); the assistant is the field's AI design row and one
  `.note` under the last offer, your own Claude, off until you turn it on
  (narrative, 2026-11-02). Every
  claim about another tool is sourced at the foot (their own pages and forum
  threads, read 2026-10-12 and 13, versions rechecked 2026-10-24); a claim
  that cannot be sourced is cut, not softened. Studio has project tabs and an
  instruction maker, so neither is claimed as ours alone; its stability check
  exists, so the claim is what ours adds. The desktop app is not offered
  (web/download.html), so no row credits it: the screen reader is said to
  be the desktop app's, coming soon, and Build together's row names no
  desktop version. Studio's Build Together is "removed on 1 December 2026"
  (its required-update article). Each Brickworks claim
  and the feature that proves it:
  - in a browser, on a tablet or a phone, every tab a project, models on
    every device: `cli:web build and deploy`, [building](building.md)
    `phone layout` and `tablet layout`,
    `ui:new tab or window`, `lib:models kept with the account`,
    `ui:download page`;
  - will it stand: `lib:stability`, `lib:balance`, `ui:stress view`;
  - gears: `ui:gears put in mesh by hand`, `ui:simulate mechanism`;
  - Studio files: `ui:open a studio model` (its own parts carried),
    `ui:save as a studio model`, `ui:open an ldd model`;
  - STL, OBJ, GLB: `ui:3d model export`;
  - instructions: `ui:the booklet`, `ui:the booklet by hand`,
    `ui:the booklet page by hand`, and [view](view.md)'s `the booklet as a
    PDF and as PNG pages`;
  - the field's rows: connections `lib:occupancy lattice`,
    `lib:placing a part by its connectors`, `ui:snap onto a joint`; finding a
    part `lib:part search` (BrickLink's and Rebrickable's names and element
    numbers, names248), `ui:find a part from a photo`,
    `ui:techniques in the bin`; rendering `ui:photo-real render`,
    `lib:path tracer`, `lib:path tracer in a browser`; flexible
    parts `lib:flexible parts along a path`, `ui:hoses and chains by hand`,
    `ui:bands and springs by hand`;
    making parts `lib:element maker`, `lib:change a part`,
    `ui:print designer`, `lib:stickers`; files `lib:ldr read and write`,
    `ui:brickify a 3d model` and the Studio, LDD and 3D ones above; shops
    and collections `ui:parts lists for shops`, `ui:my collection`;
    building together `ui:build together`, `lib:building together`;
    sharing `ui:gallery page`, `lib:directory`,
    `lib:comments on a shared model`, `ui:shared model page and card`,
    `lib:the Tested mark kept and shown`; accessibility `ui:accessibility`;
    AI `lib:design loop`, `ui:assistant on or off`;
  - where the others lead: `ui:download page` (no installer),
    `ui:parts lists for shops` (no prices), `ui:save as a studio model`
    (never opened in Studio), `ui:the booklet page by hand` (no flip marks),
    `ui:photo-real render`, `ui:tour` (the seven-step first build).
  The clips are muted, looping, `preload
  ="none"` with a poster, WebM then MP4 (Playwright's Chromium has no H.264, so
  a check there plays the WebM), and `compare.js` plays each only while it is on
  screen and never for `prefers-reduced-motion`. Judge it at 390 and 1280 px
  (site check's shots: the field scrolls inside its region on a phone, its row
  names held) and with Lighthouse on the preview (performance at least
  95 on mobile): `npx lighthouse@12 <preview>/compare --form-factor=mobile ...`
  as for the landing page.
- `plans page` (`web/plans.html`, `web/plans.js`), `POST /api/plans`
  (`api/plans.js`, `supabase/plan_interest.sql`) and `plan interest counts`
  (`tools/plan_interest.py`): Plans (2026-10-28, plans323; Free and Pro
  since 2026-10-29, gate M1 of docs/PLANS.md, plansite346; a pricing page
  since site356, called Plans in its nav, title and heading since
  plansname, 2026-11-03, with /pricing and /<lang>/pricing a 308 to it:
  Monthly or Yearly, yearly first, `[data-billing]` showing
  `[data-billed]`; every row side by side in `#compare`, a `.table.matrix`;
  when GET /api/plans says Pro is for sale, `web/plans.js` shows the
  `data-when="sale"` parts, Pro's Upgrade to Pro going to
  `/settings?upgrade=month|year#plan` with the choice made, and Admission's
  prices; off, the page as written, Coming soon). Free ($0, for
  personal and educational use: the web app and the desktop app, AI on your
  own Claude with no limit, 25 models kept with the account, saving to the
  device and exporting without a limit) and Pro ($8 a month or $80 a year:
  every model kept with the account, and commercial use, whose terms come
  with Pro; since 2026-11-02, docs/PLANS.md), Pro marked Coming soon; AI
  never counted on either; every account made before 29 October 2026 gets
  Pro with no end; education free; what stays free; six questions, one
  saying what changed and one whether you can sell what you make. No
  sentence says ChatGPT, or another AI's key, works in a browser (until
  keysafe, 2026-11-03, the CSP let only api.anthropic.com through).
  Nothing takes money (BRICKWORKS_BILLING off). Pro's Tell me when it's
  ready opens the interest form (a `dialog`): email, monthly or yearly, a
  line; Pro is kept as 'plus' (`api/plans.js` `PLANS`: the table allows
  Plus and Creator, which both mean Pro now; no SQL); take it off deletes
  the address's entries. The table is the server's alone (row security, every grant
  revoked, five security-definer functions for the service role), one row an
  address a plan, ten tries an hour from one place (an HMAC of its address,
  kept a day). The owner reads counts only; linked from every page's footer
  and in the sitemap; /privacy#plans says what it keeps.
- `plans from Admission` (`api/_billing.js`), `the Admission client`
  (`api/_admission.js`, UPSTREAM.md) and `GET /api/plans` (`api/plans.js`,
  `supabase/admission_snapshots.sql`): Free and Pro from Admission, built
  dark (2026-10-29, docs/PLANS.md unit U1, billing336). BRICKWORKS_BILLING
  is the one switch: off (unset) asks nothing and limits nothing; test or
  live with its own kind of ADMISSION_KEY reads an account's plan, its saved-models
  cap (25 on Free, none on Pro; AI is never counted) and the commercial_use flag, keyed by the Supabase
  user id of the session. Snapshots go in a server-only table, so a cold
  instance answers a paying person while Admission is down; with none, the
  answer is `unknown` and refuses nothing.
- `paying for Pro` (`api/plans.js` ?op=checkout, ?op=portal, ?op=webhook;
  `api/_billing.js` returnOrigin, agreed; `supabase/plan_consents.sql`),
  `your plan on settings` (`web/plan.js`, drawn by `web/settings.js` when
  `/api/people?op=me` says `billing`), `billing browser flow`
  (`tools/web/billing_flow.mjs`) and `the stand-in Admission`
  (`tools/web/admission_stand_in.mjs`, and in a unit's preview's own
  functions with `tools/deploy.sh --unit --billing-stand-in`): docs/PLANS.md
  U3 and M7, built dark (2026-10-29, pay348). Only while BRICKWORKS_BILLING
  is on: Checkout after the step before it (what Pro adds, monthly or
  yearly, the price, that it renews until cancelled, how to cancel, who
  sells it, a box nobody ticks but the person), the agreement kept first
  (four years, the server's alone); the portal for an account that pays,
  and Cancel Pro, the portal's cancel step (Stripe asks why, no answer
  needed, then confirms: three clicks; golive, 2026-11-03); Pro, paid or given, says what it includes, its
  licence linked to `/terms#commercial-use`;
  Admission's signed webhook forgetting what is kept of the account. Back
  to this site's `/settings#plan` (live: brickworks.diy). Off, each POST is
  the interest form's 422, and /settings draws and asks nothing of plans.
- `a deleted account's plan ended at Admission` (`api/account.js` ?op=delete,
  `api/_billing.js` eraseAccount; `web/plan.js` endsWithAccount, drawn by
  `web/settings.js`): a go-live blocker, built dark (2026-10-29, erase352,
  Bookwright's ADR-0014 decision 7, Admission's ADR-0004). While
  BRICKWORKS_BILLING is on, a deletion first asks Admission to erase the
  customer with `cancelSubscription=true`, so a subscription it pays for
  ends now (no refund, nothing charged again) before anything of
  Brickworks' goes; Admission down or refusing our key, nothing is deleted
  and the answer is a 503 saying so ("We couldn't cancel your Pro plan…"
  when what is held says they pay). A deletion that stopped later is
  finished by asking again: erasing finds nothing the second time. The
  answer adds `plan: {ended}` when a subscription ended. On /settings, while
  the Plan row shows a subscription, the delete form and the question
  before it say Pro ends now with nothing charged again, and the page after
  says it has ended. Off, Admission is never asked and the answer is as it
  was.
- `beta page` (`web/beta.html`, `web/beta.js`), `applying to the beta`
  (`api/plans.js` ?op=beta, ?op=beta_daily), `the beta's spots and months`
  (`api/_beta.js`, `supabase/beta.sql`), `the beta's owner queue`
  (`web/admin-beta.js` on the console's `/admin#beta`, `api/admin.js`
  ?op=beta, ?op=beta_decide, ?op=beta_waitlist, ?op=beta_grant,
  ?op=beta_switch; `/beta-admin` answers 308 to it) and `beta browser flow`
  (`tools/web/beta_flow.mjs`): the beta (2026-10-29, beta361), dark behind
  BRICKWORKS_BETA (off unless "open"; production's off). What testers get
  is what Pro is (2026-11-02, docs/PLANS.md): every model kept and
  commercial use; the desktop app is everyone's, so neither the page nor a
  mail offers it as theirs (the flow checks #get first, open or off). Off:
  /beta says Coming soon with no way in and no count, GET ?op=beta is
  `{beta: off}` and asks nothing, POST is 403. Open, /beta is the beta's
  hub (below); the application (what you'd build 20-800, AI, background
  and a line up to 160, a link https up to 300, two boxes a tester need
  not tick) is a tester's "tell us about you" there, at /beta#about
  (betajoin: shown once joined, the old ids #apply-form, #f-build,
  #apply-send, #apply-status; then where it stands), checked at the edge
  as the API takes it (422 with why), one an account (409; a declined one
  again after 30 days). beta_flow fills it by hand at 390, by keyboard
  alone from /beta#about at 1280, and reads a decline's date there. A link
  to /beta#about lands there, its title focused, once what is new and a
  tester's parts above it are drawn (web/beta.js newsAsked, testersAsked):
  landed before the hub's answer, its lists pushed the section 1297 px down.
  Spots 1-100 one at a time under the pool's row lock: proven on a
  throwaway Postgres (`tests/fixtures/beta/db_check.mjs`: two at once at
  99 give 100 and "full"; 120 from ten connections give 1-100 once each).
  Test accounts (resend.dev) have their own pool, 'test', so no check takes
  a real spot; `beta_test_pool(n)` sets it. Approval gives the month at
  Admission (ADR-0015, `PUT /v1/customers/{id}/comps/beta`, 30 days) when
  billing is the pool's mode (live for the 100, test for the checks'), else
  pending "Starts when Pro launches"; 403 api_comps_off and 409
  api_comps_full are said in the queue and Grant pending months gives them
  later (also the daily cron, once Pro launches). Admission gives a reason
  once, ever: a month given before that has ended or was revoked is said in
  the queue ("one reason gives one month, ever"), never counted as given.
  `GET /api/plans?op=beta_spots` is the public `{beta, cap, left}` for the
  pricing and home callouts (no sign-in read, cached a minute). Proven
  against Admission's real test mode on 2026-10-30 with throwaways: comp
  made at approval, ?op=plan Pro until +30 days, a repeat 200 with the same
  until, endComp, deletion erasing the customer. Emails (received,
  approved, declined, started, reminder) through Resend, plain and HTML,
  kept in beta_mail; a unit's preview has no mail key, so a test inbox's is
  `dry`. Prove: `python3 tools/minitest.py tests/test_beta.py` (pg and
  Postgres as tools/pgwhere.mjs finds them, else its database tests fail), then on a preview from
  `tools/deploy.sh --unit --billing-stand-in --beta-open`:
  `BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/beta_flow.mjs
  --url=<preview> --out=DIR` (ends "beta: all ok"); on any other deployment
  the same flow checks Coming soon and the refusal. Needs supabase/beta.sql
  applied.
- `the beta bar` (`web/betabar.js`, asked for by `web/theme.js`), `the
  homepage's open beta` (`web/index.html` #beta, `web/landing.js`) and
  `beta page` as the hub (`web/beta.html`, `web/beta.js`): betahome,
  2026-11-09, the owner's "elegantly update the homepage to advertise the
  beta testing period". While BRICKWORKS_BETA is open, every page (the
  server's /m/, /u/, /c/ too, by theme.js; never an embed or the consent
  page) has a bar, one quiet line of words since onecta (2026-12-06; a
  dot and Open beta, Report a bug and Join the beta as underlined words, its
  ×, nothing yellow): for a mouse a 32 px strip at the page's top; on a
  phone or wherever a finger works (`pointer: coarse`) the page's last line,
  after the footer, `--betabar-row` 0 so none of the top is held. At the
  top it is over the header, the whole
  width, in a room the page holds from its first frame (`:root[data-betabar]`
  set by theme.js, body padding-top `--betabar-row`), so it covers nothing,
  moves nothing as it comes and scrolls away with the page (pagebar,
  2026-11-23: docked at the foot it covered whatever reached the fold, an
  object page's tabs and its Like and Save; floating, the home's first
  post; bench/results/pagekit-2026-11-23/bar_check.mjs). The room is
  decided before the first frame and never comes or goes after but by the
  person's own act (betabar.js drawBar {act}: Settings' switch, Undo, a
  show in another tab): a page the server makes says the beta in its head
  (`<meta name="brickworks-beta">` just before theme.js, api/_settings.js
  sayBeta and betaSaid, from share.js, people.js and Talk's html senders,
  with when it was said, so an answer the browser heard since wins over a
  page the CDN kept: a set's, a day);
  a file page says it too, as the deploy found it (`tools/web/beta_stamp.mjs`
  after home_shelf in tools/deploy.sh: `--beta=open` for a `--beta-open`
  unit, else `--from=$HOME_FROM`'s ?op=beta_spots; every .html but b/ and
  e/, a page already saying it left; not read, none says it), so a first
  visit to /profile, /gallery or any file page holds the room only while the
  beta is open and asks nothing while it is off (pagefinish, 2026-12-28:
  every file page held 32 px and let them go, CLS 0.023 at 1280). A page
  that says nothing holds nothing on a guess: only an "open" heard holds it,
  and a strip heard open then comes from the next page. A console flip
  between deploys is heard within ten minutes; until the next deploy a file
  page keeps the beta it was written with, unless the browser heard since,
  and for a day at most: a page's word older than that is unsaid, and asks.
  The stand-in serves its file pages the same way, said an hour before the
  run (`tools/web/design_stand_in.mjs` serveSite); `--only=steady` reads it.
  Not heard (the server not answering), a held room keeps the strip
  without Join. A set's page held 48 px on a phone, then let it go as the
  server said off (checkdrift, 2026-11-23); `tests/test_beta_strip_room.py`
  holds what the server writes, what beta_stamp writes into file pages and
  theme.js's room from each (run in node, its storage and meta given). Open beta (to /beta), Report a bug
  (`window.brickworksReportBug({source: "site", from})` of web/bugreport.js,
  loaded on the first press; without it Send feedback's dialog as a bug),
  and Join (POST ?op=beta_join {via}; signed out the sign-in first, whose
  welcome's answer stands) or You're a tester; its x hides it in this
  browser until it is shown again ("brickworks.betabar.hidden" `"off"`; a
  number is a day's hiding from before, kept to its end) and says so in a
  snackbar (`web/toast.js`, `.toast.act`): "Beta bar hidden. Show it again
  in Settings." with Settings a link to /settings#beta-part and Undo, the
  keyboard on Undo, Escape putting it away (bugbar, 2026-11-13: before, a
  day's timer with nothing said, and no way back). Settings' Beta row has
  "Show the beta bar on every page" (`input[data-beta-bar-show]`; signed
  out, `#beta-bar-out` under the sign-in, shown with the gate where
  `<html data-beta="open">` says so, before the answer, which moved
  Assistant under it 170 to 220 px: pagefinish), shown or hidden at once
  (`showBar`, "brickworks:betabar" on window, the other tabs by the
  storage). Report a bug is in the account menu and Menu for everyone while
  the beta is open (`a[data-report-bug]`, `web/follow.js`), the bar shown
  or not. What the server said is kept ten minutes
  ("brickworks.beta"): signed in GET ?op=beta, signed out ?op=beta_spots;
  off, theme.js does not ask for the bar again for ten minutes, and nothing
  is drawn. The homepage's #beta sits under the first screen, after the
  community's places (#talk-latest, #community; landing): why to join, three
  points, and the way in for the visitor (signed out Sign up and join,
  signed in Join the beta, a tester Report a bug and What's new), the
  months of Pro left while any are; held from the first frame by
  `<html data-beta="open">` (theme.js, from what was kept), else put in
  only while its place is out of the window (under it, or scrolled past
  with the page kept where it was), so nothing in view moves.
  /beta: the line under the title (months left, or a tester thanked since
  their day), the way in, what testers get, how to report, this week's
  releases (`/changelog.json`, `tools/site.py --whats-new`, written beside
  the changelog), the questions; a tester's what to try, known issues and
  early features (GET ?op=beta_hub). Prove: `node
  tools/web/betahome_flow.mjs --out=DIR` (the stand-in, beta open and off,
  ends "betahome: all ok"; `--only=hide,back` for the x, its toast, Undo,
  Settings' choice and the menus' Report a bug; `--only=steady` for the
  header's top every frame of the first second at 390, open, off, open
  heard two days ago, off heard an hour ago and off heard since a set's
  page said open), then on a `tools/deploy.sh --unit --beta-open`
  preview `--url=<preview>` with `BW_BYPASS`: the months left are the
  deployment's (?op=beta_spots), and Join's focus is read a frame after the
  page has loaded and drawn, when web/beta.js puts it there.
- `joining the beta's testers` (`supabase/beta_join.sql`, `api/_beta.js`
  betaJoin, betaLeave, memberOf, betaTesters), `the beta's welcome at
  sign-up` (`web/beta-welcome.js`, `web/account.js` askAgeIfAsked, Settings'
  Beta row in `web/settings.html`/`settings.js`, the testers on
  the console's `/admin#beta/testers`), `the beta's welcome in the app`
  (`src/ui/sign_in_gate.gd`, `src/account/account.gd` join_beta, leave_beta,
  `src/ui/account_panel.gd`), `betajoin browser flow`
  (`tools/web/betajoin_flow.mjs`) and `betajoin probe`
  (`src/dev/betajoin_probe.gd`): betajoin, 2026-11-09. Joining the beta is
  a step of signing up. While BRICKWORKS_BETA is open, a new account (made
  in the last 7 days, never answered, no application) sees one welcome right
  after its code and the age question, on the site and in the app's sign-in
  screen: what Brickworks is, that it is in beta, what a tester does and
  gets, Join the beta testers (the default) or Not now, nothing ticked.
  Join makes it a tester at once (`POST /api/plans?op=beta_join {via}`, no
  approval, under the beta's terms); Not now (or Escape) is kept
  (`?op=beta_leave`), so it is never asked again. `GET ?op=beta` signed in
  adds `tester, state (tester|not_now|left|null), joined_at, welcome`, and
  /api/account's `beta` adds `open, welcome` while open. Settings' Beta row
  and the app's Account row say tester since, with Leave the beta or Join
  the beta testers, a press each. The month of Pro is untouched: the 100,
  owner-approved from the queue; telling us about you (POST ?op=beta) needs
  no boxes ticked from a tester, and makes anybody else a tester. Off:
  no welcome, no row, beta_join 403, leave allowed. The console's Beta lists
  the testers in its Testers tab (`GET /api/admin?op=beta_testers[&tests=1]`).
  Before beta_join.sql is applied: beta_join and the list answer 503, the
  welcome is never due, everything else as before. Prove:
  `python3 tools/minitest.py tests/test_beta_join.py`, then on a local
  server holding it (`BRICKWORKS_BETA=open MASTER_EMAIL=<test owner> node
  tools/web/relay_server.mjs 9960 --hold=feedback`, PG_BIN and PG_MODULE set)
  `node tools/web/betajoin_flow.mjs --url=http://127.0.0.1:9960 --owner=...
  --off=<a server without the switch> --before=<the same from the commit
  before> --out=DIR` (ends "betajoin: all ok") and
  `BRICKWORKS_API=http://127.0.0.1:9960 tools/probe.sh betajoin_probe`
  (and `-- off` against the server without the switch), at 1400x900 and
  1280x720 (PROBE_SIZE).
- `share a model file from the site` (`web/share-model.html`,
  `web/share-model.js`; the gallery's Upload a model file on its models'
  tabs, its empty state and Put yours here), `a BrickLink Studio file read in the browser`
  (`web/studio-io.js`) and `share model browser flow`
  (`tools/web/share_model_flow.mjs`): bringyours, 2026-11-20. A model made
  in Studio or any LDraw program shared from its file, nothing installed:
  read in the page (an LDraw file as UTF-8 or Windows-1252, a Studio `.io`
  unzipped by the browser's own DecompressionStream, its AES-256 or
  ZipCrypto lock opened with Studio's known password, Part Designer parts
  carried as sections of their own, Studio's own prints left as plain
  parts); no model refused in words with nothing sent; an LDD `.lxf` sent
  to the app (no web path into it yet). Shared as the app shares
  (`POST /api/share`: the same refusals, 13+ and may_publish), after the
  age question and, for an account with no profile (`op=me`), First steps'
  Make your profile alone (`firstSteps({profileOnly})`; Skip shares it with
  no name, as before; sitewalk2: a model shared without one had no name or
  Follow on its page; never for an account under 13, which the publish
  refuses in its own words; share_model_flow answers the ask and checks the
  credit): sent
  unlisted, drawn from its own `/m/<id>/scene.json` by `web/viewer3d.js`
  at the app's sizes (1200x630 link picture on its ground and cut-out,
  480x360 WebP card), and put on its version 1 by `POST /api/share?op=pictures`
  (byfix, 2026-11-21: owner only, newest version only, within 15 minutes
  of its publish, once, each picture checked as a publish checks it), so a
  share is one publish, listed as chosen at that publish, and its link is
  never taken down (taking it down and sharing it again cost two, and at
  the hour's last publish left the link down for the hour). A share stopped
  part way goes on from where it stopped (Try again); an answer lost on
  the first send says so, and Share it again uses a link of the person's
  made in the last 15 minutes with the same name and bytes (op=mine), not
  a second. The quota's words are the page's own sentences in every
  language. The form is each file's own (words typed for one file are not
  carried onto the next), the focus goes to the progress as it goes, and
  it says anyone with the link can download the file. A hostile `.io`
  (byfix): a member stated over 2 MB is refused before it is inflated, an
  inflate is cut off where its member said it ends, a damaged directory
  says damaged, Part Designer parts are carried in one pass (20,000 in
  0.4 s in node), and `readStudioIo` never throws.
- `a file's private lines left out of a shared model`
  (`web/private-lines.js`): byfix, 2026-11-21. An Author line holding an
  email address, and a meta line naming a place on the builder's computer
  (`C:\Users\...`, `/home/...`, `/Users/...`, `\\server\...`), are left
  out of every published file by `api/share.js` publish (the app's, the
  connector's and the site's alike; a `0 Name:` keeps its file's name, a
  `0 FILE` line is left as it is), and the site's page says what it left
  out. A listed publish is counted as one publish and one listing or as
  neither (`supabase/publish_listed.sql` `may_publish_listed`; before it is
  applied, the two counted in turn as they were).
- `send feedback` (`web/feedback.js`, `web/feedback.html`, the footer's
  and the account menu's Send feedback, `web/follow.js`), `send feedback in
  the app` (`src/ui/feedback_dialog.gd`, `src/ui/recent_log.gd`, Help in
  `src/ui/shell.gd`), `sending feedback` (`api/plans.js` ?op=feedback),
  `feedback kept and answered` (`api/_feedback.js`, `supabase/feedback.sql`),
  `the owner's feedback inbox` (`web/admin-feedback.js` on /admin#feedback,
  `api/admin.js` ?op=feedback, feedback_file, feedback_triage,
  feedback_reply), `your feedback on settings` (`web/settings.js`
  #feedback), the beta hub (a tester's part of `beta page`,
  `api/plans.js` ?op=beta_hub) and `early features for beta testers`
  (`api/_early.js`, `web/early.js`, `Account.early_on`,
  `Shell.EARLY_COMMANDS`; GET /api/account's `beta: {tester, early}`):
  beta374, 2026-10-30. A report is a kind (bug, idea, question), 3-4000
  characters, an address only signed out, and only what the person chose:
  a picture (PNG/JPEG checked by its bytes, at most 1.5 MB, re-encoded to a
  JPEG at most 1600 wide by the page or the app), the page and browser or
  the app's version and system, the open model as LDraw text and the app's
  last log lines (every one shown first). Checked at the edge (422 with
  why); kept by `feedback_send` with the rates in SQL (an account 10 an
  hour; signed out a place 5, an inbox 3, everybody 60; 429), a tester's
  marked beta, a resend.dev address's marked test; files in the private
  bucket `feedback` (`<id>/picture.jpg|png`, `<id>/model.mpd`), a file that
  did not store said in the answer. The inbox lists open reports by
  default (?tests=1 the checks' own; anybody else 404), filters kind,
  status and testers, shows the picture and downloads the model with the
  sign-in, saves a status (new, seen, planned, fixed, wont_fix) and a
  private note, and emails an answer through Resend (reply-to
  BETA_REPLY_TO when set; a test inbox with no key `dry`), kept with the
  report, which marks a new one seen. The settings page shows a person's
  own, never the note. Deleting the account deletes its reports, answers
  and files; the beta's daily run erases test reports after a day and
  signed-out or closed ones a year after they last changed. Before
  feedback.sql is applied every route says "Feedback is not open here
  yet" (503) and the pages say so. Prove: `python3 tools/minitest.py
  tests/test_feedback.py` (a throwaway Postgres with beta.sql and
  feedback.sql: tests/fixtures/feedback/db_check.mjs and api_check.mjs;
  PG_BIN and PG_MODULE as for test_beta.py); `tools/probe.sh
  feedback_probe --shots=DIR` (ends "feedback probe: all ok": Help, Send
  feedback… opens, attaches, refuses, fits a short window, sends to a
  stand-in; Beta hub only with the early feature); and `feedback browser
  flow` (`tools/web/feedback_flow.mjs`, preview check [feedback]): on a
  deployment before the SQL, the dialogs and the 503 in words; all of it
  on a local server holding the SQL in its own Postgres (`the feedback
  stand-in`, `tools/web/feedback_stand_in.mjs`, `--hold=feedback`) with
  MASTER_EMAIL a resend.dev throwaway passed as --owner (never the real
  owner): the visitor's idea with a chosen picture, A's bug from the
  account menu at 390 and from the app's Help, B approved to the beta and
  its hub, the inbox's filters, picture, triage and answer, A's settings,
  and the deletions. Its head has the commands; it ends "feedback: all ok".
- `report a bug in the app` (`src/ui/feedback_dialog.gd` open_report,
  `src/ui/picture_marks.gd`, `Shell.report_bug` and its top-bar button,
  `Main._offer_reports` and `_on_script_error`, `RestoreNotice.offer_report`,
  `RecentLog.on_error`), `report a bug on the site` (`web/bugreport.js`,
  `window.brickworksReportBug`, and `web/feedback.js`'s report mode), the
  `bugreport probe` and the `bugreport browser flow`: bugreport, 2026-11-09.
  While the beta is open (GET /api/account's `beta.open`, from
  BRICKWORKS_BETA through `betaMode()`), a signed-in person has Report a bug
  beside Account in the top bar; Help › Report a bug… and Alt-Shift-R
  (every preset, docs/app_ux3/keys.md) are there with it shut too. Each
  opens the report over the model in one press: a bug chosen, what
  happened, what was expected (a bug's; api/_feedback.js writes it under the
  words as "Expected: ..."), the window's picture large with a drag to mark
  the spot (red with a white halo, drawn into the JPEG in the picture's
  pixels; `details.marks` "x,y,w,h;..."), Leave the picture out, the
  version ticked, the model and the log not, and "What will be sent" in a
  line. A script error the engine logs (Logger SCRIPT, once each, at most
  five a run, only with the beta open) is said above the model with Report
  this, which opens the report with the log lines up to it ticked and the
  error in `details.error`. Sent: "Thank you. Report #N is in." and Your
  reports, /settings#feedback, where each is listed with its number and
  where it stands. On the site, `brickworksReportBug()` (the beta bar's and
  the menus' Report a bug load web/bugreport.js on the first press) draws the page itself to a canvas
  (no screen-share prompt; images of other origins left out) and opens the
  same report over the page; signed out it asks for a sign-in first. Prove:
  `PROBE_SIZE=1280x720 tools/probe.sh bugreport_probe` and at 1400x900
  (ends "bugreport probe: all ok"; a throwaway signed in through the
  screen, a stand-in for the deployment, the sent JPEG read for the box);
  `bugreport browser flow` (`tools/web/bugreport_flow.mjs`, preview check
  [bugreport]) on a unit's preview with `tools/deploy.sh --unit
  --beta-open`: the site at 390 and 1280, two boxes and Clear the marks
  (none drawn, the count line and what will be sent say so; bugbar,
  2026-11-13: it had no listener), Leave the picture out and put back, at
  390 sent with no marks (no `details.marks`, none in the kept picture), at
  1280 the kept picture read from the
  bucket for the box (within 2 px), Your reports, Escape and Cancel; the
  app's top bar; with the beta shut, no button. Ends "bugreport: all ok".
  Its throwaway is a new account, so with the beta open the app shows the
  beta's welcome over the builder first, and nothing else is pressable or
  told to the page till it is answered: bugreport_flow and feedback_flow
  answer it Not now with `answerWelcome` (`tools/web/browser.mjs`), which
  asks GET /api/account whether it is due, so a welcome due and never
  shown fails; their accounts are minted with `{ welcome: false }` so it
  is left for them to meet. Every other flow needs nothing: each account
  `mintSession` or `mintCode` makes (`tools/web/session.mjs`, so every
  `signInContext` and `launch({ ownAccount: true })` too) has the welcome
  answered Not now before a page asks who it is (`notNow`: the
  deployment's own beta_leave, only when beta_member says it is due, never
  for the owner), as `answerAge` answers the age question (welcomeall,
  2026-11-10). The shared test account is never due (made long before the
  seven days). beta_flow, betajoin_flow, bugreport_flow and feedback_flow
  mint with `{ welcome: false }`; a new flow that means to meet the
  welcome does the same. `tests/test_flow_accounts.py` holds which cases
  answer it.
- `compare media` (`tools/web/compare_media.mjs`): retakes every picture and clip
  of `/compare` from the live app in a real, headed Chromium window on
  SwiftShader, its tabs and address bar in the picture (ffmpeg's x11grab):
  `heavy xvfb-run -a --server-args="-screen 0 1600x1000x24" node --env-file=.env
  tools/web/compare_media.mjs --out=shots/compare`, about eleven minutes, then
  `node tools/web/compare_media.mjs --encode` writes `web/img/compare-*` (crops
  in `CROPS`). Each scene reads back what it did and fails the run if it did not
  happen: the castle, kart, orrery and tree open (by `?model=`, as the home
  page's links do: typing into Open…'s list in software let the first letters
  through to the app as keys, and K left the kart cut away), Simulate
  mechanism's readout naming Mars, Play playing, Check stability saying how
  many studs inside, the booklet's tab with pages. Look at every picture before
  encoding: a menu that did not open still makes a picture.
- `the assistant, as a person uses it`: `tools/web/assistant_flow.mjs` pastes a
  key, asks for a small house and records every answer from Anthropic, with a
  screenshot at each step. With its default fake key it is free and proves the
  path: the key is taken, the request leaves the browser and reaches Anthropic,
  and the refusal reads "Anthropic refused that key…" with the form back. With
  `--key=-` (reads `BW_KEY`) it watches a real design start. With
  `--recorded` it answers Anthropic in the browser itself, from
  `tests/fixtures/sketches/lighthouse.json`, and proves Sketch first: three
  cards, the sketches asked of Sonnet 5.5 at medium, sketch 2 pressed, and the
  design asked of Opus from it; against a local export (`serve.py`) it is the
  way to see a change to the panel before a deploy. The live site was
  reported as "the assistant doesn't work at all"; it was answering — four 200s
  in ninety seconds — while showing nothing, and no check had ever pressed
  Build. On a preview set `BW_BYPASS`; it goes in the first address only, as a
  cookie for that domain, never to Anthropic. It clicks controls by name: the
  web build publishes their centres as `window.brickworksControls`
  (`main._tell_page`), after a fixed-position click landed on a paragraph and
  typed the key into the app as shortcuts. It also says where the model's own
  part of the window is ("view") and the parts list ("parts list"): at a device
  ratio of two the panels take far more of the page, and the cursor check's
  "middle of the model" was the parts bin there. `window.brickworksCursor` is
  the pointer's state (`Cursors.show_state`), for `tools/web/cursor_check.mjs`.
  A centre is published only once the control has stayed there for a
  telling (`Main._page_places`): one shown in the frame the page was told is
  not laid out yet, and the warning that the browser may clear the models is
  offered in that frame every second, so its Download my models was published
  440 px from where it is drawn and keep_flow pressed nothing, one run in two
  (2026-10-14; `page_places_probe`). One cut off by a list it is in,
  scrolled past it, is marked `clipped` (`Main._cut_off`): at 130% on a
  phone held sideways Settings' Interface size was published inside the
  window, behind Done, and app_a11y's tap pressed Done (uifix); a check
  scrolls to it first. It carries `list` too, the part of that list that
  shows ({x, y, w, h}), where `clickStill`'s `intoSight` turns the wheel
  (its scroll bar first): the Share form's List it in the gallery lay
  wholly under the form's foot, and no place guessed beside it scrolled
  anything (nightreds, 2026-11-24; `page_places_probe`'s "a control under a
  list's foot"). So a control is in the map about a second
  after it appears, and gone from it at once, and a flow that reads it once
  right after showing a control can miss it: each waits for the controls it
  needs, as a person waits for a panel (`controlsWith(page, names, ms,
  {any})` in `tools/web/browser.mjs`, up to 10 s; fit_check, app_shot,
  booklet, cursor, freeze, idle, placeholder and progress; the cursor check
  waits for the controls panel's Done to come and to go). Still, what a flow
  clicks must not move once it is on screen: LEGO Art's brief sat over a
  description that grew from one line to three a moment after the dialog
  opened, the click landed on the text, and the brief was typed into the
  model as shortcuts. A menu reached by keys is not searched like a list:
  each letter moves to the *next* line starting with what has been typed,
  and the search starts again when two keys reach the app more than two
  seconds apart, as one slow software frame makes them. Type only a prefix
  no other line in that menu shares (E for Export), and go by the arrows
  from there. "BrickLink Studio" swung between two lines and downloaded the
  wanted list on a busy machine.
- **This tab's build gone** (oldtabs, 2026-12-22): a file a tab fetches from
  its own build after its start (a pack, the late code, a language, a
  knowledge file, the tracer) answering 404 asks `/version.json`; another
  build live, the page knows its build is gone (`window.brickworksGone()`
  names the file, `brickworksPacks[name].gone`), never retries it, and the
  app asks "Brickworks has been updated" with **Reload** and why ("...only in
  the new one", `UpdateOffer.gone`, `NewerBuild.gone`); the data pack gone
  at the start says the site was updated while the page loaded. A release
  carries the last four live builds (`web build and deploy`), so only an
  older tab meets it. **`oldtabs browser flow`**
  (`tools/web/oldtabs_flow.mjs`, local only): `heavy tools/export.sh web`,
  then `heavy node tools/web/oldtabs_flow.mjs --export=build/web --port=PORT
  --out=DIR`. It places the export under /b/aaaaaa1/, serves it with
  serve.py, opens the house, renames it and deletes a part; releases
  bbbbbb2 carrying aaaaaa1 through `keep_builds.py` (fetched from the
  running server as from the live site): fonts, hdri, French, a knowledge
  file, the late code and the tracer all come; then removes aaaaaa1: the
  primitives give up at once, Spanish is refused, the question shows, and
  Reload comes back on bbbbbb2 with the same name, parts and tab session.
  `update probe` plays it with `NewerBuild.pretend_gone`.
- **A newer build is live** (2026-10-13): `ui:newer build banner`
  (`src/ui/update_offer.gd`), `lib:newer build` (`src/net/newer_build.gd`)
  and the page's half in `src/boot/shell.html` ("A newer build"). `deploy.sh`
  writes `/version.json` at the root of every deployment, served `no-store`,
  beside the immutable `/b/<sha>/version.json`. The page knows its own build
  from its address (`/b/<sha>/index`; served from a folder, the version.json
  beside the build, read as the page starts) and asks `/version.json` on
  focus, on being shown again, and every 4 minutes while in view, never twice
  in 20 s. Once it names another build: `window.brickworksNewer()` says which,
  the app shows "Brickworks has been updated" with **Reload** in the strip
  above the model (control `update_reload`), and the page holds back every
  write and delete outside the tab's own `user://sessions/<id>/`
  (`holdBack`, listed by `window.brickworksHeld()`); a file changed before
  the newer build was seen is still stored. A write held back stays waited
  on (closing asks), and another tab's save of that path is never copied
  over it (pull), though the app is told of it. The app refuses a save to the
  shared models with `NewerBuild.REFUSAL` (`ModelStore._write`) rather than
  saying "saved" for a file never stored, and Claude is told once over the
  connector (`CommandSocket.NEWER_WORDS`). Reload writes the working model at
  once (`ModelStore.write_now`), waits until the browser has stored it, then
  reloads into the same session. Past `wait_s` (120 s) with it still not
  stored (storage full), it does not reload: the strip says "Not in this
  browser's storage yet" and the button turns to **Reload anyway**, the
  person's to press (phonefeel2: it reloaded regardless, and Safari asks
  nothing before a write on its way is lost). From then on the strip
  follows the storage both ways (phonefeel3, pfrev2 L1): the write landing
  later brings back "Brickworks has been updated" and **Reload**, which
  waits for the store again; a newer write out says not stored again. The
  strip's words are in de/fr/es. The sign-in in localStorage is not held
  back (a renewed session not kept would sign every tab out).
  **`update probe`** (`src/dev/update_probe.gd`, headless): the page's
  word played with `NewerBuild.pretend`; banner, the refusal, the working
  model written at once, Reload writing before it reloads, no reload past
  the wait with the model unstored (`stored_now` stood in for) until Reload
  anyway is pressed, the strip's words following the store both ways and a
  Reload pressed after they came back waiting for the store, Claude told
  once.
  **`reload browser flow`** (`tools/web/reload_flow.mjs`, real Chromium,
  `.env` sourced): `node tools/web/relay_server.mjs 8790 --static=build/web`
  then `node tools/web/reload_flow.mjs --url=http://127.0.0.1:8790/app
  --out=shots/reload`. The newer build is simulated by handing the browser
  another commit for `/version.json`; with `--next-deploy` against an alias
  nothing is simulated and it waits for the next deploy there (`vercel alias
  set <url> <alias>`). A model renamed and changed, the newer build, a focus:
  the banner within seconds; then Save and a deleted part, with another page
  of the site watching IndexedDB every 500 ms: the tab's own autosave lands
  and nothing outside its session is added, changed or deleted up to the
  reload; another part deleted and Reload pressed at once: the page reloads
  asking nothing, in the same session, with the model part for part under its
  name, and no banner. Against the build before (a7a0099, tabs merged) 5
  checks fail: no banner, no `brickworksNewer`, and Save stored
  `models/Reload Flow House.ldr`, `command_costs.json` and two folders after
  the newer build was seen. Two deploys apart, for real (2026-10-13): a
  preview of ffeb8db aliased to a test address, the flow started there with
  `--next-deploy`, a preview of 9f72c2d (`--no-export`) aliased over it; all
  20 checks passed, the banner within 6 s of the focus, and the page came back
  on 9f72c2d. The alias answered the old `/version.json` for a few seconds
  after `vercel alias set` (Vercel's edge, `age:` on a `no-store` file), which
  is why the flow polls it rather than reading it once.
  **`list changed check`** (`tools/web/list_changed_check.mjs`, `node
  tools/web/relay_server.mjs 8790` and `.env`): a tab played from the script
  says hello with one build's tools and again with a newer build's, both ways
  in (`?t=` and OAuth, one throwaway account). initialize says
  `listChanged: true` and hands out a session id on both; after the newer
  hello the next call is `text/event-stream` with
  `notifications/tools/list_changed` ahead of the answer, once; a client
  sending `Accept: application/json` alone is told in words at the end of the
  call's answer, once. Before: 9 of its checks fail (`listChanged: false`,
  JSON every time, no session id on `?t=`). It passes against a preview too
  (ffeb8db, 2026-10-13): Vercel's function sends the event stream as one body
  (`response.end`), and the root `/version.json` there is `no-store`. Needs `relay_lists`
  (`supabase/relay.sql`, applied to the live project 2026-10-13). The
  desktop's port is checked by `mcp_probe` (`_list_changes`: a session id
  carrying a hash of its list, an older id told as a stream, GET with
  `Accept: text/event-stream` is 405), and `tools/brickworks_mcp.py` by
  `tests/test_mcp_list_changed.py` (the real bridge and a stand-in app on a
  port of its own, restarted with a newer list; the bridge's copy of the list
  goes to a file of the test's own via `BRICKWORKS_MCP_CACHE`). The other
  relay checks play a client that reads an event-stream answer as Claude
  does (`connector_probe._claude`, `oauth_probe.call`): a probe whose tab says
  hello with a list of its own is told the tools changed, and read only JSON.
- `village`: the Brickworks village (`api/_village.js`, `supabase/village.sql`,
  `supabase/founders.sql`; village, 12-13). Every first build becomes a house on
  the next plot of one shared village: the guide's end card has **Put it in the
  village** (`src/ui/first_build.gd`, `Main.village_it`: the door `Account.ask_for
  "village"`, the house published by link with `SharePanel.make_link`, then
  `POST /api/share?op=village_place {model}` -> `{plot, again, founder, by, page}`, a
  house wider than 14 studs or taller than 20 bricks refused 422 with why). The
  end card waits on the village (villagefixA, uxaudit13 #1): its 45 s clock is held
  while the house is on its way in (`FirstBuild._end_waits`: the sign-in, a code
  from the mail, the age question) and starts again from the answer; an answer
  after the card was put away goes to the bell (`village_in`, See it) and the
  status line (`_tell_away`). With no profile name (`by` null) the card then asks
  **The name on your plot** (`first_build_name`, Save name, Skip keeps "a
  builder"; uxaudit13 #3), saved as the profile's name by `Main.save_profile_name`
  (also Build together's), so the plot, the wall and the unfurl say it. Check:
  `PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --village`.
  **The door shows the street first** (villagedoor, 12-26, APP_UX16 F3): signed
  out, `Main.village_door` sends the house's text to `POST /api/share?op=village_try
  {model}` (no session; `villageTry`: the street drawn with the house standing on
  the next free plot, its ground marked out under it, framed as a house's card;
  `{plot, picture (JPEG base64), width, height}`; 413 over `TRY_MOST_TEXT` /
  `TRY_MOST_PARTS`, 422 over the plot; counted before anything is read or drawn
  by `may_act`, 10 an hour from one address (`TRY_PER_ADDRESS`, the address keyed
  as `_unlisted.js addressOf` keys it) and 300 an hour from all (`TRY_ALL`), 429
  over either; the same house again within 2 minutes answered from memory
  (`keptTry`, nothing drawn or counted); only the street near the plot drawn
  (`nearTried`); each geometry fetch 5 s, nothing fetched past 9 s; it writes a
  count, so a reading relay refuses it and the door asks in its old words) and puts the door up with that picture over
  "Plot no. N is free: sign in to put your house there" (`Account.ask_showing`,
  `SignInGate` `signin_picture`, said to the page as `brickworksAccount.door.picture`
  [w, h]); N is the live next plot, never held. No picture in 10 s: the door in its
  old words. The end card stays as it was behind the door (`village_state` "door")
  and says "Putting your house in the village…" only once somebody is in, then
  publishes and places with no second press (`FirstBuild._place`). A sign-in that
  takes the page away (orangecheck, Google, GitHub on the web) keeps the act for
  the tab (`Account.leaving`, sessionStorage `brickworks.after_sign_in`, 30 min);
  back signed in, `Main._maybe_village_back` opens the first house and
  `FirstBuild.resume_village` puts its end card up again and places it (else
  Welcome back's path, the answer in the bell). Checks: `tools/probe.sh
  villagedoor_probe` (the gate with the picture, Not now, signed in at the door),
  `first_build_probe -- --village` (i'''), and `first_build_flow --to-end --village`
  behind a `--live-db` relay (the street at the door, the card "door" at the mail,
  `share.village_place` sent with no press after the code).
  `/village` (`op=village_page`, `?house=N` rings house N and is the share card),
  `/village/scene.json` (3D), `/village.png` and `/village/N.png` (drawn from the
  houses' own parts by `api/_flatlay.js drawModel`, the house ringed);
  `GET /api/share?op=village` (the home's row in `web/index.html #village-row`
  and the feed's moved-in post, `web/home-feed.js movedPostHtml`) and
  `op=village_mine` (Find my house). The page is a view the counter keeps
  (`tools/insights_names.py SERVER_PAGES`), and its buttons are presses:
  `village_build` (Build your house),
  `village_find` (Find my house), `village_share` (Share your house;
  guidecount). A report from the village (`report` with
  `village: true`) hides the house until the owner dismisses it in /admin ›
  Moderation (`hidden_by`). **Founding builders**: the first 100 to make
  something public (a house, a model listed, an entry, a Talk post:
  `claimFounder`, `rpc/founder_claim`) carry "Founding builder · no. N" first
  among their profile's awards (`api/people.js achievementsOf`), on their house
  and their moved-in post. Check accounts (resend.dev) are numbered in the test
  village and the test founders, which no person's page shows. **Never an empty
  room** (villageseed, 12-13): the street is drawn at least a row long and always
  through the next plot (`streetEnd`, `villageText {through}` -> `waiting`), the
  next one marked out in white dashes in `/village.png` (`markOut`, `groundOf`;
  `drawModel`'s `marked.corners`) and said under the picture ("Plot no. N is
  waiting for your house" with Build your house), with no house too, and the og
  card is the street. Plot no. 1 is the house's own (account handle
  `brickworks`, `isHouses`): "The first house", by Brickworks, put there by
  `tools/web/village_house.mjs` (the house account's publish by link, its card,
  then `op=village_place`, from `tools/house_models/preview.sh
  tools/web/gallery_seeds/first_house.json DIR gpu`); it is not counted in
  `op=village`'s `count` nor the lede's builders, makes no moved-in post, and is
  never a founding builder. Check: `tools/web/village_flow.mjs` step 0 (empty and
  house-only villages, 1280 and 390, light and dark, de/fr/es); read-only, plot 1
  in production's `village_houses` (test false, the house's account). A copy's
  Build your house is `/app?lang=<code>&tour`, never `/<code>/app` (the deploy
  routes /app alone: uxaudit13 #2 was a 404 live): `tests/test_village.py`, and
  `village_flow.mjs` step 6 (each copy's app links, and every other link in its
  main answers). Signed in, its header is the person's (`web/follow.js`, as on
  every page the server makes with the header: `tests/test_village.py` scans
  `api/*.js`; uxaudit13 #8): `village_flow.mjs` step 7. A visitor with a house
  (`op=village_mine`) gets **Share your house** (`#village-share`, the page's
  primary then, and on their own card in place of Report, where a phone opening
  ?house=N lands; `web/village-page.js shareMine`): the site's share sheet
  (`share-sheet.js sheetFor`/`wireShare`) with `/village?house=N`, Copy link,
  the places to post it and the phone's own sheet (uxaudit13 #5; step 7).
  `/village/N.png`, the house's share card, is framed on the house
  (`drawModel {fit}`: its ringed box half the picture's height, its neighbours
  at the sides) and its og:title names its maker ("<name>'s first house in the
  Brickworks village"; uxaudit13 #6): step 3 measures the ring on the card.

## How to reach it

```sh
tools/deploy.sh                 # a preview URL
tools/deploy.sh --prod          # the one brickworks.diy points at: ship.sh's alone (SHIP_DEPLOY), or PROD_BY_HAND="why"
tools/deploy.sh --promote=URL   # brickworks.diy onto a checked deployment of HEAD (ship.sh's)
tools/deploy.sh --no-export     # deploy what is already in build/web
node tools/web/check.mjs --url=https://brickworks.diy/app --out=shots/deploy.png
VERCEL_BYPASS=… node tools/web/site_check.mjs --url=<deployment> --out=shots/site
python3 tools/site.py /tmp/site && (cd /tmp/site && python3 -m http.server 8098)   # the pages, as files
python3 tools/web/serve.py build/web 8099    # locally, with the isolation headers
# ...and standing in for the deployment on a slow network: /api/account names
# its own /parts/, served from the directory after a delay (see parts.md previews)
python3 tools/web/serve.py build/web 8761 --parts assets/generated/parts --delay 2500
# the export and the deployment's functions together, for the connector
set -a; . ./.env; set +a; node tools/web/relay_server.mjs 8790 --static=build/web
node tools/web/freeze_check.mjs --dir=build/web --out=shots/freeze   # a big design, timed
node tools/web/idle_check.mjs --dir=build/web --out=shots/idle       # nothing drawn standing still
node tools/web/idle_check.mjs --url=http://127.0.0.1:8761/index.html --floor=none   # ...on no floor, its shadow showing
```

## How to check it

Static: `pyright` covers `tools/web/serve.py`. Nothing static covers the endpoints.

Static: `for f in api/*.js; do node --check $f; done`.

Runtime — safe to run against production:

```sh
node tools/web/knowledge_check.mjs --dir=build/web   # the real-set index stays out of arrival and comes when asked (.env sourced)
curl -s https://brickworks.diy/api/account | python3 -m json.tool
curl -s -o /dev/null -w '%{http_code}\n' -X POST https://brickworks.diy/api/account
curl -s -w ' %{http_code}\n' -X POST 'https://brickworks.diy/api/mcp?t=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa&i=checking1&op=hello' \
  -H 'content-type: application/json' -d '{"tools":[]}'
```

Proves it when: the GET is `200` with `enabled: true`, a `url` and publishable
`key`, `assistant: "own_key"` and a `parts_url` (the Supabase storage bucket);
the POST is `405`; and a hello with no sign-in is `401`. The deployment before
2026-10-11's accounts answered `enabled: false` with no `url`, and took any
hello.

A model shared by link, every endpoint and every refusal, against the real
functions, database and bucket (three throwaway accounts, deleted at the end
with their rows; every model it publishes is taken down or swept first, so no
file is left; `CRON_SECRET` from `.env` for the sweep; about 40 s locally):

```sh
set -a; . ./.env; set +a; node tools/web/relay_server.mjs 8790 &
node tools/web/share_probe.mjs --url=http://127.0.0.1:8790 --master
BW_BYPASS=$VERCEL_BYPASS node tools/web/share_probe.mjs --url=<deployment> --master
```

The gallery's part of it (since 2026-10-13, two more throwaway accounts;
`--master` signs in as `MASTER_EMAIL` the way the tests sign in, to take a
model out; without it that part is skipped and said to be): listed, a model
is ahead of every card listed before it in `?op=list`, the page newest first,
with its name, author, count, link and picture, no owner, 24 a page (another
flow's test model listed after it may be ahead: the release runs two flows at
once against one database, and a check that wanted it first held m115 and
m122; `tools/web/gallery_order.mjs` judges where it stands); one shared unticked is not there; the list `no-cache`; a page
outside 1 to 400 is 400; `listed: "yes"` 400; a name that is markup listed
later is ahead of it, comes back from the list as text and is escaped on its
page; a copy published with `remixed_from` says it on its page with a link and
in the viewer's JSON, and still knows after a republish that does not say;
`remixed_from` that is not an id 400, one that never was stored as none;
unticked and republished it leaves the list and keeps its link; ticked again
it is back; unpublished it leaves, and the remix's page stops naming it;
another account asking to take it out 404, signed out 401; the owner's admin
answer lists it with its account, takes it out (200), it leaves the list, its
link works, its owner listing it again 409 and publishing it unlisted 200, an
unknown or malformed id 404 or 400; six listings an hour then 429, a listed
model republished still listed, and publishing unlisted unaffected; with the
publishable key, `listed`, `listed_at` and `remixed_from` refused (readable
before `no_client_access_models.sql`), `barred` not, the listing log closed
and `may_list` not callable. 120 checks with
`--master`, about a minute locally.

The directory's part of it (since 2026-10-13, one more throwaway account):
the gallery's kinds the app's, in its order (read from `model_kinds.gd`); a
description with control characters out and blank lines one, tags in lower
case once each, the too short left out, a kind and a licence; 2 steps,
Brickworks's own, not Technic, counted from the file; refusals for a
description over 1000, nine tags, tags that are not words, a kind or a
licence that is not one (400), a small picture that is not a WebP (415) or
over 64 KB (413); a file by another tool with steps is its builder's own; three
gears (one by its old number) and a brick are Technic; a card with kind,
tags, licence, steps and counts and no owner or description, its small
picture at a versioned address and served as published; fourteen questions
(a word of the description, a word's start in capitals, two words of the
name, a tag's plural, the credit, a tag, two kinds, two sizes, instructions,
Technic, two filters at once, a word nothing has) each finding what it should
and nothing it should not; six malformed questions 400, and punctuation and
markup asking nothing of the query's syntax; a view counted for a person's
first look and another person's, not for the same person again, a crawler,
a headless browser, a link preview, curl, another site's page or no Fetch
Metadata, an unknown link or a bad id (400); most viewed and most remixed in
order; a CC BY version of a CC BY-SA model 422 and a CC BY-SA one listed; a
listed version of an all-rights-reserved model 422, by link allowed; the
page with the description escaped and its lines, tags and kind as links,
the licence with whom to credit, 2 steps and its counts, the remix as a
card, the site's stylesheet, header and footer with the notice, a canonical
link and its description in the card, its policy; the remix's page naming
it and its line; republished saying nothing, all of it kept; unlisted, the
remix's page saying "a model shared by link" and the viewer's JSON naming
nothing; republished without a small picture, gone from the page and its
bucket, and that bucket not public; emptied, emptied, the licence kept; the
owner's list with what each says; with the publishable key, the new columns
readable, `search` not, `model_stats` and `model_views` closed, and the
three functions not callable. 201 checks with `--master`, about two minutes
locally (2026-10-13).

People's part of it (since 2026-10-13, one more throwaway account): who-am-I
signed out 401, a new account with no profile and no lists; eight refusals
of a profile (handles of two letters, a symbol, a trailing hyphen, two
hyphens together, 25 letters; one kept for the site 409; no name; about-you
over 300), signed out 401; made with its handle lower-cased and its name and
about-you cleaned; somebody else taking it 409; the profile listing only the
listed, credited model, never one shared without a name or by link only, and
never the account; `/u/<handle>` with the name escaped, that card alone, a
canonical link and the site's header; an unknown handle 404; the credited
model's page "Shared by" a link to it and the nameless one's not; a card's
`by`; likes (signed out 401, `on: "yes"` 400, an unknown link 404, 1, again
still 1, another account 2, unliked 1, the page "1 like", most liked in
order, marks); a model shared by link kept in favourites, in nobody else's,
signed out 401; a private list (made, two models in it, somebody else
changing it 404, asking for it 404, no page) seen whole by its owner, made
public showing anybody only the listed model, its page escaped with that card
only, marks naming it, somebody else deleting it 404, its owner deleting it
and its page gone; the five tables closed to the publishable key,
`profile_page` not callable, and schema.sql's `profiles` as closed as
before. 254 checks with `--master`, about two minutes locally.

The pages and actions in a real browser, on a deployment (two throwaway
accounts, deleted at the end with everything of theirs; one sign-in code sent
to a Resend test address that delivers nowhere):

```sh
BW_BYPASS=$VERCEL_BYPASS node tools/web/people_flow.mjs --url=<deployment> --out=shots/people
```

Proves it when it ends "people can sign in from a model, like it, keep it,
collect it and be found by name": see the steps in its header — a signed-out
visitor's Like opening the dialog (`1_sign_in_dialog.png`), the code minted
on the test side typed in, the like going through with the count, Favourite,
a collection made with the house in it (`2_model_marked-laptop.png`);
`/profile` with no profile yet offering two fields on its Saved tab, the
house in favourites, a name and handle making the profile drawn at once,
Edit profile's words shown with no reload, the collection made public with
its page (`3_profile-laptop.png`); `/settings` with the address and Claude,
and the account deleted there; `/c/<id>` and `/u/<owner>` signed out
(`4_collection-laptop.png`, `5_profile_public-laptop.png`) and `/u/<visitor>`
with the public list; and the model page (with the collection panel open),
`/profile`, `/c/<id>` and `/u/<owner>` at 390 px with nothing sideways
(`6_*-phone.png`); no console error or refused request.

Moderation's part of it (since 2026-10-13, two more throwaway accounts;
`--master` for the owner's half): six names refused (abuse spelt round, the
LEGO Group's mark, a licensed name run together, as a tag, a credit with
abuse, a description with a slur) and a description saying what inspired it
allowed; a handle with the mark 409, a profile's licensed name 400, a
collection's abusive name 400; reports signed out and signed in, of a model,
a profile and a collection, five refusals, six an hour from one visitor then
429; the owner's queue with what was said, the contact and the account and
never the reporter, a report let go, anybody else letting one go 404; a model
taken out with its file barred and its reports settled, the same file at a
new link 409, by another account with its line endings changed 409, by link
only allowed, a different file allowed; the account taken out by one of its
models — every model of it out, its profile and public list 404, anything new
listed 409, by link allowed, listed as taken out with why, anybody else
taking one out 404, let back in and listing again; twenty collections an hour
then 429; `/sitemap.xml` with the site's pages and every listed model and none
taken out; and the four tables and three functions closed to the publishable
key. On a deployment, also the list's and a model page's second asking
answered by the CDN (`x-vercel-cache` HIT or STALE). It removes what it made
that does not go with its accounts (barred fingerprints, reports by handle,
its accounts' counts). 304 checks with `--master`, about two minutes locally.

Test models' part of it (since 2026-10-17, `supabase/test_models.sql`): every
model it publishes is a test account's, so every list it checks (the gallery,
a profile, a collection, the remix and search questions) is asked with
`tests=1`, and beside them what a visitor gets: the row marked `test` (read
with the secret key); the visitor's list, past the CDN and as the CDN gives
it (the address `/gallery` asks), without the probe's listed models, twice;
the `tests=1` answer `private, no-store` and, on a deployment, answered by
the function a second time, never the CDN; `tests=maybe` 400; a profile's
JSON and page without `tests=1` showing 0 models; a public collection's JSON
and page without it showing none; the sitemap with none of the probe's
models or profiles; `test` closed to the publishable key. 288 checks
locally and 291 on a deployment, without `--master`. On preview
brickworks-k5c2nla0r (2026-10-17) a watcher polling the public list every
5 s through the run saw up to 15 test models listed and none shown to a
visitor in 31 polls, nor in the sitemap.

Reporting and acting on it, in a real browser on a deployment (one
throwaway account; `MASTER_EMAIL` signed in as the tests are):

```sh
BW_BYPASS=$VERCEL_BYPASS node tools/web/moderation_flow.mjs --url=<deployment> --out=shots/moderation
```

Proves it when it ends "a model can be reported, asked to be taken down, and
taken out with its account": a signed-out visitor's Report it at 1280 and 390
(`1_report-*.png`), sent with thanks; `/takedown` at both widths, its form sent
(`2_takedown-*.png`); `/admin` with the three reports, what was said and the
account (`3_admin_queue.png`); Take out — off the queue, out of the gallery;
the second model reported and Take out the account — listed as out, its
other model out, its profile 404, anything new 409 (`4_admin_barred.png`);
Let back in; no console error or refused request anywhere.

The owner's console, in a real browser on a deployment (throwaways at
resend.dev; `MASTER_EMAIL`'s session minted as the tests mint it, never its
sign-in; everything on the checks' own, `?tests=1`):

```sh
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/console_flow.mjs --url=<deployment> --out=shots/console
```

Proves it when it ends "console: all ok": every op the console added
(overview, people, person, audit, switches, beta_switch, beta_waitlist)
401 signed out and 404 to anybody else, and the page saying so; the
Overview's needs and numbers; In the gallery, a throwaway's model found by
search and Take out (out of the gallery itself); its other model's report
Let go; every Gallery tab drawn; People, the throwaway found by its
address, its panel (`#people/<account>`), Take out the account (every model
out, anything new 409) and Let back in (it lists again), Escape back to
`#people`; Beta, three applications approved (skipped with billing test:
that would give a month at Admission), waitlisted and declined, as each
applicant hears it, and the testers; the beta's switch Off here (op=beta,
beta_spots and /beta follow after the instances' 15 s, brickworks.diy's as
it was) and Open again; Feedback; the Audit log keeping every act on its
target with its status and scope, newest first, filtered by act, an act's
panel; `/beta-admin` 308 to `/admin#beta`, and `?tests=1` landing on the
checks' pool; each section at 390 and 1280, light and dark
(`10-<section>-<width>-<theme>.png`), nothing sideways. It runs alone
(ALONE_DB): it turns this deployment's beta off for a minute. At the end
the throwaways are deleted, the switch put back as it was, and the checks'
pool given back its spot.

The ground rules (2026-10-18), against a local server standing in for
`supabase/trust.sql` until it is applied (`--trust-stand-in`, which answers
its five functions in memory and sends the rest to the real database), or a
deployment once it is (four and one throwaway accounts, deleted at the end;
the local server needs `build/web` from `tools/export.sh web`):

```sh
set -a; . ./.env; set +a
node tools/web/relay_server.mjs 8742 --static=build/web --trust-stand-in &
BW_STAND_IN=http://127.0.0.1:8742 node tools/web/age_flow.mjs --url=http://127.0.0.1:8742 --out=shots/age
BW_STAND_IN=http://127.0.0.1:8742 node tools/web/digest_flow.mjs --url=http://127.0.0.1:8742 --out=shots/digest
```

`trust.sql` is applied now (m81): run `age_flow` against a relay without
`--trust-stand-in` and without `BW_STAND_IN`. With the stand-in its ages
never reach the database's own triggers, which refuse the profile, the
public list and the listing (three 502s, 2026-10-18); without it, 42 checks
all ok the same evening.

The site in German, French and Spanish, with no network (the checkout's
pages served by the stand-in), against a deployment, and the app's loading
page from a web export:

```sh
python3 tools/site_lang.py --check                                       # every copy written, every run with its words
heavy node tools/web/site_lang_flow.mjs --out=shots/site_lang            # this checkout
BW_BYPASS=$VERCEL_BYPASS node tools/web/site_lang_flow.mjs --url=<preview> --app=<preview>/app
set -a; . ./.env; set +a; node tools/web/relay_server.mjs 8837 --static=build/web &
node tools/web/site_lang_flow.mjs --app=http://127.0.0.1:8837/index.html --out=shots/site_lang   # and the loading page
```

A browser asking for en, de, fr and es first (Accept-Language and
`navigator.languages`) opens /, /download, /plans, /faq, /compare, /gallery
and /library at 1280 and 390 and must land on the language's copy (/de,
/de/download, /de/plans ...; English stays), `<html lang>` its language, the
title, the heading and the header's Sign in in its words, the desktop
app's page's Open Brickworks into the app in the language (it is coming
soon, 2026-11-07), the gallery's and the library's
count ("1.234 Sets") in them; no English word left in any text, alt,
title or label but names, people's cards and the library's themes the app
too keeps under the catalogue's names; nothing cut short sideways that the
English shows whole at that width (a card's mark on a phone: "Tipp der
Woche" was cut to "Tipp der Woc"); every link to /app with `lang=<code>`
(none in English) and the footer's Language showing it. Then choosing
English on /de opens / and keeps it on a reload though the browser asks for
German; choosing Deutsch on /download opens /de/download, / and /gallery
then open /de and /de/gallery, and the changelog (no copy) shows Deutsch
chosen and opens the app in it; a French browser on the changelog goes into
`/app?lang=fr`. Then signing in, in each language at 1280 and 390, from
/profile (no copy) and from a gallery card's Like: the dialog's title, label,
button and every other word in the language and nothing cut short, the
server's "too many codes" (the first /api/otp, answered by the flow, so no
mail goes anywhere), the code's step, a wrong code's error (`000000`: the
stand-in refuses it as Supabase does, and on a deployment Supabase itself,
eight verifies a run, from /profile only), and locally the age question a new account
is asked, its months in the language. Locally the library's list is the real handler's from this
checkout's catalogue (`design_stand_in.mjs`), so its sorts, sizes and
themes are drawn. With `--app`, `/app?lang=de` and the rest say the
loader's tagline, "von" and the notice in the language, and `/app` with
Spanish kept says Spanish. 2026-11-01: 137 passed locally with `--app`; on
brickworks.diy before the copies (`--app=https://brickworks.diy/app`), 108
of 131 failed. With the five pages after home (same day): 505 passed
locally (no `--app`); on brickworks.diy with rel-m239 live, 210 of 505 failed, every one
on the five pages or /gallery's choice. With signing in and every theme
(languages3, same day): 601 passed locally; on brickworks.diy
(`--pages=library,signin`) 75 of 139 failed, every German, French and
Spanish dialog in English and the library's themes with them. A set's
page (`--pages=set`: from /library/set/10297-1, Boutique Hotel, Modular
Buildings, to its copy; the crumbs with the theme as the po words it, the
facts, the actions, the Colour/Kind tabs and the parts list's counts in the
language, the five alternates and its own canonical) and First steps
(`--pages=firststeps`: opened over the gallery's copy, and locally after
the age question too, each step's title and words in the language, nothing
cut short), languages3 the same day: 813 passed locally; on brickworks.diy
(`--pages=set,firststeps`) 80 of 165 failed, every set page staying English
at /library/set/10297-1 and First steps English on the copies. Then a
parts list's names in the language (the set's page, and `--pages=model`:
the stand-in's watchtower or a deployment's first listed model, which stays
English while a German, French or Spanish visitor reads its parts, colours
and kinds in their language, each marked `lang`; every row as its JSON
says, whole on its tooltip, a plate named Platte, Plaque, Placa), the
header's wordmark on every page at every width, and `--pages=sitemaps`
(the index names `sets-de-1.xml` and the rest, each listing the English
file's sets at `/de/library/set/...`), languages3 the same day: 913 passed
locally; on brickworks.diy (`--pages=gallery,set,model,sitemaps`) 79 of 237
failed: no names in German, French or Spanish on any set or model page
(12), no language sitemaps (3), the French and Spanish gallery at 390
without the wordmark (2), and the set copies not live yet (the rest).
Then a model's page in each language (`--pages=model`, languages4,
2026-11-01): the model opened as a German, French or Spanish browser opens
it lands on its copy (`/de/m/<id>`), `<html lang>`, its title, the five
alternates and its own canonical and og:url, its crumbs, tabs and actions,
the comments' Reply, step pill and "Sign in and add it", every date as the
language writes it, its parts list's names, the header's Sign in, no
English left but what its builder wrote and the names in it, nothing cut
short, every link into the app with `lang=`; and a card on the gallery's
copy opens the model's copy. `--pages=sitemaps` also checks
`models-de.xml` and the rest: one copy for each `/m/` page `/sitemap.xml`
lists. Locally 125 and 16 passed; on brickworks.diy with rel-m243 live, 68
of 125 failed (every copy English at `/m/<id>`, no alternates, a card on
the German gallery opening `/m/<id>`, a date "27 October 2026") and 3 of
16 (no models' sitemaps).
Then where a model's copy leads (`--pages=profile,ldraw,embed,viewer,server`,
languages5, 2026-11-01), English first at each width for what it cuts
short: its designer's profile and an LDraw set opened at their English
address land on their copy with its title, alternates, canonical, tabs and
footer, every model the profile links to opening its copy; the copy's
links to a profile open the profile's copy; the embed code on the copy
opens `/de/m/<id>/embed` and names its frame in the language, and that
page speaks it, its links into the app with `lang=`; the 3D view's tools,
label and Open in the app, and with its model answered 404 in the
browser, why and Try again; and what the server tells the owner (planted
in the browser, every answer it brings made there, nothing of it sent):
why they may not comment or follow, a challenge's rules and what the
model breaks of them, and the app's reasons it is not Tested. Pictures a
screen at a time (`<code>-<page>-<width>-<n>.png`). Locally 211 passed;
on brickworks.diy with rel-m244 live, 160 of 211 failed (no profile or
LDraw set copies, the embed and its frame's name English, the 3D view and
every server sentence English, the copy's 11 links to a profile English).
Then the last pages the site links to (`--pages=challenge,collections,account,server`,
languages6, 2026-11-02), at their English address in a browser asking
for the language, landing on the copy: `/challenge` with its rules, days,
Coming next and Past challenges, why an account under 13 may not vote
(planted), and `/de/challenge?id=N`'s head (title, words, canonical,
alternates); `/collections` and a collection's `/c/<id>`, their titles,
tabs, alternates, cards and links; your own `/profile`, each tab, Edit
profile and what you earned, and `/settings`, the deployment's pages
signed in only in the browser, every call they make answered by the
stand-in; and in `server` the Tested reasons naming each part and colour
as the parts list does, a capital after a German colon and a narrow space
before a French one. Locally 333 passed; on brickworks.diy with rel-m245
live, 210 of 333 failed (none of the four pages had a copy, the
challenge's link head English, the reasons' parts and colours English,
"Bei Schritt 3: es ist ...").
Then every other page the site links to (`--pages=feed,notifications,builds,
feedback,beta,terms,privacy,guidelines,takedown,changelog,missing,consent`,
languages7, 2026-11-02): the account menu's pages signed in in the browser
only, every call answered by the stand-in, the feed and the notifications
showing at least three of the server's lines with the name where the
language puts it; the beta's empty form refused in words; the feedback
dialog with no English; each rule page's line that the English text
binds, its link opening the English page and staying there; the
changelog's notes `lang="en"` under the language's heads and dates;
`/de/no-such-page` answered 404 with the German page not found; and the
consent page's heading and Allow, asked with PKCE. Locally 567 passed; on
brickworks.diy with rel-m246 live, 342 of 531 failed (none of the
thirteen had a copy, the menu's links English).

The theme, with no network (the checkout's pages served as design_flow
serves them, every API call answered by the stand-in):

```sh
heavy node tools/web/theme_flow.mjs --out=shots/theme                 # this checkout
node tools/web/theme_flow.mjs --url=<preview>                         # a deployment, signed out
node tools/web/theme_flow.mjs --url=<preview> --account --only=home   # and its account (theme.sql applied; .env)
```

Every kind of page (the 16 static ones, a model's, a person's, a
collection's) at 390 and 1280, the computer set to light: Dark, System and
Light pressed in the footer (Menu at 390; another tab for /admin and
/oauth/authorize) each change the page with no reload (background,
`data-theme`, the pressed button, the bar's colour), System follows the
computer when it changes, a reload and a new tab keep the choice, and every
frame of each load (read in `requestAnimationFrame`) is the chosen theme's,
never the other's. A control page whose theme comes after load must be
caught as a flash. Locally it also calls `api/account.js ?op=theme` in-process
against a stand-in database before and after the column, and, signed in,
chooses Dark in Settings, then opens a fresh browser profile that must follow
the account on its first page; an account with none takes the browser's
Light. With `--account` the same on the deployment with a throwaway account,
deleted after, and its `profiles` row checked gone. 2026-10-22: 0 failures
locally (numbers in the unit's report).

The design system, with no network and no account (pages from the
checkout, `/m/<id>`, `/u/<handle>`, `/c/<id>` and the embed made by its
`api/` in-process, every API call answered by `tools/web/design_stand_in.mjs`).
Each model's picture (`/m/<id>.png`, `.webp`, a version's) and a set's
(`/library/set/<num>.webp`) is a house card from `tests/fixtures/stand_in/`
picked for that id (`PICTURE_OF`, else one by its id), so cards and model
pages read true; `/share.png` is the og card's alone:

```sh
heavy node tools/web/design_flow.mjs --out=shots/design              # this checkout
heavy node tools/web/design_flow.mjs --root=<an old export> --out=…   # an older site, to see it fail
node tools/web/design_flow.mjs --url=<preview>                        # a deployment's pages, the API stood in
```

```

It visits home, gallery (its filters opened at 390), a model nobody has
remixed (`/m/DesignFox1`, local only), the kit page `/_kit` with its more
menu open (local only), a model's page (signed
out: More opened, and its Report it opens the report dialog; signed in:
Save's lists, the comment form, and I built it's photo form with its file picker), the
stand-in's own model signed in with Enter this month's challenge and its
dialog (here only: a deployment has none of the stand-in's models), an older
version, the embed card, a person, a collection, `/challenge` (an open one,
with Vote for it, Your vote and You voted in this group), the feed, Account (signed
out: Sign in and its code step; signed in: the age question for an account
not asked yet), admin, authorize, compare, download, faq, changelog, terms,
guidelines, privacy, takedown and the 404 page, at 390 and 1280, light and
dark, signed out and in. It fails a visible control the browser drew its
own way (a `menulist` dropdown, a checkbox in its own colour, 13.33 px type),
controls of one kind on a page that differ (fields in type, height,
corners, border or fill; buttons of one size), a page wider than 390
with anything open, a count of none shown ("0 remixes", "following 0"),
a header whose last item is closer than the page's 16 px gutter to the
screen's right edge (on a phone at 320, 360 and 390 px, the page resized
and put back), and, once each however many pages have it, any rule in a page's
stylesheets, `<style>` or `style=""` with a font size, corner or colour off
the token scale (`style: <sheet> | <selector> | <declaration>`).
2026-10-22 (U2): 236 pages and dialogs, 2,418 controls, 236 passed, 0
failed, and `ok style: every font size, corner and colour on the token
scale`; the same flow on theme01's web/ and api/ (`--root=`) names 178
rules off the scale and "0 remixes" on `/m/DesignFox1` in all 8 states. It proves it when it ends `design flow: N pages and
dialogs, M controls; P checks passed, 0 failed` (2026-10-19: 188, 1,264,
188, 0; with the challenge's page and dialog and /admin's date dropdowns,
204, 1,464, 204, 0). On the site before the age fix (an export of `c98af5bd^`'s web/
and api/, given as `--root=`) it fails the age question by name:
`select#age-month … the browser's own dropdown (appearance auto)`, its
13.33 px type, and the year box differing from it in type, corners, fill
and height. Pictures of every state in --out.

The model page (docs/SOCIAL.md U4), with no network: the stand-in's
watchtower (More by Robin Castell, 3 cards; no Similar, 2 found; a strip
of 3 pictures), its remix at dusk (Similar, 3; no More by; no strip) and
Sam's bakery, shared by link, that nobody has commented on, built or
remixed (More in the gallery; signed in it is Sam's own: Add a picture),
at 390 and 1280, light and dark, signed out and in. It fails on the
picture, name, designer and action bar not all on a phone's first screen,
the column not staying beside the picture on a laptop, the bar's six
names not Like, Save, Share, Comment, I built it, More, a count not in
its label or a count of none (in the bar, the facts, the tabs or any
words on the page), Share not copying the link with "Link copied" (or,
given a share sheet, not using it), Save not asking to sign in or not
opening Favourites first and ticked, More without the embed code, Report
it (its owner: How your models are doing) and Takedown requests, a row of
fewer than three, the last row without a model, the tabs not About,
Comments, Builds, Remixes (Versions) with their counts, a tab not
bringing its part under the tabs or the tabs not staying under the
header, the strip not leading with the published picture or a photo
chosen not shown whole in its place, the owner without Add a picture or
it not opening the form, an empty part in more than one line or without
its way in, or the old paragraph. Pictures of each page whole, its first
screen, Save, More, a photo chosen and the tabs stuck. On a deployment
(`--url`) its comments are asked of it as a visitor, not of the stand-in;
where comments are not open the Builds tab is the one chosen. 2026-10-22:
556 passed, 0 failed here; 148 passed, 0 failed with `--url=` a local
`relay_server.mjs` on the live database (the gallery's first model, which
ends on More in the gallery).

```sh
heavy node tools/web/model_page_flow.mjs --out=shots/model_page      # this checkout
node tools/web/model_page_flow.mjs --url=<preview>                   # a deployment's first gallery model
```

The one model card, server against browser, with no network (local
only: preview_checks.sh says why):

```sh
heavy node tools/web/card_check.mjs              # this checkout
```

It makes `/c/<id>` with the checkout's `api/people.js` (the stand-in's
collection), parses its cards in Chromium, and compares each with the card
the browser's `/card.js` draws from the same handler's `?op=collection`
JSON; then four sample cards (owned, won, moves and motions, Tested, no
picture, markup and quotes in a name, a designer's earned card) by the
module the server imports (`api/_card.js`) and by `/card.js`. Since
2026-10-26 also the card's shape: a like that is a button over the
picture, builds and comments in `.by`'s `small.acts`, a like that is a
count there too, no card whose numbers are a button alone; `quietMarks`
at 10, 9 and 8 of 10 cards and at three; the server's `/c/` page's
`data-quiet` against the browser's for the same cards; and five cards
put on a page at once, and five two frames after they were made, each
naming theirs on `<body>`. It proves it when it ends
`card check: 15 cards compared, 0 failed` (2026-10-26).

`age_flow` proves it when it ends "the age question is asked neutrally;
under 13 nothing is kept, and 13 or over holds on the site, in the app and
on the server": every page's footer links `/terms` and `/guidelines`; each
topic on `/guidelines`; the operator's and the agent's lines marked; the
counter-notice form; `/terms`, `/privacy#children` and the FAQ's `#age`
saying accounts are for 13 and over; nothing sideways at 390 and 1280; on
`/profile`, "When were you born?" with no word of 13 before the answer;
under 13, the dialog's `#age-refused` words, the account gone through the
admin API (auth user 404, no profile row, no `otp_requests` row with its
address), its token saving and sharing nothing and a second answer bringing
nothing back, the browser holding the flag and no session; a retry there
told at once in the sign-in dialog, and a new account there deleted
unasked; 13 or over, a profile, a public list and a credited listing; in
the app, the sign-in screen asking it (only its controls pressable), under
13 the way in again with `refused` and `refused_now`, the account gone and
the flag kept; reloaded, told at once, and a new account not asked but
deleted; 13 or over, let straight in, Share with the box to tick and
"Publishing means you agree to the guidelines" opening `/guidelines`.
`digest_flow` ends "a report reaches the owner as one email an
hour, and a test's is only ever a dry run": a report from a model's page
makes a dry digest at once, recorded with its subject, its link to
`/admin#report-<id>` and the note escaped; a second that hour makes none;
the knock finds nothing real to send; the owner's admin page at that link
shows the row, marked and in view (`1_digest_email.png`,
`2_admin_at_the_link.png`). Never knock a real deployment from a test: it
would send the owner that hour's real reports.

The SQL itself, every trigger and function, in a rolled-back transaction
(prints each refusal and permission; nothing kept):

```sh
PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
  node tools/apply_sql.mjs supabase/trust.sql --dry --try=tools/trust_trial.sql --table=profiles
```

Comments (2026-10-18). The SQL first, with trust.sql, which it needs and
the project does not have yet, in one rolled-back transaction:

```sh
cat supabase/trust.sql supabase/comments.sql > /tmp/trust_comments.sql
PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js \
  node tools/apply_sql.mjs /tmp/trust_comments.sql --dry --try=tools/comments_trial.sql --table=model_comments
```

It proves it when every line says what its label says: refused `sign_in`,
`under_13`, `ask_first`, `barred`, `closed` (a model of an account under
13), `no_model`, `no_step`, `no_version`, `body` (space only, 1,001
characters); the trigger refusing under 13, barred, a control character and
a closed model when written directly; 8 allowed and 2 refused for the limit;
off by somebody else `not_owner`, off and on by the owner; the owner's
hide (a visitor sees one fewer, the owner and the author all); edit and
remove by the author only; a report naming its model and comment, its
stream the test's, its digest with `comment` and `said`; the admin's
removal (`removed_by` admin); `mail_choice` false until chosen, then one dry
digest that day and none after; no grant on the four tables, `anon` and
`authenticated` unable to execute, the service role able; "rolled back,
nothing kept".

Then the code, in real browsers, against a local server holding
comments.sql (`--hold=model_comments`) and standing in for trust.sql
(needs `build/web`; `--site` leaves the app out):

```sh
node tools/web/relay_server.mjs 9040 --static=build/web --hold=model_comments --trust-stand-in &
BW_STAND_IN=http://127.0.0.1:9040 node tools/web/comments_flow.mjs --url=http://127.0.0.1:9040 --out=shots/comments
```

`comments_flow` proves it when it ends "comments: who may write, where each
was said, the owner's say, reports, and the step player": a comment on the
model and one on step 4 picked from the page's step list, each saying where;
the owner's email a dry run once that day; version 1's step 2 on step 2 of
version 2, its step 5 on none; refusals for 1,001 characters, a word, a
step; a visitor reading with "Sign in to add a comment…" and a 401; under
13 with its words and a 422; the owner's hide, off (409 for the builder)
and on; Report it on a comment, on the admin page with its words, Remove the
comment, gone from the page and kept; and the app at 390 x 844: the viewer's
count, step 4's in the step player, its comments tapped, one added there
(the count up, on the page "on step 4 of version 2"), a visitor and an
account under 13 reading with their reasons. Pictures `1_` to `11_` in
`--out`. On a deployment (`BW_BYPASS=$VERCEL_BYPASS`, `--url=<preview>`)
the owner's dry run is read back as the project kept it: the flow hears
the API's answer to each comment the page posts (`told: {state: "dry",
id}`) and asks `comment_digest_kept` for it with the secret key, since no
key reads comment_digests itself. Before that it read only the relay's
held table, and on m81's preview said `a dry run (): "undefined"` while the
server had told the owner (43 checks, all ok, on m81's preview,
2026-10-18). 44 checks, all ok, against the local relay on 2026-10-18 (a run
takes about 4 minutes, the export first ~3). The stand-in keeps what it
holds for the life of the relay, so a second run sees the first's comments
on the admin page: the flow scopes its admin checks to its own model.
`share_view_probe` checks the same in the app with no network (159 checks
with comments, 2026-10-18).

Follows and the feed (2026-10-18). The SQL first, after the live files
(trust, tested, comments, builds and versions are applied), in one
rolled-back transaction:

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/follows.sql \
  --again=supabase/challenges.sql --dry --try=tools/follows_try.sql --table=follows
```

(`--again`: challenges.sql replaces follows.sql's `feed_rows`, so it goes
again after it; alone, apply_sql refuses follows.sql while the live one is
challenges.sql's.)

It proves it when every line says what its label says: Bob follows Ada
(1 follower, again still 1); refused `yourself`, `under_13`, `ask_first`,
`sign_in`, `nobody` (a handle nobody has, an account with no profile); the
trigger refusing under 13, never asked and no profile when written
directly; counts to a visitor with `trouble` `sign_in`, `you_follow` and
`mine` to each; whom Bob follows `[]` until he shows it, then Ada; Bob's
feed `version`, `model` (not the model by link only, nor the one without
her name); Ed's (not a test account) empty of a test account's models;
then remix, photo (Ed's mill, followed), photo (his barn, `yours`),
comment, version, model, newest first, the remix once; two at a time
`more`; before 25 minutes ago comment, version, model; the count 6 never
opened, 6 after opening (one transaction), 3 since 25 minutes ago, 0 for
nobody; the 61st follow `limit`, letting go not counted; `mail_kinds` all
false, two refusals, photos and remixes with `mail_choice` unchanged; the
email `photo, photo, remix` with no comments, kept `sending` with `feed`
3, finished dry, none again that day; the next day comments on, the
comment and only the photo since; Ada taken out: no state, none of her
rows, Bob following 0; no grant to any key, row security on, only the
service role executing; and how long a feed takes (3 to 5 ms on
2026-10-18); "rolled back, nothing kept".

Then the code, in real browsers. follows.sql is applied (rel-m82), so the
way a preview runs it is a local server with nothing held, every table the
live project's, or the preview itself; the flow reads the day's email back
through `comment_digest_kept` with the secret key, from the id the API
answered the comment with (no key reads `comment_digests`), and never
knocks. Needs `build/web`; `--site` leaves the app out:

```sh
node --env-file=.env tools/web/relay_server.mjs 9250 --static=build/web &
BW_BYPASS=$VERCEL_BYPASS node tools/web/follows_flow.mjs --url=http://127.0.0.1:9250 --out=shots/follows   # .env sourced
BW_BYPASS=$VERCEL_BYPASS node tools/web/follows_flow.mjs --url=<preview> --out=shots/follows
```

Or against a local server holding follows.sql in memory (`--hold=follows`,
`tools/web/follows_stand_in.mjs`) with comments.sql's functions
(`model_comments`, whose day's email asks it for the feed), the photos'
table and buckets, and trust.sql stood in: the flow sees `/__held/follows`
answer, reads the held digests, and knocks once (the stand-ins claim
nothing real):

```sh
node --env-file=.env tools/web/relay_server.mjs 9251 --static=build/web \
  --hold=follows,model_comments,build_photos,report_photos --trust-stand-in &
node --env-file=.env tools/web/follows_flow.mjs --url=http://127.0.0.1:9251 --out=shots/follows
```

Since 2026-10-22 the header's Account is the avatar (`the account
menu`) and, once `supabase/notifications.sql` is applied, the photo and
the comment on Bob's barn are his Notifications, not his feed: the flow
reads which from `?op=feed_count` (`notifications` a number) and opens
the avatar's menu at Notifications or Your feed accordingly. Passed both
ways, 2026-10-22, `--site`: through a relay with nothing held, and with
`--hold=notifications` (`tools/web/notifications_stand_in.mjs`).

`follows_flow` proves it when it ends "follows: a follow, the feed, the
count on Account, under 13, and counts not lists": two profiles, Bob's
barn, his email choices read back by `/profile`; Follow on Ada's profile
becoming Following with "1 follower" (`1_follow.png`), a visitor's answer
and her page naming nobody, himself 409; her castle and its version 2 in
Bob's `/feed`, newest first, each linking to `/m/<id>` and `/m/<id>/v/2`
(`2_feed.png`), a row opened; Follow beside "Shared by" (Following for Bob,
Follow for a visitor, which opens the sign-in dialog, `3_model_follow.png`);
her photo and comment on his barn counted 2: the header's Account "2" to
`/feed` (`4_account_count.png`), Menu's at 390 px with nothing sideways
(`5_account_count-phone.png`), the app's "Account · 2" at 390 px and 1280 px
with its panel's line and Open your feed (`9_app_account-phone.png`,
`10_app_account_panel.png`); opened from Account, the two marked New with
their links to `#photo-<id>` and `#comment-<id>`, the count gone on the
page, from the API, back in the gallery and in the app (`6_feed_opened.png`,
`11_app_account_panel.png`); his day's email a dry run with the comment and
3 from the feed (its subject), each with its link, and, held, no second
from the knock; Cy under
13 told why beside Follow and refused 422 (`7_under_13.png`); his profile
listing Ada only once he ticks Show (`8_profile_choices.png`), hers still
only counting; letting her go; and Older, strictly before a row to the
microsecond, with his own barn after Ada's two (his own shares are in
his feed since 0fc7e4c6b, `mine: true`; the check asked for Ada's rows
alone and failed every run from then to nightred1230), a time that is
not one 400. 52 checks, all ok, on the live
project through a relay with nothing held and `BW_BYPASS` set, and 53
(the knock) against the held relay, 2026-10-18, about 4 minutes each with
the app.

Follow, then the feed at once (web295, 2026-10-26): having let Ada go, Bob
presses Follow on her profile and at once Your feed in his avatar's menu,
the follow's request held 1.5 s by the flow as a slow phone's is. The feed
must wait for it (web/follow.js `followsSent`: a follow not yet answered
is kept in sessionStorage, sent again by the next page, and waited on by
the feed, a Follow button, the avatar's count and /profile's list) and
show her castle and its version 2, and the server must have the follow
("the feed opened N ms after Follow, the follow held: version, model",
"...and the server has it: following true, 1 follower"). Before the fix
the page left dropped the request: "nothing", "following false".

Notifications apart from the feed (2026-10-22, docs/SOCIAL.md U7). The
SQL first, after the live files (follows and challenges are applied), in
one rolled-back transaction:

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/notifications.sql \
  --dry --try=tools/notifications_try.sql --table=notification_marks
```

It proves it when every line says what its label says: Ada's
notifications newest first `likes` (10, today), `result` twice (the mill
not won, the tower won with 5), `remix` (on the mill), `photo`, `comment`,
`likes` (3, yesterday), not her own like or comment nor the hidden one;
today's ten likes one row saying 10, no like naming who; the two models'
pictures; her feed Bob's cart `model` and `challenge`, not his photo of
her tower; never opened `{"feed":2,"notifications":7}` beside the old
`feed_count` 5, null for nobody; opened, seen before null, then
notifications 0 and feed 2; opened 25 minutes ago, 4; read: the tower
`{read: true}`, Bob of her tower and a model nobody has `nobody`, nobody
`sign_in`; the tower read, all read never; Mark all read, read_at set,
reads `{}`, count 0; Ed's marks his feed's until the new feed is opened,
then still his old ones while his feed is seen now; `feed_of` as before
(remix, photo, comment, model, challenge); no execute for anon or
authenticated, the service role executing and not reading the tables;
her marks and reads gone with her account; "rolled back, nothing kept".

Then the code, in real browsers, against the live project through a local
relay (nothing held: the API reads the feed of before), and holding the
file's functions (`--hold=notifications`: the marks in memory, the rows
from the project's `feed_rows` and `model_likes`, as the SQL reads them;
not a challenge's end):

```sh
node --env-file=.env tools/web/relay_server.mjs 8820 &
node --env-file=.env tools/web/relay_server.mjs 8821 --hold=notifications &
node --env-file=.env tools/web/notifications_flow.mjs --url=http://127.0.0.1:8820 --out=shots/notifications
node --env-file=.env tools/web/notifications_flow.mjs --url=http://127.0.0.1:8821 --out=shots/notifications-held
BW_BYPASS=$VERCEL_BYPASS node tools/web/notifications_flow.mjs --url=<preview> --out=shots/notifications
```

`notifications_flow` proves it when it ends "notifications: the avatar,
the menu, the list, read and seen, the feed apart: ok": Ada's avatar where
Sign in was, no count, its menu her name and handle and the five places
and Sign out (`1_account_menu-1280-dark.png`); Bob's comment and photo and
ten likes (each liker with a profile); her count 3 (2 before the file, the
old feed's), on the avatar labelled "Your account, 3 new" and on
Notifications in its menu (`2_avatar_count-1280-dark.png`), the bell's list
shut again by Escape with the focus back on the bell (left open, the next
press on the bell shut it and All notifications was never there to click:
red from 12-09 to backpolish), at 390 px on
Menu, which is her avatar and holds the site's links and hers, nothing
sideways (`3_menu-390-light.png`); /notifications one group, the tower's
picture drawn, rows likes, photo, comment, "10 new likes today" with no
avatar, Bob's two with his avatar and their `#comment-`/`#photo-` links,
all New and unread, no liker's name or handle on the page and nothing of
following; the count gone on the page and from the API; Mark all read
offered (`4_notifications-1280-dark.png`, `4_notifications-390-light.png`);
reloaded no longer New (still unread after the file, read before it); the
comment's row opening its model, Back showing the group read, kept on a
reload; Bob may not read hers (404, after the file); signed out 401, not
an id 400; the Your feed tab: her feed without the comment and photo after
the file, with them before (`6_feed-1280-dark.png`); Bob's like making 11
and the group unread again; Mark all read kept across a reload
(`7_notifications_read-1280-light.png`); Bob's empty page
(`7_empty-1280-light.png`); signed out at 1280 dark and 390 light and dark
(`7_signed_out-*.png`); Sign out from her menu. 38 checks before the file
and 39 held, all ok, 2026-10-22, about a minute each; the throwaway
accounts deleted.

The site on a home screen, offline, and this device's notifications
(homescreen, 2026-11-22, docs/SOCIAL.md rank 4):

- `installing the site` (`web/site.webmanifest`, the manifest, icon and
  title lines of `web/_shell.html` stamped by tools/site_shell.py, the
  server's pages' through api/_directory.js `siteChrome`): id and start
  `/app`, standalone, icons 192, 512 and a 512 maskable; the offer is
  web/push.js's (`aside.site-notice.install-offer`, `html[data-offer]`),
  from a second visit (a page after 30 minutes without one, counted in
  `brickworks.visits`), No thanks kept in `brickworks.install`.
- `the site's service worker` (`web/sw.js`, cache `brickworks-offline-<VERSION>`):
  registered by push.js after the page's load and an idle moment (theme.js
  imports push.js on `load`); pages and `/app` network-first with navigation
  preload, the offline page only on a network error (`/app` never kept);
  `/app/*`, `/b/`, `/e/`, `/api/`, `/oauth/`, `/admin`, `/.well-known/` never
  its own, and (static routing, `not` from Chrome 128) no request but a
  page's and the offline page's five files dispatched to it at all. Keeps the
  offline page (English and the browser's language, another once a page in
  it opens) and what draws it, each asked again at most once an hour as a
  page opens (hsfix N7: by their own content, not VERSION). A tapped push on
  an open page of its own address reloads it there (push.js's `message`),
  unless words are being typed on it.
- `offline page` (`web/offline.html`, `html[data-offline]`, in each
  language): reloads itself on `online`.
- `this device's notifications` (`web/push.js` turnOn/turnOff/device/told,
  kept in `brickworks.push` as {endpoint, auth, who: the account's id}, and
  web/settings.js `#push-on`, `#push-said`, `#push-every` "Turn off on every
  device (N)", `#install-part`). Any Sign out (web/account.js `signOut`, the
  header's, Settings', a 401's) forgets the device: a keepalive POST
  `?op=push {on: false, endpoint, auth}` with no sign-in, and the browser's
  subscription ended.
- `push sent to devices` (`api/_push.js`, through api/people.js `?op=push`
  and `?op=push_send`, which answers 204) and `push subscriptions`
  (`supabase/push.sql`, then `supabase/push_2.sql`: a device tied to its
  sign-in, `session`, deleted with it; marks in `push_marks`; a key a
  device in `push_sent`; `push_again`, at most 3 tries more; one push a
  model a device in 3 minutes; the cron job `push_sweep`). Only a request to
  brickworks.diy takes what is due (`live()`); anywhere else the knock takes
  only a check's own account (`@resend.dev`) it is signed in as
  (`push_take_tester`), and brickworks.diy's take leaves those alone. The
  private key is `VAPID_PRIVATE_KEY` in the deployment's env (the public key
  is derived from it); without it, or before the file, `?op=push` says
  `ready: false` and Settings says it is not open yet.
- `homescreen browser flow` (`tools/web/homescreen_flow.mjs`, preview check
  `[homescreen]`): below.

```sh
python3 tools/minitest.py "$PWD/tests/test_push.py"     # the RFC 8291 example, VAPID, refusals, on/off, sending, 410,
                                                        # block list fails closed, 5xx/429 put back, one push a model,
                                                        # brickworks.diy alone, forget by secret, every device off
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/push_2.sql --dry --try=<trial.sql>
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/homescreen_flow.mjs --url=<preview> --out=shots/homescreen
xvfb-run -a node --env-file=.env tools/web/homescreen_flow.mjs --url=<preview> --parts=push --headed --out=shots/homescreen-push
```

`homescreen_flow` proves it when it ends "homescreen: installable,
offline, fresh, push within the minute: ok": fresh, two deploys on one
address served here (the next load is the new page and stylesheet, a
changed worker drops the old copies, a 503 shown as sent, the offline page
only with the server unreachable); install, no installability errors at
390 and 1280 and each icon the size it says; offline, `/library` and
`/de/library` the offline page in their language with the network cut,
and the page itself once it is back; requests, `/app`, `/b/` and `/e/`
never `fromServiceWorker` (`requests.txt`); offer, none on a first visit,
the card on a second, No thanks kept and told, the iPhone's Share card in
WebKit; time, push.js and sw.js asked for only after the load event, and
the load beside workers blocked at the same moment (`time.json`); push,
Ada's device turned on in Settings (nothing asked before), Bob's comment
shown on it within 60 s (`push_measure.json`; each comment followed by a
knock signed in as Ada, the throwaway, which is how a preview proves push
without the live queue), off and nothing in 60 s, then each way it stops:
the header's Sign out, Turn off on every device (1), her sign-in ended at
Supabase, her account deleted (`push_subscribed` after each), and Bob on
the same browser; fresh also proves deploy E's offline page kept new with
the worker unchanged, and offline `/app` the offline page; look, Settings and the offline page at 390, 768 and 1280 in both
themes. A push needs a profile of its own (`launchPersistentContext`):
Chromium keeps push off in a private context.

A feed you look at (2026-10-22, docs/SOCIAL.md U9). No SQL. The look
first, on the stand-in (Sam follows Mika and Priya; `feed-nobody` follows
nobody), then the code against the live project through a local relay
with nothing held:

```sh
node tools/web/design_flow.mjs --only=feed,feed-nobody --out=shots/design-feed
node --env-file=.env tools/web/relay_server.mjs 8840 &
node --env-file=.env tools/web/feed_flow.mjs --url=http://127.0.0.1:8840 --out=shots/feed
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/feed_flow.mjs --url=<preview> --out=shots/feed
```

`design_flow` passes 12 pages with no failure: signed in, Priya's photo,
her rover, her challenge entry and Mika's version and mech as posts with
the designers Sam does not follow beside them (Robin, Jo; not Sam);
signed out and following nobody, the ask or "You follow nobody yet",
Latest's cards and photos and five designers. `feed_flow` proves it when
it ends "feed: Latest signed out and following nobody, a follow from the
suggestions, posts with pictures: ok": a throwaway Ada lists a tower, one
build finished, a photo of her build and its version 2; a visitor at 390
light and 1280 dark sees the ask, Latest with her tower and every picture
drawn, Ada among the designers (`1_signed_out-*.png`); Bob, following
nobody, the same under "You follow nobody yet", not himself suggested,
the designers beside the feed at 1280 (`2_nobody-390-dark.png`,
`2_nobody-1280-light.png`); Follow beside Ada makes Following and "What
they share is in your feed now.", and the API says he follows her
(`3_followed-390-dark.png`); the next load at 390 and 1280: version,
photo, model, newest first, each sentence and its link (`/m/<id>/v/2`,
`#photo-`, `/m/<id>`), the note and the photo's words, her card or her
photo, every picture drawn, none New (made before he last opened it), no
Latest, Ada no longer suggested, nothing sideways
(`4_posts-{390,1280}-{light,dark}.png`); the version's name opens it;
latest kept by the CDN and never with tests=1, her tower only with it,
Ada's score 3; the feed itself 401 signed out; no script errors.
33 checks, all ok, on the live project through a relay with nothing held,
2026-10-22; the throwaway accounts and their models deleted. The flows
that read the feed's markup, run with it: `follows_flow --site` (the
post's `.what`, `q` and `a.go`), `notifications_flow`, `challenges_flow`
(50 checks; the entry's post at 390 and 1280).

First steps and the house (2026-10-22, docs/SOCIAL.md U10). The house's
profile is a script the lead applies; tried first, run twice and rolled
back on the live project, it reads back one profile (`brickworks`, its
words 210 characters, 13 or over), its banner and three pins, all seven
house models' cards credited to it with no model row changed, may be
followed, 7 models on its page, all 7 of Top builds' cards credited to it
(so the feed's designers to follow have it), its page in the sitemap, and
step 2: each of the seven tagged ai-designed once, its other tags and its
`updated_at` as they were, With the assistant finding all seven and
Hand-built none (the one trigger on `shared_models`, `trust_guard_model`,
only refuses):

```sh
set -a; . ./.env; set +a
PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node tools/apply_sql.mjs supabase/house.sql \
  --dry --again=supabase/house.sql --try=tools/house_try.sql --table=people
node tools/web/first_steps_flow.mjs --out=shots/first-steps
node tools/web/design_flow.mjs --only=first-steps,feed,feed-nobody,person-house,account,age --out=shots/design-first
node --env-file=.env tools/web/relay_server.mjs 8870 &
node --env-file=.env tools/web/first_steps_flow.mjs --url=http://127.0.0.1:8870 --out=shots/first-steps-live
```

With no `--url` the flow is the stand-in with the live gallery and the
house's profile held in memory (`liveCommunity(true)`; `state.fresh` a new
account): a first visit at 390 light and 1280 dark, the feed suggests
Brickworks and its seven Latest cards link to `/u/brickworks`, the
gallery's seven cards each with its avatar and link and the Assistant
mark, and `/u/brickworks`
has its words (the studio's own account, made with the assistant), the castle across the top, three pinned
(`1_{feed,gallery,house}-*.png`); a first sign-in at 390 dark and 1280
light from the feed's Sign in: the code, the age question, First steps
1 of 3, the handle `sam-okafor` made from "Sam Okafor" and the avatar "S",
Make my profile, 2 of 3 with 11 kinds, Castles chosen, 3 of 3 with
Brickworks to follow and six models castles first, Following, See your
feed: 7 posts by Brickworks with their cards, no Latest
(`2_{profile,kinds,start,followed,feed}-*.png`); Skip, Skip, Follow, See
your feed: 4 taps to a filled feed (`3_feed-390-*.png`); signed in from
Follow on `/u/brickworks`: the follow goes first with no dialog over it,
then First steps from the snackbar end with Done only
(`4_start_pending-*.png`). It ends "first steps: a first
visit meets a designer to follow, a first sign-in makes a profile and
fills the feed: ok". With `--url`, throwaway Ada (a listed castle, built
enough times that Top ranks it over a tested model: SCORE's tested / builds
+ 1, two today) is suggested at 390 and 1280; step 3's first cards are
Top's first castles as `?op=list&sort=top&kind=castle` ranks them, hers
among them (greenreds2); Bob signs in through the dialog,
makes `bob-<rand>` on the live project, follows Ada from step 3 and his
feed is her castle; Cy, signed in elsewhere, meets the age question and
First steps on `/profile` and reaches the filled feed in 4 taps, with
nothing new on the avatar after the follow for Ada's castle, listed
before it (`feed_count` 0 and 0; m163 said 1, walk180 W7), and 1 once Ada
lists a tower after it; every throwaway deleted (18 checks, all ok,
open222 through a relay, 2026-10-24). 34 checks on the stand-in and 16 on the live project
through a relay, all ok, 2026-10-22. `design_flow --only=first-steps`
judges each of the three steps at 390 and 1280, light and dark (with the
feed, the house's page, the account and the age question: 104 checks, all
ok). The flows that answer the
age question on the site were taught First steps: `age_flow` (13 or over
on /profile: skipped to the page) and `people_flow` (signed in from Like:
Done only, then the like).

Discovery (2026-10-19): Top builds, this week's pick, small builds, and
build with what I own. The SQL first, after the live files, in one
rolled-back transaction, and the sums alone:

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/discovery.sql \
  --dry --try=tools/discovery_try.sql --table=gallery_picks
# a kept pool's rule (kbfix): an older site's keep writes rule 1, a newer one's 2, owned_pool_of says it
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/pool_rule.sql \
  --dry --try=tools/pool_rule_try.sql --table=collection_pools_kept
node tools/web/owned_probe.mjs --sets=<checkout>/assets/generated/sets
python3 tools/minitest.py tests/test_discovery.py
node --env-file=.env tools/web/needs_backfill.mjs --dry --facts=<part_facts.mjs output>
```

The dry run proves it when every line says what its label says: the
weights 11, 12, 5, 5, 0; Top builds Wall, Tower, Bridge, Barn, Mill,
Longer; pages DiscTry002/001, 003/004, 006/005; Most built and newest as
before; small builds Wall, Tower, Barn; a visitor's 0; the week Tower 11,
Bridge 5, Barn 5; the pick Tower worked out, a visitor's none; Mill
chosen until a week from now with its own week; unlisted and nobody's
`not_in_gallery`, 0 and 32 days refused, 40 written directly refused;
Barn chosen, the open choices newest first, Barn unlisted passed over for
Mill, Mill ended back to Tower, ended once not again, Bridge run out not
the pick; an account taken out: none in the week, not the pick; Bob's
cards Barn 1/1, Tower 3/3, Bridge not counted, Wall 1/3, Mill 50/300, none
with no pool; Parts I own Tower, Barn, Wall, Mill, Bridge; build now
Tower, Barn; no grant on the five tables to any key, row security on, only
the service role executing; three pages of 25 the same as one list; the
timings (docs/COMMUNITY.md, Discovery: Top builds about 170 ms and Parts I
own 125 to 360 ms on 5,000 models and 300,000 need rows); "rolled back,
nothing kept". `owned_probe` ends "owned_probe: 17 checks, all ok" (the last four: a pool kept by an older rule counted again, one kept by `POOL_RULE` or with no rule kept, a keep with a rule refused 404 kept the older way).
`needs_backfill --dry` names the seven real models' parts and lots, keeping
nothing.

Then the code, in real browsers. Until discovery.sql is applied the local
server holds it (`--hold=gallery_picks`, `tools/web/discovery_stand_in.mjs`)
over the live project's models, builds, Tested marks and collections; once
it is, a preview with the bypass, through its API alone. The admin part
signs in as `MASTER_EMAIL` (a code minted, nothing sent):

```sh
node --env-file=.env tools/web/relay_server.mjs 9252 --hold=gallery_picks &
node --env-file=.env tools/web/discovery_flow.mjs --url=http://127.0.0.1:9252 --out=shots/discovery
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/discovery_flow.mjs --url=<preview> --out=shots/discovery
```

`discovery_flow` proves it when it ends "discovery: Top builds, this
week's pick, small builds, the owner's choice, and what you can build":
four test models listed, Tower's finding kept as passed, builds counted
2, 3, 1; Top builds tower, wall, hall, shed on the list and the page with
its line (`1_top_builds.png`), Most built wall first, a visitor's none,
`tests=maybe` 400; the pick Tower with its week (11), small builds Tower
then Wall without Hall; the front signed out and signed in at 1280 and 390
px (`2_front_*.png`), the pick "Built twice this week", You can build now
asking for a collection only when signed in, the small shelf scrolling
inside itself on a phone (`3_small_shelf_*.png`), the pick a link; on
`/admin` Make it the pick beside Shed, its row "no: a test account's"
(`4_admin_pick_now.png`, `5_admin_choices.png`), the front's pick Shed
"Chosen by Brickworks" on a phone (`6_front_chosen-390.png`), a visitor's
never, the model by link only 422 in words, anybody else 404, End back to
Tower; Bob's collection (a real set, an unknown one, six loose bricks)
read as 3/3, 3/3, 1/3, 5/210 with his pool's lots, pieces and one unknown
set, Parts I own offered him and ordering tower, shed, wall, hall, ready=1
tower, shed, signed out 401 both ways and no shares without mine=1, You
can build now tower, shed at 1280 and 390 px (`7_build_now-*.png`,
`8_build_now_shelf-390.png`), the page by Parts I own with Wall's 1/3 and
Hall's 5/210 drawing no line, under half (ownedparts) (`9_parts_i_own.png`); Ada with no collection asked to
tell what she owns (`10_no_collection-390.png`); no page errors. 48
checks, all ok, 2026-10-19, against the held relay with the live project
(about 4 minutes), with the catalogue beside api/ and without it (a pool
then counts every part as named, and the set's shard comes from
brickworks.diy/sets/). share_probe, against the same relay with the
catalogue: 288 checks, all ok.

A designer's page and their own numbers (`supabase/designers.sql`). The SQL
first, in a transaction rolled back on the live project (the trial makes
its own accounts and models inside it):

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/designers.sql \
  --dry --try=tools/designers_try.sql --table=model_opens
python3 tools/minitest.py tests/test_designers.py
```

It proves it when every line reads as its label says: model_views' days
all counted in (0 missing), `count_view` true then false with the trigger
off and on alike (views 1, visitors 1; opens today 1 only with it), the
castle's opens 3 today, 5 and 7 kept; Ada's page models 1, builds 3,
remixes 2, comments 2, tested 1, builders 2, the photos Ed's and Bob's and
not hers or the hidden one; a visitor's count of test models 0; models,
likes, builds, remixes and Tested all true against profile_page and the
cards; comments true against the page; her own castle 8 opens (15 in
all), 2 builds (3), 1 remix (2), 1 comment (2), the secret and the
nameless among her models; Bob's only his two; days 1 and 90; Bob taken
out and Cy under 13 no page; no grant on model_opens, row security on,
the functions the service role's alone; the timings (docs/COMMUNITY.md,
Designers); "rolled back, nothing kept". The tests: 10 passed.

Then the code, in real browsers. Until designers.sql is applied the local
server holds it (`--hold=model_opens`); once it is, a preview with the
bypass, through its API alone:

```sh
node --env-file=.env tools/web/relay_server.mjs 9267 --hold=model_opens &
node --env-file=.env tools/web/designers_flow.mjs --url=http://127.0.0.1:9267 --out=shots/designers
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/designers_flow.mjs --url=<preview> --out=shots/designers
```

`designers_flow` proves it when it ends "designers: what a designer's models
earned, and their own numbers for them alone (N checks, all ok)": three
test models (the castle Tested), built on 3, 1 and 1 devices and opened by
4, 1 and 2 visitors, Bob's remix, his comments and photo and Ada's answer;
`?op=profile` models 2, builds 4, remixes 1, comments 2, Tested 1; signed
out at 1280 and 390 px (`1_visitor-1280.png`, `2_visitor-390.png`)
Designer, the tiles in order builds, remixes, tested, comments, models,
followers, each the sum of the cards, the castle first ("3 built · 1 remix
· 1 comment", Tested), no views, Bob's photo under Built by others, Start
with their most built to `/app?view=<castle>`, none of Ada's own numbers;
Bob signed in (`3_bob-*.png`) the same and `not-mine`, his follow making
the tile "1 follower", his own page with his photo under Built,
`?op=designs&handle=<hers>` `{"mine":false}`, plainly his own model only;
Ada (`5_ada_own-1280.png` in dark, `6_ada_own-390.png`, `7_ada_account-*`,
`8_ada_account-*`) the panel ready, totals 7 opens, 5 builds, 1 remix, 2
comments, the castle first 4/3/1/1 with Bob's photo, the secret by link
among them, every picture loaded, the same on Account; signed out and
forged 401, a bad handle 400, every answer `private, no-store`, none from
the CDN, Ada then Bob on one address each their own, her page the same
bytes signed in or not, without tests public for 30 s with none of her
test models (on a deployment, where the CDN keeps `s-maxage` for itself
and sends `public, max-age=0`, the CDN answering it again); no page errors.
39 checks, all ok, 2026-10-19, against the held relay with the live
project (about 2 minutes). Never paired with `discovery` on a preview: each
reads the week's test models, and one's castle took the other's pick.
With designer_period_2.sql applied the panel names opens views; the flow
reads them as opens, the same count.

**A designer's numbers against last month** (`a designer's numbers against
last month`, `designer period browser flow`). The SQL first, rolled back on
the live project (designer_period_2.sql replaces designer_period.sql's one
function, after it, designers.sql and replies.sql):

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/designer_period_2.sql \
  --dry --try=tools/designer_period_try.sql --table=model_opens
python3 tools/minitest.py tests/test_designer_period.py
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/designer_period_flow.mjs --url=<preview> --out=shots/designer_period
```

The dry run proves it when the days read today the UTC day, 1, 30 (last),
30 (before), 1 (they meet) and 56, "views_from from real models" true;
views_from the same after test rows 65 days back (the review's R7) and
moved only by a real model's row; Ada's 50 models and none other (300
model-kinds); "numbers held" 3900 with 0 wrong in the last 30, the 30
before, the weeks (null before counting began), in all, the first day and
the days; each kind's sums above nought; A049 (shared today) 0 and 0 days
and every week null, A050 (20 days ago) 20 and 0 days; Bob's only his own,
no account null; the timing (37.5 ms the middle of ten for 50 models,
2026-11-22); the function the service role's alone; "rolled back, nothing
kept". The review's R6 and R10 (bench/results/i2fix-2026-11-22/
review_days.sql) say "no percent, no arrow: Counted since" for steady
views. The tests: 11 passed. The flow proves it when it ends
"designer_period: a designer's numbers against last month, for them alone
(N checks, all ok)": nobody's start moved (model_opens' first day and
views_from read before and after), ?op=designs within 1 s (the middle and
the slowest of ten), 3,900 numbers against the rows read back (comments,
which only the API writes, as comments_on lists them to a visitor: Bob's 8
and Cy's 4, not Ada's own, the hidden one, the reply under it or the
removed one), a model shared today and one 20 days ago, the six tiles each
its page's own answer's with "Counted since" where short, the chart from
the first week counted with whole-number ticks, the newest week ending
yesterday in Kiritimati and Pago Pago, the weeks' line at 3:1 or more,
Gaining leaving out the short and saying so, with ten models' views made
whole in the browser those ten first with their change, another kind, a
choice of either within 16 ms, the chart's keys, German words, her /u/
page, Bob's own only, by her handle `{"mine":false}`, signed out 401,
`private, no-store`, and the accounts gone; pictures
`<width>_<light|dark>*.png`. Before the file it ends "(before the file)",
having checked only the panel as before and the timing. Its accounts are
the run's own (bw-flowrun-*): a killed run's are swept by the next.
**Play** (`play in a shared model`, `what moves in a model`, `what moves on
a gallery card`, `share play probe`, `play browser flow`). The SQL first,
in a rolled-back dry run on the live project (after discovery.sql), and
the words held together across the app, the API and the SQL:

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/play.sql --dry --try=tools/play_try.sql --table=shared_models
python3 tools/minitest.py tests/test_play.py
```

The dry run proves it when it ends "rolled back, nothing kept" with: every
model's `moves` `{}` and none null; "wings" and nine words refused by
`shared_models_moves_words`; `moves_mechanism` true for steering and for
doors and gears, false for doors, nothing and null; the cards saying
`["steering"]`, `[]`, `["doors"]`, `[]`; Technic or mechanism "PlayTry001,
PlayTry002" (the racer by its steering, the crane by its parts; not the
house, nor the hut), everything all four, a visitor's none; the three
functions the service role's alone; the filter's first page about 4 ms.
`test_play` ends "6 passed".

A model's own motions on its card (`supabase/motions.sql`, after play.sql),
the same way, and the gallery's answers compared before and after it:

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/motions.sql --dry --try=tools/motions_try.sql --table=shared_models
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/sql_compare.mjs supabase/motions.sql motions
python3 tools/minitest.py tests/test_motions.py
```

The dry run proves it when it ends "rolled back, nothing kept" with: every
model's `motions` `{}` and none null; thirteen names, 61 characters, a line
break, a space first and an empty name refused by
`shared_models_motion_names`, twelve allowed, null refused; the cards
saying `["Open the gates","Open the mailbox"]`, the observatory's three and
`[]` beside their `moves`; the list asked with tests saying the same;
Technic or mechanism as play.sql made it (the observatory and the racer);
the house's page (`directory_model`) with its motions; a visitor's list of
test models empty; `directory_card` and `motion_names_ok` the service
role's alone; a visitor's first page about 7 ms (2026-10-20). The compare
ends "17 of 17 answered the same". `test_motions` ends "5 passed".

The viewer in the real scene, on 8808-1 (a window: on Xvfb under `gpu`;
about a minute on the GPU):

```sh
tools/probe.sh share_play_probe
```

A link that opens playing, on the crane 4096-1 and its motion "Lift the
boom" (a window; 1280 x 720, then `PROBE_SIZE=1400x900`, `390x844` and
`1024x768`; about two minutes each on the GPU):

```sh
tools/probe.sh playlink_probe
PROBE_SIZE=1400x900 tools/probe.sh playlink_probe   # and 390x844, 1024x768
```

Proves it when it ends "playlink_probe: all passed": no Opens for a model
without motions; Opens with Playing “Lift the boom” once it has one, the
link copied `…?motion=lift-the-boom`; that link (`--view --motion=boom`)
drawing the boom off within 2 s of the model shown, its angle changing on 95%
of the frames it moves and going up and down at least three times in 8 s
past 10 degrees, every part as built underneath and no step kept, the
button lit and the words "over and over"; its button
bringing it home angle by angle with every part as built; nothing written;
`--motion=wings` opening still with the words and the motions it has, and
nothing drawn off for 3 s; Reduce motion playing it once. Pictures in
`shots/playlink/<size>_*.png`: look at `1_playing` (boom up, button lit)
and `4_missing`.

In a browser, `tools/web/play_flow.mjs` with `--house=<id>` (the house's
"Open the gates") opens `/m/<id>?motion=open-the-gates` and checks it loops
within 2 s of its parts at a laptop's size and 3 s at a phone's, saying
each phase, its button stops it, and `?motion=wings` opens still
(`<size>_10_playing.png`, `<size>_11_missing.png`).

Build it turned as its booklet turns the model (a window; a phone, then
`PROBE_SIZE=1024x768`, `1280x720` and `1400x900`; about four minutes on the
GPU, most of it the 45 files):

```sh
tools/probe.sh buildturn_probe
```

Proves it when it ends "buildturn_probe: all passed": every page of the
sports car opened as a link within 1 degree of its booklet page's view and
up, the pages the booklet draws upright upright on the direction they always
had; step 6 seen from under the car, its new plates in sight through a
parallel lens as much as the booklet's own picture shows them (the booklet
draws parallel) and, in Build it's own perspective, more than the right way
up showed them, the sun the same in the camera's frame as
the page before, the floor and baseplate aside; a drag turns it and it stays
turned, Next lands on the next page's own turn, Close puts the model, the
sun and the floor back; 7140's author-turned pages in the real app; and the
car and the 44 authored-ROTSTEP files, every page within 1 degree (turned
ones) or upright (the rest); the castle's turn-overs worked out with no
frame past 60 ms of its own and no page's view over 20. The parts in sight
are counted unshaded with edges unsmoothed, as the booklet counts them.
Pictures in `shots/buildturn/<size>_*.png`:
look at `2_step_6_turned` against `2_step_5_before`.

Build it a part at a time, on 8808-1's first step of five parts, with taps
(a window; a phone, then a tablet; `PROBE_SIZE=1280x720` or `1400x900` for
a desktop's):

```sh
tools/probe.sh partbypart_probe          # 390 x 844
tools/probe.sh partbypart_tablet_probe   # 1024 x 768
```

Proves it when it ends "partbypart_probe: all passed": tap k of five says
"step N, part k of 5", exactly one part in full colour and it the step's
k-th, drawn in its own colour with the one before pale, outlined, "k of 5 in
this step" under its picture; the last part's Next at the next step's first
part; a swipe and a tap of Back each one part off; every target 44 points
or more; Whole step shows the step whole again; One part kept for the next
Build it. Pictures in `shots/partbypart/<size>_*.png`.

Build along, the step read aloud, its parts ticked off and the next lit, on
346-2, 6657-1, 6660-1, 8808-1 and 31031-1 as shared links (a window;
nothing is said out loud):

```sh
PROBE_SIZE=390x844 tools/probe.sh buildalong_probe    # a finger
PROBE_SIZE=1280x800 tools/probe.sh buildalong_probe   # the mouse
```

Passes when it ends "buildalong_probe: all passed" and prints "words after a
press" with every delay at or under 300 ms. The speaker is offered and on,
and 44 points each way. The cover says nothing. Start, a tap on the model
and Next each say their step's own words (`BuildVoice.words_for`) in
"en-US" within 300 ms. The tick list is the step's lots, none ticked. Lot 0
is lit on the card, and the view's blue line has the bounds of its bricks.
A tap on its picture ticks it and lights the next, and a second tap puts it
back. A drag across the model turns no page. With the speaker off a tap on
the model turns the page with nothing said, and the choice is kept. On the
first set Next says steps 5 to 7 in "de-DE", "fr-FR" and "es-ES", each
starting "Schritt", "Étape" or "Paso". On Orthanc at its biggest step the
words and a tick with the next lit each take under 16 ms ("Orthanc, step N
of M ... at most X ms"). Pictures go in `--pictures=DIR`
(`shots/buildalong/` by default): `<size>_<set>_ticked`, `_step2`,
`_turned` and `_quiet`. After the drag the line is counted only while the
lit part's middle is still in the view ("the turn took the part out of
sight" says when it is not).

The same in the browsers, the web build served with the five sets as
shared links (WebKit at 390 x 844 by a finger, which speaks with a real
voice; Chromium at 1280 x 800 by the mouse, which has none, so its
`speak()` is a stand-in that records):

```sh
tools/web/build.sh   # or an existing build/web
python3 tools/web/serve.py build/web 13281 --parts assets/generated/parts \
  --share Bu1ld3462a=vendor/omr/files/346-2.mpd --share Bu1ld66571=vendor/omr/files/6657-1.mpd \
  --share Bu1ld66601=vendor/omr/files/6660-1.mpd --share Bu1ld88081=vendor/omr/files/8808-1.mpd \
  --share Bu1ld31031=vendor/omr/files/31031-1.mpd &
heavy node tools/web/buildalong_flow.mjs --url=http://127.0.0.1:13281 --out=/tmp/buildalong
```

Passes when it ends "buildalong_flow: all passed". For each set and size:
the speaker on the bar, the cover silent, Start, a tap on the model and
Next asked of `speechSynthesis` within 300 ms of the finger's lift (and,
in WebKit, begun by the voice), the tick list and lit part as the page
tells them (`brickworksShare.build.along`), the speaker off kept in
`localStorage` with nothing spoken, and on the first set in German
("Schritt 1", "de-DE").

A build party (`src/net/build_party.gd`), the car as a link, this window
phone A and a second BuildParty phone B, the relay played in the probe
(a window; `PROBE_SIZE` for a tablet's and a desktop's):

```sh
tools/probe.sh buildparty_probe                         # 390 x 844
PROBE_SIZE=1024x768 tools/probe.sh buildparty_probe     # and 1280x720, 1400x900
python3 tools/minitest.py tests/test_together_party.py  # the server's rules, no database
```

Proves it when it ends "buildparty_probe: all passed": in a build in 2 taps
with a code; B's join named on A's card within 2 s; Start building opens
A's Build it on its share, the car dealt in two with all 61 once and no
page of either holding another's part; a part done on either shows on the
other within 2 s; Close, Leave the build and Join again back on the same
page and part; A's last page waits ("Your part is built", "Waiting for
Leo…", Next held) and the joining step comes within 2 s of B finishing,
every part on show, B's outlined, nothing to pick up; card targets 44
points on a phone. Pictures in `shots/buildparty/<size>_*.png`.

On two real phones (the build party browser flow,
`tools/web/buildparty_flow.mjs`), the export served here with the
deployment's functions and the party's tables held in memory, the car
published from a throwaway account and deleted after:

```sh
tools/export.sh web
set -a; . ./.env; set +a
node tools/web/buildparty_flow.mjs --build=build/web --port=9921 --out=shots/buildparty_flow
```

Proves it when it ends "two phones built the car together, each its own
share, and put it together" with no `FAIL`: the code in 2 taps on A, B in
with 2 taps and the code typed, both cards naming both; both Build its open
on their shares (61 between them, none on both); each phone's Next on the
other within 2 s; B left (A told), back by Join on its page and part; A's
End waits, B's End puts both on "Put it together" within 2 s with 61 parts
on show. Pictures `a_*.png` and `b_*.png` in `--out`.

Proves it when it ends "a shared model's steering turns by its wheel,
nothing is kept, and Reset puts it back" with no `FAIL` (40 checks): the
pill says "Moves: steering" and "Drag a part that moves…" about 2 s after
the steps; the steering taken by its steering wheel, turned 30° by the
mouse round its column with the loop and the rack, the pill saying "The
steering, 34°", the view not turning, no balance marks drawn and no lean,
each drag frame's own work under 33 ms (1.3 ms mean, 1.6 worst on the
GPU); let go, both steering arms turned 7.7°, 21 parts moved, Reset
offered, nothing published, the link asked for once, its text unchanged,
the store read-only, nothing written to the data folder; Reset puts every
part back exactly; a fingertip on the plate beside the wheel's thin rim
means the wheel, and a finger (index 1, as a browser numbers it) turns it
-24° with the camera still, and Reset again; a drag on the chassis turns
the view and moves nothing; Build it after a play opens on the model as
built; and published from the builder, the panel sends `moves:
["steering"]`. Then (section 8, 2026-10-20, 66 checks in all) 1484-1 with
`tests/fixtures/motions/1484-1.motions` written into it: "Play its motions"
with `view_motion_1` and `_2`; Open the gates pressed, its frames drawn (2
parts moving, about 1.9 s), both gates at 90.0°, the mailbox still, the
button lit and Reset offered; Open the mailbox at 90.0°; the gates pressed
again back where they were built (0 off), the mailbox still open; Reset,
every part as built, nothing lit; a press's own cost said (50 to 93 ms
here); nothing published, nothing written, the text unchanged. Pictures in
`shots/play/` (`5_motions.png` to `7_motions_reset.png`). About two
minutes on the GPU.

In a browser, on a local export (serve.py plays the link), then on a
preview through the API alone:

```sh
PARTS_URL=x tools/export.sh web
python3 tools/web/serve.py build/web 8771 --parts assets/generated/parts --delay 0 --share Pl4yFl0w01=vendor/omr/files/8808-1.mpd &
node tools/web/play_flow.mjs --url=http://127.0.0.1:8771 --out=shots/play_web
tools/release/preview_checks.sh <preview> <worktree> TAG play     # publishes from a throwaway account
```

`serve.py --parts` hands out each part's exact shape too (`/parts/<hash>.bwx`
from `exact/` beside `parts/`, as the bucket has it), so the steering is
judged by its parts' shapes as on a deployment: without them it stopped by
its covers, at 95° rather than 108°, and its stop cost half as much (G14a).
Proves it when it ends "a shared model's steering turns by its wheel, by
mouse and by finger, and Reset puts it back" (34 checks, about 100 s), at
1280 x 800 by the mouse and at 390 x 844 by a finger (index 1), in
SwiftShader: what moves said inside the
page, the joints read on a worker, the steering wheel's handle (`play:
"steering"`) turned 10° or more with the view still (85° and 107°), the
finger taken as the steering's (`brickworksShare.finger` "part"), the pill
saying what turns, the app's own work in a drag frame under 36 ms on
average on a CPU (2026-10-23: each engine frame after a move of the
pointer, its `tdur` in Chrome's trace, the dearest apart, the frame it
takes hold in; on the phone each counted four times, as on a phone that
much slower; m158 and m159 22.6 to 28.9 ms on the phone at load 14 to 35,
about 6.5 on the laptop; the drag runs at the box's speed, since CDP's
CPU throttle spins a slowed thread as long as the clock says, so a slowed
frame's CPU time grows with the load; the app's own figures by the page's
clock, which held m147 and m159 at load 35 to 40 on the old bar of 33 ms,
and the page's frame gaps said beside it; and, said, its worst frame
checking the way while the finger rested,
`worst_pause_ms`, where a loop's joints' own parts are asked, Grab 15:
by a finger slowed four times 18.8 and 22.9 ms on Grab 16, 34.7 to 42.3 on
m101), Reset offered and inside the page, the pill clear of the view cube,
the link's text unchanged, Reset putting it back; then the
gallery's page from the checkout with its list played: the racer's card
"Moves: steering", the house's "Moves: doors", the hut's nothing, the
observatory's "Moves: open the dome, extend the telescope, open the back
wall panels and 1 more" (its four motions), Technic or mechanism asking
`technic=1`. With `--publish` (or `--house=ID`, serve.py serving the file
`--write-house=FILE` writes), the house with its two motions too, at each
size: the buttons inside the page, clear of the cube, 34 px tall on the
phone; each played (`brickworksShare.motion`: the gates 0° to -90°, the
mailbox 0° to 90°) and lit, the press's own work and its wait for the
parts' shapes said (laptop 180 and 44 ms, the first press waiting 12.4 s;
the phone slowed four times 713 and 171 ms, 10.1 s; local relay, load 40,
2026-10-20); the gates pressed again back to 0°; Reset; the text unchanged.
And its page's facts, "Moves: doors" before motions.sql (`motions: null`),
"Moves: open the gates, open the mailbox" after, at 390 and 1280, light and
dark. The local relay (`relay_server.mjs 9120 --static=build/web`, .env
sourced) sends `/app?view=` on to `/?view=`; the flow follows either. With `--publish`, once play.sql is applied,
the list asked with tests and technic finds the published racer with
`["steering"]` on its card. Pictures `laptop_*.png`, `phone_*.png`. On a
deployment the link is the model's page, which does not go on by itself
(only serve.py redirects), so the flow presses View in 3D as a person
does: 37 checks, all ok, 2026-10-19, on a preview (about 2 minutes); before
that it waited 600 s on the page and failed.

The monthly challenge (`supabase/challenges.sql`). The SQL first, in a
transaction rolled back on the live project (the trial makes its own
accounts, models and challenges inside it):

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/challenges.sql \
  --dry --try=tools/challenges_try.sql --table=challenge_entries
python3 tools/minitest.py tests/test_challenges.py
```

It proves it when every line reads as its label says: refused `past`,
`set_empty`, `overlap` with "Try October", too long by the check; the house
keeps all three rules, the tower one lot short (3003 Yellow, need 10, have
4), the hall parts, set and Tested broken, the uncounted one `counted`
false; entering refused `not_yours`, `no_model`, `not_in_gallery` twice,
`under_13`, `rules`, a way that is neither, `entered`, `not_asked`,
`no_challenge` for a model that is not a test's; Ed, who follows Ada, has
in `feed_rows` the house as a `challenge` row ("Try October", hand) beside
her four `model` rows, it is his newest and his count 5, and Fay (not a
test account) has none; votes refused `own`,
`under_13`, `not_asked`, `no_entry`, `not_open`, then `voted`; the page
with two entries, no votes shown; the house not keeping the rules on an
untested newer version and a vote for it `breaks`; taking back and in
again; `three`; a designer taken out leaves the page; after the end no
entry or vote; settled once, the house by hand 2 and the shed 1; the tie
to the shed, entered first; the list; no table grants, row security on,
17 functions the service role's alone; the timings (docs/COMMUNITY.md,
Challenges); models, designer and pick "the same"; "rolled back, nothing
kept". The tests: 9 passed. And what it keeps: every gallery answer and
every feed the same before and after, rolled back:

```sh
set -a; . ./.env; set +a
PG_MODULE=<pg>/lib/index.js node tools/sql_compare.mjs supabase/challenges.sql won
```

Then the code, in real browsers. Until challenges.sql is applied the local
server holds it (`--hold=challenges`); once it is, a preview with the
bypass, through its API alone:

```sh
node --env-file=.env tools/web/relay_server.mjs 9271 --hold=challenges &
node --env-file=.env tools/web/challenges_flow.mjs --url=http://127.0.0.1:9271 --out=shots/challenges
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/challenges_flow.mjs --url=<preview> --out=shots/challenges
```

`challenges_flow` proves it when it ends "challenges: set, entered, voted
and won, every rule checked on the stored model (N checks, all ok)": the
owner sets it on `/admin?tests=1` (`1_admin_set-1280.png`,
`1_admin_form-390.png`) with set 6075-2, Castle, another on its days 409,
anybody else 404; the tower refused on its page for "3004 in Red (it needs
12, the set has 0)" (`2_enter_refused-390.png`), the house entered by hand
(`3_enter_dialog-390.png`, `4_entered-390.png`) and said in Ed's feed, who
follows Ada, as one line linked to the house (`4b_feed_ed-390.png` light,
`4b_feed_ed-1280.png` dark; not Bob's shed), the hall refused for parts
and set, the plain one for Tested, Bob's shed in with the assistant, Cy
under 13 refused; `/challenge` signed out (`5_challenge_visitor-*`), the
gallery's line (`6_gallery_line-1280.png`), Ed's two votes
(`7_challenge_ed-*`), Bob's vote, second vote and own refused, Cy told why
(`8_challenge_cy-390.png`); ended on `/admin`, the winners 2 and 1 votes
(`9_challenge_winners-*`), Ada's win as a pill under her numbers (the
house and its 2 votes in its title) and the card (`10_designer_won-390.png`), the gallery card's `won`; no page errors.
A visitor's answer is `public, max-age=0` on a deployment (Vercel's CDN
keeps `s-maxage` for itself), so there the CDN answering the same question
again (`x-vercel-cache: HIT`) is the proof; locally, `s-maxage=30`. 50
checks, all ok, 2026-10-19, on a preview with challenges.sql applied, and
the same against a local relay over the live tables.

Between months (challenge_year.sql, 2026-10-24): the owner also sets a
year of three themes from next month (`1b_admin_year-1280.png`), read back
from the table (the first "to come", the others "to come, told from …")
and the admin's answer (each its month, `announced_at`); the hub's Coming
next names the first and never the others (whose `?id=` is 404, as the
first's is without tests=1); ended, the hub shows the first theme and lists
the challenge first under Past challenges with both winners' cards
(`9a_challenge_past-*`), its name opening `/challenge?id=N&tests=1`, where
the winners checks above run; Ada's win is the first of her achievements
(`won,tested,listed`). Until the file is applied, run it against
`relay_server.mjs <port> --hold=challenges` with `--held` (the feed, which
the database makes from its own entries, is then not asked): 59 checks, all
ok, 2026-10-24; against base code 2 failed (no year form, no achievements).
On a preview before the file: the year's form says it is not open yet, and
the hub is read as before (62 checks, all ok); with it applied (2026-10-24),
the year path above on the unit's preview: 62 checks, all ok.

The page laid out as the best contest pages are (challengepage,
2026-11-13): step 4 and 6 judge it with `tools/web/challenge_page.mjs`
(`drawn`, `judged`): the status, a countdown that ticks, the day of how
many, the numbers, Enter a model beside Share, the groups as tabs with
counts (a tab and the left arrow between them, `?group=assistant`), Vote on
each card for a visitor, Vote and Enter a model asking to sign in; Bob
enters his shed from `/challenge`'s own Enter a model
(`4a_enter_from_challenge-1280.png`); Ed's votes each asked in
`dialog.vote-confirm` (`7a_vote_confirm-390.png`), then Your vote on the
card and named over the cards; ended, the winners first; Past challenges'
card, its winners' pictures and names. With `--held` the notices and the
Challenger level, which the database makes from its own tables, are not
asked, as the feed is not. 121 of 122 ok against the held relay
(2026-11-13), the one a 500 from `/api/admin` (`rpc/gallery_pick` 401)
before anything of the page; the same judgements on fixtures (the unit's
scratch `shots.mjs --judge`) are 160 ok, and on pre261's page 37 of 40
fail.

The list, asked hard (reads only):

```sh
node tools/web/list_load.mjs --url=http://127.0.0.1:8790 --n=200
BW_BYPASS=$VERCEL_BYPASS node tools/web/list_load.mjs --url=<deployment> --n=200
```

Proves it when it ends "list_load ok: no errors, 90% within N ms": 200
answers, all 200 with a list, and the slowest questions named. Locally
against the live database, 2026-10-13: median 224 ms, 90% within 316 ms.

Proves it when it ends "a model can be shared by link, and nothing else can be
done with one" (79 checks): publish refused signed out and with a made-up
session; published with an id and a link; the part count 9 for a sub-model
placed twice, two bricks and a made part (a `!DATA` picture not counted); read
signed out byte for byte with name, author and count and no owner; the page's
og:title and og:image, its way on to the viewer, not frameable; the picture and
its CORP; the card, frameable; refused at the edge — over 2 MB 413, JSON, a
binary file, HTML, a part line cut short, no parts and a sub-model inside
itself 415, a picture that is not a PNG 415, no name 400; republished in place
(10 parts, new name, author gone, picture gone and the page falling back to the
site's); another account updating or unpublishing 403, signed out 401, an
unknown id 404, none of it changing anything; the owner's list and nobody
else's; with the publishable key straight at Supabase: the row refused
(readable before `no_client_access_models.sql`), its `owner` not, no insert, no update, the publish log closed, the file not in a
public bucket; unpublished — the model 410, the page and the card 410 saying
so and no longer naming it, no picture, the row unreadable; a link that never
was 404; republished, the same link back; the sweep refused with no secret and
a wrong one, then a third account published and deleted with its model up — its
row gone and its two files still there — and the sweep takes exactly those two,
the bucket no longer has them, and the published model is untouched, swept
whole too; twenty publishes an hour, then 429.

The viewer and the Share panel in the real scene, with no network
(`FakeShared` plays the endpoint; a window, so on Xvfb in a session with no
screen; about three minutes in software, 74 s on the GPU under `gpu`, most
of it two catalogue loads). The viewer is up before its steps are worked
out, so the probe waits on the steps bar, not a count of frames: it prints
how long the steps took (0.6 s for the 73-part house on the GPU):

```sh
godot --path . --resolution 1400x900 --script src/dev/share_view_probe.gd
```

Proves it when it ends "a shared model opens to look at and nothing else, and
the panel shares one" with no `FAIL`: a model made in a library of its own
(the house, a part made in the element maker and a printed tile, so both reach
the viewer only inside the file) opens with no sign-in screen; account, store,
layout and made parts all set to write nothing; every part standing, the made
part and print built and not kept; the builder's bars and panels gone; the
timeline at the end, and its own Start, Next and End pressed with the mouse
scrub it; twenty editing commands refused and the looking ones allowed; Save
and the store's writer refused with nothing on disk; a click, a drag (which
turns the view) and Delete, R, X, C, Q, M, lift and Ctrl Z/V/D/A/S changing no
part; the part under the pointer outlined and named beside it; Parts list
pressed on the bar, and its BrickLink and Rebrickable lists written; the
booklet; a link taken down saying so on a card in the middle. Then the panel,
signed in: Share opens it with the name, Show who made it offers one, Publish
sends the LDraw with the made part and print and no link line, the author, and
a 1200 x 630 PNG; the link kept with the model and sent back on the next
publish (no author once unticked); not listed unless List it in the gallery is
ticked, then sent `listed: true` with the panel saying so, unticked sent false;
pressed by the person, List it in the gallery ticks Show who made it too and a
Publish at once waits for the profile's name (a listed build with no name is
on no profile and in no feed: sitewalk3), unticking it or the panel setting it
ticks nothing, and a Show who made it the person unticked for this model stays
unticked; List it in the gallery sits under Show who made it, at the form's
top, so a phone shows it without scrolling the form (under the licence it lay
below the form's foot at 390 x 844: `askhelp_probe` at PROBE_SIZE=390x844
with --pictures shows the panel);
a copy's `remixed_from` sent, kept in its saves on a line LDraw ignores beside
the link's and read back when it opens; Unpublish; another account's link
replaced; Clear and new work forget both. The viewer's about line ends
"· remixed from Probe Original" for a link that is a remix. Versions
(2026-10-18): the version line says "Version 2: …" or "Version 1 of 2, an
older one"; a place kept on step 2 of version 1 opens on step 2 told nothing
and kept on version 2, one on step 5 is told "This model changed from step
3." and Go to step 3 goes there, one closed on step 5 is told on the viewer
and Build from step 3 opens it; `BuildSteps.changed_since` case by case;
What changed? only once there is a link, sent trimmed with the next
publish, and the panel saying which version is up and what changed
(`12_version_line.png`, `13_changed_from.png`, `14_viewer_changed.png`,
`8a_new_version.png`). Pictures in
`shots/share/` (`7_og_image.png` is the link's preview picture,
`8b_list_ticked.png` the panel with the box ticked).

The whole of it in real browsers, on a deployment (two throwaway accounts,
deleted at the end with the row; no email sent; ten minutes or more on
SwiftShader):

```sh
BW_BYPASS=$VERCEL_BYPASS node tools/web/share_flow.mjs --url=<deployment>/app --out=shots/share_web
```

Proves it when it ends "a model can be shared by link, looked at by anyone,
and taken down": see the steps in the script's header; pictures
`1_shared.png` to `11_viewer_unpublished.png` and `og_image.png`. The gallery
in it: the box there and unticked, ticked, published "listed in the gallery";
its card on `/gallery` in a browser that never signed in, ahead of every card
listed before it and the page newest first (`tools/web/gallery_order.mjs`,
from the list the page drew: another flow's model listed after it may be
ahead), with its name, "N parts, by Flow Builder" and its picture drawn (`1b_gallery.png`); the
copier's copy knowing what it came from, shared at a link of its own unlisted,
its page saying "Remixed from Share Flow Car" with a link (`9b_remix_shared.png`);
the owner's panel opened again with the box ticked as the link is, unticked
and updated, the card gone from `/gallery` (`9c_gallery_unlisted.png`) and
the link still working; no script error or refused request on any page.
The directory in it (since 2026-10-13): the tags then the description typed
in the panel, each read back before the next (keys sent to a canvas drawn in
software arrive late, and the second box's once went nowhere), the kind
guessed from the name (vehicle) and CC BY unless changed; the page with the
description, the tags and the kind as links and CC BY 4.0; the card found on
`/gallery?q=<a word of the description>` and `/gallery?tag=...&sort=views`
(`1c_gallery_search.png`, `1d_gallery_tag.png`); the link opened by a visitor
whose browser says it is a person's is the model's page with View in 3D
(`2a_model_page.png`), its view counted once, and View in 3D pressed opens
the viewer; the owner's page counting the copier's remix, shared by link and
so not named. With a bypass it sends `x-vercel-skip-toolbar`, since Vercel
puts its preview toolbar in a page for a browser that is not headless and
the site's policy refuses it. 49 checks on the preview of 2026-10-13, about
six minutes at a load of 10.

The gallery page under the site's security policy, locally with a made-up
list of 26 (one with no picture, one whose name is markup) or against a
deployment (part of `download_check.mjs`, after the download page):

```sh
node tools/web/download_check.mjs --shots=shots/gallery
VERCEL_BYPASS=$VERCEL_BYPASS node tools/web/download_check.mjs --url=<deployment>/download --shots=shots/gallery
```

Proves it when, locally, the first page is drawn as 24 cards with Show more
and the gallery lines say "24, then 2 by Show more, pressed while it was on
its way" at 390 and 1280 (Show more brought into view asks for the next
page ahead, web/pager.js, and nothing is drawn; pressed once, at its place
on the screen, while that page is still coming: the made-up list gives a
later page after 1.5 s, and is asked for it once), 26 cards and Show more
gone at both (site357, 2026-10-30); against a deployment that lists more
than a page, its next page the same way; the markup
name shown as text and no `img` but the pictures', a
model with no picture given none, "86 parts, by Builder 2"; and at 390 and
1280 px no console error, no sideways scroll, no broken picture
(`gallery-phone.png`, `gallery-laptop.png`). Locally, since the directory:
"model 2" typed in the search box asks `q=model+2` and shows its 8, Space
picked as well shows 5, a search that finds nothing says so with Clear,
Clear brings back the 24 and `/gallery`, an address asking for a kind there
is not gets the whole gallery and its address put right (its one refused
answer not counted as an error), and `?kind=castle` picks Castles and shows
its 13. `site_check.mjs` has `/gallery` among its pages (200, title,
description, canonical, card), `/gallery.html` 308 to it, its links resolving
and its screenshots; and the newest listed model's page, `/m/<id>`, as one of
the site's pages (title, description, a canonical at the deployment's own
address, its card's picture there, every link and file it loads answering —
asked with HEAD, which the function answers as GET — no console error and no
sideways scroll at 390 and 1280, `model-phone.png`, `model-laptop.png`). It
found the model page's two columns not folding on a phone (440 px in 390) on
the first preview of 2026-10-13.

Seeding (once; again only to change the seeds — it updates them in place):

```sh
xvfb-run -a godot --path . --resolution 1400x900 --script src/dev/gallery_seed.gd -- \
    --seed-list=tools/web/gallery_seeds/seeds.json --seed-out=DIR
BW_BYPASS=$VERCEL_BYPASS node tools/web/gallery_seed.mjs --url=<deployment> --dir=DIR [--dry]
```

Proves it when the first ends "the gallery's models, as the app shares them"
(each a 1200 x 630 picture, listed, credited; a 480 x 252 card picture; its
words, tags, kind and licence as the list says) and the second "N models in
the gallery, shared by gallery@brickworks.diy", every line `ok`, each seed
`updated` but one newly added. DIR keeps each picture as `<n>.png` and
`<n>-thumb.png`, to look at before publishing. Then
`/api/share?op=list` carries each one's description, kind and licence, and
its `thumb`.

**Build it.** The pages, headless, in about half a minute (the catalogue load):

```sh
godot --headless --path . --script src/dev/build_steps_probe.gd
```

Proves it when it ends "every page of the step player can be built from, and
a link comes back where it was left" with no `FAIL`: on the shed (two windows
and a figure in callouts), the house and the 2,438-part castle, every part
picked up on exactly one page, each page showing what is built by then and
nothing after, what came before faded and the page's own parts not, the parts
listed being the page's new parts by part and colour, the most first, the
pages numbered as the timeline numbers them, a callout's first page saying to
build it on the side and the page that puts it on outlining every copy; a
page's view worked out in under 20 ms on the castle; the same file making the
same pages twice (and, printed, that the reverse order does not — why the
viewer opens a link again in its file's order); a part behind a wall looked
at from the back; a tile on a big floor framed close; the kept page per link,
and junk in its place read as none; and each turn's changes (`count`,
`fading`) the same as the whole model asked, next, back and jumps.

The steps carried with a shared model, headless, about a minute:

```sh
godot --headless --path . --script src/dev/share_pages_probe.gd
```

Proves it when it ends "a shared model's steps are carried with it and read
back as the viewer would work them out" with no `FAIL`: on the house, the
castle (436 steps, callouts and all) and Orthanc's lowest 1,000 parts, the
steps written at the end of the text; the text opened as the viewer opens it
(`ModelStore.open_text`, a baseplate laid under it as scenery) and the steps
read back for it in milliseconds; and they are the very steps the viewer
works out there itself (`Instructions.plan_paced`), every field step for
step, and every page of Build it the same (caption, note, new parts, what is
on the baseplate, the parts to pick up). Then never used: the text edited by
one part, an old link with none, a part fewer in the world; and written
twice, the second replaces the first. `-- --write IN OUT ...` writes each IN
with its steps carried.

The browser flows' models (tests/fixtures/flow_models, read by
`tools/web/flow_models.mjs` in the comments, versions, tested and share steps
flows, which run no godot, so a web-lane tree that is never imported runs
them), headless, about half a minute:

```sh
godot --headless --path . --script src/dev/flow_models_probe.gd
godot --headless --path . --script src/dev/flow_models_probe.gd -- --write   # then commit them
```

Proves it when it ends "every model the browser flows publish is what the app
writes today, whatever the run's token" with no `FAIL`: each fixture's steps
worked out again from its text by `SharedPages.attach_tested`, byte for byte
the same (Orthanc's lowest 300, 1,000 and 4,000 parts, the towers and the
stacks); the stacks' findings the same but for the app's version and the
time; and with another token where a flow puts the run's own, the same steps
and finding, the head naming the new text as `flowModel` names it, and the
viewer uses them. It fails on a change to what the app writes (a plant of
`SharedPages.VERSION := 2` failed all ten) until the fixtures are written
again. `tests/test_flow_models.py` holds the JS side without the engine: each
fixture with a run's token is read by `api/_versions.js` and kept by
`api/_tested.js`, and `ENGINE_CHECKS` in preview_checks.sh names exactly the
checks whose flows start the engine (together), which train.sh never names
on the web lane: refused named, left out and said where lean.py adds it.

A model's step count, the server's and the app's alike, headless, about five
minutes (it needs `node`):

```sh
godot --headless --path . --script src/dev/step_count_probe.gd
```

Proves it when it ends "the server counts a model's steps as the app counts
them, in the same words" with no `FAIL`: the orrery, the castle, the kart,
the sports car and 6680-1, each shared as the app shares it and opened as the
viewer opens it; its steps (`Instructions.count`: the numbers the booklet
prints, "87 steps", and what is built on the side said apart, "12
sub-assemblies built on the side in 64 steps of their own") the same as its
timeline works out, its last step's "of", the step player's cover and the
text read alone (`SharedPages.count`); and `api/share.js` run on the very
text (`checkModel`, `api/_steps.js stepCount`) counting the same, in the same
words, keeping every page as the model's `steps`. The model page says them
from its file as it is read, never the stored count (`share_probe`: "3 steps
as its booklet numbers them, its tower built on the side said apart").

The player in the real scene is the last part of `share_view_probe` above
(`shots/share/9_build_cover.png` to `11_build_again.png`): Build it pressed on
the bar, the cover, Next pressed three times to "Step 3 of N", the faded parts
read back from their batch as `BrickWorld.faded` of their colour and the new
ones in their own, the outline, every part picture drawn, the step framed
between the bars, a swipe each way across the parts (and the model not
turning under it), the arrow keys, a finger turning the model and two
pinching it, the page kept; the viewer opened again straight on step 3;
Close; Build it again back on step 3; and Finish.

In real Chromium with touch, at a phone's and a tablet's size, against a local
export (no account, no database: `serve.py --share` plays the link), about ten
minutes on SwiftShader:

```sh
tools/export.sh web
python3 tools/web/serve.py build/web 8761 --parts assets/generated/parts --delay 0 --share models/house.ldr &
node tools/web/build_flow.mjs --url=http://127.0.0.1:8761 --out=shots/build_web
```

Proves it when it ends "build it works on a phone and a tablet, and comes back
where it was left": at 390 x 844 (3x) and 820 x 1180 (2x), `/m/<id>` opens the
viewer with Build it on the bar; tapped, the cover; Next tapped three times,
"Step 3 of N" with steps 1 and 2 faded and every part picture drawn, Next and
Back at least 46 points tall, every control inside the page; with the CPU
slowed four times, the worst frame of three page turns no more than twice the
worst of three Nexts on the viewer's own timeline (both printed: the aim is
100 ms and on this box neither meets it — 2026-10-13, phone, the timeline 158
to 165 ms, the pages 122 to 280 ms, of which the page's own work
(`brickworksShare.build.turn_most`) was 54 to 126); a swipe each way across
the parts; a finger turning the model; the page in `localStorage`; and after a
reload, step 3 again. Pictures
`shots/build_web/<size>_1_viewer.png` to `_5_reloaded.png`. Against a
deployment: `--url=<preview> --id=<a published link's id> --bypass=…`.

**Versions** (`supabase/versions.sql`, `tools/web/versions_flow.mjs`,
2026-10-18). The SQL, dry: run in a transaction and rolled back, with the
trial queries after it (`pg` from npm, `.env` sourced):

```sh
PG_MODULE=<pg>/lib/index.js node tools/apply_sql.mjs supabase/versions.sql \
  --dry --try=tools/versions_try.sql --table=share_versions
```

Proves it when it prints, before "rolled back, nothing kept", every
published model with a version 1 (`published_without_version_1` 0,
`as_the_model_is` equal to `compared`), a version 2 written as the server
writes one, the five refusals (no such model, the same version twice, a
note over 280, a version 0, changes not an object), `anon_reads` false and
`server_writes` true, and the file run again adding nothing. 2026-10-18: 7
published models, 7 version 1s.

In real browsers, until the file is applied against a local relay that
holds `share_versions` in memory (`--hold`, `tools/web/held_tables.mjs`) and
sends everything else to the real project; once it is applied, against a
preview with `BW_BYPASS`:

```sh
tools/export.sh web
node tools/web/relay_server.mjs 8852 --static=build/web --hold=share_versions &
node tools/web/versions_flow.mjs --url=http://127.0.0.1:8852 --out=shots/versions
```

Proves it when it ends "a model published again keeps the old one, says what
changed, and keeps a builder's place" with no `FAIL`: a six-step tower (its
steps carried, tests/fixtures/flow_models: no godot) published, then published
again with step 3's two bricks blue and a note — version 2, "2 parts added
and 2 removed in step 3", by part and colour, step 3 the first changed, both
files in the bucket; the link's page says it with the note, part by part,
"Steps 1–2 are as they were", and names `/m/<id>/v/1`, which says it is
older, links to the newest, is noindex, and whose model is still red; the
viewer on `?v=1` says "Version 1 of 2, an older one" at `/m/<id>/v/1`; a
builder kept on step 2 of version 1 opens on step 2 told nothing and kept
on version 2; one on step 5 is told "This model changed from step 3." and
Go to step 3 goes there; one who closed the player on step 5 is told on the
viewer and Build from step 3 opens it there; the gallery's card is the link;
a second account's Open in Brickworks copy, shared, says "Remixed from …,
version 2"; unpublished, the link, version 1's page and model answer 410,
neither file is in the bucket and no row is left. Pictures in `--out`.
`share_view_probe` (above) proves the same in the desktop scene against the
fake, with `BuildSteps.changed_since` case by case.

**Tested** (`src/assembly/tested.gd`, `api/_tested.js`, `supabase/tested.sql`,
`tools/web/tested_flow.mjs`, 2026-10-18). The four tests, headless, on
models whose answers are known:

```sh
godot --headless --path . --script src/dev/tested_probe.gd
godot --headless --path . --script src/dev/tested_probe.gd -- --sets vendor/omr/files/10218-1.mpd   # each test, and where the time went
godot --headless --path . --script src/dev/tested_models_probe.gd
```

Proves it when it ends "each of the four tests passes a model that should
and fails one that should not, saying why" with no `FAIL`: 6680-1 stands at
its 15 steps, every part made in its colour, its figures and stretcher
builds of their own, and its whole test names only the 1 x 2 plate its file
puts inside a 1 x 6 one; three bricks
stacked pass all four; the top one put in before what holds it fails steps
("Step 2: Brick 2 x 4 is put down in the air"); a brick put in a closed box
after its roof fails steps as hidden; an arm on a 1 x 2 base tips it over
onto the arm's tip and lies there whole, which passes stands (a build that
tips is let fall to where it rests, `Tested.Weighing.settle`, tested305);
a table on one leg tipped over onto its edge by a stack of eight 4 x 12
bricks on one stud fails stands ("At step 4 it tipped over to the right and
rests leaning 46°, its far end on the floor, and Plate 1 x 1 Round is held
by Plate 6 x 16 on 1 stud past where it lets go"), and with five it holds
and passes; a 1 x 1 brick in
Light Blue fails parts ("never made in Light Blue"); a brick held by nothing
fails whole ("Brick 1 x 1 falls"); a window's glass (86210) seated in its
frame (60594) as sets seat it passes whole, held by the frame
(`Tested._nested`, the Nests table the build check holds inserts by;
roofdesign 12-07: a fresh cottage's panes were "held by nothing"); the finding names its file's
fingerprint and the app's version; 10218-1 (2,042 parts, 190 steps) tested in
about 2.2 s.

The whole test is the exact check's (since 2026-10-23, tested176): every
part held by BrickNet's connections or caught where it is, no two parts
passing into each other past a joint's own; a piece on the floor that stands
by itself and touches no bigger piece is a build of its own. BrickBench's one
piece stays the design check's count. `tested_models_probe` proves it when it
ends "a model is Tested when it goes together, and one that does not says
why": a tile on two bricks is Tested and a brick resting on the tile is not
("Brick 1 x 2 rests on Tile 1 x 2"); two stacks apart are "2 builds" and
Tested, a round plate left on the floor against one is not ("stands
against"); 6680-1's figures and stretcher are builds of their own, and
without the one 1 x 2 plate its file draws inside a 1 x 6 it is Tested
("4 builds"); 620-1 and 6511-1, a vehicle and a figure, pass the whole test
as "2 builds"; a cheese slope on a round plate's
rim is not ("where it has no stud"); the kart, castle and orrery in models/
are Tested (the orrery's steps are its own, `0 !BRICKWORKS AUTHORED_STEPS`:
its lower and upper decks, crank, planets and Sun built in the hand, each
drive gear in before the ring round it); the six sculpt170 bench designs (`src/dev/fixtures/bench/`) pass
the whole test, and are Tested where their other three pass (one, model-043:
the rest fail steps or parts); Orthanc as it ships (`models/orthanc.ldr`,
rebuilt in one piece in m157) is Tested in a share's time: its steps are its
own since orthsteps212 (the base, the guards, the tower in eight stages a
course at a time round the ring, the upper works, each horn's tip built in
the hand, the wizards), its staffs and flail are in colours they are made
in, and the steps are weighed as they go (`Tested.Weighing`: what is held
to the floor two ways or more is weighed as the floor, a piece hanging off
it again only when a part joins it), where every step's build was weighed
afresh and its 1,420 steps took ten minutes.

A part falls in the whole test only when it does (stability, 2026-11-03):
the floor and what stands on it are read from the parts' real shapes where
they are (`Exact.Item.low` and `high`), not from their boxes turned with them,
and a piece resting on another is judged square by the parts it rests by
(`ExactCheck.rests`), not by every part it is built of. A build of two parts
or more parked on another, standing by its foot alone with its weight over
what it stands on (`ExactCheck.rests_on`), and the lesser part of the model or
a sub-model of its own (`Tested._own_build`: 928-1's two craft on the ship's
plates, not the crabber's hull on its sea), is a build of its own, as one on
the floor is, and no fault, but said: the whole test's reason ends "...; 2
pieces rest unjoined on it, held by nothing: <part> and 9 parts with it, on
<part>; ...", and the share panel's "Marked Tested" words name each one with
what it rests on in place of "every part is held". Wedged into, worn on, hanging from or against another, or on studs
where it has no stud, it is still held by nothing, and so is one part alone
resting on another (`tested_models_probe`'s brick on a tile):

```sh
tools/probe.sh tested_falls_probe
```

Proves it when it ends "a part is said to fall when it falls, and not when it
stands": a stack beside 6043-1's halberdier, whose halberd's turned box reaches
under the floor, is "2 builds"; 928-1's buggy, its driver's arm raised, parked
on a 6 x 6 plate's studs, passes as "One build" with "1 piece rests unjoined
on it", ending "...Tread and 22 parts with it, on Plate 6 x 6", a tyre of it
named (and `designfric_probe` 1b: a 30-part roof loose on the tiles of a
207-part house passes, named so in Tested's reason and words, and check_design
names it "...and 29 parts joined to it rests on ..."); the same buggy with its back
wheels off the plate's edge "falls off Plate 6 x 6"; a 1 x 2 brick in the air, a 1 x 6 plate
past the edge of the tile under it, and a 1 x 2 tile lying on a slope's face,
each joined to nothing, fall; and four 1 x 1 bricks against a stack each "stand
against Brick 2 x 4", the fourth named as the first. `tested_seeds_probe` prints
each seed's parked builds as "parked:" lines, never counted as failures.

A model on a baseplate floor is tested on it (housepolish, 12-26): the share
lays the plate its text says (`0 !BRICKWORKS FLOOR BASEPLATE ...`, or the
floor new models get when it says none) as an open lays it, passed to
`Tested.check` as its skip, never tested, counted or named; a part its studs
take by BrickNet's joints is held by it (`Tested._on_studs_of`). A part in the
air, touching only a wall's side, off the studs, or on a grid floor is still
held by nothing. The whole test's and the steps test's sentences have
entries in de/fr/es, so the share panel's note names parts in the person's
language (LDraw's "(Complete)" and "w/" said too, `PartWords.part`):

```sh
tools/probe.sh housetested_probe
```

Proves it when it ends "a first house is Tested with each of its own parts".

The SQL, dry (never applied by an agent):

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/tested.sql \
  --dry --try=tools/tested_try.sql --table=share_tests
```

Proves it when, before "rolled back, nothing kept": a passed mark makes
`model_tested` and the card say true and a failed one false; `directory_models`
with `tested` lists the passed one alone; cleared, it is not tested; the five
refusals (no such version, passed with a test failed, fewer than four tests,
an app that is not a version, anybody but the app); a version deleted takes
its mark; `anon_reads` false, `server_writes` true, `anon_asks` false.

In real browsers, against a local relay holding `share_tests` (which also
says what the gallery's functions would, `tools/web/held_tables.mjs`):

```sh
tools/export.sh web
node --env-file=.env tools/web/relay_server.mjs 8923 --static=build/web --hold=share_tests &
node --env-file=.env tools/web/tested_flow.mjs --url=http://127.0.0.1:8923 --out=shots/tested
```

Proves it when it ends "a model is marked Tested by what the app found, shown
to all when it passed and only to its owner when not" with no `FAIL`: three
models tested as the Share panel tests them (tests/fixtures/flow_models, the
run's name put in: no godot) and published (passed, failed, none); a finding of another file not kept; a visitor sees the mark, the four
on hover and on a tap, on the passed one's page, its card and its viewer,
and no mark or failure on the others; Tested only lists the passed one; the
failed one's owner is told "A step is not reachable: Step 2: …" on its page,
`?op=mine` says each, `?op=tested` answers nobody else; and a publish from
the app's own Share panel sends what it found, which the server keeps.

**Real builds** (`supabase/builds.sql`, `api/_builds.js`, `api/_photo.js`,
`tools/web/builds_flow.mjs`, 2026-10-18): a build finished counted once per
device (`POST /api/share?op=built`), "N built" on the page, the card and the
viewer, Most built; and "I built it" photos (`/api/people?op=photo_start`,
`?op=photo`, `?op=photos`, `?op=photo_file`, `?op=photo_hide`; the admin's
`?op=remove_photo`, `?op=photo`). How a photo is made safe, alone and fast:

```sh
# shots/builds/build_with_gps.jpg is drawn by builds_flow (below): 960 x 640, Exif with GPS, a make, Orientation 6, and a comment
node -e 'import("./api/_photo.js").then(async ({cleanPhoto}) => { const m = await cleanPhoto(require("fs").readFileSync("shots/builds/build_with_gps.jpg")); console.log(m.width, m.height, m.bytes.includes("Exif"), m.bytes.includes("GPS")) })'
```

Proves it when it prints `640 960 false false`: turned upright, nothing of
the file but its pixels. Drawn PNGs (every colour type, 1- to 16-bit,
interlaced), lossy and lossless WebPs and progressive JPEGs all came back
JPEGs whose markers are `e0,db,c0,c4,da` only (JFIF, tables, frame,
picture); a file that is not a picture is refused 415, one under 120 px a
side 422 (2026-10-18; a 4,000 x 3,000 JPEG in about 1 s).

The SQL, dry (never applied by an agent), in the release's order, after the
three files before it that are not applied yet (builds.sql's
`directory_card`, `directory_models`, `report_stream` and
`claim_report_digest` supersede theirs and keep what each added):

```sh
cat supabase/tested.sql supabase/trust.sql supabase/comments.sql supabase/builds.sql > /tmp/builds_dry.sql   # trust.sql's hourly knock block may be left out of a dry run
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs /tmp/builds_dry.sql \
  --dry --try=tools/builds_try.sql --table=build_photos
```

Proves it when, before "rolled back, nothing kept": a device finishes once
(true, false for the same device, true for another, false for a model taken
down), a key that is not one refused; the card says builds 2 and keeps
`tested` and `by`, Most built first; three photos allowed and a fourth
refused, under 13 and never asked refused, a removed one not counted; a
report about a photo and one about a comment both in the test account's
stream and both in its one digest, the photo named and the comment's words
said; a photo that is not there refused by its foreign key; the two
buckets private, 8 MB of JPEG, PNG or WebP and 4 MB of JPEG; row security on.

In real browsers, against a local relay holding the new tables and buckets:

```sh
tools/export.sh web
node --env-file=.env tools/web/relay_server.mjs 9104 --static=build/web \
  --hold=model_builds,build_photos,report_photos,share_tests,model_comments --trust-stand-in &
node --env-file=.env tools/web/builds_flow.mjs --url=http://127.0.0.1:9104 --out=shots/builds
```

Proves it when it ends "a build finished counts once per device, and a photo
of it is made safe, shown, hidden, reported and taken out" with no `FAIL`: on
a 390 x 844 touch page, Next to the last step sends one finish and the model
is built once; Back and Next again, and the viewer opened again in the same
browser, send nothing more; a robot's finish not counted, the desktop app's
counted; "1 built" on the page and the card, Most built putting it ahead of
every card built less (one built more, or as often and listed later, may be
ahead: `tools/web/gallery_order.mjs`); a JPEG drawn
with GPS, a make and a comment comes back with markers `e0,db,c0,c4,da`, no
Exif, GPS, make or comment in its bytes, turned upright; the original gone
from the uploads bucket; the photo in the strip and on the profile; three a
model and a fourth refused; under 13 refused in words; the owner hides it
(404 at its address) and shows it again; a report from its Report it reaches
the admin page with the photo, and Take the photo out deletes that one file.
On a deployment (`BW_BYPASS=$VERCEL_BYPASS node --env-file=.env
tools/web/builds_flow.mjs --url=<preview>`, `builds` in
`preview_checks.sh`) every request, the pages' too, says Vercel's bypass,
and what is kept is read from the project with the secret key, this flow's
rows and files only (its model's builds, its builder's uploads, its photos).
The model's page and a photo's file are kept at the CDN for up to a minute
(`SHARED_CACHE`), so a photo added, hidden, shown again or taken out is
asked for again every 5 s until it shows, up to 90 s, and the check says
how long it took. On m81's preview the flow sent no bypass: the listing got
Vercel's 401 and the viewer its sign-in page, which read as the age rule
refusing it. The test accounts' age is answered by `mintSession`
(`answerAge`), and an account never asked is refused with a 422 saying so.
`share_view_probe` (above) proves the app's half: a finish sent once per
device and link, never for a jump, the cover or opening the viewer.

Build it where it is first shown (jump290, 2026-10-26): `--first-told` does
only the phone's first Build it, tapped the moment the viewer is ready where
the page first says it is, as the flow did before m177, and stops. With
`--slow=2` (the page's CPU slowed twice, as a busy box's) the timeline comes
just after Build it is told at the foot. On 974ebff1 a phone's Build it was
told at y 800 and rested at 754, and the tap missed 7 of 13; a tablet's
(820 x 1180) at 1136 and 1039, missed 1 of 3. Since `main.floor_at` reckons
the timeline's top from the foot of the window in whole units (the status
bar is up while the steps are worked out), it is told once, at 754 (8 of 8)
and 1039 (3 of 3), where it rested before, and every tap opened the step
player, most of them taken up before the timeline came. Against the relay
above:

```sh
node --env-file=.env tools/web/builds_flow.mjs --url=http://127.0.0.1:9104 --out=DIR \
  --first-told --slow=2 [--size=820x1180]
```

Proves it when every run ends "Build it, tapped where it was first told, opens
the step player where it stays": `first-told {...}` says where it was told
each time it moved (`moves`, one entry) and `told` equals `rests`.

**Share steps browser flow** (`tools/web/share_steps_flow.mjs`, 2026-10-17):
each page turn of Build it timed from the finger to the frame, and the first
step from the link, on a phone slowed four times, at 300, 1,000 and 4,000
parts (the lowest parts of Orthanc's own model, so the steps are worked out).
About ten minutes a size here, most of it the steps being worked out:

```sh
tools/export.sh web
node tools/web/share_steps_flow.mjs --build=build/web --port=8800 --out=DIR
set -a; . ./.env; set +a
BW_BYPASS=$VERCEL_BYPASS node tools/web/share_steps_flow.mjs --url=<preview> --publish --out=DIR
```

`--build` serves the export itself (`serve.py`, one link a size with
`--share ID=FILE`); `--publish` publishes the three to a deployment from a
throwaway account at a Resend test address (marked a test, so no gallery
lists them), and unpublishes them and deletes the account at the end;
`--ids=300:ID,...` names links already up. Chromium on SwiftShader, 390 x
844 at 3x, touch, `Emulation.setCPUThrottlingRate` 4 from the engine's first
frame (slowed from the start, the download and the engine starting took over
ten minutes). Build it is tapped the moment it is offered and Start the
moment the cover is up; then Next three times, Back, a tap on the progress
bar at step 30, and End. Every engine frame is timed in the page (its
callback, its time inside WebGL, its WebGL calls and draws); a turn is from
the touchend the page heard to the end of the frame that drew the page (the
app says which: `window.brickworksBuildDrawn` = [page, when]) and to the
next frame's start, "on screen"; with `brickworksShare.build.turn_last` (the
turn's own laps: world, outline, view, page, kept), `turn_frames` (the rest
of that frame: to its processing, the processing, the drawing, and the page
told all within it, Main's own processing, the nodes' processing between
the first and the last to process) and whether the page was told all in
that frame. The models are shared as the app shares them, their steps
carried (tests/fixtures/flow_models, written by the Share panel's own
`SharedPages.attach` and held to it by `flow_models_probe`: the flow runs no
godot); `--bare` shares the text alone, as a link from
before carried steps, whose steps the phone works out. The first step is
said as tapped by the flow and with each tap made at once — from the
engine's first frame to the steps being in (`window.brickworksStepsReady`),
plus the cover drawn after Build it and step 1 after Start: the page hears
of a control half a second after it appears, which is the flow's time, not
the app's — with `brickworksShare.carried` and the viewer's way there
(`brickworksShare.opened`: fetched, opened with `ModelStore.open_phases`,
drawn, parts, steps). `--trace=DIR` records a Chromium trace of the turns
and says, for each turn's frame, what ran between the app's marks
(`console.timeStamp` "bw:turned", "bw:process_frame", "bw:first_node",
"bw:last_node", "bw:pre_draw", "bw:post_draw") and the garbage collection
in it: how the grab's twice-a-second search for handles was found in the
nodes' processing. Proves it when it ends "a shared model's pages turn
quickly on a slow phone, and its first step comes up quickly": each turn on
screen under 100 ms at 300 and 1,000 parts and under 200 ms at 4,000, the
first step, each tap at once, within 3 s of the first frame at 300 and
1,000 parts and 5 s at 4,000, and every turn's parts' pictures all drawn
within 1 s of the tap (`window.brickworksPicturesDrawn`). On a box at load 30 to 50 a frame's WebGL
calls wait seconds on SwiftShader now and then, and a turn with them misses
however little the app did (the line says the WebGL time). Measured
2026-10-17 at load 25 to 54 (bench/results/sharesteps-2026-10-17, r7 to
r11, local and preview): the first step, taps at once, 0.25 to 3.2 s after
the first frame with the steps carried, or 6 to 9 s when Start's frame
waited on SwiftShader (9 to 12 s and 75 to 135 s worked out on the phone);
a turn's own work 13 to 56 ms, one to three turns of five at each size over
the bar on WebGL waits of 0.2 to 2.7 s; every turn's parts' pictures in 14
to 130 ms of the tap, drawn ahead. Start's own pictures are drawn when the
page asks if Start comes within the cover's 4 s (`AHEAD_ON_COVER_MS`): 15
to 18 s on this box.
`--report-only`
says it all and judges nothing (a build from before: no drawn mark, no tap
on the bar, the turn read as the first frame after the tap). Pictures `<size>_step1.png`, `_step4`,
`_step30`, `_step<last>` (at full speed), and `times.json`. In
`tools/release/preview_checks.sh` as `share_steps`, run alone.

And the deploy, which is the only proof that counts for the web build:

```sh
node tools/web/check.mjs --url=https://brickworks.diy/app --out=shots/deploy.png
```

Proves it when: it exits 0 and prints `crossOriginIsolated: true`, `the build runs
at <url>`, then four `ok` lines for the view controls it drives in the browser —
turn (right-drag), zoom (wheel), slide (shift-scroll), turn (middle-drag) — ending
`check ok: <url>`. The PNG shows the baseplate with the model on it, not the
loading colour and not a blank canvas. Measured against production 2026-10-02.

And a big design, made the way the owner's froze their computer:

```sh
set -a; . ./.env; set +a
node tools/web/freeze_check.mjs --dir=build/web --out=shots/freeze
```

Proves it when: it exits 0 and ends `the page stayed alive: the app's longest
frame was N ms (budget 500)`, every call answered. Against the build before
2026-10-11 it fails: a check_design was one 31 s task, a submit 43 s, and the
look that followed came back "The Brickworks tab did not answer in time" while
the build animation weighed the model once a step.

### A person's page (/u/), and what it shows

The SQL first, in a rolled-back dry run (never applied by a unit):

```sh
set -a; . ./.env; set +a
PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node tools/apply_sql.mjs supabase/profile_shows.sql \
  --dry --try=tools/profile_shows_try.sql --table=profile_shows
```

It passes when Ada's links, banner and pins are allowed and read back; an
http link, three links, a password in a link, a host with no dot,
javascript:, four pins, a pin twice, a pin or a banner not an id are each
refused by a check; Cy (under 13) and Di (never asked) refused by the
profile's trigger; anon and authenticated may not read; her row gone when
her account is deleted; "rolled back, nothing kept" (2026-10-22: all so).

Then the page, locally from the stand-in's people (Robin with links, a
banner and pins; the house account; Ines with 60 models; Alex with
nothing), and on the relay or a preview with a throwaway designer:

```sh
node tools/web/profile_flow.mjs --out=shots/profile
node --env-file=.env tools/web/relay_server.mjs 8993 --hold=profile_shows &
node --env-file=.env tools/web/profile_flow.mjs --url=http://127.0.0.1:8993 --out=shots/profile-relay
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/profile_flow.mjs --url=<preview> --out=shots/profile-preview
```

It passes when it ends "N passed, 0 failed" (2026-10-22: 196 locally, 82 on
the relay): at 390 and 1280, light and dark, signed out and in, the avatar a
tile with the initial, every shown number not 0, links https and ugc
nofollow, the tabs one current with no count of none, at 390 the avatar,
name, numbers and Follow above 844 px; Robin's numbers builds first (77),
his links said as their domain, the watchtower banner loaded, his pins in
his order, whom he follows and no follower named (Jo, who follows him,
only in More like Robin once it is drawn, for the castles), Share copying the link
and saying so, More opening Report it; the Builds and Collections tabs;
the house's 7 models and its empty tabs' words; Ines's 60 models reached
by Show more twice, page 3 as served 12 cards; on the relay, op=showcase's
seven refusals, Ada's links, banner and pins kept (or "not open yet"
before the SQL on a preview) and her page as above. Achievements
(2026-10-24, docs/SOCIAL.md U13): Robin's five in order (won, ten, tested,
listed, built), the win a link to the watchtower, each with the award icon
and its meaning as its title; the house's include listed and no win; Alex
none; your own `/profile` (Sam) the same ones /u/sam-builds shows. On the
relay, Ada earns each by doing it, read from `?op=profile` after each step:
nothing with a profile alone, `listed`, `tested,listed`, then a photo of her
build of Bob's model `tested,listed,built`, then ten finishes of her castle
`ten,tested,listed,built`, and her page at both widths and themes says so
under her numbers; Cy, with a profile and a listed model, says he is under
13 (his profiles row): his page and its answer 404 naming nothing, and his
own /profile says under 13 with no achievements. Ada is deleted by Delete
account (her photo's file with her). 210 passed locally (14 failed against
base code), 102 on the relay, 2026-10-24. `design_flow` judges
`person`, `person-builds`, `person-lists` (More open), `person-house` and
`person-new` for controls, the scale and zeros.

### People and lists in search: structured data on /u/ and /c/

seo2 (docs/SOCIAL.md, rank 9). `api/people.js` puts one JSON-LD block in
the head of every person's page and every public list's, in every language
and on every tab and page: `ProfilePage` whose `mainEntity` is a `Person`
(name, `@handle`, url, image, bio, their links as `sameAs`, followers as
`interactionStatistic` FollowAction, their models as
`agentInteractionStatistic` WriteAction and whom they follow as FollowAction,
the way Google reads a profile), and `CollectionPage` with one
`CreativeWork` in `hasPart` for each card on the page (a set named as its
page names it, never a Product). The Person's image is their own picture,
or `GET /api/people?op=avatar&handle=X`, their tile as an SVG (404 for a
profile that may not be shown); `web/robots.txt` allows
`/api/people?op=avatar` past its `Disallow: /api/`. Nothing in the body
changes. Read-only, no account:

```sh
node tools/web/seo_check.mjs --before=<a checkout of the base>   # stand-in people and lists, bodies byte for byte
node tools/web/seo_check.mjs --root=<a checkout of the base>     # the base's api/: fails
set -a; . ./.env; set +a; node tools/web/relay_server.mjs 10970 &
node tools/web/seo_check.mjs --url=http://127.0.0.1:10970
BW_BYPASS=$VERCEL_BYPASS node tools/web/seo_check.mjs --url=<preview>   # preview_checks: seo
```

It passes when it ends "PASS: N of N": every block read against
schema.org's own vocabulary (fetched to `~/.cache/brickworks/` monthly;
every type, property and range, a Person's numbers as the page shows them,
a list's parts its cards in order at the addresses they link to, a set in
one a CreativeWork, every address of the site in it open to a crawler by
robots.txt's rules), the image answering as a picture, a bio carrying
`</script>`, `<!--` and a line separator read back whole, a 404 with no
block. 2026-11-22: 88 of 88 on the stand-in (37 pages, each body byte for
byte pre261's; 27 of 31 fail on pre261's api/), 39 of 39 on the relay
(/u/brickworks and its tabs, page 2, /c/yLjjURDRpc and page 2, each in four
languages); rdflib read the blocks as 22 and 134 schema.org triples with no
unknown term.

### The whole site in search: seo_audit

seoaudit (2026-12-10, `bench/results/seoaudit-2026-12-10/AUDIT.md`).
`tools/web/seo_audit.mjs` reads every kind of page as a crawler does, from
a running site (never brickworks.diy): every sitemap the index names
(`/sitemaps/index.xml`: the site's, the sets', the minifigures'
`/sitemaps/figs-K.xml` and `figs-de-K.xml`, the models' copies, Talk's
`/sitemaps/talk.xml` from `api/_talk.js talkSitemap`, and the docs'
`/sitemaps/docs.xml`, a file `tools/docs_site.py` writes), `--sets` sets
and a fifth as many minifigures in four languages, and every page within two
clicks of the home. It fails on what an index cannot use: a sitemap address
that does not answer 200 or names another canonical, a duplicate title in
one language, structured data that is not schema.org (`tools/web/
schema_org.mjs`, shared with seo_check) or lacks what Google's rich result
needs (BreadcrumbList, VideoObject, DiscussionForumPosting, ProfilePage,
FAQPage, SoftwareApplication, Dataset), hreflang that does not return or
names no x-default, a 200 for an address that names nothing, the LEGO® mark
written wrong (`tools/trademarks.py`). It notes the rest (descriptions,
long titles, pictures with no alt or size, clicks from the home):

```sh
python3 tools/site.py /tmp/site && node tools/web/relay_server.mjs 15850 --static=/tmp/site &   # .env sourced
node tools/web/home_shelf.mjs /tmp/site --from=http://127.0.0.1:15850
node tools/web/seo_audit.mjs --url=http://127.0.0.1:15850 --sets=500 --out=/tmp/seo   # summary.json, pages.json
BW_BYPASS=$VERCEL_BYPASS node tools/web/seo_audit.mjs --url=<preview>
```

seoperfect (2026-12-27, `bench/results/seoperfect-2026-12-27/CODE_DONE.md`)
added what came after 12-10, each failing the run when broken: the month's and
week's challenge pages (found from `/api/people?op=challenge` and
`/sitemaps/challenges.xml`, `api/_challenges.js challengeSitemap`), the
village and the home's first posts, in every language; a model's remix line
against its `isBasedOn` and an LDraw credit against its `author`; every
indexable page's link card (og:title, description, image, url equal to the
canonical, twitter:card) and each og:image answering as a picture of at
least 200 px, under 5 MB, at the size it claims; a lastmod on every row of a
page that keeps its day (never a stamp: a catalogue page keeps none) and an
`<image:image>` on each model's and set's row (the og:image, no new address);
robots.txt read as RFC 9309 (`*`, `$`, longest rule) with the costly
addresses shut (the API, /app, /e/, /b/, a whole .mpd, scene, room and
changes, site search's results) and every page open; and a page with nothing
of its own (a check's model, a profile with no model, build, list or set, a
list with nothing in the gallery) kept out of the index. The relay types
robots.txt as text: as octet-stream the audit read no rule of it.
`tests/test_seo.py` holds the server's side of each; each of its seoperfect
tests fails on the code before.

A model's page now says its builder in its title ("X by Y — a Brickworks
model", in each language), the way to it as a BreadcrumbList (the gallery,
its sharer's page, the model) and its clip as a VideoObject; a minifigure's
page names its copies (hreflang) and its number in its title, with a
CreativeWork and a BreadcrumbList; a thread's page a BreadcrumbList (Talk,
its board, the thread); `/challenge?id=N` of no challenge answers 404 with
noindex. `tests/test_seo.py` holds each.

seorender (2026-12-27, `bench/results/seorender-2026-12-27/CODE_DONE.md`):

- **A month's and a week's page drawn before any script**
  (`api/_challenge_page.js drawnChallenge`, called by `challengePageHtml`
  with `challengeAnswer`, the answer `op=challenge&id=N` gives a visitor):
  the head as `web/challenge.js` draws it for a visitor with the assistant
  off (its title the h1, brief, the week or month beside it, rules, the way
  in, its days and countdown, numbers), shown at once (`<html data-drawn>`);
  its entries as the gallery's cards, a week's template as a card of its own
  (`#prompt-template`, drawn by the script too), kept unseen until the script
  has drawn them again (scripts off: shown); an Event online (its days, its
  page a VirtualLocation, `workFeatured` its entries) and a BreadcrumbList.
- **A challenge's own card** (`/challenge/N.png`, `/de/challenge/N.png`,
  `op=challenge_card`, `api/_challenge_card.js`): its title in Liberation
  Sans (a TrueType reader and rasterizer in plain JS, the fonts packed beside
  the people function by `tools/package_api.sh`) beside its model's picture
  where it has one, 1200 x 630, its address `?v=` what it shows, kept a year.
  Every month's and week's og:image, and `/challenge.png` redirects to the
  card of the challenge shown.
- **Titles that fit** (`api/_directory.js fitTitle`, 60): sets, theme hubs,
  minifigures, models, LDraw sets, profiles, lists, threads, challenges and
  the docs (`tools/docs_site.py`) drop the site's words first, never their
  own; three static pages' titles lost "· Brickworks".
- **Talk described by what is in it** (`api/_talk.js boardAbout`,
  `threadAbout`): a board's purpose, its count and newest titles; a thread's
  first post, what it asks from the studio, who started it where and its
  replies.
- **A date range said one way** (rangefix, 2026-12-29, `web/card.js
  rangeSaid`): every formatRange of the site's (a challenge's days on its
  page, its card and its description, the home's challenge and week) goes
  through it, each run of spaces beside the dash one thin space (U+2009),
  as Node's ICU writes it and Chromium's does not; before, the German week of
  28 December to 3 January wrapped once the script said it again and the bar
  under it moved.

```sh
node --env-file=.env tools/web/relay_server.mjs 14250 &
node --env-file=.env tools/web/challenge_drawn_check.mjs --url=http://127.0.0.1:14250 --out=/tmp/drawn   # preview_checks: challengedrawn
python3 -B tools/minitest.py tests/test_seo_render.py tests/test_range_said.py
curl -s http://127.0.0.1:14250/challenge/109.png -o /tmp/card.png   # look at it: 1200 x 630
```

`challenge_drawn_check` passes when it ends "PASS: N passed, 0 failed": with
scripts off at 1280 and 390, in English and German, one h1 the challenge's
title, the brief shown, its days, a month's rules, each entry a card to its
model with alt and size, a week's template a card to its page, its Event;
with scripts on, every part of the head the server drew is where and what the
script draws (each box within 1 px), and no layout shift in the head (the
page's CLS at most 0.1). `seo_audit.mjs` fails on each: a challenge's h1,
brief, entries, template or Event missing before scripts, a challenge's
og:image the site's, a title over 60 that ends in the site's name, a Talk
description no longer than its title (and notes one under 120).

### Search engines told of new pages, and the site proved the owner's

searchreach (2026-12-28, `bench/results/searchreach-2026-12-28/CODE_DONE.md`):

- **IndexNow, once a day** (`api/_indexnow.js`): the front's cron
  (`/api/share/feature`, 00:07 UTC, `api/share.js feature` through
  `runFeatures`' `tell`) then POSTs `{host, key, keyLocation, urlList}` to
  https://api.indexnow.org/indexnow: every page the sitemaps list whose day
  is in the last 25 hours (`searchPages`: `sitePages`, `modelPages`,
  `api/_talk.js talkPages`, `api/_challenges.js challengePages`, the same
  functions the sitemaps are drawn by), at most 10,000, newest first.
  `indexNowBody` (pure) lets through only brickworks.diy's https pages of the
  kinds the sitemaps list (never /m/X/v/N, an embed, a query but a
  challenge's ?id=N). Only live's own run sends (`mayTell`): VERCEL_ENV
  production and Vercel's cron by its agent (it calls live at its own
  vercel.app address) or a request at brickworks.diy; a preview's checks and
  Run now never do (every deployment here is VERCEL_ENV production). Its
  status and count are in the cron's answer and record (`said.indexnow`) and
  the log line `indexnow: 200, 37 pages`; a failed send never fails the rest.
  The key file is `web/e59c387a89546b2a7b18368de2405245.txt`, the key alone.
  `supabase/searchreach.sql` dates a profile in the sitemap by its newest
  listed model too.
- **Verification tags** (`tools/site.py with_verification`): the home's head
  carries `<meta name="google-site-verification">` and
  `<meta name="msvalidate.01">` exactly when GOOGLE_SITE_VERIFICATION and
  BING_SITE_VERIFICATION are set where the site is built, and neither
  otherwise; `tools/deploy.sh` reads them from Vercel's production variables
  by name (`tools/release/site_verification.py`; never for a unit's preview;
  a Sensitive one cannot be read back and is said).

```sh
python3 -B tools/minitest.py tests/test_indexnow.py tests/test_site_verification.py tests/test_launch.py
GOOGLE_SITE_VERIFICATION=x... BING_SITE_VERIFICATION=y... python3 tools/site.py /tmp/site   # then the home's head
node --env-file=.env tools/web/relay_server.mjs 14300 --static=/tmp/site &
GOOGLE_SITE_VERIFICATION=x... BING_SITE_VERIFICATION=y... node tools/web/seo_audit.mjs --url=http://127.0.0.1:14300 --sets=40 --verification
```

- **A link card picture of the size its head says** (round 2): a model's
  page, its steps page, a profile and a list name the model's picture as
  `/m/X.png?w=1200` (`api/_directory.js linkPicture`; `linkPictureSized`
  decides the og:image:width/height), which `op=image` answers at 1200 x 630
  whatever its app sent (`api/_cutout.js linkCardPng`: the PNG as it is when
  its header says that size, else drawn to it, fit on white; the app sends
  800 x 420 over the 600 KB cap, `share_panel.gd _png_under`). The bare
  `/m/X.png` is as sent, and no head says its size. A maker's description
  under 100 characters is followed by the model's parts, maker and what its
  page offers. `tests/test_link_picture.py`; share_probe checks the address
  answers 1200 x 630.

`seo_audit.mjs` fails on each: no key or payload in the read checkout
(`--root`), the key file not 200 with the key alone as text or shut by
robots.txt; the payload built from the sitemaps it read naming an address no
sitemap lists, a page it read as noindex, another host, more than 10,000, or
leaving out a row of the last 25 hours; an empty or doubled verification
tag; with `--verification`, a value set that is not in the head exactly, or
a tag with none set. It prints `indexnow: N of M sitemap rows would be sent
today`. After a release, the first real ping is production's cron at 00:07
UTC: read its record in /admin › Site or the function's log line.

### Your account as your profile (/profile, /settings)

docs/SOCIAL.md U6. Throwaway accounts on the site's live project, deleted
by the end; a relay, or a preview:

```sh
node --env-file=.env tools/web/relay_server.mjs 8890 &
node --env-file=.env tools/web/account_page_flow.mjs --url=http://127.0.0.1:8890 --out=shots/account_page
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/account_page_flow.mjs --url=<preview> --out=shots/account_page
```

It passes when it ends "account page: N passed, 0 failed": Ada set all the
old page could (name, handle, words, two links, a banner, two pins, a
favourite, a private collection, two email choices, whom she follows
shown); signed out both pages offer Sign in; signed in at 1280 and 390 in
both themes her head as `/u/` draws it with her links, banner and pins in
her order, the tabs Models · Builds · Saved · Sets · Insights with Models
open (4 of her 5 and Show more), under 2,000 px at 1280, avatar, name and
Edit profile above 844 px at 390 with the head's buttons in one row; Edit profile holds all nine fields as she set them, a name changed
there shows with no reload and nothing else changes (`?op=me` and her
public page read back); Saved, Sets and Insights drawn, and a reload keeps
the tab; her own `/u/` page offers Edit profile (to her alone) and it opens
the dialog; `/settings` has the seven rows with her choices, an email choice
and the theme changed and changed back, Settings' Edit profile opens the
dialog, Sign out; Bea with no profile sees two fields and her profile
drawn at once; Ada deleted from Settings is gone from the sign-in service,
her page and models 404, and no row of hers in people, profile_shows,
model_collections or model_favourites. `design_flow` judges `account`
(Edit open), `account-saved`, `account-sets`, `account-insights` and
`settings` (Delete open).

### Your own picture as your avatar, and your likes on your profile

docs/SOCIAL.md D11, U5, U6; `supabase/avatars.sql`. Locally with the
stand-in's people (Robin and Priya chose pictures, Robin shows their
likes), then on a relay that holds the file's tables, or on a preview:

```sh
node tools/web/avatar_flow.mjs --out=shots/avatar
node --env-file=.env tools/web/relay_server.mjs 8871 --hold=profile_avatars,profile_choices &
node --env-file=.env tools/web/avatar_flow.mjs --url=http://127.0.0.1:8871 --out=shots/avatar-relay
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/avatar_flow.mjs --url=<preview> --out=shots/avatar-preview
```

It passes when it ends "PASS: N passed, 0 failed". Locally: Robin's
picture loaded and round on their head, their cards, the model page's
byline and comments, the feed; Mika's, Jo's and Sam's the tiles; Robin's
Likes tab counted 3, newest first; Sam has none; Sam's crop sends a square
JPEG of 120 to 400 px whose middle is the face dragged into the circle; 9
MB and a text file refused in words. On a relay: the refusals, Ada's
picture in Edit profile, her head and header with no reload, on her page,
card, model, comment and Bob's feed at both widths and themes; her Likes
shown from Settings and hidden again; the owner takes it out on /admin
(MASTER_EMAIL) and its file 404s; a third replaces a second (its file
404s); Remove the picture; deleting the account deletes its file. On a
deployment before the file: every avatar the tile, no Choose a picture,
and a picture or Likes 503 "not open yet". `design_flow` judges
`account-picture` (the crop dialog) and `person-likes`. The SQL's own
refusals and cascade: `tools/avatars_try.sql` in the dry run
(`tools/apply_sql.mjs supabase/avatars.sql --dry --try=tools/avatars_try.sql`).

### The gallery (/gallery), as a person uses it

The SQL first, in rolled-back dry runs (never applied by a unit): what it
adds, then that the gallery answers as it did.

```sh
set -a; . ./.env; set +a
PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node tools/apply_sql.mjs supabase/gallery_tabs.sql \
  --dry --try=tools/gallery_tabs_try.sql --table=shared_models
PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node tools/sql_compare.mjs supabase/gallery_tabs.sql comments
```

The first passes when the Tower's card says 1 comment (its hidden one not
counted); Top over all time is Tower, Wall, Hut, over 30 days Tower, Wall,
over 7 days Tower; with the assistant the Hut and the Tower, by hand the
Wall; Bob's Following Ada's three, the Hut gone from it once uncredited,
Cy's none; a visitor's list no test model; gallery_models the same as
directory_models on all 14 questions without a new word; both functions
the service role's alone; and "rolled back, nothing kept" (2026-10-22: all
so, a page of Top in 9 ms, this week's in 5). The second passes at "17 of
17 answered the same" (2026-10-22).

Then the page, this checkout's `web/` and `api/` with the stand-in's API
and a crowd of 130 behind its own models, or a deployment's pages with the
same API:

```sh
node tools/web/gallery_flow.mjs --out=shots/gallery
BW_BYPASS=$VERCEL_BYPASS node tools/web/gallery_flow.mjs --url=<preview> --out=shots/gallery-preview
```

It passes when it ends "N passed, 0 failed" (2026-10-22: 37 locally, and
37 with `--url` on `relay_server.mjs` serving this checkout's pages;
2026-10-26: 41 locally): at 390 x 844, light and dark, the first card's
picture within 330 px of the top, two to a row (the most cards sharing a
top, outside the shelves' rows) and four cards' names on the first two
screens; at 1280 x 900 five whole cards, five to a row (four before
2026-10-26); at each, one row of marks at most (a mark clipped off by
`.marks` is not counted), none shown on 90% of the cards, and no card
whose numbers' row is its like alone; Top over all time with this week's
pick first and no count of 0; New newest first; Top over this week the
week's, no pick or shelves; the Space pill pressed; Made with the
assistant every card made so and its mark left off (`data-quiet` says
made, as every card carries it), Filters saying 1; Following only signed
in, only whom Sam follows; a search with New, a size and two pages or
more opened by somebody else at 390 in the dark showing the same cards in
the same order (five shorter cards a row bring a third page with the
same scroll); Filters a sheet inside a phone's screen; nothing matching said,
and Clear bringing the gallery back; a like from a card signed out asking
to sign in, signed in pressed and one more at once, its page saying
Liked; three pages by scrolling (the end 100 px under the screen), then
Show more, page=5 in the address; flung to the foot, the next page waiting
with Put yours here where it was, and Show more drawing it at once;
Back to card 101 within 100 px; the empty gallery, an empty Following and
a quiet week each saying theirs with its way; and `api/share.js` before
the SQL refusing a window or Made in words (400), after offering them with
each card's comments. Pictures `gallery_<width>_<theme>[_fold].png` and
each step's. `design_flow` judges `gallery` for controls, the scale and
zeros.

### Upload a model file (/share-model)

docs/SOCIAL.md round 8. A model made in BrickLink Studio or any LDraw
program shared from the site: the file read in the browser
(`web/share-model.js`, a Studio `.io` by `web/studio-io.js`), published by
`POST /api/share` as the app publishes, its pictures drawn here from its
own `/m/<id>/scene.json` by `web/viewer3d.js`. Throwaway accounts, deleted
with what they shared:

```sh
set -a; . ./.env; set +a
node tools/web/relay_server.mjs 10840 &   # this checkout's pages and API
heavy node tools/web/share_model_flow.mjs --url=http://127.0.0.1:10840 --out=shots/share-model
BW_BYPASS=$VERCEL_BYPASS heavy node tools/web/share_model_flow.mjs --url=<preview> --out=shots/share-model-preview
```

It passes when it ends `share_model_flow: PASS`: a picture, a `.txt`, an
empty file, a title alone, a Studio file with no model refused in words
with the file's name (nothing sent); a file's address and folders left out
and said, and the form saying its file can be downloaded; an `.lxf` showing the app's way in,
one tap (`/app`); four Studio files read in the page with their names
(2021, AES-256, a Part Designer part, 2025); a line LDraw has no type for
refused by the server into the form, nothing kept; the 353-part
`three_core_rocket.mpd` at 1280 and the same model as a Studio `.io` at
390 x 844 (dpr 2) each chosen to its own `/m/<id>` with one tap within 60
and 120 s, the check's own pictures left out of the time and said (each
phase printed: read, sent, drawn, put on its page); for each, the server's
count equal to `checkModel`'s, its parts list's pieces the same, the
version's steps the file's (null for none), version 1 alone, and its link
picture (PNG), gallery card (WebP) and page cut-out (its own PNG) served;
each share exactly `publish, pictures` (its link never taken down), the
focus on the progress as the form goes; a publish whose answer is lost
after the server kept it said so, and Share it again going on with that
link (one link of that name); a pictures answer lost, and Try again
putting them on with no second publish;
signed out, Share it asks to sign in and sends nothing; an account under
13 told so in words, nothing kept; and at 390, 768 and 1280, light and
dark, nothing wider than the window and the gallery's Upload a model file at
least 44 px on screen. Pictures in `--out` (`look_<width>_<theme>_*.png`,
each step's). `design_flow` judges `share-model` (an LDD file, then its
form) with every page.

The review's attacks and byfix's proofs (bench/results/byfix-2026-11-21/):
`byfix_api.mjs` (the server: private lines left out of the download,
op=pictures' guards, at 19 of 20 a whole share, at 20 of 20 nothing made),
`bomb_frames.mjs` (hostile `.io` files in Chromium, no task over 200 ms),
`compare_fixtures.mjs` (every Studio fixture read exactly as before), and
bench/results/byreview-2026-11-21/run_attacks.sh's lost, quota and bomb.

### A collection followed, and Share's sheet

docs/SOCIAL.md U11 and U14. The SQL first, in a rolled-back dry run with
trial queries (never applied by a unit):

```sh
set -a; . ./.env; set +a
PG_MODULE=/tmp/pg/node_modules/pg/lib/index.js node tools/apply_sql.mjs supabase/collection_follows.sql \
  --dry --table=collection_follows --try=<a file of queries>
```

Then the pages with no network, from the stand-in (Robin's castles, which
Sam, Jo and Priya follow; the watchtower in two public collections):
`tests/test_model_page.py` (the pill, the part's cards and covers, the
collection's head, Follow, Share, More, followers hidden at none),
`model_page_flow.mjs` (Share's sheet: the link selected, Copy link and Copy
code onto the clipboard and said, Escape back on Share, a phone's own
sheet offered and given the link; "In N collections" and its tab, the pill
bringing the part into view; the embed light chosen on a dark computer and
dark on a light one, the computer's with nothing chosen), `keyboard_flow`
and `design_flow`/`a11y_flow` (`model` with the sheet open, `collection`
with More open). Then live, with throwaway accounts, once the SQL is
applied:

```sh
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/list_follows_flow.mjs --url=<preview> --out=shots/list_follows
```

It passes when it ends "list follows: ..." with no FAIL: Bob's Follow on
Ada's empty collection (its cover "No pictures yet") pressed, Following,
"1 follower"; a visitor told the count and no name; Ada's own refused
(409) and her counts unchanged; Cy (under 13) told why on the page and
refused (422); Ada puts her tower in and Bob's feed says "Ada Collects
added “…” to their collection “…”" with the tower's card, linked both
ways, counted on his avatar; the tower's page "In 1 collection" and
"Collections 1", the pill bringing its card into view; the collection's
cover the tower; let go, Follow again with no count and nothing in his
feed; made private, its page 404 and no collection on the tower's page.

### The gallery, one page to browse (/gallery, /builds, /gallery-lists, /library)

Builds and Lists are tabs only once their list holds somebody's work, or
while they are the tab shown (`web/gallery.js` showShelves: hidden as
served, each list's first page asked at the tab's own address, `<html
data-rooms="ready">` once answered; polish2). browse_flow and gallery_flow
ask each list themselves and expect its tab on the row only when it holds
one.

The copies and their words first (`tools/browse_pages.py --check`,
`tests/test_browse_pages.py`, `tools/site_lang.py --check`). Then on a
preview, signed out, nothing written:

```sh
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/browse_flow.mjs --url=<preview> --out=shots/browse
```

It passes when it ends "browse: ok": each tab pressed at 1280
keeps the window's marker (no new document) and one header, `#q`,
`#tabs`, `#toolbar` and `#models`, puts its address and marks itself, and
its first cards are the API's (`op=list`, `sort=newest`, `op=builds`,
`op=collections`, `op=library`); Back from Top to Sets scrolled to 1200
lands on Sets within 40 px, Forward on Top; "castle" typed on Top is kept
on Sets (`/library?q=castle`, the sets' search's cards); each tab's
address reloaded opens on it; `/library`, `/library?theme=Town` (its pill
pressed), `/builds`, `/collections` and `/de/library` answer 200 with
their canonical and en/de/fr/es/x-default alternates on the right tab;
at 390 and 1280, en and de, the tab row fits or scrolls inside itself,
every tab reachable whole, nothing sideways. Pictures
`<tab>_<width>_<lang>.png` and `_scrolled.png` in `--out`; look at them.
Against brickworks.diy before this change it fails (a tab was a page).

### The gallery's Lists (/gallery-lists; /collections until lists2a)

The SQL first, in a rolled-back transaction (Ada's and Bob's public ones
in both orders; the private, the empty and a barred owner's never; a test
account's only with tests; the page's bounds; made private, gone; the
service role's alone):

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/collection_directory.sql --dry --try=tools/collection_directory_try.sql
```

With no network, from the stand-in: `design_flow` and `a11y_flow` pages
`collections` and `collections-followed` (Sam's and Robin's public ones,
never Sam's private one; Follow drawn signed in). Then live, with
throwaway accounts, once the SQL is applied:

```sh
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/collections_flow.mjs --url=<preview> --out=shots/collections
```

It passes when it ends "collections: public ones as cards ..." with no
FAIL: Ada's tower in her public list and her private one; a
visitor's `/gallery-lists?tests=1` lists the public one as a card (name,
Ada's avatar and link, "1 model", the tower's picture as its cover, linked
to `/c/<id>`, Follow) and never the private one; without
tests no test account's; the gallery's tab "Lists" and the footer link to it; Bob
at 390 px dark presses Follow on the card, Following and "1 follower",
the API agreeing, one batched request answering for the cards; Most
followed, pressed in place, lists it; 390 and 1280 px in both themes with nothing
sideways; made private, gone; then every old address (`/collections`, with
`/`, `.html`, a query, `/de/`, `/fr/`, `/es/`) a 301 to `/gallery-lists` with
its query, `/docs/collections` to `/docs/lists`, and every link to
`/collections` crawled from the sitemap's own pages and every docs page
landing on Lists (none should be left).

### Your sets and lists (/lists, Own, Want and Save on every card)

The SQL is applied (`supabase/lists.sql`, its tries
`tools/lists_try.sql`). With no network, from the stand-in: `design_flow`
and `a11y_flow` page `lists` (Sam's list, its New list dialog and a card's
panel) and `card_check`. Then live, with throwaway accounts, against a
preview or a local relay on a port of your own (never 10080, which fetch
and Chromium refuse as unsafe):

```sh
node --env-file=.env tools/web/relay_server.mjs 10081 --static=web &
node --env-file=.env tools/web/lists_flow.mjs --url=http://127.0.0.1:10081 --out=shots/lists
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/lists_flow.mjs --url=<preview> --out=shots/lists
```

It passes when it ends "lists flow: all passed" with no FAIL: a visitor's
Own opens the sign-in saying why; Ada's Own on King's Castle's card is
pressed at once, its toast's Undo takes it back, the server agreeing each
time, and My collection holds it as a hand copy; on its page Own shows
pressed, Want puts it on her wishlist, the panel's New list… makes a list
with it in; her tower's gallery card's panel (Saved first) puts it in the
same list and its chevron shows the dot; on `/lists` both, newest first,
an arrow moves the set first (the server keeps it) and Undo puts it back;
made public, Bob and a visitor see `/c/<id>` with its og:title and two
cards and Share's sheet has its link; made private, both get 404 and it is
out of the directory; the profile's Sets tab appears only once she shows
it, with its numbers, a theme filter and a search; a Rebrickable CSV makes
Galaxy Explorer owned; Download CSV holds both; at 430 px with touch in
both themes the panel is a sheet at the foot and How many goes to 2 and
back; nothing sideways and no script errors. 21 pictures, each looked at.

And lists2a's, in the same run (`supabase/lists_link.sql` applied first):
the tower's page has one Save, the card's, its arrow opening the same
panel as the card (rows equal, Saved and the list ticked), both presses by
`op=keep` alone; Share on the private list asks with Anyone with the link
chosen and Public, its sheet's link `/c/<id>?link=<22>`, the rail saying
"by its link" and Stop sharing shown; Bob and a visitor open the link
(200, "Shared with you by its link", robots noindex, two cards, no Follow,
no hreflang), `Cache-Control` no-store and `X-Robots-Tag` noindex; without
its key, with another key, and `list_items` without it, 404; absent from
her profile's page and answer, the directory, its search and the sitemap;
Stop sharing, and the next request for the link is 404; shared again a new
key opens it and the old stays 404; Bob's `list_link` 404. Add sets on I
own with a three-row Rebrickable CSV shows 1 to add, 1 already there, 1
not found and "Add 1 set"; Cancel leaves the collection row as it was; Add
brings in Galaxy Explorer and leaves King's Castle at 1; a list's own Add
sets, typed, shows the same three, Cancel writes nothing, Add puts in only
Galaxy Explorer.

### What you own and lack (a card's share, What you're missing, You own)

ownedparts (2026-11-23). A card says "You have 87%" (`web/card.js`
`ownedLine`) from half a model's parts up, "✓ You have every part" at all
of them, nothing under half and nothing signed out, from the share the
gallery's one query already counts for the page (`op=list&mine=1`). A
model's Parts tab, signed in, says how much of it you have and offers All ·
Missing · Have all; Missing lists only the lots short, each with how many
more and how many you have, and BrickLink XML, Rebrickable CSV and LEGO®
Pick a Brick CSV of just those (`api/share.js` `op=parts_missing`,
`api/_owned.js` `missingOf`, `heldOf`). A set's page has You own − n + in
Parts you own (1 to 99, 0 takes it out: `web/keep.js` `ownCount`, the own
op refusing past `MOST_OWNED`) and In N lists (`api/_lists.js`
`setListsOf`, from `set_lists`). The SQL (two read-only functions, no
table) and the sums, with no network:

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/owned_quantity.sql \
  --dry --try=tools/owned_quantity_try.sql --table=collection_pools
node tools/web/ownedparts_probe.mjs --out=shots/ownedparts_probe
```

The dry run proves it when Ada's holds are
`[["3001",1,2],["3001",4,7],["3794",15,5]]`; 3003 alone, nothing asked,
nobody's pool and over 5,000 parts each `[]`; 6020-1 with tests count 2,
Shelf then Castles, never Mine, the wishlist or Gone, without tests 0; only
the service role executing; the plan an index scan on
`collection_pools_pkey`. Until it is applied, What you're missing reads the
pool's shards instead (slower, the same answer) and In N lists says
nothing. `ownedparts_probe` ends "ownedparts_probe: 46 passed, 0 failed":
three models of real OMR files (6541-1 with 6596-1 inside it, 6596-1 twice,
6660-1 three times with 6596-1) less real inventories owned, 0 keys wrong
against a count from the raw rows, the BrickLink XML parsed back item for
item, every Pick a Brick line a known LEGO® element, a model of 0 parts and
one of 4,000, the own op's count at its edges (99 kept; 100, -1, x and 2.5
refused 400; a stale count 409; an import's 120 taken down to 119), the
card's line at its edges.

Then live, with three throwaway accounts and the raw rows read through the
database's own connection (read only), against a preview or a local relay
on a port of your own:

```sh
node --env-file=.env tools/web/relay_server.mjs 11461 &
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/web/ownedparts_flow.mjs --url=http://127.0.0.1:11461 --out=shots/ownedparts
BW_BYPASS=$VERCEL_BYPASS PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/web/ownedparts_flow.mjs --url=<preview> --out=shots/ownedparts
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/ownedparts_timing.mjs --a=<pre261 preview> --b=<preview> --out=shots/ownedparts
```

`ownedparts_flow` proves it when it ends "ownedparts: every card's share,
what is missing of three models, You own and its attacks": each account's
24 cards 0 wrong against the raw rows and every line as its numbers say;
Bo's first three every part, 60%, nothing; signed out no shares; three
models' missing 0 keys wrong, the BrickLink XML parsed, every Pick a Brick
line an element of a lot short; at 1280 and 390 in both themes the gallery
with no API ask a card, Missing chosen with only the short lots and their
lists (`parts-missing-*.png`), the downloaded XML the answer's own; Cy's You
own 3 (`set-owned-*.png`) and, once the SQL is applied, In N lists with
Cy's list (`set-lists-*.png`); 100, -1, x and nothing refused in words with
the field back and the account unchanged; Enter then leaving the field
sends one change; the other tab's 6 said; taken out in the other tab said;
signed out mid-page asks to sign in. `ownedparts_timing` passes when b is
within 50 ms of a at the median of 16 same-moment rounds.

### The gallery's Builds tab (/builds) and More like on a profile

With no network, from the stand-in: `design_flow` pages `builds` (the
stand-in's five photos as cards) and `person` (More like Robin Castell:
Jo and Mika, Follow beside each). The SQL of More like in a rolled-back
transaction:

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/designers_alike.sql --dry --try=tools/designers_alike_try.sql --table=model_needs
```

Then live, with throwaway accounts, on a preview or a local relay
(`node tools/web/relay_server.mjs PORT --static=web`, `.env` sourced):

```sh
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/gallery_builds_flow.mjs --url=<preview> --out=shots/gallery_builds
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/alike_flow.mjs --url=<preview> --out=shots/alike
```

Each passes when it ends "gallery builds flow: passed" / "alike flow:
passed" with no FAIL. On a checkout without them, `/builds` is the 404
page and Ann's page has no More like: both fail.

### The village (/village), its row on the home, and founding builders

With no network, from the stand-in's street (`design_stand_in.mjs useVillage`:
five houses, three founders):

```sh
env -u PARTS_URL -u SUPABASE_URL ~/.claude/claude-core/bin/heavy node tools/web/village_flow.mjs --out=shots/village
```

It passes when it ends "village_flow: 0 FAIL": `/village` at 1280 and 390 with
every house credited (one "a builder"'s), three founder chips and the wall, the
picture drawn from the houses' parts; `?house=2` ringed (its yellow counted in
the picture) and its card lit; the link fetched as Discordbot unfurls with
`/village/2.png`; a reported house hides; the home's village row on the first
screen at both sizes and a moved-in post in the feed; `/de/village` in German.
The page's picture is `/village.png?ground=none` (`drawModel` `clear`, an RGBA
PNG with what no part covers clear), its frame `var(--picture-ground)`, so it is
dark on the dark page (uxaudit14 #10; the flow measures the clear share and the
frame's lightness in both schemes); a chat's card (`og:image`) stays opaque.
Signed in as house no. 1's owner, the lede is "Your house is no. 1: share it"
(`#village-lede-share` opens the share sheet), and Build your house, its note
and the waiting plot's "your house" are gone (`web/village-page.js` shareMine).
When the village answers, the row's words say the plot the next house takes and
the founding number still open (`op=village`'s `next` and `founder_next`, null
once the hundred are; `web/home-feed.js` villageSaid: "Build a house in two
minutes and it takes the next plot in the village: plot no. 2 is waiting.
Founding builder no. 1 is still open.", and how many have a house once two do;
uxaudit16 #7: "Every first build becomes a house" stood beside a street with
nobody's house in it), written in at the deploy (`tools/web/home_shelf.mjs`
`filled`'s `village`) and again by the page: the words keep the height they
were served at (`web/landing.js` villageRow), so the line moves nothing under
the row (speed6: it moved the feed up 23-24 px, CLS 0.0055 on a phone). Check:
`tests/test_community_true.py`, and `landing_check.mjs` against a relay or a
deployment ("people": the row is villageSaid of the server's answer).
The guide's end card, against a fake server:

```sh
PROBE_SIZE=1280x800 tools/probe.sh first_build_probe -- --village --pictures=@out
PROBE_SIZE=390x844 tools/probe.sh first_build_probe -- --village --pictures=@out
```

(i'') passes: published by link to the account, placed, the card saying "no. 7"
and "founding builder no. 3", See it in the village opening `/village?house=7`.
sharer_probe (c) at 1280 and 390 checks the end card leaves where Save stood
clear: at a desk the card stands so no answer covers it
(`FirstBuild.Callout.clear_of`); on a phone the answer there takes no press
from the pointer still on it (`FirstBuild._lingering`).

The real sign-in path, in a person's browser, behind a relay of the export
that writes to the live database (needs `village.sql` and `founders.sql` on
production; a throwaway account, erased with everything of it at the end and
read back, read-only; the relay serves `/village` as deploy.sh routes it):

```sh
set -a; . ./.env; set +a
node tools/web/relay_server.mjs PORT --static=build/web --live-db &
heavy bash tools/release/live_db.sh WHO node tools/web/first_build_flow.mjs --url=http://127.0.0.1:PORT \
  --sizes=none --to-end --village --end-size=1280x800:dark --out=shots/village_real   # and 390x844:light
```

It passes when it ends "0 FAIL": Put it in the village pressed signed out, the
door, the address and the minted code typed, the card saying "no. N" with See
it in the village, `/village?house=N&tests=1` ringed with its card lit, and the
throwaway erased with no account, model, file or house left.
The pure parts (layout, refusals, ring, the founder's award) are
`tests/test_village.py`; the SQL dry-runs with `tools/apply_sql.mjs
supabase/village.sql --dry` and `supabase/founders.sql --dry`. On a checkout
without it `/village` is the 404 page and the end card's primary is Share it.

**Share it keeps the village** (uxaudit14 #2): the end card's Share it opens Share over the card, which
waits behind it (`FirstBuild.sharing`, page state `guide.sharing`, its while held: `_end_waits`), and
the panel's Done or × brings it back with Put it in the village still its primary (`_follow_share`); only
Keep building ends it. Signed out (or signed in with no house in), the first house the guide's Save kept
here (ShellPrefs `first_house`, its plot `first_house_village` 0 till it is in) is offered at the head of
Welcome back's What came back: "Your house is not in the village yet" · Put it in (`start_village_offer`,
page state `studio_start.village_offer`, `StudioStart._offer_house`), which opens it and puts it in by the
end card's path (`Main` `village_wanted` -> `FirstBuild.put_in_village_later` -> `Main.village_it`; the
answer in the bell with See it). Checks: `first_build_probe` (i) ("...Share put away: the end card is
back", "...Keep building ends it"), `start_out_probe` (i), and in a browser `first_build_flow --to-end`
behind a relay with `--hold=unlisted_links,unlisted_shares` ("while Share is up the end card waits behind
it", "the panel's Done brings the end card back", "Keep building, and only it, ends the guide").

### The LDraw library (/library) and a set's page (/library/<id>)

Every set the app's Library opens (LDraw's Official Model Repository, the
parts store's `library/index.json`), browsed as the gallery is, and a page
per set made by `api/share.js` `sharePage` itself (`model.library`): the
store's index and files alone, never the database. The code first, with a
store of its own:

```sh
python3 tools/minitest.py tests/test_library_site.py
```

The tests hold the index to the app's edge (an entry out of `library/`,
an id with a dot, a licence the site cannot pass on, an id twice), search
as `ModelLibrary.search` does (a set's number, every word, theme, decade,
size, the five orders), credit every modeller a file names (not a part's
author, not LDCad, no login or address), count the steps its file lays
out, draw a set's card (`/library/<id>`, its picture, its number, theme
and year), and answer the shelf, a page, its pictures and its file through
the handler asking the store and nothing else. Then a deployment, or
locally anything routed as `tools/deploy.sh` routes `/library/...`:

```sh
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/library_site_flow.mjs --url=<preview> --out=shots/library_site
```

It passes when it ends "library_site_flow: all passed": /library at 390
and 1400 px, light and dark, 1,500 sets or more with 24 cards drawn and
each card's page, number and modeller, nothing sideways, the footer's and
the gallery's links; 10179 finding the Millennium Falcon alone, kept in the
address, and Star Wars's pill; its card opening `/library/omr-10179-1` at
both widths and in both themes, its cover drawn, "Modelled by Roland Dahl
for LDraw's Official Model Repository" linked to its LDraw page, CC BY 2.0
with the licence's link, its parts, steps, set, theme and year, View in 3D
and Open in Brickworks both `/app?new=1&library=omr-10179-1`, more Star
Wars sets; its parts list with our own pictures drawn; Share's link and no
embed; a set not in the library a 404; parts.json and the cover from the
site; and Open in Brickworks opening 106-1 UNICEF Van, 65 parts, in the app
(`--no-app` leaves that out where there is no app). The pictures are the
app's own renderer's (`tools/library_build.py pictures`, then
`tools/storage_library.py DIR --pictures`); a set not drawn yet shows the
Library's cover in their place.

### Plans, coming soon (/plans) and its interest form

The SQL first, in a rolled-back transaction (an entry, the same address
and plan again changed and not added, the other plan a row of its own, the
table's checks, ten tries from one place then refused, counts with the test
addresses apart, forgotten; anon and signed-in refused everything):

```sh
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/plan_interest.sql --dry --try=tools/plan_interest_try.sql --table=plan_interest
python3 tools/minitest.py tests/test_plans.py
```

The tests run `api/plans.js`'s handler with the database played: refusals
in words asking nothing, the rate limit asked first, the address lower case
and its origin only as a key, the same words for a first entry and a
second, Pro kept as 'plus' and Plus refused, and the page taking no
money, keeping its promises (what stays free, accounts that exist, no
desktop in Free, no Claude builds) and listing no Free limit under
`api/models.js`'s. With no network, the page and the form from the stand-in
(`design_flow` and `a11y_flow` page `plans`, its dialog opened), and:

```sh
node tools/web/plans_flow.mjs --stand-in --out=shots/plans
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/plans_flow.mjs --url=<preview> --out=shots/plans
```

It passes when it ends "plans: all ok": at 390 and 1400 px, light and
dark, Free and Pro and their prices ($80 a year first, $8 a month once
Monthly is pressed), every row side by side, no way to pay shown with
billing off, Coming soon on Pro, AI with no limit on
either plan, 25 models kept on Free, accounts that exist keeping everything, education, what stays free, no
Claude builds and no free desktop, nothing sideways, the footer's link, and
/privacy's line; at 390 px the form opened from Pro with yearly, a bad
address refused on the page and by the API (and a plan off the list, now
Plus, a line past 200); then, live, a Resend test address kept for Pro
yearly (its row, 'plus', read with the secret key), sent again monthly
with a line and
changed (still one row), and taken off (none left), the address forgotten
at the end whatever happened; and /api/plans with nothing of AI in it: plans
off (every release's deployment, and the stand-in), a GET refused 405 as
always; on (a unit's preview in test mode), the offer Free 25 and Pro
unlimited, and a throwaway account's ?op=plan Free with `savedModels`
{limit: 25, kept: 0}, the account deleted at the end. Before the SQL is applied the form says it
is not open yet and the flow fails, saying so. The counts:
`set -a; . ./.env; set +a; python3 tools/plan_interest.py`.

### Plans from Admission (BRICKWORKS_BILLING), built dark

No network: the real client against a stand-in Admission and Supabase
(`tests/fixtures/billing/`), every request recorded.

```sh
python3 tools/minitest.py tests/test_billing.py tests/test_saved_models_plan.py
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/admission_snapshots.sql --dry --try=tools/admission_snapshots_try.sql --table=admission_snapshots
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/account_models_plan.sql --dry --try=tools/account_models_plan_try.sql --table=account_models
```

AI is never limited, on any plan (the owner, 2026-10-29): what Free holds
back is how many models an account keeps with it (Admission's
saved_models, a cap: Free 25, Pro any number); Pro adds commercial_use, a
licence the terms grant, which the app never checks. No plan gates the
desktop app (2026-11-02). test_billing passes when all do: Free keeping 25
models and nothing of AI in its entitlement or the offer, Pro with no limit
and commercial use, no download or start asked of any plan, a comp until its date,
the owner (MASTER_EMAIL) reported and given everything, a cold instance
answering from the database's snapshot while Admission is down (Pro stays
Pro, Free stays at its 25), no snapshot answered `unknown` (refuses
nothing), and with the switch off, or a mode without its own kind of key,
not one request and a GET to /api/plans refused with 405 as before. The
dry run: the table empty, row security with no policy, both functions the
server's alone, a snapshot kept and kept over, a key not the client's
refused, a row 90 days old gone at the next write, anon and signed-in
refused. test_saved_models_plan passes when api/models.js, plans off, never
asks Admission and sends each save to the database exactly as before (30
saves, save_account_model, the same seven arguments in order); Free keeps 25
new models and the 26th is answered 413 {full: "plan", pro: "/plans",
error: "Free keeps 25 models in your account. Delete one, or get Pro for
unlimited."} and not kept; at 25 a save over a model it has and the same
model again are kept; a delete makes room at once; Pro, a comp of Pro and the
owner keep 30; a plan not known keeps 30; a Free snapshot held while
Admission is down still keeps 25; and without account_models_plan.sql a
save is kept and the log says so. The second dry run: two new models under
a limit two above what the account has, an update and the same model again
at the limit kept, a delete then a new one in its place, anon and
signed-in unable to call the function, and a third new model ending the run
with "models: plan" (P0001), rolled back. On a deployment, only with the switch on for it alone
(`--env BRICKWORKS_BILLING=test --env ADMISSION_KEY=<adm_test_ key>`, never
on the project): `curl -s <deployment>/api/plans` is the offer, and
`/api/plans?op=plan` with a test account's session is its plan, Free and
`savedModels` {limit: 25, kept: how many it keeps now}, `standing`
"known", nothing of AI; one POST to `/api/models` with that session kept
(`{name, version: 1}`); 25 new models kept and the 26th answered 413 in the
plan's words, a save over one of the 25 kept, and a delete making room for
the 26th at once (supabase/account_models_plan.sql applied).

### Paying for Pro: Checkout, the portal, the webhook, built dark

No network: the real client against the stand-in Admission and Supabase
(`tests/fixtures/billing/`), every request recorded, and the consent
table's dry run (rolled back):

```sh
python3 tools/minitest.py tests/test_billing_pay.py
PG_MODULE=<pg>/lib/index.js node --env-file=.env tools/apply_sql.mjs supabase/plan_consents.sql --dry --try=tools/plan_consents_try.sql --table=plan_consents
```

The tests pass when all do: Checkout refused (422) without the box, or
with anything but `consent: true`, and nothing kept or asked of Stripe;
monthly at 800 and yearly at 8000, each agreement kept before its
Checkout, the account from the session, back to `/settings` on the host
asked; no Checkout when the agreement cannot be kept (503), when the price
shown is not the price (409) or for Pro given (409); the portal 409 for an
account that never paid, and for one that pays its URL, `flow` passed; a
webhook unsigned, signed with another secret, changed after signing or ten
minutes old refused (400) with the kept answer standing, a signed one
heard and the next answer read afresh (Pro), the same event again
`again`, and 404 with no secret; `fresh=1` asking Admission again; off,
every op the interest form's 422 with nothing asked; live return URLs only
to brickworks.diy; the stand-in answering in-process only for its own key
and `ADMISSION_URL=stand-in`; the SQL only adding, server-only.

In a browser, on this machine, with the stand-in that can be paid
(`plan_consents` held by the relay until its file is applied):

```sh
node tools/web/admission_stand_in.mjs 8891 --hook=http://127.0.0.1:8890/api/plans?op=webhook &
BRICKWORKS_BILLING=test ADMISSION_KEY=adm_test_00000000000000000000000000000000 ADMISSION_URL=http://127.0.0.1:8891 ADMISSION_WEBHOOK_SECRET=adm_whsec_standin0000000000000000000000 node --env-file=.env tools/web/relay_server.mjs 8890 --hold=plan_consents &
node --env-file=.env tools/web/billing_flow.mjs --url=http://127.0.0.1:8890 --stand-in=http://127.0.0.1:8891 --out=shots/billing
```

And on a unit's preview with the stand-in in its functions (`tools/deploy.sh
--unit --billing-stand-in`), or any deployment with plans off:

```sh
BW_BYPASS=$VERCEL_BYPASS node --env-file=.env tools/web/billing_flow.mjs --url=<preview> --out=shots/billing
```

Against Admission's real test mode and Stripe's sandbox (golive,
2026-11-03): `tools/deploy.sh --unit --billing-test` (ADMISSION_TEST_KEY
and ADMISSION_TEST_WEBHOOK_SECRET from .env, for that deployment alone),
then a real browser through the real Checkout with Stripe's test card
4242 4242 4242 4242 (`tools/web/billing_real_test.mjs`, docs/PLANS.md 8.1).
Admission's test webhook never reaches a preview: its bypass is never put
in a URL Admission keeps. What it sends is sent instead, signed by
Admission's own code, with `tools/web/webhook_replay.mjs` run under
Admission's tsx (its header says how): the plan held for 30 s still
stands, another secret's and a ten-minute-old signature refused with
nothing forgotten, the signed one heard and the same again "again", and
the next `?op=plan` the plan Admission now says, both ways (grant_override
then end_override in test mode); it ends "webhook replay: all ok".
Stripe's bot check stops a Checkout a script pays, so a person pays it
(docs/PLANS.md 8.1). Whom the switch comps (every account made before
2026-10-29 but the owner's) is `python3 tools/plan_comps.py`, and with
`--mode=test` or `--mode=live` (the matching ADMISSION_*_KEY sourced) who
has the comp already: "N given, M left".

It passes when it ends "billing: all ok". Plans off: GET /api/plans 405,
op=me with no `billing`, each POST op the interest form's 422, /settings
with no Plan row and no request for plans. Plans on: the API refusals and
the webhook as above; /settings's Plan row Free with Upgrade to Pro (axe:
nothing serious); the step at 1280 light, Yearly first, what Pro adds, the
terms, the box unticked and Continue off, another interval unticking it,
Monthly ticked on to `checkout.stripe.test` (stubbed) for the month; back
with `?billing=cancelled` still Free and said so; at 390 dark
`?upgrade=year` opening on Yearly, nothing sideways, on to Checkout for the
year. With `--stand-in` also: paid, the webhook heard, "Pro, $80.00 USD a
year. Renews", "Included: any number of models kept with your account, and
a licence for commercial use." linked to `/terms#commercial-use`, Manage
billing and Cancel Pro offered, Manage billing to `billing.stripe.test`,
Cancel Pro to it with the portal asked for flow `cancel`
(`/__stand_in/portals`), Checkout again sent to the portal, cancelled, "Pro
until". The throwaway account is closed at
the end. Pictures: settings-plan and consent at 1280 light and 390 dark,
settings-pro and settings-ending. With `--stand-in`, step 7 pays again and
deletes the account from /settings: the delete form at 390 dark and 1280
light says "Your Pro plan ends now, with the account, and you are not
charged again. Any refund is as the terms of sale say." (Free's said
nothing of a plan, in 2), the question before it says so too, the page
after says Pro has ended, the stand-in's `/__stand_in/erased` shows one
erasure with one subscription ended, and the sign-in service has no such
account. Pictures: delete-pro-390-dark, delete-pro-1280-light,
deleted-pro-1280-light.

And against Admission's own test mode, in Stripe's sandbox with no money
(billtest358, 2026-10-29): `tools/deploy.sh --unit --billing-test`, which
gives that deployment alone `ADMISSION_TEST_KEY` and, when set,
`ADMISSION_TEST_WEBHOOK_SECRET` from .env. The steps are by hand, as a
throwaway Resend account, closed at the end. `GET /api/plans` says Pro is
for sale at 800 and 8000 usd, and `?op=plan` says Free (default). POST
`?op=checkout` is 422 without `consent`; with it, `{kind: "checkout"}` and
a `checkout.stripe.com/c/pay/cs_test_…` URL, which a browser shows at
"$8.00 per month" or "$80.00 per year". `plan_consents` keeps a row for
each, read through the pooler (the table refuses REST). Each new Checkout
for an account ends the one before ("You're all done here"), so open the
last one made. Admission never sends test webhooks to a preview, since
that would mean storing the bypass in its URL. So a delivery is replayed
as its sender builds one (apps/admission/src/server/webhooks/deliver.ts):
`{id, type: "customer.updated", createdAt, mode, seq, data: {customerId,
reason, customer}}`, where `customer` is exactly `GET /v1/customers/{id}`
under the test key. It is JSON.stringify'd and signed `t=<unix>,v1=<hex
HMAC-SHA256 of "t.body">` with the .env secret, which the client's own
`verifyWebhook` checks first. Posted after a sandbox payment, while
`?op=plan` still answers Free `cached`: a wrong secret and a `t` 600 s old
each get 400, and the plan stays Free. The good one gets 200 `{heard}`,
the account's `admission_snapshots` value goes to `at: 0`, and
`?op=plan` answers Pro `live`. /settings then says "Pro, $8.00 USD a
month. Renews …". Admission's real delivery to us is proven only on
production, at go-live. `?op=delete` erases the customer at
Admission: `get_customer` in test mode then says `seen: false`, with no
subscriptions.

### A deleted account's plan ended at Admission

No network: `api/account.js`'s deletion against the stand-in Admission and
Supabase (`tests/fixtures/billing/`), every request recorded:

```sh
python3 tools/minitest.py tests/test_account_erase.py
```

It passes when all five do: billing off, the answer exactly
`{deleted, photos: 0, avatars: 0}` and no request to Admission; Free,
erased (its usage gone) before Supabase deletes the account, the answer
unchanged, and the owner's refused before Admission is asked; Pro, the
subscription ended and the customer erased before the account goes, the
answer with `plan: {ended: 1}`, the stand-in's customer with no
subscription after and the kept snapshot emptied; Admission down, 503
"We couldn't cancel your Pro plan, so nothing was deleted…" for one who
pays and "We couldn't close your plan with billing…" for one who does not,
with nothing of either touched (no Connect mark, storage or auth
request), and a key Admission does not know the same; a deletion whose
Supabase step failed after Admission erased the account (502) finishing
when asked again, the second erasure finding nothing and ending nothing.
The browser half is the billing flow's step 7, above. Billing off, the
existing deletion flows (account_page, people) prove nothing changed.

### The documentation (/docs)

The pages are made, not kept: `tools/docs_site.py` turns `docs-site/*.md`
(in `docs-site/_nav.json`'s order) into `docs.html`, `docs/<page>.html` and
`docs/search.json`, and `tools/site.py` runs it at every deploy, as it
writes the changelog. `web/docs.css` lays them out and `web/docs.js` is the
pages list on a phone, Ctrl+K search, On this page and Copy. Each page's
head (`.docs-head`) says its part of the docs as an `.eyebrow` over its
title; the start page's head is lit and holds a search as wide as its
words (`.docs-search-open.big`); under every page, where to ask
(`.docs-help`), then previous and next, each naming its part. A page that
moved (`docs-site/_moved.json`: `ai-builds` and `claude-builds` to
`how-ai-works`, 2026-10-29, when AI stopped being counted) answers 308. Four pages are
made from their sources: the MCP tool reference from `tools/mcp_tools.json`,
the shortcuts from `ControlsHint.for_keyboard()` and the menus' keys, the
menus from `docs-site/generated/menus.json`, and the changelog from
`CHANGELOG.md`. The menus file is written off the real window by
`src/dev/docs_menus.gd` (the command is in its header), and
`tests/test_docs_site.py` fails when `src/ui/shell.gd`'s menus no longer
match it.

**In German, French and Spanish** (sitefixC, sitewalk 12-10 #6): each page
has a copy, `/de/docs` and `/de/docs/<page>` (`<code>/docs.html`,
`<code>/docs/<page>.html` in the build, served by `tools/deploy.sh` and the
stand-in), its frame said from `web/_lang/<code>.json` by
`tools/site_lang.py` `translated_text` (header and footer, the bar, search,
breadcrumb, previous and next, the help line), one line under the
breadcrumb that the pages are in English (`.docs-lang`,
`docs_site.LANGUAGE_LINE`), and the page's own words held out of the frame
while it is said (`docs_site.Holes`) and put back marked `lang="en"`. Every
page and copy names the others (`hreflang`), so `web/theme.js` takes a
visitor whose language is German from `/docs/x` to `/de/docs/x` and the
footer's language choice goes between them; a copy's links (header,
sidebar, pager, article) are the copy's (`site_lang.link`: `/docs` to
`/de/docs`), and `web/docs.js` says its words through `say()` and sends
search results to the copy's pages. `tools/site_lang.py --check` fails on
a word of the frame with no entry (`docs_site.chrome_words`).

```sh
python3 tools/site_lang.py --check && python3 tools/minitest.py tests/test_docs_site.py
node tools/web/site_lang_flow.mjs --pages=docs --langs=de,fr,es   # lands on /de/docs/<page>, the line, search, Gallery back to /de/gallery
```

And every AI app's page, `/docs/connect-<id>` (Claude's at its old address,
`/docs/connect-claude`), is made from one template, `docs-site/_connect.md`,
and its row of `assets/assistants.json`, the table the app's Connect your AI
reads (docs/ANY_ASSISTANT.md U4): `_nav.json` names them all as
`"@assistants"`, under the hub `/docs/connect`, whose cards come from the same
rows, as do the FAQ's (`web/faq.html` between its `<!-- assistants:` marks,
written by `--write`). `--check` fails when any page of the site or the docs,
in any language, gives a way of adding Brickworks that its row does not make
(a command, an install link, or a link to an app's own page for adding a
server; `tools/assistants.py` `ways`), or says Claude's connector needs a
paid plan. `tests/test_assistant_pages.py` holds the pages to their rows and
shows the check's red: Claude Code's row changed, `docs-site/claude-code.md`
fails.

```sh
python3 tools/docs_site.py --check
python3 tools/minitest.py tests/test_docs_site.py tests/test_assistant_pages.py
python3 tools/site.py /tmp/site && node tools/web/docs_flow.mjs --root=/tmp/site --out=shots/docs
BW_BYPASS=$VERCEL_BYPASS node tools/web/docs_flow.mjs --url=<preview> --out=shots/docs
```

`--check` ends "every link resolves" when every feature in features.json
is in a section's `<!-- covers -->` or in `docs-site/internal.txt` with
why a person never meets it, no page names a feature the map lacks, and
every link and picture goes somewhere. A feature added here with no page
fails it, and so the Python suite. The flow ends "every check passed":
every page 200 with its own title and canonical (on a deployment
`/docs/<page>.html` 308 to `/docs/<page>`, `/docs/` to `/docs`, and a page that moved, named in `docs-site/_moved.json`, 308 to its new address), every link
and `#fragment` on them answering, `/docs`, the shortcuts and the tool
reference in light and dark at 390 and 1400 px with nothing sideways and
no error, Ctrl+K finding "fresh eyes" and "Build together" first and Enter
going there, `/` and Escape, the pages list behind Browse the docs at 390
and down the left at 1400 with the page marked, On this page following the
scroll, a deep link landing with its heading in view, and each section that
moved to another page (a `"page#anchor"` in `docs-site/_moved.json`, sent on
by `web/docs.js` from the old page's `data-moved`, since no fragment reaches
the server) landing where it went from its old address. Pictures in
`--out`. The app's way in is Help, Documentation (`src/ui/shell.gd`,
command `docs`), which opens the page of the panel in front: the app's own
panels, then the BwDialogs over it (Settings, Brickify, Share...), the newest
last (`Shell.docs_page`; a dialog stands in the window, not under the app).

#### The docs' pictures

Every picture on a docs page is made, never taken by hand
(docs/DOCS_PLAN.md, "The pictures"). Each page's are written down in
`docs-site/pictures/<page>.json`: an id, the app's (`source: app`, a setup of
menu commands, keys, clicks, a part in hand or the pointer over one, or
models saved at fixed times, since File, Open and Versions say each save's time) or the
site's (`source: site`, a route, what its server answers, its themes), the
crop (a control by its path from Main, `@opened` for the dialog the setup
opened, or a rectangle), numbered marks, its alt and caption, and the
features it shows. `tools/docs_shots.py` makes them: the app's in a locked
snapshot worktree of HEAD (`src/dev/docs_shots_probe.gd`, a window a
picture with its own app data, offline and let in through the sign-in gate
as you@example.com, read until two reads are the same pixels), the site's
on a site built from the tree (`tools/web/docs_shots_flow.mjs`). A picture
whose pixels hash to what `docs-site/img/shots.lock` says is left alone; a
changed one is written as WebP (quality 84) and shown before, after and
what differs in the run's `diff/index.html`. Pages show one as
`![](/docs/img/<id>.webp)` and `docs_site.py --write` copies its words in;
built, it is drawn at its own size, lazy, opening whole on a click, a site
picture in the page's theme only.

```sh
python3 tools/docs_shots.py --check                 # the same as docs_site --check's picture lines
python3 tools/docs_shots.py --affected              # pictures this branch may have changed
python3 tools/docs_shots.py --only=parts-bin-search # one, from a fresh snapshot
python3 tools/docs_shots.py                         # every one; run twice, the second says 0 changed
python3 tools/minitest.py tests/test_docs_shots.py  # missing, hand-changed, stale feature, featureless page: each fails
```

The run ends "docs_shots: N picture(s): a the same, b changed, c new, 0
failed; docs-site/img/ is X KB". Look at `diff/index.html` before
committing `docs-site/img/`. The lead runs it on main after each release;
a unit that changes what a person sees runs `--affected` and `--only`.

#### One source for people and assistants

A page's head names the MCP tools it explains (`tools:`), the app's panels
it is the page of (`panels:`, `ClassName#section`), and says to an
assistant what the feature is (`ai:`) and its rules (`rules:`). Every tool
the app or the relay serves has `docs-site/tools/<name>.md`: an `example:`
call held to its input schema, words for people, and a copy of the tool
list's words. From them: the tool reference (`/docs/mcp-tools`, with each
example and the pages that explain it), `/docs/llms.txt`, Help's page for
each panel (`src/ui/docs_pages.gd`), and the words every session is told
first (`src/ai/connector_guide.gd`, from `docs-site/design-session.md`'s
```` ```said ```` blocks; Assistant.GUIDE_HEAD and METHOD and
ClaudeConnector.CONNECTED_NOTE are its constants).

```sh
python3 tools/docs_site.py --write      # writes nothing on a clean checkout
python3 tools/docs_site.py --check      # the drift checks, in the Python suite too
tools/probe.sh docs_pages_probe         # Help opens the panel's page; the words are the docs'
```

`--check` fails when a tool has no doc, a doc no tool, an example breaks
its schema, a page names a tool or panel there is none of, a page people
read has no `ai:`, or a made file is not what the docs make: change a
tool's description in `tools/mcp_tools.json` by hand and it names that
tool's doc; `--write` copies the new words in for review. The probe ends
"docs pages: all passed": nothing open is `/docs`, Settings open is its
page, Brickify over Settings is Brickify's, every panel named is a class,
and the head, the method and the connector's note are ConnectorGuide's.

### Open in Brickworks for a stranger, and a copy's first acts

`ui:open in brickworks for a stranger` (`src/net/asked_copy.gd`,
`Main._open_asked`, `Main._maybe_copy`, `SignInGate.asked`,
`Account._look_elsewhere`, the `?copy=` prefetch in `src/boot/shell.html`)
and `ui:a copy's first acts` (`src/ui/first_acts.gd`; firstminute,
2026-11-23). A model page's Open in Brickworks (`/app?copy=<id>`) opens that
model at start in place of the example car or the model saved last, whoever
is signed in; signed out, behind the sign-in screen titled "Sign in to make
it yours" with "“<name>” opens as your own copy…". From the site, a
signed-out press on any `/app?copy=` link (the page's Open in the studio, a
card's Remix) asks on the page first (`web/follow.js`, the header script:
`askToSignIn` "Sign in to open your own copy in the studio…", `later`), and
goes on to the studio only once signed in; closed, it stays on the page
(sitewalk3, 2026-11-26: the studio took 23-31 s to load only to show that
screen). Once signed in it is
saved into their models under the name its page gives it, not the
file's first line (`ModelStore.unused_name`), credited (`remixed_from`,
`credit`), framed, and the address loses `copy=` once the sign-in screen
has gone, so a reload behind the age question opens the copy made and
still offers the acts (`Main._offer_first_acts`). The link is kept only in the browser: the address (through
`/profile?then=/app?copy=…&with=orangecheck`, which `web/profile.js` follows
only to `/app…`), sessionStorage `brickworks.asked` (this tab opened it,
not made theirs yet: a reload mid sign-in brings it back as the working
model) and localStorage `brickworks.copied` (`{person: {id: [name, unix]}}`
for 30 minutes: the same link in this tab or a second one opens that copy).
A signed-out tab takes up a session another tab of the site kept
(`Account._look_elsewhere`, every 1.5 s while signed out). The acts
(controls `first_recolour`, `first_add`, `first_build`, `first_close`;
`brickworksShare.acts` `{shown, in_sight, where, acts, words}`,
`brickworksShare.copied` `{from, made, asked_open}`) are at a desk a bar of
the studio's frame at the head of the model's column (`FirstActs.as_bar`,
under a sub-assembly's path, in the FrameNotices role: words, the three acts
with their tools' pictures, × at the end; the copy framed again clear of it),
and on a phone or a tablet a line of the notices' strip (Notice role): under
the frame the strip stays down and its lines are the bell's, so before
firstacts (12-10) a stranger at a desk saw none of it. Offered once a person
on a device (ShellPrefs `first_acts`), and put away by any edit
(`Main._on_model_edited`), Escape, × or another model opened; the first
visit's Show the assistant waits for another visit while `_copying`.
A copy of **this week's quick build's template** (Welcome back's Start, the
guide's end card's This week, the site's Start; villagefixA, uxaudit13 #7) gets
the week's own bar instead, every time (`FirstActs.offer_week`, from
`Main._week_of`: `ModelStore.prompt_now`, else `week_now`'s Start): "This week's
quick build, <title> · publish by <day>: “<brief>”" (one line at a desk, its
whole in the tooltip) with **Enter it** the one primary (`first_enter`; Share
steps down), which opens Share with the copy listed in the gallery and the
quick build's box ticked (`SharePanel.list_for_entry`), so Publish enters it.
It stays through edits; Send it back never replaces it. The copy is named for
the week in the person's language ("<title>, my entry"). `brickworksShare.acts`
says `week` (its title). It is the week's one line: while it shows, the
strip's quick-build line (`Main._prompt_notice`) is not told and the
challenge's line waits (`ChallengeLine.week_bar`); on a phone or a tablet its
words show too, the brief cut as the line's was (`SharedModels.brief_cut`,
BRIEF_ON_A_PHONE): before polish2 a phone had Enter it and × alone over the
line's brief, a strip down to the model's top. `brickworksShare.prompt_line`
is the bar's words while it shows. Check: `PROBE_SIZE=1280x800 tools/probe.sh
studio_start_probe -- --village` (w); `tools/probe.sh prompt_probe` (390 x
844: the week said once, by the bar, the strip clear of the model, × takes it
away).

- `firstacts probe` (`PROBE_SIZE=1440x900 tools/probe.sh firstacts_probe
  --pictures=DIR`, windowed; `PROBE_SIZE=390x844 ... --phone`): a stranger's
  copy at 1280 × 800 and 1440 × 900, dark and light: the acts and × in sight,
  a bar of the frame (not a strip's line, not a bell line too), under the tool
  bar and above the model's room, one row, its words 4.5:1 on the theme's
  ground, never over the model (the house's corners projected), the same bar at
  both sizes; then ×, a click on Recolour a part (Paint taken) and Escape each
  put it away and the room is the column's again. `--phone`: a line of the
  strip, in sight, one row, inside the screen, the theme's ground. `--before`
  records an older build's pictures and exits 0. Pictures
  `<W>x<H>_<theme>.png`.

- `firstminute probe` (`tools/probe.sh firstminute_probe`, windowed): the
  house from a stand-in gallery behind the sign-in screen, its copy once
  signed in, fetched once, each act and what it does, put away by a part
  put down and by Escape, never offered twice, no second copy, the acts
  offered after a reload behind the age question, a reload mid sign-in
  told apart from work of the person's own. Pictures in
  `shots/firstminute/`.
- `firstminute browser flow` (`tools/web/firstminute_flow.mjs`): a stranger
  at 1280 × 800 and 390 × 844 by finger, from a gallery model's page to a
  saved change, each way in (`code`, `returning`, `reload`, `profile`,
  `tab2`) with a throwaway address (codes minted with the admin API,
  `/api/otp` answered in the browser), timed against 180 s, the change
  made on parts the app says are drawn (`brickworksLayout.targets`); way
  `site` (first) presses the page's Open in the studio signed out and wants
  the site's own sign-in on the page within 2 s, then the studio with the
  copy, no sign-in screen there; the asked-for
  model after sign-in, the example car counted at every look, copies
  counted by the files the studio writes (`brickworksWrote`, kept in
  localStorage `fm.writes`). `--before` on an older build records what it
  shows. Pictures `<size>-<way>-<n>-<what>.png` and `results.json`.
  Since firstacts (12-10) the acts must also be in sight (`in_sight`, `where`
  "bar" at 1280, "strip" at 390), and at 1280 the change is made by pressing
  the drawn Recolour a part and painting a part with it.
- `guestkeep browser flow` (`tools/web/guestkeep_flow.mjs`, on a preview;
  `[guestkeep]` in preview_checks): the trystudio promise that nothing is
  lost at sign-in. A throwaway account made first (its rows read: 0); browser
  G signed out opens `/app?copy=<id>`, the copy saved in its storage and in
  File › Open, nothing sent; Account, the address, Email me a code (`/api/otp`
  answered in the page, the code minted), the code typed in the same tab; then
  `brickworksState.cloud` `kept` naming the copy, the account's rows exactly
  the copy (and `count(*)` in a read-only transaction with `PG_MODULE`), GET
  `/api/models` listing it, File › Open listing it (the file, the row and the
  cloud's names are the copy's saved name, ModelStore._safe_name's: "X, my
  version" is the file "X my version"; File › Open shows the person's own);
  browser H, nothing stored,
  signed in as the account, gets the copy and lists it in File › Open. The
  account deleted after (`--keep` keeps it). `results.json` and three pictures.
- `unlisted links with no account` (`api/_unlisted.js`, `api/share.js`
  `?op=unlisted`, `?op=adopt`, `takeUnlistedDown`; `supabase/unlisted_links.sql`;
  uxfixW, uxaudit10's eleventh line): signed out, Share it (the end card, the top
  bar's Share, the panel's own) publishes the model by link only from this
  browser, at once: never listed, credited to nobody, owned by the one account
  kept for these links (`UNLISTED_OWNER_EMAIL`, default
  unlisted-links@brickworks.diy, made by the admin API at the first such share),
  its page `noindex` (meta and `X-Robots-Tag`; every unlisted page now). An
  unlisted page's crumbs name no gallery: "Shared by link, not in the gallery"
  (`.crumbs span[data-unlisted]`), and no BreadcrumbList (siteB, uxaudit14 #5;
  `tests/test_seo.py` `..._names_no_gallery_on_its_page`, recipient_flow's 3.). The
  browser keeps a claim key (localStorage `brickworks.claim`); the server keeps
  its SHA-256 on the link, and a keyed hash of it and of the address for a day
  to count: 5 an hour and 20 a day a browser, 20 and 60 an address, refused 429
  in words. The name passes `namesTrouble` and is never a web address. A sign-in
  in that browser adopts the links (CloudModels `_adopt_links`, the bar says so,
  `brickworksState.cloud.adopted`); the console's Gallery › Links lists them newest
  first with Take down (`/api/admin?op=unlisted`, `op=unlisted_down`, audited),
  and the page then answers 410 "This model is no longer shared". Until the SQL
  is applied the op answers 503 and the panel offers Sign in to publish again.
  The links' account is nobody (`tests/test_unlisted_account.py`, and
  share_flow's n-checks live): made confirmed with `app_metadata.unlisted_links`
  true and no mail; `api/otp.js` makes no code for its address and every sender
  of an account's mail drops it (`mailable`); it has no people row and its age is
  never answered (its profiles row is the sign-up trigger's);
  `api/_console.js allUsers` (People, Find, the overview, Analytics' accounts),
  `api/admin.js report` and a person's panel leave it out. Adoption is one
  statement, `unlisted_adopt` (held in the relay as `held_tables.mjs` answers it).
  In SQL it is `auth.users.raw_app_meta_data->>'unlisted_links' = 'true'`.
  Prove it with `tools/web/unlisted_run.sh PORT OUT share first_build tabsfloor`
  (under `heavy`, `.env` sourced, a local export in build/web): a relay holding
  the two tables with throwaway links' and console accounts, then
  `share_flow --signed-out` (a–f in its header), `first_build_flow --to-end`
  (Save on the card, then Share it gives a link within 10 s) and
  `tabsfloor_flow`. The SQL's dry run: `tools/apply_sql.mjs
  supabase/unlisted_links.sql --dry --try=tools/unlisted_links_try.sql
  --table=unlisted_links`.
- `email about a link` (`api/_link_watch.js`, `api/share.js` `?op=watch`,
  `?op=watch_off`, the hourly knock `api/people.js ?op=digest`;
  `supabase/link_watch.sql`; growthA, uxaudit14's first fault): under every link
  the studio makes, "Email me when someone opens it or makes their own version".
  POST `?op=watch {id, on, claim?}` signed in (a link still the links' account's
  with this browser's claim is adopted first, as `?op=adopt`); GET `?op=watch&id=X`
  says `{ready, watching, email}`; 403 for a link not the caller's, 503 before the
  SQL. The page's counted view (`?op=seen`) and a new remix's publish call
  `linkNews` after the answer: the first since the last mail sends at once, at most
  one a link a day (one filtered PATCH claims it), the rest wait and the knock sends
  one summary a day later. Never for the sharer's own look (a keyed hash of the
  asking browser, `asker`) or own remix. Who can receive it: only
  `link_watch.account`, while it owns the model and the watch is on; never the links'
  account; @resend.dev through Resend's test inbox; @oc.brickworks.diy recorded dry;
  `LINK_MAIL=off` sends nothing. Each mail is a `link_mail` row; a failed one says
  why (`whyFailed`: Resend's status, name and message, or "unreached: fetch failed
  (<cause code> …)", or "unanswered" after 10 s) in `link_mail.why`
  (supabase/link_mail_why.sql) and the function log, and gives back its claim
  (`giveBack`, polishC): the counts at once, the day while fewer than `TRIES` (3)
  sends have failed since the last mail, so the next open or the hourly knock sends
  it again, then the day's summary; a sent mail is never sent again
  (`tests/fixtures/link_watch/failed.mjs`: node's own fetch failure, a 429, a 422). The mail has
  List-Unsubscribe and List-Unsubscribe-Post (one click, POST) and an Unsubscribe
  link (GET `?op=watch_off&id&a&t`, an HMAC of id and account): a page "You will get
  no more email about …"; HEAD or a cut token turns nothing off. Prove it with
  `python3 tools/minitest.py tests/test_link_watch.py` (the rule, who, the
  unsubscribe, over `held_tables.mjs`), the SQL's dry run (`tools/apply_sql.mjs
  supabase/link_watch.sql --dry --try=tools/link_watch_try.sql --table=link_watch`),
  and end to end on a relay `--live-db --hold=unlisted_links,unlisted_shares,link_watch,link_mail`:
  make a link signed out, ask with a throwaway @resend.dev address, type its minted
  code, the link adopted (`/__held/unlisted_links` claimed_by), a second browser
  opens the link, `/__held/link_mail` holds the one mail.
- `tabs floor browser flow` (`tools/web/tabsfloor_flow.mjs`, local only):
  two document tabs, a reload, and each model on its own floor
  (`brickworksState.floor_laid`, `scenery` plates under a BASEPLATE floor):
  a tab brought back is read when first shown (`Main._load_journal`), and its
  floor is laid there now (uxaudit10 #3: the house stood on a grey void).
- `personfirst browser flow` (`tools/web/personfirst_flow.mjs`, preview check
  `personfirst`, personfixC 12-12): what a person's browser shows first,
  launched as a person's (navigator.webdriver false, counting left as a
  person's) on this checkout's web/ and api/ over the design stand-in, so
  nothing reaches a database. On London's (Berlin's for /de) clock: the
  counting question at the page's top in its held room (no layout shift,
  nothing of the page under it, no control in its box, first by Tab, its
  answers alike); × takes it and its room away, the next page and another
  tab of the visit are not asked, a later visit (the × aged 31 minutes, a
  new tab) asks once more on a model's page, a second × is the last; Yes is
  kept and the strip goes. On New York's clock no strip and no room. A
  model's rendered picture drawn as the page comes (the stand-in serves the
  model's own picture for its `.cutout.webp`) and still there 10 s on, no
  `.view3d` by itself, View in 3D on it, and pressed the 3D ready; a model
  with no picture (DesignBrg1) says No picture in its frame, View in 3D on it. The home's loop and poster in the side's light
  or dark take. Run: `heavy node tools/web/personfirst_flow.mjs --out=DIR
  [--sides=s1440dark,s1440light,s390light,s390dark,de1024light,ny1280light]`.
- `recipient browser flow` (`tools/web/recipient_flow.mjs`, local only, loop2):
  the person a shared link reaches. A model's page leads with **Make your own
  version** (its one yellow, `/app?copy=<id>`, `data-open-copy`), Build it and
  Step by step quieter; its rendered picture stays until View in 3D, a press
  or a drag (step 2 reads it 10 s on, no 3D opened by itself: uxaudit12 #8). In the
  studio the link's copy is kept at each pause after a change
  (`KeepByName.adopt`, `Main._copy_is_theirs`) and the counter is told each
  step by name, `studio.copy_opened`, `studio.copy_changed`,
  `studio.copy_kept`, `studio.copy_shared` (`Account.tell_act` pushes to
  `window.brickworksActs`, kept until web/tally.js loads; STUDIO_ACTS, once a
  visit each), with `model.make_own` on the page (PAGE_ACTS; pressed before
  the page's counter loads, carried in sessionStorage to the studio's and
  counted as the site's); all in `api/_loop.js`. Prove it with
  `heavy bash tools/web/recipient_run.sh PORT OUT` (`.env` sourced, an export
  in build/web or `RELAY_TREE=<checkout>`): a relay with a throwaway links'
  account, a stranger's link by one press of Share signed out, then desk
  (Chromium 1440) and phone (WebKit 390) as a person's browser (webdriver
  false): unfurl, page, offers, copy, change, keep, own link, the beacons
  answered in the browser and read by name. `--before` records an older build.

### The site for everyone: axe, names and the keyboard

No network and no account: this checkout's pages, the stand-in's API.

```sh
heavy node tools/web/a11y_flow.mjs --out=shots/a11y
heavy node tools/web/keyboard_flow.mjs --out=shots/keyboard
BW_BYPASS=$VERCEL_BYPASS node tools/web/a11y_flow.mjs --url=<preview>       # a deployment's pages, the API stood in
BW_BYPASS=$VERCEL_BYPASS node tools/web/keyboard_flow.mjs --url=<preview>
```

`a11y_flow` passes when it ends "356 pages and dialogs, ... 0 failed"
(2026-10-23, about 10 minutes): axe-core 4.12.1 (`tools/web/axe-core`,
WCAG 2.2 A and AA and best practices) finds nothing serious or critical on
any page or state at 390 and 1280, light and dark, signed out and in, and
lists each moderate one once after (one: the embed has no h1); every
control in Chromium's accessibility tree has a name that says something;
and the key pages' controls are there by name (a card's "Like <model>",
"Reply to <who>", Mark all read, Edit profile, the theme's three). Before
the fixes it named 246 serious findings on 58 states.

`keyboard_flow` passes when it ends "79 checks passed, 0 failed" (2026-10-23,
light and dark, about 4 minutes): with Tab, Enter and Escape (Space for a checkbox)
the skip link first, the first card's name in 20 presses and Enter opening
it; Like pressed with its count in its name and the focus kept, Enter
again taking it back; Save's lists with the focus in them, a list ticked,
Escape back on Save; Share's sheet opened on its link, Copy link and Copy
code each said in the sheet's status line with the focus kept, Escape
back on Share; a comment and a reply sent,
Escape taking a reply's box away back on "Reply to ..."; Report it's dialog
named, 15 Tabs inside it, Escape back on More; Follow; the account menu,
Escape, Notifications, Mark all read said with the focus on the title;
Edit profile's dialog keeping 40 Tabs and saving back on Edit profile;
Settings' theme and a checkbox said; Sign in's dialog named, the code
sent, Escape back on Sign in; Open Brickworks on the desktop app's page
opening the app (the download started, until 2026-11-07); and every one of
the 354 stops showing its focus ring, on the screen and clear of the
sticky header, with nothing moving (reduced motion asked).

### The studio's first screen (/app, signed in)

`src/ui/studio_start.gd`, made by `Main._maybe_start`: for somebody signed in
who opened the studio itself, over a bare baseplate (never the example car;
the model saved last opens under it once the account answers), Continue,
this week's quick build, what came back on their models
(`GET /api/people?op=studio_start`, nothing marked read) and the gallery.
What came back leads with **their house in the village** when they have one
(studio_start's `village` `{plot, model, picture, founder, neighbours, page}`,
`api/_notifications.js houseOf`; `StudioStart._village_row`, control
`start_village`, page state `studio_start.village`; villagefixA, uxaudit13 #4):
"Your house is no. N in the village", the founding mark, the builders who moved
in since and See the street, pressed the village's page at their house. Check:
`PROBE_SIZE=1280x800 tools/probe.sh studio_start_probe -- --village` (v). A
check about something else asks for the quiet start by name (`?check=quiet`,
`Main.quiet_check`; tools/web/browser.mjs `launch({ quiet: true })`) and
starts on the example car; every other browser, a check's too, gets this one.
**Signed in is always Welcome back** (uxfixN, 12-10, uxaudit7 #8): with
nothing saved on the device and nothing kept with the account, a signed-in
builder still gets it (`Main._welcome_back`), never the first visit's card
(FirstWelcome, for nobody signed in only): titled by their name ("Welcome
back, Ann", `StudioStart.show_person` from `AccountPanel.person`), New model
and Open… at its head (`start_new`, `start_open` -> File, Open), Continue's
"Nothing saved yet…" line, and **Shared by you**: the account's links
(`GET /api/share?op=mine`, `StudioStart._ask_mine`, tiles `start_shared_N`),
each with its share's picture as the gallery shows it (`/m/<id>.webp`, else
the row's `image`, its page's `.png`; `StudioStart._shared_picture`) and,
with none to be had or `has_image` false, the quiet brick mark on the card's
ground (`_mark_into`, meta `mark`), never an empty box; each opened as their own at its link (`Main._start_copy(id, true)`: its
`share_id` kept, no remix credit, so Publish updates it).
**New in the gallery** (`StudioStart._find("")`, tiles `start_found_N`, page state
`studio_start.found`) takes one model a maker, each maker's newest, then fills from the rest
(`StudioStart.one_a_maker`, `maker_of`: the card's `by.handle`, else its `author`; uxaudit14 #4,
five of five tiles had been one maker's); a search keeps its found order. Each tile asks the picture
its card says it has (`StudioStart.card_picture`: `thumb`/`has_thumb`, else `image`/`has_image`, else
the brick mark), never a guessed `/m/<id>.webp`: a model shared from the site has none, and every
stranger's studio asked Benny's S2rNeEU8c4.webp, a 404 that failed rel-m540's deploy check
(`tools/web/check.mjs`). The Library's gallery cards and Shared by you take it the same way. Check:
studio_start_probe's (a) "no maker has two" (four by one maker first in its list), "with fewer
makers it fills" and "asks each card's own picture".
**No picture on the start is guessed from a link** (picguess, 12-30): a signed-out link row
(`start_link_N`) asks the one its count says (`linksCounted`'s `has_thumb`, `has_image`, through
`card_picture`), else wears the brick mark asking nothing; the house in the village asks its answer's
`village.picture` (`houseOf`, pictureOf's .webp, else .png, else null and the roof's mark); Continue's
tiles and File › Open's cards (`StudioStart.picture_into`) draw the saved file, asking nothing.
Make your own version's wait (`src/boot/shell.html`, `?copy=`) and a session's `gallery open=` ask
the one the link's answer (`?id=`'s `has_thumb`, `has_image`) says it has, else none.
Check: `tools/probe.sh picguess_probe` (headless: 0 picture 404s, every row and tile showing one;
11 404s on the code before), `tests/test_start_pictures.py` (the answer's fields) and
`tests/test_copy_wait_picture.py` (the wait's own code in node).
`welcomeback_probe -- --signed-in` (windowed; `--signed-in` makes the window
read the session kept, a file of the probe's own, as a person's does; the
face kept for it, FakeShared's `mine`; PROBE_SIZE 1440x900, 390x844
`--light`) checks it. In a window, with a stand-in server:

```sh
tools/probe.sh studio_start_probe -- --pictures=shots/studio_start
PROBE_SIZE=390x844 tools/probe.sh studio_start_probe -- --pictures=shots/studio_start
```

Signed out (loopfixC, uxaudit11 #2) it is asked too, with no session and
`&links=` this browser's links (`AskedCopy.links_made`, `links_copied`):
the week's quick build and, under What came back, a row a link
(`start_link_N`) with its views and remixes, a link taken down left out, one
quiet line (`StudioStart.OUT_NONE`) for none; `asked` is "out", never "away"
unless the server truly did not answer. Every saved model is named as its
file's title says it (`ModelStore._own_name`: "My first house, my version",
not its file's "My first house my version"). Headless, with a stand-in:

```sh
tools/probe.sh start_out_probe
```

It passes with 27 ok, 0 FAIL. In a browser, `recipient_flow --back`'s step 9
reads the same on a returning guest's real start (and that no storage
paragraph covers the model there).

Coming back to your own models (personfixA, uxaudit12 #1, #2, #7): a model
open in a tab is switched to, never opened twice, by its file
(`Main._view_holding`: bound to it, an open of it under way, or a tab brought
back from tabs.json not shown yet), whatever its title; Continue, File › Open
(`ModelBar.shown_if_open`), Open recent, a link's own version
(`Main._open_made`) and a comment that came back all ask first. Continue on
another model while the one the app brought (`_open_theirs`) is as it came
opens in its place. A Continue tile of a model left with work its file lacks
says "12 parts · not saved" and is drawn from that work (`StudioStart.left_as`,
`Main._work_left`; the page's `studio_start.left`). The stop screen's Start
without reopening keeps the stopped session as the tab's next (shell.html
`safeStart` `?new&left=`, `brickworks.resume`) and says so in the bell
(`Main._tell_left_behind`). Headless:

```sh
tools/probe.sh continue_once_probe
```

A model restored as it was opened from its file (the autosave's record and
journal say `as_opened`, `ModelStore._opened_again_if`) has no unsaved dot,
whatever the app's own save would write of that file; one changed keeps it
(case (f), two more runs of the probe on its data folder).

It passes with 26 ok, 0 FAIL. In a browser as a person, `personstart_flow`
part 2 presses Continue (one tab) and part 3 opens /app after the safe start
(the stopped session and its tabs back).

It passes when it ends "the studio's first screen: every check passed": the
four saved models newest first, the week's build, three came back (one on a
part) and six from the gallery; every Continue tile showing its model (the
three with no stored picture drawn from their files, `StudioStart._drawing_of`,
kept in `user://thumbnails/` by the file's MD5) and no letter; each came-back
row led by whoever it was (their picture, or their initial on their colour,
`StudioStart.tone_of` = `web/card.js avatarTone`); × at the card's top right
and New model a button's height, the title under them on a phone; the pin pressed selects its part within a
second; a pin written meanwhile shows within a minute unasked
(`Main.PINS_EVERY`); Escape; a gallery model opened as a copy; and (f) a model
whose parts are still coming over the wire (`SlowLibrary`, as the web build
before it has fetched them): its tile shows nothing until they come, never
the model with holes in it, then the whole model (`page_state` `whole`,
`held`), with Continue rebuilt meanwhile and no "Lambda capture ... was freed"
(startcut; before it the tile drew what had come, redrew twice 6 s apart and
a timer lambda held the tile). Then in a
browser, with two throwaway accounts, on a local relay over an export or a
preview:

```sh
set -a; . ./.env; set +a
node tools/web/relay_server.mjs 11750 --static=build/web --hold=pins &
node tools/web/studiostart_flow.mjs --url=http://127.0.0.1:11750 --out=shots/studiostart
```

It passes with "the studio's first screen: every check passed": pictures at
1280 x 800 and 390 x 844, dark and light (its "before" pictures of the quiet
start, which no person meets, went with personflows). Each browser is
first a new device (its models listed from the account, the time printed, no
bar), then the same browser reloaded as a person comes back: three real
things within the studio's open time + 1 s, and no example car on either
visit (`studio_start.car` in `window.brickworksState`); the pin
lit within 1 s of the press; a pin written while the studio is open shown
within 60 s; a gallery model on the baseplate as a copy. Without the change
`/app?start` opens on the example car and it fails at step 2.

The pin's line says the model the browser came back to ("over “Start
House”"): over the pinned model itself the press only lights its part (tens
of ms); over another it opens the pinned one first, and the line says where
the time went (`studio_start.pin_phases`: laid at, pins at, lit). The first
screen asks for the pins of each model a row is on a part of as it lists the
rows (`StudioStart.came_listed`, `Main._ask_pins_ahead`), so the part lights
as the model is laid, never a round trip of `op=comments` after it (pinopen:
over another model it was 1.1-1.8 s in every build, of it 0.9-1.1 s that
ask). Headless, with no network:

```sh
tools/probe.sh pinopen_probe
```

It passes when it ends "a pin pressed on the first screen: every check
passed": the row's pins asked for as it is listed, once a model; over the
other model the part lit before the open's own ask was answered and nothing
asked by the light, then that ask's pins shown, one written since too; over
the pinned model lit with nothing asked; not listed, asked at the press,
before the model was laid; an ask ahead that fails lit all the same. Two
builds side by side on two relays (`bench/results/pinopen-2026-12-06/pin_pair.mjs`,
under `tools/release/live_db.sh`) give the pair's per-pair ratio.

A person's start (nullfn, 2026-12-12). `Main._start_wanted` and
`_start_needs_code` read `navigator.webdriver`: a driven browser at /app
opened on the example car and waited for the late code; a person's opens
Welcome back and does not. This one, in preview_checks.sh's
`STANDARD_CHECKS` (train.sh adds it to every release), starts the second:

**Checks see a person's app (personmode, 12-12).** Nothing in the app or its
pages reads `navigator.webdriver` but the counting (web/counting.js,
web/tally.js, web/theme.js and src/boot/shell.html's cheap no, and the crash
report's): `Main.keep_wanted`, `_start_wanted`, `_start_needs_code`,
`ThemeChoice.system_dark` and web/model-page.js `turnsOnItsOwn` behave the
same for everyone. A check about something other than the start asks for the
quiet one by name: `/app?check=quiet` (the argument `--check=quiet`,
`Main.quiet_check`), or tools/web/browser.mjs `launch({ quiet: true })`, whose
contexts set `window.brickworksCheck = "quiet"` before the page runs and the
studio's page turns into the same argument unless the address asks `?start`
or names `check`. The quiet start: the example car, no first screen, the
late code waited for, nothing kept by a name, dark under System, and a model
page's 3D left to the flow. `launch()` makes every browser a person's:
Chromium with `--disable-blink-features=AutomationControlled` (WebKit: the
getter replaced), and each context's counting told No
(`brickworks.counting`, unless the check asked to be counted); `{ counted:
true }` leaves counting as a person's (recipient_flow), `{ driven: true }`
keeps Playwright's own (insights_flow proves a driven browser is not
counted). A counted check's beacons say `check` (`counting.js checking`), a
crash report it asked for is `test`. Flows that open `/app` plainly for
something else pass `quiet: true`, and so do the flows that press a model
page's 3D or judge its picture and what it fetched before a press
(model_page, arview, versions, embed, set3d, build, hero, …): 139 of them.
Only recipient_flow is about the page turning on its own. studiostart, personstart,
first_build, recipient, phone's Welcome back step, the deploy's tools/web/check.mjs
and the loading page's pictures (bootlook_flow, boot_shot) start as a person,
and so does a flow that opens the studio only for something (`?model=`,
`?view=`, `?new`, `?library=`: no first screen there), which now sees the
person's keep by a name and the computer's light or dark. load_check (its
own Chromium) asks for the quiet start except `--stranger`.

```sh
set -a; . ./.env; set +a
BW_BYPASS=$VERCEL_BYPASS node tools/web/personstart_flow.mjs --url=<preview> --out=shots/personstart
```

The person's start itself (Chromium's AutomationControlled off, the page's
counting told No, as every flow's browser now):

```sh
set -a; . ./.env; set +a
BW_BYPASS=$VERCEL_BYPASS node tools/web/personstart_flow.mjs --url=<preview> --out=shots/personstart
```

It passes with "personstart: 0 FAIL": signed out, two visits, and a
returning beta tester with three kept models, two visits, each up with no
page error and no boot mark "code", Welcome back with Continue; the late
code written on its own. Its part 3 tells the page a trap (a
`WebAssembly.RuntimeError`): the loading screen comes back, "Brickworks
stopped", with Reload and Start without reopening your last model; the
report it sends (answered by the flow, never stored) holds the error, the
engine's lines, the build, the browser, its GPU and how far the start came,
and no address or token; Start without reopening opens a new tab's session
(`?new`) on an empty baseplate. After a ship, `personstart_live` runs its
signed-out part on brickworks.diy (`--parts=1`, no account made there).

**A trap in the start itself, and the report on the screen (trapgap,
12-23).** The owner's Brave start trapped in the engine's main(), inside
startGame's promise: its rejection is no window error, and the loader only
wrote "RuntimeError: null function". Now startEngine's catch sends a wasm
trap (a `WebAssembly.RuntimeError`, or WASM_TRAP's words) to the same stop
screen; any other start failure keeps its own words. Under the buttons the
screen says whether the report went and shows **Details**, open: the whole
report (error, frames, the engine's last 20 lines, build, engine, stage,
page, window, browser, GPU), selectable, with Copy details. Where counting
is told no (DNT, GPC: Brave's default, a No kept) nothing is sent by
itself: **Send this report** sends the same report on the person's press.
The page's check hook `window.brickworksTrapTest` (`start`, `up`, `plain`),
set by a flow's init script and never by an address, throws a real wasm
"null function" trap where the engine's would be (a report it sends is
`test`). The flow runs on a local export, its reports answered in the
browser:

```sh
tools/web/serve.py build/web 17831 --parts assets/generated/parts --delay 0 &
node tools/web/starttrap_flow.mjs --url=http://127.0.0.1:17831 --out=shots/starttrap
```

It passes with "starttrap: 0 FAIL": a start trap under GPC in English at
1280 (nothing sent, Send this report, Details with a `wasm-function[N]`
frame, Copy details on the clipboard; pressed, one plain report equal to
`window.brickworksCrash`), the same in German at 390, a start trap sent once
by itself where counting is allowed, a trap after the start, and (case 6) a
start failing with no trap and no file that keeps its words with no stop
screen.

**A file of the start that does not come (loadsilent, 12-23).** trapgap's
case 5, the wasm refused, sat at "Fetching parts…" for 174 s with no other
word: Godot's loader waits on the wasm's fetch, its module and its file
system with a `then` and no rejection, its instantiateWasm drops a failed
compile, and its counting stream never closes or errors on a body cut
short, so the start's promise never settled. `tools/web/engine_js_fix.py`
`settle` mends all five places in both engines (tests/test_engine_js_fix.py
runs the loader before and after in node). The page's `startEngine` says
which file failed (`startFile`): the engine (its script or wasm), the
studio's own files (the pack), or the parts catalogue (index.data.pck,
after its 2, 4, 6 s tries), why (404, another status, the connection), and
Reload (`#load_reload`), never the stop screen and no report; a 404 from a
build gone from the site says it was updated. Where counting is allowed,
`web/tally.js` counts the stage `studio_failed_<engine|files|data|gone>_<threads|nothreads>`
(failed, with when); `window.brickworksLoadFailed`. Nothing of what the
start waits for coming for 15 s (the median start is 14.3 s: loadfail q6),
time the page's thread was held not counted, says "This is taking longer
than it should" (`#slow_line`) with Reload (`#slow_reload`) and keeps
waiting; `window.brickworksStall`. Cases 5 and 7-11 of the same flow, on a
build placed as deployed so the page has the engine without threads to
choose; the flow's own proxy (the next port) cuts a file short, holds one,
or takes the page's isolation off:

```sh
mkdir -p STATIC/b/SHA && cp -al build/web/. STATIC/b/SHA/
python3 tools/web/place_build.py STATIC SHA build/web-nothreads
tools/web/serve.py STATIC 17851 --parts assets/generated/parts --delay 0 --site web --app /b/SHA/index.html &
node tools/web/starttrap_flow.mjs --url=http://127.0.0.1:17851 --page=/app --out=shots/loadsilent --cases=5,6,7,8,9,10,11
```

It passes with "starttrap: 0 FAIL": 5 the wasm refused (its words in
seconds, no stop screen, nothing sent); 7 a wasm 404, threads, English,
counted as `studio_failed_engine_threads`; 8 a wasm network error, no
threads, German at 390 under GPC (nothing fetched or sent); 9 the pack cut
short each of the loader's four tries; 10 the wasm held a quarter in for
25 s: the slow line after 15 s, gone when bytes come, the start going on;
11 the catalogue's 404, no threads, Spanish.

The crash report itself (`POST /api/plans?op=crash`, `api/_crash.js`,
`supabase/app_crashes.sql`: 3 an hour from one place, 300 a day, a check's
apart, plain of addresses, tokens and quoted names on the page and again on
the server) and the owner's list (`GET /api/admin?op=crashes`, /admin's
Feedback, Crashes) run against the SQL in a Postgres of their own:

```sh
python3 tools/minitest.py tests/test_app_crashes.py
```

A crash's stack names wasm frames by number only (the template has no name
section); `tools/web/wasm_frames.py` reads the template's own wasm and
godot.js: an import by its JavaScript name, the engine's own by `$D` with
its size, whether the frame's offset falls in it and the imports it calls,
and its name when a symbol map is given (`--symbols`):

```sh
python3 tools/web/wasm_frames.py stack.txt   # or --crash row.json, or - for stdin
```

**A studio lost without a word (lostpage, 12-24).** iOS ends a page that
holds too much and loads it again, with no trap, report or event. Where the
page may count, src/boot/shell.html `liveWatch` keeps one record in
localStorage (`brickworks.live.<id>`, a Web Lock `brickworks-live-<id>` held
for the page's life) from the start: a heartbeat every 5 s with the page's
visibility, the Wasm memory's MB, the start's last mark and whether it came
up; a clean end (pagehide, a reload the page asked for, `fail()`: a file that
did not come, the memory refused, the stop screen) lets it go. The next start
judges every other record whose lock is free: in use (last beat visible),
held (visible, and its id kept in IndexedDB `brickworks-live` › `held` by the
page's small worker, `LIVE_HELD`, which keeps it once it has heard no ping for
0.4 s while the page is shown and lets it go at the next: a tab closed while
its thread was held, whose pagehide never ran; lostuse, 12-30) or put away
(hidden), handed over in `window.brickworksLost` with tally.js loaded at once,
which sends `studio_lost_<inuse|held|away>_<threads|nothreads>` (time: how
long it ran; ok: whether it had come up), `..._mb` (time: its Wasm MB) and
the ms from its last beat to the start that told it, as `..._back` when that
start is in the lost page's own tab (sessionStorage `brickworks.live` held
its id: loaded again there) or `..._gap` from another, in one beacon, then
the records go. /admin › Analytics › Speed lists them in
"The studio's start" (the `_mb` rows in MB). Proved against a local export
behind a relay, the beacons answered in the browser; the threaded export for
Chromium (CDP `Page.crash`), the one without threads for WebKit as an iPhone
(its web process killed):

```sh
set -a; . ./.env; set +a
node tools/web/relay_server.mjs 17901 --static=build/web &
node tools/web/lostpage_flow.mjs --url=http://127.0.0.1:17901 --engine=chromium --out=shots/lostpage
node tools/web/relay_server.mjs 17902 --static=build/web-nothreads &
node tools/web/lostpage_flow.mjs --url=http://127.0.0.1:17902 --engine=webkit --out=shots/lostpage [--cases=1,6]
```

It passes with "lostpage_flow <engine>: all ok": 1 the studio up and on
screen, its process ended: the next start tells `studio_lost_inuse_<engine>`
once with its run time, ok true and `_mb`, and keeps only its own record; 2 a
clean close and a second visit tell nothing; 3 the page's own reload tells
nothing; 4 the tab hidden (told so where a headless browser hides no tab),
then ended: `studio_lost_away_<engine>` once; 5 ended while starting: in use,
ok false; 6 a visit after tells nothing; 7 two tabs started together after a
loss tell it once between them (each start claims what it tells under the
lock `brickworks-live-judge`). WebKit's page process is Playwright's WPE
port's `WPEWebProcess`, the largest of the run's (the studio's, over a GB).
Every told session is three rows (its name, `_mb`, `_gap` or `_back`), and
a page's process is ended in a quiet moment (no task of 0.3 s for 3 s: ended
inside one, it went while held). Chromium only (lostuse): 8 the studio up,
its thread held 5 s from a timer, the tab closed 1.2 s in (closed in about
0.5 s, its pagehide never run): told `studio_lost_held_<engine>` once, never
in use, and the watch keeps nothing of it; 9 closed while the start's own
first task (Godot's main) holds the thread, before the studio is up: held,
ok false (run 0.15 s, 0 MB: the live in-use losses' shape); 10 a 1.5 s hold
that ended, then `Page.crash` and the same tab loaded again (Playwright gives
up a crashed page, so a new one carries the tab's sessionStorage): in use,
never held, with `_back`. On the page before lostuse, 8 and 9 FAIL as
`studio_lost_inuse_*`.

**A start counted by how it went (edgestart, 12-31).** Edge's studio start
read 3x Chrome's (14.7 against 4.7 s) because Chrome's sample was Macs
started again from the cache and 8 of Edge's 12 were one slow browser's
(bench/results/edgestart-2026-12-31/FINDINGS.txt); nothing in the field data
could split them. As the studio comes up the shell's `startHow` sets
`window.brickworksEngine.start` = `{files: cold|part|warm, engine:
threads|nothreads, drawn: gpu|soft}`: the engine's wasm and pack read from
the browser's cache by Resource Timing (`fromTheCache`: nothing, or only a
revalidation's headers, over the wire), which engine, and whether the
engine's own WebGL2 context names a software renderer (SwiftShader, Windows'
Basic Render Driver, llvmpipe; no second context made). `web/tally.js` sends
`studio_ui` again as `studio_ui_<files>_<engine>_<drawn>`, with its time;
tools/insights_names.py keeps the 12 names. The shell's own function and
tally run in node (tests/fixtures/insights/start_how_check.mjs):

```sh
python3 tools/minitest.py tests/test_insights.py   # test_a_studio_start_is_counted_again_by_how_it_went
```

In a browser, `load_check` says it for each load ("counted as
studio_ui_cold_threads_soft" cold, `warm` on the return, `soft` under
SwiftShader), and `--ua=` makes the browser say it is Edge; `start_abba
--ua=ARM=STRING` gives one arm Edge's word, the same build as both arms:

```sh
python3 tools/web/serve.py build/web 18180 --accounts --compressed --cached &
node tools/web/load_check.mjs --url=http://127.0.0.1:18180/index.html --runs=1 --warm
node tools/web/start_abba.mjs --arm=chrome=build/web --arm=edge=build/web \
  --ua="edge=Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 Edg/143.0.0.0" \
  --pairs=3 --port=18181 --out=DIR
```

A return visit's Continue tile (startcut, APP_UX13 returnvisit), one
throwaway account, a house of parts the web build does not carry kept with
the account before each visit as one made on another device:

```sh
set -a; . ./.env; set +a
node tools/web/relay_server.mjs 14261 --static=build/web &
node tools/web/returnvisit_flow.mjs --url=http://127.0.0.1:14261 --out=shots/returnvisit [--visits=5]
```

It passes with "returnvisit_flow: all ok": at 1280 and at 390 (`--sizes=390`
runs one), each browser signed in by a session of its own ("this device is
signed in as the builder": one session handed to both was spent by the first
browser's renewals and the phone met a first visit, signed out), five reloads
of the same browser each, the newest tile's first picture is the settled one
(the tile cropped once the page has drawn two frames since
`studio_start.newest.pictured` said that tile shows its picture in full, not
any tile's `pictured`: a crop at once, asked_SIZE_N.png, can be SwiftShader's
frame from before; and 20 s later, mean
channel difference under 6 of 255, still that model's tile) and
`studio_start.whole` counts it whole; each time Continue is built again
meanwhile (`studio_start.built`, `builds`: why, ms, and how each tile got its
picture: "kept", "at once", "waits"), the tile cropped then
(rebuilt_SIZE_N.png) is the settled one too, never the breathing bone; after
each visit the account's own rows (`GET /api/models`, rows_SIZE.log) are the
models the flow kept, no more and no "My build"; no "Lambda capture ... was
freed" in the console. app_SIZE.log has each browser's saves
(brickworks:kept, brickworks:saved) and its title and tabs as they change.
On pre261 the first picture is the house with its walls and roof missing.

Continue built again (`StudioStart._fill_continue`, at each
CloudModels.looked, two to four times a return visit) keeps each tile whose
model is the same (`_shows`: its file, its picture's address, the file drawn
and that file's MD5), picture and all, and says its name and facts again; a
look that changed nothing moves no tile; a model new or changed makes its one
tile, drawn once. Check: studio_start_probe (g), three looks that change
nothing keep every tile ("kept" x4) and a file changed makes one tile again.

An account with nothing saved anywhere opens on the example car; in a
desktop's window Build your first model offers its steps over it
(`FirstBuild`), and where that has no room (a phone, a window a phone's
width: `FirstBuild.fits_here`) this screen comes up over the car instead,
"Welcome to Brickworks", New model its strong button (appwalk: a phone's
first visit had the car and nothing else, New three taps away in More, File):

```sh
PROBE_SIZE=390x844 tools/probe.sh firststart_probe -- --pictures=shots/firststart
PROBE_SIZE=1280x800 tools/probe.sh firststart_probe -- --pictures=shots/firststart
```

It passes when it ends "the studio's first screen: every check passed": at
390 the car opened, no room for Build your first model, the screen up and
welcoming with nothing to continue, New model filled in the strong colour, and
one press of it leaves an empty baseplate with nothing asked; then, put up
again, a model opened behind it as File, Open or a session's open_model opens
one puts it away ("...up again, a model opened behind it"); at 1280 the car
and no screen over it. Before the change the 390 run fails at "...so the first
screen is over the car". The screen goes on any model opened by the bar's
`opened` but the account's newest that the app brings back itself
(`Main._open_theirs`, which Continue is about); before m338reds it stayed over
the model, still saying the example car was behind it.

A probe that signs a throwaway in on a phone and then works on the car meets
this screen too, as a real first visit does: it puts it away first with
`SignInHelper.put_away_first_screen` (carryrest, fingertools, phonepanels).
### The site's own ask (where confirm() was)

No network and no account: this checkout's pages, the stand-in's API (Sam,
the site's owner for /admin).

```sh
heavy node tools/web/ask_flow.mjs --out=shots/ask
BW_BYPASS=$VERCEL_BYPASS node tools/web/ask_flow.mjs --url=<preview>   # a deployment's pages, the API stood in
bash tools/check.sh --lists                                          # names any native confirm/alert/prompt by file:line
```

`ask_flow` drives the ask on /admin › Gallery (Take out, a danger ask: an
alertdialog named by its question and described by its line, the focus on
Cancel, the answer `.danger`; Tab and Shift+Tab kept in it; Escape, Enter on
Cancel and a press on the scrim each send nothing and give the focus back to
Take out once it is let go; Enter on Take it out sends `op=unlist` once),
over /admin's account sheet (Escape closes the ask alone, the focus back in
the sheet on Sign out everywhere), on /admin › Site (Run now, no danger: the
focus on the yellow answer, Enter sends `op=run_cron` once), and on
/settings (Delete my account asks, Cancel sends nothing; at /de/settings in
German), at 1280 and 390 (a sheet from the foot), light and dark, counting
every native dialog (none). Pictures `admin_ask_*` and `delete_ask_*`. Plant
`if (!confirm("x")) return;` in a file under web/ and `check.sh --lists`
fails naming it; on pre261 it named 32.

### No empty rooms, one weekly heartbeat (oneroom)

community1's items 3 and 4: no page says it is empty, and this week's quick
build is at the front. Pure parts first (no network):

```sh
heavy python3 tools/minitest.py tests/test_talk.py tests/test_home_shelf.py tests/test_weekly.py tests/test_pick_notes.py
```

- **Talk** (`api/_talk.js`): a list where no thread has a reply has no
  replies or views column (`counting`, `.talk-table.quiet`); a count shows
  once it is one; a board gets its tab at `BOARD_TAB_AT` (10) threads, and
  with none there is no row of tabs (every board stays in The boards
  beside). "On the models" with no comments is the newest models with *Say
  something about it*. `talk_flow` reads the folded tabs.
- **The challenge hub** (`web/challenge.html`, `challenge.js`): this week's
  quick build leads the head (`#week` above `.challenge-top`), with its
  entries' pictures (`#week-shots`, the example first, marked); no "No
  entries yet" box; no "Nobody won/entered" line; a countdown's last day
  hides its "0 days". A quick build's page puts the house's own entries
  first, marked **Example** (`api/_prompts.js isExample`, SHOWCASE_HANDLES),
  and counts people's.
- **The home** (`web/index.html #home-now`, `home-feed.js weekRowHtml`):
  the quick build's card on the first screen under the band, written in at
  the deploy (`home_shelf.mjs` `<!--week-->` markers) and again by
  `landing.js week()`; the village's card sits beside it in the same row.
  With no entry yet, its picture is the template's own (`/m/<template>.webp`,
  `a.now-pic[data-template]` to the week's page, marked "Template"), never
  the medal placeholder while Start names a template (siteB, uxaudit14 #6;
  `tests/test_home_shelf.py` `test_a_week_with_no_entry_yet_shows_its_template`).
  Its Start (`#home-week-start`) is `cta ghost small`, secondary: signed out it
  stood yellow beside the band's Open the studio on the first screen (homelead,
  rel-m540; design_flow's stand-in has no week, so a relay with the real data
  shows it). The challenge post's empty strip says what to do.
- **The studio**: Welcome back counts people's entries only once there are
  any; the first build's end card has *This week: <title> · Start*
  (`first_build_week`, Main.week_now / start_week) once the studio was told
  a week with a template. `first_build_probe` checks it is absent, then
  present and whole in the card.
- **Monday's draft** (`api/_weekly.js`) leads with the quick build and its
  Start button; the challenge then keeps a link (two buttons still).
- **The week's pick with a note** (`supabase/pick_notes.sql`, left for the
  lead to apply): /admin › Challenges › *The week's pick, with your note*
  posts `op=pick` with `note` (at most 400); the note is kept
  (`gallery_pick_note_set`) and a note to the maker is drafted under
  Announcements for the owner's Send. Shown by `card.js pickNoteHtml` on the
  gallery's pick (`pickParts`), the home's pick post, the model page (under
  its name, `gallery_pick_note_of`) and the maker's profile
  (`gallery_pick_note_now`). The stand-in shows it with
  `STAND_IN_PICK_NOTE=1` (`gallery_pick_note_now/of` and the shelves' pick).

A person's view of the live data with this checkout's code: a relay of the
checkout (`relay_server.mjs`, no `--live-db`, so nothing is written) and a
GET-only browser (every other method and the counters aborted), at 1280 and
390: the home, /talk, /challenge and the quick build's page carry no "0"
and no nobody/no entries line.

### Shared pages from the CDN, the picture at the screen's size, the sign-in on a sign-in (pagecache)

A model's page, a person's (/u/) and Talk's, when there (200, never a test
model's), are `api/_directory.js` `PAGE_KEPT`: `s-maxage=300,
stale-while-revalidate=86400`, marked `<meta name="made">`; a 404/410 keeps
the half minute. Never for a request with a session (`keptFor`: an
Authorization header is `private, no-store`, and the CDN says BYPASS), nor
for a model shared by link only or taken out (`private, no-store`). Each kept
page is filed under `Vercel-Cache-Tag` (`PAGE_TAGS`: `m-<link>`,
`a-<account>`, `gallery`, `talk`), and whatever takes it down asks the CDN to
forget those tags at once (`forgetPages`, Vercel's purge through the request
context): publish and unpublish (`api/share.js`), the console's take-out and
bar (`api/admin.js`), an account deleted (`api/_erase.js`), a photo hidden or
taken out (`api/_builds.js`), a picture taken out (`api/_avatars.js`), a
post changed or removed (`api/_talk.js`). A test model's page is kept as a
real one only when asked with `kept=1` (what `pagecache_probe` takes down).
The page asks for what changes itself: a model's likes and
builds ride its comments' answer (`api/_comments.js` `countsOf`, `counts`),
a 404 there sends a kept page of a taken-down model to `?gone=1`, a newer
version to `?newest=N`, and the owner (or the person on their own /u/, via
its Follow answer's `mine`) on a copy over a minute old to `?fresh=` once
(`web/fresh.js`). The main picture is `/m/<id>.cutout.webp?w=600|1200&at=<stamp>`
(`op=cutout&as=webp`, `api/_cutout.js`: the PNG decoded, shrunk by alpha,
libwebp in WebAssembly `api/_webp_enc.js`; ~14 and ~35 KB against ~240 KB),
in a srcset; a width not 600 or 1200 is 400, an encoder that fails gives the
PNG. A deployment serves `site.css` and `directory.css` as
`/site.<10 hex>.css` (`tools/site.py style_names`, immutable for a year, the
functions' pages naming them from `_styles.json`). No page names its module
chain as `modulepreload`: on a phone's slow 4G it cost every page 150-215 ms
of LCP (an A/B on one preview, 2026-12-06, `perf_pairs.mjs --strip-base`).
`web/account.js` keeps the session and `call()`; the dialogs, the ways in and
the age question are `web/sign-in.js`, imported on a sign-in or as a pointer
or focus comes to the header's Sign in.

```sh
heavy node /mnt/Projects/brickworks/bench/results/pagecache-2026-12-05/pc_shots.mjs --root=$PWD --out=shots/pagecache   # (the unit's, untracked) stand-in: pictures, no sign-in code on a first visit, Sign in opens
heavy node tools/web/model_page_flow.mjs                                                       # the picture asked as /m/X.cutout.webp, failed once and asked again
python3 tools/site.py /tmp/site && ls /tmp/site/site.*.css                                    # the stylesheet under its bytes' name; no modulepreload in any page
curl -sI -H "x-vercel-protection-bypass: $VERCEL_BYPASS" <preview>/m/<id> | grep -i cache-control  # s-maxage=300, stale-while-revalidate=86400
BW_BYPASS=$VERCEL_BYPASS heavy node tools/web/pagecache_probe.mjs --url=<preview> --out=DIR     # or unit_preview.sh ... pagecache: sessions never kept, takedowns gone at once and after 5.5 min, likes per viewer; DIR/headers.txt
```

## Gotchas

- **A successful upload proves nothing.** The threaded build refuses to start
  unless the page is cross-origin isolated. Those headers are host config, so the
  failure looks like a successful deploy from here and a blank page to everyone
  else. That is why `check.mjs` exists and why `--no-check` is "not advised".
- **Route order matters more than it looks.** `/parts/*.lbm` 404s were being
  caught by a catch-all 308 and answered with the landing page's HTML and a 200.
  The `/parts/` 404 route has to come *after* `{"handle":"filesystem"}`.
- **4xx in the browser fails the deploy** and names the URL. It used to collect
  console errors and ignore them.
- **The screenshot is not fatal.** A hung screenshot used to fail good builds.
- **Vercel seat-checks the commit author.** Any author other than
  `Xaxis <william.neeley@gmail.com>` fails the deploy silently —
  `readyStateReason: seat block`, no build log, nothing in CI.
- Vercel also has a file-count limit; the parts the web build does not carry live
  in Supabase storage, which is what `tools/storage_parts.py` fills.
- **No GDScript string literal is greppable in a `.pck`.** Compiled scripts go in
  as bytecode, so looking for a tool name or a line of the system prompt to prove
  it shipped reads 0 for code that has been live for weeks. `search_parts`,
  `submit_design` and `attachment_points` all read 0 in a build serving them.
  **Control-test with a string that has shipped for ages before concluding
  anything.** What *is* greppable is packed data: `assets/generated/catalogue.json`
  goes in as JSON, so
  `curl --compressed <build>/index.data.pck | grep -a '"castle":{"sets"'` really
  does prove the catalogue that shipped (in `index.pck` before webload's split,
  2026-10-30). For code, the honest proof is the stamp —
  `/app` names `/b/<sha>/index.js`, and that sha names the tree.
- **A 200 from the landing page says nothing about how it renders.** That was
  the whole of the deploy's landing check, and what it missed for as long as the
  page has existed: five header links are 405px wide in a 358px bar, the nav does
  not wrap, so at 390px the document came out **566px wide and the whole page
  scrolled sideways**. `tools/web/landing_check.mjs` loads it in a browser at
  phone and laptop width and fails the deploy on a sideways scroll, on nothing
  visible linking to `/app`, or on a missing heading. Run it on a file while
  editing: `node tools/web/landing_check.mjs --file=web/index.html`. A file is
  served from its directory over http (`static_server.mjs`), not opened as
  `file://`: the pages name `/site.css` and `/img/…` from the root (the 404 page
  is served at any depth), and as files they load unstyled.

  The picture at the top is retaken from a deployment with
  `tools/web/app_shot.mjs --url=<build>/app --ratio=2 --model=res://models/castle.ldr
  --menu=menu_view:Key --fold=assistant --click=outliner --click=cube_zoom_in
  --click=cube_zoom_in --click=view --out=web/_shot-app.png` (a clean browser,
  1600x900 at twice the pixels, the key strip off), not by hand, then made
  `img/hero-3200.webp`, `-2400` and `-1200`. Several pictures in one run, which on
  a busy machine waits for its turn once: `--plan=FILE`, a JSON list of the same
  options. The stability picture is `src/dev/balance_view_probe.gd` in a 3200x1800
  window (`img/manifest.json` has each picture's command).

  Measure a page where its assets resolve. Comparing the edited page against a
  copy kept in the scratchpad "proved" the overflow was mine — the copy had no
  `shot-app.png` beside it, so the screenshot collapsed and the page fitted.
  Three single-change bisects all showing the same 566px is what exposed the
  baseline rather than the change.

- **A wrong path under `/b/<sha>/` answers 404 with the site's 404 page** (it
  was a 308 to `/` until 2026-10-12), so a typo in a filename reads as "the file
  is missing" when it is the URL that is wrong. Read the deployed page for the real names: `index.js`, `index.pck`,
  `index.wasm`.
