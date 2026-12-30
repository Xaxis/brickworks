# Releasing the desktop app

The web build at brickworks.diy is deployed whenever something is worth
showing, and is not versioned. A **release** is a snapshot of the same app
for Linux, macOS and Windows, with the whole part library inside so it works
with no network. It is versioned, it lives on GitHub Releases in
[Xaxis/brickworks-releases](https://github.com/Xaxis/brickworks-releases), a
public repository of builds only, and the site's download page offers it.

Everything below is `tools/release.py`; `--help` lists its commands.

## Releasing the desktop app: where it stands

**Live, read from real state:** the console's **Launch** section (`/admin#launch`, the first the console
opens on) shows each system's status from `web/releases.json`, the box's signing names and builds
(`tools/launch_facts.py`, run at the end of the weekly build and of `release.py publish`), and the owner's
choices; `python3 tools/launch_status.py` shows the same board in a terminal. The lines below are this
file's account of how it works.

**Offered today:** Linux only (AppImage, .deb, tar.xz), since 2026-12-13;
the newest is 0.20.6 (19 December). macOS and Windows are built with every
release and checked on real machines (0.20.4 passed on Apple silicon,
Intel, Windows and Ubuntu runners), and the download page says they are
coming: they wait only for signing, below.

**Automatic, nobody runs it:**

- A weekly build of every package: the systemd user timer
  `brickworks-desktop-nightly.timer`, Sundays at 03:30 box time (a Sunday
  the machine is off is skipped, not made up), runs `desktop.sh nightly`
  on origin/pre261 as `0.0.MDD`: all seven packages built, checked, the
  Linux ones smoked, the Mac and Windows ones read back, uploaded nowhere.
  It writes one line to `build/desktop-nightly/status` and keeps the last
  three builds. Nothing tells anyone: `tools/release/desktop.sh status`
  reads it.
- Inside one `desktop.sh` run: the version commit, the three builds, the
  checksums, the signed update feed, the download page's manifest, the
  editor's Best, the saved-file probe, every Linux smoke, both read-backs
  and, for a release, the update chain from the last one, to one `READY`
  or `NOT READY`.
- Signing, a system at a time, once its whole set of keys is in `.env`.
- Installed copies read the update feed of the latest release and offer or
  install a newer version themselves (Automatic, Ask, Off).

**What the lead runs, each release** (the steps under "Cutting one"):

1. `tools/release/desktop.sh X --ref=<commit on main> --notes=FILE` to
   `READY`, about an hour on a busy box.
