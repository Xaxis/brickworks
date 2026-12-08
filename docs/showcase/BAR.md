# The bar for a build we share

The owner, 2026-11-30: "For now on can you make sure the new builds you share dont fucking suck ass?"

A build the house shares in public (as brickmanbill, as the house account, as a seed, as the week's pick, as a
challenge example, as a docs picture of "a build") carries the owner's name and is the site's shop window. It goes
out only if it is a **front-page build**: one a Rebrickable or Flickr staff pick, The Brothers Brick or a LEGO® fan
site's editor would put on its front page beside real fan MOCs and official sets of the same subject and size.

A score against other AI arms is no bar. Billbuilds' six scored "12/12" against renders of old sets and still read
boxy, cluttered and amateur beside a good fan MOC. The bar is set by real, good builds.

## What a front-page build is

1. **A clear silhouette from 3 m.** At the gallery card's size (about 300 px) you can tell what it is, and the outline
   is deliberate: a shape with a top, a profile and a footprint chosen by a designer, not a stack that ended where
   the bricks ran out. One main mass, one or two secondary ones; nothing sprawling.
2. **Shaping.** Curves, slopes, wedges, rounds and arches wherever the subject curves or tapers; studs-not-on-top
   (SNOT) where a set designer would turn a surface (a hull's side, a car's nose, a facade's detail). Never a
   staircase of bricks standing in for a slope, never a slab where the subject is round.
3. **Colour blocking.** A main colour, a second and one accent, laid out in large deliberate areas that follow the
   form (stripes that wrap, a roof that reads as a roof, a hull line). Dark grey or black for mechanics. Current
   colours only. No speckle of five colours in one face.
4. **Detail at the right scale.** Greebling that reads as machinery, texture that reads as material (masonry, log,
   planks, panelling), and a few story touches. No random 1x1 confetti, no clutter of loose accessories round the
   base, no bare studs where a finished surface would be tiled. Detail supports the silhouette, never hides it.
5. **Finished from every side.** Front, sides and back are designed; nothing open by accident, no gaps that show the
   inside, no hollow box behind a facade unless it is a deliberate dollhouse back.
6. **Sound and stable.** One piece, every part held by a real connection, it stands, nothing over load
   (0 joints over load), every part in a colour it is made in. The Share panel's Tested passes.
7. **An original subject.** Never a set's recreation, no licensed IP (no characters, logos or likenesses of a
   film, game, brand or real named product).
8. **Its size earns its place.** Fewer, smaller, polished beats big and mediocre. A 150-piece build that is clean
   beats a 600-piece build that is busy.

## How it is checked (tools/bench/showcase_gate.py, GATE.txt)

- **References first.** For each subject, 3-5 real photographs of good builds of the same subject and size: about
  half top fan MOCs, half official sets, downloaded once, kept locally (never hotlinked), credited in CREDITS.txt.
- **A blind lineup.** Each trial shows an independent judge (Claude Code, Read only, nothing else in its context)
  our build's picture among the references, every picture under a fresh random name, in a fresh random order, in a
  fresh folder outside any checkout. One reference appears twice (byte-identical twins under two names): that pair
  measures the judge's own spread. The judge is asked which it would put on a LEGO fan site's front page: it ranks
  every picture and says yes or no for each, judging the build's design only (some pictures are photographs, some
  are renders; it is told to ignore the camera, lighting and background).
- **The numbers.** A picture's share in a trial is the fraction of the others it is ranked above. The A/A spread
  is the mean difference between the twins' shares. The official sets are the references CREDITS.txt calls
  "official set".
- **Two tiers** (gatefix, 2026-11-30). The first runs showed the judge says "front page" to the top fan MOCs only
  (in all six cottage r3 trials both fan MOCs got yes and both official sets no), so a yes rule for everything
  would ask fan-MOC tier of every listing. It is asked of what is put first instead:
  - **LISTED** (GATE.txt: `PASS`): mean share at or above the references' mean share minus the A/A spread;
    ranked above every official set of its subject in a majority of the trials; and the lead's go. It may be in
    the gallery.
  - **FEATURED** (GATE.txt: `PASS FEATURED`): all of LISTED, and the judge's "front page" yes in at least half the
    trials. Only such a build may be this week's pick, today's featured model or the first build of the home's
    feed.
  tools/bench/showcase_gate.py prints the tier earned and keeps it in verdict.json; the lead's go writes the line.
- **By eye too.** The lead looks at the hero, side and back (path traced) and at the 3 m thumbnail before any
  publish. A build that passes the judge but not the eye does not go out.
- **The gate is encoded.** tools/web/owner_publish.mjs and tools/web/gallery_seed.mjs refuse a model whose LDraw's
  sha256 has no PASS line in docs/showcase/GATE.txt, and `--list=ID` lists one only with a PASS line for its newest
  file.
- **It must physically work (owner, 2026-12-07: "the roofs don't physically work nor sit flat on the sets").** A
  picture that passed the judge is not a build that holds together, so the same file needs an `AUDIT PASS` line,
  written by the strict physical check (`godot --headless --path . --script src/dev/roof_audit.gd -- --gate FILE`):
  every part seated by its real connection and held to the ground, nothing through another past 2 LDU, roof halves
  that meet at the ridge or are capped by a part joined to both, each half resting past its hinge, and it stands.
  The newest AUDIT line for a file counts. owner_publish also refuses a body whose Tested did not pass all four
  (whole, stands, parts, steps). Nothing else lists a build of the house's: the weekly quick build's cron (api/_prompts.js) and
  tools/showcase.py publish theirs unlisted, and the week's quick build counts listed entries only
  (supabase/prompt_list_listed.sql).
- **Featuring is encoded too.** The site (api/_showcase.js, the GATE.txt a deployment carries) refuses to make a
  build of the house's or BrickManBill's the week's pick (the cron's and the owner's Make it the pick), today's
  featured model or the first build of the home's feed unless its link's last line is `PASS FEATURED`. A library
  set modelled by another, and a build the owner made themselves (an `OWN <link id>` line), is not the house's
  and is put first on its own merits.

A build that fails is unlisted, reversibly, never deleted (owner_publish.mjs --unlist=ID; --list=ID lists it again
once it has a PASS line).
