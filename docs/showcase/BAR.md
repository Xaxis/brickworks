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
- **The numbers.** A picture's share in a trial is the fraction of the others it is ranked above. Ours passes when
  its mean share over the trials is at or above the references' mean share minus the A/A spread (the mean
  difference between the twins' shares). How often the judge says "front page" to it is reported beside that and
  not required: the first runs (2026-11-30) showed the judge says yes to the top fan MOCs only. In all six cottage
  trials, both fan MOCs got yes and both official sets got no. So a yes rule would ask for fan-MOC tier, above the
  bar. The lead's look is the guard above the numbers.
- **By eye too.** The lead looks at the hero, side and back (path traced) and at the 3 m thumbnail before any
  publish. A build that passes the judge but not the eye does not go out.
- **The gate is encoded.** tools/web/owner_publish.mjs and tools/web/gallery_seed.mjs refuse a model whose LDraw's
  sha256 has no PASS line in docs/showcase/GATE.txt.

A build that fails is unlisted, reversibly, never deleted (owner_publish.mjs --unlist=ID; --list=ID lists it again).