2. A person's walk of the built packages before anything is uploaded
   (0.20.0's walk found lost work that every smoke had passed).
3. When `tools/release/releases_repo/release.yml` has changed on main since
   it was last copied, copy it into Xaxis/brickworks-releases by hand: that
   repository's workflow does not follow main by itself.
4. `GHA_OWNER_ASKED=1 tools/release/real_systems.sh X --go`: the draft
   uploaded and the releases repository's workflow run on real Macs,
   Windows and Ubuntu (a public repository, so free; a dispatch is still
   the owner's say, which the variable records).
5. `tools/release.py publish --systems=linux --target=<build.json's commit>`.
6. The "Release X" commit: the version commit's VERSION, project.godot and
   CHANGELOG.md, `web/releases.json`, and the download page's New in lines
   (`web/download.html` `data-highlights`, with de/fr/es), shipped by the
   next web train; then step 7's live checks.

**What waits on the owner:**

- **macOS:** the Apple Developer Program ($99 a year), a Developer ID
  Application certificate and an App Store Connect API key: the five names
  `APPLE_SIGN_P12`, `APPLE_SIGN_P12_PASSWORD`, `APPLE_NOTARY_KEY`,
  `APPLE_NOTARY_KEY_ID`, `APPLE_NOTARY_ISSUER` in `.env` (docs/SIGNING.md).
- **Windows:** Azure Trusted Signing ($9.99 a month, Basic) and its identity
  check: the six names `AZURE_TENANT_ID`, `AZURE_CLIENT_ID`,
  `AZURE_CLIENT_SECRET`, `AZURE_SIGNING_ENDPOINT`, `AZURE_SIGNING_ACCOUNT`,
  `AZURE_SIGNING_PROFILE` (or a `WINDOWS_SIGN_COMMAND` for a certificate on
  a token).
- Then the choice to offer macOS and Windows: a release published without
  `--systems` is every system's, and the download page follows.

## The cadence

- **A release every week that something a person would notice has landed**,
  and at least one a month while `main` is moving. Friday is a good day: the
  week's web deploys have been live and looked at by then.
- **A patch release at any time** for a desktop build that is broken: one
  that will not start, loses work, or cannot open what the last one saved.
  The fix goes to `main` first, then out as `X.Y.Z+1`.
- **Only from a commit that is on `main`, pushed, and already deployed to the
  web**, so the desktop never ships something the site has not run. The
  build refuses a commit that is not pushed.
- **The whole suite first.** A desktop release runs the whole suite. A web
  release train runs the headless probes its own change reaches
  (`tools/release/train.sh` with no `--probes`; `--probes all` for every
  one), and every headless probe and every browser check run each night on
  pre261 (`tools/release/nightly.sh`; `tools/release/README.md`, "What a
  release runs"). Every train from v0.15.0 to rel-m256 was staged with no
  probe and no night run, eight probes went red on main unseen, and
  desktop016's run of the whole suite held 0.16.0 on them (2026-11-04); the
  night's run finds such a red the next morning. A web lane train runs
  none, as its app is the one the full train before it probed and exported
  (`tools/release/README.md`, "Which lane").
- **A web release in minutes, not hours** (fastship, 2026-11-23). rel-m319's
  24 units took 13 hours over 8 attempts: every check its files named since
  main (146 of 150), every headless probe (293), a CI gate before each
  preview, a preview rebuilt for a fix to a check, and the release's jobs
  sharing the CPU with its own units' at load 100. Now a release runs what
  its change against the live build reaches less what was proven since,
  its jobs first on the CPU, the CI gate beside the deploy, nothing built
  twice, and a read-only look at the live site after the promotion that
  rolls it back by itself should the release have broken it. Ship units as
  they prove out: a small release's list is short, and a unit that passed
  its own checks on its own preview carries them.
- **New parts once a month**, before that month's release, in the main
  checkout with nothing else building or measuring (every worktree reads
  its library and catalogue): `heavy tools/update_parts.py`. It fetches
  LDraw's newer official updates and the unofficial zip and builds only
  the parts they add or change, a few minutes where the full mesh build is
  ninety. Then `tools/storage_parts.py` and `tools/storage_ldraw.py` put
  the new meshes and LDraw files in the bucket, the next web deploy and
  release carry the catalogue, and the "N new parts" line it prints goes
  in `CHANGELOG.md`. By hand, not a cron job: uploads cost money. Help ›
  About (`src/ui/credits.gd` `LDRAW_UPDATE`, `LDRAW_UNOFFICIAL`) and
  /open-ldraw's first screen, in its four languages, then name the new
  update and the unofficial zip's day: `tests/test_update_parts.py` fails
  until both name the update the library holds.
- **A change to how parts are drawn** (normals, shading; not their joints),
  in a private copy first, never the shared catalogue while anything runs:
  `heavy tools/build_meshes.py --out DIR --joints-from assets/generated`
  (15 minutes on 8 workers, where the full build is ninety) redraws every
  part, keeps each part's joints byte for byte and carries its exact shape
  to the new hash, then `tools/refresh_catalogue.py` on DIR. Meshes are named
  by their bytes, so nearly every part gets a new name: meshnormals' rebuild
  (2026-11-28) was 25,534 new meshes (1.04 GB) and 15,021 exact shapes under
  new names (0.98 GB, the same bytes). Swap DIR in, then
  `tools/storage_parts.py --check` and `tools/storage_parts.py`, which only
  adds: the old names stay in the bucket, so a tab still running the last
  build keeps loading its parts, and nobody loses one. The deploy uploads
  what is missing before the build that names it goes out (`tools/deploy.sh`).
  Every browser then fetches the parts it draws once more (an old name's
  cached copy is never asked for again), which is egress on the storage plan;
  the desktop download carries the new meshes in its next release.

Versions are [Semantic Versioning](https://semver.org/) on `0.y.z` until the
owner calls it 1.0: the minor number for a release with new features, the
patch number for fixes only. A file saved by one release must open in the
next; a release that cannot promise that says so at the top of its notes.

## Cutting one

One command builds and checks all three systems from one commit, on the
machine with the part library (`assets/generated/`, which
`tools/doctor.sh` checks). It uploads, publishes, tags and links nothing.

```sh
# 1. The release's words first: one plain paragraph on what the release
#    means to a person, which its notes, the update feed and the download
#    page read first, then Added / Changed / Fixed under [Unreleased]. The
#    paragraph goes under [Unreleased] only when it is true on the web today:
#    /changelog shows that section as "On the web now". Otherwise it is a
#    file handed to desktop.sh --notes=FILE, which writes it into the version
#    commit (0.20.0's "on the desktop again, for Linux first" would have shown
#    on /changelog before the release was out).

# 2. Build it, check it and run it, from what main holds, as 0.2.0:
tools/release/desktop.sh 0.2.0 --plan      # what it will do, doing nothing
tools/release/desktop.sh 0.2.0             # [--ref=REF] [--notes=FILE] [--sign]
#    Ends `READY desk-0.2.0 in N min` and exits 0, or `NOT READY` naming
#    the steps that failed. Everything is in the worktree it made,
#    .claude/worktrees/desk-0.2.0: dist/0.2.0/ with the packages,
#    SHA256SUMS, build.json, latest.json, releases.json and summary.txt,
#    and each step's log in build/desk/.
tools/release/desktop.sh 0.2.0 --resume      # [=STEP,STEP] a check that failed, mended, run again
#    The build is not made again: the steps that failed (or those named)
#    run with that worktree's tools, their lines replace the old ones, and
#    summary.txt is written again from the tool's own runs. A build step
#    that failed cannot be resumed. 0.20.0's update chain and .deb smoke
#    failed on tools fixed the same day; mending them by hand left the
#    summary NOT READY, and real_systems.sh rightly refused it.
```

What `desktop.sh` does, in that worktree, with that commit's own tools:

- **The version.** When the commit is not 0.2.0 already, `release.py version
  --set 0.2.0` moves [Unreleased] into a dated 0.2.0 section and it commits
  VERSION, project.godot and CHANGELOG.md on the local branch `desk-0.2.0`,
  never pushed; with `--notes=FILE` the section opens with that paragraph.
  `release.py version` then refuses a disagreement or a section that writes
  the mark wrong (MARK_FAULTS), and `release.py version --opening` a release
  whose section opens on a heading: refused before anything is built, the
  worktree it made removed again.
- **The build, all three at once.** `release.py build --parallel` stages the
  commit once (git archive, the meshes the catalogue names, an import), then
  runs Linux, macOS and Windows each as a `heavy` job of its own, so the
  machine's queue says how many run together. Each exports from its own copy
  of the stage, the part library linked in: Godot keeps what it converts for
  an export in `.godot/exported/` by the resource's path, the same for every
  platform. Then every package is read back (`build.json`). One after another
  the build took 48.7 minutes (desktopship, 2026-12-06); each export is one
  core for seven to ten minutes, and the installer's LZMA, eleven more after
  its export, is the long pole.
- **The editor's Best, beside the build.** The worktree is imported
  (`tools/fresh_import.sh`) and the editor at the same commit renders the car
  at Best (`release.py best-reference --out=...`, on the GPU). The package's
  Best is held to that picture, not to the committed
  `tools/release/best_car.png`, which goes stale whenever Best's look changes
  on purpose (desktopship, 12-06: SSIM 0.889 to the committed picture, 1.000
  to the editor's at the same commit). The summary says how far the committed
  one has drifted; copying `dist/0.2.0/best-editor.png` over it, once looked
  at, refreshes it for a hand-run `smoke`.
- **The person's own file, saved.** Beside it, the same import runs
  `desk_files_probe` (step `desk-files`): a model opened from a file, edited
  and saved, holds the edit in that very file, named after it, and an `.io`
  is never written over. 0.20.0's first build wrote a hidden copy and never
  the file (desktopwalk #1, 12-15) while every smoke passed, as the smokes
  write back only what they opened, unedited. A failed `desk-files` makes the
  build NOT READY, and `--resume=desk-files` runs it again.
- **What it made, checked.** `sha256sum -c SHA256SUMS`; `release.py latest
  --write` signs `latest.json` with both update keys and `latest --check`
  reads it as the app would; `release.py manifest --local` writes the page's
  `releases.json`. All beside the packages, uploaded nowhere.
- **Every Linux smoke, each in its own heavy slot.** At once: the tar.xz in
  a window (the car drawn, and path-traced Best held to the editor's, SSIM
  0.98); the AppImage; and the update chain (a release, not a nightly): the
  last published release's AppImage, fetched once and held to
  web/releases.json's SHA-256 (`release.py previous`), served a signed test
  feed of this build by `tools/update_check.py run`, and driven through
  every refusal, Off, Check for updates, Update and restart with the model
  kept, Restart, Reinstall, Automatic and the copy that cannot start put
  back (an older version is refused in the log, the window saying only
  "You're up to date"). The smokes running at once share nothing: each
  package's reopen_check takes a free port of its own (0.20.1's first
  build, both on one fixed port, had each run driving the other's app and
  failed L1 and L2 on packages that keep both). Then the .deb on its own, its models double-clicked with gio and
  drawn by GNOME's thumbnailer within 3 s each. A model over the bar is
  asked twice more and judged by its fastest ask (`thumbnail_check.py`,
  AGAIN). When the machine has more work than cores neither clock measures
  the package (12-13's nightly drew every model in 3.5 to 3.8 s on all
  three tries at load 66 on 24 cores, and 0.20.0's took 3.5 to 4.0 s of the
  thumbnailer's own CPU at load 57), so it is judged as every timing check
  here is under load, in same-moment pairs: the last published release's
  .deb (`release.py previous --kind=deb`, fetched once) installed beside it
  and both asked for the model at once, three times, and the package fails
  only at more than 1.25 times the published one's time (median pair;
  `in_time`, `paired`). The load stretches both alike, a slower
  thumbnailer only the package. With no published .deb to hand, only a
  hang, over 5 s, fails it. The 3 s is a quiet machine's: the release
  workflow's stock Ubuntu draws through the real sandbox (`--installed`).
- **macOS and Windows, read back.** Nothing of theirs runs on this machine:
  no Mac app, and nothing of Windows' (the owner, 12-10: no Wine, no other
  vendor's program). `release.py readback --system=macos` judges both slices
  of the app and its launcher, a valid ad-hoc signature on each and the
  seal, the bundle's version, the disk image's Applications link, icon and
  window, and the four model types. `readback --system=windows` decodes the
  installer itself, NSIS's solid LZMA stream with its script and files
  (`read_installer`, about 40 s): it installs per person into
  `$LOCALAPPDATA\Programs\Brickworks` writing only HKCU, Settings > Apps
  lists this version with its uninstaller, `.ldr .mpd .io .lxf` open with
  Brickworks.exe, the Start menu entry, Brickworks.exe x86_64 at
  `0.2.0.0`, and every file of the zip in it byte for byte. Starting them is
  step 5's, on real Macs and Windows.
- **The summary**, `dist/0.2.0/summary.txt`: each step's time and verdict,
  a line per system (run here, read back here, or a real machine's), the
  editor's Best and how stale the committed one is, each package's size,
  the signing state, whether the commit may be published, and `READY` or
  `NOT READY`.

**Signing** turns on by itself, a system at a time, once its whole set of
names is in `.env` (docs/SIGNING.md): macOS's Developer ID with the App Store
Connect key that notarises, through rcodesign; Windows' Azure Trusted
Signing through jsign, or a `WINDOWS_SIGN_COMMAND`. Half a set is refused.
Without them the build is ad hoc on macOS and unsigned on Windows, and the
plan and summary say `unsigned: no ...`. `--sign` refuses to build unless
both will be signed; `--unsigned` signs nothing. Nothing is signed today.

**Every night**, `tools/release/desktop.sh nightly` does the same from
origin/pre261 as `0.0.MDD` (0.0.1206 on 6 December), a throwaway that never
ships. It keeps the last three builds in `build/desktop-nightly/` and writes
one line to `build/desktop-nightly/status`; `desktop.sh status` prints it
and the builds kept. So a packaging break, or a stale Best picture like the
one desktopship found, is seen the next morning and not on release day.
`tools/release/desktop.sh install-timer [HH:MM]` installs the systemd user
timer (03:30 local, the quietest hour, well clear of brickworks-nightly's 18:00 battery; it takes the
queue). It runs the `desktop.sh` of the commit it builds, read from git;
`~/.config/brickworks/desktop-nightly.env` can point it elsewhere for a
night (`BW_DESK_FROM=REF`, `BW_DESK_ARGS=--plan`). Not GitHub Actions.
A `desktop.sh` that still has the `smoke-setup.exe` step (every commit
before desktopback, 12-13) installed the Windows installer under Wine, which
the owner ruled out on 12-10: the night refuses to run one and says so in
the status line.

Publishing is by hand, from that worktree, for the systems the owner has
turned on (Linux since 2026-12-13; "coming soon" for all from 2026-11-07).
The version commit on `desk-0.2.0` goes to main first, as any unit's branch
does: publishing refuses a commit that is not pushed, unless `--target=`
names the commit that was built.

```sh
cd .claude/worktrees/desk-0.2.0

# 4. Upload to a draft on Xaxis/brickworks-releases. Nobody else can see it
#    yet. GitHub's own SHA-256 of every file is compared with dist/. With
#    the packages goes latest.json, what the desktop app updates itself from,
#    signed by both keys in .env (UPDATE_SIGN_KEY, UPDATE_SIGN_KEY_BACKUP;
#    docs/UPDATES.md); without them nothing is uploaded. (real_systems.sh
#    in step 5 runs this one itself, with --target= the build's commit.)
tools/release.py publish --draft
tools/release.py latest --check dist/0.2.0/latest.json

# 5. Each package on its own system: macOS on Apple silicon and on Intel,
#    Windows, and the .deb on a stock Ubuntu, each installed as a person
#    installs it (the disk image's app copied to /Applications, the
#    installer run silently, the .deb by apt) and run in a clean home,
#    models double-clicked into it (on Ubuntu, GNOME's thumbnailer draws
#    each model in its real sandbox too), and on Windows and Ubuntu
#    removed again (the AppImage and the tar.xz were step 3). The Intel
#    runner is a VM whose GPU MoltenVK cannot draw on: its double-clicks
#    open the models in the simpler graphics mode, which the launcher
#    chose, and say so once.
#    Wait for green. It runs once, here: publishing does not run it again.
#    The workflow lives in the releases repository, where Actions are free.
#    Steps 4 and 5 in one command, from the main checkout: without --go it
#    checks the build and prints each step word for word; with --go it
#    uploads the draft, dispatches release.yml, waits, and keeps the log,
#    verdicts and pictures in bench/results/real-systems-0.2.0/. The draft
#    stays a draft. --go refuses without GHA_OWNER_ASKED=1: a dispatch is
#    the owner's say, free on a public repository or not.
tools/release/real_systems.sh 0.2.0
GHA_OWNER_ASKED=1 tools/release/real_systems.sh 0.2.0 --go
#    And what else only a runner proves: each installed copy updates itself
#    to this release's own packages (old copies are a throwaway older
#    version of the commit with a small library: 0.1.99, never 0.2.0-pre,
#    since a Mac bundle's version is numbers only), refuses what it must and
#    asks nothing when Off;
#    a key kept in the real login Keychain and Credential Manager across
#    restarts; and what an unsigned first launch shows (pictures). The
#    scenarios are signed here, the run is a throwaway branch's, and the
#    branch, its draft and its runs are deleted after.
tools/update_check.py packages --versions=0.1.99 --out=PRE linux mac windows
tools/update_check.py lay --old PRE/0.1.99/Brickworks-0.1.99-macos-universal.dmg \
  --new dist/0.2.0/Brickworks-0.2.0-macos-universal.dmg --port=8697 --out=LAID/laid-macos
#    ... and laid-windows (setup.exe), laid-windows-zip, laid-ubuntu (.deb), then:
tools/release/runner_check.sh 0.2.0 LAID OUT

# 6. Publish the draft that was checked, for the systems the owner has
#    turned on. Since 2026-12-13 that is Linux alone (the owner: "Linux now,
#    Mac/Win signed"; coming soon for all three from 2026-11-07):
#    --systems=linux takes the macOS and Windows files off the draft
#    real_systems.sh made, gives it a SHA256SUMS, a latest.json and notes
#    of Linux's alone, and publishes it as GitHub's latest. Every 0.19.0
#    copy, on any system, reads the latest release's latest.json and offers
#    whatever newer version its top names, so a Mac's would say 0.2.0 is out
#    and then fail ("The release has no dmg for this system"): the
#    latest.json keeps the feed's top as it was (read from GitHub's latest
#    release, refused unless the app believes it) and gives Linux an entry
#    of its own, which copies of 0.20.0 and later read (docs/UPDATES.md, A
#    release for some systems). A 0.19.0 Linux copy is not told; a Linux
#    person gets it from the download page. The page offers a system a file only when
#    web/releases.json's "offered" names it, which publish writes: the
#    systems of the release it publishes. Every other page's words for the
#    desktop app (home, Plans, Compare, the FAQ, the 404, the docs, in each
#    language) follow the same list when tools/site.py builds the site
#    (tools/offered.py), so this one commit moves them all; a state no page
#    has words for yet (macOS and Windows offered) stops the build until
#    each has its <span data-desktop="..."> or {{desktop ...}}, and
#    tests/test_desktop_claims.py with it. Write the release's four lines in
#    web/download.html's <ul data-highlights="0.2.0"> (their words in
#    web/_lang/<code>.json, tools/site_lang.py). Publishing also pushes the
#    tag v0.2.0 to origin, on the commit that was built: the tag in the
#    releases repository is on its README. A release of every system, once
#    the owner turns macOS and Windows on with their signing, drops
#    --systems: it is the latest, and every installed copy is offered it.
tools/release.py publish --systems=linux --target=<build.json's commit>   # writes web/releases.json
git -c user.name=Xaxis -c user.email=william.neeley@gmail.com \
  commit -m "Brickworks 0.2.0 for Linux, on the download page" web/releases.json
# Not pushed to main and not deployed by hand: the page is a web change,
# and it ships on the next release train with its checks (download, site,
# site_lang and what flows_for names) and every headless probe.
# Send the lead `ready: <sha>`.
# tools/deploy.sh refuses --prod outside ship.sh: 0.15.0's page went live
# by this step's old `git push && tools/deploy.sh --prod` with no check run
# (2026-11-03).

# 7. Check it live: the page offers Linux its build and macOS and Windows
#    none, no other page offers an installer, and every address in the
#    manifest answers.
node tools/web/download_check.mjs --url=https://brickworks.diy/download
node tools/web/coming_soon_check.mjs --url=https://brickworks.diy
tools/release/release_links.sh
```

`gh` here means `env -u GITHUB_TOKEN gh`: this machine's `GITHUB_TOKEN` is
stale and shadows the keyring login. `tools/release.py` drops it itself.

### What "done" means

- `tools/release/desktop.sh 0.2.0` exits 0 and its summary ends `READY
  desk-0.2.0`: every step `ok`, every package listed with its size.
- `tools/release.py build` ends with `built 0.2.0` and its read-back shows
  `Brickworks.app 0.2.0`, `arm64 + x86_64`, a signature on both, and
  `version 0.2.0` on both Windows executables.
- `smoke` ends `... starts, loads the part library, opens a model and takes
  bricks` for the AppImage and the .deb, `..., and traces it at Best` for the
  `--window` run, and its pictures show the example car: drawn
  (`release-linux.png`) and path traced (`release-linux-best.png`), copied
  beside the packages.
- `readback-macos` and `readback-windows` print only `ok` lines, and
  `update-chain` ends with every check `ok`.
- The release workflow is green on all five jobs.
- `publish` prints `ok` for every file: GitHub's SHA-256 matches, and
  `latest.json signed by 2 keys the app carries`.
- Once published, the newest release's manifest is this one, as every
  installed copy will read it:

  ```sh
  curl -sL https://github.com/Xaxis/brickworks-releases/releases/latest/download/latest.json -o /tmp/latest.json
  tools/release.py latest --check /tmp/latest.json
  ```
- `tools/release/release_links.sh` ends `all N addresses ... answer`: every
  release's page and every file in `web/releases.json`, the file at its
  size. `tools/release/ship.sh` holds a deploy until it does.
- The live page's check passes for linux, macos, windows and phone, and a
  file fetched from the live button matches its checksum:

  ```sh
  curl -sLO "$(python3 -c 'import json; r=json.load(open("web/releases.json")); print(r["releases"][0]["files"][0]["url"])')"
  ```

## What a release is made of

| File | What |
|---|---|
| `Brickworks-X-linux-x86_64.AppImage` | one file, runs as it is (FUSE, or `--appimage-extract-and-run`); carries its menu entry, icons and model types |
| `Brickworks-X-linux-amd64.deb` | for Debian and Ubuntu: `/usr/lib/brickworks`, `brickworks` on the PATH, in the menu, opening models, and their pictures in the file manager (`brickworks-thumbnailer`) |
| `Brickworks-X-linux-x86_64.tar.xz` | the same program, as a folder |
| `Brickworks-X-macos-universal.dmg` | `Brickworks.app` (Apple silicon and Intel in one) and an Applications link, laid out to drag one onto the other |
| `Brickworks-X-windows-x86_64-setup.exe` | the per-user installer: no admin, Start menu, Settings ▸ Apps, model types; `/VERYSILENT` for the updater |
| `Brickworks-X-macos-universal.zip`, `Brickworks-X-windows-x86_64.zip` | the packages from before the disk image and the installer, kept for one release (docs/DISTRIBUTION.md) |
| `SHA256SUMS` | `sha256sum -c SHA256SUMS` |
| `latest.json` | the desktop app's update manifest: every package's address, size and SHA-256, signed (docs/UPDATES.md) |

What a person meets with each, and why, is docs/DISTRIBUTION.md. The disk
image is made on Linux as Mozilla makes Firefox's: `mkfs.hfsplus`,
libdmg-hfsplus built from a pinned source (a minute, once), and a
`.DS_Store` written with the pinned `ds_store` and `mac_alias` wheels; it is
read back byte for byte, by `fsck.hfsplus`, and file by file before it is
kept. The installer is NSIS from Ubuntu's packages, unpacked, never
installed (tools/release/windows/brickworks.nsi); its LZMA takes the longest
of any step, about half an hour on a busy box.

Each carries `README.txt` (how to start it, the first-launch steps while it
is unsigned, where saves live), `ATTRIBUTION.md` (the LDraw and LEGO notices
`docs/ATTRIBUTION.md` requires in any distributed build) and
`THIRD-PARTY-NOTICES.txt` (Godot's licence and its components', read from
the engine by `tools/release_notices.gd`).

How it is built:

- **From the commit, not the working tree.** `git archive HEAD` into
  `build/release/stage/`, so a release is exactly a commit, and its stamp
  (`res://release.json`: version, commit, date) says which. Uncommitted
  changes are named and left out.
- **Only the meshes the catalogue names.** The cache carries geometry left
  by older builds (3,924 files, 234 MB at the first release); staging links
  in the 27,364 the catalogue uses, and stops if one is missing or the
  catalogue does not parse (a mesh build half-way through rewriting it).
- **Exported with the presets in `export_presets.cfg`**, the same ones
  `tools/export.sh` uses.
- **The macOS app is signed by rcodesign, never by Godot.** An Apple
  silicon Mac runs nothing unsigned, so without a certificate it is signed
  ad hoc. Godot signs its export too, but 4.7.2 writes its entitlements in
  a DER form that is not Apple's (a bare SET, TRUE as `01`) and lists its
  code directory twice, and macOS 12 and later check both at launch.
  rcodesign re-signs the bundle the way Apple's `codesign` does, and the
  read-back fails a package whose signature has either fault.
- **Archives are reproducible from the commit**: the commit's time inside,
  sorted, owned by nobody.

## Signing: what the owner provides

**docs/SIGNING.md is the current guide**: each account, what it costs, its
steps, and the names to set. Signing turns on by itself for each system
whose whole set is in `.env`, and Windows signs through Azure Trusted Signing
with no command to write. The notes below are older.

Nothing is signed by a certificate yet, so each system asks once before the
first launch, and the download page and every README say how to answer.
The pipeline is ready for both; each switches on by environment variable,
read from `.env` or the shell and never printed.

### macOS: a Developer ID, and notarisation

Without these the app is ad-hoc signed: it runs, but Gatekeeper asks for
**Open Anyway** in System Settings the first time.

1. **Join the Apple Developer Program** as an individual or organisation
   ($99 a year): https://developer.apple.com/programs/
2. **A Developer ID Application certificate.** On a Mac: Xcode > Settings >
   Accounts > Manage Certificates > + > Developer ID Application. Or at
   https://developer.apple.com/account/resources/certificates with a CSR.
   Then export it *with its private key* from Keychain Access as a `.p12`,
   with a password. Keychain Access writes the older PKCS#12 encryption,
   which is the one rcodesign reads; a `.p12` made with OpenSSL 3 is
   refused as "incorrect password" unless it was exported with `-legacy`.
3. **An App Store Connect API key, to notarise.** App Store Connect > Users
   and Access > Integrations > App Store Connect API > Team Keys > +, role
   **Developer**. Download the `.p8` (once only), and note its **Key ID** and
   the **Issuer ID** above the list.
4. In `.env`:

   ```sh
   APPLE_SIGN_P12=/path/to/developer-id.p12
   APPLE_SIGN_P12_PASSWORD=...
   APPLE_NOTARY_KEY=/path/to/AuthKey_XXXXXXXXXX.p8
   APPLE_NOTARY_KEY_ID=XXXXXXXXXX
   APPLE_NOTARY_ISSUER=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
   ```

`tools/release.py build mac` then re-signs the app with the Developer ID and
the hardened runtime, submits it to Apple, waits, and staples the ticket,
using `rcodesign` (pinned and fetched by the tool; it runs on Linux, so no
Mac is needed). The read-back says `developer-id <TEAMID>, hardened runtime`
and `notarisation ticket True`, the page drops its Open Anyway steps, and the
release workflow's `spctl --assess` on a real Mac turns from rejected to
accepted. An Apple ID with an app-specific password also notarises, but only
through Apple's own `notarytool` on a Mac; `rcodesign` needs the API key.

### Windows: a code-signing certificate

Without one, SmartScreen says "Windows protected your PC" and the person
chooses **More info** > **Run anyway**.

Certificates have lived on hardware or in a cloud HSM since June 2023, so a
`.pfx` file is no longer something a CA will issue. The two practical routes:

- **Azure Trusted Signing** (about $10 a month; identity validation for an
  individual or organisation): a Trusted Signing account and certificate
  profile in Azure, signed from Linux with
  [jsign](https://ebourg.github.io/jsign/).
- **An OV or EV certificate from a CA** on a USB token or the CA's cloud
  signing service (SSL.com eSigner, DigiCert KeyLocker, ...), signed with the
  CA's tool, `jsign` or `osslsigncode`.

Either way, the pipeline takes one command that signs one file in place,
with `{file}` where the path goes. In `.env`, for example:

```sh
# Azure Trusted Signing through jsign (az login, or a service principal, first)
WINDOWS_SIGN_COMMAND=jsign --storetype TRUSTEDSIGNING --keystore weu.codesigning.azure.net --storepass "$(az account get-access-token --resource https://codesigning.azure.net -q accessToken -o tsv)" --alias ACCOUNT/PROFILE --tsaurl http://timestamp.acs.microsoft.com --tsmode RFC3161 {file}
```

The build runs it on `Brickworks.exe` and `Brickworks.console.exe`, on the
installer's uninstaller as it is written and on the installer once it is
made, and fails if any still carries no signature afterwards. Even signed,
SmartScreen warns until the certificate has built reputation from
downloads; that fades on its own.

## Where the files go, and why

- **In a public repository of builds only.** The releases lived on
  Xaxis/brickworks until the owner chose to make the source private
  (2026-10-27); a private repository's files answer 404 to everyone else.
  So they live in Xaxis/brickworks-releases, as Gamewright's do in
  Xaxis/gamewright-releases: a README, the release workflow, and the
  releases. `tools/release/releases_repo.sh` made it and copied 0.8.0 and
  0.9.0 there (the older ones stayed behind); `release.py` publishes there.
  Its workflow checks out the source's tools, with
  `BRICKWORKS_SOURCE_TOKEN` (a fine-grained token that reads the source's
  contents and nothing else) once the source is private.
- **GitHub Releases, not Vercel.** A release is 1.7 GB across four
  packages (0.1.0: AppImage 383 MB, tar.xz 255 MB, macOS zip 543 MB,
  Windows zip 521 MB; each unpacks to 1.1-1.2 GB, nearly all of it the
  part library). Vercel takes about 15,000 files and a few hundred MB per
  deployment, and the site deploys in seconds because it carries none of
  it. GitHub allows 2 GiB a file and serves them from its CDN with resumable
  downloads.
- **The page reads `web/releases.json`, not GitHub's API.** The site's
  content security policy (`tools/deploy.sh`) lets a page connect only to
  itself, Anthropic, Wikimedia and the parts store; it is the defence for
  the API key the app holds, and widening it for one page widens it for
  all. A manifest from the same origin also means no third-party request on
  a visit and no rate limit (GitHub's is 60 an hour per address), and every
  link in it is pinned to its release, so the size and SHA-256 on the page
  are exactly those of the file the button fetches. The cost is one site
  deploy per release, which step 6 already is.
- **Versioned file names**, so a download says what it is in the Downloads
  folder. `https://github.com/Xaxis/brickworks-releases/releases/latest` is the
  stable address for a person; the page is the stable address for the
  right file.

## The desktop is free

Since 2026-11-02 (docs/PLANS.md, section 4) no plan gates a download or a
start: every link on the download page is the file's public address, and a
build asks nothing of an account's plan. The paid desktop built dark for
Pro (gated files, a signed token, the Pro screen) was removed before it was
ever switched on, so the releases repo stays public and no build carries a
key. `RELEASES_TOKEN`, when set, is only the link checks' way through
GitHub's API (`tools/release/release_links.sh`).

## What Reelwright does that this does too, and what it does not

Taken from Reelwright's release cycle: `VERSION` as the one version with a
tool that sets it everywhere and a check that it agrees; Keep a Changelog
with a plain paragraph on top of each release; `v<version>` tags; tar.xz and
AppImage for Linux (appimagetool and its runtime pinned by SHA-256, the
runtime passed in so nothing is fetched mid-build); `SHA256SUMS`; a smoke
test that unpacks each package into a clean home and runs it; a release
workflow that runs each package on its own system; and its wording for the
unsigned first launch.

Done differently: the packages live on GitHub Releases in a public
repository of builds only, where Reelwright's repository is private and
serves its own; the disk image is made on Linux with libdmg-hfsplus, where
Reelwright's is made by `hdiutil` on a Mac; nothing is built in CI, because
the part library is not in git; and signing is wired in, by environment,
rather than planned. The Windows installer is NSIS, as Reelwright's is.

## Gotchas

- **Export templates must match the engine**: Godot 4.7.2, in
  `~/.local/share/godot/export_templates/4.7.2.stable/`. The web's two are
  our own build instead (smaller: the modules and classes the app never
  uses left out, and our patches in `tools/web/engine/patches/` put in):
  `tools/web/engine_template.sh build` makes them once per
  recipe into `~/.cache/brickworks/engine/`, and `tools/export.sh web` puts
  them at `build/engine/`, where the web presets point. A new machine runs
  `build` once (about an hour under heavy) before its first web export.
- **A release build is not the editor.** Every probe runs the editor, a
  debug build, and an export template leaves out what is under
  `DEBUG_ENABLED`. 0.12.0's Best refused every shape at `blas_create`
  ("index outside the specified vertex range": Godot 4.7.2 works out an
  index buffer's largest index only in a debug build) while the editor
  traced it in 3 s. So `smoke --window` starts the package in a window and
  asks it over MCP, as a session does, for the car at Best (product look,
  720p), then holds the answer to `tools/release/best_car.png`, the editor's
  render of the same: a picture, path traced (the app says so), no shape
  refused, not blank, and SSIM at least 0.98 on 160 x 90 grey. The 0.13.0
  download scores 0.999 against it; the window's look in place of the
  product's 0.978, the car with its red parts gone 0.906. The sign-in screen
  covers the window of a clean home and the socket answers behind it, as it
  does headless, so no account is needed and nothing in the package lets
  anyone past the screen. The step adds 20 to 25 s once the GPU is free
  (the app up in about 7 s, Best in about 5). When Best's look or the
  car changes on purpose, `tools/release.py best-reference` renders the
  picture again from the editor (an imported checkout, about a minute);
  look at it before committing it. It went stale once: from 11-01 to 12-06
  Best's look changed on purpose (plastic from one colour table, clear parts
  tinted by thickness, a lit white paper for the grey floor, matte tyres),
  nothing built a desktop package, and the first build back failed this
  check alone at 0.889 while the package matched the editor at 1.000. The
  nightly (`desktop.sh nightly`) finds that the next morning now, and since
  desktopback (12-13) `desktop.sh` holds the package to the editor's picture
  at the commit it builds, so a look changed on purpose no longer fails it.
- **A zip extracted by Python loses its executable bits.** `smoke` uses
  `unzip` or `ditto`, which keep them; a person's Finder does too.
- **Nothing of Windows' runs on this machine.** From 12-06 to 12-13 the
  installer was installed and run under Wine here; on 12-10 the owner ruled
  out Wine and every other vendor's program on this box, so `smoke` refuses a
  setup.exe on Linux and `readback --system=windows` reads the installer
  instead. NSIS 3.09's opcodes (11 SetOutPath, 20 File, 45 CreateShortCut,
  51 WriteReg, 62 WriteUninstaller) and its Unicode string codes (1 language,
  2 folder, 3 variable, 4 a literal) are pinned in `release.py`; a new NSIS
  that renumbers them fails the read-back loudly (no Start menu entry, no
  file types), it does not pass it.
- **Windows runs nothing from inside a zip** that needs a file beside it:
  `Brickworks.pck` has to be next to `Brickworks.exe`. The page says
  extract first, for as long as the zip is offered.
- **`hfsplus extract` crashes on a link that leaves the volume**
  (`/Applications`), and `cat` follows links. `write_dmg` checks the link
  with `extractall`; `inspect` on Linux reads only its length.
- **A download from a browser on macOS is quarantined**; one from `gh` or
  `curl` is not. The release workflow therefore proves the signature and the
  launch, not the Gatekeeper prompt; `spctl --assess` is the closest it gets.
