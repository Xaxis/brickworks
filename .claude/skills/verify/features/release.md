# Release

The desktop release cycle: one version for the whole app, the packages for
Linux, macOS and Windows with the part library inside, the smoke test that
runs each one as a person would, the GitHub release in the public
repository of builds only (Xaxis/brickworks-releases), and the download page
that offers each system its own build. The cycle and its cadence are
`docs/RELEASING.md`.

<!-- covers: cli:a release written down live, cli:the live smoke and its rollback, cli:lean release lists, cli:nightly checks, cli:say which build this is, cli:build the desktop packages, cli:the desktop in one command, cli:smoke a package, ui:the boot splash, cli:publish a release, cli:check a release on three systems, ui:download page, cli:download page check, cli:coming soon check, cli:move the downloads to the releases repository, cli:check every release link, cli:a model file's picture, cli:check the .deb's thumbnails, cli:release train, cli:landing times, ui:about and the licences, cli:about credits probe, cli:outside probe, cli:liveguard probe, scene:src/dev/liveguard_app, cli:flows refuse the live site, lib:the desktop app updates itself, lib:the signed update manifest, ui:update notice, ui:check for updates reinstall and restart, cli:update helper, cli:updater probe, cli:update check -->

## Sub-features

- `say which build this is`: `VERSION` is the version, and `project.godot`'s
  `config/version` is kept equal to it by `tools/release.py version --set`
  (the macOS Info.plist and the Windows file version are read from there at
  export). `src/build_info.gd` reads it, and for a release the stamp
  `res://release.json` that only a release build carries (commit and date).
  `-- --about` prints `BuildInfo.describe()` and quits before the catalogue
  loads, in the language chosen in Settings or by `--lang=` (English in a
  fresh home, which the smoke test reads); Help shows the same line; the window title is `Brickworks <version>`.
  `tools/check.sh` and CI's `check` both run `tools/release.py version`.
- `build the desktop packages`: `tools/release.py build [linux mac windows]`
  stages `git archive HEAD` with only the meshes the catalogue names, exports
  each preset, packages them the way each system's own apps come
  (docs/DISTRIBUTION.md): the AppImage, a .deb (`write_deb`) and the tar.xz,
  each with the menu entry, hicolor icons and MIME types of the four model
  files (`desktop_files`); a universal macOS app, its model types declared
  (`declare_types`) and signed by rcodesign (ad hoc without a Developer ID),
  in a disk image laid out to drag onto Applications (`write_dmg`:
  mkfs.hfsplus, libdmg-hfsplus and a `.DS_Store`, built on Linux and read
  back by fsck and file by file), signed and notarised with the app
  (`sign_dmg`); the per-user NSIS installer for Windows (`write_installer`,
  `tools/release/windows/brickworks.nsi`); and, for one release, the zips
  from before them. It writes
  `SHA256SUMS`, and reads every package back: Info.plist version, Mach-O
  architectures and oldest macOS per slice, the code signature parsed from
  the binary, PE machine, version and Authenticode, archive contents, the
  .deb's control, command link, types and icons, the disk image's
  Applications link, volume icon, layout and types, and the installer's
  version. Into
  `dist/<version>/`, with `build.json` holding what was read. Signing plugs in
  by environment (`APPLE_SIGN_P12`..., `WINDOWS_SIGN_COMMAND`; see
  `docs/RELEASING.md`).
- `about and the licences`: Help, About names everyone whose work ships in
  Brickworks, one list in `src/ui/credits.gd` (`Credits.LIST`): Godot (and
  the type, Open Sans), the LDraw Parts Library (its CC BY notice, links to
  both licences, and which library: official parts to LDraw's update
  `Credits.LDRAW_UPDATE`, unofficial parts from the Parts Tracker of
  `LDRAW_UNOFFICIAL`, a pattern in each locale/*.po; ldrawdoor 12-25,
  pictured in four languages by bench/results/ldrawdoor-2026-12-25/
  about_lang.gd), BrickNet, Rebrickable ("Catalog data: Rebrickable"), the
  LDraw OMR, Poly Haven and ldraw.xml, each with its terms and links
  (`Shell._credits`). Godot's licence (the engine's text, every component's
  notice and their licence texts, read from the running engine) and
  BrickNet's MIT text (`Credits.BRICKNET_MIT`) open in full over About in a
  read-only page (`Shell._read_licence`), the same on the web. About's words
  scroll in most of the window's height (`_about_room`), so its OK stays on
  a short window or a phone. The same list, both licences in full, is the
  `THIRD-PARTY-NOTICES.txt` every package carries (`tools/release_notices.gd`
  writes `Credits.notices()`); `build` refuses notices and `inspect` refuses
  a package whose copy lacks a licence's words (`NOTICES_SAY`: Godot's
  licence, its components, BrickNet's notice and permission, LDraw's notice,
  Rebrickable's credit). `docs/ATTRIBUTION.md` says why each term is what it
  is.
- `smoke a package`: `tools/release.py smoke FILE [--window]` unpacks or
  installs it the way a person's system would into a fresh home (the .deb's
  files under a folder of their own; on a Mac the disk image mounted and its
  app copied to /Applications; on Windows the installer run with
  /VERYSILENT), then: `--about` must say the
  version and that it is a release; the example car is opened from the
  package and written back with every part; the app is started with `--mcp`
  and `tools/mcp_check.py --port` drives it (search, clear, place two
  bricks, save, read back); each of .ldr, .mpd, .io and .lxf is given to it
  as a bare path, as a double-click gives it (`opens_models`), from a folder
  with a space in its name, and must say `opened <path>: N parts` and write
  back N: bay_2025.io all 6, its Part Designer part made from `3001.dat`,
  which a package has only as a mesh (the file carries Studio's copy, drawn
  from the library's `s/3001s01.dat`), what it lacks fetched as LDraw text
  from the parts store as the web does (`carried parts fetched`; the
  primitives come in the package, staged from `vendor/ldraw/p`). Then
  `carried_offline`: what was fetched kept in the home (`…/ldraw/parts/`),
  bay_2025.io opened again with no network (`BRICKWORKS_API` at a port
  nobody listens on) and drawn whole from it, and in a home that never
  fetched it 5 of 6 with `m1a2b3c4_2025408_163200 could not be drawn: … the
  parts store could not be reached` on its `opened` line, the sixth written back;
  then the system's own double-click on two models, the second with
  the first still open and handed to its window, so one window (a hold
  whose process is not a running Brickworks is not one), whose log says it
  took the second "from another start" and is the one file in logs/ with no
  NUL byte (`handed_checks`; 0.20.0's second start truncated the window's
  godot.log under it, deskreds): gio with the .deb's
  entry and MIME types (and each window's WM_CLASS the entry's
  StartupWMClass, and its title the same in the legacy WM_NAME as in
  _NET_WM_NAME, `window_titles`: the engine writes the one title to both,
  WM_NAME as Latin-1 bytes, so the app joins it with an ASCII " - " on X11,
  `Main.title_joint`; 0.20.4 read "â\302\200\302\224" there, desktopwalk2
  L6), Launch Services' `open` on a Mac, `os.startfile` on
  Windows, where the Start menu entry, Settings ▸ Apps line, ProgIDs and
  then the uninstaller are checked too (an open not heard in 300 s says
  "nothing said in N s" and what Windows shows, `windows_state`: the newest
  log's end, Brickworks.exe's state from tasklist /V, Not Responding among
  them, and its last fault in the Application log with the faulting module;
  then whether it opened in 240 s more, and the same first start run from
  Brickworks.console.exe with `--verbose` in a fresh home for 180 s, its
  engine's last lines printed when that missed too, `windows_missed`;
  0.20.0's first double-click with no window up said only "-1 parts", twice,
  deskreds; and the minidump Windows Error Reporting kept of it, asked for
  in HKLM's LocalDumps for Brickworks.exe before the double-clicks and
  taken away after (`keep_dumps`, `let_go_of_dumps`): its exception, where,
  and the modules on the faulting thread's stack from its stack pointer up,
  `dump_stack`, the dump copied into shots/ for the run's artifact,
  `windows_dumps`, or why there is none; 0.20.1's heap corruption named
  only ntdll, winstart; for heap corruption also the heap's own record,
  ntdll's HEAP_FAILURE_INFORMATION the exception's first parameter points
  at: the failure's kind and the stack captured as it was met, with the
  official 4.7.2 template's code named by its time stamp, `TEMPLATE_CODE`;
  0.20.2's: a double free in setlocale under glslang's float reading on a
  shader-compiling worker, winaudio). After the double-clicks on Windows:
  `graphics.cfg` in the person's app folder must come to hold
  `worker_pool/max_threads.windows=-1` within `POOL_NOTE_SECONDS` (240):
  the first start compiled on one thread, project.godot `[threading]`, and
  10 frames after its model `GraphicsMode.note_shaders_compiled` let the
  next use every core; it writes only where the start's pool really was one
  thread (`get_setting_with_override`), under the system's own tag, so a
  Linux start given an override.cfg with `max_threads.linuxbsd=1` writes
  `.linuxbsd=-1`; on lavapipe in Forward+ that came 56 s after the model
  opened, which 0.20.3's smoke, reading at once, missed (`pool_noted`;
  where it never comes it shows the file and the window log's last steps;
  bench/results/winaudio2-2026-12-16/scripts/note_timeline.sh). Then
  `first_starts_windows`: `START_VARIANTS`, `FIRST_STARTS` (10) first
  starts of each in a fresh home from Brickworks.exe as a double-click
  starts it (no dump was ever kept of a crash under Brickworks.console.exe),
  opened heard in the fresh home's window log, the rows taking turns start
  by start: as shipped (one thread); with `--audio-driver Dummy`; every
  core, Dummy, speech on; every core, Dummy, speech off; one thread, Dummy,
  speech off, each turned by an `override.cfg` beside the program
  (`override_cfg`; Godot reads it after project.godot); each start until it
  opens the model and 20 s on, dies (its exit as `0xc0000374`), or 420 s;
  a table line each (`start_table`, variant, crashed N of K, how each
  ended) said every run; each crash a line of its own (`crash_kept`): WER
  let finish (`wer_settled`), its dump found by process id in LocalDumps'
  folder or in WER's own report queue (`crash_dump`), read with
  `dump_stack` and the first `DUMPS_KEPT` copied into shots/, or what the
  Application log's events 1000/1001 say of it (`wer_events_say`); the
  smoke fails unless every start on one thread opened. Tested with the
  table printed (`check_line`), tests/test_release.py; on Linux the
  override and the pool's size are seen in `--verbose`'s
  "WorkerThreadPool: N threads" (bench/results/winaudio-2026-12-16). An AppImage must carry its entry,
  icons and types inside; its state must land in the fresh home. An
  AppImage also runs with `--appimage-extract-and-run`. `--window` draws the
  car on Xvfb (under `gpu`) and keeps `shots/release-<os>.png`, and fails
  a package that boots on Godot's logo because the splash project.godot
  names is not in it (Godot says "invalid boot splash"; see
  `the boot splash`). Then it starts the package in a window with `--mcp`
  and asks it over the socket, as a session does (`ask_for_best`):
  `open_model` Car, `render_model` at Best (product look, 720p, followed
  through `job`), `render_queue` list. `judge_best` fails no picture, Best
  not path traced, a shape the path tracer refused, a blank picture, and
  SSIM under 0.98 against `tools/release/best_car.png` (160 x 90 grey); the
  picture is kept as `shots/release-<os>-best.png`. A release template once
  refused every shape the editor traced (0.12.0). The sign-in screen is up
  in the clean home; the socket answers behind it, no account needed.
  `tools/release.py best-reference` makes `best_car.png` again from this
  checkout's editor (an imported checkout, under `gpu`); last made 12-06 at
  pre261 3f1ac8af5, after Best's look changed on purpose (desklane).
  `--out=PNG` writes it elsewhere and says the committed one's SSIM to it;
  `smoke --best-reference=PNG` holds the package to that picture instead.
  A setup.exe on Linux is refused (no Wine, no other vendor's program on
  this box: the owner, 12-10); `readback --system=windows`
  (`windows_readback`: `read_installer` decodes NSIS's solid LZMA stream,
  the script's SetOutPath/File/CreateShortCut/WriteReg/WriteUninstaller
  entries by NSIS 3.09's opcodes and its Unicode strings by `nsis_text`,
  each file hashed; `zip_digests` beside it; `judge_installer`) checks it
  installs per person into `$LOCALAPPDATA\Programs\Brickworks` writing only
  HKCU, the Apps entry's DisplayName, DisplayVersion and quiet uninstall,
  the four `Brickworks.<ext>` open commands and OpenWithProgids, the Start
  menu .lnk, Brickworks.exe x86_64/window at `VERSION.0`, the signing state
  asked for, and every file of the zip in it byte for byte (about 40 s).
  `release.py previous [--kind=AppImage]` fetches the newest published
  release's package once (`fetch_pinned`) against web/releases.json's SHA-256.
- `the desktop in one command`: `tools/release/desktop.sh VERSION [--ref=REF]
  [--sign] [--plan]` (or `--resume[=STEP,…]`: the build in desk-VERSION not
  made again, its failed or named check steps, `CHECKS`, run with that
  worktree's tools, their lines in build/desk/steps replaced, summary.txt
  written again; refused for a failed build, a nightly, or nothing to run;
  tests/test_release.py drives it on a made-up worktree) builds one commit (default origin/main) in
  `.claude/worktrees/desk-VERSION` with that commit's own tools: the version
  commit on the local branch `desk-VERSION` when needed (never pushed), its
  section opening with `--notes=FILE`'s paragraph; a release whose section
  opens on a heading refused before any build (`release.py version
  --opening`, tests/test_release.py), the worktree it made removed;
  `release.py build --parallel` (`build_parallel`: `build-part stage`, then
  `build-part linux|mac|windows` each under `heavy` at once, each exporting
  from its own `platform_stage` copy with `assets/generated` and
  `assets/ldraw` hard-linked, then `build-part finish`); `sha256sum -c`;
  `release.py latest --write` and `--check`; `manifest --local`;
  beside the build, `tools/fresh_import.sh` and `release.py best-reference
  --out=build/desk/best-editor.png` (the editor's Best at that commit);
  `release.py readback --system=macos` (`mac_readback`); the tar.xz (held to
  the editor's Best) and AppImage smokes, `readback --system=windows` and,
  for a release, `update-chain` (`release.py previous` then
  `tools/update_check.py run --old <0.19.0 AppImage> --new <this AppImage>`)
  at once, then the .deb's alone (its thumbnails are timed: 3 s on a quiet
  machine; over the core count's load, beside the published release's .deb
  asked at the same moments, at most 1.25 times its time, `in_time`);
  then `dist/VERSION/summary.txt` with a line per step, a line per system and
  `READY desk-VERSION` (exit 0) or `NOT READY` with the failed steps. No
  `gh`, push, publish, curl or deploy in it (tests/test_release.py).
  `tools/release/real_systems.sh VERSION [--go]` is the lead's step 4-5 on
  real hardware: without --go it checks the READY build and prints each
  step; with --go (refused unless the caller sets GHA_OWNER_ASKED=1)
  `release.py publish --draft --target=COMMIT`, `gh workflow run release.yml
  -R Xaxis/brickworks-releases -f tag=vVERSION`, `gh run watch`, and the
  log, verdicts and pictures in bench/results/real-systems-VERSION/. `--sign` needs APPLE_SIGN_P12 and
  WINDOWS_SIGN_COMMAND by name; without it `BRICKWORKS_RELEASE_SIGN=0` keeps
  every code-signing identity out of `load_signing_env`. `nightly` builds
  origin/pre261 as `0.0.MDD`, moves the build to `build/desktop-nightly/`
  (the last 3), removes its worktree and writes `build/desktop-nightly/status`;
  `install-timer` writes `~/.local/share/brickworks/desktop-nightly.sh` (reads
  desktop.sh from the commit it builds; says so in the status when it has
  none, or when it still has the Wine `smoke-setup.exe` step, and runs
  neither) and the `brickworks-desktop-nightly` user service and timer (16:30
  local); `~/.config/brickworks/desktop-nightly.env` may set `BW_DESK_FROM`
  and `BW_DESK_ARGS=--plan`.
- `the boot splash` (project.godot `application/boot_splash/*.pc`,
  `assets/splash.png`): the desktop app boots on the mark on the app's dark
  face (`Look.FACE`), not the engine's logo (walk256 DS1, 2026-10-25). The
  picture is a window's shape drawn from `web/icon.svg` by
  `tools/web/make_icons.mjs assets/splash.png`, kept to the window's aspect,
  so the mark is a fifth of its height; imported as `keep`, so the PNG
  itself is packed for Godot to read at boot. Named for the desktop (`pc`)
  alone and left out of the web's pack: the web's page covers its canvas
  with its own loading wall (`src/boot/shell.html`). `tests/test_boot_splash.py`
  reads the settings and the picture; the windowed smoke, the package.
- `a model file's picture` (`src/render/model_thumbnail.gd`,
  `src/boot/brickworks_loop.gd`): `--headless --thumbnail MODEL PICTURE
  [SIZE]` draws an .ldr, .mpd or .io as the app's corner view
  (`ModelShot.ANGLES["corner"]`, framed as it frames) in a PNG SIZE px square
  (256 by default, 16 to 1024) on a clear ground, and quits: `thumbnail:
  NAME, N of M parts drawn, T ms`, exit 0; parts the library has not got are
  left out, and a file with none it knows says so and exits 1, so a file
  manager keeps the type's icon. It is drawn on the CPU from the part meshes
  (a thumbnailer runs where there is no display or graphics card), a band of
  rows per core, with seams between parts and see-through parts over the
  rest. The project's main loop is `BrickworksLoop`: given the flag it puts a
  scene of one empty node in main.tscn's place before the engine loads it,
  since compiling main.gd alone took 3.5 s and an export template refuses
  `--script` and a scene on the command line; without the flag it does
  nothing. The .deb carries `/usr/share/thumbnailers/dev.brickworks.app.thumbnailer`
  (`thumbnailer_entry`: `Exec=brickworks-thumbnailer %i %o %s`, the three
  types) and `/usr/bin/brickworks-thumbnailer` (`thumbnail_runner`), which
  runs the app from a data folder made for the run and removed after, under
  TMPDIR or else /tmp (the sandbox's), so Godot's log of the run never
  pushes one of the app's own out. `inspect_deb` reads both back
  (`thumbnailed`).
- `check the .deb's thumbnails` (`tools/release/thumbnail_check.py`): dpkg
  installs the .deb into a root of its own, `update-mime-database` runs as
  its trigger does, and GNOME's own `GnomeDesktopThumbnailFactory`
  (`gnome_thumbnail.py`, Python GI) is asked for each model's picture at
  Files' 256 px, as Files asks: it finds the entry by GIO's MIME type and
  runs it through `bwrap` on the PATH. On this box bwrap cannot start (Ubuntu
  24.04's `kernel.apparmor_restrict_unprivileged_userns=1`: no thumbnailer
  of any kind is drawn here), so `bwrap` is `bwrap_standin.py`: GNOME's own
  seccomp filter from its descriptor, its environment, its working folder,
  death with the factory, each path through the binds, TMPDIR as the
  sandbox's /tmp, no display; and `sandbox_view.c`, preloaded, refuses every
  file the sandbox has not got (ENOENT). `--trace` follows one run with
  strace and names what the thumbnailer found outside the sandbox anyway.
  `--installed` uses the system's bwrap on a package installed in /, for a
  runner that can make the namespaces, and fails if GNOME's factory is
  missing rather than check nothing; the release workflow's Ubuntu run does
  that. `--against=PUBLISHED.deb` installs that one beside it: on a machine
  with more work than cores a model over 3 s is asked of both at once three
  times (`paired`) and fails at a median of more than 1.25 times the
  published one's time (`in_time`; tests/test_thumbnail_check.py pins it).
  Proven at load 41-57 (desknightly, 12-23): 0.20.6 beside itself passed
  every model at 0.97-1.00 times (single pairs up to 1.35), and 0.20.6 with
  its thumbnailer made to wait 1.2 s first failed three of four models at
  1.34-1.43 times (the car 1.23), so the check failed. The nightly that
  followed (0.0.1223, 12-23, the first READY since 12-06) drew every model
  in 3.1 to 3.5 s at load 61-67 and passed at 0.98-1.02 times 0.20.6's.
  The .deb's smoke runs it (`thumbnails_linux`) against `release.py previous
  --kind=deb`. Given an AppImage,
  it runs its `--install-desktop` in a clean home, asks once in GNOME's
  sandbox (said, not judged: the AppImage is not in it) and makes every other
  check with no sandbox (`SNAP_NAME` set, which turns GNOME's factory's off),
  as Xfce's tumbler and MATE's Caja run a thumbnailer.
- `graphics mode` (`src/render/graphics_mode.gd`,
  `tools/release/package/launcher.c`): the desktop draws in its full mode
  (Forward+) or its simpler one (Compatibility, on OpenGL, as the web does).
  A Mac starts through the launcher, the bundle's `CFBundleExecutable`
  (`launch_through`, built with a pinned zig as one universal binary,
  `build_launcher`), which asks Metal what the GPU is before Vulkan starts:
  on an Intel slice with Apple's paravirtual GPU, no Metal GPU, or under
  256 MB to work with, it writes the simpler mode into `graphics.cfg`,
  marked as its own (`[brickworks] graphics/automatic=true`, which
  `GraphicsMode.chosen` reads as Automatic, and which it removes again on a
  GPU the full mode runs on), and says why in `BRICKWORKS_GRAPHICS`; then it
  becomes `Contents/MacOS/Brickworks` (exec, the same process, so Launch
  Services' open events still arrive). Never on the command line: Godot
  keeps the files a Mac opens a new app with only when it was started with
  no arguments (`godot_application_delegate.mm`, `get_cmd_argc() == 0`), and
  `--rendering-driver opengl3` made `open car.ldr` on the Intel VM open
  nothing. Not when the person chose (graphics.cfg names a rendering method,
  unmarked) or names a renderer on the command line. Godot's own
  fallback cannot catch MoltenVK's abort (`display_server_macos.mm` falls
  back only when `initialize()` returns an error). Windows and Linux fall
  back in Godot itself (Windows to Direct3D 12, on a basic display adapter
  the Microsoft Basic Render Driver; Linux with no Vulkan ICD: "switching to
  OpenGL 3"). On the Intel VM OpenGL is Apple's software renderer, minutes
  to a first picture, and FrameBudget cuts its whole ladder before the
  first frame there (`known_slow`, checked in `look_probe`). Either way
  the window says "This Mac's (This computer's) graphics run Brickworks in
  its simpler mode." once, above the model (`ShellPrefs`
  `said_simpler_graphics`), every start logs `graphics: <mode> mode (<why>),
  <driver> on <adapter>`, and path tracing and Good's bounced light say
  they need the full graphics mode. Settings, Graphics (on the keys' line):
  Automatic, Full or Simpler, written to `user://graphics.cfg`, which Godot
  reads at start (`application/config/project_settings_override`) and the
  launcher reads too, so it outlives an update. `graphics_mode_probe`
  (windowed; restarts itself with the launcher's graphics.cfg, no renderer
  named, as the launcher would) checks the
  line once in this start and the next, Got it, the words of Best and Good,
  and each choice's file and the renderer of the start after it. On a Mac:
  the runner proof below.
- `publish a release`: `tools/release.py publish --draft` creates a draft
  release on `Xaxis/brickworks-releases` (`REPO`), on that repository's
  `main`, with the packages and `SHA256SUMS`, then compares GitHub's own
  SHA-256 of every asset with `dist/`. Without `--draft` it promotes that
  draft (never creates a public one), checks again, pushes the tag to origin
  on the commit that was built (`tag_source`; a tag already there must name
  it), and writes `web/releases.json` with pinned URLs for the page.
  `tests/test_release.py` pins the repository, the target and the tag push
  with GitHub and git answered in the test.
- `check a release on three systems`: `tools/release/releases_repo/release.yml`,
  which runs in Xaxis/brickworks-releases as `.github/workflows/release.yml`
  (Actions are free on a public repository; macOS minutes cost ten times
  Linux's on a private one). It checks out the source's tools from
  Xaxis/brickworks (`BRICKWORKS_SOURCE_TOKEN` once that is private, else the
  run's own token), downloads a release there, draft or published, on
  macos-15 (Apple silicon), macos-15-intel, windows-2022 and ubuntu-24.04,
  runs `inspect` and `smoke` on each package (the disk image, the installer
  and the .deb first, then the zips while a release has them), on macOS
  `hdiutil verify`, `codesign --verify --deep --strict` and `lipo -archs` on
  the mounted image's app and a screenshot of the image's window kept as a
  run artifact, and on Ubuntu `apt install` of the .deb (/ keeps its mode,
  the four types default to the app, `brickworks --about`), GNOME's
  thumbnail factory drawing each model through it in the real bwrap sandbox
  (`sysctl kernel.apparmor_restrict_unprivileged_userns=0`, bubblewrap and
  gir1.2-gnomedesktop-4.0, then `/usr/bin/python3
  tools/release/thumbnail_check.py --installed`; a failed check fails the
  run, and the pictures and `thumbnails.json` are kept as the
  `thumbnails-ubuntu-24.04` artifact), and `apt remove` leaving nothing,
  checked even when a picture failed. The Intel runner's only GPU is
  Apple's paravirtual one, which MoltenVK aborts on, so the app's launcher
  starts it in the simpler
  graphics mode; the Mac double-click checks that the one window's log says,
  once, the mode `mac_mode` expects there (simpler on an Intel Mac whose GPUs
  are all paravirtual, full elsewhere) and that the simpler one was said once
  (see `graphics mode`). The second start is the engine's (Launch Services
  gives a file only to a started app), so it makes a renderer, but hands over
  and quits in its first `_ready` before it says a mode or draws: 0.20.0's
  check still asked a line of each of two windows and failed on one
  (deskreds). It builds nothing: the part library is not in
  git. A change to it goes to that repository by hand.
- `move the downloads to the releases repository`:
  `tools/release/releases_repo.sh [--go] [--dir=DIR]`. A dry run reads
  v0.8.0 and v0.9.0 on Xaxis/brickworks, downloads every asset into DIR,
  checks each against GitHub's SHA-256 and the release's `SHA256SUMS`,
  prints them, and prints every step `--go` would take. `--go` (the owner's
  yes only) creates the public repository with one commit by Xaxis (the
  README and the workflow from `tools/release/releases_repo/`), copies each
  release as a draft, compares every uploaded file's SHA-256, title and
  notes with the original's, publishes only when all match, then fetches
  each file with no login. A mismatch exits 1 and leaves a draft. It reads
  the source through `from_source`, which runs `release view` and
  `release download` and refuses anything else, and every write must name
  the new repository. Run again, it checks what is there and redoes nothing.
- `check every release link`: `tools/release/release_links.sh [MANIFEST]`
  asks for every release page and file in `web/releases.json` with no login,
  following GitHub's redirect: a page must answer 200, a file 200 with the
  manifest's size. `tools/release/ship.sh` runs it before a deploy and holds
  on any failure, so a branch pointing at a repository that does not exist
  yet cannot go out. `tests/test_release_links.py` runs it against a server
  on this machine that redirects as GitHub does: all there, a file missing,
  a file of another size.
- `release train`: `tools/release/train.sh stage TAG BRANCH --after PREV
  --checks ... --probes ... --units ... --title ...` stages a release and
  ships it in turn, detached: it waits until PREV's `_lead.out` says
  brickworks.diy serves it, makes the release worktree, merges BRANCH at
  its tip then (a later commit waits for the next release), refuses a dirty
  or half-merged tree, runs the lists, chooses its checks and probes again
  for what it changes against the build live then (`lean_now`, `lean.py`,
  `TAG_lean.out`), then the probes (six at a time, at the release's
  priority and `BOX_HEAVY_NICE=0`) and `ship.sh` side by side, main moving
  only once every probe passed (`TAG.probes`) and `ci_gate.sh`, run beside
  the deploy, passed; then `live_smoke.sh guard` on brickworks.diy, and the
  worktrees retired once live.
  Each check failing in the battery runs once more alone (timing checks
  not); what still fails then runs on brickworks.diy as it is, after the
  battery and as a unit's check would (`ship.sh`, `SHIP_STALE`), and the
  train's mark on the live database goes once its battery is done
  (`SHIP_LIVE_MARK`). A timing check (`TIMING` in ship.sh: frames, play,
  progress, placing, grab and, since 2026-12-28, load) still failing runs
  instead by turns
  on the preview and brickworks.diy, P L L P (`live_ab.sh`), judged by the
  numbers it prints (`timing_judge.py`): it holds only where the preview's
  mean is past live's by more than the wider spread of either side's runs
  (and 2% of the bar; a size in MB has no floor), and is shipped past
  otherwise; load's bytes, interactive and first pick are read from its
  ceilings, each cold load a sample of one measure; a line a failed run
  never got to (it stopped early) is not run there and counted failed on
  its side, the verdict naming the run (`tests/test_timing_judge.py`'s
  planted early stop, rel-m343's grab); a reship of the same
  preview judges its runs with the earlier rounds' (`TAG_ab_NAME.kept`,
  `tests/test_live_ab.py`), a new preview starts over; both sides' numbers
  in `TAG_ab_NAME.judge`, `TAG_accepted`, status and a commit on top of
  the merge that main moves to (its tree the merge's, so the preview's
  build stands for it: `deploy_reads.sh`). `status` says each one's step, its checks and probes
  passed of all, which of its failures already fail on brickworks.diy, and
  when it should serve, under what brickworks.diy serves and since when; `hold TAG`
  and `release TAG` set and lift a hold. Restaging a stopped TAG clears
  its worktree and branch when they hold its merge alone, and refuses when
  they hold a fix of their own; asked while a train that has written its
  result is still ending, a restage or a reship waits for it (a minute at
  most) rather than refuse. `reship TAG [--probes ...] CHECK...` ships
  a TAG whose train stopped after its ship began, from the worktree it kept
  (a check's fix committed there), on the same preview when only checks or
  release tools changed (SHIP_REUSE), beside the probes that did not pass,
  and keeps the train's record so a release staged after it waits for it.
  `--accept CHECK "REASON"` (at reship or stage) ships past a check that
  failed on brickworks.diy too as the same script, and is refused for one
  that passes there; the log, status and merge message name it with both
  failure lines. Its checks are those named, those its change against the
  build brickworks.diy serves reaches (`flows_for.py`) less those proven
  since on a preview from which nothing reaches them (`lean.py`, proof in
  `$RELEASE_OUT/proofs/`), and site, with frames when an app file changed;
  `--every-check` carries no proof over. With no `--probes` its probes are
  the headless ones `tools/suite/headless.txt` lists that its change reaches
  (whose own source names what it changed, `lean.py`), less those proven
  since, said with how many in the stage output and `TAG.train/probes.why`; `--probes all` is every headless
  one; `--probes "a b"` names exactly those; `--probes none --why "..."`
  runs none and the log and status say why; `--probes ""` is refused.
  `--plan` prints the lean list, the files that differ from live and how
  many were carried, and stages nothing. `--gate-ok "tests/a.py ..."` (kept in `TAG.train/gate_ok`)
  ships past the Python suite's failures in those files only. A check that
  cannot run on brickworks.diy (`lean.py never-live`) holds at once for the
  lead's `--accept`, with no run there. `TRAIN_REHEARSE=1` at the stage
  runs the whole path on the preview and ends where main would move, its
  result saying how long from its merge; main and the domain untouched.
  `train.sh next [--checks ...] [--title ...] [--past TAG] [--plan]`
  (landfast, 2026-12-29) stages the release of what origin/pre261 holds
  that no train carries, with no hand: the tag after the highest, a branch
  `relNNNsrc` pinned at origin/pre261, `--after` the newest train, a title
  from the merge lines, `--only-checks` with first_build share_flow
  sharesimple, the queue's `NAME.checks` beside each unit's `NAME.line`,
  and lean.py's list for each unit's merge (one reaching more than 12
  checks, none named, refuses: exit 4). A train still waiting its turn on
  its own `*src` branch takes the newer pre261 instead of a second train
  (the web lane never takes an app file); one stopped after its merge
  stops next (exit 3) until it is reshipped or `--past TAG`; one stopped
  before its merge is staged again. The merge runner calls it after each
  push. `tests/test_release_train.py`'s `test_next_*`; on the real repo
  `train.sh next --plan` says what it would stage and stages nothing.
  tools/release/README.md has the
  rest. `tests/test_release_train.py` runs it with stand-ins for the hour's
  work.
- `landing times`: `tools/release/landing_times.py [--from rel-mN --to
  rel-mM] [--queue-cache FILE] [--table-from TAG] [--json]` reads the queue
  lines (or, before 12-28, the lead's transcripts), the pre261 and main
  reflogs and each release's spec and logs, and says for each unit queued,
  merged, staged, train start, main and live, the hours between, the
  medians and unit-hours of each gap by week, the trains, and how long
  merged work sat unstaged with nothing in flight.
  `tests/test_landing_times.py` builds a repo and a release-out with known
  times; on the real one it reads in a minute (rel-m470..m549:
  bench/results/landfast-2026-12-29/landing_table.txt).
  With `RELEASES_TOKEN` set it asks the releases repo's addresses through
  GitHub's API with the token instead (a release by tag, a file as its
  asset's bytes, followed to the signed URL, the token never sent past the
  API): the check that still means something once the repo is private (U8).
  Both ways 15 of 15 on 2026-10-29 (a gh token standing in).
- `nightly checks`: `tools/release/nightly.sh run` (a systemd user timer,
  `nightly.sh install`, 18:00 local) makes a preview of origin/pre261 and
  runs every check `preview_checks.sh` knows, each failure once more alone,
  and every headless probe beside them, writes their passes as proof
  (`lean.py record`) and `$RELEASE_OUT/nightly-YYYYMMDD.summary`
  (`nightly.latest`, `nightly.sh status`); `nightly.sh plan` counts what it
  would run. Never moves main, never promotes, nothing on brickworks.diy.
  Since nightreds (2026-11-24) it ends inside `NIGHTLY_HOURS` (4): each
  check at its own bound (`PC_BOUNDS`, twice its last passes, 300-2,700 s),
  none begun or waiting past its share of the time (`PC_DEADLINE`, "not
  run"), those proven longest ago first (`lean.py oldest`), timing checks
  alone with no probe begun meanwhile (`PC_CALM`), reruns 4 at a time, and
  the proof and summary rewritten every minute. Since nightlyfix
  (2026-12-26) every probe begins within two nights (`lean.py night`): first
  what failed when it last ran in the 7 nights before (`last_reds`), then the
  night's half of headless.txt (odd nights by days since 1970 the first,
  even the second), then the other half, each half oldest-first. The probes
  run on `NIGHTLY_PROBE_HOURS` (2) past the checks' time, 6 at a time once
  the browsers are done (`$TAG.tail`), never past `NIGHTLY_UNTIL` (05:00
  local) the morning after; a probe heavy gave no slot is 125, not a red.
  The summary's lines: `checks:` and `probes:` counts, then `failed:` (ran
  and failed) apart from `not run:` (125 or no answer). Check it with
  `nightly.sh plan` (what 4 hours hold), `nightly.sh order odd` and `order
  even` (every probe in one of the two nights' own halves, the reds first),
  `nightly.sh summary nightly-20261223` (an archived night: 10 probes under
  `failed:`, 423 under `not run:`), `tests/test_nightly_order.py`, and
  `nightly.sh dry age builds makes studiostart play load` (each check a sleep
  of its bound / 60, no preview, its lines and proof under
  `$RELEASE_OUT/dry/`; `NIGHTLY_DRY_PROBES="a b c"` adds sleeping probes and
  the tail): a timeline of the battery then the reruns side by side, about a
  minute.
- `lean release lists`: `tools/release/lean.py checks|probes --live L --head H
  --tree DIR` says what a release must run and what was carried by which
  proof; `lean.py record` writes proof. `tests/test_lean.py`,
  `tests/test_deploy_reads.py` (a fix to a check's module reuses the
  preview; a build step in tools/web never does).
- `a release written down live` (`tools/release/release_live.sh`, console2):
  once brickworks.diy serves the release, `ship.sh` writes a row of
  `site_releases` (`supabase/console2.sql`, `site_release_live`): the tag,
  the commit live, its train's title and units, live from now; never fails
  a ship, and needs no Vercel token. `--backfill [RELEASE_OUT]` writes every
  train whose `result` is `live`, each at the time its result was written,
  with the commit main took for it. The owner's console reads it on
  `/admin#site` ([account](account.md)). Prove: `tools/release/release_live.sh
  --backfill`, then `curl -s -X POST "$SUPABASE_URL/rest/v1/rpc/site_releases_list"
  -H "apikey: $SUPABASE_SECRET_KEY" -H "Authorization: Bearer $SUPABASE_SECRET_KEY"
  -H 'content-type: application/json' -d '{"p_limit":3}'` lists the latest
  live first (rel-m295 at 35d44dbd47f2 on 2026-11-13).
- `the live smoke and its rollback` (`tools/release/live_smoke.sh`, fastship):
  `current [DOMAIN]` names the deployment brickworks.diy points at now
  (`vercel inspect`), which `ship.sh` asks before it promotes. `check ORIGIN`
  only reads: cache-busted GETs (the home page is the site's, `/app` names its
  `/b/<sha>/`, the gallery's first model with a picture has its page and
  picture, Talk where the build has `/talk.js`, else "no Talk on this build"),
  then a signed-out browser under heavy that sends nothing but GETs
  (`tools/web/live_smoke.mjs`: home at 1280 and 390, the model page's picture
  drawn, Talk, `/app` up to its first screen). Exit 0 passed, 1 failed (each
  reason said), 2 not checked. `guard DOMAIN PREVIOUS_URL TAG` checks the
  domain twice; failing both, it checks PREVIOUS_URL on its own URL and, when
  that passes, moves the domain back (`vercel rollback` for brickworks.diy,
  `vercel alias set` for any other alias), waits until the domain's `/app`
  names PREVIOUS's build, checks it there, writes a `TAG-rolled-back` row
  through `release_live.sh` for `/admin#site`, and says `live_smoke: rolled
  back ...`. Exit 0 passed, 3 rolled back and passing, 1 failed, 2 no verdict.
  Prove: `python3 tools/minitest.py tests/test_live_smoke.py` (stand-ins for
  vercel, curl, heavy and the check: no network), and on a throwaway alias,
  never brickworks.diy: a broken prebuilt preview on
  `brickworks-<name>.vercel.app`, `live_smoke.sh guard` it back to a good
  deployment (exit 3), then `vercel alias rm` and `vercel remove` that preview
  (bench/results/fastship-2026-11-23/smoke, 2026-11-23).
- `download page`: `web/download.html`, served at `/download`
  (tools/site.py copies every file in `web/`; the old `/download.html` 308s
  to `/download`), and its copies at /de/download, /fr/download and
  /es/download. Linux now, macOS and Windows once signed (the owner,
  2026-12-13; coming soon for all three from 2026-11-07); redesigned as the
  best download pages are (dlpage, 2026-12-19, the owner: "really ugly...
  detect the visitor's OS"). web/download.js reads /releases.json and
  offers a system a file only when its "offered" names it
  (`write_manifest` writes the latest release's systems; a list without
  it, every one before 0.20.0, offers none), and draws every part that
  depends on it, so the page keeps no `data-desktop` words and moves to
  macOS and Windows with that one file. All of it is drawn before the first
  paint (dlflash, 2026-12-20: a Linux visitor on a slow line saw Open the
  studio swap to Download for Linux a round trip later, and every other
  system's button jump down under the late `#why`): tools/site.py writes
  the list as of the build into each copy's `<script type="application/json"
  id="releases-built">` (`tools/offered.py download_page`: offered, the
  latest release with only the offered systems' files, and in a copy the
  words download.js says, in its language, as its deferred words.js comes
  after the paint), and the head runs download.js (render-blocking, beside
  site.css), whose MutationObserver draws the first screen once `#others` is
  parsed and the rest once the footer is, at the end of the parser's own
  task, before any frame (an inline script after `</main>` waited for
  site.css, and the frame the stylesheet allowed was often painted first);
  /releases.json is asked after `load` and draws again only for another
  latest or offered list (a release published since the deploy). Served raw
  from `web/` (`null` in the tag) it draws the studio first until
  /releases.json comes, as before. It tells the device at once (`guess`:
  user agent, platform, touch points: windows, macos, linux, linux-arm from
  navigator.platform, chromeos, phone, tablet, an iPad being a Mac with
  touch points; on `<html data-device data-chip>`), and refines it with
  `userAgentData.getHighEntropyValues(["architecture"])` (`refine`: the
  Mac's `chip` apple or intel, Linux on Arm), asked from the head so it is
  usually told before the first frame. The first screen (`.get`), beside the
  studio's picture: the eyebrow `#state` (Free · Linux now · macOS and
  Windows soon), the h1, one lede, then for an offered system one primary
  button, Download for it (`#offer-button`) to its first file (AppImage,
  dmg, installer), `#offer-meta` "Version X · kind · size" (".dmg for
  Apple silicon"), `#others` "Other files and systems" to `#systems`; for
  any other the studio (`#web-app`, into `/app`, `/app?lang=<code>` in a
  copy) and `#why`, a callout saying why (coming soon, signed, for that Mac
  or Windows; for computers, on a phone or a tablet; none for ChromeOS; not
  Arm), `#others` "Also for:" each offered system's card. `?os=` offers that
  system's file. Under it `#systems`, a card per system
  (`.platform[data-os]`: This computer on its own, what it needs, its files
  as `.cta.ghost.small.wide` links or Coming soon), and folded under them
  `#more`: First launch for each offered system (`[data-steps]`, the
  visitor's first; Linux's AppImage, .deb and tar.xz, `[data-has]`), the
  had fold, and every file's checksum command (sha256sum, shasum -a 256,
  PowerShell's Get-FileHash). What is new: the release's own lines (`data-highlights`), one to
  four short ones for the latest release in `web/releases.json` with their
  de/fr/es words (`tests/test_download_highlights.py`, polishC: without
  them 0.20.2's 70-word summary put the live page at 183 words). The
  header's Menu and the footer call it "Desktop app". The note under What
  is new says an installed copy keeps itself up to date (Help › Check for
  updates…, `[data-fed="yes"]`). Where the release offered has `"in_feed":
  false` (publish `--systems`), the view of a system it offers folds it instead under
  `details#had` "Have the desktop app already?" (`[data-fed="no"]`): 0.20.0
  and later keep themselves up to date, as they read their own system's
  entry in the signed feed (`Updates.for_system`; the live latest.json's
  `systems.linux` names the newest Linux release, its top stays 0.19.0),
  and one from before 0.20.0 is downloaded over (reds18, 12-18: the fold
  had said every earlier copy misses the release).
- `desktop claims, one list`: every other page that speaks of the desktop
  app (the 404 tile, home, Plans, Compare, the FAQ, the docs, and each
  language's copy) keeps words for each state, `<span data-desktop="none">`
  and `<span data-desktop="linux" hidden>`, `{{desktop none: … ;; linux: …}}`
  in docs-site's Markdown; tools/site.py (and docs_site's read_page) keeps
  the state web/releases.json's "offered" names and drops the rest
  (tools/offered.py), and stops when a page has no words for it. So the one
  releases.json commit moves them all. The web app, whose words are fixed
  at export, names brickworks.diy/download instead of "coming soon".

  ```sh
  python3 tools/offered.py          # offered: none | linux (web/releases.json)
  python3 tools/minitest.py tests/test_desktop_claims.py tests/test_coming_soon.py
  ```
  The test builds each state's words and fails on a clause saying the
  desktop app is coming soon for a system offered, or out for one not (the
  FAQ's structured answers too), a language copy missing a state, and runs
  tools/site.py to see no `data-desktop` or `{{desktop` left in what it built.
- `download page check`: `tools/web/download_check.mjs` serves `web/` with a
  CSP at least as strict as the site's, each page as tools/site.py builds
  it for the scenario's list (`tools/offered.py --state= --releases=`), with
  download.js and /releases.json each 700 ms late, and fails a main button
  (words, address, box) that changes after the first frame it is drawn in,
  read in a requestAnimationFrame loop from before the page's scripts
  (dlflash); a fourth list, "published since", builds the page with the
  committed list and serves every system published, as after a release
  since the deploy, and the page must end offering it. It loads the
  page as ten browsers through the DevTools protocol (user agent,
  navigator.platform, the client hints and their architecture, or none for
  Safari; touch points): Windows, a Mac with Apple silicon, one with Intel,
  Safari on a Mac, Linux, Linux on Arm, a Chromebook, an iPhone, an iPad
  (a Mac with touch) and an Android phone. Locally four lists: as
  committed (Linux), all published (the committed latest plus a made-up
  macOS dmg and zip and Windows installer and zip, in the feed; or
  `--manifest=FILE`), published since (built as committed, served all
  published) and none offered (the last two Linux, a Mac, Android only). A
  system offered: one primary button, Download for it, to its first file
  (AppImage, dmg, installer), its line "Version X · kind · size" with the
  Mac's chip where told ("for Apple silicon", "for Intel", none from
  Safari), "Other files and systems" to `#systems`, First launch and All
  files and checksums to open, the update note the list's `in_feed` asks
  for (out of the feed's top: "0.20.0 and later keep themselves up to date"
  and "download this one over it" only in the fold `details#had` "Have the
  desktop app already?", never in a first visit's text: uxaudit14 #8), and
  nothing past the edge opened at its width or 390. Any other: one primary
  Open the studio to `/app` and `#why` saying why (coming soon, signed, for
  that Mac or Windows; for computers on a phone or tablet; none for
  ChromeOS; not Arm), every offered system one press away (`#others` to its
  card). Every browser: the eyebrow "Free · X now · Y soon" (or all three,
  or Coming soon), the lede's "every part is in it, so it builds offline",
  each system's card (`.platform[data-os]`) marked This computer only for
  its own, an offered one's files each a link, any other Coming soon, and
  what it needs. Anywhere: no file or button of a system not offered,
  nothing asked of GitHub, at most 150 words, nothing past the edge at its
  width, 1280 or 390, no console error (a failed resource named by its
  address); then every link answers (a GitHub file only on a deployment). Locally it serves each page with the site's policy and its
  inline scripts' hashes, as deploy.sh does, and answers the site's notice
  (`?op=notice`). As served (`--url=`), what is offered is the deployment's
  own /releases.json, which the page is held to (until reds18 it was
  guessed from the page, and a Mac's view, Linux a click away, failed its
  true eyebrow and links). And the gallery (below).

  ```sh
  node tools/web/download_check.mjs --shots=shots   # <list>-<browser>-<width>-<light|dark|opened>.png
  node tools/web/download_check.mjs --width=1440 --shots=shots   # a computer at 1440
  node tools/web/download_check.mjs --manifest=.claude/worktrees/desk-0.20.0/dist/0.20.0/releases.json
  VERCEL_BYPASS=$VERCEL_BYPASS node tools/web/download_check.mjs --url=<deployment>/download
  ```
- `coming soon check`: `tools/web/coming_soon_check.mjs` puts the site
  together (tools/site.py) and serves it at the host's addresses (or takes
  `--url=` a deployment, its pages listed from this checkout's build), then
  every page, 151 on 2026-11-07 (79 English with the docs, 24 each in
  German, French and Spanish), and every script each loads and imports:
  as sent, no link, button or form to an installer (.deb, .dmg, .exe, .msi,
  .AppImage, a system's .zip or .tar.xz), the releases repository's
  releases or files, or /releases.json, no JSON-LD downloadUrl, and no
  script that names any of them; as drawn in a browser, the same of every
  link and button, and none saying Download (in any of the four languages)
  to /download or beside a system. /download alone (since 2026-12-13) may
  link the packages of each system the served /releases.json offers (read
  before both passes; Linux since 0.20.0, macOS and Windows once a release
  offers them, dlpage 12-19) and its release, and load web/download.js,
  never a file or button of a system the list does not offer. Then
  /download in each language at 390 and 1280: its heading the language's
  "Brickworks for the desktop", its one primary button, as the list offers
  Linux or not, the language's Download for Linux to the AppImage or "Open
  the studio" to `/app` (with `?lang=`), no file or button of a system not
  offered, nothing asked of GitHub, nothing past the edge, no console
  error. `--static` is the first pass
  alone (tests/test_coming_soon.py runs it, and a made-up site with each
  way of offering one, which it must fail); `--shots=DIR` writes /download
  and / at 390 and 1280, light and dark. `flows_for: every page` in it
  names it for a change to any page (tools/release/flows_for.py), and
  preview_checks.sh runs it as `coming_soon`.

  ```sh
  node tools/web/coming_soon_check.mjs --static
  node tools/web/coming_soon_check.mjs --shots=shots/coming-soon
  VERCEL_BYPASS=$VERCEL_BYPASS node tools/web/coming_soon_check.mjs --url=<deployment>
  ```

  Proves it when: `coming_soon: no page offers a macOS or Windows build, and
  none but /download any installer`, exit 0. On pre261 (3f13e35f) it
  said 478 problems: the footer's Download on every page, the download
  page's GitHub links, the changelog's On GitHub, the home page's JSON-LD
  downloadUrl and web/download.js reaching for releases.json.
- `open a model by double-click`: `TabSession.given_file()` is the first
  bare argument that is an existing .ldr, .mpd, .io, .lxf or .lxfml file,
  as each system hands a double-clicked model over (Exec=brickworks %f, the
  installer's `"%1"`, the openFiles event Godot puts in the arguments on a
  Mac); `Main._open_given` opens it (`ModelFilePicker.read` turns Studio's
  and LDD's into LDraw). A window that is up takes it from a second start
  (DeskHandoff, `a second open goes to the window up` in model-io.md). With none up the start takes back the session the person
  left, as a plain start does (`TabSession.opened_new` is New window only),
  brings back its tabs, and opens the file in a tab beside them: over the
  tab shown only when that is nobody's work, and a tab already bound to the
  file is shown instead (deskreopen; 0.20.0 took a new session and the last
  one's unsaved work was never offered again, desktopwalk2 L1). The viewer's
  Open in Brickworks with no studio up does the same (`open_another(then,
  false)`, `Main._copy_beside`). It says `opened <path>: N parts` on stderr
  and in the log, or `could not open`. `src/dev/given_file_probe.gd` runs
  the editor build on each kind with `--out=` and on a file that is not a
  model:

  ```sh
  godot --headless --path . --script src/dev/given_file_probe.gd
  ```

  Proves it when: each kind says it opened N parts, N > 0, and the file
  written back holds N; the garbled one says it could not open; it ends
  `given_file: each kind opens as a double-click gives it`.
- `a file opened with the app closed keeps the work left` (deskreopen):
  `tools/release/reopen_check.py` starts the app for real, headless, again
  and again in a clean home, driven over its MCP port, each start stopped
  with SIGKILL once its work is written: unsaved bricks, then a start given
  `My first house.ldr` with a brick added, then a plain start; and in a home
  of its own `Red car.ldr` given and not edited, then a plain start. It reads
  the tabs each start keeps (tabs.json, the autosave, the journals). The
  release smoke runs it on each Linux package (`release.reopens`), each run
  on a free port of its own: desktop.sh smokes the tar.xz and the AppImage
  at once, and 0.20.1's first build, both on port 8797, failed L1, L2 and
  case 7 because each run drove the other's app. A start refuses a port
  another program answers on and waits until its own process listens there
  (`listens`, from /proc); a run that stops without its verdict line fails
  the smoke.

  ```sh
  heavy python3 tools/release/reopen_check.py --source=. --out=/tmp/reopen --port=16940
  python3 tools/release.py smoke PACKAGE   # its "reopen:" lines
  ```

  Proves it when: the unsaved bricks are in a tab after the file's start
  (L1), My first house comes back called so, bound, 72 parts, unsaved, Red
  car called Red car with its 61 parts, no tab is a hash, a "2" or an empty
  Untitled, and it ends `reopen_check: all passed`. On 0.20.0 (955a764) the
  L1 check and the Red car checks fail. Case 8 (deskfloor): `Lighthouse.ldr`,
  headed "Author: Brickworks", given alone and not edited is its autosave byte
  for byte, comes back with no dot, and a brick added after that start is the
  file with that line put in, every file line kept in order; on 1cfc4e189 its
  autosave and its dot fail.
- `a start that stopped is passed over` (desktop): a window marks its
  session `starting` as it takes it (`TabSession._hold`), and the mark goes
  once its start is on the screen (`TabSession.started` from
  `Main._mark_shown`); a clean close takes the hold away (`release`). The
  next window's `_claim_here` passes over the newest free session when its
  hold was left by a window that has gone with the mark beside it
  (`stopped_starting`): a new session instead, the old one kept and named in
  `TabSession.passed_over`, and `Main._say_passed_over` puts it in the bell
  (`passed_over_words`, the first tab's title) with Try again, a window of
  its own on that session (`--session=`). The desktop's answer to the web's
  stop screen and its Start without reopening your last model.

  ```sh
  tools/probe.sh stopped_start_probe
  ```

  Proves it when: the session that stopped while starting is passed over
  for a new one, left as it was and named; one that stopped once up and one
  closed cleanly are taken back; it ends `stopped_start: a start that
  stopped is passed over once, and said`.
- `open a model dropped on the window`: Main connects the window's
  `files_dropped` to `ModelBar.open_dropped`, which takes the first .ldr,
  .mpd, .io, .lxf or .lxfml of the drop (`TabSession.MODEL_FILES`), reads it
  with `ModelFilePicker.read` and opens it as From a file does
  (`_open_file_text`: the open model's question, a tab of its own, the same
  words); anything else dropped is left alone (Render's .hdr). Desktop and
  web (a browser hands a dropped file over the same way). The way "a model
  file dropped on the window" in `src/dev/empty_open_probe.gd` drops each of
  its files beside an .hdr:

  ```sh
  tools/probe.sh empty_open_probe
  ```

  Proves it when: that way's cases pass as From a file's do (the empty file
  in a tab of its own, the garbled, unknown and zero-byte ones leaving the
  house's tab alone, said).
- `the window opens where it was left` (desktop packages, `WindowPlace`,
  src/ui/window_place.gd): as a package's window quits, however it quits
  (`Main._exit_tree`), its size and place, or that it was maximised or full
  screen, go into graphics.cfg's `[display]` (`window/size/*`), the
  project-settings override Godot reads before it makes the window, so the
  next start is made there and never jumps; one left on a screen that is
  gone is brought onto the main one. A start's log says `window: WxH at
  X,Y, windowed`. Only an export template's run (`OS.has_feature
  ("template")`): probes and the editor open at the project's size.
  `GraphicsMode.choose` keeps the file's other keys. release.yml's Windows
  job moves the window, closes it and reads the next start's line.
- `the Mac's menu bar` (macOS, `Shell._mac_menus`): a second into the
  start, a `MenuBar` with `prefer_global_menu` holds File, Edit, View,
  Build and Tools filled by the same `_fill` (Help's rows go into the
  system's Help menu, `system_menu_id`), each row's key shown with Command
  (`_show_key` turns Godot's Cmd-or-Ctrl mask into Meta on a Mac: the Mac's
  menus know no Cmd-or-Ctrl, and 0.20.90's showed Cmd+N as a plain N); a
  row chosen there runs as the window's (`_on_id`), greyed and ticked on
  open (`_refresh`); the bar's own shortcuts are off
  (`set_disable_shortcuts`), and a key a row shows reaches the window as a
  key press (Godot's menu delegate), so the keys stay Main's and nothing
  runs twice. Quit and About are the
  app menu's own, About Brickworks being the app's About
  (`NOTIFICATION_WM_ABOUT`). Full screen is the Mac's Control-Command-F
  there (`Shell.MAC_FULL_SCREEN`, in `handle_key` before Command-F's Find,
  and on View's row), F11 being the Mac's Show Desktop. The window's log
  says what the bar holds, read back from the system's menus ("the Mac's
  menu bar: File 18 (New model Command+N), ..."), which release.yml reads on
  both Macs; nothing on a runner can look at or click the bar itself.
- `desktop crash report` (desktop): a person's window keeps a mark in
  `user://crash/running-<token>.json` from `Main._ready` (`CrashReport.begin`,
  not a headless, driven or script run), says it every minute and takes it
  away in `_exit_tree` (`end`). The next start, 4 s after its start is on
  the screen (`Main._mark_shown`), finds the marks of runs gone
  (`left_behind`: /proc says, else 3 minutes unsaid), reads the newest's log
  in `user://logs/` by its `crash mark <token>` line and sends one report to
  `/api/plans?op=crash` (`send`, `report_of`): the crash handler's line and
  backtrace where there is one (a debug build: the release templates have no
  crash handler, so a downloaded app's crash says "Brickworks stopped
  without quitting", while starting or not), the 40 lines before, build,
  system, GPU and stage, the home folder, user name, app folder, addresses,
  tokens and quoted names taken out (`plain`; api/_crash.js takes /home/NAME
  out again). Not a run the machine restarted under (another boot id) or
  whose login session ended (another XDG_SESSION_ID). project.godot's
  `run/flush_stdout_on_print` puts every line in the log as it is printed:
  without it a release build's log ended at its last error. Nothing from
  a check (`Outside.held`, or `BRICKWORKS_CHECK=1`, which release.py's
  `clean_env` sets for every smoke) unless it asked
  (`BRICKWORKS_CRASH_CHECK=1`, sent as a test to `BRICKWORKS_API`'s
  stand-in); nothing with Settings, Updates, Send crash reports off. The
  report's lines are each said once (`said_once`): an engine error with its
  `at:` line is one, said again is left out (desktopwalk's 40 lines were one
  popup's disconnect errors). The person is told in one bell line
  (`CrashReport.tell`, Notices `crash_told`, from `Main._tell_crash`):
  "Brickworks closed unexpectedly last time", with what the report holds and
  Settings at Updates; with reports off, the line alone. desktopwalk's start
  after a forced stop said nothing (12-15). The log is the window's own
  file, `user://logs/brickworks-<began>-<pid>.log` (`src/boot/window_log.gd`
  WindowLog): the engine's one godot.log is off
  (`debug/file_logging/enable_file_logging.pc=false`), since every start
  copied it aside and truncated it under the window already writing it (a
  second start's hand-off left a run of NULs in the Macs' window logs, its
  mark in the copy; deskreds, 12-15). Lines are held from BrickworksLoop's
  start and written once Main knows the start stays (`keep`, right after
  DeskHandoff); a start that hands over, a headless run, a picture and a
  probe write no file. The newest 10 are kept, an older one written within
  a day too (a window still up). Two starts of a light release export
  (`bench/results/deskreds-2026-12-15/scripts/twostarts.sh`, heavy + gpu, a
  private Xvfb, strace on the second): before, godot.log held 1230 NUL
  bytes; after, one file, 0 NUL, and the second start wrote only its inbox
  request and the engine's shader and pipeline caches. Each step of a
  window's start is named in its log before it runs, written at once
  (`WindowLog.step`, lines `start: WHAT, N ms`): the recent lines' logger,
  the look, the window's hooks, the view's settings, the renderer, the
  catalogue, parts made here, the studio, the hand-off inbox, the work left
  here, the baseplate, shown, the tabs, the given file read, waiting and
  laid, a compile on a worker (`Later.script_in_background`), the search's
  and the figures' indexes, frames 1-3, 10, 20, 50 and each 100th drawn,
  until ten frames after the model is back (`Main._step_drawn`,
  `steps_end`; 120 at most). Windows' first double-click of 0.20.0 and
  0.20.1 died with heap corruption (0xc0000374, ntdll) and its log ended at
  the graphics line (winstart, 12-16): the next real Windows run's failure
  shows the last steps (release.py `windows_state` prints the log's tail).

  ```sh
  heavy gpu bash bench/results/winstart-2026-12-16/scripts/steps_log.sh "$PWD" OUT
  ```

  Proves it when: a windowed start in a fresh home given `my models/car
  one.ldr` has, read from outside while it runs, 8 steps by "the studio",
  the steps through "the given file laid" before its "opened … 61 parts",
  and "started: frame 11 drawn" last; killed with SIGKILL, the file still
  holds every one (29 on this box, 12-16).

  ```sh
  tools/probe.sh crash_report_probe
  ```

  Proves it when: the report says "Program crashed with signal 11", its
  stack and 40 lines hold none of ada-lovelace, Ada Lovelace, the email, the
  token or the quoted name; a run gone with no crash line is told as
  stopped without quitting (while starting or not), unless another boot or
  session; an engine error said 24 times is said once; one POST reaches the
  stand-in, a second send in the start sends nothing; the bell has one
  `crash_told` line with Settings; off sends nothing and still tells the line
  alone; a check sends and says nothing; it ends `ALL OK`. On a package:
  start it in a clean HOME with BRICKWORKS_API at a stand-in, `kill -SEGV`
  it, start it again: the stand-in hears one report, "Brickworks stopped
  without quitting", its lines from the log, with no home path or user name
  in it (bench/results/desktopparity-2026-12-14/crash_repro.py).
- `brickworks.diy links open in the app` (desktop, Linux packages): the
  menu entry is `Exec=brickworks %u` with `x-scheme-handler/brickworks`
  among its types (`release.desktop_entry`), so `xdg-open
  brickworks://brickworks.diy/m/ID` starts the app with the link as a bare
  argument; `AppLink` turns it into the web page's arguments (/m/ID
  `--view=ID`, /m/ID/steps `--build`, /m/ID/v/N `--v=N`, /library/ID
  `--library=ID`, /app?copy=ID... by `AppLink.KEYS` alone) and
  `Main._argument` reads them with its own; /app?model=user://models/NAME.ldr,
  a saved model of this computer's (the profile's In your studio card), is
  read apart (`AppLink.saved_model_of`) and opened first beside the work left
  (`Main._asked_first`; `open_first_probe` link, handed). A page the app has nothing for
  opens in the browser (`AppLink.page`). A file's file:// address is its
  path (`TabSession.file_of`). The site's side: a page the desktop app
  opens in the browser carries `?app=desktop` (`Outside.marked`, a person's
  run only, so a probe's `Outside.opened` is as before), and only where a
  brickworks: link reaches the app (`DesktopEntry.answers_links`: `xdg-mime
  query default x-scheme-handler/brickworks` names `dev.brickworks.app.desktop`;
  on a Mac, a package's app, whose Info.plist has `CFBundleURLTypes`
  brickworks (`release.declare_types`; Launch Services hands the link to the
  engine as `--uri="brickworks://..."`, which `AppLink.given` reads, and a
  second one, the app up, as a new start's that hands it over); on Windows,
  `reg query HKCU\Software\Classes\brickworks\shell\open\command` opens this
  very Brickworks.exe (`DesktopEntry.windows_handler`; brickworks.nsi writes
  the key with `URL Protocol`, its uninstaller takes it while it still names
  that copy; the zip writes none). `readback` fails a disk image with no
  links in its Info.plist and an installer that does not register them;
  release.yml opens `brickworks://brickworks.diy/app` on each, twice, the
  second handed to the window up (deskmacwin, 12-19)):
  desktopwalk's .tar.xz marked the browser with nothing to answer, and its
  Open the studio dead-ended on "Opening in the desktop app…" (12-15). The
  AppImage and the .tar.xz add themselves to the menu (`DesktopEntry`,
  src/boot/desktop_entry.gd): the package carries share/applications, the
  icons and the MIME types (`release.desktop_files`, the .tar.xz beside the
  program, the AppImage inside), and `--install-desktop` (run by
  `BrickworksLoop` with no studio; `--headless` keeps the window away) copies
  them into ~/.local/share with `Exec="<the AppImage, or the .tar.xz's
  launcher beside the program>" %u` (`DesktopEntry.command`: the .tar.xz
  carries `brickworks`, release.py `tar_launcher`, HAND_OFF_SH then the
  program, so a second open from its entry is handed over; `inspect_tar`
  fails a .tar.xz without it, tests/test_launcher_handoff.py plays it),
  then runs update-mime-database and update-desktop-database;
  `--remove-desktop` takes them out. A person's start of either offers it in
  the bell until it is answered (`Main._offer_menu`, "Add Brickworks to your
  apps menu?", Add it or Not now; only an answer writes
  `user://desktop_entry_offered`, `DesktopEntry.offered`: 0.20.0 wrote it as
  it posted, desktopwalk2 L4), and Settings › General's `settings_apps_menu`
  (Add to apps menu, `ControlsDialog._apps_menu_row`) adds it any time. At
  each start an entry naming an AppImage gone or another AppImage, or the
  .tar.xz's program rather than its launcher, is pointed at this copy
  (`DesktopEntry.follow`; never a .deb's run). Each package's share carries
  `thumbnailers/dev.brickworks.app.thumbnailer` (release.py `desktop_files`),
  and Add to apps menu writes it into ~/.local/share/thumbnailers with
  `TryExec` the copy and `Exec="<copy>" --thumbnail %i %o %s`
  (`DesktopEntry.thumbnailer_for`); the launcher's `THUMBNAIL_SH` draws it
  headless from a data folder made and removed for the run. Never where a
  system data folder has the .deb's (`system_thumbnailer`: the person's is
  read first and would stand in front of it); `follow` re-points it with a
  moved AppImage and adds it to an entry made before 0.20.5
  (`follow_thumbnailer`); `--remove-desktop` takes it away (desktopwalk2 L4).
  GNOME's factory runs thumbnailers in a bwrap holding /usr and nothing of a
  home (libgnome-desktop add_bwrap), so in GNOME's Files it draws nothing;
  tumbler, Caja and PCManFM run it as it is. `apps_menu_probe` (headless)
  proves all of it with `DesktopEntry.share_for_probe`.
  `release.py smoke` of an AppImage or .tar.xz runs `menu_linux`: the entry,
  valid, Exec the program, its icon and types, xdg-mime naming it for the
  links and .ldr, a model opened by `gio launch` of the entry under Xvfb, from
  the .tar.xz's entry a second model handed to that window within
  `HANDED_IN_S` with one window up, and `--remove-desktop` leaving nothing. web/notice.js,
  which every page but an embed's card asks for, then loads
  web/desktop-links.js (never web/theme.js: an embed's card runs it whole,
  tests/test_embed_script_budget.py), which keeps it as `brickworks.desktop`,
  drops it from the address, and in that browser alone sends a press on a link
  into the studio (/app...) to `brickworks://brickworks.diy/app...` in a
  hidden frame, the page left as it was, with a toast "Opening in the
  desktop app…" and Open it here instead (the web's studio, and the browser
  forgets the app). Every other browser's link is the web's, untouched. In
  that browser a model's page also offers **Open in the desktop app**
  (`button[data-desktop-open]`, a ghost beside its acts, asking
  `brickworks://brickworks.diy/m/ID`); `tools/web/desktop_link_flow.mjs` part 4
  proves it on the design stand-in's page at 1440 and 390, and its absence
  elsewhere. A link sent in a chat opens the browser on Linux (uxaudit14 #3),
  so the app has **File › Open a link…** (`open_link`, desktop only,
  `Main.open_link_asked`): a NameQuestion whose field holds the clipboard's
  link when it has one, refusing anything but ours (`AppLink.refusal`), opened
  as a handed link is (`Main._take_handed`: a shared model in a tab of its own).
  app_link_probe's 8. proves the menu row and the rule; a light Linux build's
  windowed walk (bench/results/siteB-2026-12-16/desk/) proves the press.

  ```sh
  tools/probe.sh app_link_probe
  env -u PARTS_URL -u SUPABASE_URL heavy node tools/web/desktop_link_flow.mjs --url=http://127.0.0.1:PORT --out=DIR
  ```

  Proves it when: every spelling of a link names the same page, each page
  its arguments, --out/--model/--mcp/--script/--ask are never taken, other
  sites are no link, a page stays unmarked with no handler of the links and
  the handler is the app's entry only when xdg-mime names it, and it ends
  `ALL OK`. On a package, `tools/release.py smoke FILE.AppImage` or
  `FILE.tar.xz` prints `--install-desktop adds it to the menu, starting ...`,
  `...x-scheme-handler/brickworks opens in dev.brickworks.app.desktop`,
  `...and started from it, opens car one.ldr: N parts` and `--remove-desktop
  takes it out of the menu again`. On a package: the entry
  registered in a clean XDG_DATA_HOME, `xdg-mime query default
  x-scheme-handler/brickworks` names it and `gio open` of a link starts the
  app, whose log says `opened by a link: --view=ID`.
- `sign-in from another window` (desktop): a signed-out window reads the
  session file every 1.5 s (`Account._look_elsewhere`, on the web the site's
  other tabs) and takes up a sign-in another window wrote, with no restart.

  ```sh
  tools/probe.sh account_elsewhere_probe
  ```

  The age question is the person's, shared by every window: a window that
  answers it says so in the kept session (`age_answered`, its user id;
  `Account._say_age_answered`, carried by `_keep`), and a window still
  asking it sees that at its next look and asks `/api/account` once again
  (`_age_answered_elsewhere`), closing the question when the deployment says
  it is answered. desktopwalk's second window had asked in the same second
  as the first's sign-in and put the question up again (12-15).

  Proves it when: the window is signed in as the other window's account
  within 4 s, one whose file holds no session stays signed out; window 1's
  answer (to a stand-in on 16901) closes window 2's question within 3 s after
  one `GET /api/account`, and no request follows; `ALL OK`.
- `viewer's Open in Brickworks` (desktop, `--view=ID`): `Main._open_copy`
  starts the app again with `--new-session --copy=ID` (and `--v=N` for an
  older version) through `TabSession.open_another`, then the viewer quits;
  nothing opens in the browser.

  ```sh
  tools/probe.sh viewer_copy_probe
  ```

  Proves it when: for the newest and an older version a real process
  starts with those arguments (read from /proc), nothing is opened in the
  browser, and it ends `ALL OK`.
- `outside probe`: nothing a probe or a check does opens on the owner's
  desktop (noopen, 2026-10-29). Every link and Show in folder goes through
  `Outside` (src/ui/outside.gd), held in any script's run or with
  `BRICKWORKS_OPEN_NOTHING`; `tests/test_outside.py` fails a direct call;
  `tools/probe.sh` stubs the desktop's openers and fails a run that reached
  one. `src/dev/outside_probe.gd` presses the share panel's Open, Help's
  Website and Documentation, and the status bar's Show in folder after
  File, Export, LDraw.

  ```sh
  tools/probe.sh outside_probe
  ```

  Proves it when: every line is `ok`, each opener keeps exactly its address
  (`https://brickworks.diy/m/outside-probe-model`, `https://brickworks.diy`,
  the docs page) or the exported .ldr's path in `Outside.opened`, it ends
  `outside probe: all checks passed`, and probe.sh prints no `asked the
  desktop to open` lines.
- `liveguard probe`: no probe, check or agent's run reaches the live site's
  API by default (liveguard, 2026-12-12: two probes run without
  `BRICKWORKS_API` made accounts on brickworks.diy). `Deployment.api_base()`
  gives a run that is not the person's own app (`Outside.held`: a script's
  main loop, `BRICKWORKS_OPEN_NOTHING`, `CLAUDECODE`) `Deployment.REFUSED`,
  `http://127.0.0.1:9`, and prints `probe: the live site is refused; set
  BRICKWORKS_API` once; `BRICKWORKS_ALLOW_LIVE=1` lets it ask brickworks.diy.
  Such a run's start question asks nobody: it is over at once with this
  machine's stand-in for the live site's answer (`Deployment._stand_in`:
  `.env`'s `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and `PARTS_URL`), so the
  452 suite probes that read accounts from brickworks.diy's answer still sign
  a throwaway in and still meet the signed-out door.
  The shipped app (the project's main loop, `BrickworksLoop`, nothing set)
  still asks brickworks.diy. `src/dev/liveguard_app.tscn` is the person's
  kind of run the probe starts: that main loop on a scene that prints the
  base and quits. `tools/mcp_check.py`'s gallery checks need `BRICKWORKS_API`
  or `BRICKWORKS_ALLOW_LIVE=1` (release.py's package smoke gives it) and
  say they were not asked otherwise.

  ```sh
  tools/probe.sh liveguard_probe
  ```

  Proves it when: 9 `PASS` lines, the person's app `asks
  https://brickworks.diy and says nothing`, the script's run `says so once for
  three asks`, it ends `liveguard: every check passed`. No line asks the network.
- `flows refuse the live site`: `tools/web/live_guard.mjs`, imported first
  by browser.mjs and session.mjs (so by every flow that opens a browser or
  signs in) and by the checks that can be pointed anywhere (canary_check,
  list_load, search_score, seo_audit, seo_check, start_abba): an argument
  naming an address on brickworks.diy exits 2 before anything is made, node's
  own fetch of it is rejected, and every Chromium started with `SOFTWARE`
  resolves its hosts to nothing (merged into one `--host-resolver-rules` with
  `NO_PROVIDERS` and a flow's own: Chromium keeps only the last); WebKit
  contexts abort them by a route. Said once: `flow: the live site is refused;
  pass --live`. A route a flow answers itself (docs_shots_flow's site at
  brickworks.diy's address) still answers. The release's live checks pass
  `--live`: `preview_checks.sh --live ORIGIN ...` gives it to every check
  (ship.sh's `_stale`, `_live` and `_live2` runs, live_ab.sh's L side),
  `personstart_live` has its own, and live_smoke.sh gives it to
  live_smoke.mjs. library_flow's old `--live` is `--whole-library`.
  A local relay (`tools/web/relay_server.mjs`) runs the real functions on the
  live database, so it writes only when started `--live-db`: without it any
  function asked anything but GET, HEAD or OPTIONS answers 403 and the relay
  says why once. Started `--live-db` with no `UNLISTED_OWNER_EMAIL` at
  resend.dev, its links made with no account belong to an account of its own
  (`delivered+bw-relaylinks-…@resend.dev`, test models), deleted at its end
  and by the next relay's start if it was killed (2026-12-12: a first_build run
  on a relay left /m/SJyGdQQ56K up under the production links' account). The
  scripts that write pass it (relay_probe.sh, recipient_run.sh,
  unlisted_run.sh, oc_native_flow, buildparty_flow, realset.py, busy_tab.py).
  `tools/web/take_down.mjs ID` takes a link made with no account down by its
  own takedown (api/share.js takeUnlistedDown, what /admin runs), and
  first_build_flow takes down the link its signed-out Share made at its end, on
  an error and when stopped (`takenDownAtEnd`): on a preview, which has no
  `UNLISTED_OWNER_EMAIL`, it lands in the production links' account.
  `python3 tools/minitest.py tests/test_relay_live_db.py` (2 passed).

  ```sh
  python3 tools/minitest.py tests/test_live_guard.py
  ```

  Proves it when: 3 passed. Nothing in it asks the network: fetches go to a
  stand-in, and the browser's page is port 16650 of the live host
  (`ERR_NAME_NOT_RESOLVED`).
- `the desktop app updates itself` (docs/UPDATES.md): `Updater`
  (src/net/updater.gd) asks once a day, 8 s after the model is back, for
  `releases/latest/download/latest.json` on Xaxis/brickworks-releases; in
  Settings, Updates, Automatic (the default) downloads the newer version
  beside the install (`.brickworks-update/<version>/`), checks its size and
  SHA-256, makes it ready (the AppImage; the tar.xz and a Windows zip
  copy's zip unpacked; the DMG's app copied out; the Windows installer as
  it is; the .deb as it is, in the app's own data), and puts it in as the
  app quits (a .deb's copy waits for Update and restart, since apt asks for
  a password); Ask first says it is
  out; Off asks nothing until Help does. A test server takes GitHub's place
  only by `BRICKWORKS_UPDATE_URL`, set by hand (plain HTTP only on
  127.0.0.1). `--update=check|fetch|install|reinstall|restart` drives it from
  a command line and prints `update: <mode>: <what it says>`.
- `the signed update manifest`: `Updates` (src/net/updates.gd) believes
  latest.json only under an RSA/SHA-256 signature by one of the two keys it
  carries (their private halves only in `.env`: `UPDATE_SIGN_KEY`,
  `UPDATE_SIGN_KEY_BACKUP`), then refuses a manifest not Brickworks', a
  version not newer, a file with no size or SHA-256, plain HTTP, and any
  address or redirect off github.com, objects.githubusercontent.com,
  release-assets.githubusercontent.com and brickworks.diy, matched whole
  (`github.com.example.net`, `evilgithub.com` and `//host` redirects are
  refused). `tools/release.py publish --draft` signs it with both keys and uploads it
  with the packages, and refuses one that lacks a kind a copy updates from
  (`missing_update_kinds`: AppImage, tar.xz, .deb, DMG, installer);
  `tools/release.py latest --check FILE` reads one as the app would.
- `update notice`: "Brickworks 0.17.0 is out" (or "is ready") as a line of
  the bell's list (Notices, since the studio's frame keeps the strip over the
  model down), the release notes' first 140 letters under it (reds5), and
  Update and restart; the strip itself (UpdateNotice: What's new, Update and
  restart, Later) shows only where there is no frame. `updater_probe` opens
  the bell's list and reads the line. Where the copy cannot write its
  install, the button reads Download and opens brickworks.diy/download; a
  copy installed from the .deb (in /usr/lib/brickworks) is never swapped:
  Update and restart runs `pkexec /usr/bin/apt-get install -y` on the
  checked .deb, and with no pkexec or the password refused says which and
  offers Show the file; a Mac app run from Downloads or a disk image reads
  Move to Applications and update.
- `check for updates reinstall and restart`: Help, Check for updates…
  ("You're up to date (0.16.0)" or what is new), Reinstall Brickworks…
  (this same version downloaded again, checked the same way) and Restart
  Brickworks, desktop only (src/ui/update_dialog.gd, Shell DESKTOP_ONLY).
  Every restart writes the working model first and comes back in the same
  session (`--session=`), on the same model.
- `update helper`: `src/net/update_helper.sh` (Linux, macOS) and `.ps1`
  (Windows), written to `user://updates/` and run as the app quits: waits
  for it to end, swaps the folder, .app or AppImage by renames (for a copy
  with `Uninstall Brickworks.exe` beside it, moves the folder aside and runs
  the new `setup.exe /VERYSILENT /D=<folder>`; for a .deb's copy, which apt
  has already updated, only restarts), asks the new copy `--about`, starts
  it and waits for it to say its window is up, and puts the old copy back
  (started with `--update-failed=`) when it cannot.
- `updater probe`: `src/dev/updater_probe.gd` signs a release with a key of
  its own, serves it with `tools/update_check.py serve`, and drives the real
  scene through every refusal, the notice, the download and the hand-over.
- `update check`: `tools/update_check.py` builds two versions with a small
  library (`packages`), serves them, and drives real packages through every
  refusal and a real install, restart, reinstall, install on quit and put
  back; `lay` and `run --laid` do it on a runner that has no key.

## How to reach it

```sh
godot --headless --path . -- --about        # from source
python3 tools/release.py version            # do VERSION, project.godot and CHANGELOG agree?
python3 tools/release.py build linux        # or mac, windows; all three by default
tools/release/desktop.sh 0.2.0 --plan        # all three from one commit, built, checked and smoked
tools/release/desktop.sh nightly --ref=REF   # the night's run by hand; status: tools/release/desktop.sh status
systemctl --user start brickworks-desktop-nightly.service   # the timer's own run (env file for --plan)
python3 tools/release.py readback dist/<version>   # the macOS packages judged from their read-back
python3 tools/release.py readback dist/<version> --system=windows   # the installer decoded, never run
tools/release/real_systems.sh <version>      # what the real-Mac/Windows run would do (--go: the lead)
python3 tools/release.py inspect            # read dist/<version>/ back
tools/probe.sh about_credits_probe -- --shots=DIR   # Help, About, and the licences in full
godot --headless --path . --script res://tools/release_notices.gd -- OUT   # the packages' THIRD-PARTY-NOTICES.txt
python3 tools/release.py smoke dist/0.1.0/Brickworks-0.1.0-linux-x86_64.tar.xz --window
python3 tools/release.py best-reference     # the editor's Best of the car, smoke's reference
python3 tools/release.py manifest --local --out=/tmp/releases.json
node tools/web/download_check.mjs --shots=shots   # Linux offered, macOS and Windows coming signed (2026-12-13)
python3 tools/release.py publish --draft --tag=v0.0.0-upload-test --target=main --no-manifest
gh workflow run release.yml -R Xaxis/brickworks-releases -f tag=v0.1.0
tools/release/releases_repo.sh --dir=<scratch>      # a dry run: about 5 GB downloaded
tools/release/release_links.sh                      # this checkout's web/releases.json
godot --headless --path . --thumbnail "$PWD/models/car.ldr" /tmp/car.png 256   # a model's picture
python3 tools/release/thumbnail_check.py dist/<version>/Brickworks-<version>-linux-amd64.deb --out=DIR --trace
tools/probe.sh thumbs_probe && PROBE_SIZE=1280x720 tools/probe.sh thumbs_probe
tools/release/train.sh status                       # each release staged: its step, checks, what is live
tools/probe.sh updater_probe                        # the updater on the real scene, against a local server
python3 tools/minitest.py tests/test_updates.py     # signing, the helper's swaps and put-backs
python3 tools/update_check.py packages --versions=0.90.0,0.91.0 --out=DIR linux   # ~small test packages
python3 tools/update_check.py run --old DIR/0.90.0/Brickworks-0.90.0-linux-x86_64.AppImage --new DIR/0.91.0/Brickworks-0.91.0-linux-x86_64.AppImage
python3 tools/release.py latest --check dist/<version>/latest.json
```

## How to check it

```sh
godot --headless --path . -- --about
```

Proves it when: it prints `Brickworks 0.1.0, development build` (the version in
`VERSION`) and exits 0 within a few seconds, with no `SCRIPT ERROR`. A release
build prints `Brickworks 0.1.0, released <date> (<commit>)` instead.

```sh
python3 tools/release.py version
```

Proves it when: `ok    version 0.1.0 in VERSION, project.godot and
CHANGELOG.md (<date>)`, exit 0. Change one of the three and it names the one
that disagrees and exits 1.

```sh
python3 tools/release.py build && python3 tools/release.py inspect
```

Proves it when: it ends `built 0.1.0`, and the read-back shows the macOS
bundle at `0.1.0` with `arm64 + x86_64`, a signature on both slices and
`sealed True`; both Windows executables `x86_64` with `version 0.1.0`; the
tar.xz's binary executable; and under every package `licences:
ATTRIBUTION.md, THIRD-PARTY-NOTICES.txt; the notices (94 KB) say Godot's
licence, its components' notices, BrickNet's MIT text, LDraw's notice,
Rebrickable's credit`. It exits 1 on any of those being wrong: 0.4.0's
tar.xz fails with `lacks BrickNet's MIT text, LDraw's notice, Rebrickable's
credit` (its notices were Godot's alone; BrickNet's permission was nowhere
in it, 2026-10-29). Without a build,
`tests/test_release.py` makes small packages with `extras()` and reads
them back the same way.

```sh
tools/release/desktop.sh 0.2.0 --plan && tools/release/desktop.sh nightly --ref=origin/pre261
```

Proves it when: the plan lists its five steps and ends `nothing is
uploaded, published, tagged or linked`, exit 0; the run prints each step's
`exit 0` and its summary ends `READY desk-0.0.MDD in N min`: steps
version-set, version, import, best-reference, desk-files, build, sums,
latest, releases, readback-macos, readback-windows, smoke-tar.xz,
smoke-AppImage and smoke-deb all `ok`, seven packages with their sizes,
exit 0; `build/desktop-nightly/status` is one line naming the build and
READY. The nightly's CHANGELOG section opens with `release.py notes
--nightly`'s paragraph (in its logs as notes.txt): "A nightly build of pre261
at SHA ... never published. N changes landed since 0.20.6 (date). The newest:
..." in the merges' own words, so `version` passes on a pre261 whose
[Unreleased] is empty (12-20's nightly failed there, 8 minutes in);
`tests/test_release.py` (a nightly says what it holds) pins it. First run (desklane, 12-06 from origin/pre261 3f1ac8af5 plus the
tools): see bench/results/desklane-2026-12-06/. A planted fault stops it at
its step: `tests/test_release.py` (a platform that fails stops the build
before the read-back; an invalid slice, a missing arch, a missing model type
or Applications link fails the macOS read-back; `--sign` without identities
and a signed nightly are refused; the script holds no gh, push or publish).

```sh
tools/probe.sh about_credits_probe -- --shots=DIR
```

Proves it when: it ends `about credits probe: all checks passed`: each of
the seven credits in About with its name, what it is and its terms,
scrolled into sight; Rebrickable's "Catalog data: Rebrickable"; LDraw's
links to CC BY 2.0 and 4.0; About and its OK inside a 1400 x 900 window;
Tab from OK reaches "Godot's licence and notices", Return opens it (about
2,240 lines, the components' notices among them), the keys on its words,
Page Down scrolls, Escape puts it away with About still up; the same for
"BrickNet's licence" (22 lines, `Credits.BRICKNET_MIT` exactly), put away
with Close; every control named. Its pictures: About at the top and the
end, and each licence open. On the web, `dialogs_flow.mjs` audits About at
phone and tablet sizes with the rest of More (`rest`), and
`window.brickworksControls` names `about_read_godot`,
`about_read_bricknet`, `licence_text` and `licence_close` while they show.

```sh
python3 tools/release.py smoke dist/0.1.0/Brickworks-0.1.0-linux-x86_64.tar.xz --window
python3 tools/release.py smoke dist/0.1.0/Brickworks-0.1.0-linux-x86_64.AppImage
```

Proves it when: every line is `ok` and it ends `... starts, loads the part
library, opens a model and takes bricks` (`, and traces it at Best` with
`--window`); `shots/release-linux.png` shows the example car on its
baseplate and `shots/release-linux-best.png` the car path traced, with the
lines `ok    path-traced Best of the car over MCP: N s, the app up in N s`
and `ok    ...and the editor's own picture of it: SSIM 0.9xx`. On
2026-11-01: the 0.13.0 download and an export of stage225 (95b874c) passed,
Best in 5 s, the app up in 7 s, SSIM 0.999; an export of ae0ba0e (the commit
before Best's de-indexed BLAS) failed `path-traced Best of the car over MCP:
no picture`, the job `Cancelled.` and 27 shapes refused.
To see the boot itself, record the unpacked
package's first seconds on an Xvfb of its own (`ffmpeg -f x11grab`): the mark
on the dark face, then the app.

```sh
godot --headless --path . --thumbnail "$PWD/models/car.ldr" /tmp/car.png 256
```

Proves it when: it prints `thumbnail: car.png, 61 of 61 parts drawn, N ms`
and exits 0 in about a second, and /tmp/car.png is the car from its front
corner on a clear ground (0.75 s from start to exit, the editor binary,
2026-11-06). Without `--thumbnail` the app starts as before.

```sh
python3 tools/minitest.py tests/test_thumbnail_compile.py
```

Proves it when: 3 passed. What a picture compiles is the main loop, the
drawer and every script they reach by name: the reading, 7 scripts and about
36k tokens. A script of the app in it (src/ui/, src/assembly/, main.gd) fails
it, with the chain that reaches it. On 0.0.1227 it failed: 235 scripts through
StudioIo, Later, Working, Builder (thumbfast, 2026-12-27), and the .deb's
thumbnails took 1.38 times 0.20.7's.

```sh
tools/probe.sh thumbs_probe && PROBE_SIZE=1280x720 tools/probe.sh thumbs_probe
```

Proves it when: it ends `thumbs: PASS`: the loop, flag and corner wired;
the catalogue read for geometry as JSON reads it; car.ldr, gatehouse.mpd,
gatehouse_2025.io and the car with 3 parts no library has each drawn by the
engine started as the thumbnailer starts it, in 3 s or less, 256 x 256, all
parts but the 3; each outline the app's own corner picture's (ModelShot) to
0.90 or more and nearer it than any other corner's. Look at
`<out>/*.png` beside `*_app_corner.png`. On pre261 it fails: no
BrickworksLoop, and the engine given `--thumbnail` starts the whole app and
is stopped after 30 s.

```sh
python3 tools/release/thumbnail_check.py dist/<version>/Brickworks-<version>-linux-amd64.deb --out=DIR --trace
```

Proves it when: it ends `thumbnails: PASS`. dpkg installs it into a root of
its own, and GNOME's own factory draws car.ldr, gatehouse.mpd,
gatehouse_2025.io and the car with unknown parts at 256 px in 3 s or less
each (a model over 3 s is asked up to twice more and judged by its fastest
ask, the times listed: `fastest`, AGAIN; at load 40-58 on 12-06 even the
fastest was 3.3-4.5 s, the box's, not the package's); a .lxf is not offered; a file of only unknown parts gets no picture;
nothing lands in the home; and, past the sandbox's view, only what the C
library and the engine look up past the view (input devices under /sys), which
refused too gives the same picture. On 2026-11-06 a .deb of 0435ace (0.18.0
plus this, 454 MB): 426, 453, 431 and 431 ms. Look at `DIR/*.png`. Here
bwrap is the stand-in (it says so): this box cannot make GNOME's sandbox.
The release workflow's Ubuntu run lifts that (`sudo sysctl -w
kernel.apparmor_restrict_unprivileged_userns=0`) and, with the .deb installed
by apt, runs `/usr/bin/python3 tools/release/thumbnail_check.py --installed
--out=thumbnail-check`, the real bwrap; read its `thumbnails-ubuntu-24.04`
artifact. setup-python's `python3` has no GObject bindings, and
`--installed` fails without them.

```sh
python3 tools/minitest.py tests/test_release.py
```

Proves it when: every test passes. Without a GPU, smoke runs on a stand-in
package whose Best answers no picture, a blank one, the reference mirrored,
one not path traced and one with a shape refused: each exits 1 with its own
`FAIL` line; the reference itself passes with `SSIM 1.000`. With the Best
step taken out of smoke, those six fail.

```sh
tools/release/release_links.sh
```

Proves it when: every line is `ok` and it ends `release_links: all N
addresses in ... answer`, exit 0 (2026-10-27, main's manifest: 51
addresses, 31 s). Against a manifest naming a repository that does not
exist, each address is `FAIL ... answered '404 ...'` and it exits 1; a file
whose size is one byte off is `FAIL ... answered '200 <size>'`.

```sh
python3 tools/minitest.py tests/test_release_train.py
python3 tools/minitest.py tests/test_timing_judge.py tests/test_deploy_reads.py
```

The second line: `17 passed over 2 files`. The judge reads each timing check's real lines
(play's drag frame and opens playing, frames' orbit and Next #N, grab's
frames, progress's rows by their own work, load's gate in MB, s and ms with
its ceilings, its three colds one measure) with their bars and steady keys;
rel-m540's load pair (both slow at a busy hour) ships past, a load preview
twice live's at the same moments holds on interactive, the start's bytes
over their ceiling hold with no 2% floor;
rel-m287's P L L P ships past (`noise 594 ... no worse`), a preview clearly
worse holds, one over the bar alike ships, a measure live never printed or
a step failed only on the preview holds, no finished run on one side
holds, and runs that timed nothing on either side (playwright missing in a
worktree) hold; deploy_reads says a commit of words alone on a build stands for it.

Proves it when: `38 passed`, in about 95 s, and 8 copies at once all pass
(about 56 s each); the killed-train test passes 1000 runs of 16 at once at
load 33 (4 of 300 failed so before 2026-11-03). Each test makes a repository with an origin and unit
worktrees; train.sh, ship.sh, preview_lib.sh, unit_preview.sh and retire_wt.sh are the real
ones, with stand-ins for release_wt.sh, merge_unit.sh, the gates,
deploy.sh, preview_checks.sh, check.sh and probe.sh, and for heavy, godot
and curl by HOME and PATH. It runs the train detached as staged: it waits
for the release before it, then ships the checks, probes and title as
edited after staging; a hold stops it before the merge and before the
probes and the ship, and one set while the ship waits for its probes still
holds; the battery runs while a probe still runs, and the preview is
promoted only after the last probe ended (`probe_times`, `check_times`,
`promoted`); a probe failing then stops the ship before main moves, the
result `stopped: probes failed: NAME (TAG_probe_NAME.log)`; every check
failing on the preview runs again alone whatever else failed, a timing
check not (`SHIP: held, failed on the preview: progress`); what still fails
runs on brickworks.diy only after the preview's battery, at no priority and
with the train's mark gone (`check_how`), status saying `already failing
there: people; failing there, changed since: light_render; passing there:
keys`; `--accept` ships past people where it fails there too, its merge
message naming it, and is refused for keys, which passes there; a timing
check (progress) failing on the preview runs P1 L2 L3 P4 on the preview and
brickworks.diy, both at the release's priority, and ships past where no
worse (`here 95 70 (mean 82.5), there 110 80 (mean 95) ...: no worse`, in
`TAG_accepted`, status and main's commit `Ships past progress: ...`, whose
parent is the merge with the same tree, brickworks.diy serving the merge's
build), holds where worse (`failed 2 of 2, 0 of 2: worse`), ships past when
both fail alike, and is not run when another check holds; a ship that ends first
stops the probes beside it; preview_checks.sh runs 3 checks at once
(`PC_AT_ONCE`) and begins none once the probes failed (`exit=125`); a tree left dirty or
mid-merge is refused, and so is a probe with a FAIL line or a nonzero exit;
it stops when the release before held, was killed, or died without a word,
and at its deadline; stopped by hand, by its group, its pid alone or an INT,
it says `stopped: killed`, its probes stop with it and nothing of it runs
on; its ship, stopped with the group while it waits for the probes, writes
143 to its `.done`, and left to run on holds, writing 1 (0 of 5400 stops of
ship.sh so at load 32-74 went on; 4 of 1800 ran on before 2026-11-03),
and killed outright by its pid its work takes no step after; a ship stopped
while it promotes (its pid alone, as its stop reaches its work) writes 143
and its promotion ends with it, nothing promoted after its gate opens; a
unit_preview.sh run killed mid-deploy by its group or its pid takes its
deploy with it within 10 s, and killed outright (SIGKILL) leaves it running
into its own run's log, and each time the next run's `_unit_preview.log`
holds one `deploy done`, its own, and its checks run on that URL alone
(before 2026-11-18 it read `UNIT: checks on URL_A\nURL_B: io site`); and `status` reads `checks: 2 of 4 passed; failed: io; 1 to run`
mid-ship, `failed: io (passed alone)` once ship.sh has run it alone, and `live: brickworks.diy serves it (SHA)` after,
its first line `live: brickworks.diy serves SHA, TAG's, since HH:MMZ`, and
a ship begun by hand is listed with its ETA (a median ship after it began)
and the train behind it a ship after that. Six probes run no more than
four at once, and one that fails beside others says `beside others: again
alone` and passes alone (`TRAIN_PROBES_AT_ONCE=1` stops on it). A commit to the branch while it
merges ships in the next release, not this one (`tip` in the spec is the one
merged); a restage after a failed probe says `cleared TAG's attempt before
(its merge alone)` and ships, and one over a fix staged or committed in the
stopped release's worktree is refused, the fix kept. Named no probes, a
branch listing four headless probes (one added on the branch, one with
`:ARGS`, one after a comment) stages `probes: all 4 headless (1 windowed
left to the suite)` and runs those four; a windowed probe, one out.txt
keeps out, and names in headless.txt's comments never run; a branch with
no headless.txt is refused; a list named is kept as it is (`named at
staging`); `--probes none` without `--why`, and `--probes ""`, are refused,
and with one the log says `runs no probe: none: REASON` and status
`probes: none run, none: REASON`.
A dry stage on the real repository (train.sh with its `setsid` lines taken
out, RELEASE_OUT in scratch) of origin/main said `probes: all 209 headless
(103 windowed left to the suite)`, its spec the 209 in headless.txt's order
(2026-11-04). All 209 took 19m30s four at a time (22m12s with the six that
failed again alone), beside a battery of about two hours.
On a real release, `tools/release/train.sh status` while it waits says
`step: HH:MMZ waits for PREV to serve (until HH:MMZ)`. Against the real
release-out on 2026-10-30 with rel-m218 shipping by hand: `live:
brickworks.diy serves e5c5deaf, rel-m217's, since 06:30Z`, `a ship takes
about 38 min`, and `rel-m218: shipping, begun by hand at 06:36Z ... eta:
serves about 07:14Z`.

```sh
tools/release/releases_repo.sh --dir=<scratch>
```

Proves it when: for v0.8.0 and v0.9.0 it prints each of the five files'
SHA-256 (the same as `gh release view TAG -R Xaxis/brickworks --json assets`
gives as `digest`), then `TAG: every file matches GitHub's SHA-256 and
SHA256SUMS`, then the `would:` lines (repo create, the push of the first
commit by Xaxis, release create `--draft`, release edit `--draft=false`),
and ends `dry run: nothing was created, uploaded or changed`, exit 0.

```sh
node tools/web/download_check.mjs --shots=shots
node tools/web/coming_soon_check.mjs --shots=shots/coming-soon
```

Proves it when (2026-12-13, Linux now): with Linux offered, linux prints
`"Brickworks for the desktop" · "Download for Linux" <…AppImage>` and macos,
windows and phone `"Open the studio" /app`; with none offered, linux and
macos `"Open the studio" /app`; each under 150 words, every link answers,
the gallery's lines follow, and it ends `the download page offers Linux its
build where a release offers it, and macOS and Windows none`; the coming
soon check ends `no page offers a macOS or Windows build, and none but
/download any installer`, exit 0.

```sh
tools/probe.sh updater_probe
python3 tools/minitest.py tests/test_updates.py
```

Proves it when: the probe prints 46 `ok` lines and ends `the desktop app
checks, refuses what it must, downloads, and hands over the restart with the
model kept` (among them: the two release keys each load under their own id;
Check for updates refuses a bad signature, and of a signed older 0.0.1 says
only `You're up to date` (the refusal is the log's, desktopwalk 12-15); `a
feed of 0.19.0 with systems.linux 0.20.1 offers a Linux copy 0.20.1, a Mac's
0.19.0` (tests/test_release.py publishes such a feed for Linux); Settings,
Updates' `Send crash reports says under it what it sends` (a FieldHelp line,
not only its tooltip); in
Automatic a download is refused for a wrong SHA-256, a short size and
`refused an address off GitHub and brickworks.diy: https://example.com/...`;
`a redirect to any other host is refused, however like an allowed one it
looks` (14 lookalikes, `//host` and plain HTTP among them); a copy in
/usr/lib/brickworks is the .deb's, and in Automatic `a .deb's copy, in
Automatic, downloads the new .deb into its own data, checked`; `...Update
and restart asks apt to install it as root (/usr/bin/apt-get install -y
.../data/.brickworks-update/99.0.0/Brickworks-99.0.0-linux-amd64.deb);
refused: Couldn't install Brickworks 99.0.0: the password was refused or
not given, so nothing was installed`, Show the file shows that .deb, and
`...let, apt puts it in and the helper only starts the new copy, in the
same session: restart <pid>`;
Update and restart hands `/bin/sh helper.sh install <pid> <install> <staged>
... 99.0.0` with `--session=<id>`); and the tests print `14 passed`.
Before 2026-11-03 (0.15.0) Help had only `keys` and `tour` and no release
carried a latest.json.

```sh
python3 tools/update_check.py run --old OLD --new NEW --log=DIR/log.txt
```

Proves it when: every line is `ok` and it ends `<old> → <new>: every refusal
held, and it updates, restarts, reinstalls and puts back`, for the AppImage
and the tar.xz alike: `Off asks nothing: no request in 90 s, where
Automatic's same start asked /older/latest/download/latest.json N s in` (a
person's start, set to Off, then the same start in Automatic, both on one
feed), six refusals with their words (the older version's are the log's:
`refuses an older version: refused 0.0.1, which is older than A (the window
says You're up to date (A))`, `update_check.fetch_verdict`; the window's
"You're up to date" alone is no refusal), `Check for updates:
Brickworks B is out`, `Update and restart (by a redirect on the same host):
report: running B; model “House”, N parts; session S` with the same model,
parts and session as before the restart, the copy in place says B and
nothing is left in `.brickworks-update/`, Restart and Reinstall come back
the same, Automatic's next start says B, and a copy that cannot start is
put back and A started again (17 `ok`).

For the .deb pair (`Brickworks-A-linux-amd64.deb`) it proves it when it ends
`the .deb's copy downloads the new .deb, and apt installs it (refused and
missing here, then put in the dpkg way)`: the copy in `usr/lib/brickworks` says
A, Off asks nothing, the same six refusals, Check for updates says B is
out, `Update and restart with pkexec refused:
Couldn't install Brickworks B: the password was refused or not given, so
nothing was installed; it offers .../.brickworks-update/B/...deb` and the
same `with no pkexec` (`pkexec isn't on this system`), `...apt was asked for
the checked .deb, as root: /usr/bin/apt-get install -y ...`, `nothing dpkg
put there was changed`, the copy is still A, then `Update and restart, its
files renamed in as dpkg does while the old copy runs: report: running B;
model “House”, N parts; session S`, the copy says B and the downloaded .deb
is gone (17 `ok`). The stand-in renames each file in as dpkg does, under the
running copy: an updater that reads its package after apt fails it, as
0.16.0's first build did on Ubuntu (docs/UPDATES.md). Nothing is installed
on this machine; packages build HEAD, so commit app changes first
(`packages` refuses otherwise).

On macOS, Windows and Ubuntu the same, from a runner, with the DMG, the
installer, the zip and the .deb: `update_check.py lay --old OLD --new NEW
--port=8697 --out=DIR` here (the runner has no signing key), then `run
--laid=DIR --system` there (docs/UPDATES.md), which installs the first copy
from the DMG into /Applications, by `setup.exe /VERYSILENT` into
`%LOCALAPPDATA%\Programs\Brickworks`, or by `sudo apt-get install` into
/usr/lib, and takes them away after (a zip copy runs without `--system`).
It proves it when it ends the same way, the updater's log says `put B in
place at /Applications/Brickworks.app` (or `.../Programs/Brickworks`,
staged as `...-setup.exe`): the DMG 17 `ok`, the zip 17; the installer 21,
among them `Settings, Apps lists B`, `...with its Start menu entry and .ldr
opening in it`, `Uninstall leaves nothing of it: no file, no Settings, Apps
entry, no Start menu entry, no file type` and `...lists what it did before:
A-before` after the put back; the .deb 17, among them `Update and restart,
apt installing it by sudo in pkexec's place: report: running B; model
“House”, N parts`, `dpkg lists brickworks B`, and `apt remove leaves
nothing of it` (sudo stands in for pkexec, whose dialog a runner cannot
answer).
On Windows the log-judged steps start `Brickworks.exe`: the console wrapper
keeps its own file in use until the new copy ends.

At a release all of that runs as `tools/release/runner_check.sh VERSION LAID
OUT` (docs/RELEASING.md, step 5), with old copies from `update_check.py
packages` (a throwaway version: a Mac bundle's version is numbers only, so
0.15.99 for 0.16.0, never 0.16.0-pre, which the disk image reads as 1.0.0)
and the release's own packages as the new, taken from its draft. The same
run keeps a key in macOS's and Windows' real keychains (`keychain_check.py`)
and pictures an unsigned first launch on a Mac: `"Brickworks" Not Opened.
Apple could not verify "Brickworks" is free of malware that may harm your
Mac or compromise your privacy.` with Done and Move to Trash (macos-15).
windows-2022 has no SmartScreen: a marked installer opens straight to its
welcome page there, so what a Windows 10 or 11 person sees is not pictured.
It proves it when every job is green and `-- what is left --` reads 0 four
times.

## Gotchas

- **No thumbnailer at all draws on this box.** GNOME's factory runs each one
  in bubblewrap, and Ubuntu 24.04's
  `kernel.apparmor_restrict_unprivileged_userns=1` refuses bwrap its user
  namespace ("setting up uid map: Permission denied") for every
  thumbnailer, gdk-pixbuf's own too (this home's thumbnail cache holds
  nothing newer than 2026-09-29). A file manager with an AppArmor profile that
  allows user namespaces, or that setting at 0, draws them. Check the .deb
  with `thumbnail_check.py`, which says it used the stand-in.
- **An export template takes no `--script` and no scene on the command
  line** ("compiled without support for path overrides"): the only way past
  main.tscn is the main loop (`BrickworksLoop`), which runs before the main
  scene loads.

- **0.15.0 and older have no updater.** The first version with one, and its
  latest.json, has to be downloaded by hand once; from then on it updates
  itself. A release with no latest.json leaves `releases/latest/download/
  latest.json` answering 404, said as `Couldn't check for updates: the
  server answered 404`.
- **GitHub sends release downloads to release-assets.githubusercontent.com**
  (since 2025), not objects.githubusercontent.com: both are let in. A new
  host there refuses every update until `Updates.HOSTS` names it.

- **Public only by promoting a checked draft.** `publish` without `--draft`
  refuses to create a release: it only promotes a draft that exists, which is
  the one the three-system workflow ran. It used to create a public "latest"
  release in one step, and it ignored flags it did not know, so `publish
  --help` (or a typo such as `--drfat`) began exactly that; it was stopped part
  way through the upload, while GitHub still held it as a draft. Every command
  now refuses a flag it does not take, and `--help` anywhere prints help.
  `tests/test_release.py` holds all three.

- **`quit()` ends the run after the frame, not at once.** `--about` returned
  from `_ready` before the UI was built, `_process` ran once more and called
  into a playback bar that did not exist: a `SCRIPT ERROR` on every `--about`.
  Both early returns in `_ready` now `set_process(false)` first.
- **The build is of HEAD.** Uncommitted changes to `src/`, `models/`, the
  presets or `project.godot` are listed and left out; commit first.
- **Godot 4.7.2's own macOS signature is malformed.** Its DER entitlements are
  a bare SET with TRUE as `01` (Apple's are `70 .. 02 01 01 b0 ..`, TRUE `ff`)
  and its superblob lists slot 0 twice; `rcodesign print-signature-info`
  cannot read it, and macOS 12+ checks DER entitlements at launch. So the
  release re-signs with rcodesign, and `inspect` fails a package with
  `invalid (the same slot twice)` or `invalid (entitlements not in Apple's DER
  form)`. `tools/export.sh mac` still ships Godot's signature; nothing has
  launched either on a real Mac until the release workflow runs.
- **The windowed smoke draws off-screen only because it is told to.** This
  machine's shell has `DISPLAY=:0` and `WAYLAND_DISPLAY`; kept in the clean
  home, Godot chose Wayland, opened a window on the owner's desktop and once
  hung on exit, orphaned when its wrapper timed out. The clean home now
  carries no display, `--window` always uses `xvfb-run`, and a run that runs
  out of time is killed with its whole process group.
- **Big zips.** macOS and Windows get deflate (543 and 521 MB) because that
  is what Finder and Explorer open; the tar.xz is 255 MB. A DMG compressed
  with LZMA (`hdiutil` on a Mac) would roughly halve the macOS download.
- **Playwright's `userAgent` does not make a Mac.** `navigator.platform` and
  the client hints still say Linux, and the page reads those first; the check
  sets all three through `Emulation.setUserAgentOverride`.
- **The site's CSP is site-wide** (`tools/deploy.sh`): no inline script that
  is not hashed, and `connect-src` only to itself and a short list. The page
  is an external script reading a same-origin manifest for that reason.
- **A draft release has no tag yet.** The workflow checks out the source's
  main for its tools and downloads the draft by tag name with a token that
  can see drafts (`contents: write`). The tag in the releases repository is
  on its own README commit; the source's tag is pushed by `publish`.
- **gh's token here has no `workflow` scope**, so a push of
  `.github/workflows/` over HTTPS is refused. `releases_repo.sh` pushes its
  first commit over SSH.
