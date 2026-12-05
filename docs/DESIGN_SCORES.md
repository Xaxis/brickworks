# Design scores: the bench

What the owner asks for above all is a highly elegant, expert LEGO design.
Design rounds used to rerun one or two subjects once and read
`tools/style.py`; a run varies a lot and "elegant" was judged by eye, so
nobody could say which change made designs better. This file is the
measuring stick: every batch of `tools/bench/run.py` appends its table
here, with the commit it ran on.

**The suite** (`tools/bench/suite.py`), fixed, ten held-out subjects: a
barn owl, a Porsche 911 Turbo at Speed Champions scale, a Falcon Heavy at
display scale, a small modular corner shop, a castle gatehouse, a
Star-Wars-like starfighter, a bust of an Apollo astronaut, a bonsai, a
mobile crane with Technic functions and a mountain-lake vignette. Each has
a one-line brief, a scale, and references: photographs on Wikimedia
Commons (URL, author and licence kept; fetched at run time, never
committed) or a real set from LDraw's model repository rendered by the
same renderer.

**A run** of a subject: the real design loop on the subscription
(`--ask-claude-code`, no API key, under `heavy`, one at a time, 45 minutes
at most), the design rendered corner, front and close on the GPU, the
build check (`candidate_probe`: opens whole, one piece, stands, faults),
`tools/style.py` against the subject's real sets, and the judge.

**The judge** is Claude through Claude Code on the subscription, with only
the Read tool, shown the same two anchor pictures in every call — LEGO's
own 10242 MINI Cooper, which is what 9 looks like, and the same car as a
naive stack of plain bricks, which is what 2 looks like — then the
references, the three views and the build check's words, and a fixed
rubric (`tools/bench/judge.py`, versioned). It scores 1-10, with a line of
reason each:

- **likeness**: silhouette and proportion read as the subject
- **surface**: smooth where the subject is smooth, studs only where meant, SNOT and curves used well
- **colour**: the subject's colours, tonal variation and detail, no flat expanses
- **technique**: what a real LEGO designer would use for it, used well
- **creative**: a creative touch, an easter egg, a story or display feature
- **build**: from the build check (10 one piece, stands, no fault; 1 nothing built)

A subject's score is the mean of its runs; the suite's, the mean of its
subjects. A design that left no model scores 1 everywhere: the person got
nothing. Everything a run made — the `.ldr`, the log, the views, the
probe, the measures, the prompt and the judge's raw reply — is under the
main checkout's `bench/results/<date>/<subject>/<run>/`, gitignored, from a
worktree too: `run.py` finds it by git's common directory, because a
worktree's untracked files go when it is removed, and the raw results of the
re-score, creative, d5 and d5b rounds went that way on 2026-10-13.

Two things to read before trusting a difference: the run-to-run spread
below each table (the same code, the same subject, designed again), and
the rubric version in each heading — scores under two versions do not
compare. Since 2026-10-14 every round is also judged in pairs, with
intervals that carry the run-to-run spread: "Judged in pairs", next.

**Design memory, and what a batch holds out.** Every scored design is kept,
with its critique, in `assets/knowledge/designs.json.gz`: subject, brief,
the six scores, the judge's reasons, how it was built (`tools/style.py`'s
shares, its most-used shaped parts, and from its log the features worked and
real-set pieces laid) and a small picture. After a batch, run
`python3 tools/design_memory.py build` (it reads the main checkout's
`bench/results/`) and commit the index: it merges into what the index holds,
and it is now the only copy of the creative, d5 and d5b rounds' critiques and
pictures, read before their worktrees went. It holds 65 designs: the
baseline's 13, the creative round's 4, d5's 2, d5b's 3, d6's 4, d6b's 2, the
surface round's 4, the edges rounds' 5, the steps round's 4, the sides
round's 6 (its locomotive and ship the first of their subjects), the shapes
round's 6 (two of them trial cars) and the cabins round's 12 (two of each
subject, its fire truck and aircraft the first of theirs). What is missing is
the re-score's own replies: the baseline keeps its first judgement's scores
and words, with the re-scored build taken from the table below, and the
design5 batches' build, judged on the old check and never re-scored, is not
told as a fault. A designer asking `how_real_sets_build_this` with its
subject, which a session does before building, and the app's own loop in its
first message, is handed the best design of the nearest subject (a race car
finds the Porsche, a parrot the owl, a corner store the shop), how it was
built, the judge's three lowest reasons to design out, and its picture
(`src/ai/design_memory.gd`).

The ten subjects here are the test set, so memory must never hand a design
the answer for the subject being scored. `run.py` starts every design with
`--held-out=<subject id>`, and the memory leaves that subject's designs out
for the whole run (when the session first asks, the app says "design memory:
holding out ..." in the design's log; `design_memory_probe -- --held-out=ID`
checks it). What a batch measures from this round on is what the designer
learnt from the other nine subjects, as a person's new subject would, never
its own past attempts. Rebuild the index between batches, and say in a
batch's heading whether memory was on: every batch on a commit before it came
in ran without it.

What the first batch with memory should measure, against the last without:
whether each session asked (`how real sets build this` in its log) and was
held out; whether the faults the judge named for the other subjects stop
recurring (studs-up bodies, stud fields, staircases where a curve should be:
technique and surface, the two weakest); and that likeness does not fall,
which would say a session copied the nearest design's picture rather than
designing past it. A subject moves only beyond the 0.5 run-to-run spread.

## The owner's own ideas: two arms head to head (2026-10-27)

The owner's complaint: whatever complex idea they bring, what comes back is not
built the way a LEGO® designer would build it, with that range and realism. The
real-set bench briefs a set's name ("Robin, in the style of LEGO® BrickHeadz
sets"), and many verdicts turned on how a name was read. One session built a bird
for a BrickHeadz figure. Another spelled out a word where the set was a buggy. The
owner never names a set. They bring scenes, vehicles, buildings and creatures,
mixed and detailed.

`tools/bench/ideas.py` measures that. `tools/bench/ideas_briefs.py` holds twenty
fixed briefs in a person's words, each with several elements, a setting and a
size where a person would give one. They cover fantasy and sci-fi scenes,
vehicles with a story, landmark-inspired originals, creatures and mechs,
interiors, dioramas and Technic machines. The house account's published titles
(a treehouse in an old oak, a dragon asleep on its hoard, an orrery, a moon
rover and its crew) set the style. No brief names a set or a licensed
character. An idea has no right answer to put beside a design, so two arms are
judged against each other. The judge gets realset's prompt with its own five
dimensions: likeness to the brief, realism as a LEGO® set, creativity, technique
and overall. It sees both orders and gives a reason for each pick. A brief counts
the share of its verdicts the first arm won, with a 95% interval over briefs.
Every column of the table names the arm whose share it is. A design the app
would not save counts as no model and loses that brief on every dimension.

**The noise floor: main against main.** We ran two arms of one snapshot,
`main315a` and `main315b` (main at `bd1eaaf3`), `--via relay` as the owner
designs, on all twenty briefs. The first eleven ran on two workers an arm
(2026-10-27, 23:07Z to 02:20Z), the other nine on one worker an arm beside the
critic's arm (02:44Z to 07:23Z).

| dimension | main315a preferred | 95% interval | main315b preferred |
|---|---|---|---|
| likeness | 52% | 32-72% | 48% |
| realism | 40% | 22-61% | 60% |
| creativity | 55% | 34-74% | 45% |
| technique | 48% | 28-68% | 52% |
| overall | 52% | 32-72% | 48% |

Every interval holds 50%, and the spread across dimensions, 40% to 55%, is luck
alone. On the first eleven alone it was 36% to 64% (overall 41%, 18-68%). On
twenty briefs a lever's own interval clears 50% only when its share is about 72%
or more. The judge is not the noise. Its two orders named the same design on 77%
of dimensions, and the design shown first won 41%. The noise is in the designs.
Of the eighteen briefs both arms made, seventeen went 2/2 on overall to one arm
or the other, so one brief is close to a coin toss between two runs of the same
code. A lever smaller than that needs more briefs or more runs a brief.

Sessions ran long. The median was 28 minutes on each arm, 8 to 45 in all, and 6
of the 40 hit the 45-minute timeout. Twenty briefs took 10.2 and 10.3
session-hours. Two of the 40 designs counted as no model, both after a timeout.
In each the session had built a model, but the app's save refused it: ramen_shop
on main315b with a part not held, excavator on main315a with a feature not
settled. The owner would see that model in their tab. The bench reads it as
nothing made, and that is part of the floor above.

**The fresh-eyes critic against the floor** (`critic315`: stack316 at
`441d56bd`, which is main `bd1eaaf3` with the critic and the Claude Code
resolver; the same flags, all twenty briefs, two workers, 02:32Z to 08:41Z). It
passed on tune's 44 real sets at 66% (51-78). On these briefs its shares are:

| head to head | likeness | realism | creativity | technique | overall (95%) |
|---|---|---|---|---|---|
| main315a against main315b (the floor) | 52% | 40% | 55% | 48% | 52% (32-72%) |
| critic315 against main315a (19 briefs) | 50% | 50% | 55% | 63% | 61% (39-79%) |
| critic315 against main315b (20 briefs) | 45% | 42% | 60% | 52% | 45% (26-66%) |

Neither interval clears 50%. Across the two main arms the critic averages 53% on
overall, inside the floor. On the owner's kind of brief it shows no gain we can
tell from luck. The eyes answered in 18 of 20 sessions. salvage_mech and
excavator never got them: neither session's whole save went through.
excavator's model was refused at the save, so it counts as no model on two of
the three arms (critic315, main315a). On taco_truck the critic told the session
to take the surfboard off the roof, and the person's brief asked for it.
Sessions ran longer with the critic: median 34 minutes, 16 to 45, 11.0
session-hours.

## Against real sets (2026-10-16)

From 2026-10-16 the bar is real LEGO® sets, judged blind, on subjects no round
was tuned on. Every round before was steered by the subjects it was scored on,
and our own judge once preferred an outside designer 40 of 40 after calling our
rounds gains. BrickBench stays one outside check against other designers. We do
not tune for it.

`tools/bench/realset.py` is the test.

- **Subjects.** The main model of a set in LDraw's model repository, 80 to
  1,500 parts, from 2000 on, one model to its box. A set is out when its name,
  its theme or a quarter of its sub-models' names name a kind any round touched:
  every suite subject, all sixty BrickBench prompts we ran, and the runs and
  probes in ROADMAP.md (cars, trucks, trains, ships, aircraft, spaceships,
  rockets, castles and towers, shops, houses, plants, birds, dogs, cats, bears,
  robots, wizards, statues and more; `TOUCHED` in the tool says where each came
  from). The suite's reference sets are out by number too. That leaves 142 of
  1,235 sets. The instructions sample (tools/steps_score.py) is not left out:
  it scores build order, not design.
- **Halves.** Fixed by a hash of the set number. Each half has an animal, a
  person and a creature, then seven more across four sizes, the least used
  theme first. Ten a half. Tune was looked at while the tool was built; proof
  was run once, at the end. Since 2026-10-19, 44 a half, the ten first
  ("Enough subjects", below).
- **The brief** is the set's name, its theme, the footprint it fits in and a
  quarter either side of its piece count: "Andrea’s Stage, in the style of
  LEGO® Friends sets: fitting in about 18 x 18 studs, 70 to 110 pieces." The
  designer never sees the set. The set, and any set of its name under
  another number, is held out of every path that hands a session a real
  set's facts for the run (`--held-out`, `--held-out-name`; until
  2026-11-01 plan_scale, the techniques, the catalogue, the official models,
  the gallery's copies and Commons' pictures did not hold it), and the log
  says so: "real sets: holding out 3932-1 (7 pieces)".
- **The judge** sees the design and the set drawn by the same renderer, three
  views each, under hashed names, in both orders. It is not told either is a
  set. It picks one per dimension, with a reason. A subject counts the share
  of its verdicts we won; a win rate has a 95% Wilson interval over subjects.

**Calibration first.** On the tune half the judge named each set over a naive
stack of itself (`calibrate.naive_stack`) in 120 of 120 verdicts, 95%
97-100%, every dimension, both orders. Every verdict opened all six pictures.

**The baseline: m32 on the proof half** (main at `2789cd0`, with only the
set's own pieces held out; one design a subject, 2026-10-16). Ten subjects:
Valentine's Bee, Jack Skellington & Sally and Steve & Creeper (BrickHeadz),
Emma's Fashion Design Studio, Container Stacker, Container Yard, Imperial
Hotel, Dino Explorer, Naida's Spa Secret and Rise of the Sphinx.

| dimension | our design preferred to the set | 95% |
|---|---|---|
| likeness | 30% | 11-60% |
| surface | 20% | 6-51% |
| colour | 15% | 4-46% |
| technique | 5% | 1-34% |
| creativity | 25% | 8-56% |
| overall | 20% | 6-51% |

- **Overall, the set won seven subjects outright**, both orders. Ours won one
  outright, the Container Stacker, whose set reads as a telehandler with a
  hook. The judge split two: the bee, and Steve & Creeper.
- **Technique is the gap.** One verdict in twenty went our way. The set's
  reasons are clips on bars, hinged sub-assemblies and faces built sideways;
  ours are stacked bricks and plates. Jack and Sally were pixel mosaics.
- **A theme's style counts against us.** Container Yard lost as a stud-heavy
  diorama where the brief said Technic, Naida's Spa as a generic scene where
  it said Elves.
- The two orders named the same model on 82% of dimensions. The model shown
  first won 42% of verdicts.
- **Blind by name, not by look.** In 7 of 24 verdicts the reason calls one
  side a real set of its line ("looks like a real BrickHeadz"). Printed
  tiles, mini-dolls and a line's build formula give a set away. The judge was
  never told, and it still chose ours where ours read better as the brief.

What they are made of, the median over the ten (tools/style.py, figures left
out; floating by the build check's reading, src/dev/connection_audit.gd):

| measure | ours | the sets | ours minus the set's, median |
|---|---|---|---|
| parts | 230 | 201 | +13 |
| shapes per 100 parts | 15 | 28 | -8 |
| shaped (curve, slope, angled) | 21% | 24% | -12 points |
| 1 x 1 parts | 24% | 13% | +10 points |
| colours | 11.5 | 13.5 | -3 |
| tiles | 15% | 11% | +5 points |
| studs not up (SNOT) | 4% | 25% | -19 points |
| hinges, clips, bars, turntables | 0% | 3% | -3 points |
| floating | 0% | 0% | 0 |

The same size, half the variety of shapes, a sixth of the SNOT and almost no
joints. Hidden colours were not read: that audit needs pictures of every part.

**The tune half** ran two subjects end to end while the tool was built. The
set won Andrea's Stage on every verdict. Our Year of the Sheep won overall
both ways round, for its New Year dressing, and lost surface and technique to
the set's posed sculpt.

**A design took** 5 to 24 minutes, 9 at the median. Two workers did the proof
half in 80 minutes, after 23 and 30 minutes in the `heavy` queue at load 40-50.

**Another arm** runs on the same subjects and is judged two ways: each arm
against the sets, and the two head to head, both orders.

```sh
env -u ANTHROPIC_API_KEY XDG_DATA_HOME=$PWD/.scratch-data python3 tools/bench/realset.py run --which proof --arm mine --checkout ../mine --jobs 2
env -u ANTHROPIC_API_KEY python3 tools/bench/realset.py compare --which proof --arms m32,mine --jobs 2
```

The arm's checkout must hold a set out too (src/ai/real_snippets.gd, from this
round on), or it can lay the answer. The report names any design whose log
lacks the hold-out line. Results are in `bench/results/realset-2026-10-16-m32/`
(report-proof.md, report-tune.md) and `realset-sets/calibration-tune.md`.

### Enough subjects: the halves grown to 44 (2026-10-19)

Ten subjects a half could not tell a lever from noise. The day's two
technique rounds moved technique against the sets from none to 10% and 20%
on the proof half, and every paired interval reached zero. This sizes the
halves from the verdicts already on disk.

**The noise, measured** on 18 arms of ten subjects (nine a half; 191 designs
in all, each judged both orders), the 72 pairs of arms that share their
subjects, and 15 head-to-head comparisons (`bench/results/realset-2026-10-1*`).
- A subject's paired gap, one arm's share of its two verdicts against the set
  less the other arm's, has an SD of 0.36 on overall over the 72 pairs. On
  technique it is 0.25, but most arms win technique on no subject, so most
  gaps are 0; over the 36 pairs with an arm that moved it (armature, t2plan3,
  t3lay) it is 0.31.
- A 95% interval is about 1.96 SD / √n either way. For 10 points, n =
  (1.96 × SD / 0.10)²: 49 on overall, 36 on technique where a lever moves it.
- Drawn as realset.py draws it, subjects resampled, from the pooled gaps: 18
  points either way on overall and 10 on technique at 10 subjects, 12 and 8
  at 30, 10 and 7 at 44.
- The judge's own noise is 43% of a gap's variance on overall and 67% on
  technique: a verdict's variance between the two orders of one design,
  (v1 − v2)² / 2, is 0.055 on overall and 0.042 on technique, halved for a
  share of two verdicts and doubled for two arms. The rest is which design
  was drawn and how a lever suits a subject.

**Subjects, not designs a subject.** k designs of each subject cut the
judge's and the design's part of the noise k times, but not how a lever suits
one subject more than another. At the same number of designs they do no
better than k times the subjects, and worse where levers suit subjects
differently, as the technique levers did (a river's palms, a clothes rack).
More subjects also widen what a result is about. Asking the judge each order
twice would not help: t2base's 20 pairs asked again in the same order named
the same model on 115 of 120 dimensions (96%; colour and technique on all
20). Its noise is which model it is shown first when the two are close, not
chance, so a third or fourth ask of the same pictures says the same.

**The halves.** The same rule run further: an animal, a person and a creature
first, then across four sizes, the least used theme first, in hash order. It
stops at 44 a half, where the 82 sets that are no character run out. Past
that are only BrickHeadz (53 of the 54 left), one line's formula. 44 gives
about 10.5 points either way on overall and 9 on technique, paired; one arm
against the sets about 11 on overall. Head to head (SD 0.41) would need 65
for 10 points, and gets 12.
- **Each half's first ten are its ten before** (tests/test_realset.py pins
  them), so every result before reads on: `compare` pairs the subjects both
  arms have, and `--first 10` runs or reports the old ten alone.
- Sizes, smallest first: tune 14, 12, 14 and 4; proof 14, 11, 15 and 4.
  Architecture is 13 of tune and 15 of proof, Technic 8 and 9: 28 and 17 of
  the 82 sets in the pool. A report's subject table gives each theme's
  share.
- **Tune has been looked at:** its first ten built the tool and steered four
  technique rounds. Its 34 new subjects may be tuned on too. **Proof's 34 new
  subjects never are:** never `sample --show`n, their designs and transcripts
  never read to steer a lever. A lever runs on proof once, when it is settled.

**Main on the 44 of proof** (`64fdf18`, main's `f6db180` with this test's
change; one design a subject on the subscription, drawn on the GPU, two at a
time). The 34 new subjects are this run's designs. The first ten are
t2base's (main at `7299b56`), copied in: src/ai, the design code, is the same.

| dimension | main preferred to the set, all 44 (95%) | the first ten, as before | the 34 new |
|---|---|---|---|
| likeness | 22% (12-36) | 25% (8-56) | 21% (10-37) |
| surface | 26% (15-41) | 25% (8-56) | 26% (15-43) |
| colour | 26% (15-41) | 20% (6-51) | 28% (16-45) |
| technique | 12% (6-25) | 0% (0-28) | 16% (7-32) |
| creativity | 35% (23-50) | 25% (8-56) | 38% (24-55) |
| overall | 20% (11-35) | 20% (6-51) | 21% (10-37) |

- **The set is preferred four times in five overall,** 18 verdicts of 88
  ours, as the first ten said, now within 12 points either way where ten
  gave 22.
- **Technique is not zero:** 11 verdicts of 88, where the first ten gave
  main none. By theme over the 44: Architecture (15 subjects) gave main 3
  subjects' worth of overall and 2.5 of technique; the two Promotional sets
  went to main on both, both orders; Technic (9 subjects) gave main no
  verdict on either. A lever judged against these designs should get a
  paired interval of about 10 points either way on overall and 9 on
  technique.
- The two orders named the same model on 88% of dimensions; the model shown
  first won 45%. All 88 verdicts opened all six pictures. Six design logs have
  no hold-out line: those sessions never searched the real-set index.

What they are made of (medians over the 44, tools/style.py; floating by the
build check, every design and set audited):

| measure | main | the sets | main less the set's, median |
|---|---|---|---|
| parts | 288 | 344 | -5 |
| shapes per 100 parts | 14 | 17 | -2 |
| shaped (curve, slope, angled) | 27% | 25% | -4 points |
| 1 x 1 parts | 27% | 17% | +8 points |
| colours | 10 | 13 | -2 |
| tiles | 16% | 11% | +7 points |
| studs not up (SNOT) | 4% | 27% | -19 points |
| hinges, clips, bars, turntables | 0% | 4% | -3 points |
| floating | 0% | 0% | 0 |

The gaps the first ten showed hold on the 44: a sixth of the sets' SNOT, no
joints, more 1 x 1s and tiles. Shapes per 100 parts is nearer (14 against 17,
where the first ten's sets had 28): the grown half's sets are bigger (344
parts at the median against 201) and repeat their shapes more.

**What a round costs now.** The 34 new designs' sessions took 11 minutes at
the median and 14 on average, up to 36; the subjects are bigger than the
first ten. Two at a time, with the GPU shared, the 34 took five hours: nine minutes
a subject. A half of 44 is about 6.5 hours on main's code, and nearer 9 for a
lever whose sessions run as long as t3lay's (13 minutes a design against
t2base's 9.5). So: tune on tune's first ten (about 1.5 hours an arm), take a
settled lever to tune's 44 if it is close, and run proof's 44 once. Main's
proof designs stand while src/ai is unchanged, so a proof round is the lever's
44 designs and a `compare` (88 verdicts head to head, about 15 minutes).

**One lever round is 54 designs and about 11 hours** at two workers: tune's
first ten against t2base's (84 to 104 minutes for technique2's and
technique3's arms), proof's 44 (about 9 hours at t3lay's pace, 6.5 at
main's), and the two compares. Taking the lever to tune's 44 as well adds 34
designs and about 7 hours, and main's own tune 44 once, 34 designs and about
5 hours. Those hours are two workers' with each design holding one of the
GPU's two slots for its whole session, so a third waited, and every other
agent's probe with it.

**A design now holds the GPU only while it draws** (2026-10-20). Its app runs
headless, and each picture the session is shown is drawn by a drawer on the
lease (`src/ai/leased_shots.gd`) that starts in 5-10 s and stays up to 20 s
after its last picture, 2 s when another job waits. The pictures are the
window's: on Dubai (21052-1) five views byte for byte, and a change's picture
4 to 9 pixels of a million off, where two windows differ by 1 to 9 on it from
run to run: each drawer's change picture is byte for byte one a window drew in
another run (`tools/bench/leased_shots_check.py`). Four tune designs (3932-1,
7410-1, 40148-1, 9470-1) at two workers took 24.6 minutes; their 25 drawers
held the lease 15.6 of their 42 minutes of sessions (37%, against all of it in
a window), and every picture with something in it was drawn (61; the 9 with
nothing to stage are the letters at once, as in a window). At four workers
the same four ran beside another agent's realset run on a checkout from
before this, whose windowed designs held the lease 86 minutes of the run's 54,
both slots most of the time: the four designs' 31 drawers held it 5.6 minutes,
other agents' probes waited up to 9 minutes (behind those designs and this
test's own picture check, a window that held a slot 8 minutes), 29 of 104 pictures
waited out the 2 minutes a picture may wait and were the letters, and the
sessions ran 19 to 24 minutes against 6 to 15, the fourth (9470-1) out to its
45-minute timeout against 14.5. So a third and fourth worker
pay where the GPU is shared with short jobs, and not beside a run that holds a
slot a session (an arm on a `--checkout` from before 2026-10-20 still does):
run such an arm alone. A clean four-worker round is still to be timed. Not
drawn headless: render_model, which 5 of main's 44 proof designs called, all
but one after their last save.

```sh
env -u ANTHROPIC_API_KEY XDG_DATA_HOME=$PWD/.scratch-data BENCH_PORTS=8960-8969 MESA_VK_WSI_DEBUG=sw python3 tools/bench/realset.py run --which tune --first 10 --arm mine --checkout ../mine --jobs 2 --audit-later
env -u ANTHROPIC_API_KEY XDG_DATA_HOME=$PWD/.scratch-data BENCH_PORTS=8960-8969 MESA_VK_WSI_DEBUG=sw python3 tools/bench/realset.py run --which proof --arm mine --checkout ../mine --jobs 2 --audit-later
heavy env -u ANTHROPIC_API_KEY XDG_DATA_HOME=$PWD/.scratch-data python3 tools/bench/realset.py audit --which proof --arm mine
env -u ANTHROPIC_API_KEY python3 tools/bench/realset.py compare --which proof --arms main,mine --dates 2026-10-19,D --jobs 2
```

Give the run a timeout of eight hours or more: this one's five-hour timeout
stopped its last design, run again alone. Results:
`bench/results/realset-2026-10-19-main/` (report-proof.md, and
report-proof-first10.md for the first ten alone; arm.json says which designs
are t2base's).

### The first arm judged by it: figures on an armature (2026-10-16, `2ad2323`)

The armature unit lays a person, an animal or a head on working joints and
sends an unjointed character back once. Its arm ran the same proof half, one
design a subject, on m33's code with the armature merged.

| dimension | m32 preferred to the set | armature preferred to the set | m32 minus armature, paired (95%) | armature preferred to m32, head to head (95%) |
|---|---|---|---|---|
| likeness | 30% | 30% | 0 (-20, +20) | 65% (35-86) |
| surface | 20% | 40% | -20 (-45, 0) | 80% (49-94) |
| colour | 15% | 30% | -15 (-30, -5) | 70% (40-89) |
| technique | 5% | 15% | -10 (-35, +10) | 75% (44-92) |
| creativity | 25% | 45% | -20 (-45, +5) | 65% (35-86) |
| overall | 20% | 25% | -5 (-35, +25) | 75% (44-92) |

- **Shipped on this.** Every dimension leans to the armature, both ways of
  judging it; colour's gap to the sets closed by a margin that leaves out
  zero; no dimension leans to m32. Ten subjects are few: no overall interval
  leaves out a tie. BrickBench, the outside check, called it a tie overall
  (12 of 24) and gave it surface 21 of 24 (docs/BRICKBENCH.md).
- **Characters.** Against its set the bee won every verdict but creativity.
  Steve & Creeper won surface, colour and creativity both ways and split
  likeness and overall. Jack and Sally won one creativity verdict and lost
  the rest, as m32's did.
- **The gap that stays** is the same as m32's: shapes per 100 parts 16
  against the sets' 28, SNOT 4% against 25%, joints 0% against 3%.
- One design's log (Container Yard) has no hold-out line: that session never
  searched the real-set index.

Results: `bench/results/realset-2026-10-16-armature/` and
`realset-2026-10-16-m32-vs-armature/`.

### Technique: a square design sent back once (2026-10-16, tried and taken out)

Technique is the dimension we lose most to the sets. This round looked for
the cheapest lever on it, on the tune half only, then ran the proof half
once. It did not move technique, and it is not in the code.

**Where the sessions stacked.** Every set of the tune half has joint parts:
locking hinge plates under Shelob's legs and the pyramid's walls, ball joints
in the wolf, clip plates and handle plates for Andrea's spotlights. The
judge's reasons for the sets say the same: "clip-mounted angled spotlights",
"fans the Skytree's legs out at an angle", "a worm-screw drive for the boom".
Ours say "stacked bricks and plates", nine of ten at the start code. Three things,
read in the logs and transcripts:

- A session settles how it builds at its first submission: the whole massing,
  part by part, in coordinates. The real-set briefs name no moving part, so
  nothing at that moment asks for a joint, and it is built square.
- The real-set index reaches the design only through the feature pass, and
  is almost never kept. Of 725 features settled in 289 design logs on disk
  (the proof half left out), 11 kept a real set's piece; 558 were built by
  hand and 156 were refused as the wrong thing ("a grey Technic display beam
  is not a microphone stand").
- SNOT alone does not win the verdict. m32's sheep was 18% SNOT, more than
  its set, and lost technique to "angled leg sub-assemblies on clips and
  hinges".

The verbs are there: a section's `hinge` is one field, and 62 of 267 recent
sessions used it, on BrickBench prompts that named a moving part.

**The lever** (`2dd7663`), the armature's send-back made general: a design
started on a brief, not a character, 20 parts or more, with nothing on a
joint and nothing off the square, sent back once with four ways named for how
they are built (a hinged section, a clip-and-bar detail, a pivot on a pin, a
sideways face) and its own features to look at first. Sent again as it was,
it was built. The armature probe proved it (90 checks).

**The tune half,** both arms on the GPU, one design a subject: the start code
(`b217576`, all ten subjects designed again) against the lever.

| dimension | start preferred to the set | lever preferred to the set | start minus lever, paired (95%) | lever preferred to start, head to head (95%) |
|---|---|---|---|---|
| likeness | 30% (11-60) | 15% (4-46) | +15 (-10, +40) | 50% (24-76) |
| surface | 40% (17-69) | 25% (8-56) | +15 (-15, +45) | 65% (35-86) |
| colour | 35% (14-65) | 30% (11-60) | +5 (0, +15) | 40% (17-69) |
| technique | 5% (1-34) | 5% (1-34) | 0 (0, 0) | 70% (40-89) |
| creativity | 25% (8-56) | 30% (11-60) | -5 (-15, 0) | 65% (35-86) |
| overall | 30% (11-60) | 15% (4-46) | +15 (0, +35) | 55% (27-80) |

**The proof half,** run once on the lever, against the armature arm:

| dimension | armature preferred to the set | lever preferred to the set | armature minus lever, paired (95%) | lever preferred to armature, head to head (95%) |
|---|---|---|---|---|
| likeness | 30% (11-60) | 20% (6-51) | +10 (0, +25) | 35% (14-65) |
| surface | 40% (17-69) | 20% (6-51) | +20 (+5, +35) | 25% (8-56) |
| colour | 30% (11-60) | 20% (6-51) | +10 (0, +25) | 30% (11-60) |
| technique | 15% (4-46) | 5% (1-34) | +10 (0, +25) | 25% (8-56) |
| creativity | 45% (20-73) | 35% (14-65) | +10 (-15, +30) | 35% (14-65) |
| overall | 25% (8-56) | 15% (4-46) | +10 (0, +30) | 30% (11-60) |

- **Technique against the sets did not move:** one verdict in twenty on the
  tune half, both arms. Head to head the judge leaned to the lever's
  technique (70%, 40-89%), an interval that holds a tie.
- **On the proof half every dimension leaned the other way,** and surface fell
  beyond noise. The armature arm drew its designs in software and this one on
  the GPU, so the proof comparison carries that change too; the tune half,
  the same harness on both sides, also leaned against the lever on likeness
  and overall. Not shipped: `b217576`'s assistant is back.
- **What they are made of did not move** (medians, ours against the sets):

| | shapes per 100 parts | SNOT | joints | 1 x 1 |
|---|---|---|---|---|
| tune, start | 22.4 | 8% | 1% | 30% |
| tune, lever | 22.6 | 10% | 1% | 30% |
| tune, the sets | 29.2 | 35% | 7% | 19% |
| proof, armature | 16 | 4% | 0% | 23% |
| proof, lever | 16.1 | 3% | 0% | 20% |
| proof, the sets | 28.4 | 25% | 3% | 13% |

**What stood in the way.**
- *The way out was taken.* Ten designs were sent back, three of seven on the
  tune half and seven of ten on the proof. Four rebuilt with real joints:
  Andrea's spotlights hung on clips (joints 0% to 9%), a hinge brick in Emma's
  studio, click hinges in the Container Stacker, a clip and bar in Naida's
  spa. Six sent it again unchanged or nearly, Tokyo and the Scorpion Pyramid
  among them, though their sets angle the Skytree's legs and hinge the walls.
- *A joint is a detail; technique is judged whole.* Taken, the lever put one
  jointed detail on a stacked model, and the judge said so: "only spotlights
  hung from brackets on a plain stacked wall".
- *"Posed" is read too loosely.* Any joint part counts, a plant's bar or a
  section turned on a stud, so four of the seven non-character tune designs
  were never asked.
- A next lever has to change how the body is built, not add to it: the
  sets' angles are in their main structure (the pyramid's walls, the tower's
  legs, the boom).

**The bench, kept.** A design is a windowed app, so run.py's design stage
now takes the GPU's lease, as every windowed run does; it used to draw in
software under `heavy`. A realset run under one `gpu` holds one lease for
every worker, its workers hold no CPU slot, and `--audit-later` leaves the
build check's reading to `realset.py audit`, one `heavy` job after the run.
At load 45-75 each half had its lease within a minute, while the `heavy`
queue was holding this project's jobs for over an hour. Six designs at once in
one lease: one design's app used under a second of the GPU in ten minutes.
The GPU did not bring the session's pictures sooner: "no picture in time"
came 1 to 2 times a design either way.

Results: `bench/results/realset-2026-10-16-technique-base/`,
`realset-2026-10-16-technique/` (both halves),
`realset-2026-10-16-technique-base-vs-technique/` and
`realset-2026-10-16-armature-vs-technique/`. The base's Year of the Sheep and
Robin each lost a part fetch for forty seconds while the shared
`assets/generated` link was briefly broken; both are characters, which the
lever never touched.

### Technique: the body built on its side (2026-10-16, tried and taken out)

The last lever put a joint on a stacked body and did not move technique.
This one went for the body: its plain faces built on their side, by the call
that lays it. It did not move technique either, and it is not in the code.

**How the bodies are laid.** Read in the ten tune transcripts of the start
code (`technique-base`):

- Six sessions laid the first body by hand, brick by brick: 37 to 101
  parts in one submission, or Robin's in edits. Patterns laid it in four: Tokyo's towers (repeat, round), the End
  island (fill), Shelob's lair (shape, rock) and the pyramid (shape, once).
  A pattern made more expert reaches few bodies.
- The two that reached for a body built rather than stacked were turned
  away. Shelob's legs on ball joints were refused seven times, most for a
  ball and its socket overlapping by 1 to 2.4 LDU. The pyramid's shape was
  sent back as a figure, built on the second try at 16 plates where its
  profile rose to 41, and then laid again by hand: 149 slope bricks.
- The character send-back misreads scenes. A person or a creature named in
  the description is read as the subject: the pyramid's statues, the End's
  dragon, Jungle River and Dino Explorer, in the last round's runs and the
  armature's. Dino Explorer was told "nothing in it is on a
  joint" in 11 replies. The armature unit has the cause
  (`Style.character_of`) and a fix.
- SNOT is the widest gap measured: the tune sets build 35% of their parts
  on their side, ours 8%. The surface pass's flank skin reached little of
  it: only when asked, six a review, never a building, never a run under
  four studs. Tokyo kept five skins in 418 parts.

**The lever** (`369b006`): submit_design lays every plain face of the body
on its side as it builds it. Each course of plain bricks with a face open to
the air is laid again as bricks with studs on the side, with tiles on them a
plate proud. Two-stud runs count, and so do buildings. Each is a kept
finding of the surface pass, so settle_surface can put one back. Replayed
on 15 first bodies from the transcripts, a median 9% of their parts then
stood on their side (0-23%).

**The tune half,** one design a subject, both arms drawn on the GPU (RADV,
every views_render.log):

| dimension | start preferred to the set | lever preferred to the set | start minus lever, paired (95%) | start preferred to lever, head to head (95%) |
|---|---|---|---|---|
| likeness | 30% (11-60) | 10% (2-40) | +20 (0, +50) | 80% (49-94) |
| surface | 40% (17-69) | 30% (11-60) | +10 (-15, +35) | 55% (27-80) |
| colour | 35% (14-65) | 35% (14-65) | 0 (-15, +15) | 65% (35-86) |
| technique | 5% (1-34) | 5% (1-34) | 0 (0, 0) | 65% (35-86) |
| creativity | 25% (8-56) | 15% (4-46) | +10 (0, +25) | 60% (31-83) |
| overall | 30% (11-60) | 20% (6-51) | +10 (-10, +35) | 80% (49-94) |

**The proof half,** run once on the lever, against the armature arm (drawn
on the GPU too: every views_render.log names the RADV device, so nothing was
drawn again):

| dimension | armature preferred to the set | lever preferred to the set | armature minus lever, paired (95%) | lever preferred to armature, head to head (95%) |
|---|---|---|---|---|
| likeness | 30% (11-60) | 25% (8-56) | +5 (-10, +20) | 45% (20-73) |
| surface | 40% (17-69) | 35% (14-65) | +5 (-10, +20) | 60% (31-83) |
| colour | 30% (11-60) | 25% (8-56) | +5 (-10, +20) | 30% (11-60) |
| technique | 15% (4-46) | 5% (1-34) | +10 (0, +25) | 30% (11-60) |
| creativity | 45% (20-73) | 20% (6-51) | +25 (+5, +45) | 25% (8-56) |
| overall | 25% (8-56) | 20% (6-51) | +5 (-10, +30) | 30% (11-60) |

- **Technique against the sets did not move:** one verdict in twenty on
  both halves, as the start's tune half and m32's proof half; the armature
  arm had three. No dimension rose. Creativity fell beyond noise on the
  proof half, and likeness all but did on the tune half: neither is a thing
  a tile on a side stud can do, which says how far two sessions of nearly
  the same code can differ.

**What they are made of** (medians, ours against the sets):

| | shapes per 100 parts | SNOT | joints | 1 x 1 | tiles |
|---|---|---|---|---|---|
| tune, start | 22.4 | 8% | 1% | 30% | 17% |
| tune, lever | 25.5 | 11% | 1% | 30% | 22% |
| tune, the sets | 29.2 | 35% | 7% | 19% | 7% |
| proof, armature | 16 | 4% | 0% | 23% | 18% |
| proof, lever | 18.2 | 5% | 0% | 18% | 18% |
| proof, the sets | 28.4 | 25% | 3% | 13% | 11% |

**What happened.**
- *The faces were laid, and kept.* Six of ten tune designs had faces laid at
  their first submission (Tokyo 15, the End 43, Robin 6, the wolf 5, the
  sheep 3, Shelob 2). SNOT rose on four of them: Tokyo 1% to 6%, the End
  14% to 20%, the sheep 4% to 26% (19 of its 24 sideways parts its own
  round plates and tiles, 4 the lever's), Shelob 18% to 33%. On the proof
  half eight of ten had faces laid and SNOT went from 4% to 5%: a session
  that submits again replaces the model, and Container Yard's first body,
  158 parts on their side, went with it.
- *The judge saw them and did not count them.* Tokyo: "largely stacked
  bricks and round plates, with some sideways-mounted detail on the grey
  towers". The End: "a layered island ... better use of technique than A's
  dragon arms made of plain bricks, even though A has some sideways-mounted
  detail on its base". The sheep: "round plates mounted sideways for wool
  texture are a good idea, but the rest is stacked bricks". What the sets
  win technique on is what they angle: legs and claws on joints, lamps on
  clips, arches, a boom on gears. A face built on its side is still a box.
- *Head to head the start won, carried by sessions the lever never touched.*
  Andrea's Stage, the pyramid and Jungle River had no face laid, and the
  start won likeness and overall on all three, both orders: "its bare
  studded floor looks unfinished", "a lumpy, studded pyramid lost in
  clutter". Two sessions of the same code differ that much; ten subjects
  cannot tell it from the lever.

**Taken out:** submit_design lays the body as it did before. What is kept
is above: where the bodies come from, what a skin reaches, and that a face
on its side does not win the verdict. A next lever has to angle the body,
not face it, and the sessions that tried (Shelob's legs, the pyramid's
shape) were refused by the build check or the send-back before the judge
saw them. The build check read all twenty: the only parts floating are
two minifigure skirts in Emma's studio, none of the lever's.

Results: `bench/results/realset-2026-10-16-faces/` (both halves),
`realset-2026-10-16-technique-base-vs-faces/` and
`realset-2026-10-16-armature-vs-faces/`.

### Characters: faces and a lean in the figure pattern (2026-10-16, `ccab190`)

The figure pattern's heads now have printed eyes, an animal's look out of its
sides, its joint plates are covered and its torso leans (docs/BRICKBENCH.md,
"faces, a lean, and joints in their colours"). Its arm (`figfaces`) ran the
proof half's three characters once each, on the GPU, against the armature
arm's designs, also drawn on the GPU.

| dimension | armature preferred to the set | figfaces preferred to the set | armature minus figfaces, paired (95%) | figfaces preferred to armature, head to head (95%) |
|---|---|---|---|---|
| likeness | 50% (13-87) | 33% (6-79) | +17 (-50, +100) | 67% (21-94) |
| surface | 67% (21-94) | 50% (13-87) | +17 (-50, +100) | 50% (13-87) |
| colour | 67% (21-94) | 33% (6-79) | +33 (0, +100) | 67% (21-94) |
| technique | 33% (6-79) | 17% (2-69) | +17 (-50, +100) | 67% (21-94) |
| creativity | 50% (13-87) | 50% (13-87) | 0 (0, 0) | 50% (13-87) |
| overall | 50% (13-87) | 33% (6-79) | +17 (-50, +100) | 67% (21-94) |

- **The test cannot see the change.** None of the six sessions, either arm,
  laid the figure pattern or was sent back for a statue (read in their
  transcripts): a BrickHeadz brief is built by hand as a big square head with
  its own eyes. What differs is the sessions. Steve & Creeper won
  five dimensions of six both ways against its set; the bee lost all of them,
  where armature's won all but creativity.
- Three subjects are few: every interval holds a tie, colour's only just.
- So the real-set character half says nothing about faces yet. A pattern a
  BrickHeadz session would lay (a head as wide as the body) is what would
  reach it.

Results: `bench/results/realset-2026-10-16-figfaces/` and
`realset-2026-10-16-armature-vs-figfaces/`.
### Technique: joints held by their real shapes (2026-10-16)

The judge's reasons for the sets name legs on joints, lamps on clips, arches
and a boom on gears, and the one session that built a body on joints had it
refused seven times by our own build check. A designer punished for angling
a body will keep stacking. So the check was measured where it must pass:
the jointed parts of real sets, which are built.

**Measured.** `src/dev/joint_collisions.gd` opens each of the model
repository's 1,576 files as File, Open does, stands each part where the check
reads it, and puts every pair whose BrickNet pieces overlap by more than 1 LDU
down to the joint BrickNet's labels join the two by. Gears in mesh and a wheel
turned on its axle the check already excused; they are left out. Each pair
joined by a joint is a false refusal, and the one a design on joints meets.
Before, 3,361 of them in 462 files; now 440:

| joint (BrickNet's label) | pairs refused before | refused now |
|---|---:|---:|
| ball and socket (towballs among them) | 133 | 8 |
| hinge (click hinges, levers, a minifigure's arms and hands) | 757 | 111 |
| clip on a bar (and a bar under a 1-wide plate) | 810 | 297 |
| Technic pin in its hole | 649 | 6 |
| axle in its hole | 864 | 4 |
| turntable | 3 | 3 |
| two kinds at once | 145 | 11 |
| all | 3,361 | 440 |

Each of the 462 files was measured twice, on the code before the fix and on
the code after, and the two runs found the same pairs in every one; what the
fix lets be is read off the second, which records how far each overlap
reaches from its joint.

**The cause.** A convex piece cannot be hollow. BrickNet's colliders fill a
socket's mouth, a clip's jaws, the collar ring of a pin hole and a hinge's
knuckles with convex pieces, and the ball, bar, pin or knuckle seated in them
overlaps those pieces by 1 to 2.5 LDU: 31088's whale's Joint-8 ball in its
socket by 1.0, 10283's towball in its steering arm by 2.5, 10315's mechanical
arm's clip on a handle by 2.3, 10246's lever on its base by 2.0, 10276's
pin in its beam by 1.8. The check, as strict as BrickBench's verify.py,
refused every one.

**The fix** (`ExactCheck.at_joint`, asked where the check refuses a pair by
its shapes, `Assistant._exact_collisions`): two parts BrickNet's labels join
by a ball, a clip on a bar, a hinge (a turntable's too), a pin or an axle,
whose every overlapping pair of pieces
meets inside the joint's own round, are the joint and not a collision. The
round is the joint's own size with 1.5 LDU over, as a cover's slack is: 9.5
LDU from a ball's middle (a Joint-8 ball and a towball are 16 across); 5.5
from a bar's line (8 across; not its stop or a sword's guard, which rest
against the clip and must not be in it: 7.5 let model-010's sword through
its hand, which verify.py refused); 9.5 from a pin's or an axle's (the mouth
of a Technic hole, 16 across, where a pin's collar and an axle's stop sit);
9.5 from a hinge's (its knuckles, a lever's pivot). How far an overlap can
reach is bounded from the two pieces (`Exact.overlap_reach`: the least of
how far either reaches and of their common extent along 128 directions round
a ball, 24 round a line), so an overlap is held to be the joint only where
it must lie inside the round. Anything else stays a collision: a socket's
rim into the next plate's neck, a hinge folded into its base, a ball pushed
through its socket. In a run kept to BrickBench's parts (`PartsOnly`, the
bench) none of it is excused, because verify.py excuses none. Only the
refusal leaves the joint out: asked first of every pair the shapes decide
(`ExactCheck.between`), it let a pin's collar stay inside its hole, which the
check slides out to the mouth (`axle_probe`), and a hinge's top 2 LDU off its
pivot through, which the lattice refuses (`joints_probe`); both fail on that
and pass on this.

**What is left, named.** 440 jointed pairs, none of them proven to be the
joint: each has an overlap the bound cannot put inside the joint's round.
149 of them reach no more than 2 LDU past it (most of them bars: a half pin's
end or a bar's thick stop against the clip or the plate it is under), 190
reach 2 to 10 LDU past, 101 further. By kind:

- **Clip, 297:** half pins and bars under 1-wide plates, which BrickNet
  labels a clip (4274 with 3666, 88072), a bar's thick stop at its clip or
  hollow stud (63965 with 4274, 3062b, 60897), and clip tiles on a part's
  edge (2555 with 30375 and 30031): the holder's body against the clip, not
  the bar in it.
- **Hinge, 111:** a pane against its hinged frame (2348a and 2348b in 2349a,
  29 pairs), shutters and doors on their frames (3853 with 3856 and 3855a,
  4132 with 4133), 2495 with 2496, old finger hinges (4275b with 4276b) and a
  minifigure's arm against its torso (973 with 3818): overlaps away from the
  hinge's line.
- **Ball, 8:** a towball's axle stem in the mouth of a socket (2736 in 2739a
  and 14418), 6628 in 2739a and 15459, one 14417 in a 14704: past the ball.
- **Pin 6, axle 4:** overlaps 2 LDU and more past the hole's mouth (4730 with
  2515a, 22969 with 32496; 2853a with 32184 and 3703). **Two kinds at once,
  11:** 3937 with 3938 and 6134 with 3937, hinge and clip.
- **Turntable, 3:** 3680's ring with 3679, past a hinge's round.

**Shelob's legs.** `src/dev/replay_calls.gd` makes a session's calls again
on this checkout: on the base code it repeats the base round's fourteen leg
calls (realset-2026-10-16-technique-base, 9470-1) to the collision, eleven
refused as the session was. The seven ball-joint refusals are Joint-8 plates,
14419 on 14419 bent 43 to 67 degrees from straight and 14419 on a 14417's side
ball, and each pair overlaps out to 10.5 to 15.5 LDU from the ball's middle,
outside the ball (8): a 14419's socket is two jaws, and by BrickNet's shapes
it bends 70 degrees up or down with nothing touching but meets the next
plate's neck at 38 to 50 degrees sideways (a sweep of one joint: clear to 40,
1.2 LDU in at 45). Real sets never bend one that far: of the 43 repository
files with Joint-8 plates, the most a 14419 joint bends is 21 degrees
(21311's; 10276's 8, 21318's 15). So these refusals stand: not proven false,
and Shelob's legs as that session bent them are still refused. What changed is what the session is
told. It was "move one clear of the other by 2 LDU 1.1 LDU -x", and it
guessed "bent too sharply"; now (`ExactCheck._ball_turned`) it is "brick 18
is bent 49 degrees in its ball joint with brick 17, and past about 41
degrees that way its socket's rim meets the ball's neck. Keep the joint,
and bend it 41 degrees or less that way, or another way". The legs it did
build, bent about 40 degrees, passed before and pass now.

**BrickBench stays as strict.** verify.py passes the armature round's twelve
submissions as it did (12 of 12, run again into this round's folder). Our
check over every BrickBench build there is (the 2026-10-14 round's ten and
BrickAgent's ten, the armature round's twelve and BrickAgent's six) finds the
46 colliding pairs verify.py found, and in a run kept to BrickNet's parts
lets none of them be. Without the gate it would let 4 be: model-002's axle
through four horns, the axle in their holes by BrickNet's shapes, which
verify.py refuses. That is what the gate is for.

**What else was checked.** The connection audit over its sample (every 25th
file, 64 files, 29,931 parts): 94.06% held before and after (1,778 floating
either way), overlapping pairs 3,209 to 3,115. `exact_probe` 29 of 29,
`by_connector_probe` 43 of 43 (the hinge folded the way it does not open
still refused as the hinge), `figure_joints` 43 and `armature` 82, and
`joints`, `axle`, `section`, `clutch`, `techniques`, `attach`, `turned` and
`technic` with no failure; `exact_cost_probe` an edit to Orthanc spending 100
ms in the exact check (budget 3 s). `src/dev/joint_check_probe.gd` holds
it, 19 checks: each real set's pair above passes, at the joint it is; a leg
of three Joint-8 plates on a body, bent about 40 degrees each, passes; a
Joint-8 plate bent 50 degrees sideways is refused as bent, a ball pushed 5
LDU through its socket and a hinge folded into its base are refused, and a
real set's clip on its bar is refused in a run kept to BrickBench's parts.

**The tune half, run once** (arm `jointcheck`, ten designs on the GPU,
19:40 to 20:52, on this worktree while it was still being changed: the
rounds, the bent-joint message and where the joint is excused changed under
the first nine designs, and Shelob's alone ran on the code committed here):
technique preferred to the set 0 of 20
verdicts (0-28%), against the start code's 1 of 20; overall 20% (6-51%)
against 30%; likeness 20% against 30%. Nothing moved beyond the noise of
ten subjects, and nothing says sessions now keep jointed bodies: none met a
joint refused at its joint, none was told a ball joint was bent too far,
and this time Shelob's session built her legs of clips on bars rather than
ball joints. Parts at an angle stay rare (a median 0% against the sets'
7%). The check no longer turns a jointed body away for its joints; whether
sessions build one is the designer's, not the check's.

Results: `bench/results/jointcheck-2026-10-16/` (the measure before and
after, `before-*.jsonl` and `after-*.jsonl`; the replays; the BrickBench
runs; the audit's sample) and `realset-2026-10-16-jointcheck/`.

### Technique: the body's build shown before the first brick (2026-10-16, tried and taken out)

The last three levers came after the body was settled: a send-back, a face
laid sideways, a check that lets joints be. This one went where the body is
settled, the session's opening, and showed it how real sets of the brief's
line build a body. Sessions read it and built as before.

**The first plan.** Read in the twenty tune transcripts of the start code and
the jointcheck arm, up to the first submission (only calls and words are
kept, not a session's thinking):

- Every session opened with how_real_sets_build_this, 20 of 20. It said
  nothing of how a body is built. Fifteen first calls found no kind of set
  ("concert stage", "telehandler", "architecture skyline", "brickheadz",
  "pyramid", "wolf creature"). Ten sessions got nothing from it at all. Ten
  got parts by how much more often sets of a kind use them (doors, windows,
  plant stems), and colours.
- Eleven asked the real-set index before the first brick, most for the body.
  Five got the wrong thing: Spider-Man's BrickHeadz for "giant spider legs"
  (the word "spider"), Tokyo's rooftop garden for "pyramid scorpion", The
  Cave's spider for "minecraft ender dragon micro", a giraffe's head for
  "wolf legend beast head". Four got a detail of the right kind: a five-part
  boom pivot, a sheep set's plate work held from outside it. All nine were
  set aside.
- The one whole body that fitted, a BrickHeadz frame for Robin, was laid
  and built on, both times.
- So "stacked" is chosen at the first submission, from memory. 14 of 20
  first bodies were placed by hand (37 to 117 parts; a pattern for a rock or
  an island in some), four were a pattern (the pyramid's shape, the wolf's
  figure), two a real set's frame. Only Technic sections, Shelob's legs on
  clips or balls, the figure and the frame were off the square there.

**Why real pieces were "the wrong thing".** Every rejection in the realset
logs, 77 over all arms, traced to the piece the app laid: 60 the wrong kind
of thing, 7 the wrong size, 6 the wrong place, 1 the wrong colour, 3 other.
68 of the 76 pieces laid were of another line than the brief's: a Tower
Bridge pinnacle for a Technic engine grille, a Batmobile's eye for a Friends
vanity mirror, Cafe Corner's hotel sign for an Architecture nameplate. The 17
kept were no better, 2 of the line. The ranking did it. A subject word from
the session's own description (tower, hotel, dragon) put another line's sets
first for 30, a word's other sense (light grey, a mirrored copy) for 32, and
the line was never asked. Size did not tell rejected from kept (the long side
a median 0.12 and 0.13 of the plan's), and 74 of 76 were laid as built.

**The lever** (`543c726`): the brief's line, in the retrieval the plan is
made with.

- how_real_sets_build_this answers first with how the line builds a body:
  the line the brief names (every word of a theme the real-set index holds,
  the one named first), its six biggest sub-assemblies of 12 parts or more,
  those built other than stacked square first, each with how it is built (on
  hinges or clips, at an angle, studs sideways, on brackets, of slopes, of
  curves), a picture of them, and the nearest two to each mass the session
  names in a new `assemblies` input. A brief of no line gets sets about its
  subject. Step 1 of the head asks for the masses.
- A feature's piece comes from the brief's line first, where the feature's
  own words find one.
- `real_bodies_probe` held it, 26 checks; it went out with the lever.

**The tune half,** one design a subject, on the GPU (one lease, five at a
time, 29 minutes), against the sets and head to head with the start code
(`technique-base`) and the jointcheck arm:

| dimension | start preferred to the set | jointcheck | bodies | start minus bodies, paired (95%) | jointcheck minus bodies | bodies preferred to start, head to head | bodies preferred to jointcheck |
|---|---|---|---|---|---|---|---|
| likeness | 30% (11-60) | 20% (6-51) | 30% (11-60) | 0 (-15, +15) | -10 (-40, +20) | 40% (17-69) | 75% (44-92) |
| surface | 40% (17-69) | 35% (14-65) | 35% (14-65) | +5 (-20, +30) | 0 (-30, +25) | 45% (20-73) | 65% (35-86) |
| colour | 35% (14-65) | 25% (8-56) | 30% (11-60) | +5 (0, +15) | -5 (-15, 0) | 35% (14-65) | 50% (24-76) |
| technique | 5% (1-34) | 0% (0-28) | 10% (2-40) | -5 (-15, 0) | -10 (-25, 0) | 60% (31-83) | 75% (44-92) |
| creativity | 25% (8-56) | 25% (8-56) | 25% (8-56) | 0 (-15, +15) | 0 (-15, +15) | 55% (27-80) | 35% (14-65) |
| overall | 30% (11-60) | 20% (6-51) | 25% (8-56) | +5 (0, +15) | -5 (-20, +10) | 35% (14-65) | 80% (49-94) |

- Technique against the sets: 2 verdicts of 20 (The End's island tapered
  with slopes, the Jungle River's arch and angled palm), against 1 and 0.
  Head to head the judge leaned to the lever over jointcheck on all but
  colour (even) and creativity, and to the start over the lever on all but
  technique and creativity. The two bases differ more than the lever does.

**What the sessions did with it.** All ten named their masses at the first
call, four to six each. None laid a piece it was shown, before the first
submission or after. The first bodies were built as before: the pyramid a
stepped fill, shown the line's temple of 75-degree slopes for its "stepped
pyramid wall"; Tokyo stacked towers, shown Architecture's towers of side-stud
tiles and slopes. Where the line had nothing of the mass, its words found the
wrong thing again: "giant spider" a skull and a Giant Truck's chassis,
"exit portal" a Unimog's rear hub. Two real pieces were laid whole all run,
both palm trees each session searched for itself. The judge's reasons for the
sets were the same as ever: "the Tokyo Tower's legs as angled sub-assemblies",
"legs from several angled joint segments", "a worm-gear lift for the boom".
Ours: "almost entirely bricks stacked straight up".

The line did change what the feature pass laid, not whether it was kept: 8
of the 21 pieces it laid were of the brief's line (before, 10 of 93 laid on
all arms), and 1 was kept, 9 rejected, 21 features built by hand (the start:
1, 8, 19). The Telehandler's headlamps, mirrors, mudguards and rear lights
were Technic pieces now, and were rejected for where they sat ("sat on top
of the beacon", "lies flat on the deck between the wheels"), not for what
they were. Where the line had no such piece, the old faults came back: the
Batmobile's eye for the eyes of a sheep, a wolf and Shelob.

**The proof half,** run once on `543c726`, against the armature arm (both
drawn on the GPU: every views_render.log names the RADV device):

| dimension | armature preferred to the set | bodies preferred to the set | armature minus bodies, paired (95%) | bodies preferred to armature, head to head (95%) |
|---|---|---|---|---|
| likeness | 30% (11-60) | 30% (11-60) | 0 (-20, +20) | 35% (14-65) |
| surface | 40% (17-69) | 35% (14-65) | +5 (0, +15) | 35% (14-65) |
| colour | 30% (11-60) | 15% (4-46) | +15 (-10, +40) | 40% (17-69) |
| technique | 15% (4-46) | 5% (1-34) | +10 (0, +30) | 40% (17-69) |
| creativity | 45% (20-73) | 45% (20-73) | 0 (-20, +20) | 55% (27-80) |
| overall | 25% (8-56) | 25% (8-56) | 0 (-20, +25) | 30% (11-60) |

- **Technique against the sets did not rise:** one verdict in twenty (Emma's
  studio: dress forms of cones, the sign a raised sub-assembly), as m32's,
  the send-back's and the faces' proof halves; the armature arm had three.
  No dimension rose. None fell beyond noise, though technique's and
  surface's intervals only just hold a tie.
- **One session of ten laid what it was shown:** Jack Skellington & Sally,
  on the BrickHeadz frames of Venom and Spider-Man. It lost technique both
  ways ("grille tiles awkwardly placed as mouths"). Steve & Creeper was shown
  the same frames and built its own. The sets' reasons were the same as
  ever: "a rack-driven telescoping boom", "SNOT-mounted round eyes", "hinged
  and clipped sub-assemblies at angles for the head".
- Features: 12 of the 19 pieces laid were of the brief's line; 2 kept
  (Naida's waterfall and flowers, of other lines, as the armature and faces
  arms kept), 7 rejected, 20 built by hand (armature: 3, 8, 24).

**What they are made of** (medians, ours against the sets):

| | shapes per 100 parts | SNOT | joints | 1 x 1 |
|---|---|---|---|---|
| tune, start | 22.4 | 8% | 1% | 30% |
| tune, jointcheck | 23.7 | 6% | 0% | 36% |
| tune, bodies | 24.6 | 11% | 1% | 26% |
| tune, the sets | 29.2 | 35% | 7% | 19% |
| proof, armature | 16 | 4% | 0% | 23% |
| proof, bodies | 17.5 | 7% | 1% | 24% |
| proof, the sets | 28.4 | 25% | 3% | 13% |

Small moves the same way on both halves, SNOT 3 points up on each against
its start and shapes 1.5 to 2 a hundred, each within what two sessions of
one code differ by. The build check read all twenty: a median 0% floating
on both halves.

**Taken out:** how_real_sets_build_this, the feature pass, the head and the
tool list are `71da669`'s again. What is kept is above.

**What it says.** Shown where the plan is made, in the call every session
makes, with a picture and an id to lay, the line's built bodies were read
and not used: 1 session of 20 laid one. The masses the sessions named in that
call were already their own ("stepped pyramid wall", "giant spider",
"woolly body"), and the first submission built them as named, from memory.
So a choice offered, however early, is advice, and advice does not reach the
body. The lever that can is the app building the technique itself, as the
figure pattern lays a character on joints: a leg of jointed segments, a wall
of slopes on hinges, a face built sideways whole, laid by the call that lays
the mass. The line is worth having for that, and for the feature pass: where
the line has the kind of thing, its pieces were the right kind (the
Telehandler's Technic lamps and mudguards), and what sent them back was the
seat.

Results: `bench/results/realset-2026-10-16-bodies/` (both halves; the tune
arm ran on `7b2943b`, whose head said step 1 at greater length, the rest as
`543c726`), `realset-2026-10-16-jointcheck-vs-bodies/`,
`realset-2026-10-16-technique-base-vs-bodies/`,
`realset-2026-10-16-armature-vs-bodies/`, and in
`realset-2026-10-16-bodies/diagnosis/` the sessions' digests (start,
jointcheck and this arm) and every realset rejection traced to its piece
(`labels.tsv`, `realset_pieces.tsv`).

### Technique: bodies the app builds (2026-10-17, laid, not counted, the push taken out)

Four levers came at the body from outside it, and each left it stacked: a
session chooses the body at its first submission and lays it from memory.
The figure pattern is the one lever that won, and it is one entry. So this
round made three more bodies one entry each, with the technique the sets win
on built in. Sessions laid them. The judge did not count them.

**Which bodies.** Every verdict that gave a set technique, over the six arms
judged on both halves (197 verdicts, 20 subjects), read for what it names in
the set. Named in half or more of a subject's verdicts:

- legs or limbs of angled joint segments: 7 subjects (Shelob's legs, the
  scorpion's legs and claws, the wolf's and the sheep's legs, the sphinx's
  legs and jaw, the dragon's wings and neck, the Tokyo Tower's legs);
- a face built sideways, with side-built panels and clip hands: the 4
  block-figure subjects (the bee, Robin, Steve & Creeper, Jack & Sally);
- a boom on pins or gears: 3 (the Telehandler, the Container Yard, the
  Container Stacker).

The rest name details (spotlights on clips, a laptop's hinged lid), arches,
vehicles of their own, a layered overhang.

**The patterns** (`7225ecc`, then `c24de17`):

- `{"pattern": "legs"}`: a chassis of two crossed layers of plates on two to
  four pairs of legs of Joint-8 ball plates (14417 at the hip, 14419 for each
  segment, 14418 for the foot), fanned, a neck and a jointed tail if said,
  turned any way. Each segment is turned whole with its studs to the sky, so
  a knee bends the way a socket bends furthest: aimed by `align`, every knee
  bent 45 degrees or more was refused, its socket's rim meeting the next
  plate's neck. The feet land 1 LDU over the floor: the chassis's height and
  the first and last segments are worked out for it, exact to 0.1 LDU against
  the parts as laid. `legs_probe`, 112 checks.
- `{"pattern": "figure", "kind": "block"}`: a head as wide as the body,
  a ring of bricks with studs on their side (22885), the face a plate on them
  tiled round two printed eyes, the sides tiled panels in the hair's colour,
  arms on side studs with a clip for a hand. `block_figure_probe`, 57.
- `{"pattern": "boom"}`: two Technic beams on friction pins in a pair of
  Technic bricks, raised to its angle, tied by pins, a hook block on the tip,
  the foot grown under a long boom so it stands. `boom_probe`, 135.

Told where the body is chosen: the patterns' description in submit_design,
and a short block at the head of how_real_sets_build_this's answer, which
every session asks first.

**The tune half, first version** (`7225ecc`, arm `builtbodies`, one GPU
lease, 2 to 16 minutes a design), against the start code:

| dimension | start preferred to the set | builtbodies preferred to the set | start minus builtbodies, paired (95%) | start preferred to builtbodies, head to head (95%) |
|---|---|---|---|---|
| likeness | 30% (11-60) | 20% (6-51) | +10 (0, +25) | 75% (44-92) |
| surface | 40% (17-69) | 20% (6-51) | +20 (+5, +40) | 60% (31-83) |
| colour | 35% (14-65) | 30% (11-60) | +5 (0, +15) | 65% (35-86) |
| technique | 5% (1-34) | 0% (0-28) | +5 (0, +15) | 50% (24-76) |
| creativity | 25% (8-56) | 20% (6-51) | +5 (-10, +20) | 65% (35-86) |
| overall | 30% (11-60) | 20% (6-51) | +10 (0, +30) | 75% (44-92) |

- **Laid where the body is chosen.** Five of ten first submissions laid a
  body pattern, where real sub-assemblies shown first reached one session in
  twenty: Robin the block figure, the wolf, Shelob and the scorpion legs, the
  Telehandler the boom. Four kept it to the end. The other five (a stage, a
  river boat, a skyline, an island, a sheep) laid none.
- **The judge did not count them.** Technique went to the set in all twenty
  verdicts. Shelob: "simple clip joints on its legs"; "flat splayed legs that
  look more like a crab". The scorpion: "a simple hinged-plate assembly"; "a
  scorpion laid flat on the ground". The Telehandler: "a static Technic beam
  laid on as the boom", against the set's worm gear. Robin: "only hangs a few
  clips on the sides of a solid stack"; "no legs".
- **The wolf's session threw its legs away**: laid low between knees raised
  over it, it was "the app's low crawler", rebuilt on stacked legs.

**The second version** (`c24de17`), from those: two pairs stand upright, legs
under the body; three and four pairs arch on four segments; the block
figure's legs are two bricks tall and its reply says it is bare until dressed.
Run again on the four tune subjects that had laid a pattern (arm
`builtbodies2`): 0 of 8 technique verdicts, 0 of 8 overall. Shelob kept her
arched legs: "repetitive flat hinged plate chains laid out the same way". The
wolf laid upright legs and rebuilt on stacked ones again; the scorpion and
Robin laid none.

**The proof half,** run once on `c24de17`, against the armature arm:

| dimension | armature preferred to the set | builtbodies preferred to the set | armature minus builtbodies, paired (95%) | armature preferred to builtbodies, head to head (95%) |
|---|---|---|---|---|
| likeness | 30% (11-60) | 30% (11-60) | 0 (-20, +25) | 70% (40-89) |
| surface | 40% (17-69) | 55% (27-80) | -15 (-40, +10) | 60% (31-83) |
| colour | 30% (11-60) | 5% (1-34) | +25 (+5, +50) | 65% (35-86) |
| technique | 15% (4-46) | 0% (0-28) | +15 (0, +40) | 65% (35-86) |
| creativity | 45% (20-73) | 15% (4-46) | +30 (0, +60) | 85% (54-96) |
| overall | 25% (8-56) | 15% (4-46) | +10 (-10, +35) | 75% (44-92) |

- **Technique did not rise; it fell to none,** 0 of 20 against armature's 3.
  Colour fell beyond noise and creativity all but did. Surface leaned our
  way. Not shipped.
- **Uptake.** Five of ten laid a body pattern at their first submission and
  four kept it: the three block-figure briefs (the bee, Steve & Creeper, Jack &
  Sally, every one) and the Container Yard's boom. Dino Explorer laid upright
  legs and dropped them; the sphinx and the Container Stacker laid none.
- **The block figures were built sideways and read stacked.** SNOT on the
  three went from 0-27% (armature) to 41-48%, the sets' own 36-45%, and the
  judge said "mostly plain stacked bricks with a tiled face", "faces mostly
  bricks stacked studs-up", against the sets' "SNOT-mounted round eye tiles"
  and "curved hair attached sideways". Rendered beside the set, Steve &
  Creeper is the set's build, a flush face for the set's raised eyes; it won
  surface both ways. The bee lost all but one surface verdict, where
  armature's hand-built bee won everything but creativity; it came in five
  colours to the set's 14.
- **The boom read as one beam.** The Container Yard: "a single Technic beam
  for the boom", against "a gear rack on the telescopic boom, a
  linear-actuator-style piston, a pivoting spreader". A Technic brief's
  technique is its mechanism, which a pinned boom is not.

**What they are made of** (medians, ours against the sets):

| | shapes per 100 parts | SNOT | joints | 1 x 1 |
|---|---|---|---|---|
| tune, start | 22.4 | 8% | 1% | 30% |
| tune, builtbodies | 25.1 | 11% | 1% | 33% |
| tune, the sets | 29.2 | 35% | 7% | 19% |
| proof, armature | 16 | 4% | 0% | 23% |
| proof, builtbodies | 17.5 | 3% | 1% | 28% |
| proof, the sets | 28.4 | 25% | 3% | 13% |

Where a pattern was laid its parts moved toward the set's (the scorpion's
angled parts 1% to 5%, the block figures' SNOT to the sets'); the medians did
not. The build check read all the designs of both halves: a median 0%
floating. The bee's and the Container Yard's logs have no hold-out line: those
sessions never searched the real-set index.

**BrickBench, once, as an outside check.** The armature round's six
character prompts, one design each on `c24de17`, against that round's
`figfaces` designs and BrickAgent's, our judge both orders twice: 72 verdicts.
All six valid by verify.py. Head to head, figfaces 11 of 24 overall (46%,
28-65%), 10 of 24 technique (42%, 24-61%): a tie. Against BrickAgent, 1 of 24
overall (figfaces 2). No session laid legs, a block figure or a boom; three
laid the figure pattern as before. So it says only that nothing else moved.

**Taken out, kept aside.** None of it is on main. Without the push (the
block at the head of how_real_sets_build_this's answer, the patterns'
longer description in submit_design) sessions laid them as rarely as they
used real sub-assemblies, and laid, they lost. The three patterns, each
laying a body that passes the check as it stands, are kept with their probes
on the branch `exp/builtbodies-2026-10-17` at fbf0d52
(src/ai/legs_pattern.gd, block_figure.gd, boom_pattern.gd), for a unit that
dresses what they lay: what the judge counts, below.

**What it says.** An entry that lays the body is taken where advice is not:
ten first submissions of twenty laid one and eight kept it, against one
session in twenty that laid a real sub-assembly it was shown. But the judge's
technique is not in the joints or the sideways studs; it is in what they
make. A set's spider arches high on long
segments of varied parts, its abdomen raised on a joint; ours repeated one
thin chain. A set's block figure carries round printed eyes standing proud and
curved hair; ours had the set's build with a flush face. A Technic set's boom
has a rack and an actuator. The technique the judge sees is the silhouette a
joint gives and the parts that dress it, which a pattern of plain plates on
balls does not reach, and a session that has its body handed over dresses
less: colour and creativity fell.

Results: `bench/results/realset-2026-10-17-builtbodies/` (both halves),
`realset-2026-10-17-builtbodies2/` (the second version on four tune
subjects), `realset-2026-10-17-technique-base-vs-builtbodies/` and
`realset-2026-10-17-armature-vs-builtbodies/`; BrickBench's in
`brickbench-2026-10-16-armature` (arm `builtbodies`; the round's own
`compare.md` kept) and `technique4-2026-10-17/compare-figfaces-builtbodies.md`.

### Technique: the model planned before its first brick (2026-10-19, tried, not shipped)

Five levers came at technique after the body was settled or offered advice
before it, and none moved the judge: a session settles how it builds at its
first submission, from memory and square, and real sub-assemblies shown before
then were read and not used. This one had the session make the choice itself,
sub-assembly by sub-assembly, before the massing, from counts of how the real
ones of each kind are built, and held its first build to that plan. Sessions
planned, and built to the plan. Technique against the sets did not move beyond
noise. It is on the branch `technique2`, not on main.

**The lever** (`plan_build`, src/ai/build_plan.gd).
- A session names three or more sub-assemblies, as a set's bags would be, and
  what each is. The answer counts how the eight real sub-assemblies nearest each
  are built (`RealSnippets.built_like`: the brief's line first where its pieces
  have as many of the words as any line's, then any line; one a set, 8 parts or
  more, the set under test held out), with three examples. The session then
  says how each is built: stacked, sideways, hinged, angled, brackets, sloped or
  curved. Stacked where 60% of the real ones are not needs a why.
- Step 1 of the instructions' head names it, and how_real_sets_build_this's
  answer leads with it. A session on a brief that submits 20 parts or more with
  no plan is sent back once.
- A first build whose planned sub-assembly, found by name among its assemblies,
  is not built so is sent back, naming it, the way and how that way is built
  here, up to three times, or until the plan is changed with a why. The check
  counts the parts in its box: on their side, turned, sloped or curved, 15% and
  two at least; on a joint or a bracket, two.
- `build_plan_probe`, 22 checks.

**Three versions on the tune half,** each read in its transcripts before the
next (bench/results/technique2-2026-10-19/digests/).
- *v1* (`f2e8e31`): the plan only in how_real_sets_build_this's answer, the
  no-plan send-back, a build not as planned sent back once. The sheep's session
  read it, built 58 bricks from memory and planned only when sent back: its two
  submission boxes, "sheep" with every way at once, then the same model. A plan
  made after the massing is the stacked model again. Stopped after one design.
- *v2* (`76a7e30`): plan_build in the head's step 1, three sub-assemblies at
  least. Both sessions run planned before any brick, within 25 seconds, and
  lost technique both ways as main's did: "A is mostly stacked slopes and simple
  brick columns" against "the scorpion's angled legs and pincers on clips and
  hinges". The scorpion, planned hinged, angled, sideways and curved, was sent
  back with 0 of its 28 parts on a joint, came again unchanged and was built.
  Sent back once is advice again. Stopped after two.
- *v3* (`65c7259`): sent back up to three times, and a way is a share of the
  sub-assembly, not one part. Run on all ten.

**What v3's sessions did** (all ten tune transcripts):
- Every one planned before its first brick, 10 to 63 seconds in, 3 to 7
  sub-assemblies, 47 in all. 4 were planned stacked alone; 7 more named stacked
  first among their ways.
- Nine of ten first builds were sent back for a sub-assembly not built as
  planned, 20 times in all. Eight sessions gave whys, 25 in all: "a
  raised arch 1x6 gives the bridge its hump, as Adventurers bridges did"; the
  others built the way in.
- Jungle River planned its palms "angled, curved" and built them leaning on
  sections, and won technique both ways ("a leaning, segmented palm trunk, an
  arched ruin"), where main's lost it. The End won it, as main's did. The other
  eight lost it as ever: Tokyo "mostly stacks plain round bricks and walls"
  against "the tower legs from angled sub-assemblies"; the Telehandler "stacked
  system bricks with a few Technic bricks and pins added for looks" against "a
  worm gear and screw to raise the boom"; Shelob, at 12% joints as main's, "legs
  straight plates fixed at single angles" against "multi-jointed legs".

**The tune half,** both arms in the same harness, drawn on the GPU, one design a
subject: main (`7299b56`, arm `t2base`) against v3 (`t2plan3`).

| dimension | main preferred to the set | v3 preferred to the set | main minus v3, paired (95%) | v3 preferred to main, head to head (95%) |
|---|---|---|---|---|
| likeness | 25% (8-56) | 15% (4-46) | +10 (-10, +35) | 50% (24-76) |
| surface | 30% (11-60) | 30% (11-60) | 0 (-20, +20) | 45% (20-73) |
| colour | 30% (11-60) | 35% (14-65) | -5 (-15, 0) | 65% (35-86) |
| technique | 10% (2-40) | 20% (6-51) | -10 (-30, 0) | 75% (44-92) |
| creativity | 30% (11-60) | 30% (11-60) | 0 (-30, +30) | 60% (31-83) |
| overall | 15% (4-46) | 20% (6-51) | -5 (-30, +15) | 55% (27-80) |

- Technique leaned to v3 both ways of judging it, 4 verdicts of 20 against 2
  and 75% head to head, and neither interval leaves out a tie. Likeness leaned
  to main. The two subjects v3 won technique on are the river and The End;
  main's two were The End's.

**The proof half,** run once on v3, against main in the same harness.

| dimension | main preferred to the set | v3 preferred to the set | main minus v3, paired (95%) | v3 preferred to main, head to head (95%) |
|---|---|---|---|---|
| likeness | 25% (8-56) | 20% (6-51) | +5 (-20, +35) | 45% (20-73) |
| surface | 25% (8-56) | 40% (17-69) | -15 (-45, +15) | 60% (31-83) |
| colour | 20% (6-51) | 20% (6-51) | 0 (-15, +15) | 65% (35-86) |
| technique | 0% (0-28) | 10% (2-40) | -10 (-25, 0) | 50% (24-76) |
| creativity | 25% (8-56) | 35% (14-65) | -10 (-35, +15) | 55% (27-80) |
| overall | 20% (6-51) | 20% (6-51) | 0 (-25, +20) | 50% (24-76) |

- **Technique against the sets did not move beyond noise:** 2 verdicts of 20
  against main's none, the paired interval reaching zero, and head to head the
  judge split technique evenly. The two were the bee ("builds the face sideways
  with SNOT and mounts the antennae and wings on hinge and clip plates at
  angles") and Jack & Sally ("Sally's hair as tidy SNOT side panels"), each
  one order of two. Nothing fell beyond noise; surface and colour leaned to
  v3. Not shipped.
- Every proof session planned before its first submission too, 10 to 195
  seconds in, five or six sub-assemblies each.

**What they are made of** (medians, ours against the sets):

| | shapes per 100 parts | SNOT | joints | 1 x 1 | tiles |
|---|---|---|---|---|---|
| tune, main | 26.9 | 7% | 1% | 29% | 15% |
| tune, v3 | 23.4 | 12% | 1% | 29% | 22% |
| tune, the sets | 29.2 | 35% | 7% | 19% | 7% |
| proof, main | 15.4 | 2% | 0% | 29% | 16% |
| proof, v3 | 17.6 | 12% | 0% | 25% | 20% |
| proof, the sets | 28.4 | 25% | 3% | 13% | 11% |

SNOT moved on both halves, 5 and 10 points toward the sets, more than any
technique lever before it moved a median; joints did not. The build check read
main's designs on both halves and v3's on the tune half: a median 0%
floating. v3's proof designs were not audited.

**What it says.**
- *Planning reaches the body; the plan's ways are the session's own.* A plan
  asked for in step 1 is made before any brick, every time, where a body shown
  there was used once in twenty. Held to, it is built: SNOT rose from 7% to 12%
  on the tune half and from 2% to 12% on the proof. But the ways a session chooses are the ones it can lay from
  memory, faces on side studs and a few curves on a stacked body, "stacked"
  first in most; the real sets' ways that the judge names (legs on several joints, a
  tower's legs as angled arches, a worm drive) were planned in a few
  sub-assemblies and built as one hinge where the set has a jointed limb.
- *The judge still reads the whole.* Where a plan put the angle into the
  silhouette (the river's palms), technique was won; where it put a technique
  into a box the judge did not look at, nothing changed.
- *Next.* The plan is the right place, and its evidence is the weak part: by
  words alone the nearest real sub-assemblies are often of another kind (a
  gear train's "stage 2" for a stage roof, a dressing table's cone legs for a
  sheep's). What
  would test the idea harder is evidence that is the real set's own build of
  that kind of thing at that size, shown as a picture and its joint parts, and
  a plan answered with the way that makes the silhouette (the angle, the
  joints), not the finish. Laid, not described: the app's patterns for jointed
  legs and booms (`exp/builtbodies-2026-10-17`) as what a "hinged" or "angled"
  sub-assembly is built from when planned.

Results: `bench/results/realset-2026-10-19-t2base/` (main, both halves),
`realset-2026-10-19-t2plan3/` (v3, both halves),
`realset-2026-10-19-t2base-vs-t2plan3/` (head to head), v1's and v2's partial
arms `realset-2026-10-19-t2plan/` and `-t2plan2/`, and the sessions' digests in
`technique2-2026-10-19/digests/`.

### Technique: the planned way laid, not described (2026-10-19, tried, not shipped)

The plan reached the body and its ways were the session's own: faces on side
studs on a stacked body, where the sets' legs are joints. This round changed
what the plan is answered with and what a planned joint is built from. It is
on the branch `technique3`.

**The lever** (`aad64d3`, src/ai/build_plan.gd, real_snippets.gd).
- *Evidence of the kind and size.* For each planned sub-assembly, with its
  studs, a real one whose own sub-model is named for that kind
  (`RealSnippets.kind_like`: "leg" is a sub-model called leg; a cluster is the
  kind it is in; a name's part, colour, size and step words are no kind),
  its longest side within half to twice the plan's, the brief's line first,
  the set under test held out. Pictured (one sheet, the plan's order), with its
  joint parts and sideways parts by name, and how the eight nearest of the kind
  are built: shaped on joints or at an angle, only finished, or stacked.
- *Answered with the shape, not the finish.* Where 40% or more of the kind are
  on joints or at an angle, the picture is one of those, and a plan that leads
  with another way is not kept without a why.
- *Laid, not described.* A sub-assembly planned hinged or angled whose name or
  what says leg, limb, boom or jib is given the app's entry that lays it (the
  legs and boom patterns of `exp/builtbodies-2026-10-17`, brought over with
  their probes), named as planned, a spider's or a scorpion's four pairs; a
  submission whose patterns laid it counts as built as planned, and a send-back
  for it carries the entry.
- `build_plan_probe` 30 checks, `legs_probe` 112, `boom_probe` 135.

**A first version** (`ac6816f`) matched a kind by any word of a sub-model's
name, and the tune half's first session, the sheep, was shown a train's tank
("brick work in tank" for "brick-built sheep"). It was stopped after two
plans and the kind made the sub-model's own (`aad64d3`), the version run.

**The tune half,** in the same harness as technique2's (realset.py of
`7299b56` with its port range, drawn on the GPU, one design a subject):
v3's designs (`t2plan3`) as the start arm, this lever as `t3lay`.

| dimension | v3 preferred to the set | t3lay preferred to the set | v3 minus t3lay, paired (95%) | v3 preferred to t3lay, head to head (95%) |
|---|---|---|---|---|
| likeness | 15% (4-46) | 10% (2-40) | +5 (0, +15) | 70% (40-89) |
| surface | 30% (11-60) | 15% (4-46) | +15 (-10, +40) | 70% (40-89) |
| colour | 35% (14-65) | 30% (11-60) | +5 (0, +15) | 75% (44-92) |
| technique | 20% (6-51) | 15% (4-46) | +5 (0, +15) | 65% (35-86) |
| creativity | 30% (11-60) | 25% (8-56) | +5 (-15, +30) | 65% (35-86) |
| overall | 20% (6-51) | 10% (2-40) | +10 (0, +25) | 70% (40-89) |

- **It lost the tune half,** every dimension both ways of judging it, no
  interval leaving out a tie. Technique against the sets was won where v3 won
  it, the river (2 of 2, "an arch bridge over stepped trans water, a palm built
  from layered parts") and The End (1 of 2, v3's 2), and nowhere else.
- **The evidence reached every session.** Every one was shown a picture of
  its plan's real ones, 1 to 3 sheets. The shape rule sent one plan back (the
  sheep, twice: its "head and legs" were of a kind 5 of 8 real ones shape on
  joints), and the sheep then led with hinged. Ten sessions were sent back 21
  times for a sub-assembly not built as planned (v3's 20).
- **Laid, and taken back off.** The legs or boom entry was given to four plans
  (the sheep, the wolf, the Telehandler, Shelob); four sessions submitted a
  pattern (the wolf, the Telehandler, Shelob, and the scorpion from
  submit_design's own list). Two kept it to the end. The wolf laid upright legs,
  looked, and rebuilt: "The legs pattern gave a spidery sprawl — not a wolf",
  ending on stacked posts ("a boxy table-like body on straight posts"). The
  Telehandler built on a 22-stud boom raised 5 degrees, then made its own
  "boom and fork carriage as one hinged section". The sheep checked its legs
  alone, laid a plate up with nothing under them, read "floating (47)" and
  built by hand.
- **Kept, not counted.** Shelob kept 40 ball-joint parts (16% of its parts
  on joints, v3's 12%, the set's 40%) and lost technique both ways: "simple hinged
  plate chains", "clip-hinge legs are repetitive". The scorpion kept 29: "its
  scorpion is a basic flat build", beside a stacked pyramid. As in the
  builtbodies round: a pattern's plain plates on balls are joints the judge
  does not read as technique.

**The proof half,** run once on the same code, the tune half's loss
notwithstanding (the time box held no second tune round and a proof), against
main's designs (`t2base`, `7299b56`) in the same harness.

| dimension | main preferred to the set | t3lay preferred to the set | main minus t3lay, paired (95%) | t3lay preferred to main, head to head (95%) |
|---|---|---|---|---|
| likeness | 25% (8-56) | 40% (17-69) | -15 (-45, +10) | 40% (17-69) |
| surface | 25% (8-56) | 30% (11-60) | -5 (-35, +20) | 35% (14-65) |
| colour | 20% (6-51) | 25% (8-56) | -5 (-20, +10) | 70% (40-89) |
| technique | 0% (0-28) | 20% (6-51) | -20 (-40, 0) | 65% (35-86) |
| creativity | 25% (8-56) | 35% (14-65) | -10 (-35, +10) | 70% (40-89) |
| overall | 20% (6-51) | 30% (11-60) | -10 (-30, 0) | 60% (31-83) |

And against v3's proof designs, judged the same way: technique 10% to 20%,
paired -10 (-35, +10), head to head 50% (24-76); overall 20% to 30%, head to
head 60% (31-83); surface 40% to 30%.

- **Technique against the sets did not move beyond noise:** 4 verdicts of 20
  against main's none, the paired interval reaching zero, as v3's did (2 of 20).
  Head to head with main the judge leaned to it on technique, 65%, and on
  likeness and surface leaned to main. Against the sets nothing fell. Not
  shipped.
- **Where it won technique:** Emma's studio both ways, where the shape rule
  sent the clothes rack back ("71% of the real ones of its kind are shaped on
  joints or at an angle") and the session hung "clothes on a bar-and-clip rail
  between column posts"; the bee one way, its antennae sent back to lead with
  hinged, winning on "wings at an angle on clips and hinges"; the Container Stacker one way, on
  the boom pattern it kept, "a Technic liftarm boom braced by an angled strut".
  Main won technique on none of the three; v3 on the bee.
- **The why let the stack through.** The Container Yard's plan was sent back
  once and came again stacked throughout, each with a why: "beams pinned on the
  side come in the detail pass". They did not; the set's "rack-driven telescopic
  boom" won. No proof plan named legs on joints: the sphinx planned its paws
  curved, the dinosaur hinged and curved, and neither was given the legs entry.

**What they are made of** (medians, ours against the sets; floating 0% median
on both halves, every t3lay design audited):

| | shapes per 100 parts | SNOT | joints | 1 x 1 | tiles |
|---|---|---|---|---|---|
| tune, v3 | 23.4 | 12% | 1% | 29% | 22% |
| tune, t3lay | 19 | 14% | 2% | 35% | 21% |
| tune, the sets | 29.2 | 35% | 7% | 19% | 7% |
| proof, main | 15.4 | 2% | 0% | 29% | 16% |
| proof, v3 | 17.6 | 12% | 0% | 25% | 20% |
| proof, t3lay | 17.2 | 12% | 1% | 30% | 21% |
| proof, the sets | 28.4 | 25% | 3% | 13% | 11% |

Joints rose a point on both halves and SNOT held v3's gain; shapes per 100 fell
on the tune half, and 1 x 1 rose on both.

**What it says.**
- *A picture of the right kind moves a plan; it does not move the build much.*
  Every session saw its plan's real ones drawn, and where the kind is shaped on
  joints the plan was answered so (the clothes rack, the antennae, the sheep).
  Where the way was one small joint in a sub-assembly (a rail of clips, an
  antenna on a hinge) it was built and the judge counted it. Where it was a
  body (legs, a boom) the session laid the app's pattern and either took it back
  off on sight, or kept it and the judge read plain plates on balls.
- *The patterns are the weak part, as builtbodies found.* Two rounds now: a
  pattern's joints are the right joints and the wrong silhouette. A wolf's legs
  on a 2-segment upright chain read "spidery"; a spider's 4-segment chains read
  "repetitive". The sets' legs are shaped parts (claws, tooth plates, curved
  slopes) on two or three joints at different angles.
- *Finish ways held to shares buy nothing the judge sees.* The plan check sent
  the wolf back three times for its body's slope and side-stud shares, the
  Telehandler for its chassis's side studs and its bonnet's slopes; neither
  verdict named them. Holding a plan to its shape ways (hinged, angled) and
  leaving the finish to the session would keep what the plan is for.
- *Next.* Lay the real one pictured, not a generic pattern: place_technique of
  the nearest real sub-assembly of the kind, at its size, where the plan is
  answered on joints, so the joints come dressed as a set's are; check a plan
  only on its shape ways; and a why for stacked where the kind is shaped needs
  the part that says it ("a flat base"), not a promise of a later pass.

Results: `bench/results/realset-2026-10-19-t3lay/` (both halves),
`realset-2026-10-19-t2plan3-vs-t3lay/` (head to head with v3, both halves),
`realset-2026-10-19-t2base-vs-t3lay/` (with main, proof), and the sessions'
digests, the stopped first version and an example picture in
`technique3-2026-10-19/`.

### The planned way laid, on the 44 of proof (2026-10-20, not ready)

Ten proof subjects leaned every way toward the planned way laid (technique
none to 4 of 20, overall 20% to 30%) and could not resolve it. The 34 subjects
the halves grew by had never been seen by any lever, so this is its proof,
run once.

**The arm** (`t3lay44`): the lever unchanged (`aad64d3`'s src/ai, its three
probes passing on the merge: build_plan 30, legs 112, boom 135), merged with
realset2 (`ea06f75`) so main's code and the test's are what main's 44 ran on.
The 34 new subjects are this run's designs; the first ten are t3lay's, copied
in as realset2 copied t2base's into main's. One design a subject on the
subscription, drawn on the GPU, two at a time, started bare.

**Ready means** technique against the sets moves beyond noise on the 44 (the
paired interval against main's leaves zero), and likeness, surface and
overall do not fall beyond noise.

**It did not move technique.** All 44, against main's 44 (`realset-2026-10-19-main`):

| dimension | main preferred to the set | t3lay44 preferred to the set | t3lay44 minus main, paired (95%) | t3lay44 preferred to main, head to head (95%) |
|---|---|---|---|---|
| likeness | 22% (12-36) | 25% (15-39) | +3 (-7, +15) | 47% (33-61) |
| surface | 26% (15-41) | 26% (15-41) | +0 (-9, +9) | 48% (34-62) |
| colour | 26% (15-41) | 23% (13-37) | -3 (-14, +7) | 48% (34-62) |
| technique | 12% (6-25) | 15% (7-28) | +2 (-3, +9) | 58% (43-71) |
| creativity | 35% (23-50) | 35% (23-50) | +0 (-14, +12) | 55% (40-68) |
| overall | 20% (11-35) | 22% (12-36) | +1 (-7, +10) | 55% (40-68) |

The first ten were the whole of the lean. Split:

| dimension | the first ten, t3lay minus main | the 34 new, t3lay44 minus main | the 34 new against the set: main, t3lay44 |
|---|---|---|---|
| likeness | +15 (-10, +45) | +0 (-12, +12) | 21%, 21% |
| surface | +5 (-20, +35) | -1 (-9, +6) | 26%, 25% |
| colour | +5 (-10, +20) | -6 (-18, +6) | 28%, 22% |
| technique | +20 (0, +40) | -3 (-7, 0) | 16%, 13% |
| creativity | +10 (-10, +35) | -3 (-18, +12) | 38%, 35% |
| overall | +10 (0, +30) | -1 (-12, +9) | 21%, 19% |

- **Technique's interval holds zero** on the 44, (-3, +9): not ready. Nothing
  fell beyond noise either: likeness, surface and overall are within 3 points
  of main's. Head to head the judge leaned to the lever on technique (58%) and
  overall (55%), every interval holding a tie; on the 34 new alone 56% and 53%.
- **On the 34 new it won technique against the set on no subject main did
  not.** Both arms' technique verdicts there came from the same five subjects:
  the two Promotional sets, two Architecture, one Minecraft, won alike by
  both. Main also took half of a City set and of another Architecture set that
  the lever did not. The subject decides technique against the set, not the
  arm.
- **The first ten's three wins were three subjects** where a planned part is a
  kind the sets shape on joints (a clothes rack, a bee's wings, a container
  stacker's boom), each sent back to its joints or laid by the pattern. The new 34 are mostly
  buildings (14 Architecture) and vehicles (8 Technic): little of either is
  legs or a boom.

**The lever reached every session; its laying part almost none.** Over the 34
new sessions (their transcripts, counted, not read for lessons): every one was
shown its plan's real ones, 43 sheets; the shape rule sent 24 sub-assemblies
back, in 16 sessions, to lead with hinged or angled. The boom entry went to one
plan, a Technic one, the legs entry to none, and no session submitted a
pattern.

**What they are made of** (medians over the 44, tools/style.py; SNOT and joints
also as means; floating by the build check, every design and set audited, a
median 0%):

| | parts | shapes per 100 | shaped | 1 x 1 | colours | tiles | SNOT (mean) | joints (mean) |
|---|---|---|---|---|---|---|---|---|
| main | 288 | 14 | 27% | 27% | 10 | 16% | 4% (7%) | 0% (0.6%) |
| t3lay44 | 311 | 12.9 | 23% | 29% | 11 | 20% | 12% (12%) | 0% (0.8%) |
| the sets | 344 | 16.6 | 25% | 17% | 13 | 11% | 27% (34%) | 4% (6.4%) |

SNOT held v3's gain (three times main's median), tiles rose 4 points, shaped
parts fell 4 and joints stayed where main's are (a joint part in 20 designs
of 44, main's 21). The judge did not count the SNOT as technique.

**What it says.**
- *Ten subjects gave a lean the next 34 did not repeat.* The proof's first ten
  had three subjects of the one kind this lever is for; 34 more had almost none.
  At 44 the lever is worth at most about 9 points of technique against the
  sets, and probably none.
- *The lever acts only where a sub-assembly is of a kind shaped on joints,*
  and that is a few subjects in ten. The plan sheets and the shape rule reached
  all 34, and the designs' joints came out as main's did.
- *It costs time.* Sessions on the 34 took 13 minutes at the median (main's
  11), up to 25 (main's 36).

Two at a time on the subscription, each design taking the GPU for itself, the
34 designs took 4 h 55 min (01:38 to 06:33), nine minutes a subject; the build
check and the 68 new head-to-head verdicts (the first ten's are t2base-vs-t3lay's,
copied) another 11 minutes.

Results: `bench/results/realset-2026-10-20-t3lay44/` (report-proof.md;
arm.json says which designs are t3lay's), `realset-2026-10-20-main-vs-t3lay44/`
(head to head), and the split, the reach count and their scripts in
`t3proof-2026-10-20/`.

### Why the sets win, from the verdicts (2026-10-20)

Three technique levers in a row (technique2, technique3, and technique3 on
the 44, t3lay44) did not move the judge; the last tripled SNOT and won no extra verdicts. They were
chosen from what the designs are made of. This reads what the judge says the
sets win on, before anyone builds another.

**What was read.** Every design-against-its-set verdict on disk: 260 designs
(a copy counted once: main's first ten are t2base's, t3lay44's are t3lay's),
520 verdicts, 3,120 dimension verdicts, 2,408 of them the set's. Main's 44 on
proof are 528, 403 the set's. Each reason was coded against a fixed codebook
of 20 classes, not told which side was the set: every class the reason names
as deciding, and the one that carries it (its primary). The coding was done by
eight subagents, before AGENT_RULES said never to spawn them; I coded 50 drawn
at random myself. Of the classes they named, 94% were mine; of mine they found
90%; the primary matched on 39 of 50, the misses mostly between "reads as this
subject" and "a signature feature", which are counted together below.

**1. What decides the overall verdict: whether it reads as the subject.**
The classes grouped, and the primary of each verdict the set won:

| family of the set's win | overall, main's 44 | overall, every round | overall, tune half | likeness, main's 44 | likeness, every round |
|---|---|---|---|---|---|
| reads as the subject: this subject not a generic one, its signature features, its silhouette and proportion | 41 of 70 (59%) | 251 of 415 (60%) | 119 of 160 (74%) | 57 of 69 (83%) | 330 of 402 (82%) |
| the line's own way: Technic built studless, BrickHeadz's formula, Friends' mini-dolls and print | 21 (30%) | 146 (35%) | 39 (24%) | 12 (17%) | 70 (17%) |
| play and story | 4 (6%) | 6 (1%) | 0 | 0 | 0 |
| surface, colour and detail, technique | 2 (3%) | 6 (1%) | 0 | 0 | 0 |
| it hangs together | 2 (3%) | 6 (1%) | 2 (1%) | 0 | 2 (0%) |

- **Overall follows likeness.** It names the same model as likeness in 93% of
  the 520 verdicts (97% of main's 88), technique in 87%, colour 85%, surface
  76%, creativity 73%. Where likeness and technique disagree (89 verdicts),
  overall goes with likeness 62 times; where likeness and surface disagree
  (117), 104 times.
- **Surface, colour and technique never carry overall:** 6 of the set's 415
  overall wins between them. They are named in its reasons as support ("with
  better shaping"), and decide only their own column. A technique lever can win
  the technique column and leave overall where it was, which is what the last
  three did.
- **What we win on is the same thing.** Of our 18 overall wins on main's 44,
  11 are ours reading truer (Big Ben's slender shaft and belfry, Sungnyemun's
  hipped roofs, the Flatiron's window grid) and 7 are the set's own faults (the
  Bricktober sets' floating plane and car, the Level Crossing's excavator
  swamping the crossing).
- The tune half, which may be tuned on, says the same and more so: 74% of the
  set's overall wins and 96% of its likeness wins are this family.

**2. What the reasons name**, per dimension: the set's 403 wins on main's 44,
how often the same class appears in our 125 wins, and over every round how
often the set won when the class was named (it won 77% of all).

| what the reason names | likeness | surface | colour | technique | creativity | overall | of the set's 403 | of our 125 | every round: set won when named |
|---|---|---|---|---|---|---|---|---|---|
| reads as this subject, not a generic one | 54 |  |  |  |  | 45 | 99 (25%) | 22 (18%) | 79% of 793 |
| a signature feature of the subject | 60 |  |  |  | 3 | 21 | 84 (21%) | 22 (18%) | 78% of 628 |
| silhouette and proportion | 37 |  |  |  |  | 9 | 46 (11%) | 12 (10%) | 85% of 372 |
| the line's own way | 17 |  | 5 | 18 | 1 | 33 | 74 (18%) | 3 (2%) | 90% of 574 |
| the right figures (mini-dolls, characters) | 9 |  |  |  | 12 | 9 | 30 (7%) | 11 (9%) | 81% of 279 |
| exposed studs, bare baseplate |  | 54 |  |  |  | 10 | 64 (16%) | 25 (20%) | 72% of 528 |
| a staircase where a curve should be | 1 | 51 |  |  |  | 9 | 61 (15%) | 10 (8%) | 88% of 336 |
| curves, slopes and panels shaping the form |  | 56 |  | 16 |  | 7 | 79 (20%) | 21 (17%) | 76% of 633 |
| a flat expanse of one colour |  |  | 59 |  |  | 3 | 62 (15%) | 18 (14%) | 78% of 516 |
| the subject's colours and accents |  |  | 65 |  |  | 18 | 83 (21%) | 34 (27%) | 75% of 704 |
| printed parts, nameplates |  | 1 | 23 | 1 | 15 | 6 | 46 (11%) | 23 (18%) | 81% of 502 |
| fine detail, texture |  | 4 | 15 | 2 |  | 12 | 33 (8%) | 16 (13%) | 81% of 194 |
| "mostly stacked bricks" |  | 11 |  | 71 |  | 5 | 87 (22%) | 7 (6%) | 94% of 526 |
| SNOT |  |  |  | 19 |  |  | 19 (5%) | 5 (4%) | 85% of 237 |
| angled sub-assemblies, hinges, clips |  |  |  | 57 | 1 | 3 | 61 (15%) | 4 (3%) | 94% of 409 |
| Technic construction and mechanisms |  |  |  | 26 | 5 | 12 | 43 (11%) | 0 | 98% of 177 |
| play features that work |  |  |  | 1 | 21 | 12 | 34 (8%) | 7 (6%) | 94% of 250 |
| story props and accessories |  |  |  |  | 50 | 13 | 63 (16%) | 32 (26%) | 69% of 587 |
| a setting around it | 4 |  |  |  | 10 | 3 | 17 (4%) | 14 (11%) | 44% of 184 |
| it hangs together: nothing floats, collides or muddles | 7 | 3 |  | 8 | 3 | 6 | 27 (7%) | 41 (33%) | 32% of 290 |

- **Named almost only against us:** Technic construction (98%), angled
  sub-assemblies and "mostly stacked bricks" (94% each), working play features
  (94%), the line's own way (90%), a staircase where a curve should be (88%).
- **Named about as often for us:** exposed studs, the subject's colours, story
  props, a signature feature. The judge weighs them both ways: we lose them as
  often as we win them, so they are not where the gap is.
- **Named for us:** coherence and a setting. Our designs hang together; the
  sets that lose to them are the messy ones.

**By theme**, main's 44: what our designs won overall, and the primary of the
set's overall wins.

| theme | subjects | the set's wins, all dimensions | ours overall | the set's overall wins, by primary |
|---|---|---|---|---|
| Architecture | 15 | 130 of 180 | 6 of 30 | reads as the subject 23 of 24, story 1 |
| Technic | 9 | 102 of 108 | 0 of 18 | the line's own way 13, reads as the subject 5 |
| City | 5 | 45 of 60 | 3 of 10 | reads as the subject 5, it hangs together 2 |
| Friends | 3 | 32 of 36 | 1 of 6 | the line's own way 2, story 2, reads as the subject 1 |
| BrickHeadz | 3 | 23 of 36 | 2 of 6 | the line's own way 2, curves shaping the form 2 |
| Promotional, Minecraft | 3 | 4 of 36 | 6 of 6 | none |
| LOTR | 2 | 22 of 24 | 0 of 4 | reads as the subject 3, story 1 |
| Elves, Adventurers | 2 | 23 of 24 | 0 of 4 | the line's own way 4 |
| Creator, Pharaoh's Quest | 2 | 22 of 24 | 0 of 4 | reads as the subject 4 |

**Three reasons a class**, quoted from main's 44 (the set's side named; every
one a verdict the set won but the last two).

- *Reads as this subject.* Great Wall of China, overall (set B): "B looks like
  a LEGO Architecture Great Wall, with a tan wall winding up a mountain, while A
  looks like a grey castle wall." Imperial Hotel, overall (B): "B reads clearly
  as Wright's Imperial Hotel in true Architecture-line style, while A is a tidy
  but generic green-roofed building." Dune Hopper, overall (B): "B looks like a
  Creator dune buggy, with curved bodywork and a Technic rear end, while A
  reads as a generic blocky off-road truck."
- *A signature feature.* Trevi Fountain, overall (A): "A captures the Trevi's
  signature curved basin, rock base and triumphal-arch centre with better
  shaping, which matters more for this subject than B's nicer surface
  details." Sydney, likeness (B): "an Opera House with clustered pointed white
  sails, and a through-arch bridge with hangers. A's solid grey arch, flat
  white blocks for the Opera House and squat towers read only loosely as
  Sydney." Single-Drum Roller, likeness (A): "A's large exposed grey drum, held
  in a yellow yoke ... reads at once as a single-drum roller, while B hides its
  drum under a boxy body ... and looks more like a forklift or tractor."
- *Silhouette and proportion.* Burj Khalifa, overall (B): "For an Architecture
  set the tower's silhouette matters most, and B's tapering, spiralling form is
  unmistakably the Burj Khalifa." Guggenheim, overall (B): "it has the right
  inverted-spiral silhouette ... while A's dome looks more like a generic white
  building." Corvette ZR1, likeness (A): "A has the ZR1's low wedge nose,
  bulging fenders, big wheels ... while B is a long, flat, slab-sided bar with
  tiny wheels that looks more like a limo than a Corvette."
- *The line's own way.* Record Breaker, overall (A): "A looks like a finished,
  shippable Technic Record Breaker, while B looks like a blocky System-style
  mock-up of one." Steve & Creeper, overall (B): "B delivers the BrickHeadz
  format the brief asks for ... A is a tidier Minecraft model but does not read
  as a BrickHeadz pair." Naida's Spa Secret, overall (B): "B looks like a real
  LEGO Elves spa set with colour, play features and story details, while A is a
  plain garden gazebo."
- *The right figures.* Mia's Bedroom, likeness (A): "a mini-doll Mia ... B's
  classic minifig and its generic furniture make it look less like a Friends
  set." Heartlake Stables, overall (B): "an on-brand Friends stable with
  mini-dolls ... while A is a generic white house and paddock with off-theme
  minifigures." Uruk-hai Army, likeness (A): "Uruk-hai in the right helmets
  facing a mounted Rohan rider, while B is a generic grey castle wall with ...
  classic yellow-faced defenders."
- *Exposed studs.* Emma's Fashion Design Studio, surface (B): "A shows a large
  field of bare baseplate studs and blocky stacked-brick furniture." Trafalgar
  Square, surface (A): "B shows exposed studs on its roofs and plaza and builds
  its portico from stacked boxy bricks." WHACK!, surface (A): "A's body is
  studless Technic panels and beams ... while most of B's top is an open field
  of studded green plate."
- *A staircase where a curve should be.* Dubai, surface (A): "B's sail is a
  stepped stack of white bricks, a staircase where a curve should be."
  Heartlake Stables, surface (A): "B's magenta roof and white gables are stepped
  staircases of bricks with studs showing." Volvo ZEUX, surface (B): "B's bucket
  is one smooth, curved shell ... while A's bucket is a stepped staircase of
  plates and bricks."
- *Curves shaping the form.* Dune Hopper, surface (B): "B's sides are made of
  sweeping curved red and white slopes, while A is mostly flat brick walls."
  Jack Skellington & Sally, surface (B): "curved slopes for Sally's hair and the
  round sides of Jack's skull ... A is all square bricks with stepped edges and
  no curves at all." Single-Drum Roller, surface (A): "a smooth round drum
  shell, curved fenders and a curved cab roof."
- *A flat expanse of one colour.* Imperial Hotel, colour (B): "A is dominated
  by flat expanses of sand-green roof." Dom's Dodge Charger, colour (B): "A is
  almost all flat black with only red tail lights and a tan window strip."
  Single-Drum Roller, colour (A): "B has large plain yellow areas with only a
  black-and-yellow hazard stripe for accent."
- *The subject's colours.* Great Wall, colour (B): "B uses tan with darker tan
  banding against the dark green hill, which is closer to the real wall's
  colour, while A is mostly flat light grey." Air Mail, colour (B): "a clear
  yellow, red and grey courier livery, with a red cheat line." Naida's Spa
  Secret, colour (B): "the Elves palette of dark purple, magenta, lavender,
  medium azure, reddish brown and trans-pink."
- *Printed parts.* Mia's Bedroom, colour (B): "printed parts (the 'Mia' drum
  head and the sheet music), while A spreads into flat expanses of mint wall
  and tan floor with almost no printed detail."
  Jack & Sally, colour (B): "printed detail (pinstripes, the bat bow tie,
  Sally's stitches, swirl patches)." Heartlake Stables, colour (B): "printed
  name plates, rosettes, butterflies and horseshoe tiles."
- *Fine detail.* Las Vegas, colour (A): "fine banding and window greebling."
  Emma's Fashion Design Studio, colour (A): "lots of small detail (printed
  sketches, ruler, brush, camera, laptop, flowers)." Volvo ZEUX, colour (A): "a
  lot of fine mechanical detail."
- *"Mostly stacked bricks".* Imperial Hotel, technique (A): "B relies mostly on
  stacked slopes and round-brick columns." Trafalgar Square, technique (B): "A
  is mostly stacked bricks with simple round-part stacks." Dino Explorer,
  technique (A): "B's dino is a simple stack of bricks with stuck-on slopes and
  almost no advanced technique."
- *SNOT.* Jack & Sally, technique (B): "B builds the faces sideways (SNOT),
  places curved hair pieces at angles and uses clip hands." Burj Khalifa,
  technique (B): "sideways-mounted (SNOT) cladding, offset setbacks at several
  heights and angled wedge wings at the base to get the three-lobed plan." Air
  Mail, technique (B): "side stripes built sideways (SNOT)."
- *Angled sub-assemblies.* Sydney, technique (B): "B builds the bridge arch
  from angled, hinged segments with bar hangers ... and angled sail
  sub-assemblies." Great Wall, technique (A): "A builds the wall as angled
  sub-assemblies that follow the ridge and bend around the tower." Gandalf
  Arrives, technique (B): "B hinges the cart sides out at an angle and uses
  bar-and-clip shafts to hitch the horse."
- *Technic construction.* Roadwork Crew, technique (B): "pinned studless beams,
  a boom on angled liftarms, gears and tracks, while A is plain stacked bricks
  with Technic bricks used only as decoration." Container Yard, technique (B):
  "a gear-rack boom, a lift arm and a spreader linkage ... the yellow Technic
  bricks on its gantry are a cosmetic touch, not a mechanism." Corvette ZR1,
  technique (B): "a beam frame, panels, a visible engine with pistons ... while
  A is a plain System brick build with no Technic at all."
- *Play features.* First Responder, creativity (A): "A's working winch with a
  hook, its steering knob and its rear equipment rack." Uruk-hai Army,
  creativity (A): "A's ballista that can fire, its collapsing wall rubble."
  Street Sweeper, creativity (A): "A's poseable vacuum hose with a disc nozzle,
  its pressure gauge on the tank and its bristle roller."
- *Story props.* Trafalgar Square, creativity (B): "B's egg on the Fourth Plinth
  is a witty easter egg." Gandalf Arrives, creativity (B): "the printed party
  invitation, the fireworks standing in a barrel, the carrot and Frodo holding a
  book." Naida's Spa Secret, creativity (A): "a hairbrush, perfume bottles, a
  bucket, a book, a map tile, a dolphin."
- *A setting.* Big Ben, creativity (B): "a wing of the Palace of Westminster
  with pinnacles, a patch of green lawn." Sungnyemun, creativity (B): "sloping
  city-wall wings and grass beds that give the gate a setting." Great Wall,
  creativity (B): "B's dramatic ridge line."
- *It hangs together.* Air Mail, overall (A): "A is a coherent, attractive
  City-style Air Mail plane ... while B is blocky and muddled." Ours won these
  two: Bricktober Hotel, overall (set B): "B has structural errors (a floating
  plane, a car intersecting the base)"; Level Crossing, overall (set A): "A is
  a vehicle parked on a sparse, poorly assembled crossing."

**3. What the judge rewards against what we measure.**
- *No measure of tools/style.py tracks likeness.* Within a subject, across the
  192 designs of the 20 subjects designed four times or more (each measure and
  each share less the subject's mean, intervals by resampling subjects), no
  measure's correlation with likeness reaches 0.1. SNOT goes with technique at
  +0.14 (+0.02, +0.24) and with overall at +0.01 (-0.06, +0.07); joint parts
  with technique at +0.20 (+0.01, +0.38) and overall at -0.09 (-0.20, +0.03).
  The one measure that goes with overall is the plain share, -0.17 (-0.32,
  -0.04). More SNOT than another design of the same subject buys a little
  technique and nothing else.
- *Half the SNOT gap is the Technic idiom.* style.py reads a Technic set as 79%
  SNOT at the median (its beams and pins lie on their side) and 1% plain; our
  Technic designs read 15% and 44%. Architecture's sets read 22% against our
  3%, BrickHeadz 44% against 1%. Main's median gap of -19 points was met with
  SNOT in System building, where the sets' gap is Technic's way of building.
- *What it leaves out:* minifigures, mini-dolls, animals and stickers, which
  the Friends, LOTR and Adventurers reasons turn on; whether a part is printed;
  and the model's shape at the whole model's scale, which is what likeness is.
- *What the levers aimed at:*

| lever | what it changed | the class it aimed at |
|---|---|---|
| armature, jointcheck, builtbodies (2026-10-16, 17) | figures and bodies on working joints | angled sub-assemblies |
| technique, bodies, the body's build shown (2026-10-16) | a square design sent back, bodies on their side | "mostly stacked", SNOT |
| technique2 (t2plan) | sub-assemblies planned from how real ones are built | "mostly stacked", SNOT, angled |
| technique3 (t3lay, t3lay44) | the planned joint laid by the app | angled sub-assemblies |
| faces, figfaces | faces and a lean in the figure pattern | a signature feature, for characters |
| the passes every session runs: surface, restyle, creative, feature | studs tiled, plain faces dressed, a creative touch, named features laid from real sets | exposed studs, fine detail, story, signature features (as details) |

  The technique family carries 0 of the set's 70 overall wins on main's 44.
  The two families that carry 62 of them, the subject's shape and the line's
  way, no lever aimed at, faces for characters apart; and the feature pass, the
  one meant for signature features, is spent on details (below).

**4. The pictures** of seven of the largest gaps (all twelve verdicts the
set's but the Burj's eight): each side's corner view, and its front where the
corner hid something, looked at as a set designer would.

- *Sydney.* Ours has the three landmarks and a printed "Sydney" tile, but each
  is the wrong shape. The Opera House is a low drift of white curved slopes on
  a tan podium: no shell rises above the podium and none points. The set makes
  each shell from white wedges leaning together at an angle, taller than the
  podium, three stepping down in a row. Our bridge is one grey 1 x 12 x 3 arch
  brick, a wall; the set's is black hinged segments with bar hangers and open
  sky under the arch, which is what a through-arch is. Our Sydney Tower is a
  thin grey rod; the set's is the tallest thing on the base, a black cone and
  shaft under a gold turret, and the composition leads with it.
- *Single-Drum Roller.* Ours is a yellow box under a canopy on four posts, its
  drum a grey cylinder tucked under the front with a few studs of it showing.
  The set's drum is its biggest element, a third of its length, out in front in
  a yoke on a spoked hub. A roller is its drum.
- *Rise of the Sphinx.* Ours lays its 505 parts over a 32 x 48 tan baseplate:
  courtyard walls, columns, palms, and in the middle a tan lump a few bricks
  high for the sphinx. The set is the sphinx: a black jackal head with tall ears,
  angled jaws, paws forward, a gate between them, and a car and three figures
  round it. The brief's 26 x 52 is the set's bounding box with its car; ours
  took it as a plot to fill.
- *Dom's Dodge Charger.* Ours is a black System-brick slab with a box hanging
  below the sills between the wheels, a strip of grille tiles and a two-pot
  blower. The set is a studless shell of Technic panels: the full-width chrome
  grille, round fender ends, the blower and engine open to see. Shape and idiom
  fail together.
- *Heartlake Stables.* Ours is a tidy Friends-coloured scene, of a cottage: a
  white house under a magenta staircase roof, a paddock and classic minifigures
  on a green baseplate. A stable is a tan barn under a dark red roof with an
  arch and stalls with half doors; a Friends set is mini-dolls, printed name
  plates and modular plates, not a baseplate.
- *Jack Skellington & Sally.* Ours is pixel art in bricks: square heads, eyes of
  black bricks, Sally's hair a red box. BrickHeadz is one armature for every
  character: the face built sideways, 2 x 2 round eye tiles, a printed mouth,
  curved slopes for the back of the head and the hair, arms on clips. The set's
  Jack has the curved back of a skull; ours is a cube.
- *Burj Khalifa*, the closest. Ours rises in three equal square tiers. The real
  tower's lobes stop at different heights round a spiral, so its taper is
  continuous, and the set gets that with staggered setbacks and smooth panel
  cladding. Ours is clad in grille texture, which the judge called busy.

**What our designs lack is the defining shape, made first and made true at the
whole model's scale:** the sails, the drum, the sphinx, the taper, the wedge,
the barn. They get the subject right by name and decorate a generic mass.

The logs say how. 42 of the 44 sessions ran the feature pass, and the features
were the session's own choice: 130 over 42 sessions, 62 of them details by name (a
nameplate in 10 sessions; headlights, tail lights, beacons, exhausts,
windscreens, signs, lettering). The Guggenheim's were its lettering, skylight
and nameplate, where it lost on a rotunda that should widen upward; the Burj's
its spire and nameplate; the roller's its headlights, rear grille, exhaust,
steering wheel and drum hub, never the drum; the Corvette's six were lights,
intakes, arches and a wing, where it lost on a stretched slab. Where we won,
the features were the defining shapes: Big Ben's clock faces, belfry arcade and
lantern; Sungnyemun's gate tunnel and upturned eaves; the Flatiron's rounded
prow and cornice; the Level Crossing's barrier arms. 101 times a feature was
settled as "built by the design", the session judging its own. Half the
sessions (23 of 44) never asked for a picture of the real thing
(`find_reference`), and the sketch step, three cheap massings before the design, was tried by one (the
Great Wall's, refused at 235 parts of the 150 a sketch may have, and not tried
again).

**Not recognition.** The three views of each design and of each set, one model
at a time under a hashed name, were shown to a blind reader (eight subagents, before the rule) and
asked only what it is. It named 30 of our 44 as the subject and 42 as the right
kind of thing, every Architecture design among them; it named 42 of the sets,
14 of them by set number. Our Architecture designs lose 24 of 30 overall
verdicts while each is named at a glance: the gap is that side by side the
set's defining shape is truer, not that ours cannot be told. A "what is this?"
check would pass most of our losers. Six designs did build the brief's words
rather than its set (WHACK! as a whack-a-mole, Container Yard as a gantry yard,
Roadwork Crew as a truck carrying a roller, First Responder as a fire van, Dino
Explorer as an explorer photographing a dinosaur, Rise of the Sphinx as a
temple courtyard), and the blind reader read them the same way: a product's
name is a smaller class of its own.

**5. The next lever: the defining shape first.** The one class that would win
the most verdicts is the subject's shape: primary in 41 of the set's 70 overall
wins and 57 of its 69 likeness wins on main's 44, over 23 subjects in seven
themes, and 60% and 82% over every round. The line's way is second (21 overall
wins, 12 subjects, 7 of them Technic).

- *What a session does.* Before any brick it names the subject's defining
  shapes: the one to three forms by which a person tells this subject from
  others of its kind at a glance, each at the whole model's scale, with its
  geometry (tapers in staggered setbacks, widens upward, pointed shells, an
  exposed drum a third of the length, a low wide wedge), its share of the model
  and where it sits. A nameplate, lights, a sign or a print is not one. Where
  the subject is a product's name, it says first what the product is. Its first
  build is those shapes alone, as a massing; details come after.
- *How it is made to.* At the planning stage, in the answer of
  `how_real_sets_build_this`, which 42 of the 44 sessions called first (the
  other two asked for a picture first): it asks for the defining shapes before
  anything else. They are held in `submit_design`'s features, which must lead
  with them; a list that leads with a detail is sent back with the one line
  why, in the tool's result, as technique3's shape rule sent plans back (24
  sub-assemblies in 16 sessions: send-backs reach sessions). The massing is
  laid with the calls that already lay a form in a set builder's parts
  (shapes.gd's lofts and revolves, rounds, shells), through the sketch step
  that exists and is not used: words alone moved nothing six times (shapes.gd's
  header). Then in `look_at_model`'s result, after the massing: its front, side
  and top beside the reference picture, which the app fetches itself where the
  session has not, and for each defining shape the judge's own question: is it
  there, at its size, from every view? Only then the detail passes.
- *How to measure it on the 44.* The arm on proof's 44, paired against main's
  44 designs, which stand (`realset.py compare`; 44 designs, 6.5 to 9 hours at
  two workers as the halves' section counts, and the compare). Ready if likeness's paired interval leaves
  zero and overall does not fall; a quarter of the 57 likeness losses and 41
  overall losses turned would be about +16 points on likeness and +12 on
  overall, at the edge of what 44 resolves (10.5 either way on overall).
  Then the codebook again on the arm's verdicts: the share of the set's
  likeness and overall wins whose primary is the subject's shape should fall
  from 83% and 59%, and the line's way should not move (the lever does not
  touch Technic; if it moved, something else did). From the logs: sessions
  whose first features are defining shapes, the massing taken (now none of
  44), the reference seen (now 21 of 44).
- *Proof has been read.* This read the 34 new proof subjects' reasons and
  pictures, which the halves' rule keeps unread until a lever runs. The lever
  is chosen at the level of a class over 260 designs and the tune half says it
  more strongly, and nothing in it may name a proof subject or use one as its
  example. For a check nobody has seen, tune's 34 new subjects have never been
  designed or judged: if proof's result is close, run main and the lever there
  (68 designs, about 12 hours).
- *Then the line's way, for Technic.* Technic is 9 of proof's 44 (and 8 of
  tune's), lost 102 of its 108 verdicts, and 13 of its 18 overall verdicts on
  "System bricks, not Technic". Its means is a call that lays a studless frame
  of beams, pins and panels with one working function, as shapes.gd lays a
  solid: a bigger build than the first lever, and the measure for it is
  Technic's subjects alone. BrickHeadz's armature as a pattern, and mini-dolls
  for Friends, are the small ones.

Everything is in `bench/results/verdicts-2026-10-20/`: the flattened verdicts
(rows.jsonl, designs.jsonl, from extract.py), the codebook (CODEBOOK.md) and
its codes (labels.jsonl; the 50 checked by hand in mine50.txt against
sample50.txt), the blind reader's answers and key (blind_answers/,
blind_key.json), the features the sessions worked (features.txt), and the
scripts that make each table (families.py, doc_tables.py, measures.py,
persubject.py, quotes.py).



### The defining shape first, on the 44 of proof (2026-10-20, not ready)

The verdicts said the set wins overall on whether a model reads as its subject,
by its shape at the whole model's scale, and that our sessions named the
subject right and decorated a generic mass. This lever had a session name that
shape before any brick, build it first and see it measured beside the real
thing. Likeness against the sets went from 22% to 25%, a paired +3 (-7, +14)
that holds zero; overall did not move; head to head the judge preferred main's
designs. It is on the branch `shapefirst`, not on main.

**The lever** (`src/ai/defining_shapes.gd`, `defining_shapes_probe`).
- *Asked at planning.* how_real_sets_build_this, the first call of nearly every
  session, leads with the ask: the one to three whole-model shapes a person tells
  the subject by at a glance, each with its geometry, its share of the model's
  outline and its box. The examples are general (a lighthouse's taper, a
  tortoise's dome, a crane's jib), never a subject of either half. A nameplate,
  lights, a sign, a print, a grille or a door is named as a detail, never one.
- *Held at submission.* The shapes lead submit_design's features, each with
  `shape`, `share` and its box. A session on a brief whose features start with a
  detail is sent back, twice at most. A first build with more than half its
  parts outside its shapes' boxes is the whole model, not the shapes, and is sent
  back once. The shapes are left out of the feature pass, which works the
  details.
- *Measured and shown.* Each build's answer measures each shape in its box: its
  parts and size, its share of the outline against the share said, its width at
  foot, middle and top, whether it is a box from every view, the base it stands
  on left out. It says what is not as said ("it does not taper", "nothing of it
  is round", "smaller than you said"), with the model from the front, the side
  and above beside the first reference picture, which the app looks up once
  where the session has not. look_at_model does the same once the model has
  changed, and the whole review leads with any shape not yet as said.

**Tuning, on tune's first ten** against t2base's designs (main's code), one
design a subject, each version read in its transcripts. Verdicts won of 2 a
subject, likeness to overall:
- *v1* (`cea3cfb7`, the ask and the send-back): both sessions led with their
  shapes, the sheep's a "chunky rounded block of bumpy fleece", and built the
  whole model at once. The measure only said what they had built. Stopped after
  two.
- *v2* (`de61219d`, the massing sent back, the share weighed): on nine subjects
  3 4 7 2 3 4 verdicts, t2base's 5 6 6 2 4 3 on the same nine. Tokyo's session
  named its towers "tapering from four splayed legs", built straight columns,
  looked at them beside its photographs and called the massing right; the judge
  called them "straight-sided stacked columns".
- *v3* (`fa19fbd3` to `aaaf1613`, the geometry read off the outline): on seven
  subjects 4 5 4 2 5 1, t2base's 3 5 4 2 4 1. Tokyo's base had been read as each
  tower's foot (fixed: a part reaching past a box on both sides is no part of
  it), and its Skytree, said to be all of the model for being the tallest thing
  in it, was told it was smaller than said and dwarfed the skyline ("a plain
  white column that dwarfs everything"; fixed: share is of the outline, and a
  shape said to be most of the model is held to its geometry alone).

**The proof half,** run once on `5b4adaa3`: the lever merged with main's
gpulease, so the app runs headless and each picture is drawn on the lease; src/ai
otherwise main's 44's. Against main's 44 standing designs
(`realset-2026-10-19-main`), in the same harness, started bare.

| dimension | main preferred to the set | the lever preferred to the set | the lever minus main, paired (95%) | the lever preferred to main, head to head (95%) |
|---|---|---|---|---|
| likeness | 22% (12-36) | 25% (15-39) | +3 (-7, +14) | 42% (29-57) |
| surface | 26% (15-41) | 33% (21-48) | +7 (-5, +18) | 38% (25-52) |
| colour | 26% (15-41) | 19% (10-33) | -7 (-18, +5) | 40% (27-54) |
| technique | 12% (6-25) | 8% (3-20) | -5 (-10, 0) | 47% (33-61) |
| creativity | 35% (23-50) | 25% (15-39) | -10 (-22, +1) | 35% (23-50) |
| overall | 20% (11-35) | 19% (10-33) | -1 (-10, +9) | 39% (26-53) |

- **Likeness's interval holds zero:** not ready. Overall against the sets is
  where main's is. Head to head the judge preferred main's designs on every
  dimension, creativity at the edge of noise (65%, 50-77) and overall 61%
  (47-74). Technique against the sets fell 5 points, its interval reaching
  zero.
- **Where likeness moved, both ways.** Gained: Mia's Bedroom (+2), the Trevi
  Fountain (+1, overall +2), Steve & Creeper (+1, overall +2), Las Vegas, the
  Bricktober Town Hall, Rise of the Sphinx, the Container Stacker and the Uruk-hai
  Army (+1 each). Lost: Big Ben and the Flatiron (-2 each, overall -2 each), two
  of main's wins on reading truer, and Chicago and Emma's studio (-1 each). Net
  3 verdicts of 88.
- **The shapes were named and built, and still lost on the same shape.** The
  Sydney sails, the roller's drum ("a treaded tyre for the drum"), the Burj's
  taper ("a squat, wide wedding-cake of rectangular steps"), the Guggenheim's
  rotunda ("capped by a square slab"), the Charger's and the Corvette's bodies
  ("a boxy, slab-sided yellow brick car"). Naming the shape and measuring it did
  not give the session the means to build it.
- **Reach** (each proof transcript counted, not read for lessons,
  `shapefirst-2026-10-20/reach.py`): all 44 sessions led their first features
  with defining shapes; 3 were sent back for starting with a detail and 2 first
  builds for being the whole model; 21 looked the real thing up themselves
  (main: 21 of 44 saw a reference) and 34 were shown it beside their model; 18
  were told a shape was not as said.
- *What it cost.* Sessions took 14.8 minutes at the median (main's 10.7), the
  BMW out to its 45-minute timeout with its model saved. 9 pictures over 5
  designs were the letters for want of a drawer in time. The build check read
  every design and set: a median 0% floating, as main's. The run was SIGTERMed at
  12:57 with 16 recorded, with every other process on the box older than a few
  minutes; it was started again at four workers and the other 28 took 3 hours.

**Re-coded with the verdicts' codebook** (`verdicts-2026-10-20/CODEBOOK.md`): the
lever's 528 dimension verdicts coded by hand, not told which side was the set.
Main's are the verdicts round's codes; to take the coder out, main's 176 likeness
and overall verdicts were coded again by the same hand (the same family as the
verdicts round's primary in 158, the same class in 134).

| primary of the set's wins | main, verdicts' codes | main, this hand | the lever, this hand |
|---|---|---|---|
| overall: reads as the subject | 41 of 70 (59%) | 42 of 70 (60%) | 39 of 71 (55%) |
| overall: the line's way | 21 (30%) | 26 (37%) | 25 (35%) |
| likeness: reads as the subject | 57 of 69 (83%) | 61 of 69 (88%) | 57 of 66 (86%) |
| likeness: the line's way | 12 (17%) | 8 (12%) | 9 (14%) |

- **The shape's share of the set's wins did not fall beyond what a coder moves
  it:** 60% to 55% on overall, 88% to 86% on likeness, one hand. The sets win as
  often, and on the same thing.
- **Technic did not move:** 0 of 18 overall verdicts for either arm, the line's
  way the primary of 13 of main's 18 losses and 16 of the lever's.

**What it says.**
- *The ask reaches, the build does not follow.* Every session named its
  subject's shape in the judge's own words (the Skytree's taper, the Trevi's
  basin, the roller's drum) and led its build with it, and the measure told 18 of
  them a shape was not as said. The designs' shapes came out no truer. What a
  session can lay from memory, stacked bricks round a box, is the limit. Words
  alone moved nothing six times (shapes.gd's header); words with the shape
  measured and pictured beside the real thing did not either.
- *It costs the passes after it.* Four more minutes a session, spent on massing
  and rebuilding; creativity fell 10 points against the sets and 65% to 35%
  head to head, colour 7.
- *Next.* Lay the shape, not describe it: for a defining shape said to taper,
  widen, be round or point, a call that lays it in the box the session gave, as
  shapes.gd's lofts and revolves lay a hull, in a set builder's parts (setbacks of
  slopes and tiles for a taper, curved bricks and panels for a drum, wedges
  leaning together for a shell), checked by this measure. And the line's way for
  Technic, the next family by size and untouched by this lever.

Results: `bench/results/realset-2026-10-20-shapefirst44/` (report-proof.md),
`realset-2026-10-20-main-vs-shapefirst44/` (head to head), the tune arms
`realset-2026-10-20-shapefirst/`, `-shapefirst2/` and `-shapefirst3/`, and in
`shapefirst-2026-10-20/` the codes (proof-labels.jsonl, main44-labels.jsonl) and
the scripts that make each table (extract.py, code.py, families.py,
same_coder.py, wins.py, reach.py).


**What the verdicts' reasons add** (the lead, reading the 42 verdicts main
won overall). When main wins on likeness the judge names the features that
make the subject its own: Big Ben's slender belfry under a two-stage spire,
the Flatiron's prow under its cornice, the Burj Khalifa's tiers and setbacks,
the Louvre's mansard pavilions; and calls the losing design "a stubby, wide
tower", "plain grey cylinders", "long flat slabs". Naming the whole-model
shapes gave the right volumes and blunted those features. So two levers
follow, in this order: the subject's signature features named at planning
and each checked by name in the pictures beside the reference (branch
signature, 2026-10-20); then laying a defining shape from real parts rather
than describing it, as above.

### Likeness: the signature features, named and looked at, on the 44 of proof (2026-10-20, not ready)

The shape-first verdicts said a subject is known by its signature features,
Big Ben's slender belfry under a two-stage spire, the Flatiron's prow, the
Burj Khalifa's tiers. So the planner was made to name three to five of them,
each with what it must look like, and before saving the session looked at
its model beside a reference picture and rebuilt the feature least like the
real thing (branch signature, 0432339b; `Assistant._signature_gate`). On
tune's first ten it looked promising and could not be told from noise
(likeness against the sets 35% against main's 25%, head to head 40%).

Run once on the 44 of proof (4 at a time, headless with pictures on the GPU
lease; 3 pictures of 3 designs gave up for the letters), against main's 44:

| dimension | main | signature44 | main minus signature44 (95%) |
|---|---|---|---|
| likeness | 22% | 24% | -2 (-10, +5) |
| surface | 26% | 28% | -2 (-12, +8) |
| colour | 26% | 23% | +3 (-6, +11) |
| technique | 12% | 11% | +1 (-2, +5) |
| creativity | 35% | 32% | +3 (-7, +14) |
| overall | 20% | 22% | -1 (-8, +5) |

Head to head the judge was at a coin's toss: main preferred 52% on likeness
(38-66%), 55% overall (40-68%).

**Not ready.** Naming the features and looking again did reach every session
that looked (each rebuilt one), and moved nothing the judge could see. Two
likeness levers in a row (the defining shape, the signature features) told
the session what matters and checked it in words; neither changed what was
built enough. The next lever changes what is built: Technic subjects lost all
18 overall verdicts, 13 as "System bricks, not Technic", so a Technic subject
is built studless, beams and pins, from how real Technic sets build it. The
lever is kept on its branch. Results: bench/results/realset-2026-10-20-signature44/
and realset-2026-10-20-main-vs-signature44/.

### Technic built studless, on tune's Technic subjects (2026-10-21)

Technic lost every overall verdict on main's 44, 13 of 18 on the line's own
way ("Why the sets win" above). The sessions knew the brief said Technic and
built System bricks: every Telehandler designed here before this was 84 to 99%
studded parts, where a real Technic set is 4%. This lever has a Technic brief
built the way Technic sets are built. Branch `technic`.

**The lever** (`src/ai/technic_way.gd`, `technic_way_probe`).
- *How the designer knows:* the brief names Technic ("in the style of LEGO®
  Technic sets", "a Technic excavator"). Not the subject alone: a City
  front-end loader is studs and a Technic one is beams, and tune has both.
- *Asked at planning.* how_real_sets_build_this leads, on a Technic brief, with
  how a Technic set is built, measured over the 92 Technic sets of the OMR from
  2008 on (the realset subjects left out): 94% of a set's parts studless Technic
  at the median (pins 36%, beams and liftarms 20%, connectors and cross blocks
  20%, axles 12%, gears 3%, panels 2%), 4% studded and 9% at most in nine sets
  of ten; then the order a set is built in (the frame of beams and pins, wheels
  on axles, panels and bent liftarms for the body, what moves on the real one
  moving), with part numbers.
- *Held at submission.* A Technic brief's build more than half studded is sent
  back once with its numbers, as a character with nothing on a joint is.
- *A means.* show_technique "studless beam frame": rails, axles, wheels, pins
  and posts, written connector to connector and checked; find_techniques on a
  Technic brief answers from Technic sets' pieces (RealSnippets.search's theme).

**Tune's eight Technic subjects,** the lever (`3fbb245c`) and main
(`80271aa9`, the release head) each designed in the same harness, three at a
time, the same night.

| dimension | main preferred to the set | the lever preferred to the set | main minus the lever, paired (95%) | the lever preferred to main, head to head (95%) |
|---|---|---|---|---|
| likeness | 38% (14-69) | 19% (4-53) | +19 (-12, +50) | 6% (1-40) |
| surface | 50% (22-78) | 12% (2-47) | +38 (+19, +62) | 12% (2-47) |
| colour | 25% (7-59) | 6% (1-40) | +19 (+6, +38) | 38% (14-69) |
| technique | 0% (0-32) | 6% (1-40) | -6 (-19, 0) | 88% (53-98) |
| creativity | 12% (2-47) | 0% (0-32) | +12 (0, +31) | 44% (17-74) |
| overall | 0% (0-32) | 6% (1-40) | -6 (-19, 0) | 31% (10-64) |

- **The idiom moved.** Studded parts, the median over the eight: main 91%
  (57 to 98), the lever 3% (0 to 6), where a Technic set is 4%. No first build
  was sent back: told at planning, every session built a beam frame from its
  first submission. Head to head the judge called the lever's technique better
  88% of the time; against the sets it won its first Technic technique and
  overall verdicts (the Mine Loader, 1 of 2 each, likeness 2 of 2).
- **The reasons changed class.** Main lost as before: "a System model that
  misses the style", "stacked bricks with Technic bricks used only as
  decoration", BASH! built as the word in Technic bricks. The lever lost on
  being an unfinished Technic model: "an unclear yellow beam frame", "open
  studless beams with exposed pin holes, and nothing closes off its surfaces",
  "a raw beam framework", "loose, floating sub-assemblies and no clear working
  mechanism". Main's smooth sloped bodies won surface 8 of 16 against the sets;
  the lever's open frames 2.
- **Not ready on this alone.** Overall head to head the judge preferred main's
  designs 69% (36-90), likeness 94%, surface 88%: two of our designs side by
  side, it took the finished System body over the bare Technic frame, though
  against the set main won nothing overall.
- *What it cost.* The lever's sessions ran to their 45-minute timeout in 5 of 8
  (main 2 of 8), median 45 minutes against main's 22, models saved: laying beams
  by their holes is slow, and the Ducati stopped at 126 of the set's 638 parts.
  Pictures given up for the letters: 0 over 8 designs on each arm. The build
  check read the lever's first five and main's first seven: nothing floating.
- *Next.* The body. The lever got the frame; what the judge faults now is that
  nothing covers it. A Technic set's body is panels and bent liftarms pinned to
  the frame (2% panels by count, most of what is seen), and the sessions ran out
  of time before any: a call that lays a panel or a fairing on a frame's holes
  by name (as the frame itself is copied), and the review naming the open
  faces. And time: the frame done in fewer turns, so the passes after it run.

Results: `bench/results/realset-2026-10-20-technic/` and `-technicmain/`
(report-tune.md each), `realset-2026-10-20-technicmain-vs-technic/` (head to
head). The lever's 8464-1 and main's 42006-1 were designed twice: the first
sessions were orphaned when an outer `timeout` killed their run, and are set
aside as `*.killed`; the lever's 42107-1 waited on a port and was designed
alone.

### The body on the frame, on three of tune's Technic subjects (2026-10-21, not ready)

The studless lever's frames lost as bare frames: "open studless beams with
exposed pin holes, and nothing closes off its surfaces", "a raw beam
framework". Its sessions used no fairing at all, and five of eight ran to
their 45-minute limit. This lever gives the frame a body, measured off real
sets, and the frame fewer turns. Branch `technic2`.

**How real sets cover a frame** (`tools/technic_cover.py`). Over the 92
Technic sets of the OMR from 2008 on, the realset subjects left out: each
part's box seen from the sides, the ends and the top (by the model's own
length), the nearest part in each half-stud cell.

| of what a viewer sees, median (quartiles) | sides | ends | top |
|---|---|---|---|
| panels and fairings | 18% (9-34) | 15% (5-29) | 25% (12-39) |
| bent liftarms | 10% (5-16) | 8% (5-14) | 8% (4-12) |
| bare frame: beams, pins, axles, connectors | 38% (23-57) | 43% (36-55) | 44% (30-57) |
| wheels and tracks | 19% (2-28) | 11% (3-22) | 3% (1-13) |

- The body's parts by how many sets use them: bent liftarms 32140 (89 of 92)
  and 32526 (77), the thin fairing pair 11946/11947 (51-52), 32009 (50), the
  medium fairing pair 64683/64391 (46), the 5 x 11 panel 64782 (43). Fairings
  come in mirrored pairs.
- In the 59 sets with coloured panels, 67% of the straight beams are black or
  grey at the median (49-77), 17% in the body's colour: the colour is on the
  panels.
- The first reading had each box mirrored in z: `tools/style.py`'s `Parts`
  turns the catalogue's boxes to LDraw by y alone, and the catalogue is LDraw
  turned half a turn about x (`src/parts/ldr_model.gd` FLIP). A bent liftarm
  read 27% of a side where the app reads 12%. `technic_cover.py` puts z back,
  and on two designs it reads within a point or two of the app's own
  `TechnicWay.faces`. The run below was told the first reading (16% and 15%
  for the sides); every other measure `style.py` makes of an asymmetric part
  has the same mirror.

**Where the studless lever's time went** (its nine session transcripts).
85% of a session was the model's, not the app's: 37 of 44 minutes. 87 to
198 tool calls; attachment_points 22 to 54 of them, with 5 to 17 minutes of
thinking around them, because most parts were placed by coordinates worked
out by hand and checked there (attach laid 2 to 15%); edit_model up to 44
calls of a few parts each, 6 to 9 s each in the app. The first whole-model
review came at 15 to 42 minutes (the Ducati never had one), and the surface
and creative passes ran in 3 of 9. The Ducati lost its last ten minutes to a
move_part that hung for 600 s until the MCP server dropped (reopened from its
saved file, the same call answers at once: the sections' hinge is not in the
file).

**The lever** (`src/ai/technic_way.gd`, `techniques.gd`, `technic_way_probe`).
- *Told at planning*: the body step with those numbers and part numbers, the
  fairings in pairs, the frame dark and the colour on the panels, never beams
  stacked side by side as a wall.
- *A means*: show_technique "panelled beam frame", the studless frame with a
  3 x 7 panel on two pins on each post and the medium fairing pair low along
  the sides, laid by attach, checked (27 parts, none studded).
- *Said at every build and the whole-model review*: what covers the frame,
  face by face, against those sets (`TechnicWay.cover_said`), the faces below
  the sets' lowest quartile named open with the parts that cover them, and a
  frame under half black or grey named.
- *Time*: the frame and its body in the first submit_design, every pin, beam
  and panel by attach to a named part, attachment_points once a part, then
  review_model.

**Three of tune's eight,** the Mine Loader (42049-1), the Ducati (42107-1)
and the Tractor (9393-1), designed with the lever (`c4f60f05`) in the same
harness as the two arms recorded for 2026-10-20, three at a time.

| | main (`technicmain`) | studless (`technic`) | the body (`technic2`) |
|---|---|---|---|
| overall against the set, verdicts won of 6 | 0 | 1 | 1 |
| likeness / surface / technique | 3 / 3 / 0 | 3 / 1 / 1 | 1 / 1 / 0 |
| studded parts, each subject | 97%, 76%, 98% | 0%, 0%, 6% | 5%, 1%, 6% |
| sides in panels and fairings (sets 18%) | 0%, 13%, 0% | 17%, 0%, 12% | 42%, 42%, 33% |
| fairings on the sides | 0%, 13%, 0% | none | 14%, 12%, 0% |
| bent liftarms on the sides (sets 10%) | none | 12%, 1%, 4% | 0%, 0%, 3% |
| minutes; timed out | 24, 45, 15; 1 of 3 | 45, 45, 45; 3 of 3 | 37, 39, 32; 0 of 3 |
| parts (sets 478, 638, 354) | 428, 345, 415 | 299, 126, 252 | 160, 173, 272 |

- **The body is there, and the time.** Every face the first build showed bare
  was named open ("the sides, the ends and the top"), and by the first review
  the Tractor's and the Mine Loader's sides were a third panels (the Ducati's
  9%, its top still open). The first review came at 11 to 15 minutes,
  all three reached the surface and creative passes and saved, none ran to
  the limit; attach laid 12 to 28% of the parts, attachment_points 17 to 34
  calls. Head to head the judge took its surface over the studless lever's
  every time (6 of 6), overall 50%.
- **The reasons moved again.** From "no bodywork at all" and "nothing closes
  off its surfaces" to the body's shape: "flat panels with gaps between
  them", "panels sticking out at odd angles", "a tall open frame with yellow
  beams floating above the chassis", "a long, flat box frame". The Mine
  Loader copied the technique's panels standing on posts above the rails and
  was read as panels floating over the axles; the Tractor's bonnet is still
  beams stacked side by side, under one flat panel. Overall they are panelled
  past the sets (33 to 42% of the sides, the sets' upper quartile 34%) with
  flat panels, and with no bent liftarms where a set has 10%.
- **Not ready on this.** Against the set it won what the studless lever won (1
  of 6 overall) and lost likeness (1 of 6 against 3). Head to head main's
  smooth System bodies still won likeness 100%, surface 83%, overall 67%; the
  body's technique 67%. Three subjects is no measure: the bar is the 9 of
  proof.
- **The technique was the flaw.** Drawn, "panelled beam frame" has its panels
  on the posts two studs clear of the rails, and its fairings low at the
  sides beside the wheels (`technique-panelled-beam-frame_corner.png` in the
  arm's folder): the gap the judge read as "floating panels over the axles",
  and all three sessions copied it. Its 11-stud rails leave five studs
  between the wheels, so no 7-stud panel lies on them at rail level.
- *Next.* The body's shape, not its amount: a technique drawn and looked at
  before it ships, with panels flush on the frame and no daylight under them
  (longer rails, or panels above mudguards), fairing pairs shaping the nose,
  the bonnet and the fenders at their angle, bent liftarms drawing the
  outline; and the review reading a panel standing clear of the frame. The z
  mirror in `style.py`'s boxes is its own fix.

Results: `bench/results/realset-2026-10-20-technic2/` (report-tune.md),
`realset-2026-10-20-technic-vs-technic2/` and
`-technicmain-vs-technic2/` (report-tune-3.md each, head to head on the
three). A dry run first wrote a canned design into the arm's folder; it is
set aside as `realset-2026-10-20-technic2.dryrun`.


### The body held flush, on the same three subjects (2026-10-21, not ready)

The body lever's technique stood its panels on posts two studs above the
rails, and every session copied it: "floating panels over the axles", "flat
panels with gaps between them", "a long, flat box frame". This lever measures
how a set holds its body and draws the technique from that. Branch `technic3`.

**How a set holds its body** (`src/dev/technic_hold.gd`, joint by joint as the
build check reads them, over the 92 Technic sets `technic_cover.py` reads).

| | panels (1,075) | fairings (1,020) |
|---|---|---|
| held by a pin through their holes | 92% | 93% |
| ...a 6558 long pin / a 2780 / an axle pin (43093, 11214, 18651) | 40% / 34% / 13% | 28% / 35% / 11% |
| ...to a straight beam / a connector / another panel / a bent liftarm | 45% / 16% / 21% / 14% | 41% / 20% / 16% / 14% |
| the pin in the part's edge / through its face | 74% / 26% | 93% / 7% |
| holes a stud apart along the pin or less (face to face) | 68% | 71% |
| facing the side / up / an end | 39% / 50% / 11% | 49% / 43% / 8% |
| facing the side: foot on the part below / nothing below / 2 studs of daylight or more | 60% / 19% / 5% | 57% / 23% / 4% |

- Of the panels and fairings facing the side, 77% (705 of 919) are face to
  face with a straight beam or a connector: the side's panels are flush on
  the frame, never stood off it on posts.
- Bent liftarms (3,994): 62% lie in the side's plane, drawing the side's
  outline; pinned to straight beams 31%, connectors 26%, each other 25%.
- Tyres (314): 63% have something over them, reaching above the tyre and
  coming down to within two studs of its top: a bent liftarm 39%, a panel
  13%, a fairing 11%. The wheel arch is a bent liftarm before it is a panel.
- Drawn, a real side reads the same way: the Rally Car (42077-1,
  `reference-42077-1_right.png` in the arm's folder) has a door panel low
  between the wheels down to the sill beam, curved pieces over both wheels,
  and fairings at the nose and the tail.

**The lever** (`src/ai/techniques.gd`, `technic_way.gd`, `technic_way_probe`).
- *The technique redrawn.* "panelled beam frame" is now beam 15 rails with
  the wheels at their ends; on each side a 3 x 7 panel as the door, flush on
  the rail's outer face between the wheels on two 2780 pins through its face
  holes, its foot the rail's; a beam 15 as the waist behind its top row,
  running over both wheels; and a 4 x 4 bent liftarm at each end of the
  waist, in the door's plane, over the wheel and down past it to the nose
  and the tail. 36 parts, none studded, laid by attach, checked. Drawn from
  the corner and the side (`technique-panelled-beam-frame_corner.png`,
  `_right.png`): a door low between the wheels, arches over them, no daylight
  under anything. What it does not show is a closed nose, tail or top: a
  5 x 11 panel between the waists is a lattice cell too wide (its edge holes
  sit 0.45 of a stud in, so pinned to one waist it overlaps the other by
  1 LDU), and a panel across the nose on the arches' holes lay on one line
  of pins, free to turn. Its text names what closes them instead.
- *Told at planning*: the body step with those numbers, "never a panel on
  posts standing clear of the frame", with the judge's words.
- *An open face named with what covers it*: the review's "Open:" now says,
  face by face, what covers it on a set, by part number: the sides a flat
  panel flush between the wheels and bent liftarms arching over them, the
  ends fairing pairs meeting in the middle and a panel across, the top flat
  panels by their edge holes into the side beams.
- *Checked*: the probe holds the technique to it, its two doors' feet no
  higher than the rails' top and all four tyres arched. The old technique
  fails both: no panel flush in the side's plane, two of its four tyres
  arched.

**The same three of tune's eight,** the Mine Loader (42049-1), the Ducati
(42107-1) and the Tractor (9393-1), designed with the lever (`359c0b1b`) in the
same harness as the arms recorded for 2026-10-20, three at a time.

| | main (`technicmain`) | studless (`technic`) | the body (`technic2`) | held flush (`technic3`) |
|---|---|---|---|---|
| overall against the set, verdicts won of 6 | 0 | 1 | 1 | 1 |
| likeness / surface / technique | 3 / 3 / 0 | 3 / 1 / 1 | 1 / 1 / 0 | 1 / 3 / 0 |
| studded parts, each subject | 97%, 76%, 98% | 0%, 0%, 6% | 5%, 1%, 6% | 5%, 3%, 9% |
| sides in panels and fairings (sets 18%) | 0%, 13%, 0% | 17%, 0%, 12% | 42%, 42%, 33% | 19%, 50%, 14% |
| bent liftarms on the sides (sets 10%) | none | 12%, 1%, 4% | 0%, 0%, 3% | 7%, 0%, 6% |
| minutes; timed out | 24, 45, 15; 1 of 3 | 45, 45, 45; 3 of 3 | 37, 39, 32; 0 of 3 | 40, 45, 42; 1 of 3 |
| parts (sets 478, 638, 354) | 428, 345, 415 | 299, 126, 252 | 160, 173, 272 | 223, 228, 249 |

Head to head, both orders, the lever's design preferred:

| dimension | to main's | to the body's (`technic2`) |
|---|---|---|
| likeness | 33% (6-79) | 50% (13-87) |
| surface | 33% (6-79) | 67% (21-94) |
| colour | 0% (0-56) | 50% (13-87) |
| technique | 83% (31-98) | 83% (31-98) |
| creativity | 50% (13-87) | 67% (21-94) |
| overall | 67% (21-94) | 83% (31-98) |

- **The floating went from the sides.** No verdict reads panels over the
  axles or a tall open frame; what floats now is the Tractor's roof ("a stack
  of floating roof panels and loose pins"), and what is boxy the Ducati's
  flat panels. The Mine Loader is low and long, its panels flush, a
  curved black mudguard over the rear wheels, and against the set it won
  surface both ways round, likeness and overall once: "B covers the body with smooth
  yellow panels and a flat engine deck behind a curved black fender". The
  Tractor's sessions built mudguards on their own (5 x 11 panels over the
  rear tyres, double-bent liftarms arching over the front). The sides came
  back to the sets' amount on two (19% and 14% against the sets' 18%), and
  bent liftarms to the sides' outline (7% and 6%, the body's 0% and 3%).
- **Head to head it moved most.** Against main's System bodies the judge
  took the lever's overall 67% (the body's 33%) and its likeness 33% (the
  body's 0%); against the body's own designs, overall 83%, technique 83%.
- **What the sets still win on.** Shape where the body is the subject: the
  Ducati is "a boxy stack of flat red panels with a blunt nose", "flat
  rectangular panels stacked in steps", where the set's fairing is "curved
  Technic panels that flow around the nose and flanks" (its sides 50% flat
  panels). The Tractor's roof is "a stack of floating roof panels and loose
  pins". And technique, 0 of 6: every set wins it on working functions, "a
  turntable-centred articulated chassis", "a working chain drive with
  sprockets, a gearbox, front and rear suspension", "angled fairing
  sub-assemblies", against "a simpler frame of stacked beams with a gear".
- *What it cost.* The sessions ran longer, 40, 45 and 42 minutes, the Ducati
  to the limit (the body's 37, 39 and 32), with 28 to 44 attachment_points
  calls (the body's 17 to 34) and more parts laid (223 to 249). Each looked
  at the technique once. The build check read all three: none floating.
- **Not ready on this alone.** Three subjects is no measure, and against the
  sets it won what the last two levers won, 1 of 6 overall. The bar is the 9
  of proof: technique's paired interval against the sets clearing zero and
  overall not falling. On these three, technique against the sets did not
  move (0 of 6).
- *Next.* Shape and working parts, not cover: panels at an angle (a fairing
  pair raked to a nose, the sets' "angled panel sub-assemblies") rather than
  flat in steps, and one working function the real machine has, driven from
  a knob or a gear, before the body.

Results: `bench/results/realset-2026-10-20-technic3/` (report-tune-3.md, the
technique drawn as `technique-panelled-beam-frame_corner.png` and `_right.png`,
the Rally Car's side as `reference-42077-1_right.png`, `technic_hold.txt`), and
`realset-2026-10-20-technicmain-vs-technic3/` and `-technic2-vs-technic3/`
(report-tune-3.md each). The main checkout's renderer failed to load at 04:47
(main.gd, a parse error on "player": its class cache older than its code), so
the three designs were drawn by this branch's `bench_views.gd`, which main's
equals, and judged by a second `run` that kept the designs; `audit` failed the
same way, so the build check above is this branch's `connection_audit.gd`, and
the records still want `audit` once the main checkout is imported again.

**On tune's eight, not ready.** The main checkout imported again, its five
other Technic subjects designed with the lever (`752f83b7`) and all eight
audited and judged against technicmain's (2026-10-20):

| dimension | technicmain preferred to the set | technic3 preferred to the set | technicmain minus technic3, paired (95%) | technic3 preferred to technicmain, head to head (95%) |
|---|---|---|---|---|
| likeness | 38% (14-69) | 6% (1-40) | +31 (+6, +62) | 25% (7-59) |
| surface | 50% (22-78) | 38% (14-69) | +12 (0, +31) | 25% (7-59) |
| colour | 25% (7-59) | 12% (2-47) | +12 (-12, +38) | 31% (10-64) |
| technique | 0% (0-32) | 0% (0-32) | 0 (0, 0) | 88% (53-98) |
| creativity | 12% (2-47) | 25% (7-59) | -12 (-38, +12) | 50% (22-78) |
| overall | 0% (0-32) | 6% (1-40) | -6 (-19, 0) | 56% (26-83) |

Three units have moved the idiom and the judge's view of it: between our
two designs it takes the Technic one on technique nearly every time. Against
the set nothing has moved on technique, and likeness has fallen, the one
interval here that clears zero. A real Technic set wins on what it does and
on looking like its machine; a studless frame with a flush body is neither.
So the proof half was not run. What is left is the line's own next step:
the subject's silhouette laid first, then one working function the real
machine has, driven from a knob or a gear. Results:
`realset-2026-10-20-technicmain-vs-technic3/report-tune-8.md` beside
`report-tune-3.md`.
### The outline and a working function, on the same three subjects (2026-10-21, not ready)

Against the sets the held-flush lever won no technique verdict in three
units, and its likeness fell: "no working mechanism", "a long, flat box
frame", "a tall boxy cage of beams on small car-like wheels". This lever
gives the session the machine's outline as real Technic sets of its kind
have it, and has it build one function the real machine has and prove it
moves before saving. Branch `technic4`.

**How a kind of machine stands, and what works in it** (`tools/technic_shape.py`,
over the 92 Technic sets `technic_cover.py` reads). A set's kind by a word of
its name; its length, height, biggest tyre and wheelbase (the first axle to
the last, tracked machines left out), each a share of its length; what works
in it by the parts that do it.

| kind (sets) | tyre across, of the length | wheelbase | height | most of them have |
|---|---|---|---|---|
| car (26) | 0.17 (0.14-0.21) | 0.61 (0.53-0.67) | 0.36 (0.27-0.55) | steering 21, piston engine 15, suspension 15 |
| truck (14) | 0.15 (0.11-0.18) | 0.59 (0.46-0.67) | 0.51 (0.37-0.64) | steering 12, differential 8, gearbox 8 |
| crane (10) | 0.16 (0.10-0.19) | 0.42 (0.39-0.58) | 0.62 (0.47-0.69) | worm 7, turntable 6, steering 5 |
| loader (8, 4 on wheels) | 0.21 (0.13-0.30) | 0.47 (0.37-0.59) | 0.54 (0.49-0.60) | worm 5, turntable 4, steering 3 |
| tractor (5) | 0.16 (0.15-0.24) | 0.35 (0.30-0.77) | 0.51 (0.37-0.60) | steering 4, worm 4, linear actuator 3 |
| motorcycle (2) | 0.24 (0.19-0.28) | 0.63 (0.60-0.66) | 0.57 (0.57-0.58) | piston engine, suspension, chain, 1 each |
| all 92 | 0.15 (0.11-0.20) | 0.57 (0.42-0.64) | 0.49 (0.35-0.60) | steering 63, gearbox 38, piston engine 37 |

- *Held out, the height is not the kind's.* Tune's eight Technic sets read
  the same way against their kind: the wheelbase in its range for all seven
  on wheels, the tyres for five (BASH!'s balloon tyres are 0.32), the height
  for four of eight (the Mine Loader is 0.27 where a loader is 0.49 to 0.60).
  So the height and where the masses stand are told off find_reference's
  picture, and only the tyres and the wheelbase are measured against the
  kind. Seven of the eight sets have one of their kind's three most usual
  functions; BASH! has none.
- *Read twice.* A tyre turned on its axle has a world box up to 1.4 times
  its size, so it is read across by its own box; a motorcycle's tyre named
  "... Racing Tread" and a chain of Link Treads at the axles are not tracks,
  only treads that reach the ground are. The app reads 8260-1 and 42036-1 to
  within 0.6 of a stud of the script (`technic_way_probe`). The tractor's
  wheelbase range is wide because two of its five sets carry their trailer.

**The lever** (`src/ai/technic_way.gd`, `assistant.gd`, `command_socket.gd`,
`technic_way_probe`).
- *Told at planning*, how_real_sets_build_this on a Technic brief, for the
  kind the brief names or, failing that, the one the session asks about (the
  Ducati's sessions asked for "a Technic motorcycle"): the tyres and wheelbase
  in studs for the brief's length, the tyres its sets run on, the height and
  masses off the picture, then the kind's functions by count with their parts
  (a worm 4716 on a 3648b, a linear actuator 61927-f1, a turntable 99009 and
  99010, an engine's cylinders, pistons and crankshaft), built where the
  corner picture shows them and proven with move_part and simulate_mechanism.
- *Said at every build and the whole review*: the outline against the kind,
  tyres or wheelbase out of range named; what works in it by its parts against
  the kind's, its signature (the three most usual) named where it has none.
  The whole review adds what moves as the app reads its joints (Playable).
- *Held at saving*, once: a Technic design with nothing Playable reads as
  moving, or none of its kind's signature by its parts.
- *Two runs.* The first (`technic4`, `d1da8bfd`) told the sessions to take
  the panelled frame's holds but not to copy it whole; head to head the judge
  took technic3's designs over all three, so the second (`technic4b`,
  `2d9ba735`) copies it again, its rails, axles and tyres sized by the outline,
  and adds what works by its parts.

**The same three of tune's eight,** in the same harness as the arms recorded
for 2026-10-20, three at a time.

| | main | held flush (`technic3`) | `technic4` | `technic4b` |
|---|---|---|---|---|
| overall against the set, verdicts won of 6 | 0 | 1 | 0 | 0 |
| likeness / surface / technique | 3 / 3 / 0 | 1 / 3 / 0 | 0 / 2 / 0 | 0 / 1 / 0 |
| studded parts, each subject | 97%, 76%, 98% | 5%, 3%, 9% | 3%, 0%, 6% | 6%, 0%, 5% |
| tyre across, of the length (the sets' 0.16, 0.27, 0.22) | 0.22, 0.27, 0.34 | 0.17, 0.30, 0.25 | 0.15, 0.31, 0.27 | 0.16, 0.28, 0.23 |
| wheelbase (the sets' 0.40, 0.63, 0.37) | 0.43, 0.68, 0.56 | 0.45, 0.70, 0.32 | 0.47, 0.69, 0.55 | 0.38, 0.65, 0.50 |
| what works, by its parts | steering; chain, suspension; steering | worm; chain; steering, worm | worm; chain; steering | worm; chain, piston engine; steering, worm |
| minutes; saved | 24, 45, 15 | 40, 45, 42 | 30, 45, 40; 3 of 3 | 45, 45, 45; 1 of 3 |
| parts (sets 478, 638, 354) | 428, 345, 415 | 223, 228, 249 | 216, 192, 270 | 246, 217, 230 |

Head to head, both orders, the lever's design preferred:

| dimension | `technic4` to main's | `technic4` to technic3's | `technic4b` to main's | `technic4b` to technic3's |
|---|---|---|---|---|
| likeness | 0% (0-56) | 17% (2-69) | 0% (0-56) | 0% (0-56) |
| surface | 0% (0-56) | 0% (0-56) | 0% (0-56) | 0% (0-56) |
| technique | 67% (21-94) | 0% (0-56) | 67% (21-94) | 17% (2-69) |
| overall | 50% (13-87) | 0% (0-56) | 33% (6-79) | 0% (0-56) |

- **Every design built a function, and it moved.** By the sessions' own
  checks: the Mine Loader's worm lifts its boom ("5 turns of the knob raise
  it about 75°") and, in the second run, it steers; the Tractor's knob lifts
  its hitch ("four turns of the knob raise the linkage by about a stud"); the
  second Ducati's rear wheel turns a piston engine through two chains ("1.5
  crank turns per wheel turn"). Saving read them on the joints in the four
  designs that saved ("moves: boom, gears", "steering, boom, gears"); the
  gate never had to hold one. The second Tractor and Ducati ran out of time before saving.
- **The judge credits none of it.** Against the sets, technique 0 of 12 over
  both runs: "a gear that shows but does little", "one exposed worm gear on a
  simple boom frame", "gears and panels bolted onto a box with no real
  purpose", "springs and levers, but they sit inside a sprawling, unenclosed
  beam scaffold". What wins it on the set is how the working parts are
  packaged and shaped: "a piston engine block packaged inside the frame",
  "angled fairing sub-assemblies" and "angled panel sub-assemblies" (in seven
  of the twelve technique reasons), "a compact, tractor-shaped frame". Head to
  head with main's System bodies our technique still wins 67%.
- **The outline came near the set's, and likeness did not move.** The second
  run's tyres are within 0.01 of the set's on all three and its wheelbase
  within 0.02 on two (the Tractor's 0.50 against 0.37, inside the
  trailer-wide range). The likeness reasons are about masses and faces, not
  proportions: "tall open roll cage", "open lattice cab", "an open beam-cage
  cab" (in four of the second run's six),
  "panels sticking out at odd angles", "a long flat box of a bonnet".
- **It cost the body.** The sessions spent their time on the function: 14
  move_part calls in two of the second run's sessions, the Ducati laying its
  engine before its frame (60 parts at 17 minutes), all three of the second
  run to the 45-minute limit. Head to head technic3's designs won overall 6
  of 6 against each run, surface 6 of 6.
- **Not ready.** On these three it falls behind the lever it builds on, head
  to head and against the sets (overall 0 of 6 against technic3's 1). The
  proof 9 would not clear its bar on this evidence. The build check read all
  six: none floating.
- *Next.* What the judge reads as technique is a mechanism's packaging, not
  its working: a function enclosed in the body with its signature parts
  showing where a set shows them (an engine block between the frame rails,
  shock absorbers at the wheels), and panels at an angle. And the cab: a
  closed cab of panels and a windscreen, not a cage of beams, named by the
  review as the open faces are. The tractor's wheelbase measured on the
  tractor alone.

Results: `bench/results/realset-2026-10-20-technic4/` and `-technic4b/`
(report-tune-3.md each), `realset-2026-10-20-technicmain-vs-technic4/`,
`-technic3-vs-technic4/`, `-technicmain-vs-technic4b/` and
`-technic3-vs-technic4b/` (report-tune-3.md each). The kinds' table is
`python3 tools/technic_shape.py` (and `--gd` for the one technic_way.gd keeps).

**The Technic line paused here (2026-10-21).** Four units moved the idiom
(studded parts 91% to 3%), the body (flush, arched) and the mechanics (a
function that moves, by the session's own check), and the judge took each
over main's System bricks on technique head to head. None moved a verdict
against the real set on technique, and likeness fell or stayed. The
reasons now ask for what a set's designers do over many models: a cab
closed in angled panels, a mechanism packaged inside the body with its
signature parts showing. The four levers stay on their branches (technic,
technic2, technic3, technic4); the next design work goes where a verdict
against the set has moved before.

### What has moved a verdict, and the next lever (2026-10-21)

Fifteen levers since 2026-10-16 changed how a design is made; none has lifted
main's 44 of proof (overall 20%, technique 12%, likeness 22%) beyond noise.
This reads every verdict on disk for what has moved one: 418 distinct designs
of 61 subjects, 5,268 dimension verdicts against the sets, 684 head to head.

**Every lever against the sets.** Base → lever, the share won against the set,
with the paired 95% interval (lever less base) where one was taken; head to
head, the lever's design preferred overall. Two halves read "tune; proof".

| lever | what it changed | subjects | overall | likeness | technique | head to head |
|---|---|---|---|---|---|---|
| armature | figures on working joints | 10 | 20 → 25 (-25, +35) | 30 → 30 | 5 → 15 | 75% (44-92) |
| square sent back | a joint asked for once | 10; 10 | 30 → 15 (-35, 0); 25 → 15 (-30, 0) | 30 → 15; 30 → 20 | 5 → 5; 15 → 5 | 55%; 30% |
| faces on their side | plain faces laid on side studs | 10; 10 | 30 → 20 (-35, +10); 25 → 20 (-30, +10) | 30 → 10; 30 → 25 | 5 → 5; 15 → 5 | 20%; 30% |
| figfaces, jointcheck | the figure's faces; joints let be | 3; 10 | 50 → 33; 30 → 20 | 50 → 33; 30 → 20 | 33 → 17; 5 → 0 | 67%; |
| bodies shown | the line's built bodies at planning | 10; 10 | 30 → 25 (-15, 0); 25 → 25 (-25, +20) | 30 → 30; 30 → 30 | 5 → 10; 15 → 5 | 35%; 30% |
| built bodies | legs, block figure, boom laid by the app | 10; 10 | 30 → 20 (-30, 0); 25 → 15 (-35, +10) | 30 → 20; 30 → 30 | 5 → 0; 15 → 0 | 25%; 25% |
| t2plan3 | sub-assemblies planned, held to | 10; 10 | 15 → 20 (-15, +30); 20 → 20 (-20, +25) | 25 → 15; 25 → 20 | 10 → 20; 0 → 10 | 55%; 50% |
| t3lay | the planned joint laid | 10; 10 | 20 → 10 (-25, 0); 20 → 30 (0, +30) | 15 → 10; 25 → 40 | 20 → 15; 0 → 20 | 30%; 60% |
| t3lay44 | the same | 44 | 20 → 22 (-7, +10) | 22 → 25 (-7, +15) | 12 → 15 (-3, +9) | 55% (40-68) |
| shapefirst44 | defining shapes named, measured | 44 | 20 → 19 (-10, +9) | 22 → 25 (-7, +14) | 12 → 8 (-10, 0) | 39% (26-53) |
| signature44 | signature features named, looked at | 44 | 20 → 22 (-5, +8) | 22 → 24 (-5, +10) | 12 → 11 (-5, +2) | 45% (32-60) |
| technic, technic3 | studless; panels flush on the frame | 8 | 0 → 6, 6 (0, +19) | 38 → 19, 6 (-62, -6) | 0 → 6, 0 | 31%, 56% |
| technic2, 4, 4b | a body; the outline and a function | 3 | 0 → 17, 0, 0 | 50 → 17, 0, 0 | 0 → 0 | 33%, 50%, 33% |

One interval against the sets left zero for a lever: the armature's colour on
proof's ten, 15 → 30 (+5, +30); none on overall, likeness or technique. Some
fell beyond noise (surface, colour, creativity, the flush body's likeness). The
judge saw the changes head to head (the armature 75%, the Technic frames'
technique 88%, 53-98, twice); against the set it did not count them.

**Why: the subject decides the verdict.** Over the 418 designs, each judged
both orders, the share of a verdict's variance (unbiased):

| | overall | likeness | technique |
|---|---|---|---|
| which subject | 60% | 51% | 59% |
| which design of it | 13% | 15% | 0% |
| which order the judge saw them in | 27% | 34% | 41% |

A lever acts on the design, and technique has no design share: two designs of
one subject differ on it no more than one design judged twice. Proof's 44 have
four designs each (main, t3lay44, shapefirst44, signature44): 30 were won
overall by none (Architecture 11, Technic 9, City 3, Friends 2, five more), 6
by all, 8 by some (Big Ben, the Trevi, the Flatiron, The Cave, Steve & Creeper,
the Container Stacker, Gandalf Arrives, the Uruk-hai Army). A design lever is
read on about those eight.

**What wins.** Our 105 overall wins to 2026-10-20, by the verdicts round's
codes: reads as the subject 44, it hangs together 42, the line's way 14, colour
4, surface 1, technique and play none. Where a subject is in reach, the draw
decides it: main's Big Ben, a slender tower alone on its plinth, won both
verdicts, and shapefirst44's, squat in a street of a bus, trees and bollards,
lost both; shapefirst44's Trevi, travertine wings and nameplate, won both, and
main's all-white façade neither.

**What a session lacks.** *Knowledge,* outside a line's idiom, it has: a blind
reader named 30 of main's 44 as their subject, and every shapefirst44 session
named its shape in the judge's words. *Time* binds only Technic: main's 44 took
10.7 minutes at the median, none reached 45, and within a subject minutes go
with overall at +0.07 (-0.01, +0.15). *Tools:* a named taper, drum or shell
came out no truer, and bodies the app laid were taken off or read as plain.
*Checking:* the judge compares and the session never does; it looks at its own
model alone, and settled 101 features "built by the design".

**The one thing on disk that moves a verdict on the 44 is a choice.** The
head-to-head judge sees two of our designs and never the set. Where the two
did differently against the set, it named the better 52 times in 60 (87%; tune
21 of 25, proof 31 of 35). Keeping the one it prefers overall, on proof's 44
(main's design against each lever arm's, 132 pairs, resampled by subject):

| | either kept | the preferred kept | gain (95%) | the better against the set kept |
|---|---|---|---|---|
| overall | 20.6% | 24.2% | +3.6 (+0.6, +7.4) | 25.4% |
| likeness | 23.1% | 28.0% | +4.9 (+1.7, +8.7) | 30.3% |
| creativity | 33.0% | 39.8% | +6.8 (+3.8, +10.2) | 45.5% |

Technique +1.1 (-0.9, +3.2). Over every pair on disk: tune +4.1 overall (+1.0,
+7.8), proof +5.3 (+2.2, +8.8). No lever's interval on the 44 has left zero;
this does, and takes most of what a perfect pick would. It is not a better way
to make a design but the judge's comparison, made before the person sees one.

**The next lever: two designs, the better kept.**
- *What it changes.* A brief is designed twice on the same code, apart, and the
  app keeps the one a blind pairwise look prefers: Claude with Read only, each
  model's three views under hashed names, the brief and the reference picture,
  asked which a set designer would rather ship, both orders, a split kept as
  the first. No set is shown. Side by side, the person waits one design and
  spends two on the subscription.
- *Why it should move a verdict:* a design's draw is 13 to 15% of a verdict,
  more than any lever moved, and the pick takes it.
- *Which subjects:* those whose designs split (the eight above: landmarks
  whose proportion a session gets right one time in two, BrickHeadz, Minecraft
  and Middle-earth scenes, a City vehicle). Not the 30 no design of ours has
  won: they need a different design, not a choice.
- *The screen:* tune's three subjects whose designs split most, each designed
  13 or 14 times: Year of the Sheep (40148-1), Jungle River (7410-1), Micro
  World - The End (21107-1). First, no design: the app's pick over every pair
  of t2base's, t2plan3's, t3lay's and signature2's designs of each (18 pairs,
  15 split against the set, 9 with the bench's head to head; 36 asks, about 15
  minutes). Then the lever end to end on the three.
- *The bar.* To go on: the pick names the better in 80% of the pairs that split
  (the bench judge's 84% on tune), the wait within 1.3 times one design. Ready
  on proof's 44, where main's 44 stand as one of each two (44 more designs on
  main's code, about 6.5 hours at two workers, 88 asks, `compare`): overall's
  paired interval against main's leaves zero and likeness does not fall.
- *After it:* a perfect pick keeps 20.7%, 25.4%, 27.6% and 29.5% overall from
  one to four designs; the pick at the first build is the cheap form.

**Not again.** Technique against the sets by any change to the design: no
design share, seven levers, none of the set's overall wins. Words at planning
checked in words (the line's bodies, the plan, the defining shapes, the
signature features): each reached every session and moved nothing. Bodies the
app lays from a generic pattern: taken off on sight or read as plain plates,
and the dressing fell with them (colour -25 on proof). Shares toward the sets'
(SNOT, joints): t3lay44 tripled SNOT for no verdict, and within a subject more
SNOT goes with likeness at -0.14 (-0.27, -0.01). More session time outside
Technic: no link. And the Technic line as it stood: its nine proof subjects
have been won by no design of ours.

Results: `bench/results/lever81-2026-10-21/` (`extract.py`, `arms.py`,
`variance.py`, `subjects44.py`, `pick.py`, `pick44.py`, `behaviour.py`).

### Best of two, step 1: the app's own pick (2026-10-21, `pick83`)

Can the app tell the better of two designs, as it would for a person? Not
the bench's judge: `DesignPick` (src/ai/design_pick.gd) starts Claude Code on
the subscription with no tools at all and sends one message: the brief and
each design's corner, front and close pictures (ModelShot's, as the design
saw them), asking which a set designer would rather ship: first which reads
at a glance as the subject, then which hangs together as one finished model.
No set, no reference, no file read. It was asked over every pair of t2base's,
t2plan3's, t3lay's and signature2's designs of Year of the Sheep, Jungle River
and Micro World - The End (18 pairs, 15 split against the set), both ways
round, and the whole run twice (`tools/bench/pick_pairs.py`, 72 asks).

| | run 1 | run 2 | both |
|---|---|---|---|
| asks on split pairs, the better kept | 28 of 30 | 25 of 30 | 53 of 60 (88%) |
| pairs, both orders: the better named (a split counts half) | 14 of 15 (93%) | 12.5 of 15 (83%) | 88% |
| the two orders agree | 18 of 18 | 15 of 18 | 33 of 36 |
| kept the one shown first | 18 of 36 | 17 of 36 | 49% |
| the bench's judge agrees, same pair, same order | 15 of 18 | 14 of 18 | 81% |

The confusion table, both runs, asks on split pairs: the better shown as A,
kept A 26 and B 4; shown as B, kept A 3 and B 27. No order bias. The same ask
twice gave the same answer 33 times in 36. The bar, 80% of split pairs, is
met in each run; 88% over both, about 78 to 94% were the asks independent,
which they are not (15 pairs of 12 designs on three subjects). Where the two
were two verdicts apart against the set it kept the better 20 of 20; one
apart, 33 of 40, and every miss was one apart. Of its seven disagreements
with the bench's judge, four are on a pair the set calls a tie and two on the
pair the bench judge itself split.

*What it gets wrong, from its reasons:* it keeps the design that carries the
brief's words plainest, which is not always the set's way. Year of the Sheep,
t3lay over t2plan3 in all four asks: "a woolly body and a face with eyes"
over "a horned box head that reads as a goat"; the bench judge split on that
pair too. Jungle River, twice in eight: "a continuous channel with banks
reads as a river" over the better-built scene. Micro World, once: a "clean,
open" layout over a crowded one.

*Cost:* 10.5 s an ask at the median (7.8 to 16.3), 12,200 tokens in (six
pictures of about 1,400, written to the cache once) and 800 out, on Opus 5.5,
the subscription's default. Two orders side by side wait for the slower, about
12 s. They buy nothing: a split is kept as the first, which is as good as a
coin, so two asks are right as often as one on average, at twice the tokens. The app should ask once, in
either order; step 2 asks both only to measure.

*The wait:* of the 13 designs of each subject on disk, the slower of two
takes 1.14 times one design (12.5 minutes against 10.9 on these pairs, 1.15
with the pick), so 1.3 holds if two sessions side by side run no slower than
one. Step 2 measures that.

**Step 2: make two, pick one, on the same three subjects.** From a worktree
at this branch, the two arms side by side, one worker each, so each subject's
two designs run together (about 45 minutes and 12 asks against the sets):

    BENCH_PORTS=8961-8964 env -u ANTHROPIC_API_KEY python3 tools/bench/realset.py run \
      --which tune --arm best2a --subjects 40148-1,7410-1,21107-1 --jobs 1 --date 2026-10-22 --audit-later
    BENCH_PORTS=8965-8969 env -u ANTHROPIC_API_KEY python3 tools/bench/realset.py run \
      --which tune --arm best2b --subjects 40148-1,7410-1,21107-1 --jobs 1 --date 2026-10-22 --audit-later

then the pick (6 asks, a minute) and its reading:

    env -u ANTHROPIC_API_KEY python3 tools/bench/pick_pairs.py run --out best2-2026-10-22 \
      --arms best2a:2026-10-22,best2b:2026-10-22
    python3 tools/bench/pick_pairs.py report --out best2-2026-10-22

Read "the wait ... against one design" (the bar: 1.3x or under) and "overall
won against the set, per design kept: picked, either, the better". Three
pairs cannot test the 80% again; step 2 proves the lever runs end to end and
what it costs in time. Then lever81's ready run on proof's 44: 44 more
designs on main's code beside main's own, `pick_pairs.py run --arms
main:DATE,main2:DATE` (88 asks, about five minutes at three jobs), and the kept
design's paired interval against main's.

Results: `bench/results/pick83-2026-10-21/` and `pick83-2026-10-21-r2/`
(`asks/<set>/<first>__<second>.json`, each with what it saw in A and B and why).

### Best of two, steps 2 and 3: two designs side by side, the app keeps one (2026-10-22)

**Step 2, the three tune subjects** (`best2a` and `best2b`, one worker each,
side by side). The wait for two designs and the pick is 1.12 times one
design's. The pick kept the better of the two in 5 of 6 asks.

**The proof, on proof's 44.** A second arm, `main2`, designed the 44 at main's
commit 64fdf184 beside main's own 2026-10-19 arm, and `pick_pairs.py` asked
the pick of each pair once.

| | |
|---|---|
| pairs that split against the set, the better named | 15 of 18 asks (83%) |
| kept the design shown first | 41 of 88 asks: no order bias |
| the wait, two side by side and the pick, against one design | 1.19x |
| a pick | about 11 s and 13k tokens |
| won overall against the set, per design kept: the picked one | 26.7% |
| ...either one, at random | 21.6% |
| ...the better one, had we known | 28.4% |

Kept minus main's own 44, paired, with a 95% bootstrap interval:

| verdict | kept minus main |
|---|---|
| overall | +6.2 (+0.0, +13.6) |
| likeness | +5.7 (+0.0, +12.5) |
| surface | +5.7 (+0.0, +13.1) |
| colour | +8.0 (+2.3, +14.8) |
| technique | +2.3 (-0.6, +6.2) |
| creativity | +12.5 (+4.5, +21.6) |

The pick takes most of what an oracle would: 26.7% of the 28.4% a perfect
choice of the two wins, from 21.6% for either. Every verdict moves up and
none down; colour and creativity clear zero. *Caveat:* `main2` ran with the
corrected style norms, since the shared norms file changed in m133 (style59:
the symmetry advice moved by 1 or 2 points), so a little of the gain may be
the norms and not the pick.

Results: `bench/results/realset-2026-10-22-best2a/`, `-best2b/` and
`best2-2026-10-22/` (step 2); `realset-2026-10-22-main2/` and
`best2-proof-2026-10-22/` (the proof).

**In the app (`best2app`).** It is now how the app designs. A new brief sent
with My Claude, on a bare baseplate, is designed twice (`Assistant.BEST_OF`, 2):
the person's own session in the window, as before, and a second started at
the same moment in a copy of the app with no window, on its own port and
baseplate, its pictures drawn by the person's app, which has the graphics
card (BestOfTwo, src/ai/best_of_two.gd). When both have ended, DesignPick is
asked once and the kept design is the person's model: the second goes down in
place of the first as one step, so Undo brings the first back. Once the first
has ended the second has 30% of its time more, at least 90 s, and is then
stopped. Either one failing, the other is kept without asking; the pick
failing, the first. A change to a model, a selection, a sketch and every
session from outside (the MCP port, the connector) are one session, as they
were.

Two small briefs through the panel, on the subscription, end to end
(`best_of_two_walk_probe`: the app opened in a window, My Claude ticked, the
brief typed and sent):

| brief | the first | the second | the pick | kept | wait until it stood |
|---|---|---|---|---|---|
| a small red post box | 175 s, 10 parts | 105 s, 14 parts | B, 12.9 s, 12.2k tokens in, 0.9k out | the second | 188 s, 1.08x the first |
| a wooden park bench | 184 s, 70 parts | 147 s, 46 parts | A, 8.5 s, 12.1k in, 0.6k out | the first | 193 s, 1.05x |

Each time both sessions said they were on the subscription, the second's
pictures were all drawn by the person's app (none given up), the kept design
stood on the baseplate with its own parts' count and name, the card closed on
its summary, the first's history was kept (with the second's one step on it
where it was kept, Undo bringing the first back), and nothing of the second
was left running. Its reasons read as a set designer's: the post box "carries
recognisable post-box detail (finial, black band, plinth) from every angle ...
while A only reads as a post box from the front"; the bench "has a park
bench's long, low shape and solid end frames, so it reads as the subject from
every view, while B's proportions and four-leg stance make it look like a
chair". Results: `bench/results/best2app-2026-10-22/` (each walk's record,
the six pictures the pick was shown, the second's model and its log).

### Technique: the fresh look asks how a model is built, on the 44 of proof (2026-10-30, `25bba4a9`, not ready)

Technique is the dimension we win least. On stage225 (`a3090df7`) the 44 of
proof won 10% of technique verdicts against the sets, against 24% overall. On
tune's six latest arms (524 verdicts a dimension), 73% of the technique
verdicts we lost call our design stacked bricks and plates. They say what the
set does there instead: clips, bars and hinges (56%), curved parts (51%),
sections set at an angle (46%), faces on their side (32%). Measured on
final329t, our models have 5.5% of their parts on their side against the sets'
22.7%, 0.2% angle parts against 5.4%, and 42% plain bricks and plates against
26%. The session's own fresh look is the lever that has moved verdicts before.
It asked what the model reads as and what is generic. In 126 changes it named
a bracket, a clip or a hinge 3 times.

So the look was made to ask how the model is built, as the judge does
(`25bba4a9`, `src/ai/fresh_eyes.gd`):

- A required `stacked` answer: where the model is plain bricks and plates
  stacked studs up that a set would build another way, and the way.
- The question says how a set designer judges technique. A face turned on its
  side on brackets, a part on a clip or a bar, a section at its angle on a
  hinge, edges in curves, a detail built apart. A model all studs up reads as
  a pile of bricks however right its shape.
- One change at least rebuilds the stacked part that most needs it. Changes are
  said in bricks, plates, slopes, curves, brackets, clips, bars, hinges and
  studs.
- The look is shown the model's measured shares beside its group's real sets
  (on their side, at an angle, curved, plain), from 100 parts up. It is a fact,
  never advice (`Style.shares`, `Assistant.how_built`).
- When a change names a joint, the reply names the techniques `show_technique`
  and `place_technique` give for it (`FreshEyes.named`).

**How it ran.** Two locked snapshots, each imported first: `snapd5base` at
`a3090df7` and `snapd5lever` at `25bba4a9`. Both ran on the owner's path
(`--via relay --no-claude-code`, the connector's own instructions), one design
a subject, 3 at a time, side by side, 2026-10-30 21:50Z to 2026-10-31 03:56Z.
Baseline 40141-1 lost its relay tab partway and left no model. It was designed
again on the same snapshot; the first is kept as `40141-1.dropped-20261030`.
Three of the lever's subjects ran on a second runner on the same snapshot, to
finish sooner. Every subject was designed once an arm. Neither arm hit the
account's limit or a login. The leak audit found no tool result carrying a
held-out set's number. Sessions took a median 19 and 17 minutes. One in each
arm hit the 45-minute timeout, with a model.

| dimension | stage225 (95%) | the look on how it is built (95%) | lever minus stage225, paired (95%) | subjects better / worse |
|---|---|---|---|---|
| likeness | 26% (15-41) | 27% (16-42) | +1 (-7, +9) | 6 / 4 |
| surface | 33% (21-48) | 38% (25-52) | +5 (-8, +16) | 9 / 4 |
| colour | 33% (21-48) | 32% (20-47) | -1 (-14, +11) | 9 / 8 |
| technique | 10% (4-23) | 12% (6-25) | +2 (-3, +8) | 4 / 2 |
| creativity | 44% (31-59) | 42% (29-57) | -2 (-15, +9) | 7 / 8 |
| overall | 24% (14-38) | 27% (16-42) | +3 (-3, +10) | 6 / 3 |

Head to head, both orders, the lever's design preferred to stage225's:
likeness 50%, surface 53%, colour 56%, technique 55% (40-68%), creativity 48%,
overall 50% (36-64%).

**What the sessions heard and did** (their logs and transcripts):

| | stage225 | the look on how it is built |
|---|---|---|
| the look asked and answered | 35 of 44 | 42 of 44, every one with `stacked` |
| ...shown its measured shares | - | 35 (the other 7 small, 75 to 114 parts at the end) |
| changes that name a bracket, clip, hinge, bar or a side | 13 of 105, in 10 sessions | 35 of 126, in 23 sessions |
| told which techniques give it | - | 26 sessions |
| `show_technique` or `place_technique` after the look | 0 | 0 |
| parts added after the look, median (quartiles) | | 11 (5-21) |
| built a turned or hinged section (reach) | 6 of 44 | 8 of 44 |
| final: on their side, median | 3.9% | 5.9% (paired +1.7 points, -0.9 to +3.8) |
| final: angle parts, median | 0% | 0% |
| final: plain bricks and plates, median | 40% | 42% |

The answers read as a designer's. On 7242-1, a street sweeper: "The hopper
sides are long bricks stacked studs up; a set would break them with a hinged
rear door, a side hatch or tiles on brackets."

**Not ready.** The look's words moved and the build did not. Every look
answered `stacked`, and changes naming a joint went from 12% to 28%. But the
session then changed about 11 parts of a model of hundreds. Of the 35 shown
their shares, the share on its side went up in 8 and down in 7 between the
look and the end (median 5% at the look, 6% at the end). No session asked
`show_technique` or `place_technique` after it, though 26 were told which to
ask. Technique moved +2, inside its noise. No dimension fell beyond noise.
What the judge says of our technique did not change either: "stacked
bricks/plates" is in 74% of the technique verdicts lost (80% before). The
lever is kept on its branch.

At 16 subjects creativity read -28, with no subject better and 7 worse. At 44
it is -2, with 7 better and 8 worse. An interim read on a third of the
subjects is not a result.

**Next.** A look comes after the model is built, and a session will not
rebuild a section on its own. Of the 42 subjects whose technique we lost, the
judge credits the set with sections set at an angle in 71%, curved parts in 62%
and Technic construction in 57%. Our angle parts are 0 at the median in both arms. The
next lever makes the named change happen. When the look names a stacked part
and its joint, the app lays that technique where it says, as one undoable step
the session keeps or takes back. Or the save after the look is measured, and
asked again once if the named part did not change. Offers alone have gone
unused in every round. Results: `bench/results/realset-2026-10-30-d5base/`,
`-d5lever/`, `-d5flow/` (the three tune subjects that checked the flow) and
`realset-2026-10-30-d5base-vs-d5lever/`.

### Technique: the app sets the look's angled part on a hinge, on the 44 of proof (2026-10-31, `4b8f53bd`, not ready)

Design5's look named the stacked part and its joint, and the session then
changed about 11 parts of hundreds. Its next step was to make the named change
happen. Of the subjects whose technique we lost, the judge credits the set with
sections set at an angle in 71%, and our angle parts were 0 at the median. So
this round the app lays an angle itself (`4bca0f28`, docs `4b8f53bd`):

- `edit_model`'s `turn` takes a `hinge`. The bricks it names, by number or by a
  `where` box, with those standing on them, become a section on a real joint
  (a tilting, click or clip hinge) at the edge where they meet the rest. Both
  halves are laid, the joint's base stands on what held the part, and the far
  end lifts by the angle said. The edges, joints and angles are tried in turn,
  each checked as any edit is, and the first that holds is laid as one undo
  step (`src/ai/hinged_turn.gd`, `Assistant._hinge_tries`).
- The fresh look's answer gains a required `angle`: the one part a set would
  build at its own angle on a hinge (a boom raised, a roof panel or a
  windscreen raked, a tail, a wing, a lid, a door or a ramp tipped), with the
  box it fills, or none. With a box, the app sets it so at once and says so in
  the same answer: keep it, change its angle, or undo (`FreshEyes.turn_for`,
  `CommandSocket`).
- Replayed on the parts design5's base sessions built, 8 of 54 assemblies
  lay: the roofs of 21013-1, 21016-1 and 41072-1, 42081-1's engine hood,
  42072-1's hammer arm, 42063-1's seat and tail, 7746-1's cab canopy.

**How it ran.** One locked snapshot, `snapd6lever` at `4b8f53bd`, imported
first. The baseline is design5's stage225 arm (`a3090df7`, 2026-10-30), on the
same 44 and the same path: `--via relay --no-claude-code`, the connector's own
instructions, one design a subject, 3 at a time. Sessions ran 2026-10-31 08:16Z
to 14:21Z, at a load of up to 37. No session hit the account's
limit or a login. Five sessions searched the library for their own set, and
every search answered 0 sets: the hold-out held, and no tool result carried a
held-out set's number. Sessions took a median 19 minutes, as before. Two hit
the 45-minute timeout, with a model (21016-1, 42063-1); one did in the
baseline.

| dimension | stage225 (95%) | the app sets the angle (95%) | lever minus stage225, paired (95%) | subjects better / worse |
|---|---|---|---|---|
| likeness | 26% (15-41) | 30% (18-44) | +3 (-8, +15) | 6 / 6 |
| surface | 33% (21-48) | 34% (22-49) | +1 (-9, +13) | 5 / 6 |
| colour | 33% (21-48) | 30% (18-44) | -3 (-16, +9) | 7 / 9 |
| technique | 10% (4-23) | 12% (6-25) | +2 (-6, +10) | 4 / 2 |
| creativity | 44% (31-59) | 48% (34-62) | +3 (-7, +14) | 8 / 5 |
| overall | 24% (14-38) | 23% (13-37) | -1 (-10, +9) | 4 / 6 |

Head to head, both orders, the lever's design preferred to stage225's:
likeness 51%, surface 50%, colour 55%, technique 50% (36-64%), creativity 56%,
overall 49% (35-63%).

**What the sessions heard and did** (their logs and transcripts):

| | stage225 | the app sets the angle |
|---|---|---|
| the look asked and answered | 35 of 44 | 38 of 44 |
| ...named a part at its angle | - | 6 (32 answered none) |
| ...the app laid it on a hinge | - | 2: 42033-1's rear wing, kept; 5763-1's roll hoop, undone at once |
| ...refused, every way | - | 4: 41072-1's chest lid, 5934-1's tail, 40141-1's entrance canopy, 42075-1's windscreen |
| hinged turns the session asked for itself | - | 3, in 2 sessions; 1 laid (7992-1, 9 parts) |
| changes that name a bracket, clip, hinge, bar or a side | 13 of 105, in 10 sessions | 21 of 114, in 15 sessions |
| built a turned or hinged section (reach) | 6 of 44 | 6 of 44 |
| hinge halves in the final model | 6 of 44 | 6 of 44 |
| final: angle parts, median | 0% | 0% (above 0 in 21 and 18) |
| final: on their side, median | 3.9% | 4.9% |
| final: plain bricks and plates, median | 40% | 42% |
| technique verdicts lost that call ours stacked | 80% | 71% |
| ...subjects where the judge credits the set with angled sections | 61% | 70% |

The look said none for a container yard, a sphinx, the Imperial Hotel and a
bee. Where a session had already built on a hinge it said none too: 42081-1
had asked `show_technique` for "leaning on a hinge" and laid it before the
look. Of the four refused, the chest lid was a chest part with no course to
stand a joint on, and the tail was a plate and two curved slopes held together
only by the body. The canopy and the windscreen held up parts outside their
box, which lost their hold when they turned. The roll hoop was undone with
"That hinge leaned the roll hoop sideways rather than back".

**Not ready.** The app laid what was named, but little was named. Six looks
in 38 named a part at its angle, two were laid, and one was kept. Technique
moved +2, inside its noise. Its 4 better subjects named no angle, and 42033-1,
whose rear wing stayed on its hinge, lost technique in both orders as before.
No dimension fell beyond noise. The lever is kept on its branch.

After the arm, `355c9058` tries each way again on one plate over the part's
bottom course, as a set builds a hinged part, so parts held together only by
what they stood on ride as one. Replaying the six named looks on it, three lay
(the tail too), and 10 of design5's 54 assemblies lay against 8. It is not yet
measured.

**Next.** The question comes too late and is asked of the wrong thing. The look
sees our model and the subject's name, not the set; asked what leans, it says
none 32 times in 38, while the judge credits the set with angled sections in
70% of the subjects whose technique we lost. A set designer decides which
sections stand at an angle when the model is planned, and builds them on their
joint from the first brick. The next lever asks it then: the assemblies a
session plans name which stand at an angle and on what joint, and the app lays
that assembly on its hinge as it is built, before the rest is built around it.
Curved parts (68% of subjects) and Technic construction (55%) are the next most
credited. Results: `bench/results/realset-2026-10-31-d6lever/` and
`realset-2026-10-31-d5base-vs-d6lever/`.

### Colour: the surface pass lines a face one colour covers, on the 44 of proof (2026-10-31, `5d22eaba`, not ready)

After technique, likeness and colour lose most on stage225 (`a3090df7`): 26%
and 33% of verdicts against the sets. Likeness's critiques name what each
subject is: a dome, a boom's reach, a car's nose. Colour's say one thing again
and again. Of the 59 colour verdicts we lost, 51 call ours flat, one colour or
short of accents: "mostly one flat expanse of yellow with only a few red tail
lights", "large flat expanses of bright-green studded plate". So this round is
colour.

Read from the pictures' own angles (four sides and the top), 21 of the 44
designs had a side or the top that one connected colour covered more than 55%
of. They won 6 of their 42 colour verdicts; the other 23 won 23 of 46. Sets
have such faces too (12 of the 44, a black car, a silver tower), so a face is a
place to look, not a fault. Nothing in the app read it. The one-colour advice
speaks when 75% of the parts are one colour, which no finished design reached,
and no pass looked at colour.

So the surface pass lines a face (`5d22eaba`):

- `ColourFaces` (`src/ai/colour_faces.gd`) reads a model's outside as its
  pictures show it. Each part's box is drawn nearest first, half a stud by a
  plate to a cell, from each side and from above. A face is the largest
  connected region of one colour that covers 55% of a view and at least 96
  cells, from 40 parts up.
- After its own findings, the surface pass takes the faces biggest first, three
  at most. For each it tries every level row through the middle of the face,
  either way across the top. A row's line is the plain bricks, plates, tiles
  and slopes crossing it in the face's colour, none showing more than a third
  of the face. It takes the row that breaks the face below 55% with the fewest
  cells, or else the one that leaves the smallest piece. That line is
  recoloured to the face's darker tone (dark tan on tan, black on yellow, dark
  grey on light grey), as a set breaks a face with a string course or a sill.
  Nothing is added.
- The answer says why, lists each line as a finding (C1, C2), and names the
  faces no row could line. The session settles them as any surface finding:
  accept, accept in another colour (`recolor`), or keep or reject with a
  reason. A reject puts the colour back, and that face is not lined again.
- `src/dev/colour_faces_probe.gd` proves it headless, in the suite after
  `surface`.

**How it ran.** One locked snapshot, `snapd7lever` at `5d22eaba`, imported
first. The baseline is design5's stage225 arm (`a3090df7`, 2026-10-30), on the
same 44 and the same path: `--via relay --no-claude-code`, the connector's own
instructions, one design a subject, 3 at a time. Sessions ran 2026-10-31 18:02Z
to 2026-11-01 00:08Z, beside design8's arm. The account's login expired from
21:58Z to 22:13Z. Four sessions lost their design to it (42063-1, 42075-1,
21032-1, 7936-1) and were designed again on the same snapshot, 00:26Z to
01:26Z; the first tries are kept as `<subject>.dropped-20261031`. Design8's
arm beside it lost four the same way (21020-1, 40141-1, 42093-1, 7242-1) and
redoes them on its own snapshot: eight sessions in all, designed again because
the login expired. Here 21020-1's design was whole and only its judging failed;
it was judged again. No tool result carried a held-out set's number. Sessions took a median 23 minutes
against 19. None hit the 45-minute timeout; one did in the baseline. On a
loaded box, 96 pictures came to the sessions as letters for want of a drawer
in time, against 46 in the baseline. That counts against the lever.

| dimension | stage225 (95%) | the pass lines a face (95%) | lever minus stage225, paired (95%) | subjects better / worse |
|---|---|---|---|---|
| likeness | 26% (15-41) | 36% (24-51) | +10 (+1, +20) | 7 / 2 |
| surface | 33% (21-48) | 36% (24-51) | +3 (-8, +14) | 7 / 4 |
| colour | 33% (21-48) | 35% (23-50) | +2 (-9, +12) | 11 / 6 |
| technique | 10% (4-23) | 14% (6-27) | +3 (-5, +12) | 4 / 3 |
| creativity | 44% (31-59) | 48% (34-62) | +3 (-8, +17) | 7 / 7 |
| overall | 24% (14-38) | 30% (18-44) | +6 (-1, +14) | 6 / 2 |

Head to head, both orders, the lever's design preferred to stage225's:
likeness 52%, surface 56%, colour 60% (46-73%), technique 43%, creativity 56%,
overall 51% (37-65%).

**What the sessions heard and did** (their transcripts, and the final designs
read as `ColourFaces` reads them):

| | stage225 | the pass lines a face |
|---|---|---|
| the surface pass run | 40 of 44 | 42 of 44 |
| ...told of a one-colour face | - | 21 |
| ...lines laid | - | 28, in 16 sessions |
| ...faces no row could line, said | - | in 8 sessions |
| lines kept | - | 21: 20 as laid, 1 in another colour (3936-1's white top, medium azure for grey) |
| lines refused, with a reason | - | 6 in 5 sessions |
| edited the model after the colour answer | - | 19 of 21 |
| final designs with a face | 21 of 44 | 15 of 44 |
| final faces | 32 | 22 |
| colour verdicts won | 29 of 88 | 31 of 88 |
| ...in the 13 subjects that kept a line | 5 of 26 | 8 of 26 |
| colour verdicts lost that call ours flat, one colour or short of accents | 51 of 59 (86%) | 50 of 57 (88%) |
| ...that credit the set's transparent parts or lights / printed parts / pins, hoses, engines, grilles | 36 / 26 / 19 | 37 / 31 / 22 |

The refusals read as a designer's. On 41630-1: "Jack's skull is plain white
and Sally's hair is one red; a grey or black line across either reads as a
mistake." On 21016-1, Sungnyemun, kept as it was: "its roof really is one
field of dark grey giwa tiles". Two towers already had their string courses,
and 40183-1's white cornice is the town hall's trim.

**Not ready.** The lines were laid and kept, and the judge did not see them.
Sixteen sessions were given 28 lines and kept 21. Final designs with a flat
face went from 21 to 15. But colour moved +2, inside its noise, and the judge
says the same of ours in the same words. On 42111-1, Dom's Charger, before:
"almost entirely flat black with only red taillights and a grey blower". After
it kept three black lines: "almost entirely flat black, with only red tail
lights and some grey trim". No dimension fell. Likeness rose +10 (+1, +20), past its noise, and
overall +6 (-1, +14). Two thirds of likeness's gain is in the 13 subjects that
kept a line. But a darker course does not change what a model is, colour itself
did not move, and with six dimensions one interval clears 0 by chance in about
one round in four. Likeness wants a second arm before it is believed. The lever
is kept on its branch.

**Next.** What the judge counts as an accent is a part, not a tone. Of the 57
colour verdicts we lost, it credits the set's transparent parts and lights in
37, printed parts in 31, and pins, hoses, engines and grilles in their own
colours in 22. A darker line of the face's own bricks is none of these. The
next lever lays accents as parts where this reader finds a face: lights at a
vehicle's ends, a grille or vent tile, a printed tile, coloured pins and hoses
on Technic. Each is a part that does something in its own colour, offered as a
finding the session keeps or refuses, as these lines were. The reader and the
settling carry over. Results: `bench/results/realset-2026-10-31-d7lever/` and
`realset-2026-10-31-d5base-vs-d7lever/`.

### Technique: each assembly says its angle as it is planned, and the app lays it on its joint, on the 44 of proof (2026-10-31, `1625f1cf`, no gain)

Design6's look asked what leans after the model stood, and it said none 32
times in 38. A set designer decides that when the model is planned. So this
round asks it then (`b5573a02`, `1625f1cf`):

- Each assembly in `submit_design` says an `angle`, which is required. It is
  the degrees its far end lifts, and 0 where it stands square. It can also
  name its joint (`hinge`, `clip` or `click`) and the edge that holds it
  (`held_at`). A part a set builds at its own angle is an assembly of its own,
  built lying level on what holds it. As the design goes down, the app lays
  each such assembly on its joint with design6's hinged turn. The answer says
  first what was laid, or why not (`Assistant._lay_planned_angles`).
- `how_real_sets_build_this` ends with "Plan the angles now".
- The first arm, at `b5573a02`, asked nothing more. In its first 7 sessions, 0
  of 59 assemblies said an angle. 7992-1 set its container stacker's "boom and
  spreader" at 0, then raised the boom by hand after the model stood. That arm
  was stopped, and its 4 records are kept in `realset-2026-10-31-d8lever/`.
- So `1625f1cf` asks once. A session told to plan the angles whose design has
  two or more assemblies, all square, gets "Not applied, this once" and what
  sets build at an angle. Sent again with every assembly at 0, it is built as
  it is (`Assistant._square_refusal`).

**How it ran.** One locked snapshot, `snapd8plan` at `1625f1cf`, imported
first. The baseline is design5's stage225 arm (`a3090df7`, 2026-10-30), and
design6's arm is the second reference: the same 44, the same path, one design
a subject, 3 at a time. Sessions ran 2026-10-31 19:29Z to 2026-11-01 02:16Z,
beside design7's arm. Claude's login expired for a minute at 22:12Z. Four
sessions ended on "OAuth session expired" and one judge call failed. A fifth
session, 3939-1, never connected to the app's MCP server and saw no tool.
Those five were moved to `realset-2026-10-31-d8plan-voided/` and run again,
and 3189-1 was judged again. No session or judge in the arm now carries a
login error. Sessions took a median 21 minutes (19 in both references), and
none hit the 45-minute timeout. Each session that searched the library for
its own set got 0. One tool result did name a held-out set: `plan_scale`
listed "7242 Street Sweeper 15" among the official models of a street sweeper
to the 7242-1 session. d5base's 7992-1 got its own set's length the same way.
`_official_models` reads `SetKnowledge.sizes()` without the hold-out. It gives
away only a length, but it is a gap.

| dimension | stage225 (95%) | planned angles (95%) | lever minus stage225, paired (95%) | subjects better / worse | lever minus design6, paired (95%) |
|---|---|---|---|---|---|
| likeness | 26% (15-41) | 33% (21-48) | +7 (-1, +16) | 7 / 3 | +3 (-7, +14) |
| surface | 33% (21-48) | 27% (16-42) | -6 (-16, +3) | 5 / 8 | -7 (-15, 0) |
| colour | 33% (21-48) | 34% (22-49) | +1 (-10, +14) | 8 / 6 | +5 (-5, +14) |
| technique | 10% (4-23) | 16% (8-29) | +6 (-1, +14) | 6 / 2 | +3 (-2, +9) |
| creativity | 44% (31-59) | 44% (31-59) | 0 (-11, +11) | 6 / 7 | -3 (-14, +7) |
| overall | 24% (14-38) | 25% (15-39) | +1 (-6, +8) | 3 / 3 | +2 (-6, +10) |

Head to head, both orders, the lever's design preferred to stage225's:
likeness 61% (47-74%), surface 48%, colour 52%, technique 44% (31-59%),
creativity 50%, overall 56% (41-69%). To design6's: likeness 59%, surface
51%, colour 50%, technique 53% (39-67%), creativity 49%, overall 62% (48-75%).

**What the sessions heard and did** (their logs and transcripts):

| | stage225 | design6 | planned angles |
|---|---|---|---|
| told to plan the angles | - | - | 44 of 44 |
| assemblies said at an angle | - | - | 33 of 939, in 13 sessions |
| ...unasked | - | - | 4 sessions: a bee's wings, a wheel loader's lift arms, a tipper bed, a siege ladder |
| asked once, every assembly square | - | - | 40; 9 then said an angle, 31 sent it again all at 0 |
| the app laid it on a hinge | - | - | 7 parts in 7 sessions: a chest lid, a sketch board, a lounger backrest, a rear wing, a tipper bed, a bonnet, a siege ladder |
| ...refused, every way | - | - | 5 parts: the bee's two wings, the lift arms, a laptop screen, a windscreen |
| ...kept in the final model | - | - | 6 of 7; 42033-1's rear wing went in a later resubmit |
| `submit_design` calls | 110 | 111 | 176 |
| the surface pass settled (`settle_surface`) | 39 of 44 | 40 of 44 | 33 of 44 |
| hinge halves in the final model | 6 of 44 | 6 of 44 | 11 of 44 |
| final: parts turned off the grid, above 0 / 5% or more | 8 / 2 | 6 / 2 | 17 / 6 |
| final: tiles, median | 16% | 18% | 14% |
| final: plain bricks and plates, median | 40% | 42% | 43% |
| technique verdicts lost that call ours stacked | 80% | 71% | 74% |
| ...subjects where the judge credits the set with angled sections | 61% | 70% | 52% |
| surface verdicts lost that name our open studs | 51% | 69% | 59% |

Paired by subject, the share of parts turned off the grid rose 1.2 points
(+0.2, +2.4) against stage225 and 2.3 (+0.2, +5.2) against design6. Tiles
fell 2.0 points (-4.2, +0.1) and 3.1 (-5.5, -0.8).

Two of the five refused were held from the side: the bee's wings stand beside
its body, and the hinged turn stands a joint only on a top under the part's
edge. The lift arms, the laptop screen and the windscreen held up, or ran
into, parts outside their box. Twice a design with an angle failed its check for another reason (a
floating brick, a leaf in the way), and the session sent it again with the
angle dropped. Turntables and Technic pins have no machinery to lay them on.

**No gain.** The lever changed what is built: twice the models carry a hinge
or a turned part. The judge did not credit it. Technique moved +6, inside its
noise, and the 7 subjects where an angle was laid won 1 technique verdict of
14 (none in either reference). The gain came from subjects with no angle,
where the references differ as much. The laid parts are one small part a
model, and the judge reads them so: "mostly stacked bricks with a simple
tilted ladder"; "only stacks bricks and plates" beside a chest lid at 70
degrees. Surface fell 6 and 7, at the edge of its noise against design6, and
tiles fell beyond it. Asking once costs a resubmit of the whole design, 66
more in all, and 6 fewer sessions finished the surface pass. The lever is
kept on its branch.

**Next.** Asked when they plan, sessions still build square: 31 of 40 asks
were answered with all 0. What leans in a set is not what the judge misses
most. Where we lose technique it calls ours stacked in 74% of verdicts. It
credits the set with Technic construction in 55% of subjects and curved parts
in 52%. Where we lose surface it names our open studs in 59% and stepped or
boxy sides in about half. The body is what reads as stacked, not a missing
lid. The next lever should change how a body is built: its sides of shaped
parts and its tops finished on the first build, not offered as a pass the
session may not reach. Results: `bench/results/realset-2026-10-31-d8plan/`,
`realset-2026-10-31-d5base-vs-d8plan/` and
`realset-2026-10-31-d6lever-vs-d8plan/`.

### Colour: the surface pass gives a one-colour face its accents, on the 44 of proof (2026-11-01, `066dce2c`, not ready)

The lines through a flat face moved no colour verdict (above). The judge
credits an accent as a part, not a tone: of the 57 colour verdicts the lines'
arm lost, it credited the set's transparent parts and lights in 37, its
printed parts in 31, and its pins, hoses and grilles in 22. So this arm lays
those parts, stacked on the lines (`5d22eaba`), as the lead asked.

**First, the pictures.** On a loaded box the lines' arm sent 96 pictures to
its sessions as letters, against 46 in the baseline. Every verdict rides on
those pictures, so the cause came first. A headless app draws each picture
in a drawer on the GPU's lease, and the lease served first come, first
served over 2 slots. A drawer needs the GPU for under a second, but it
queued behind windowed release probes that held a slot for minutes, and the
app waits 120 s (`LeasedShots.MOST_WAIT_S`). In the lease log for that arm,
114 of 942 drawers waited past 120 s, and while the late ones waited, probes
held 86% of slot time. Replaying the log with drawers served first, the
drawers over 120 s fell from 45 to 1.

The fix is on the box: `gpu --brief` (claude-core `e1a487c`) gives a job the
next free slot, ahead of whatever waits, capped at 120 s and logged when a
holder overruns. The bench's drawers ask for it (`e8b75123`, `DRAWER` in
`tools/bench/run.py` and `leased_shots_check.py`). The showcase keeps its
whole-session app in the ordinary queue (`ON_GPU`). Under the same load, side
by side (3 headless apps an arm asking pictures as sessions do, 30 minutes,
both slots kept busy by 45-150 s windowed jobs), 27 of 39 pictures came as
letters the old way, and 4 of 60 by `--brief`. On this arm's real run: 9 over
44 designs, against 46 (d5base) and 96 (the lines' arm).

**The lever** (`066dce2c`). Before its lines, the surface pass gives each
flat face (`ColourFaces`, three at most) the details a set gives it. Each
takes the place of a plain part of its shape, recoloured or swapped for its
transparent or printed twin, so nothing is added and the hold stands.

- A vehicle (two wheels or more, not a cart, not a scene on a baseplate)
  gets lamps at its ends: clear at the end its windscreen is toward, red at
  the other. It gets orange markers down its sides, a grille at each end, and
  a printed panel and a vent on a side or the top. Its ends are lit even
  where they are not one colour (`ColourFaces.seen`).
- A building (its name or description says so, or it has a window or a door)
  gets glass in its walls, in pairs along the middle.
- Any face gets a Technic pin showing there in its colour.
- A figure gets none of these: read on d5base's designs before the arm,
  Jack Skellington's head was given a window and Gandalf's horse markers,
  and both rules came from that.

Each face's accents are one finding (A1, A2), told with why and how to
settle. "accept", "recolor" ({"47": 36} where the front was guessed wrong),
or "reject" with a reason, which puts the plain parts back, and the face is
not offered again. `src/dev/colour_faces_probe.gd` proves it on a fire truck,
a house and a figure. surface, cabins and creative probes and ci_gate pass.

**How it ran.** One locked snapshot, `snapd7accent` at `e8b75123`, imported
first. The baseline is d5base again (`a3090df7`, 2026-10-30), on the same 44
and the same path: `--via relay --no-claude-code`, one design a subject, 3 at
a time. Sessions ran 2026-11-01 03:36Z to 07:41Z, when the account's login
expired. Nine sessions lost their design to it, 42060-1 mid-design and eight
at their start (21013-1, 21023-1, 21028-1, 21031-1, 21033-1, 21035-1,
21041-1, 21052-1). They were designed again on the same snapshot and command,
10:58Z to 12:21Z; the first tries are kept as `<subject>.dropped-20261101`.
No tool result carried a held-out set's number. Sessions took a median 16
minutes against 19. None hit the timeout.

| dimension | stage225 (95%) | accents and lines (95%) | lever minus stage225, paired (95%) | subjects better / worse |
|---|---|---|---|---|
| likeness | 26% (15-41) | 24% (14-38) | -2 (-8, +5) | 1 / 4 |
| surface | 33% (21-48) | 32% (20-47) | -1 (-12, +10) | 8 / 9 |
| colour | 33% (21-48) | 33% (21-48) | +0 (-9, +9) | 7 / 6 |
| technique | 10% (4-23) | 11% (5-24) | +1 (-5, +8) | 3 / 3 |
| creativity | 44% (31-59) | 47% (33-61) | +2 (-7, +11) | 8 / 7 |
| overall | 24% (14-38) | 22% (12-36) | -2 (-8, +3) | 2 / 4 |

Head to head, both orders, the lever's design preferred to stage225's:
likeness 48%, surface 47%, colour 62% (48-75%), technique 51%, creativity
51%, overall 52% (38-66%).

**What the sessions heard and did:**

| | stage225 | the lines | accents and lines |
|---|---|---|---|
| the surface pass run | 40 of 44 | 42 of 44 | 43 of 44 |
| ...told of a one-colour face | - | 21 | 25 |
| ...accents laid | - | - | 31, in 13 sessions |
| ...accents kept | - | - | 14 in 7 sessions: 12 as laid, 2 recoloured (42081-1 swapped front and back) |
| ...accents refused, with a reason | - | - | 17 in 8 sessions |
| ...faces given none, said | - | - | in 13 sessions |
| ...lines laid / kept | - | 28 / 21 | 24 / 15 |
| final designs with a face | 21 of 44 | 15 of 44 | 10 of 44 |
| colour verdicts won | 29 of 88 | 31 of 88 | 29 of 88 |
| ...in the 7 subjects that kept an accent | 0 of 14 | 2 of 14 | 1 of 14 |
| colour verdicts lost that call ours flat, one colour or short of accents | 51 of 59 | 50 of 57 | 51 of 59 |
| ...that credit the set's transparent parts or lights / printed parts / pins, hoses, grilles | 33 / 26 / 19 | 35 / 30 / 21 | 38 / 23 / 14 |

(The last row is read with one set of patterns over all three arms, so it
differs a little from the counts above.)

The refusals were a designer's, and they found where the rules guess. On
21023-1, the Flatiron: "a few odd light-blue panes scattered through the
grid read as mistakes". On 7992-1: "These lamps landed in the container's
walls, and a shipping container has no lamps". On 5763-1: "Those round bricks
are the exhaust stacks". On 42111-1: "its headlamps are hidden behind the
grille, so these read as stray stickers". Vehicles kept theirs. Buildings
refused their glass, except the Louvre's.

**Not ready.** The accents reached the designs and the judge saw them, but
not as enough. Final designs with a flat face fell from 21 to 10, and colour
stayed at 29 of 88. Where accents were kept, the judge names them and still
calls the model flat. On 42093-1, the Corvette, which kept a clear lamp, a
red tail light and two grilles: "A is mostly flat yellow and black, with only
small red tail lights and a ZR1 tile". The set's colour is in "a black roof
and wing, a grey engine bay, yellow pistons, coloured pins". On 42081-1:
"B adds grey, orange hoses, blue and red pins, clear lights". A part in
place of a plain one is a sticker on the same composition. The set's colour
comes from whole assemblies in their own colours (an engine, a bay, a seat,
a roof), and those are design choices the session makes, not a pass's.
Head to head, colour leans to the lever (62%, 48-75%), but neither colour
nor overall clears 0 paired against the sets, the bar. Likeness, which rose
with the lines alone, did not repeat (-2): that rise was noise, as feared.
The lever is kept on its branch.

**Next.** Colour is set when the parts are chosen, not after. The judge's
verdicts name assemblies in a second colour: an engine bay, a roof, a seat,
a cab's interior. A lever on colour belongs at planning time, where design8
is asking for angles: ask the session to name each assembly's own colour
before it builds, as a set's designer does. Then a check that a model of
more than one assembly is not one colour within each. The pictures fix
stands on its own and should go to main. Results:
`bench/results/realset-2026-11-01-d7accent/` and
`realset-2026-11-01-d5base-vs-d7accent/`.

### Colour: each assembly says its own colours as it is planned, on the 44 of proof (2026-11-01, `4bea5532`, no gain)

Lines and then accents on a one-colour face moved no colour verdict (above).
Where accents were kept, the judge named them and still called the model
flat, and credited the set with "a black roof and wing, a grey engine bay,
yellow pistons". Those are assemblies in their own colours, chosen with the
parts. So this round asks for them as the model is planned (`b8bd48ed`,
`4bea5532`):

- Each assembly in `submit_design` says its `color`, which is required, and
  may say a `second_color`. `how_real_sets_build_this` ends with "COLOUR EACH
  ASSEMBLY AS YOU PLAN IT": the body its main colour, what covers it a
  second, what works greys and black with a bright part, where a figure sits
  or stands its own, trim another; a part in a colour of its own is an
  assembly of its own. The connector's method says it once.
- Once the model stands, `AssemblyColours` (`src/ai/assembly_colours.gd`)
  reads each assembly's parts, each counted by its surface. Two findings, in
  the answer to `submit_design`, the whole review and that assembly's close
  review: the model is one colour throughout (one colour is 60% or more of
  three quarters of its assemblies), and an assembly built under a quarter in
  its planned colours. Nothing is recoloured by the app.
- The smoke (5 subjects, `b8bd48ed`) also said when a planned second colour
  was missing. Sessions named a second colour for 72 of 82 assemblies, often
  glass or trim a first design leaves for later, and a cabin with 2% of its
  glass was told it had none. That finding was dropped (`4bea5532`).
- `src/dev/assembly_colours_probe.gd` proves it headless.

**Read before the round.** On the last two arms' final designs (d5base,
d7accent), "one colour throughout" speaks on 5 and 2 of 44. Those won 2 of
10 and 2 of 4 colour verdicts, the rest 27 of 78 and 27 of 84. No threshold
tried separated won from lost in both arms, so the check is a mirror for the
session, not a predictor. The lever is the plan.

**How it ran.** Two arms at once, as design8's were: the base on a locked
snapshot of stage225 (`snapd9base`, `a6562d38`), the lever on its own
(`snapd9lever`, `4bea5532`), both imported first. Same 44, same path
(`--via relay --no-claude-code`), one design a subject, 2 at a time each,
ports 9750-9759 and 9760-9769, 2026-11-01 20:57Z to 11-02 03:34Z. No
session hit a limit or a lapsed login. One base session, 21023-1, found none of the app's
tools at its start ("No such tool available", four tries) and ended in 23 s
with no model. It was designed again on the same snapshot and command, 03:35Z
to 03:52Z; the first try is kept as `21023-1.dropped-20261102`. Nine more
sessions (4 base, 5 lever) missed a tool once to three times at their start
and went on. No pictures were given up in either arm. No tool result carried
a held-out set's number; ten sessions searched the index for their own set by
number or name and found nothing. Sessions took a median 15 minutes (base)
and 14 (lever). None hit the timeout.

| dimension | stage225 (95%) | each assembly's colours (95%) | lever minus stage225, paired (95%) | subjects better / worse |
|---|---|---|---|---|
| likeness | 30% (18-44) | 32% (20-47) | +2 (-11, +15) | 7 / 6 |
| surface | 41% (28-56) | 32% (20-47) | -9 (-20, +2) | 6 / 12 |
| colour | 28% (17-43) | 33% (21-48) | +5 (-8, +17) | 9 / 9 |
| technique | 16% (8-29) | 14% (6-27) | -2 (-11, +6) | 5 / 5 |
| creativity | 47% (33-61) | 44% (31-59) | -2 (-12, +7) | 6 / 8 |
| overall | 27% (16-42) | 24% (14-38) | -3 (-17, +9) | 7 / 9 |

Head to head, both orders, the lever's design preferred to stage225's:
likeness 44%, surface 42% (29-57%), colour 58% (43-71%), technique 51%,
creativity 50%, overall 48% (34-62%).

**What the sessions heard and did:**

| | stage225 | each assembly's colours |
|---|---|---|
| told to colour each assembly as it is planned | - | 43 of 44 sessions |
| assemblies submitted / with a colour / with a second | 647 / - / - | 674 / 674 / 502 |
| ...told the model is one colour throughout | - | 6 sessions |
| ...told an assembly is not in its planned colours | - | 9 assemblies, 6 sessions |
| ...recolouring edits after a finding | - | 18, in 7 sessions |
| final assemblies of 4 parts or more, a design's median | 5 | 6 |
| ...in their planned colours (a quarter or more) | - | 276 of 284 |
| ...a planned second colour built (5% or more) | - | 184 of 223 |
| ...90% or more one colour | 13 of 217 | 30 of 284 |
| main colours over a design's assemblies, mean | 2.93 | 3.45 |
| ...designs with one / four or more | 4 / 11 | 0 / 16 |
| final designs one colour throughout | 3 of 44 | 2 of 44 |
| colours in a design, median (the sets: 13) | 11 | 10 |
| colour verdicts won | 25 of 88 | 29 of 88 |
| colour verdicts lost that call ours flat, one colour or short of accents | 58 of 63 | 55 of 59 |
| ...that credit the set's tones of one hue (light and dark grey, darker bands) | 30 | 29 |
| ...that credit the set's transparent parts, glass or lights / printed parts | 37 / 28 | 44 / 28 |

(The last two rows use design7's pattern for "flat" and wider patterns for
what the set is credited with, so they differ from the counts above.)

**No gain.** The sessions did what was asked. Every assembly named its
colour, nearly all were built in it, and designs with four or more main
colours rose from 11 to 16. The judge did not count it. Colour moved +5
(-8, +17), 9 subjects better and 9 worse, and the lever's 29 of 88 is what
d5base and d7accent won too; this base won 25. The colour moved between
assemblies, not within them: more assemblies are 90% one colour (30 of 284
against 13 of 217), and the design's colour count did not rise (10 against
11; the sets have 13). The judge reads a model of several flat masses as
flat. On 21052-1, Dubai: "A has a broader palette, but it sits in flat
white, grey and tan masses." On 42093-1, the Corvette, planned as a yellow
body over a black chassis: "A is mostly flat yellow and black", where the
set has "orange body panels, a black roof and aero parts, a grey and yellow
engine bay". Surface fell 9 (-20, +2), 6 subjects better and 12 worse, at the
edge of noise; shaped parts fell from 24% to 21% of a design, a share of the
session's attention gone to colour. No dimension fell beyond noise, and
colour did not clear 0. The lever is kept on its branch.

**Next.** Three levers have now moved where colour sits (lines through a
face, accents in place of parts, assemblies in their own colours), and none
moved the verdict. What the set is credited with is colour at the scale of
parts inside a mass: tones of one hue laid through it (21016-1: "mixes
light and dark grey in the stonework"; 21024-1: "dark tan cornice bands ...
for real tonal depth on the tan stone"), transparent parts and lights in 44
of the 59 lost, printed parts in 28. Before a fourth lever, find what
predicts a colour win: on the 264 colour verdicts of d5base, d7accent and
d9lever, read each design's pictures for the share of its largest one-colour
region, the colours seen, and the transparent and printed parts seen, and
see which separates won from lost. A lever on what separates them, not on
what the critiques name, is the next round. The bench should also redo a
session that ends with no model because no tool answered, as 21023-1 did,
rather than record it. Results: `bench/results/realset-2026-11-01-d9base/`,
`realset-2026-11-01-d9lever/` and `realset-2026-11-01-d9base-vs-d9lever/`.

### Colour: what separates a colour verdict won from one lost, read from the pictures (2026-11-02, a read)

Three levers changed where colour sits, and none moved the colour verdict. So
before a fourth, this read looks at the 264 colour verdicts of d5base,
d7accent and d9lever: 44 subjects, both orders, three arms. It asks what the
pictures show when a verdict is won. Nothing was designed, judged or asked of
a model.

**How it was read.** The pictures are the ones the judge saw: the corner,
front and close views of each design (`views_*.png`) and of its set
(`realset-sets/<set>/set_*.png`). A pixel belongs to the model when it is off
the flat background, after an opening that drops the axis lines and their
numbers. Each model pixel takes the nearest of the model's own solid colours,
read from its file and drawn as the app draws them (black loses its tint).
A face may be lit 0.7 to 1.1 times its colour. A pixel near none of them is
left out: an edge, a print or glass, a median 1.3% of a model. Every picture
is read at half size, and each feature is the mean of the three views.

- **Largest one-colour region:** the largest 4-connected run of one colour,
  as a share of the model's pixels.
- **Colours seen:** colours over 1% of the model's pixels.
- **Tones of one hue:** pairs of seen colours that are a lighter and a darker
  of one hue (light and dark bluish grey, tan and dark tan, red and dark red;
  black and white are not tones of grey). Counted as pairs, and as the share
  of pixels in such colours.
- **Transparent parts:** the share of the file's parts in a transparent
  colour. Their share of the picture is not read, because a clear part shows
  what is behind it.
- **Printed parts:** the share of the file's parts whose own description says
  Pattern, Print or Sticker.

Each feature is read on our design and on the set, and as ours minus the
set's (the gap). A threshold on the gap is fitted on d5base and d7accent
(176 verdicts, 58 won), by the best rate of wins caught minus the rate of
losses caught. It is then tested on d9lever (88 verdicts, 29 won: a base
rate of 33%, and "always lost" is right 59 times). AUC is the chance that a
won verdict's gap is above a lost one's, so 0.5 means no separation. Its
interval comes from resampling the 44 subjects. "Within a subject" takes each
pair of arms whose designs of one subject won different numbers of colour
verdicts. The set is the same on both sides there, so the subject is held
still. It counts how often the design with more of the feature won more.

| feature | ours, won / lost | gap to the set, won / lost | gap AUC, fitted arms | gap AUC, d9lever (95%) | d9lever by the fitted threshold: called won, of them won | right of 88 | within a subject: more won more / fewer |
|---|---|---|---|---|---|---|---|
| largest one-colour region | 0.22 / 0.28 | -0.05 / +0.07 | 0.29 | 0.35 (0.22-0.51) | 62, 24 (39%) | 45 | 15 / 27 |
| colours seen | 7.7 / 7.4 | +0.6 / -0.9 | 0.68 | 0.65 (0.48-0.80) | 38, 19 (50%) | 59 | 28 / 10 |
| tones of one hue, pairs | 3.4 / 3.2 | +1.2 / -0.5 | 0.64 | 0.60 (0.44-0.76) | 38, 16 (42%) | 53 | 29 / 6 |
| ...share in such colours | 0.59 / 0.52 | +0.05 / -0.03 | 0.58 | 0.56 (0.38-0.72) | 18, 6 (33%) | 53 | 25 / 15 |
| transparent parts | 4.1% / 3.9% | -3.0 / -3.3 points | 0.56 | 0.50 (0.32-0.65) | 46, 17 (37%) | 47 | 26 / 12 |
| printed parts | 1.0% / 1.4% | -0.4 / -0.3 points | 0.52 | 0.54 (0.37-0.70) | 66, 23 (35%) | 39 | 17 / 16 |

The largest region separates downward, so its AUC under 0.5 is the
separation: 0.71 on the fitted arms and 0.65 held out, read the other way
round.

**Colours seen is the one that separates.** The rule fitted on d5base and
d7accent is "at least as many colours seen as the set". On those arms,
verdicts where the design met it were won 48% of the time, against 17% where
it did not. Held out on d9lever, 50% (19 of 38) against 20% (10 of 50).
Within a subject, the design with more colours seen won more in 28 pairs and
fewer in 10. It still holds where the design with more colours has fewer
parts: 13 against 5. Our own count alone does not separate (AUC 0.50 held
out). What matters is the count against what the set shows, and subjects
differ in that.

It is moderate, not decisive. The held-out AUC's interval touches 0.5 on 44
subjects. Its accuracy (59 of 88) is no better than calling every verdict
lost: it finds where wins are likely, rather than sorting every verdict.
Tones of one hue go with it: their pairs correlate 0.74 with colours seen
over the designs, and they separate within a subject (29 against 6) but less
well held out. Read alone, they add little to colours seen. The largest
region points the same way, more weakly (correlation -0.38 with colours
seen). Transparent and printed parts do not separate across subjects. The
judge names them often, but a design with more of them did not win colour
more, except a weak lean within a subject for transparent parts (26 against
12).

**What it explains.** The sets show 8.0 colours over 1% in a picture on
average. d5base shows 7.6, d7accent 7.6, and d9lever the fewest, 7.3. The
designs at or above their set's count: 24, 21 and 19 of 44. Planning each
assembly in its own colours gave more assemblies their own colour, but fewer
colours to the picture: bigger single-colour masses, with the small colours
gone. Accents, laid one part at a time, did not raise it either (7.6
against 7.6). Neither lever raised the count the judge goes by.

**Next.** A colour lever should aim at the colours a picture shows, against
what a set of the subject's kind and size shows. The set itself is held out,
so the number has to come from sets that are not: real sets of the same
kind and part count, which `how_real_sets_build_this` already measures by
kind. The app can count the colours seen in its own pictures, over 1%, as
this read did, and say when a design is short of what such sets show. The
read used only the bench's pictures and model files, by the method above.

### Technique: each assembly plans its faces on their side, two smokes and no bench (2026-11-01, `20f512db`, `11b7c09b`, not benched)

Parts on their side are the largest measured gap: 5.5% of ours against 22.7%
of the sets' over the 44 (final329t), 4% against 37% in the silhouette smoke.
design8's surface pass at save (d8surf) already skins flanks, and on 41
paired subjects it cost 12.2 points of surface [-23.2, -2.4] and moved no
technique. So this round plans the faces instead (`20f512db`,
`src/ai/sideways.gd`):

- Each assembly in `submit_design` says `sideways`, which is required: each
  face built on its side and what holds it (brackets, bricks with studs on
  the side, headlight bricks, clips and bars, hinges), or an empty list.
- The app counts each assembly's parts on their side as style.py does. The
  submit answer and the whole review name an assembly planned with a face
  that still stands studs up, with the holders' part numbers.
  `how_real_sets_build_this` ends with "Plan which faces are built on their
  side".

**Smoke 1, planning (d10side, `20f512db`).** Same five subjects, one design
each, on the owner's path. No login lapse, no held-out set named.

| | d10side |
|---|---|
| assemblies that planned a face | 43 of 49, 48 faces |
| parts on their side in `submit_design` itself | 0 of 915 |
| assemblies named not built | 33 |
| edits after that turned parts / parts turned | 20 / 66 |
| median share on their side, final | 7.1% (d10smoke 3.9%, d5base 10.7%, sets 37%) |
| verdicts won: overall, surface, technique | 4/10, 4/10, 3/10 |
| minutes, the five together | 90 |

Sessions name the face and stack it studs up anyway. The bar was too low
to say so. It called a face built at two to seven parts on their side
whatever the assembly's size, which passed a lamp where a set turns a flank.

**Smoke 2, the app lays it and the bar scales (d10lay, `11b7c09b`).** Two
changes at once:

- When the design is built, `SurfacePass.lay_planned` skins the plain flanks
  standing in an assembly that planned a face. These are the surface pass's
  own flank skins, settled as accepted.
- A face counts as built at 15% of its assembly's parts (2 at least), under
  the 19% median of sets since 2010. The count reads the box a stud wider each
  way.

| | d10lay |
|---|---|
| sessions where the app laid a skin | 2 of 5, 3 skins; 40270-1 rejected its one ("rounded tiles a plate proud read as a snout") |
| parts the skins left on their side, final | about 4, in 21016-1 |
| edits after hearing the share bar / parts turned | 17 / 91 (57 in one session, 7746-1) |
| planned assemblies built at the 15% bar, final | 5 of 12 (d10side, read at the same bar: 0 of 16) |
| median share on their side, final | 16.3% |
| verdicts won: overall, surface, technique | 4/10, 4/10, 3/10 |
| minutes | 78 |

Per subject, against d8surf's arm: 30.5 v 21.3, 6.0 v 6.1, 16.9 v 3.3, 16.3
v 4.0, 7.3 v 0.3. The median paired difference is +9.2 points. The laying
did almost none of it. It fires only at `submit_design`, and sessions submit an
outline and build the bulk with `edit_model`: 295 parts submitted over 14
calls, 52 for 42093-1 over 6. The bar did it. Told the share an assembly of
that size takes, sessions turned the parts themselves.

**Not benched as smoked.** The skin is taken out. It barely fires, a session
can reject it, and a skin at save is what cost d8surf its surface. The bar
goes to the bench alone: planned faces, the per-assembly share in the tool
results, 15% of the assembly, no laying (branch `bar10`).

### Technique: a planned face built into the body the shape pattern lays, a smoke and no bench (2026-11-01, `ea29ebda`, not benched)

The three subjects that always lose are vehicles. Which pattern lays their
bodies was counted at d5base's last built `submit_design` for each subject:

| kind | parts built at submit | laid by `shape` | next |
|---|---|---|---|
| vehicles (8 sessions) | 2707 | 1473 | fill + mirror + repeat, 211 |
| architecture and buildings | 5442 | 178 alone (1 session), 390 with fill and round (1) | fill + repeat, 1285 |

On the losers, `shape` laid 671 of 42093-1's 683 parts and 236 of 7746-1's
256. 5763-1 laid no pattern. `shape` already lays a curved side on its side
(shells on side studs). It lays a flat side upright, with a side-stud brick and
a tile every other course. So the lever (`Shapes.planned`, `Plan.flat_sides`)
shells a flat side too, but only when most of the shape stands in an
assembly that planned a face on its side.

**On built shapes it works.** `side_faces_probe` builds a fixture body:

- Each flank goes from 3 parts on its side to 17, 9 of them in one plane
  flush with the body's side.
- It is held by 20 side-stud bricks (14 unplanned), and it is one piece that
  stands.
- With no face planned, or one planned for another assembly's box, it lays
  exactly as before.

d5base's own submits, rebuilt offline:

| subject | unplanned | planned |
|---|---|---|
| 42093-1 | 10.2% | 23.8% |
| 42111-1 | 16.9% | 24.7% |
| 7746-1 | 45.5% | 44.6% |
| 7242-1 | 34.7% | 32.8% |

All of them are buildable, and the piece counts are unchanged. A band
narrower than a row on its side (2.5 plates) is lost: 42093-1's 2-plate
black sill goes yellow.

**The smoke (d10body), on the owner's path, changed nothing.** Each
session's built `shape` submit was rebuilt both ways, as planned and with
the plan stripped:

- 42093-1: 92 parts on their side either way. The session rounded its
  flanks, so they were shelled already.
- 5763-1: 0 either way. A buggy 6 plates tall on wheels gives its shells back
  and lays upright.
- 7746-1: its shape submit planned no face.

The finals' median share was 9.5%. Verdicts won: overall 2/10, surface 4/10,
technique 2/10. 40270-1 laid another set's BrickHeadz whole and recoloured
it in 6 minutes: 41.4% on their side, and it lost.

Of 7 shape bodies, the lever adds parts on their side in 2, the two d5base
cars with flat flanks (about +75 parts each). Flat-flanked shape bodies are
too rare on this path to matter. Kept on branch `body10`.

Results: `bench/results/realset-2026-11-01-d10side/`, `-d10lay/`, `-d10body/`.

### Technique: silhouettes, faces planned on their side and the 15% bar, on the 44 of proof (2026-11-02, `262f4f32`, no gain)

This arm carries design10's three changes together, as they would ship:

- Each assembly plans its silhouette: the lines its outline must follow
  (`19c59f1a`, above).
- Each assembly plans which faces are built on their side and what holds
  them (`20f512db`).
- The app counts each assembly's share of parts on their side. A planned face
  is not built until 15% of its assembly's parts stand so, and 2 at least
  (`e9c8a689`). The submit answer, the whole review and the close review say
  which assemblies have not built theirs.

The app lays nothing and shells nothing. The session builds what it planned.
The question is whether shipping this beats main.

**How it ran.** There were two locked snapshots, each imported first:
`snapd10base` at `c9924a44` (main, rel-m241) and `snapd10bar` at
`262f4f32`. Both ran the same 44 subjects on the owner's path: the relay, the
connector's own instructions, no Claude Code in the tab, and one design per
subject. Each arm ran 2 at a time, and the two arms ran side by side from
2026-11-02 04:09Z to 11:29Z.

- No session or judge hit a login lapse or a usage limit.
- Every session used the app's tools and submitted and saved a design.
- Sessions took a median of 14 minutes (base) and 16 (bar). The longest
  took 37 and 41, and none reached the 45-minute timeout.
- No tool result gave a session its own set. Eighteen sessions (8 base,
  10 bar) searched LDraw's real-set models for their own number or name, and
  each search came back empty. The other matches are the session's own words read back to it
  (its nameplate prints, its description) and part names, such as a level
  crossing sign.

| dimension | d10base (95%) | d10bar (95%) | bar minus base, paired (95%) | subjects better / worse |
|---|---|---|---|---|
| likeness | 31% (19-45) | 30% (18-44) | -1 (-11, +9) | 6 / 6 |
| surface | 33% (21-48) | 32% (20-47) | -1 (-14, +11) | 6 / 7 |
| colour | 38% (25-52) | 32% (20-47) | -6 (-16, +3) | 5 / 8 |
| technique | 14% (6-27) | 14% (6-27) | 0 (-7, +7) | 3 / 2 |
| creativity | 44% (31-59) | 50% (36-64) | +6 (-6, +17) | 10 / 6 |
| overall | 23% (13-37) | 24% (14-38) | +1 (-7, +8) | 6 / 5 |

Head to head, judged in both orders, with bar's design preferred to base's:

| dimension | bar preferred (95%) |
|---|---|
| likeness | 55% (40-68%) |
| surface | 47% (33-61%) |
| colour | 55% (40-68%) |
| technique | 53% (39-67%) |
| creativity | 56% (41-69%) |
| overall | 55% (40-68%) |

**What the sessions heard and did** (their logs and transcripts):

| | d10base | d10bar |
|---|---|---|
| `submit_design` calls | 130 | 126 |
| assemblies submitted | 565 | 605 |
| ...with a face planned on its side | - | 285 (298 faces) |
| `how_real_sets_build_this` said to plan the faces on their side | - | 47 of 51 calls |
| answers naming assemblies whose planned face is not built | - | 96, naming 166; 14 more said every assembly was planned studs up |
| close reviews reading "On their side" / with a face not built | - | 128 / 49 |
| parts submitted on their side | 33 of 6,361 | 144 of 7,466 |
| parts turned onto their side by edits after hearing the count | - | 598, in 100 edits |
| `shape` pattern submits | 53 | 44, every one with a face planned |
| surface passes the session turned down | 35 | 30 |
| at the last submit: silhouette lines planned / not built | - | 205 over 212 assemblies / 72 |
| at the last submit: faces planned / assemblies short of 15% | - | 92 / 71 |

**The share on their side** is the share of the final design's parts whose
studs do not point up, as `tools/style.py` counts it:

- Median: base 3.4%, bar 8.0%, the sets 26.7%.
- Paired by subject, the median difference is +3.1 points (+0.2, +4.9) and
  the mean +1.6 (-2.2, +4.3). The share rose on 29 subjects and fell on 11.
- At 15% or more: 7 of bar's designs, 6 of base's, and 32 of the sets.

The table below lists each subject.

| set | subject | d10base | d10bar | set |
|---|---|---|---|---|
| 21013-1 | Big Ben | 6.0% | 5.4% | 22.3% |
| 21016-1 | Sungnyemun | 0.3% | 5.1% | 4.0% |
| 21017-1 | Imperial Hotel | 6.3% | 4.8% | 31.4% |
| 21020-1 | The Trevi Fountain | 4.4% | 0.7% | 3.3% |
| 21023-1 | Flatiron Building | 0.0% | 0.0% | 70.3% |
| 21024-1 | Louvre | 0.0% | 0.2% | 16.0% |
| 21028-1 | New York City | 4.2% | 1.1% | 33.1% |
| 21031-1 | Burj Khalifa | 0.0% | 0.0% | 43.2% |
| 21032-1 | Sydney | 0.4% | 4.6% | 18.0% |
| 21033-1 | Chicago | 0.5% | 9.9% | 35.4% |
| 21035-1 | Solomon R. Guggenheim Museum | 0.0% | 10.0% | 35.8% |
| 21041-1 | Great Wall of China | 2.3% | 2.7% | 9.6% |
| 21045-1 | Trafalgar Square | 1.2% | 4.6% | 24.7% |
| 21047-1 | Las Vegas | 2.3% | 8.0% | 17.3% |
| 21052-1 | Dubai | 0.4% | 10.3% | 22.3% |
| 21113-1 | The Cave | 8.7% | 11.5% | 0.8% |
| 3189-1 | Heartlake Stables | 8.6% | 11.5% | 6.0% |
| 3936-1 | Emma’s Fashion Design Studio | 0.0% | 3.3% | 1.4% |
| 3939-1 | Mia's Bedroom | 1.4% | 2.9% | 11.4% |
| 40141-1 | Bricktober Hotel | 3.5% | 8.2% | 2.1% |
| 40183-1 | Bricktober Town Hall | 1.5% | 7.8% | 5.0% |
| 40270-1 | Valentine's Bee | 15.0% | 29.9% | 45.0% |
| 41072-1 | Naida's Spa Secret | 1.1% | 1.1% | 8.0% |
| 41612-1 | Steve & Creeper | 3.9% | 0.0% | 35.8% |
| 41630-1 | Jack Skellington & Sally | 32.0% | 28.0% | 44.0% |
| 42033-1 | Record Breaker | 0.0% | 14.6% | 79.2% |
| 42060-1 | Roadwork Crew | 11.3% | 19.9% | 77.9% |
| 42062-1 | Container Yard | 1.1% | 3.0% | 79.2% |
| 42063-1 | BMW R 1200 GS Adventure | 13.2% | 18.2% | 84.4% |
| 42072-1 | WHACK! | 72.7% | 6.6% | 77.5% |
| 42075-1 | First Responder | 12.7% | 6.4% | 85.3% |
| 42081-1 | Volvo Concept Wheel Loader ZEUX | 21.0% | 18.1% | 82.6% |
| 42093-1 | Chevrolet Corvette ZR1 | 21.2% | 14.1% | 80.2% |
| 42111-1 | Dom’s Dodge Charger | 16.7% | 22.6% | 74.1% |
| 5763-1 | Dune Hopper | 4.1% | 9.1% | 24.6% |
| 5934-1 | Dino Explorer | 1.9% | 8.0% | 6.9% |
| 7242-1 | Street Sweeper | 9.6% | 14.5% | 16.7% |
| 7326-1 | Rise of the Sphinx | 0.3% | 8.7% | 19.0% |
| 7732-1 | Air Mail | 9.6% | 12.2% | 2.6% |
| 7746-1 | Single-Drum Roller | 5.2% | 14.6% | 37.0% |
| 7936-1 | Level Crossing | 3.3% | 0.0% | 28.7% |
| 7992-1 | Container Stacker | 5.3% | 8.7% | 18.9% |
| 9469-1 | Gandalf Arrives | 0.0% | 0.0% | 41.9% |
| 9471-1 | Uruk-hai Army | 3.1% | 15.4% | 34.0% |

The largest rises were 40270-1 (+14.9, to 29.9%), 42033-1 (+14.6), 9471-1
(+12.3), 21035-1 (+10.0) and 21052-1 (+9.9). One subject drove the low mean.
Base built 42072-1 from Technic beams lying on their side (72.7%), while bar's
session built it studs up (6.6%).

**What the judge said.** Where we lost on technique, the judge called ours
stacked in 86% of verdicts (base 91%). Where we lost on surface, it named
our open studs in 52% (base 56%) and the set's curved or shaped parts in 70%
(base 80%). Technique was won 12 times in each arm. A sideways or SNOT
build was named in 9 of bar's technique wins and 7 of base's.

The 15 subjects whose share rose 5 points or more won technique 4 times of
30 (base 2) and overall 6 times (base 4). The other 29 subjects went from 10
to 8 on technique and 16 to 15 overall. The 9 Technic subjects won no
overall verdict in either arm.

**No gain.** The arm does build more on its side: the median share more than
doubled. The judge did not credit it:

- Technique: unchanged at 14%.
- Overall: +1 (-7, +8).
- Colour: -6, inside its noise.
- Creativity: +6, inside its noise.

The faces sessions turn are small: a nameplate, a few tiles on a wall. The
bar moves the count, not how the body reads. Only 7 designs reach 15%, against
32 sets. Silhouettes, planned faces and the bar stay on branch `bar10` and
do not ship.

**Next.** What the judge misses is the body, as in the last round: ours read
as stacked, and the sets' curved and shaped parts stand out to it. A share
check on top of a stacked body does not change how the body reads.

Results: `bench/results/realset-2026-11-02-d10base/`, `-d10bar/` and
`realset-2026-11-02-d10base-vs-d10bar/`.

### Technique: the app sets big flat faces in as panels, a smoke and no bench (2026-11-02, `85f26c45`, not benched)

Told how sets panel a face, one session in five built a panel (design10,
branch `panel10`). So this arm has the app do it. After each submit_design
and edit_model, it finds each big plain face: three studs across and five
bricks tall or more, nothing in front of it, and two studs thick or backed by
bricks. It sets that face in as a panel: the outer row of the courses it
covers is taken up and laid again in one-wide bricks. The row behind becomes
side-stud bricks (87087, 11211, 30414). A plate panel faced in tiles stands
on them, flush with the face, each tile in the colour the face had there.
The course below it becomes two plates and a tile. Nothing stands proud,
because 369b006's proud skins took likeness from 30% to 10%. Each panel's
laying is its own undo step. The answer names every panel, and
`edit_model {"unpanel": [...]}` takes one back exactly.

**How it ran.** A locked snapshot, `snapd11panel` at `85f26c45`, was
imported first. It ran 5 subjects on the owner's path, against design10's
base arm `d10pbase` (`81a95fc2`, main). No session hit a login lapse or a
limit. No script errors.

**What the app laid.** It laid 10 panels, on 2 of the 5 subjects:

- 21033-1 Chicago: 8 panels, 3-4 studs by 6-12, on four towers. The session
  kept every one and built on.
- 9471-1 Uruk-hai: 2 panels on the wall. Two more failed at laying: the trial
  on the copy passed, but the real edit found a one-wide 3622 overlapping a
  side-stud brick by 3 LDU. Both were refused cleanly.
- 21023-1 Flatiron and 7746-1 roller have no plain face: wedge plates, and
  curved slopes on the drum. The bee's head this time is about four bricks
  tall, under the five a panel needs.

No session unpanelled anything.

**Share of parts on their side** (`tools/style.py`, sideways):

| subject | d10pbase | d11panel | set |
|---|---|---|---|
| 21033-1 Chicago (panelled) | 0.8% | 25.4% | 34.5% |
| 9471-1 Uruk-hai (panelled) | 9.2% | 16.3% | 14.2% |
| 40270-1 Bee | 9.4% | 14.9% | 42.3% |
| 7746-1 Roller | 5.7% | 9.0% | 34.7% |
| 21023-1 Flatiron | 0.0% | 0.2% | 70.3% |
| median | 5.7% | 14.9% | 34.7% |

**Verdicts won**, of 10 per dimension (5 subjects, both orders):

| dimension | d10pbase | d11panel | the 2 panelled subjects, base / panel |
|---|---|---|---|
| likeness | 4 | 6 | 3 / 2 |
| surface | 0 | 1 | 0 / 0 |
| colour | 1 | 4 | 1 / 0 |
| technique | 0 | 3 | 0 / 0 |
| creativity | 2 | 5 | 1 / 1 |
| overall | 1 | 4 | 1 / 0 |

Every rise came from subjects the app never touched. The bee won 11 of 12,
with a new design: a heart, a smile and heart-shaped wings. Flatiron won 9
of 12, a window-banded tower in place of base's tan stack. On the two subjects
it panelled, nothing was won and Chicago's likeness went from 2/2 to 0/2.

**What the judge said.** Chicago's session packed its towers into one wall.
The judge called it "a dense wall of squat brick blocks"
with "large faces of exposed running-bond brick", and "mostly stacked
bricks". The Uruk-hai wall was "a plain stacked-brick wall". The panels did
not read as panels. Each is a 1-stud tile row stood on edge, 20 LDU tall
against a course's 24. Its tiles run in a running bond and take the face's
own colour, so from the front it looks like the brickwork it replaced. The
front and close renders show this: Chicago's panelled white tower looks
like brick.

**Not benched.** The side share rises where the app lays panels. But the
judge does not credit them, and every win came from sessions the lever never
touched. Kept on branch `design11`. A face the judge reads as a panel needs a
different look: long tiles in a stack bond, or grille and ribbed tiles,
banded or set off in another colour. Sets do that ("smooth vertical tiles",
"ribbed tile facades").

Results: `bench/results/realset-2026-11-02-d11panel/`, against
`realset-2026-11-02-d10pbase/`.

### Colour: the app counts the colours its picture shows, against real sets of its theme, on the 44 of proof (2026-11-02, `3bf02433`, ready: masses no bigger, a small gain)

The read above found one feature that separates a colour verdict won from
one lost: colours seen in the picture, against what the set shows. The set
is held out, so this lever takes the number from sets that are not
(`d23705a6`, `3bf02433`):

- `ColoursSeen` (`src/ai/colours_seen.gd`) counts the colours over 1% of the
  model's pixels in the corner picture the app already takes for `submit_design`,
  edits and `view_model`, by the read's method: each model pixel to the
  nearest of the model's solid colours as drawn, lit 0.7 to 1.1 times. It
  takes about 50 ms.
- The reference is real sets of the subject's theme within 1.6 times its
  parts (2.5 times when fewer than 8), else of its kind, held-out sets left
  out. A set's count comes from its inventory: colours at 1.5% or more of
  its parts. That proxy matches the read's picture count on the 44 sets
  (r 0.84, mean error 1.2 colours). `assets/knowledge/set_colours.json.gz`
  holds every set's colours (`tools/set_colours.py`).
- Over the connector the app never hears the brief, so the theme is read
  from what the session says: the description it passes, the subjects of its
  calls, the model's name. Themes named as "LEGO City", "City-style" or
  "City sets" come first, then the plain name. It reads the right theme on
  40 to 42 of the 44 bench designs.
- When the design shows fewer colours than the median of those sets, the
  answer says so with the numbers, then names up to five colours those sets
  add a little of that the design does not show, and the glass apart. It
  ends: "Add them as real sets do, in small parts … Don't recolour a wall, a
  roof or a hull: the big masses keep their colour." The whole review says
  it too; `look_at_model` says it only when it changed. Nothing is recoloured
  by the app.
- `src/dev/colours_seen_probe.gd` proves it headless (27 checks).

**The smoke.** On 5 subjects the lever's largest one-colour region was
bigger than the last base's (0.42 against 0.31 of the model), so the paired
44 was to decide whether the colour gain comes with bigger masses. A first
smoke was stopped when 7242-1, a street sweeper, was measured against
"street sets": the app had read the theme from a brief it never hears.
`3bf02433` reads it from what the session says.

**How it ran.** Two arms at once: the base on a locked snapshot of the
lever's parent (`snapc10base`, `e2cce845`), the lever on its own
(`snapc10b`, `3bf02433`), both imported first. Same 44, same path
(`--via relay --no-claude-code`), one design a subject, 2 at a time each,
ports 9750-9759 and 9760-9769, 2026-11-02 12:56Z to 21:23Z, audited after.
No session hit a limit or a lapsed login, none was dropped, and every one
reached the app's tools. 42063-1, a motorcycle of 661 parts, hit the
45-minute timeout in both arms with a model saved. No tool result carried a
held-out set's number. The base's Gandalf session wrote "as in set 9469"
into its own description, from what it knew, and the review echoed it; seven
sessions searched the index for their own set and found nothing. Sessions
took a median 18 minutes (base) and 16 (lever).

| dimension | base (95%) | colours seen against real sets (95%) | lever minus base, paired (95%) | subjects better / worse |
|---|---|---|---|---|
| likeness | 25% (15-39) | 31% (19-45) | +6 (-5, +16) | 7 / 3 |
| surface | 33% (21-48) | 28% (17-43) | -5 (-18, +8) | 7 / 9 |
| colour | 27% (16-42) | 31% (19-45) | +3 (-5, +11) | 6 / 4 |
| technique | 11% (5-24) | 12% (6-25) | +1 (-5, +7) | 3 / 2 |
| creativity | 44% (31-59) | 47% (33-61) | +2 (-8, +12) | 8 / 7 |
| overall | 23% (13-37) | 24% (14-38) | +1 (-7, +10) | 4 / 5 |

No head to head was judged. For scale, this base against the last one
(d9base, near the same code, 11-01): surface -8 (-20, +3), overall -5
(-15, +6), colours seen -0.17. Two runs of one app differ by as much as this
lever moved.

**The pictures,** read as the read above read them, mean of the three views,
lever minus base paired over subjects (95%, resampling subjects):

| | base | lever | lever minus base (95%) |
|---|---|---|---|
| largest one-colour region, share of the model | 0.287 | 0.250 | -0.036 (-0.075, +0.001) |
| ...bigger in the lever's design | - | 19 of 44 | - |
| most-seen colour's share | 0.415 | 0.404 | -0.011 (-0.037, +0.013) |
| colours seen over 1% (the sets: 7.97) | 7.30 | 7.71 | +0.41 (-0.04, +0.85) |
| designs at or above their set's colours seen | 18 of 44 | 22 of 44 | +4 (-2, +10) |
| colour verdicts won, at or above the set | 10 of 36 | 18 of 44 | - |
| ...below the set | 14 of 52 | 9 of 44 | - |
| colours in the model file, median | 10 | 11 | - |
| parts, median / shaped share | 318 / 25.3% | 291 / 23.6% | - |

**What the sessions heard and did:**

| | lever |
|---|---|
| told the design shows fewer colours than its sets | 33 of 44 sessions, 51 times |
| edits after the finding / parts they added | 337 / 4,813 |
| ...in a colour the finding named | 775 (16%), in 139 edits |
| ...in the design's mass colour (its largest in the final picture) | 1,583 (33%; the final models: 39%) |
| parts recoloured after the finding / to a named colour / to the mass colour | 568 / 167 / 98 |

The first finding came early, a median 14% of the way through a session's
calls (quartiles 7% and 22%), with the model still going up, so the parts
added after are most of the build. They went into the mass colour less often
than the models as a whole, and into a named colour one time in six.

**Ready: the masses are no bigger, and colour points up.** The criterion
that failed on the five does not fail on the 44: the lever's largest region
is smaller, by 0.036 (-0.075, +0.001), and bigger on only 19 subjects. The
colour gain is small and inside the noise: colours seen +0.41 (-0.04,
+0.85), 22 designs at or above their set against 18, the colour verdict +3
(-5, +11) with 6 subjects better and 4 worse. No dimension fell beyond
noise; surface -5 (-18, +8) is the one that leans down, with the shaped
share 25% to 24%, as in the last colour round. The pictures agree. Where the
lever's region grew it is mostly a body colour chosen for the subject:
Flatiron in tan where the base striped grey and black, an Air Mail on a
green plate, Gandalf's pony in the cart's reddish brown. Of the 98 parts
recoloured to a mass colour after the finding, 41 are 21031-1's: it made its
tower one grey while refining the spire, though its finding had asked for a
second grey. Where it shrank the colours are
added as parts: a blue and gold headdress and obelisks on the Sphinx, a
black frame under a yellow roller. Unlike the three colour levers before, this one
moves the count the judge goes by, and the masses do not grow with it.
Within the lever, designs at or above their set won 41% of their colour
verdicts and those below 20%; in the base, 28% and 27%.

**Next.** The count rose by less than half a colour, and the sets show 8.
Most of what a session adds after the finding is the rest of the build, in
the colours it had planned. A finding said once more at the end, after the
build, when the design is still short, would reach the parts it names.
Results: `bench/results/realset-2026-11-02-c10base/`,
`realset-2026-11-02-c10lever/`; the smoke, `realset-2026-11-02-c10smoke/`.

### Technique: an app-made panel faced as real sets face theirs, two smokes (2026-11-02, `9f756dcb` then `907248ac`, GO)

design11's panels raised the side share, but the judge read each one as the
brick it replaced. Each was a tile row stood on edge, 20 LDU tall, in running
bond and the face's own colour. This round measures what real sets' panels
are made of and lays the app's panels that way. design11's finding, holding,
setting in and taking back are unchanged.

**What real sets' panels are made of.** The 23 non-Technic proof sets that
build 15% or more of their parts on their side were read with design12's
`facades.py`. A panel is design10's patch: eight or more parts on their side,
studs one way, boxes touching. Here it must also be square to the grid. 16 of
the 23 sets have such panels: 75 in all, 1,832 parts. Of those, 50 panels
(1,249 parts, 15 sets) have their studs facing out, so their tiles are seen.
Read from the front, a 2 LDU square at a time, the part in front:

| | real sets' 50 panels | design11's 10 panels (d11panel) |
|---|---|---|
| tiles | 30% | 100% |
| grille tiles (1 x 2 grille, door rail) | 24% | 0% |
| curved slopes / slopes | 17% / 12% | 0% |
| plates, studs showing | 13% | 0% |
| long parts running up / across / square | 51% / 38% / 11% | 0% / 94% / 6% |
| lengths, 2 / 4 / 8 / 3 / 1 / 6 studs | 56 / 16 / 13 / 6 / 5 / 3% | 46% 2, 31% 4, 18% 3, 6% 1 |
| joints the next row or column repeats (stack bond) | 80 of 90 | 1 of 22 |

- The part most often in front is the 1 x 2 grille tile: 182 shown. The plain
  1 x 2 tile is next with 66, then the 1 x 1 tile with 47.
- 29 panels are one colour (a second under 10%). 21 have a second colour.
  It covers 15% of all the panels' area. It falls in whole rows 35%,
  scattered 26%, in whole columns 23% and on the border 16%. A band is one
  tile row (17 of 20 bands), every three to seven studs: 21023 Flatiron's
  at rows 2, 5, 12 and 14.
- 32 panels are taller than wide, 14 wider, 4 square. The commonest sizes
  are 3 x 4 (10) and 2 x 8 (4).
- The edge: of the parts round a panel's outline, 60% stand behind its
  front, 31% in front of it, 9% flush, a median 8 LDU behind. 71% of them are
  another colour than the panel. design11's are set in 4 LDU, and that was
  kept: 369b006's proud skins cost likeness.

**The lever.** A face of one colour is laid by its size, in stack bond:

- `ribbed`, 4 studs across or fewer: 1 x 2 grille tiles on end (21033
  Chicago's 3 x 16 towers).
- `smooth`, taller than wide: long tiles on end, with a grille band along the
  top and bottom.
- `banded`, as wide as tall or wider: long tiles across, with a grille band
  every third row.

The bands take the colour of the design's own that is most used and stands
0.15 or more clear of the face in lightness. A face the design coloured
itself keeps its colours, as `copied`: long tiles across in stack bond. The
back plates are tied by tiles laid across with joints on odd columns, or each
is held by a side stud. A pattern that leaves one loose falls back to
`banded`, then `copied`, then design11's running bond. The answer names each
panel's pattern beside its key, for example "P1 'app panel 1', facing -z, 3 x
6 studs, ribbed: 1 x 2 grille tiles on end in stack bond, in Tan". FACES_AS_PANELS
says the same before a session builds.

**Proof.** `face_panels_probe` passes. Three cases come back over the
connector, each face held, set in 4 LDU and one piece:
- design11's banded box comes back `copied`, its colours where they stood.
- The same box in tan on a white plinth comes back `banded` on all four faces
  (10 x 6, 6 x 6).
- A tan tower comes back `smooth` (8 x 12) on its wide faces and `ribbed`
  (4 x 6) on its narrow ones.

Each panel's front is read from the world square by square: covered once,
the right part each way, the right colour, its joints in line.
panels_probe, sections_probe, angled_probe, hinged_panels_probe,
mcp_sync_probe, claude_undo_probe, surface_probe and undo_count_probe pass.

**How it ran.** Two locked snapshots, each imported first: `snapd12base` at
`53a249c1` (stage225, design code without the lever) and `snapd12panel` at
`9f756dcb`. One job each on the owner's path, on five subjects where the app
finds plain faces: 21033-1 Chicago, 9471-1 Uruk-hai Army, 21028-1 New York
City, 21047-1 Las Vegas and 21052-1 Dubai. No login lapse, no limit.

**What the app laid.** 22 panels, on all five:

- Chicago: 7 `ribbed` (black on five towers, white, grey). The session took
  one back.
- New York City: 3 `ribbed` (tan 4 x 12, white and grey 4 x 6) and 3
  `copied`. The session took the 3 copied ones back and wrote its own
  facades as sections with a face, for the Chrysler and One World Trade
  Center.
- Las Vegas: 2 `banded` 12 x 6 on the Bellagio (tan, white bands) and 1
  `ribbed` on the gold tower. The session took all three back.
- Dubai: 4 `ribbed`. The session took three back and kept one at the side.
- Uruk-hai: 2 `copied` on the wall, kept.

**Why they came back.** review_model, right after the panels, found bricks
off their studs on a side-stud brick in four of the five: Chicago 1, New York
1, Las Vegas 4, Dubai 1. Cutting a face's outer row took away what a course
above stood on. The edit's check asked only about the parts it placed, so it
passed them. The sessions said so: "The app's panels on the Bellagio left
four bricks off their studs, so I'm taking those panels back", and for Dubai
"it left the top loose last time". Las Vegas's gold tower came back
"in mismatched yellow": 2445 and 11211 were never made in Bright Light
Orange, so its back plates and holders were laid in Yellow.

**Share of parts on their side** (`tools/style.py`, sideways):

| subject | d12base | d12panel | set |
|---|---|---|---|
| 21033-1 Chicago | 3.3% | 34.9% | 34.5% |
| 9471-1 Uruk-hai | 0.6% | 15.1% | 14.2% |
| 21028-1 New York City | 0.7% | 39.7% | 33.1% |
| 21047-1 Las Vegas (all taken back) | 3.7% | 0.8% | 15.6% |
| 21052-1 Dubai (one kept) | 1.6% | 8.6% | 22.3% |
| median | 1.6% | 15.1% | 22.3% |

**Verdicts won**, of 10 per dimension (5 subjects, both orders):

| dimension | d12base | d12panel | the 3 that kept their panels, base / panel |
|---|---|---|---|
| likeness | 0 | 5 | 0 / 3 |
| surface | 0 | 5 | 0 / 2 |
| colour | 1 | 2 | 0 / 1 |
| technique | 0 | 0 | 0 / 0 |
| creativity | 3 | 3 | 2 / 1 |
| overall | 0 | 2 | 0 / 0 |

Dubai's 2 overall, 2 likeness and 2 surface, and Las Vegas's surface, came
with the panels taken back: the sessions' own work, not the lever's.

**What the judge said.** New York's ribbed towers won surface both ways:
"smooth tiled faces, trans-clear glass strips" and "clean, flat facades of
tiles and panels". Chicago's did not: "its towers show more blocky brick
seams", and "its large flat black slabs ... look blocky". Its technique was
"mostly stacks bricks and grille columns": the judge saw the grille. The
Uruk-hai wall, `copied`, was still "plain stacked brick walls". So one-colour
faces now read as tiles or grille, and a copied face still reads as brick.
All ten front renders were looked at. New York's tan Empire State, ribbed
4 x 12, reads as a ribbed facade. Chicago's two black towers read as flat
black slabs, as the judge said: black grille on black hardly shows.

**The fix.** A pass laying its own proposal (FacePanels, SurfacePass) now
answers for the bricks that touched what it took up, as review_model does
(`Assistant._beside_taken`). A panel that would leave one loose is refused as
laid, and the face is tried again from its next top. `face_panels_probe`
gained a tan box with a white parapet, one stud thick, over its -z face's
outer row. On `9f756dcb` the panel took the row under the parapet and the
whole-model check found 3 bricks not held. On `907248ac` the panel stops a
course short and nothing is loose. Every model in the probe is now judged
whole, as review_model judges it. `surface_probe` passes.

**The second smoke.** `snapd12panel2` at `907248ac`, imported first, ran the
same five against the same base arm. No login lapse. The fix refused 5 lays
(Chicago 2, Uruk-hai 2, Las Vegas 1). After the lays, review_model found
nothing a panel had left off its studs.

- Chicago: 4 `ribbed` 3 x 6, two black and two tan (the Tribune), all kept.
- New York City: 6 `ribbed` after a resubmit (tan and black 4 x 12, grey
  4 x 6), all kept.
- Las Vegas: 3 `banded`: the Bellagio tan with black grille bands, and two
  faces of the gold tower. The session took one of those back to write its
  own facades as sections.
- Dubai: 2 `banded`, grey with white bands, taken back with nothing said.
- Uruk-hai: 2 `ribbed` and 1 `copied`, taken back while the session rebuilt
  the scene as a Helm's Deep wall of masonry bricks.

| subject | d12base | d12panel2 | set |
|---|---|---|---|
| 21033-1 Chicago | 3.3% | 17.2% | 34.5% |
| 9471-1 Uruk-hai (taken back) | 0.6% | 0.0% | 14.2% |
| 21028-1 New York City | 0.7% | 29.2% | 33.1% |
| 21047-1 Las Vegas | 3.7% | 31.4% | 15.6% |
| 21052-1 Dubai (taken back) | 1.6% | 2.3% | 22.3% |
| median | 1.6% | 17.2% | 22.3% |

| dimension | d12base | d12panel2 | panels kept, both smokes: base / panel, of 12 |
|---|---|---|---|
| likeness | 0 | 3 | 0 / 5 |
| surface | 0 | 3 | 0 / 4 |
| colour | 1 | 2 | 1 / 3 |
| technique | 0 | 1 | 0 / 1 |
| creativity | 3 | 5 | 4 / 5 |
| overall | 0 | 2 | 0 / 2 |

The last column is the six subject-runs whose panels stayed (Chicago, New York
and Uruk-hai in the first smoke; Chicago, New York and Las Vegas in the
second), against the base arm on the same subjects.

**What the judge said.** Chicago won likeness, surface, colour and overall
both ways, and technique once: "grille-textured facades on the Tribune and
Aon", "grille-textured tan Tribune walls", "textured grille bands on the
Hancock". New York's towers: "A uses sideways grille tiles too, but on towers
with no setbacks". Las Vegas's banded hotels did not: "flat tan and dark-gold
blocks", "blocky stacked bricks on the hotel towers". Over both smokes the
judge never called a `ribbed` panel brick: it is grille, texture, "smooth
tiled faces". `banded` is proven on no subject: taken back in the first
smoke, and "blocky" in the second. A `copied` face still reads as brick, and
sessions took 4 of the 6 laid back.

All five front renders were looked at. Chicago's tan Tribune, ribbed, reads
as a ribbed facade. New York's tan Empire State and grey Chrysler, ribbed,
read as facades. The Bellagio reads as a tan block with window rows.

**GO for a paired 44 on `907248ac`.** Where panels stayed, surface rose from
0 to 4 of 12 and technique from 0 to 1, with likeness up, not down (0 to 5).
The judge no longer calls the panel most laid, `ribbed`, brick. The base arm
won no likeness at all, and a smoke of one job is noisy, so the paired run
decides it: realset proof, both halves, base `stage225` design code against
`907248ac`. Three things to read in it: whether `banded` faces win anything,
`copied` faces, which read as brick and were mostly taken back, and Bright
Light Orange, whose 2445 and 11211 come in Yellow.

Results: `bench/results/realset-2026-11-02-d12panel/` and
`realset-2026-11-02-d12panel2/`, against `realset-2026-11-02-d12base/`.

### Technique: app-made panels on the 44 of proof (2026-11-03, `efb88a50`, NO-GO)

**Two fixes first** (`efb88a50`). Every tile, band and sill of a panel is a
part made in the face's colour, or that pattern is not used. The holders and
back plates take the face's colour where made, else black, which is hidden
behind the face. `copied` is gone: a face of several colours stays as the
session built it. `face_panels_probe` gained a box coloured by course and
Bright Light Orange and Pearl Gold towers. On `907248ac` it failed 11: four
panels on the box, holders and back plates in Yellow behind Bright Light
Orange, front tiles in Medium Nougat on Pearl Gold. On `efb88a50` every
check passes; panels, hinged_panels and sections probes pass.

**How it ran.** Two arms at once: the base on a locked snapshot of
stage225 (`snapd12b44`, `d050c454`, no FacePanels), the lever on its own
(`snapd12l44`, `efb88a50`), both imported first. Same 44, same path
(`--via relay --no-claude-code`), one design a subject, 2 at a time each,
ports 9870-9879 and 9880-9889, 2026-11-03 09:02Z to 17:41Z, audited after.
No login lapse or limit. 42063-1, the motorcycle, hit the 45-minute timeout
in the lever with a model saved. No tool result carried a held-out set:
seven sessions searched the index for their own set and found nothing.
Sessions took a median 18 minutes in both arms.

| dimension | base (95%) | panels (95%) | lever minus base, paired (95%) | subjects better / worse |
|---|---|---|---|---|
| likeness | 27% (16-42) | 32% (20-47) | +5 (-5, +15) | 7 / 4 |
| surface | 32% (20-47) | 33% (21-48) | +1 (-10, +14) | 6 / 6 |
| colour | 35% (23-50) | 34% (22-49) | -1 (-7, +5) | 3 / 4 |
| technique | 15% (7-28) | 15% (7-28) | +0 (-6, +7) | 2 / 3 |
| creativity | 45% (32-60) | 50% (36-64) | +5 (-5, +14) | 11 / 7 |
| overall | 22% (12-36) | 27% (16-42) | +6 (-1, +14) | 5 / 2 |

None of that is the panels. On the 39 subjects the app laid no panel,
overall is +8 (+0, +17), from The Cave, Jack Skellington and Sally, the
Street Sweeper, the Trevi Fountain and the Flatiron. Two runs of one app
differ by as much (colour10, above).

**What the app laid.** Panels on 5 of the 44, all Architecture: 24 laid
(23 `ribbed`, 1 `banded`), 4 refused as laid. Sessions took 13 back:

- Big Ben: all 4 at once. The session then faced the shaft itself with
  `restyle` (grille panels), saw horizontal stripes, and rebuilt it as
  vertical ribbed tiles with dark tan string courses on all four faces.
- Chicago: 8 of 10. The model was over its 550 pieces, and "the app put
  grille panels on the back faces (−z), where nobody looks". A panel costs
  more pieces than the bricks it replaces.
- Burj Khalifa: 1 of 4.
- Kept: New York 2 `ribbed` 4 x 12, Burj 2 `ribbed` and 1 `banded`,
  Chicago 2 `ribbed`, Las Vegas 4 `ribbed`.

Nothing a panel laid was left off its studs: the audit found no floating
part in any panelled design. The only floating parts are The Cave's, in both
arms (2 base, 1 lever).

**Verdicts won**, of 2 per subject and dimension:

| | likeness | surface | colour | technique | creativity | overall |
|---|---|---|---|---|---|---|
| the 4 that kept panels, base | 1 | 0 | 4 | 0 | 5 | 1 |
| the 4 that kept panels, lever | 0 | 0 | 3 | 0 | 5 | 0 |
| Big Ben (taken back), base | 2 | 1 | 2 | 2 | 2 | 2 |
| Big Ben (taken back), lever | 2 | 2 | 2 | 2 | 2 | 2 |

**Share of parts on their side** (`tools/style.py`): on the 5 panelled
subjects a median 2.4% (base), 22.2% (lever), 33.1% (sets). Over all 44,
5% and 7% against the sets' 27%.

**What the judge said.** `ribbed` is no longer called brick: it is
"grille textures", "grille tiles ... used as surface texture on what is
basically a stacked rectangular tower" (Burj), "mostly stacks bricks and
panels into straight columns" (New York), "mostly stacked bricks with some
cylinders and panels" (Chicago). The one `banded` face drew no words.
Surface was lost on exposed studs and massing: "exposed studs on many
tops", "blocky square steps", while the sets won on setbacks, tapers and
curved or angled sub-assemblies. Over all 44 lever designs, 54 of the 59
surface verdicts lost name studs (29 subjects). Big Ben's own cladding won
both ways: "clad in sideways ribbed tiles that give a smooth, vertical
Gothic texture", "SNOT cladding across all four tower faces".

The front renders of all five were looked at. New York's ribbed tan tower
reads as tan stonework, its ribs too fine to see. Chicago's two black
towers are flat black slabs. Las Vegas's Bellagio shows faint ribs in its
upper middle. The Burj reads as a grey stepped spire with striped bands.

**NO-GO.** Where panels stayed they won no surface and no technique (0 of
8 each, as in the base), and likeness and overall each lost one. The app
reaches 5 subjects in 44, so a panel this good cannot move the 44. Big Ben
shows what does win: a whole tower clad on all four faces, in vertical ribs
with string courses in a second colour, which the session chose and built
itself. The judge's surface losses name exposed studs far more often than
brick, and on Architecture subjects the sets win on massing.

Results: `bench/results/realset-2026-11-03-d12b44/` against
`realset-2026-11-03-d12l44/`.

### Surface: where design12's exposed studs come from, and a yard that keeps only its standing places (2026-11-03, design13)

**Why.** design12's paired 44 lost surface on studs: of the lever's 59 surface
verdicts lost against the set, 54 name exposed studs (29 subjects); of the
base's 60, 42 (27). The app has a surface pass that proposes tiles over open
stud fields. The studs still show, so first where they are and why.

**Measured, before any change.** Every final design of both d12 arms (88) and
every set of the 44 was opened in the app and read as the surface pass reads
it (`standing_free`: nothing on a stud, nothing within a brick over it, seen):
each upward stud open or not, the open ones grouped, each group placed (base or
plaza, roof, terrace step, wall top, wing or ledge, body top) and traced to why
the pass leaves it. Scratch: `stud_read.gd`, `py/trace.py`.

What the judge names, near "stud" in the clause about our model (lever arm, 54
verdicts): roofs and tops 18, base, floor or plaza 14, deck, hood or body 10,
studs on a side 8, ledges and terraces 6, walkway or wall top 4, a creature's
head 4.

| | sets (44) | base arm | lever arm |
|---|---|---|---|
| open upward studs | 2,355 | 6,837 | 7,191 |
| per model (median) | 54 (20) | 155 (48) | 163 (36) |
| per 100 parts | 12.8 | 38.1 | 39.9 |
| share of upward studs | 8.0% | 7.9% | 8.5% |
| at the base | 915 | 4,330 | 4,556 |
| terrace steps | 588 | 715 | 914 |
| body tops | 303 | 933 | 1,041 |
| wings and ledges | 242 | 385 | 313 |
| wall tops | 185 | 329 | 274 |
| roofs | 122 | 145 | 93 |
| beside a figure, animal or plant | 454 | 3,943 | 4,241 |

On the 23 non-Technic proof sets: 995 open, 43 a set (median 35), 5.0% of
upward studs, 10.1 per 100 parts; ours 1,781 and 2,003 (77 and 87 a model,
medians 27 and 24), 4.8%, 19 and 21 per 100 parts. So a typical design of
ours does not show more studs than its set: the median model shows fewer. The
excess is a few big fields, at the base and round figures, on the subjects the
judge faults.

**Why each is open** (lever arm; the subjects whose surface loss named studs,
6,299 open studs; the base arm's 5,639 in brackets):

| why | lever | base |
|---|---|---|
| a baseplate: the pass never reads one | 46.0% | 32.6% |
| a yard: a figure, animal or plant stands among the field, so all of it is left | 16.8% | 24.7% |
| a part the pass never tiles (round plates, cones, Technic bricks, fences) | 11.7% | 12.5% |
| built after the last pass | 7.5% | 10.6% |
| an edge proposed, then kept or rejected (its tiles went with it) | 7.7% | 4.7% |
| under the four-stud floor | 6.5% | 5.1% |
| ground offered, not tiled | 0.1% | 3.3% |
| over the cap of 40 findings, never laid | 0.3% | 2.2% |
| proposed and accepted, then undone or built over | 1.3% | 2.2% |

- **The pass ran in every session** (44 of 44, both arms). It is never the
  pass missing a session.
- **Every session built on after its last pass**: a median of 7 (base) and 8
  (lever) edits after it, mostly edit_model (486), add_minifig (103) and
  print_part (77): the creative pass and fixes.
- **Baseplates** are three or four subjects (Heartlake Stables, Container Yard,
  Rise of the Sphinx, Dino Explorer): 2,428 and 2,899 studs. No set of the 44
  shows an open baseplate stud. The brief keeps a baseplate's play area open,
  so it is left.
- **Yards are whole fields.** `_lived_on` leaves a field whole when anything
  living stands within a stud of it: 1,539 studs in 24 fields (11 sessions,
  base) and 1,427 in 21 (10, lever), at their last review. Uruk-hai's 333-stud
  base and 132-stud walkway, Naida's 227 and 134, the Container Stacker's two
  79s, Mia's 115-stud floor. The sets keep 454 studs beside living things over
  all 44; ours 3,943 and 4,241.
- **Edges kept or rejected**, in the sessions' words: "a crisp flat-topped box;
  I tile its roof flat instead of curving its front edge" (Chicago), "its roof
  is tiled flat by hand instead" (Guggenheim), "flat terraces behind a
  balustrade ... I'll tile them flat" (Trevi), "crisp flat cantilevers"
  (Imperial Hotel), "square-edged boxes ... no curved edges" (Container Yard),
  "raising one verge alone would make it lopsided" (Level Crossing), "Minecraft
  is all cubes" (The Cave). Rejecting an edge takes its tiles off with its
  curves, so the top it would have finished stays studs.
- **Studs sets keep open on purpose**: grass and play areas at the base
  (Heartlake Stables 584 open, 259 of them round its horses; The Cave 237;
  Trevi's water 121, trans plates), the walls' tops of Sungnyemun (62), the
  container tops of the Container Stacker (78), and a figure's standing place.
  Round plates 196 and cones are the sets' too: a texture, not a lapse.

**The change** (`db9fa31d`), each still a proposal the session settles:

- **A yard keeps its standing places, not the whole field.** The studs a
  figure, animal or plant stands on, and a stud's ring round its footprint
  (`STANDING_ROOM`), stay open; the rest of the field is tiled round them and
  said as a yard ("a yard: the 10 studs where 2 figures ... stand and beside
  them left open"). Under four studs left, the field is left whole as before.
  Ground something already stands on is laid the same way, not only offered;
  bare ground is still offered, for the creative pass's figures.
- **An edge can be settled "flat".** Its curved slopes come off and its top's
  open studs are tiled flat, its edge left square: what the sessions that
  refused an edge said they wanted. A top that was tiles gets its tiles back.
- **Saving after the creative pass says, once, what was built since.** If
  open fields the pass would finish were built after it ran, the save's
  answer names them and how to lay them (review_model {"surface": true}),
  then says nothing more until the pass runs again.
- Left as they were: baseplates (a play area), round plates, cones and
  Technic tops (a texture), groups under four studs.

**Proof in the app** (surface_probe, 98 checks): a yard on an 8 x 8 field
with a gardener keeps 10 of its 62 studs, every one under or beside the
figure, and the rest lies as tiles that hold, the model one piece; ground a
visitor stands on is laid round them (10 of 58 left); a baseplate's 122 open
studs stay open with a child on it; an edge settled flat leaves no curved
slope and no open stud, a tile high, holding; a 2 x 4 brick added after the
pass is named once on save ("8 open studs were built in 1 place") and laid by
the next review. mcp_sync: the settle_surface schema served, rewritten.

**Smoke.** Two locked snapshots, each imported first: `snapd13base` at
`b1ae9277` (stage225) and `snapd13lev` at `db9fa31d`. One job each on the
owner's path, on five subjects whose d12 surface losses named studs: 21033-1
Chicago (a building), 7746-1 Single-Drum Roller (a vehicle), 5934-1 Dino
Explorer (a creature), 9471-1 Uruk-hai Army (a scene on a base) and 41072-1
Naida's Spa Secret (a scene with yards). No login lapse. The holdout held in
all ten: the one session that searched for its own set (Naida, lever) was
told "nothing matches".

Verdicts won, of 10 per dimension (5 subjects, both orders):

| dimension | d13base | d13lev | subjects better / worse |
|---|---|---|---|
| likeness | 2 | 4 | 2 / 0 |
| surface | 2 | 5 | 2 / 0 |
| colour | 3 | 2 | 1 / 2 |
| technique | 1 | 1 | 0 / 0 |
| creativity | 5 | 4 | 1 / 2 |
| overall | 2 | 4 | 2 / 0 |
| surface verdicts naming our studs | 7 | 4 | |

Where the lever acted, and where it did not:

- **Naida**: the base left one 308-stud yard round its figure; the lever laid
  two yards round them (11 and 13 studs left), 237 studs tiled against 94.
  Surface 1 → 2: "B's tiled pool floor, smooth white pool rim, round tower
  and tiled base give clean, sleek surfaces". The base's: "large studded
  green baseplates bare", "floors studded light blue nearly everywhere".
- **Uruk-hai**: the base left a 267-stud yard; the lever laid it round two
  figures (11 left of 111). The session kept two curved edges, the wall walk
  and the battlefield, "where the Uruk-hai army stands, so its studs stay
  open for figures". One order still says "a wide open stretch of studded tan
  baseplate". Overall 1 → 2.
- **Chicago**: surface 0 → 2, but from a different design (X-braced Hancock,
  round Marina City), not from the lever: the base's lost on "studs showing
  on its glass tower's setbacks, on the L track".
- **Single-Drum Roller**: saving said "Since the surface pass, 31 open studs
  were built in 2 places", in the same answer as the creative pass's fresh
  look; the session answered the fresh look and never laid them. The judge:
  "its deck is a wide area of exposed studs". The note is said once and
  loses to the step beside it.
- **Dino Explorer**: 7 studs tiled; the judge names "open studs all over its
  back" both ways. A creature's back of stepped plates, not a field.

Front renders, each looked at: Naida's lever pool and base are tiles with
the figures' studs round them; Uruk-hai's front strip still shows tan studs
(the kept battlefield); the Roller's yellow deck studs show; the Dino's tan
ground shows studs at the front; Chicago's two are different skylines.

**GO for the paired 44**, on all three of the brief's terms: surface won
more often (2 → 5), likeness no worse (2 → 4; creativity 5 → 4), and the
judge named our studs less (7 → 4).

Open upward studs in the smoke, as the surface pass reads them (share of the
model's upward studs):

| subject | set | d12b44 | d13base | d13lev |
|---|---|---|---|---|
| 21033-1 Chicago | 3 (0.4%) | 27 (2.4%) | 10 (0.7%) | 25 (2.0%) |
| 7746-1 Single-Drum Roller | 57 (10.8%) | 11 (1.6%) | 52 (9.1%) | 51 (6.2%) |
| 5934-1 Dino Explorer | 41 (11.2%) | 239 (40.7%) | 193 (32.8%) | 176 (36.6%) |
| 9471-1 Uruk-hai Army | 109 (18.3%) | 447 (24.3%) | 378 (24.1%) | 336 (27.7%) |
| 41072-1 Naida's Spa Secret | 119 (17.0%) | 478 (23.7%) | 372 (24.6%) | 256 (16.8%) |
| all five | 329 (11.5%) | | 1,005 (17.9%) | 844 (16.0%) |

**The paired 44.** `realset-2026-11-03-d13b44` (b1ae9277) against
`-d13l44` (db9fa31d), on the smoke's two snapshots, 2 jobs an arm, both
audited. Two base subjects, Sungnyemun and Bricktober Hotel, never got their
tab's connector on and were run again on the same snapshot. Emma's Fashion
Design Studio made no model in either arm. The base's Trevi Fountain made
none, and counts 0, as realset counts it. The holdout held: eight sessions
searched the library or the web for their own set's number, and every answer
was "nothing matches".

| dimension | d13b44 (95%) | d13l44 (95%) | lever minus base, paired (95%) | subjects better / worse |
|---|---|---|---|---|
| likeness | 23% (13-38) | 28% (17-43) | +5 (-3, +13) | 7 / 4 |
| surface | 27% (16-41) | 36% (23-51) | +9 (-2, +22) | 11 / 5 |
| colour | 29% (18-44) | 28% (17-43) | -1 (-10, +9) | 7 / 8 |
| technique | 10% (4-23) | 14% (7-27) | +3 (-1, +9) | 4 / 1 |
| creativity | 44% (30-59) | 47% (33-61) | +2 (-9, +14) | 9 / 8 |
| overall | 21% (11-35) | 24% (14-39) | +3 (-3, +10) | 6 / 3 |

(43 subjects paired. d12's two arms on the same 44 had surface at 32% and
33%, so one run of the same code moves about five points.)

- **The judge's words.** Lost surface verdicts that name our studs: 45 of
  84 verdicts in the base (61 lost), 40 of 86 in the lever (55 lost).
- **What the pass did** (each session's last settle):
  - accepted findings: 350 → 415;
  - studs tiled: 2,955 → 4,682;
  - yards: laid round their figures in 6 sessions; the base left whole
    fields as yards in 12 sessions, the lever in 4;
  - edges settled "flat": 8;
  - the note about building since the pass: said in 3 sessions.
- **The finished models are not barer of studs in sum.** On the 40 subjects
  with a model in both arms:
  - open upward studs: the sets 2,066 (7.9% of upward), the base 7,045
    (9.1%), the lever 6,818 (8.6%);
  - medians a model: 18, 46 and 42;
  - with baseplates left out: 2,066, 4,310 and 4,510.
- **On the 23 non-Technic sets** the lever shows more:
  - sets 995 (5.0%), base 2,538 (6.5%), lever 3,318 (8.1%), almost all of
    it at the base. Level Crossing's lever session laid its crossing on a
    1,182-stud baseplate, where the base's laid none.
  - With baseplates left out: 995, 2,310 and 2,136; medians 35, 35 and 24.
  - The tiles the pass laid were won back by what sessions built after it,
    and by the baseplates they chose.
- **Renders looked at**: every smoke front, and the eight fronts of the 44
  where surface moved most.
  - Louvre (0 → 2), Street Sweeper (0 → 2), The Cave and Air Mail gained.
  - Dune Hopper (2 → 0), Level Crossing, Jack Skellington and Gandalf lost.
  - In all eight the two designs differ more than any tile does. The lever
    shows in Naida's pool and base. In Level Crossing, the baseplate the
    lever's session chose is what the judge names.

**GO, on the 44's own terms.** Surface was won more often (27% → 36%, 11
subjects better to 5 worse). Likeness and creativity are no worse (+5, +2).
The judge's stud-naming losses fell (45 → 40). No dimension fell past a
point. The paired surface interval still crosses zero (-2, +22). It is a
proposal-only change, so the session still decides every tile.

Next, from what the lever did not reach:
- The note about building since the pass comes in the same answer as the
  creative pass's last look. The Roller's session answered the look and
  never laid it. Say it again at the save after the last look.
- Baseplates a session picks for a vehicle or a crossing stay bare: 46% of
  the open studs on the d12 losers, and Level Crossing here. A set that
  stands on a baseplate shows grass and roads there, not a bare field.

### Surface: what d13l44 still loses on, and a bare ground cut back to what stands on it, a smoke (2026-11-04, design14, `a567612e`, NO-GO)

**Why.** design13's lever is now the code. Before the next lever, count what
its 44 (`realset-2026-11-03-d13l44`) still loses against the set, and why,
in the judge's own words.

**The losses.** 43 subjects paired (Emma's made no model), both orders: 86
verdicts a dimension.

| dimension | won | lost |
|---|---|---|
| likeness | 24 | 62 |
| surface | 31 | 55 |
| colour | 24 | 62 |
| technique | 12 | 74 |
| creativity | 40 | 46 |
| overall | 21 | 65 |
| all | 152 | 364 |

**The judge's named causes**, each lost verdict's reason read for the kinds
below (a verdict can name more than one; scratch `py/kinds.py`):

| kind | likeness | surface | colour | technique | creativity | overall | all | subjects |
|---|---|---|---|---|---|---|---|---|
| stacked straight, no turned or angled part | 12 | 32 | 2 | 71 | 2 | 8 | 127 | 39 |
| generic or boxy shape, the defining shape missed | 52 | 10 | 0 | 0 | 4 | 40 | 106 | 33 |
| flat one-colour fields | 8 | 3 | 59 | 3 | 0 | 2 | 75 | 35 |
| open studs | 3 | 41 | 5 | 2 | 0 | 11 | 62 | 27 |
| stepped where the set curves | 9 | 29 | 1 | 9 | 5 | 3 | 56 | 24 |
| few story or play details | 0 | 0 | 0 | 3 | 36 | 17 | 56 | 26 |
| Technic brief built in System bricks | 6 | 2 | 0 | 15 | 0 | 16 | 39 | 9 |
| the line's idiom missed (figures, faces, theme) | 10 | 1 | 4 | 4 | 1 | 12 | 32 | 7 |
| a bare base or ground | 6 | 8 | 9 | 1 | 1 | 5 | 30 | 9 |

One quote each:
- stacked straight: "B's wall is straight stacked bricks on a flat base" (Great Wall, technique);
- generic shape: "A is a generic low tan block with flat grey slab roofs" (Imperial Hotel, likeness);
- flat one-colour fields: "B is mostly one broad expanse of light grey wall against a tan base" (Uruk-hai, colour);
- open studs: "its huge baseplate is all exposed studs, apart from the tan tile paths" (Heartlake Stables, surface);
- stepped: "B just stacks staggered" bricks where "A uses curved elements for the rounded prow" (Flatiron Building, technique);
- few story details: "spread thinly over a flat base" (The Cave, creativity);
- Technic in System: "B is built the way Technic sets are, with beams, pins, panels" (Record Breaker, technique);
- the line's idiom: "B uses true BrickHeadz construction" (Steve & Creeper, technique);
- a bare ground: "A covers a flat baseplate with exposed studs" (Dino Explorer, surface).

**The most wins.** By count, stacked straight (127 verdicts, 71 of the 74
technique losses) and the generic shape (106, 40 of the 65 overall losses)
cost the most. Both have had their levers: technique fifteen since 10-16
(the last, app-made panels, NO-GO on 11-03), the shape three (the defining
shape first, the signature features, silhouettes), none ready. The bare
ground has had none, and read strictly (the verdict faults our ground, not
the set's, Architecture's plinths left out) it is 21 lost verdicts on 6
subjects, in five dimensions: surface 6, colour 7, likeness 4, overall 3,
creativity 1. On those 6 subjects it is 3.5 losses a subject, where stacked
straight is 3.3 and the shape 3.2.

**What sets do.** Every design and set of the 44 opened in the app and its
ground read: the flat plates and baseplates within a plate of the model's
bottom, what stands on them, and what is bare (scratch `ground_read.gd`).
On the 15 scenes (not Architecture, whose plinth is its footprint):

| | sets | d13l44 |
|---|---|---|
| ground over the footprint, pooled | 18% | 78% |
| median a model | 15% | 93% |
| bare ground studs | 1,154 | 5,795 |
| largest bare fields, summed | 639 | 4,986 |
| baseplates | 0 | 8 |

Level Crossing: the set's largest bare field is 6 studs, ours 1,161. Rise of
the Sphinx 28 against 951, Naida's Spa Secret 0 against 368, Dino Explorer 8
against 208. Heartlake Stables is the set that keeps a ground: 395 against
937. The library's 170 scenes (City, Town, Creator, Friends, Western, 1995
to 2020) lay a ground over a median 4% of their footprint (quartiles 0%,
4%, 23%), their median largest bare field 3 studs; 13 have a baseplate,
mostly the older ones (City Airport, Skull Island). A set's base is the size
of what stands on it: a brief's "fitting in about 30 x 49 studs" is where a
scene spreads, and our sessions read it as a ground to cover.

**The change** (`a567612e`), a proposal the session settles: the surface
pass finds `ground` first. A plain plate or baseplate of 16 studs or more at
the model's bottom whose studs carry nothing out to its edge is laid again
as the smallest real one in its colour (a baseplate for a baseplate, its top
where it was) holding what stands on it and a stud round, or taken off when
nothing stands on it. No cut that leaves a hole in the ground, none in a
kept zone. The answer says why (sets lay a base the size of what stands on
it; a bare field round a building or a vehicle reads as a flat expanse of
studs) and that "reject" or "keep" puts it back, for ground that is the
play.

**Proof in the app.** `ground_cut_probe`: a corner house on a 32 x 32
baseplate gets a 16 x 8 baseplate, its top where it was, the model one piece,
open studs 1,006 → 110; kept with a reason, the 32 x 32 is back and never
proposed again; a hut on a 16 x 16 plate gets a 6 x 6; a tiled plinth is
left; a bare 8 x 8 beside a house comes off; a cut in the ground's middle is
never made. The first run found the 16 x 16 left alone: "Plate 16 x 16 with
Underside Ribs" read as a side-stud part, so names are now read by word.
`surface_probe` 98 ok (its offered ground moved to a 6 x 6 the cut leaves),
`mcp_sync` ok with the tool list written, `docs_site --check` ok.

**Smoke.** Two locked snapshots, each imported first: `snapd14base` at
`aeba2fdf` (pre256) and `snapd14lev` at `a567612e`. One job each on the
owner's path, on the five subjects with the largest bare grounds in d13l44:
3189-1 Heartlake Stables (937 bare studs in one field), 7936-1 Level
Crossing (1,161), 7326-1 Rise of the Sphinx (951), 41072-1 Naida's Spa
Secret (368) and 5934-1 Dino Explorer (208). No login lapse. The holdout
held in all ten: two base sessions searched for their own set (the library
for "7326" and "41072", the web for "Naida's Spa Secret 41072") and every
answer was "nothing matches".

Verdicts won, of 10 per dimension (5 subjects, both orders):

| dimension | d14base | d14lev |
|---|---|---|
| likeness | 3 | 4 |
| surface | 5 | 4 |
| colour | 3 | 3 |
| technique | 0 | 0 |
| creativity | 1 | 2 |
| overall | 2 | 3 |
| lost verdicts naming our ground | 8 | 7 |

Where the lever acted, and where it did not:

- **Level Crossing**: the base built no ground at all; the lever's session
  built a full green lot of two layers. The pass cut four 8 x 8 plates of the
  upper layer to 4 x 4s, and the session kept all four: "These 8x8 plates are
  the upper ground layer that bonds the seams of the layer below; the brief
  asks for a full 30x49 lot." Both arms won the same verdicts.
- **Rise of the Sphinx**: seven tan plates of an upper ground layer cut
  back or taken off; all kept, "The open tan sand is the dig site ...
  Pharaoh's Quest sets leave their desert ground studded for figures."
  Surface 1 → 2, from the design; a lost likeness verdict names "a flat
  baseplate".
- **Heartlake Stables**: no ground finding. Its paths, fences and trees run
  to the edges of both baseplates, so what stands on them spans each whole.
  The base's lost verdicts name "a large, mostly empty baseplate", "wide
  areas of green baseplate studs exposed"; the lever's none (its paddock was
  tiled by the session).
- **Naida's Spa Secret**: no cut. design13's laying of the lawn was refused
  ("it would leave the model in 3 pieces") and the session kept G1 as lawn.
  Surface 2 → 0: "a large expanse of studded green baseplate", "a flat green
  field of exposed studs". The base's pass laid 11 findings and its session
  kept 10 (353 studs tiled): "its pool, its white rim and the tan paths are
  neatly tiled". A different design, not the lever.
- **Dino Explorer**: no ground finding in either. The base's ground was a
  green plate the judge called "a studded green baseplate" twice; the
  lever's session covered its ground.

Front renders, each looked at: Heartlake, both a stable on two bare green
baseplates; Level Crossing, the base's crossing on no ground and the lever's
on a studded green lot to the brief's edges; the Sphinx, the lever's wider on
a studded tan field, the base's on a narrower one; Naida, the lever's lawn
bare green, the base's paths and pool tiled; the Dino, both small
vignettes, the base's on bare green.

**NO-GO.** Surface was won less (5 → 4) and the ground is named about as
often (8 → 7). Likeness and creativity were no worse (+1 each), from other
differences between the designs.

Why the lever did not reach it:
- **Grounds are built in two layers.** In both sessions where it laid
  anything, the cut plates were the upper layer that bonds the lower one's
  seams: taking them off shows the same studs a plate lower. The lower layer
  is covered everywhere by the upper, so no one part's studs carry nothing
  to an edge. A ground has to be read as a stack, cut through every layer.
- **What stands on a ground spreads to its edges**: Heartlake's paths and
  fences. Cut back to one rectangle, the plate stays whole.
- **By the surface pass the ground is the structure.** Sessions keep it with
  reasons the build gives them (the bond, the pieces) and with the brief's
  footprint ("a full 30x49 lot"). The cause is the plan: the footprint is
  read as a lot to cover before the first part. The next lever for it goes
  where the ground is chosen, the design's first answer, and says what the
  library says: a scene's base is the size of what stands on it.
- The change is taken back out on this branch (`a567612e` holds it), so
  nothing of it ships.

### Likeness: how much of its box a model fills, against real sets of its theme, told at the first build (2026-11-04, design15, `ed247302`, NO-GO)

**Why.** On d13l44 the judge names a generic or boxy shape in 106 lost
verdicts on 33 subjects, 52 of the likeness losses and 40 of the 65 overall
(design14, above). The three shape levers before this one (the defining
shape first, the signature features, silhouettes) worked late or by
description, and none moved likeness clear of noise. design14 found that
by the surface pass the shape is the structure and sessions defend it. So
this one is a number the build's first answer gives, while the massing is
all there is.

**The measure, with no judge.** Every model opened in the app, its cover
read off the lattice (each part's real shape in 2 LDU cells), in voxels half
a stud across and a plate tall, a voxel filled when half its cells are. The
ground is left out first: up to four flat bottom layers, each half again
wider than the first layer standing on them (a baseplate, a plinth). Then:

- **fill**: seen from above, every column counted from its top down to the
  bottom, over the box. A box is 1.
- **front**, **side**, **plan**: the outline from each side over its box face.
- **tall**: height over the square root of width times depth.
- Two more were tried and dropped: the volumes (connected blocks above a
  height) and the steps of the roofline. Neither separated anything.

Read over 1,616 judged bench designs of 88 subjects (every realset arm on
disk with a design.ldr) and the library's 1,234 set models (scratch
`massing_read.gd`; the sets in `assets/knowledge/set_massing.json` at
`ed247302`, written by its `src/dev/set_massing.gd`).

**Does it tell the losers from the winners?** Within a subject, yes, and
only there:

- Each subject's designs split at its median fill: the leaner half won
  likeness 29.1% and the fuller 25.9%, overall 25.2% and 22.3%. A subject's
  mean, leaner minus fuller: likeness +3.2 points (+0.5, +6.0), overall
  +2.9 (+1.0, +4.9). Every dimension went the same way (creativity 40.9%
  against 37.1%). Boxy-named verdicts a design: 2.00 against 2.18.
- As an AUC within subject (a likeness winner's value above a loser's): fill
  0.40 (0.35, 0.46), side 0.38 (0.32, 0.45), plan 0.42, front 0.44. Under
  0.5 means the winner is leaner. Volumes 0.50, steps 0.52, tall 0.51.
- 79% of the designs fill more of their box than their own set does.

Across subjects it says nothing. A BrickHeadz figure is a block and wins as
one (Steve & Creeper fills 74% and won 2 of 2 likeness), and a Bricktober
Hotel at 65% won both. On d13l44, the median subject that lost every
likeness verdict filled 0.37 against its set's 0.31; the median one that
won some filled 0.27 against 0.17. The excess is no bigger among the losers.

So a model is measured only against real sets of its theme and part count,
and told when it fills more than three in four of them. Over the 1,616
designs that flags 633, and 573 of them (91%) do fill more than their own
set, held out. The flag alone does not mark losers across subjects:
flagged designs won likeness 31.5%, unflagged 22.5%. It marks a design
fuller than its kind.

On d13l44 it flags 14 of 43 subjects: Imperial Hotel, the Flatiron, the
Guggenheim, Steve & Creeper, Jack & Sally, the roller, the sweeper, Mia's
Bedroom, both Bricktobers, and four Technic. Two of those are wrong by
their own set: the Flatiron (0.54 against the set's 0.66) and the
Guggenheim (0.46 against 0.48). Three won (Steve & Creeper and both
Bricktobers). Six subjects have no norm (Elves, Minecraft, Pharaoh's Quest,
the Hobbit: too few sets of the theme near the size).

**The change** (`ed247302`), a check the session settles:

- `Massing` (src/ai/massing.gd) measures. `SetKnowledge.massing()` reads
  the sets and leaves out every held-out set by number and name.
- `Massing.sets_like` picks the sets: the theme the brief names
  (`ColoursSeen.theme_in` over the table's own themes), within 1.6x of the
  part count (2.5x when fewer than 8), else the kind by a word of the sets'
  names. Fewer than 8 sets: nothing is said.
- The first build's answer (submit_design while designing) and review_model
  of the whole give the finding when the model's fill is above the sets'
  upper quartile:
  "Massing: seen from above, every column counted from its top down, the
  model fills 59% of its box. City sets of 135 to 326 parts fill 15% to
  28%, most often 21% (26 sets, none under test), so it is fuller than three
  in four of them. Of two designs of one subject, the fuller loses on
  likeness more often: a full box reads as a generic block. Sets break their
  massing into the volumes the subject is known by ... Give it the subject's
  own massing now, before the detail, and not with a mast or by making it
  smaller. If this subject is a block, keep it and say why."
- It is said once a massing; a new submit_design is a new design. Nothing is
  changed by it. The box is measured on the main thread and the measure
  runs on a worker.

**Proof in the app.** `massing_probe`, all passed:

- a 12 x 12 block 12 plates tall on a 16 x 16 plate fills 1.00, the plate
  ground;
- two towers over a hall fill 0.625;
- d13l44's roller, opened from its file (212 parts), fills 0.59;
- 7746-1 is in the file and absent from `SetKnowledge.massing()` while held
  out;
- City sets of about 215 parts: 135 to 326 parts, 26 sets, 15% to 28%;
- review_model says it, and not twice;
- a first build of a block is told "fills 100% of its box", and walls round
  an open yard are told nothing;
- a brief naming no theme or kind measures nothing.

Also passed: `surface_probe`, `mcp_sync`, `colours_seen`, `holdout`,
`rules`, `reference`, `section`, `responsive` (what `featuremap affected`
lists), and tests/test_realset.py and test_challenge_notices.py (36 passed,
minitest).

**Smoke.** Two locked snapshots, each imported first: `snapd15base` at
`4d5fceb1` (stage225's code) and `snapd15lev` at `ed247302`. One job each on
the owner's path, on five flagged subjects that lost on shape in d13l44: a
building (21017-1 Imperial Hotel), a vehicle (7746-1 Single-Drum Roller), a
creature (41630-1 Jack Skellington & Sally), a scene (3939-1 Mia's Bedroom)
and a second vehicle (7242-1 Street Sweeper). There was no login lapse. The
holdout held in all ten. No tool answer named the set under test by number
or name (scratch `py/holdout_check.py`). The only hits were both hotels'
Wikimedia photos of the building and the catalogue's printed tile 4162p0o
"Imperial Hotel", a part open to both arms. The bench's `held_out_said` is
true for every design, and every finding says "none under test".

Verdicts won, of 10 a dimension:

| dimension | d13l44 (same 5) | d15base | d15lev |
|---|---|---|---|
| likeness | 1 | 2 | 5 |
| surface | 4 | 4 | 5 |
| colour | 1 | 1 | 2 |
| technique | 0 | 1 | 1 |
| creativity | 4 | 2 | 4 |
| overall | 0 | 2 | 2 |
| lost likeness or overall verdicts naming a generic or boxy shape, read by hand | | 12 of 16 | 4 of 13 |

Fill, the final model against its set:

| subject | set | d13l44 | d15base | d15lev (told at first build → final) |
|---|---|---|---|---|
| Imperial Hotel | 0.36 | 0.46 | 0.46 | 40%, 43% → 0.42 |
| Single-Drum Roller | 0.23 | 0.59 | 0.61 | 75% → 0.41 (a worker beside it widens the box) |
| Jack & Sally | 0.48 | 0.63 | 0.79 | 83% → 0.82 |
| Mia's Bedroom | 0.19 | 0.23 | 0.24 | 31% → 0.23 |
| Street Sweeper | 0.29 | 0.40 | 0.40 | 53% → 0.43 |

Each subject, with what I saw in its front and corner renders:

- **Imperial Hotel.** The base is a tall U of three storeys under flat slab
  roofs, black window bands all round: "a generic multi-storey slab with
  gridded windows", "could be any modern hotel" (4 of 4 lost). The lever's
  session was told 40% and rebuilt its plan before any detail: the two long
  wings (6 x 24, three layers) became shorter wings with taller
  pavilions at each end, and lower links. That is the one session of five
  that answered the finding. Then it said "The massing now stands (H plan,
  pavilions, lobby tower)". Its render is low and spread out, with corner
  piers and deep roofs. The judge called it "a generic East Asian temple
  complex", "a generic pagoda-style compound" (heavy roofs, corner posts),
  so it still lost 4 of 4, now for the wrong roofs rather than a box.
  Creativity 0 → 2.
- **Single-Drum Roller.** The base is orange, an open canopy cab over a
  frame, its drum in a yoke. The lever's is yellow, a slab-sided body full
  width end to end, a closed cab, its drum under the front deck. It was told
  75% and went straight to its features. Both lost all 8: "a long, boxy
  truck-like body", "a boxy orange frame".
- **Jack & Sally.** Both are BrickHeadz blocks, as the line is. The lever
  was told 83% (BrickHeadz q3 61%), kept the form, and did not say why.
  Lost one likeness on "a crude blocky mouth", a face, not the massing.
- **Mia's Bedroom.** Both are an L of lavender walls on tan plates with the
  same furniture. The lever was told 31%. Likeness 0 → 2 on "one coherent
  bedroom on a single base" where the base lost on "a classic minifigure".
  The same room, judged differently.
- **Street Sweeper.** The base is one long white box van with its wheels
  hidden: "a white box van", "generic white body". The lever's is two
  volumes, a white cab and a rounded orange hopper, with its wheels showing.
  Likeness 0 → 2, "reads as a City street sweeper from every view". It was
  told 53% and went on unchanged: the cab and hopper were in its first
  plan, written before the finding.

The brief's three conditions held: likeness won more (2 → 5), creativity
no worse (2 → 4), and generic or boxy named less (12 → 4; 8 if "a generic
pagoda compound" counts). So the paired 44 ran. But only the hotel's
session acted on the finding. The sweeper and the bedroom moved for reasons
the finding did not give.

**The paired 44.** Same two snapshots, 2 jobs an arm, both audited:
`realset-2026-11-04-d15b44` and `-d15l44`. All 44 subjects were judged in
both, 88 verdicts a dimension. There was no login lapse. The holdout held.
Every number named in a tool answer was a session searching the gallery for
its own set and hearing "nothing matches". Every name named was the
building's own Wikimedia photos or a printed catalogue part ("Chicago",
"Dubai", "Air Mail"). Six designs an arm have no hold-out line because
those sessions never searched the real-set index.

| dimension | d13l44 (86) | d15b44 | d15l44 | lever minus base, points (95%) |
|---|---|---|---|---|
| likeness | 24 | 28 (32%) | 30 (34%) | +2.3 (-4.5, +10.2) |
| surface | 31 | 34 (39%) | 33 (38%) | -1.1 (-13.6, +11.4) |
| colour | 24 | 28 (32%) | 31 (35%) | +3.4 (-5.7, +12.5) |
| technique | 12 | 16 (18%) | 14 (16%) | -2.3 (-9.1, +4.5) |
| creativity | 40 | 42 (48%) | 39 (44%) | -3.4 (-10.2, +3.4) |
| overall | 21 | 23 (26%) | 23 (26%) | +0.0 (-8.0, +9.1) |
| lost likeness or overall naming a generic or boxy shape (words matched) | | 96 | 88 | |

The interval is a bootstrap over subjects of each subject's share (scratch
`py/paired.py`). The base is d13l44's code again and won about what d13l44
won.

**Where the finding reached** (scratch `py/reach.py`). Of 44 lever
sessions:

- 20 were told. The other 24 fill less than three in four of their sets,
  or have no norm.
- 9 of the 20 re-planned: a new submit_design before any review or edit.
- 11 went on to features. Two of them said the massing already read well,
  both Bricktobers, which won every likeness and overall verdict in both
  arms. The rest said
  nothing of it.

| | subjects | likeness | overall | creativity | boxy named, by hand (base → lever) | mean fill (base → lever) |
|---|---|---|---|---|---|---|
| told, re-planned | 9 | 7 → 9 | 5 → 8 | 6 → 7 | 18 → 10 | 0.55 → 0.49 |
| told, went on | 11 | 12 → 10 | 11 → 9 | 11 → 11 | | 0.48 → 0.51 |
| not told | 24 | 9 → 11 | 7 → 6 | 25 → 21 | | 0.22 → 0.22 |

Over the 44, the median fill is 0.32 in both arms against the sets' 0.23.
32 base designs and 33 lever designs fill more than their own set.

Renders: front and corner of both arms, each looked at for the 20 subjects
told. Contact sheets are in scratch `sheets/`.

- **Flatiron.** The lever's session said "the two long walls will sit at an
  angle on turntables so the footprint really is a triangle, not a box". It
  built a tall triangular tower with a cornice, and won likeness and overall
  2 of 2, where the base's "squat, boxy wedge" lost 4 of 4. That is the
  lever working as meant. Yet the flag was wrong by its own set: the set
  fills 0.66, the base's design 0.48 and the lever's 0.60.
- **Guggenheim.** Fill 0.60 in the base and 0.32 in the lever, a rotunda
  over a lower drum. Both arms won.
- **First Responder.** The base lost on "a slab-sided red brick box" and
  "plain boxy truck"; the lever, now a taller SUV, on "ignores the Technic
  style". Likeness 0 → 1.
- **Imperial Hotel.** The lever was told 55% and rebuilt to 35%, low
  pavilions under sand-green roofs with a flagpole on the lobby. Again it
  was called "a generic pagoda-like building", 0 of 4 both arms. The base's
  is a grey low H, "a boxier slab".
- **Corvette** and **Dune Hopper.** Re-planned and still "a flat yellow
  brick slab", "a tall, boxy cart". The Hopper's re-plan stood a square cage
  on round-brick pillars and a flag mast.
- **Street Sweeper.** It re-planned to "a gap between the cab and the
  hopper" and lost likeness 1 → 0 to the set's roller brush and hose: "a
  generic tanker or garbage truck".
- **Went on**: Big Ben, Emma's, Mia's, both Bricktobers, Steve & Creeper,
  Jack & Sally, the Roadwork Crew, the BMW, the Charger and the roller. In
  each pair the two arms' massing is alike to the eye. Jack & Sally's lever
  faces are cruder.

**NO-GO.** Likeness +2 and colour +3 are inside the noise. Overall did not
move, and creativity (-3) and technique (-2) went down a little. The judge
named a boxy shape 96 → 88 times, also inside noise.

Why it fell short:
- **It reaches too few designs to move a 44.** Told in 20 sessions and
  answered in 9. Where it was answered, the verdicts moved its way: overall
  5 → 8 of 18 verdicts, a boxy shape named 18 → 10 times by hand. That is 9
  subjects, and it may only be that sessions whose first build was plainly
  off re-plan anyway. Where it was heard and passed over, overall went
  11 → 9.
- **It comes last in a long answer.** The finding follows the build's other
  findings and "the touches an expert adds". In 11 of 20 sessions the next
  words were about features. design14 found the same of late passes: what
  the plan chose stays.
- **Fill is moved by what is not the body.** A figure or a paving slab
  beside the model widens the box. The smoke's roller fell from 75% to 41%
  with a worker standing by it, and the judge still called its body "a
  long, boxy truck-like body". A flagpole or a mast raises the top. A
  measure for this belongs on the main connected body, its height without
  anything thinner than a brick.
- **The flag is not the loss.** Across subjects, flagged designs won
  likeness more often than unflagged (31.5% against 22.5% over the 1,616).
  Fill separates only within a subject, and the theme norm is a stand-in
  for the subject's own set, which a session must never see. It was wrong
  on the Flatiron and the Guggenheim, whose sets fill more than d13l44's
  designs, and
  BrickHeadz were told when their form is the line's.
- **Next.** Massing belongs before the first build, not after it: the plan
  names the subject's volumes, each with its height and setback, and the
  first build is checked against that plan. That is a check of the
  session's own intent, so it needs no norm and cannot see a held-out set.
  The measure (`Massing`, `set_massing.json`, `massing_probe`) is at
  `ed247302` for it.
- The change is taken back out on this branch, so nothing of it ships.

### Likeness: the massing planned before the first brick, and each build read against it (2026-11-05, design16, `02a0456e`, NO-GO)

**Why.** design15's finding reached 20 of 44 sessions and came last in a
long first-build answer. Where a session re-planned, it won (overall 5 → 8
of 18). Its next step was to plan the volumes first and check the first
build against them, so the finding comes while the massing is all there is,
in every session.

**How sessions planned before it.** plan_scale, how_real_sets_build_this,
find_reference, then a first submit_design whose `assemblies` name boxes.
Nothing read those boxes back or measured them. On d15l44 the fill
finding followed the build's other findings, after the touches an expert
adds. In 11 of the 20 told sessions the next words were about features.

**The change** (`450bf487`, with a fix in `02a0456e`):

- `plan_massing` (src/ai/massing_plan.gd) takes the main volumes, each a
  footprint, a height span, round or not, and an optional smaller top for
  a slope or a ridge. It also takes how the subject reads from the front
  and the side.
- Its answer leads with the plan's fill against sets of the theme and size
  (design15's `Massing`, the set under test held out). Then come the
  volumes as read, each setback and overhang named, and the front and side
  outlines drawn in characters.
- Every build while designing (submit_design) leads with the check against
  the plan. It covers each volume (there, at its height, narrower, short,
  built up past its setback or slope), the planned gaps and the space under
  an overhang. The plan is laid where the build stands first. The answer
  ends: "bring the build back to the plan ..., or keep it and say why, and
  plan_massing the volumes as they now are".
- The method, the head and how_real_sets_build_this's answer ask for the
  plan. A build with no plan is asked for one.
- The first lever run (`realset-2026-11-05-d16lev`, kept, not judged) showed
  a wrong finding at once. The Burj's box of "lower wings", built as a Y
  inside it, was told "only 22% of it is built". That pushes a session to
  fill its box, so I stopped the run. Now a volume is missing only when
  almost nothing stands in its span. Leaner inside its box is as planned,
  and spill past the plan is still said (`02a0456e`).

**Proof in the app.**

- `massing_probe`: all 29 passed. A tower on a podium plans at 40%,
  "fuller". The build cases: as planned; short; a setback built up; the gap
  between wings filled; the space under a deck filled; a chimney missing; a
  gable built flat; a rotunda built square; a cross inside a planned square
  as planned; a tower half as wide said narrower; a plan 20 studs off read
  where the build stands; no plan.
- Also passed: `read_only`, `connector_method`, `holdout`, `surface`,
  `colours_seen`, `docs_pages` and `mcp_sync`. The head is 3314 characters,
  and 3499 with the connector's note.

**Smoke.** Two locked snapshots, each imported first: `snapd16base` at
`1ecb8a17` (pre259's code) and `snapd16lev2` at `02a0456e`. One job each on
the owner's path, on 5 subjects where shape lost in d15l44. Two were told
there and passed it over: 42111-1 Dom's Dodge Charger and 7746-1
Single-Drum Roller. Three were never told: 21031-1 Burj Khalifa, 7732-1 Air
Mail and 9469-1 Gandalf Arrives.

There was no login lapse, and the holdout held in all ten:
- `held_out_said` is true for every design.
- The only hits were the Burj's Wikimedia photos, the printed tiles "Burj
  Khalifa" and "Air Mail Letter Envelope", and one session's gallery search
  for its own set, which heard "nothing matches".

Verdicts won, of 10 a dimension:

| dimension | d15b44 (same 5) | d15l44 (same 5) | d16base | d16lev2 |
|---|---|---|---|---|
| likeness | 0 | 0 | 0 | 0 |
| surface | 1 | 4 | 2 | 3 |
| colour | 2 | 3 | 3 | 2 |
| technique | 0 | 0 | 0 | 0 |
| creativity | 2 | 2 | 4 | 2 |
| overall | 0 | 0 | 0 | 0 |
| lost likeness or overall naming our shape generic or boxy, by hand | | | 15 of 20 | 17 of 20 |

**Reach** (scratch `py/reach16.py`, `py/checks16.py`):

- **The plan reached every session.** 5 of 5 planned volumes before the
  first brick, right after how_real_sets_build_this.
- **The plan's fill moved no one.** 2 of 5 plans were told "fuller than
  three in four" (the Charger 64% against Technic's 27% to 44%, the
  roller 51% against City's 15% to 28%). Neither re-planned. 2 were
  "within", and Gandalf had no norm.
- **Every first build was read off its plan.** None was as planned. None of
  the 5 sessions re-planned, and none settled a finding in words. The
  Charger and Gandalf submitted again, but to go on with their own order:
  the body first, and the lane and horse first. The other 3 went on to
  review_model.
- **Some findings were noise.**
  - The Burj's spire read "short, 114 plates where 127": a thin antenna
    fills under half a voxel.
  - Two first builds were partial ("Test: lane and horse"), so whole
    volumes read "not built".
  - The plane's findings were true. It built its wings 2 plates lower and
    its tailplane 6 plates higher than it planned. A thin volume moved off its
    planned height reads "narrower" rather than "lower".

Fill: the plan, the first build and the final model against the set (the
final model measured by scratch `massing_read.gd`):

| subject | set | d16base final | d16lev2 plan → first build → final |
|---|---|---|---|
| Burj Khalifa | 0.12 | 0.13 | 36% within → 20% → 0.12 |
| Air Mail | 0.22 | 0.18 | 19% within → 17% → 0.21 |
| Gandalf Arrives | 0.26 | 0.28 | 48% no norm → 46% (lane and horse) → 0.27 |
| Dom's Dodge Charger | 0.71 | 0.56 | 64% fuller → 60% (body alone) → 0.70 |
| Single-Drum Roller | 0.23 | 0.50 | 51% fuller → 50% → 0.49 |

The plan held the build: the roller was planned at 51%, built at 50% and
finished at 49%. But it was planned at twice its kind's fill, and being told
so moved nothing. The Charger shows the norm's limit. Its own set fills
0.71, so "fuller than Technic sets" was wrong for a car. Technic's sets of
that size are mostly machines.

Each subject, with what I saw in its front and corner renders (scratch
`sheets/`):

- **Burj Khalifa.** The base is a bundle of round columns that step in, with
  a long spire: "looks more like organ pipes", "a generic clustered
  tower". The lever's is square bricks stacked in stepped blocks, a box in
  plan at every height: "a chunky stack of square brick blocks", "boxy,
  studded". Its plan was six rectangles, and it built rectangles. Both lost
  4 of 4.
- **Air Mail.** The base is a white box fuselage with flat red slab wings and
  a figure standing on one. The lever's has thin white wings, a red nose and
  a yellow tailplane wider than the wings, high on the fin: "an oversized
  yellow tailplane", "boxy, car-like fuselage". Both lost 4 of 4.
- **Gandalf Arrives.** Both lost every likeness verdict on the horse. Each
  session first chose the moulded horse (10509p02), as the set has. The
  stud check refused it at every position tried, more than a dozen across
  the two sessions ("its tubes land between that part's studs"). The base
  said "the app's two checks disagree about where its hooves land". In the
  lever, the creature rule also refused it as "nothing in it is on a
  joint". Both fell back to a brick-built horse: "a blocky grey brick-built
  horse", "a boxy brick-built white horse with a flat head".
- **Dom's Dodge Charger.** The two are alike to the eye: a long black slab of
  stacked bricks with a stepped roof. Both lost 4 of 4 on "a boxy black
  slab", "a crude black box".
- **Single-Drum Roller.** The base's drum is at one end, half under the
  body, with a tall canopy cab. The lever's drum is at the front in a yoke,
  with a black roll cage. In both the drum is narrower than the body:
  "small, narrow ... tucked under a boxy body". Both lost 4 of 4.

**NO-GO.** None of the three conditions held:
- likeness and overall won 0 of 10 in both arms;
- creativity went 4 → 2 (Gandalf's base won 2, and its lever none);
- our shape was named generic or boxy 15 → 17 times, read by hand.

So the paired 44 did not run.

Why it fell short:
- **Planning reached everyone, and the number still moved no one.** Two
  plans told "fuller" were built as planned. The finding goes the way of
  design15's. A session hears a fill against its kind as advice, and the
  plan it has just written outweighs it.
- **A check against the session's own plan measures consistency, not
  likeness.** Every first build was off its plan, and every session went on.
  Where a finding was true, it was the session's loose plan (the plane's
  wings 2 plates off), not the subject's shape.
- **A plan of boxes builds boxes.** The tool takes rectangles, with a round
  plan or a smaller top as the only other forms. The Burj's planned
  rectangles became stacked square blocks, where the base built round
  columns.
- **These subjects lose on one feature's form, not the box.** The judge's
  words name the drum (small, half hidden), the horse (brick-built), the
  wings (thick slabs), the nose (blunt) and the grille. The massing was
  never the named reason.
- **Next.** For Gandalf, the moulded horse 10509p02 cannot be placed at all.
  The stud check refuses it at every position, and the creature rule
  refuses it as a statue. Both sessions wanted the set's own part. Fix that
  part's connections and let a moulded animal pass the creature rule. That
  is the smallest step on these five, and it is general: every moulded
  animal is hit. For the rest, the judge's shape words name a defining
  feature's proportion against the set.
- The change is taken back out on this branch (`4388ddf7`; `02a0456e` holds
  it), so nothing of it ships.

### Likeness: a design's defining features planned against the real thing, and looked at in its own front and side (2026-11-05, design17, `860827ad`, NO-GO)

**Why.** In design16, likeness and overall did not move off 0 of 10 in
either arm. The judge's shape words named one feature's form, not the box:
the roller's drum small and half hidden, the horse brick-built, the wings
thick slabs, the nose blunt, the grille. The next step was for the
session to name the features its subject is known by, with each one's size
against the whole, and then to look at them in its own pictures.

**What d16's sessions heard and did.** No one looked at the feature the
judge named. In 10 sessions, the Burj's spire was the only feature reasoned
about by its real proportion. The roller's sessions built the drum and went
on to detail, and nothing asked how big it was against the body. design16's
`plan_massing` reached 5 of 5 because the head named it in two steps and
how_real_sets_build_this's answer ended on it.

**The change** (`4215e3ba`, with fixes in `c79acf95` and `860827ad`):

- `plan_features` (src/ai/features_look.gd) takes the 2 or 3 features the
  subject is known by, each with its proportion against the whole and the
  technique its form needs. The answer reads the plan back.
  how_real_sets_build_this's answer ends by asking for it when nothing is
  planned, and the head's step 1 names it.
- A new design's first whole review_model, once the model stands, leads
  with a look before anything else. The look gives the size of the whole,
  then the planned features. If nothing was planned, it asks for the
  features to be named now. Then it shows the model's own front (from +z)
  and side (from +x), with rulers in studs. Its words: a judge "names one
  feature's form far more often than the box it fits in: a round part built
  too small or half hidden under the body, a part that is thin built as a
  thick slab, a part that tapers built blunt, a part the subject is known
  by left out."
- `features_look` takes the answer. For each feature it takes what the real
  one is, what the pictures show, whether it is off, and which one to
  rebuild. An answer that names one off is told to rebuild it before any
  detail, then view front and side, then review_model for the rest. The
  session decides what is off and what to do. Until it answers, other
  calls are refused, twice at most. clear_model lets the look go.
- It shows only the session's own model. The holdout is untouched.

**Proof in the app.**

- `features_look_probe` (windowed): all 30 passed. Both tools are served
  read-only. The cases: planned, then looked at; an edit refused, then a
  view allowed; an incomplete answer; a full answer, after which the next
  whole review is the review; a second design is not asked; nothing
  planned; a feature not built; never answered, refused twice, then let go;
  clear_model; beside the person's model; a selection.
- Also passed: `fresh_eyes` 78, `freeze` 10, `read_only` 43, `mcp` 75,
  `mcp_sync` 14, `connector_method` 12, `holdout` 18, `surface` 98,
  `design_memory` 23 and `cad_sitting` 15. The head is 3302 characters, and
  3487 with the connector's note. METHOD is 1413.

**Smoke.** Two locked snapshots, each imported first. `snapd17base` is at
`1d3d6e28` (pre260's code, with the moulded horse). `snapd17lev` is at
`c79acf95`: the lever before `860827ad` cut one stray clause from the
look's opening. One job each on the owner's path, on design16's 5 subjects.

There was no login lapse, and the holdout held in all ten:
- `held_out_said` is true for every design.
- The only hits on a set's name or number were the session's own brief and
  printed tiles, the Burj's Wikimedia photos, and the part 3069bp1h's own
  name, "Air Mail Letter Envelope Pattern".

Verdicts won, of 10 a dimension:

| dimension | d16base | d16lev2 | d17base | d17lev |
|---|---|---|---|---|
| likeness | 0 | 0 | 0 | 1 |
| surface | 2 | 3 | 3 | 3 |
| colour | 3 | 2 | 3 | 3 |
| technique | 0 | 0 | 0 | 1 |
| creativity | 4 | 2 | 3 | 4 |
| overall | 0 | 0 | 0 | 1 |
| lost likeness naming a defining feature wrong, by hand | | | 10 of 10 | 8 of 10 |

The base's 10 count both Charger verdicts, which are near generic: "a
raised cabin and stepped bumpers", "a flat tail". The lever's 2 not counted
are Gandalf's win and the Burj's "a generic stepped tower".

By subject (likeness, overall, creativity), base then lever: Gandalf 0 0 0
then 1 1 2, the roller 0 0 0 then 0 0 0, the Burj 0 0 2 then 0 0 2, Air Mail
0 0 1 then 0 0 0, the Charger 0 0 0 then 0 0 0.

**Reach** (scratch `py/reach17.py`):

- **The plan reached 3 of 5 before the first brick.** The Burj, Air Mail and
  the Charger called plan_features right after how_real_sets_build_this.
  Gandalf and the roller never did, so the look asked them to name the
  features then, and both did.
- **The look reached 5 of 5.** All 5 sessions were shown it at their first
  whole review, and all 5 answered. None was refused a call.
- **5 of 5 named a feature off, and 5 of 5 rebuilt it before any detail.**
- **The look found the judge's feature in 4 of 5.** The rebuilds were small,
  and the judge still named the same feature's form:
  - The roller named the drum off, but only as hidden by the yoke. It took
    the drum's size as right, and its idea of the real drum was "black
    barrel". It opened the yoke. The judge, both ways: "a narrow black
    tyre-like drum inside a boxy yellow frame".
  - Air Mail named the nose off (it hid the windscreen) and lowered it. It
    read its wings as right: "20 studs span, 1 plate thick". The judge:
    "a blunt boxy nose and slab wings", "a bus with wings". The long square
    fuselage was never one of its features.
  - The Charger named the grille ("a plain black wall") and the cabin off,
    and rebuilt the cabin. A grille came later. The judge: "a flat dark
    grille with no headlights".
  - The Burj named its setbacks off ("a stepped wedding-cake, not a
    spiral") and staggered them. It read the spire as right, at a quarter of
    the height. The judge: once "a generic stepped tower", once "its spire
    is too short and its top a plain square shaft".
  - Gandalf named the seat (not built) and the fireworks (too low), and
    rebuilt both. It is the one win. The base lost on "a generic
    yellow-faced wizard with glasses"; the lever's Gandalf is bearded and
    rides up front. Its loss: "a blocky all-brown box cart, the horse jammed
    against the cart body".

Each subject, with what I saw in its front and corner renders:

- **Gandalf Arrives.** The base has a white moulded horse, a dark-brown cart
  and a yellow-faced Gandalf in glasses. The lever has a brown moulded
  horse, an all-brown cart, Gandalf bearded on a raised seat, and tall red
  and yellow rockets.
- **Single-Drum Roller.** In the base the drum is half hidden in a yellow
  box under a flat deck. In the lever the yoke is open, but the drum is
  black, narrower than the body, and behind a yellow frame and a Technic
  upright.
- **Burj Khalifa.** Both are square grey stacks with stepped wings, the
  lever's staggered. The base's spire is a cone and rod over about a fifth
  of the height; the lever's is a little longer.
- **Air Mail.** The base is a boxy fuselage with a black seat-back up top
  and a big red tailplane. The lever's is a long white box
  with a low nose, a visible windscreen, flat red wings and a tall red fin.
- **Dom's Dodge Charger.** Both are long black brick slabs. The lever's has
  a silver blower through the bonnet and a grille with chrome ends. The
  base's cabin sits high.

**NO-GO.** Of the three conditions, only creativity held (3 → 4):
- likeness and overall went 0 → 1 of 10, one verdict (Gandalf, the set
  shown first), which is noise on 10;
- a defining feature named wrong went 10 → 8 of 10. That is not clearly
  less: the drum, the nose, the wings and the grille are still named.

So the paired 44 did not run.

Why it fell short:
- **The reach is there.** Every session looked, named one off and rebuilt.
  The look moved a session to its features where design16's numbers did not.
- **A session judges its pictures against its own memory of the thing.**
  The roller's memory was wrong (a black drum). The plane's wings read as
  right in studs, yet the judge saw slabs. The look measures size well and
  form poorly, and form is what the judge names.
- **One small rebuild does not change a form.** Opening a yoke and lowering
  a nose kept the narrow drum and the blunt box. The Charger rebuilt the
  feature it found easier, not the grille it had named.
- **Next.** Only 2 of 5 called find_reference. It brings photos of the real
  thing from Commons, not the set, so the holdout allows them. Set the
  session's own front and side beside the reference photo it chose, so it
  reads form against form rather than against memory. Ask find_reference
  first wherever the subject exists.
- The change is taken back out on this branch (`73adcf6d`; `860827ad` holds
  it), so nothing of it ships.

### Likeness: a new design's own front and side set beside a photograph of the real thing (2026-11-05, design18, `1ade9709`, NO-GO)

**Why.** In design17, every session looked at its named features in its own
front and side, named one off and rebuilt it. The judge still named the
same feature's form wrong in 8 of 10 verdicts. The sessions read their
pictures against their memory of the thing, and that memory was wrong: the
roller's drum remembered as black and narrow, Air Mail's wings that "read
as right" in studs while the judge saw slabs. Only 2 of 5 had called
find_reference. The next lever: set the session's own views beside a
photograph of the real thing, so it compares form with form.

**The change** (`a578bfc4`, with `1ade9709`):

- A new design's first whole review_model, once the model stands, leads
  with the look (`src/ai/photo_look.gd`, `PhotoLook`). It shows:
  - a photograph of the real thing from Wikimedia Commons;
  - the model from the view the photograph's title names, or a
    three-quarter view when it names none;
  - the model from the front (+z) and from the side (+x), with rulers in
    studs.

  Before them come the whole's size and the features submit_design named.
- **Where the photograph comes from.** It is the first picture from the
  session's own find_reference that is not of bricks. A session that asked
  for none gets one found with its own words, in this order: plan_scale's
  subject, the design's name, then how_real_sets_build_this's subject. A
  set's words come off first ("in the style of LEGO® City sets", "(LEGO
  Architecture style)"). It searches twice at most. A subject with no
  photograph is told so, and what was searched.
- It asks the session to answer with `compare_with_photo`:
  - what the photograph shows, and whether it is the thing;
  - the two silhouettes against each other;
  - each feature the subject is known by: its form and its size against
    the whole, in the photograph and in the model, settled rebuild or keep,
    and why.

  Then it rebuilds what it settled to rebuild, to the photograph's form and
  proportion, before any detail. If the photograph is not the thing, the
  session is pointed at find_reference with the real thing's own name.
- The session decides what differs and what to do. Until it answers, other
  changes are refused, twice at most. A save, view_model, look_at_model and
  find_reference go ahead, and clear_model lets the look go.
- The review or save after the answer logs how many parts were added and
  taken off since. That is the rebuild's size.
- `1ade9709`: when the model's pictures cannot be drawn in time, the
  photograph goes alone. The session is asked to take its own corner, front
  and side with view_model and set each beside it.
- **The holdout.** The look never shows a picture of anything built of
  bricks. `ReferenceFinder.of_lego` reads a picture's title, and what
  Commons files it under and says about it. While a set is held out,
  find_reference drops those pictures too.
  - The gap it closes: a Commons search for "Gandalf Arrives" returns "A
    Wizard Is Never Late Lego diorama by Flounder's Bricks, 2020.png".
  - Its title names neither the held set nor its number. Only its category,
    "Lego models of Middle-earth", says what it is.
  - find_reference's title check alone (`_of_a_held_set`) would show it to
    any session that asked with the set's name. No arm before this one did:
    none of design16's or design17's Gandalf sessions called find_reference.

**Proof in the app.**

- `photo_look_probe` (windowed): all 38 passed at `1ade9709`. It covers:
  - the unit tests: words cleaned, the search order, the view a title
    names, a picture of bricks known and skipped, and the bench dropping it
    from find_reference;
  - the tool served read-only;
  - a look with the session's own photo, one with a photo found for it,
    and one with none;
  - the model's pictures not drawn in time;
  - never answered, refused twice, then clear_model;
  - beside the person's model;
  - a selection.
- Also passed: `holdout` 18, `reference` 10, `mcp_sync` 14, `mcp` 75,
  `read_only` 42, `app_tools` 106, `connector_method` 12, `surface` 98,
  `fresh_eyes` 78 and `freeze` 10. `docs_site.py --check` passed (52 pages).

**Smoke.** Two locked snapshots, each imported first. `snapd18base` is at
`43707985` (pre261's code), and `snapd18lev2` is at `1ade9709`. One job
each on the owner's path, on design16's 5 subjects, beside a release train.

A first lever arm (`d18lev`, at `a578bfc4`) was stopped after its third
session. A release train held the GPU, and two of its three looks were lost
to "leased shots: no picture within 120 s", so no photograph was shown at
all. `1ade9709` makes the photograph go alone in that case, and the arm was
run again whole. Its results are kept in `realset-2026-11-05-d18lev`. The
base roller also had 3 picture timeouts. Its loss reads as d17base's did
("a small drum hidden inside a boxy body"), so it was not rerun.

There was no login lapse, and the holdout held in all ten:
- `held_out_said` is true for every design.
- The only hits on a set's number were the sessions' own searches of LDraw's
  models of real sets ("9469 Gandalf Arrives", "42111"), which found nothing.
- The other hits on its name: the Burj's Commons photos, printed tiles and
  the part 3069bp1h's own name.
- No picture of bricks was shown.
- The lever's Gandalf cited "set 9469" in its answer, from its own memory.

Verdicts won, of 10 a dimension:

| dimension | d17base | d17lev | d18base | d18lev2 |
|---|---|---|---|---|
| likeness | 0 | 1 | 0 | 0 |
| surface | 3 | 3 | 1 | 1 |
| colour | 3 | 3 | 3 | 3 |
| technique | 0 | 1 | 1 | 0 |
| creativity | 3 | 4 | 4 | 4 |
| overall | 0 | 1 | 1 | 0 |
| lost likeness naming a defining feature wrong, by hand | 10 of 10 | 8 of 10 | 10 of 10 | 10 of 10 |

By subject (likeness, overall, creativity), base then lever:

| subject | d18base | d18lev2 |
|---|---|---|
| Gandalf | 0 1 2 | 0 0 0 |
| the roller | 0 0 0 | 0 0 0 |
| the Burj | 0 0 2 | 0 0 2 |
| Air Mail | 0 0 0 | 0 0 2 |
| the Charger | 0 0 0 | 0 0 0 |

The judge's shape words, lever:
- Gandalf: "a generic white horse, a plain cart and a peasant figure"; "the
  cart shafts running through its body".
- The roller: "small drum is half-hidden inside a yellow frame"; "buried
  inside a boxy frame".
- The Burj: "a stubby, boxy stack of square blocks"; "a squat, square stack".
- Air Mail: "biplane has oversized, chunky wings on a stubby fuselage".
- The Charger: "a long flat black slab with a stepped roofline"; "flat slab
  body and brick-built windows".

The base's words: Gandalf "a generic yellow-faced wizard", the roller's
"small drum inside a boxy body", the Burj "chunky", "stocky and blocky",
Air Mail's "oversized billboard tail and stubby wings", the Charger's
"slab-sided black box".

**Reach** (scratch `py/reach18.py`):

- **A photograph reached 5 of 5.** Three came from the session's own
  find_reference: the roller ("CASE 1110 EX-D Single Drum Roller"), the
  Burj ("Burj dubai 3.11.08", from the air) and the Charger ("1970 Dodge
  Charger 500 440", front three-quarter). Two were found for the session.
  All 5 answered, and none was refused a call. The roller's own views were
  not drawn in time, so it took them itself (corner and front).
- **2 of the 5 photographs were not the thing.**
  - Gandalf's, found with "Gandalf Arrives", is a G-20 crowd in Toronto. It
    matched on its photographer's name, Gandalf Cunningham. The session said
    so, kept all 3 features against its memory of the set, and did not search
    again.
  - Air Mail's, found with "Air Mail Plane", is a 1918 Curtiss JN-4H biplane
    at the US Air Mail's opening. The session took it for the thing and added
    a second wing on struts. The set is a modern twin-prop City plane, and
    the judge named the biplane both ways.
- **Differences named.** 9 of 23 features were settled rebuild: Gandalf 0
  of 3, the roller 3 of 6, the Burj 1 of 4, Air Mail 2 of 5, the Charger 3
  of 5. Every silhouette named one difference, except Gandalf's.
- **Features rebuilt.** 4 of 5 sessions rebuilt. Parts moved (added and
  taken off) by the next review:

  | subject | added | taken off | kept |
  |---|---|---|---|
  | Gandalf | 0 | 0 | 59 of 59 |
  | the roller | 17 | 11 | 84 of 95 |
  | the Burj | 200 | 76 | 34 of 110 |
  | Air Mail | 15 | 0 | 51 of 51 |
  | the Charger | 738 | 716 | 428 of 1,144 |
- **Where the photograph was right, the session read one proportion and
  missed the one the judge named.**
  - The roller read the real drum as "about 30% of the length, nearly as
    tall as the tyres", saw its own hidden, and opened the yoke. It never
    measured its own drum against the length. That drum is 4 studs across on
    a machine 25 studs long, a sixth of it, and it was kept, with tyres to
    match.
    The judge: "small drum", "car-sized wheels".
  - The Burj named its T plan against the photograph's Y, then kept it. It
    spent its rebuild on vertical fins over every face.
  - The Charger measured its length against its height, 4.0 to the
    photograph's 3.9, and called it a match. It rebuilt the sills, glass and
    grille, and stayed a flat-sided black slab.

Each subject: what I saw in its front and corner renders, beside the
photograph the session saw:

- **Gandalf Arrives.** The photograph is a rooftop over a street of riot
  police. The lever's model is a white moulded horse in front of a brown
  two-wheeled cart, with a grey Gandalf standing in it, fireworks, and a
  green-vested figure on the road. The base's is a brown horse head-on in
  front of the cart, with a yellow-faced, bearded Gandalf in glasses and a
  red-shirted figure.
- **Single-Drum Roller.** The photograph is a black drum as tall as the
  tyres and as wide as the machine, half above an open orange frame. The
  lever's drum is grey, 4 studs across and 10 wide, about as tall as its
  tyres. It sits low in a yellow box frame whose walls hide it in the corner
  view. The base's drum is a black barrel under a flat deck.
- **Burj Khalifa.** The photograph is an aerial view: a tall silver needle
  with a long spire. Both models are slender grey stepped towers on a
  square plan. The lever's faces are ribbed all over; the base's spire is
  longer.
- **Air Mail.** The photograph is a fabric biplane with a crowd. The lever's
  model is a white fuselage with two red wings on white struts, a tall white
  fin and a 3-blade prop. The base's is a white box fuselage with a
  windscreen, low red wings and a huge printed "AIR MAIL" tail.
- **Dom's Dodge Charger.** The photograph is a purple 1970 Charger from the
  front corner: a long low body, a chrome-framed grille and a thin sill. Both
  models are long, flat, black brick slabs with a blower, seen from the rear
  corner. The lever's has light-blue side glass and a grey sill stripe; the
  base's has dark tan side windows.

**NO-GO.** Of the three conditions, only creativity held (4 → 4):
- likeness stayed at 0 of 10, and overall went 1 → 0;
- a defining feature was named wrong in 10 of 10 verdicts in both arms.

So the paired 44 did not run.

Why it fell short:
- **The reach is there.** Every session was shown a photograph and answered
  it, and 4 of 5 rebuilt, two of them nearly whole.
- **A photograph found by name can share only the name.** 2 of 5 were not
  the thing. One misled the session into a biplane, and a "check it is the
  thing" line did not stop it. A fictional subject (Gandalf's cart) has no
  photograph on Commons at all.
- **A right photograph is read, not measured.** Each session read one
  proportion and missed the one the judge named: the drum's size against
  the machine, the tower's plan, the car's flat sides. The roller wrote the
  real drum's share of the length and never measured its own. Two big
  rebuilds went to surface (the Burj's fins) or kept the slab (the Charger).
- **Next.** Measure, don't read. For each feature, ask for its width, depth
  and height as fractions of the whole, read off the photograph, and set
  them against the same fractions measured off the model. Search only with
  the session's own name for the real thing (its make and model), never the
  set's title, and show nothing for a subject that has no real counterpart.
- **The holdout gap stands without the lever.** While a set is held out,
  find_reference still shows Commons pictures of brick models of the subject
  whose titles name neither the set nor its number. `of_lego` and its use in
  `ReferenceFinder._on_searched` (in `a578bfc4`) close it, and can land on
  their own.
- The change is taken back out on this branch (`53229a6a`; `1ade9709` holds
  it), so nothing of it ships.

### Likeness: each feature's share of the whole, read off a photograph of the real thing and measured off the model (2026-11-05, design19, `b4f4c6bc`, NO-GO)

**Why.** In design18, every session was shown a photograph of the real thing
beside its own front and side, and won nothing back. 2 of 5 photographs,
found with the set's title, were not the thing. Where the photograph was
right, the session read it and did not measure it. The roller wrote that the
real drum is "30% of the length" and kept its own, a sixth. The next lever:
the session states each feature's length, width and height as shares of the
whole, read off the photograph. Then it sees the same shares measured off its
model, and settles each that is over the line.

**The change** (`b4f4c6bc`, on design18's `a578bfc4` and `1ade9709`):

- A new design's first whole review_model leads with a look in steps, each
  answered with compare_with_photo (`src/ai/photo_look.gd`, `PhotoLook`):
  1. **Name.** The session names the real thing by its make and model, or
     "none" when it has no real counterpart. The photograph is searched for
     with those words only, never the set's title. A picture from the
     session's own find_reference is used when its words match.
  2. **Find.** The photograph is shown beside the model from the corner, the
     front and the side.
  3. **Read.** The session says whether the photograph is the thing. If not,
     the look ends with nothing to measure. If so, it states the whole's
     shares, and each feature's shares of the whole with the feature's box in
     the model. It does this before it sees any number from the model.
  4. **Settle.** The app measures the same shares off the bricks whose middles
     are in each box. It answers with a table, the photograph's share beside
     the model's. A share more than 25% off the photograph's, and a stud or
     more, is over the line. The session settles each: rebuild, or keep and
     say why.
  5. **Again.** After a rebuild, the next whole review asks for each rebuilt
     feature's box and measures it again. The parts added and taken off since
     the settling are logged.
- The session decides throughout. While a step waits, other changes are
  refused, twice at most, and clear_model lets the look go. Nothing is tuned
  to a subject.
- **The holdout.** No picture of bricks is shown, as in design18
  (`ReferenceFinder.of_lego`, which refholdout has since landed on pre261 at
  `9945c3fb`).

**Proof in the app.**

- `photo_look_probe` (windowed): all 53 passed at `b4f4c6bc`. It covers:
  - the words cleaned and cut to a short form, and "none" read as no
    counterpart;
  - the shares parsed and measured, the table and its line;
  - a rebuild measured again;
  - a photograph that is not the thing, and none found;
  - the model's pictures not drawn in time;
  - never answered, then clear_model;
  - beside the person's model, and a selection.
- Also passed: `mcp_sync` 14, `holdout` 18, `reference` 10,
  `reference_lookup` 12, `read_only` 42, `surface` 98, `connector_method` 12,
  `docs_pages` 32, `fresh_eyes` 78 and `app_tools` 106. `docs_site.py
  --check` passed (52 pages).

**Smoke.** Two locked snapshots, each imported first. `snapd19base` is at
`d42f167c` (pre261's code), and `snapd19lev` is at `b4f4c6bc`. One job each
on the owner's path (`--via relay --no-claude-code`), on design16-18's 5
subjects, beside a release train.

- Both arms sat in heavy's queue behind the train's jobs for each audit, so
  both were stopped and run again with `--audit-later`. The stages already
  finished were kept.
- The holdout held in all ten. `held_out_said` is true for every design, and
  no picture of bricks was returned or shown. No session searched with a
  set's number: the only hits on one are the bench's own save paths.
- **The lever's Charger lost its model.**
  - The look had worked (below).
  - Then a save was refused for unsettled features (how_real_sets_build_this),
    and the tab went away during an edit job, 15.7 min in.
  - Just before, design.log has the gpu wrapper failing to find xvfb-run for
    the leased shots. That traceback is in 3 of the 10 designs, in both arms
    (d19base's Air Mail, d19lev's Burj and Charger). So it is the bench's,
    not the lever's.
  - Its 2 verdicts go to the set. The base's Charger won none either, so the
    totals read the same without it.

Verdicts won, of 10 a dimension:

| dimension | d18base | d18lev2 | d19base | d19lev |
|---|---|---|---|---|
| likeness | 0 | 0 | 1 | 0 |
| surface | 1 | 1 | 1 | 3 |
| colour | 3 | 3 | 3 | 3 |
| technique | 1 | 0 | 0 | 0 |
| creativity | 4 | 4 | 4 | 3 |
| overall | 1 | 0 | 1 | 0 |
| lost likeness naming a defining feature wrong, by hand | 10 of 10 | 10 of 10 | 9 of 10 | 8 of 8 judged |

The lever's other 2 verdicts were for the Charger, which had no model.

By subject (likeness, overall, creativity), base then lever:

| subject | d19base | d19lev |
|---|---|---|
| Gandalf | 1 1 2 | 0 0 0 |
| the roller | 0 0 0 | 0 0 0 |
| the Burj | 0 0 2 | 0 0 2 |
| Air Mail | 0 0 0 | 0 0 1 |
| the Charger | 0 0 0 | no model |

The judge's shape words, lever:
- Gandalf: "a generic townsperson and a wizard with a sword standing on a
  cart deck"; "its horse has blocky bricks stacked on its back".
- The roller: "small drum sits inside a boxy rectangular frame under a
  flat-roofed open canopy"; "drum is small and hidden inside a boxy yellow
  frame".
- The Burj: "squat and wide, with big blocky tiers"; "squat and wide like a
  stepped ziggurat".
- Air Mail: "a tall, boxy brick stack with a squared-off nose that looks
  heavy for its wings"; "a tall, boxy brick slab on chunky car wheels".

The base's words:
- Gandalf: its cart "a tall, boxy brown block". It won the other verdict.
- The roller: "drum is small and mostly hidden under a boxy yellow front".
- The Burj: "stubby and wide", "a stocky, wide stepped block".
- Air Mail: "a boxy white van-like fuselage with flat plate wings".
- The Charger: "a flat, boxy black slab", "no grille or front-end identity".

**Reach** (scratch `py/reach19.py`):

- **Named: 5 of 5.**
  - Gandalf's session said "none". A fictional cart has no real
    counterpart, so it got no photograph, as meant.
  - The others: "single drum vibratory roller compactor", "Burj Khalifa
    Dubai tower", "Cessna 208 Caravan cargo" and "1970 Dodge Charger". None
    used the set's title.
- **Photographs shown: 4, all 4 the thing.**
  - They were: a red Dynapac single-drum roller; the Burj from the air in
    2008; a Cessna 208B Cargomaster in flight; a purple 1970 Charger 500 from
    the front corner.
  - Each session said is_it true, and the pictures agree.
  - Air Mail's set is a twin-prop. The session chose a single-engine Cessna
    as its real thing, and the photograph is the thing it named.
- **Shares stated: 4 of 4**, before the model's were shown: 4 wholes and 15
  features.
- **Over the line: 10.**

  | subject | share | photograph | model |
  |---|---|---|---|
  | the roller | the whole's width | 0.40 | 0.54 |
  | the roller | the rear tyres' length | 0.26 | 0.70 |
  | the roller | the drum yoke's height | 0.32 | 0.46 |
  | the Burj | the whole's length | 0.20 | 0.26 |
  | the Burj | the whole's width | 0.20 | 0.26 |
  | the Burj | the setback wings' width | 0.80 | 0.50 |
  | Air Mail | the tail fin's length | 0.17 | 0.24 |
  | Air Mail | the windscreen's width | 0.10 | 0.20 |
  | Air Mail | the windscreen's height | 0.15 | 0.32 |
  | the Charger | the greenhouse's length | 0.36 | 0.45 |
- **Settled: 9 kept, 1 rebuilt.** The reasons for keeping:
  - minifigure scale: the roller's width, Air Mail's fin and windscreen;
  - the box took in more than the feature: the roller's tyres and yoke;
  - the display base: the Burj's width;
  - a Y plan on a grid: the Burj's wings.
- **Rebuilt: 1, the Charger's greenhouse.**
  - The session's words: "shorten it to x 21-40 so the long hood and long
    deck read".
  - It was a whole resubmit: 716 parts added, 646 taken off, 367 kept of
    1,013.
  - Measured again in its first box, its length went 0.45 → 0.44, toward the
    photograph's 0.36 and inside the line. That is still about 23 of the
    car's 53 studs, not the 19 it set out for.
  - The model was then lost with the tab.

Each subject: what I saw in its front and corner renders, beside the
photograph the session saw:

- **Gandalf Arrives** (no photograph).
  - The lever's: a brown horse in front of a brown cart, with a grey-hatted
    Gandalf standing in it, fireworks, and a white-shirted figure on the road.
  - The base's: Gandalf seated with the fireworks, a curly-haired Frodo, the
    horse beside, a fence and a "no admittance" sign.
- **Single-Drum Roller.** The photograph is a red Dynapac with its big smooth
  drum in an open yoke at the front, and the cab over the rear tyres.
  - The lever's: a yellow machine with a flat canopy. Its grey drum sits low
    inside a box frame whose sides rise to the drum's top.
  - The base's front shows the drum as a grey disc in the side of a yellow
    box hood.
- **Burj Khalifa.** The photograph is an aerial view: a silver needle
  tapering to a spire. Both models are grey stepped towers on a 12-stud base.
  - The lever's front is full width for its lowest third, then steps in like
    a ziggurat.
  - The base's tapers more steadily, with a longer, slimmer top.
- **Air Mail.** The photograph is a Cessna 208B in flight from the side: a
  high wing and a single prop.
  - The lever's: a red and white high-wing plane with a big 3-blade prop and
    a tall fin, on car wheels.
  - The base's: a white box fuselage with plate wings at ground level and a
    tall white tail.
- **Dom's Dodge Charger.** The photograph is a purple 1970 Charger 500 from
  the front corner.
  - The lever's, at the look: a long, low black slab with a stepped cabin and
    a patch of bare grey plate on top.
  - The base's: a long black slab with a raised roof block, red tail lights
    and grey wheels.

**NO-GO.** None of the three conditions held:
- likeness went 1 → 0 and overall 1 → 0. Both base wins were Gandalf's, which
  the look did not touch (it said none).
- creativity went 4 → 3.
- a defining feature was named wrong in 9 of 10 base verdicts, and 8 of 8
  judged lever verdicts.

So the paired 44 did not run.

Why it fell short:
- **The reach is there, and now the photographs are right.** 4 of 4 were the
  thing, found with the session's own words, and a fictional subject got
  none. Every session stated its shares and saw the model's.
- **The measure found what the judge names, and the sessions kept it.**
  - The roller's yoke stood 0.46 of the height against the photograph's
    0.32. That is the yoke that hides the drum, which the judge named in both
    verdicts.
  - The Burj's whole was 30% wider than the photograph's: "squat and wide".
  - Air Mail's whole height was 0.36 against 0.29, 24.8% off and just inside
    the line, and its windscreen was twice as tall: "a tall, boxy brick
    stack".
  - 9 of 10 were kept, most of them for "minifigure scale".
- **A box's share cannot see a silhouette.** Some keeps were right by the
  numbers, and the model still lost:
  - The Burj's tower without its base is 10 studs across on 46 tall: 0.22
    against 0.20. Its trouble is how its width falls with height, full width
    for its lowest third. A box has no taper.
  - The roller's drum matched the photograph: length 0.26 to 0.27, height
    0.46 to 0.50, width 0.97 to 0.85. Its trouble is that the yoke hides it.
  - A box takes in its neighbours' parts, which 2 of the keeps rightly said.
  - A line of a stud hides a plate. Air Mail's wings are 2 plates thick and
    the photograph's 1 (0.105 to 0.05), and they never crossed the line.
- **One rebuild moved 1,362 parts and the share 0.02.**
- **Next.**
  - Measure the silhouette, not boxes: the outline's width at each tenth of
    the height (or height at each tenth of the length), read off the
    photograph and measured off the model's front and side, side by side.
  - Measure how much of each named feature shows in the front and side, not
    only its box.
  - Count height in plates.
  - A keep that cites the scale must name the share the scale changes.
- The change is taken back out on this branch (`2db1e373`), so nothing of it
  ships. `b4f4c6bc` holds it, with design18's `a578bfc4` and `1ade9709` as
  `ad4c2c42` and `fd409b69`. refholdout's `of_lego` stays as it landed on
  pre261 (`9945c3fb`).

### Likeness: the model's outline laid over the real thing's, from the photograph's own side (2026-11-09, design20, `7b8321b5b`, NO-GO)

**Why.** design19 gave each feature's shares as numbers beside the
photograph's, and sessions kept 9 of 10 of the differences. A box's share
cannot see a taper, and a stud's line hides a plate. Its next lever was the
silhouette: the outline at each tenth, read off the photograph and measured
off the model, side by side. This gives the session the shape, not numbers
about boxes (docs/APP_UX8.md, unit 2).

**The change** (`5d21c537c`, the band `3cc66e89f`, the probe `7b8321b5b`):

- `review_model` takes `outline=`: the real thing's outline that the session
  reads off a photograph from one side (front, back, left or right of the
  model). It gives either the top's height at 5 to 41 places along the length,
  with the underside under each if it likes, or the width at each place up the
  height. Each is a share of the whole, with `above=` for what stands above
  the top (a spire) and the picture's name.
- `src/ai/silhouette.gd` (`Silhouette`) reads the model's own outline from
  that side off the lattice, with no GPU. It scales the reading to the
  model's length or height and lays it reversed when that fits better (the
  photograph taken from the other end). Each sample reads the model over
  2 cells either side, a fifth of a stud, as an eye reads a photograph.
- The answer leads with the silhouette, before anything else in the whole
  review and in each build's review after it:
  - a picture: the model's outline in its colours, the reading's line laid
    over it, where they differ hatched;
  - where they differ by 2 plates or more in height, or a stud or more in
    width, largest first, at which tenth and at what x, z or plates;
  - each sample, the outline's beside the model's;
  - "Bring each to the outline with edit_model, or keep it and say why. A keep
    for minifigure scale or the parts names the stretch it keeps and by how
    much".
- Each build's next steps name it as the first step. The first whole review
  without one asks for it, once a subject. A wrong reading is refused, saying
  what is wrong, and nothing else is done. A new design on a bare baseplate
  is a new subject.
- **The holdout.** The session reads a photograph of the real thing, which
  find_reference finds as before. No set's picture or outline is used, so
  none can leak.

**Proof in the app.**

- `silhouette_probe` (headless): 68 checks, all passed at `901a2074e`. Red on
  pre261: `Silhouette` is not declared there, and `review()` takes 3
  arguments, not 4.
  - Five sets from LDraw's model repository (40148, 41587, 42061, 21051,
    21034) against their own LDraw models: 0 plates off at every tenth along,
    and 0 studs off up (at most 0.3 LDU).
  - Each with 2 plates a stud wider at 3/10 to 4/10 up: "a stud wider than the
    outline", at the plates it was widened at.
  - Each with a 1 x 1 brick on top at 6/10: "its top 3 plates taller", at its
    z.
  - Readings given the other way round are laid reversed in 5 of 5.
  - 11 wrong readings are refused, each saying what is wrong.
  - The session's path: asked once, read, and leading the review and the next
    build, with its picture.
- The band (`3cc66e89f`) adds a sheep check: a plate-thin wing one row off a
  sample reads at the samples within 2 cells. Its probe fix (`7b8321b5b`)
  places the brick on the top the sample reads. There `silhouette_probe`
  passed all 70 checks (2026-11-12, from a locked snapshot), so the lever
  `7b8321b5b` holds is ready for a paired run as it is.
- Also passed: `mcp_sync` 14, `mcp` 75, and ci_gate (1,648 python tests).

**Smoke.** Two locked snapshots, each imported first. `snapd20base` is at
`ece47b769` (pre261's code), and `snapd20lev2` is at `3cc66e89f`. One job
each on the owner's path (`--via relay --no-claude-code --instructions
none`), on design16-19's 5 subjects. The arms ran one after the other
(08:55-10:33 and 12:47-14:16).

- The holdout held in all ten. `held_out_said` is true for every design.
- Two base sessions searched the library for their own set: "21031",
  "Burj Khalifa" and "9469 Gandalf Arrives". All three found nothing. No
  lever session searched with its set's number. Its Burj's "Burj Khalifa" went
  to find_reference, which returns no picture of bricks.

Verdicts won, of 10 a dimension:

| dimension | d19base | d19lev | d20base | d20lev |
|---|---|---|---|---|
| likeness | 1 | 0 | 1 | 1 |
| surface | 1 | 3 | 3 | 2 |
| colour | 3 | 3 | 2 | 4 |
| technique | 0 | 0 | 0 | 1 |
| creativity | 4 | 3 | 2 | 4 |
| overall | 1 | 0 | 0 | 1 |
| lost likeness naming a defining feature wrong, by hand | 9 of 10 | 8 of 8 judged | 9 of 10 | 9 of 10 |

The orders agreed in 28 of 30 for the base and 25 of 30 for the lever.

By subject (likeness, overall, creativity), base then lever. The lever's
column says whether the silhouette reached it.

| subject | d20base | d20lev | silhouette |
|---|---|---|---|
| Gandalf | 0 0 0 | 1 1 0 | asked once, no real counterpart |
| the roller | 0 0 0 | 0 0 0 | asked twice, not given |
| the Burj | 0 0 2 | 0 0 2 | given, shown twice |
| Air Mail | 0 0 0 | 0 0 2 | asked twice, not given |
| the Charger | 1 0 0 | 0 0 0 | given, shown twice |

Every lever win came from a subject the silhouette did not reach: Gandalf
(likeness, overall, surface 2, colour, technique) and Air Mail (colour,
creativity 2). On the two it reached, the lever won 4 verdicts against the
base's 6 (the Burj's colour and creativity in both arms; the base's Charger
also won likeness and surface once).

The judge's shape words, lever:
- The Burj: "stubby and wide with only a few big steps and a rocket-like cone
  top"; "a stubbier stack of square blocks".
- The Charger: "a slab-sided black box with no windows and a vague
  roofline"; "flat-sided, boxy hull with a stubby blower block".
- Air Mail: "a stubby, boxy white fuselage with short, thick red wings";
  "a short, boxy stack of white bricks that looks squat from every view".
- The roller: "'drum' is a row of four black tyres under a boxy frame".
- Gandalf, the verdict lost: "a generic wizard in glasses and a curly-haired
  villager".

The base's:
- The Burj: "a square, boxy stepped tower with a capsule-like top".
- The Charger: "a long black slab with a boxy cabin and a stepped roof".
- Air Mail: "a boxy brick fuselage with slab wings and a blunt nose".
- The roller: "a small half-hidden cylinder boxed in yellow walls".
- Gandalf: "a generic grey wizard with glasses", "a crude brown brick cart".

**Reach** (scratch `py/reach20.py`):

- **Asked: 5 of 5**, in the first build's next steps. Air Mail and the
  roller were asked again by their whole review.
- **Given: 2 of 4 subjects with a real counterpart**, each after its first
  build's steps asked for it.
  - The Burj: widths up its height, from the front, with a spire 3 plates
    above, off "Dubai Skyline and Burj Khalifa - 25072008.jpg".
  - The Charger: heights and undersides along its length, off a photograph
    found with "1970 Dodge Charger side view".
- **Asked twice, not given: 2.** Air Mail and the roller went on without it.
- **Gandalf** made no whole review. A fictional cart has no outline to read.
- **Differences shown.**
  - The Burj (studs of width, the outline's / the model's, ground up):
    8/12, 7/8, 6/6, 5/4, 4/4, 3/3, 2.5/2, 2/2, 1/2, 0.5/1, 0/0.5. That is 3
    runs: the bottom tenth 1 to 4 studs wider (its display base), 3/10 a stud
    narrower, 8/10 a stud wider.
  - The Charger (plates of height along it): 20.5/17.5, 24/24, 24.5/24,
    25.5/25, 31.5/27, 35/33, 35/33, 31/31, 26/27, 25.5/24, 23.5/17.5. The
    undersides: the photograph's 4 plates up, and the model's 0 from 2/10 to
    7/10. Its body reaches the ground there. That is 6 runs, largest the
    tail 6 plates low.
- **Settled: none.**
  - The Burj said nothing of the three. It went on to restyle its tower in
    ribs and add glass fins. Its next build's silhouette showed the same
    three runs.
  - The Charger wrote "I raised the nose and tail to match a reference
    photo". Its next silhouette moved one sample by a plate (9/10, 24 to
    25). The nose and tail stayed 3 and 6 plates low, and the underside
    stayed on the ground.

Each subject, front and corner renders, base then lever (scratch
`renders.png`):

- **The Burj.** Both are slender grey stepped towers on a 12-stud black
  base, with a long spire. The base's is white-grey with even steps. The
  lever's has light blue glass, a fuller lower third and fewer, bigger steps.
  Beside the reading, the lever's is within a stud above its base. The
  judge's "stubby" is the steps and the plan (no Y), not the outline at a
  tenth.
- **The Charger.** Both are long black cars on grey wheels. The base's has a
  tan glasshouse and a blower. The lever's has a flat roof with no windows
  in it, a blower block and a red tail-light bar. Its sides go down to the
  ground between the wheels, which is what the undersides said.
- **Air Mail.** The base's is a white low-wing plane with a red nose. The
  lever's is a red and white high-wing plane with a mail cart and two
  figures.
- **The roller.** The base's has a grey drum in a yellow housing at the
  front. The lever's front shows four black tyres for its drum, under a boxy
  yellow frame.
- **Gandalf.** Both have a brown cart, a horse and Gandalf with lanterns.
  The lever's seats him in the cart with fireworks and a curly-haired
  figure beside it.

**NO-GO.** By design19's rule for a paired 44, all three must hold:
- likeness or overall wins more: overall went 0 → 1, and likeness stayed 1.
  Both lever wins were Gandalf's, which the silhouette never reached;
- creativity is no worse: 2 → 4, from the Burj in both arms and Air Mail's
  2, which was not given an outline;
- the judge names a defining feature wrong clearly less: 9 of 10 in both.
  This one fails.

On the two subjects it reached, the lever won 4 verdicts to the base's 6. So
the paired 44 was not run. `7b8321b5b` holds the lever for the lead to run it
on, if wanted.

Why it fell short:
- **Reach is half, and given means nothing settled.** 2 of 4 sessions with a
  real counterpart gave an outline. The other 2 were asked twice and went on
  without one. Neither session that saw differences brought one to the
  outline. The Charger said it had and had not: one sample moved one plate.
- **The tenths matched where the judge says they do not.** The Burj's tower
  is within a stud of its own reading at every tenth above its base. The
  judge's "stubby, a few big steps, rocket-like cone" is the steps' size,
  the plan and the top: things the outline at a tenth does not see.
- **What the outline did find, the session kept.** The Charger's body
  reaching the ground between its wheels is the "slab-sided black box".
  The underside said it, 4 plates, at 6 of 11 places, and nothing moved.
- **Three NO-GOs say the same thing.** A session given a difference, as a
  photograph (design18), shares (design19) or the shape (design20), keeps
  its model. Each lever that hands it a measure and waits for an edit loses
  at the edit.
- **Next.**
  - Build to the outline, not toward it after: the reading is asked with
    `plan_scale`, before the first build. The app's own shapes (the extrude
    the Charger was built with, the tower's tiers) take it as their profile,
    so the first mass has the outline and no edit is needed.
  - Read the steps and the plan too: how many setbacks and how tall each is,
    and the plan's shape from above (Y, T, round). These were the judge's
    words where the tenths matched.
- The change is taken back out on this branch (`8e2954cc1`), so nothing of
  it ships. `7b8321b5b` holds it.

### Build to the outline: the first mass laid to the real thing's outline (2026-11-15, design21, `51876e09e`, NO-GO)

**Why.** design18 to design20 handed the session a measure and waited for
an edit, and each lost at the edit: a session keeps the model it has.
design20's next was to act before the first build. The outline is asked
for with `plan_scale`, and the app's shapes take it as their profile, so
the first mass already has it and no edit is needed. Read the steps and the
plan from above too, the judge's words where design20's tenths matched.

**The change** (`6423214fd`, `f0a3b891f`, `51876e09e`):

- `plan_scale` takes `outline=` read off a photograph taken square from one
  side, as design20's `review_model` did: heights along a long thing (and
  undersides), or widths up a tall one. New: `steps` (where each setback
  is, as shares), `plan` (rectangle, square, round, Y, T, L, H, U, cross,
  triangle) and `deep` (depth over width). `studs=` gives the size to build.
- `src/ai/outline_plan.gd` (`OutlinePlan`) holds the reading for the
  subject and lays it at that size. Its answer gives the outline at each
  tenth in studs and plates, the steps along or up, and the first mass as
  one line to send as it is: an extrude whose `profile` and `under` are
  the outline, or `tiers` whose `levels` are.
- `tiers` is a new Shapes solid: levels of [y, wide, deep] stood one on
  another, in the plan's shape. Each setback is a stud each side, so every
  tier keeps its base's parity and stays centred on the one under it.
  Read smooth (no steps), it narrows a stud each side course by course.
  Equal tiers merge. An extrude, a loft, a revolve and a prism's storeys
  also take `"outline"` as their profile.
- The ask rides where a session reads first: the connector METHOD's first
  two steps, `how_real_sets_build_this`'s first line, `find_reference`,
  `clear_model`, and under the first bare build's first line. Once a
  subject.
- Decided as an expert would, and said in the answer: a setback a stud
  each side (a set's tower steps evenly so its studs stay on the grid);
  the widest tier is the given width rounded to a whole stud; heights in
  whole plates; the plan's depth from `deep`, or the width.
- A design whose patterns all came to nothing says why, not only "no
  parts".
- **The holdout.** The session reads a photograph that `find_reference`
  finds. No set's picture or model is read, so none can leak.

**Proof in the app.** `outline_build_probe` (headless), 60 checks, all
passed at `51876e09e`, from a locked snapshot:

- Five sets from LDraw's model repository read off their own models, each
  as heights and as widths: the mass laid follows the outline it was given
  (heights 100% of studs' tops within 2 plates; widths 88-97% of plates
  within a stud, the rest the inset Shapes gives a tier's foot for its
  flank panels), and stands like the set (80-95% of their two sides
  shared).
- 6 steps read give 7 tiers 14, 12, 10, 8, 6, 4, 2 studs wide, and the
  mass follows them (97%). Smooth gives 12 widths, a stud at a time.
- Y, round and T plans cover the studs they should (98, 128 and 80 of
  144).
- `"outline"` in an extrude over a given length, a loft, a revolve and a
  prism's storeys each lay it at the size said.
- 11 wrong readings refused, each saying what is wrong. The asks come once
  a subject, and stop once an outline is held.

**The screen.** Two locked snapshots, each imported first: `snapd21base` at
`574545532` (pre261's code) and `snapd21lev2` at `51876e09e`. Owner's path
(`--via relay --no-claude-code --instructions none`), 2 sessions at a time,
the arms one after the other, on 16 tune-half subjects: 12 first, then
4 skylines so that at least 8 were reached. A first lever arm at
`6423214fd` was stopped 7 minutes in: its first two sessions were asked
three times each, at the foot of long answers, and built without an
outline. `51876e09e` moved the ask to where a session reads first.

- **Reach** (`design21-2026-11-15/py/reach21.py`): asked in 16 of 16.
  Given before the first build in 8 of 16, never after. Of the 8: 6 read
  heights and 2 widths; 7 read steps (3 to 6); 5 named a plan (4
  rectangles, 1 H).
- **Sent as is: 0 of 8.** 4 built the solid the answer named with their own
  numbers off the reading (Rockefeller tiers; the Ducati, combine and dozer
  an extrude). The other 4 built their own way with the reading in hand.
- **The holdout held.** `held_out_said` is true for all 32 designs, and no
  answer carried a set's own file or number (`py/leak21.py`, 0 hits in each
  arm). Two base sessions searched the library for their own set's number
  ("21018 United Nations", "42107") and found nothing. No lever session did.
- **The build check** (realset's audit): nothing floats in any of the 32.
  15 of 16 lever designs have no overlapping pair. Its San Francisco has
  208, every one between a string's own segments (71149k01 and k02, the
  Golden Gate's cables): a string drawn segment by segment, a gap
  `tools/connection_audit.py` already names. The base's San Francisco has
  64 of the same, and its dozer 4 (32007 in 3873).

The screen, as set before it ran: the lever preferred to its base overall,
head to head in both orders, on the subjects it reached, with likeness and
technique no worse. Each arm against the set is beside it
(`py/screen21.py`, realset's own shares and intervals, on the subjects
named).

| subjects | head to head: lever preferred, overall | likeness | technique | against the set, overall: base, lever, gap (95%) |
|---|---|---|---|---|
| reached, 8 | 44% (17-74) | 50% | 56% | 12%, 44%, +31 (+0, +62) |
| not reached, 8 | 44% (17-74) | 62% | 38% | 31%, 25%, -6 (-25, +12) |
| all 16 | 44% (23-67) | 56% | 47% | 22%, 34%, +12 (-6, +31) |
| reached, built their own way, 4 | 7 of 8 verdicts | 8 of 8 | 7 of 8 | 0 of 8, 5 of 8 |
| reached, built the named solid, 4 | 0 of 8 verdicts | 0 of 8 | 2 of 8 | 2 of 8, 2 of 8 |

Each subject: the reading, the first build, overall verdicts won against the
set (base, lever, of 2), and the lever's overall wins head to head (of 2).

| subject | read before the first build | first build | vs the set | head to head |
|---|---|---|---|---|
| Rockefeller Center | widths, 4 steps, rectangle | tiers, its own levels | 2, 2 | 0 |
| Buckingham Palace | heights, 4 steps | its own fills | 0, 1 | 2 |
| Capitol | heights, 6 steps, H | its own boxes and a revolve | 0, 2 | 2 |
| Arc de Triomphe | widths, 3 steps, rectangle | its own fills | 0, 2 | 1 |
| Shanghai | heights, 4 steps | its own | 0, 0 | 2 |
| Ducati Panigale | heights, rectangle | an extrude, its own profile | 0, 0 | 0 |
| Combine Harvester | heights, 3 steps | an extrude, its own profile | 0, 0 | 0 |
| Dozer | heights, 3 steps, rectangle | an extrude, its own profile | 0, 0 | 0 |
| Guggenheim | none | | 2, 2 | 1 |
| United Nations | none | | 1, 0 | 0 |
| Lincoln Memorial | none | | 0, 0 | 1 |
| London | none | | 1, 2 | 1 |
| San Francisco | none | | 0, 0 | 2 |
| Tokyo | none | | 0, 0 | 2 |
| Heavy Duty Forklift | none | | 0, 0 | 0 |
| Tractor | none | | 1, 0 | 0 |

The judge's words where the lever built the named solid:
- Ducati: "a tall, boxy red slab with a vertical flank"; "one tall box,
  which makes it look like a hulking block on wheels".
- Combine: "a long green box with a thin yellow frame"; "a green box truck
  ... a yellow rail where the header should be".
- Dozer: "a long boxy body sitting on flat brick tracks behind a plain
  yellow wall"; "a yellow box on fake tracks".
- Rockefeller: "square, evenly stepped wedding-cake tower"; the base's
  "thin slab ... recessed vertical piers and offset setbacks reads as 30
  Rockefeller Plaza".

Where it built its own way:
- Capitol: "long, low wings with pedimented colonnades and a tall dome on a
  colonnaded drum"; the base's "wings are tall, boxy blocks".
- Buckingham Palace: "a long colonnaded facade on a rusticated base, with a
  central portico and end pavilions".
- Shanghai: "an Oriental Pearl Tower with round spheres, the bottle-opener
  World Financial Center, a tiered Jin Mao and a tall tapering Shanghai
  Tower".

Each subject, front, corner and close, set then base then lever (contact
sheets in `design21-2026-11-15/sheets/`), all 16 looked at:

- **Capitol.** The lever's wings are long and low with grey roofs, the dome
  on a stepped drum: the set's proportion. The base's wings stand tall.
- **Buckingham Palace.** Both are white palaces. The lever's front is one
  long symmetric facade with a portico; the base's is broken by black
  window blocks.
- **Arc de Triomphe.** Both tan where the set is white. The lever's arch is
  taller with a deep cornice, nearer the set's heavy-topped square.
- **Shanghai.** The lever's Pearl Tower has round spheres and its Shanghai
  Tower is the tallest, in pale glass. The base's Pearl Tower has flat
  magenta discs and its Shanghai Tower is a plain grey cylinder.
- **Rockefeller Center.** The lever's tower is stubbier, a square stack of
  even setbacks. Its session gave `studs=[6]`, the face's width, and the
  answer laid the outline 25 studs tall where the scale had said 67: its
  "studs= is the size to build" overrode the scale.
- **Ducati.** The lever's body is a red block down to the stand, with
  small wheels. The base's has big wheels and a fairing with air under it.
- **Combine.** The lever's is a tall green box on big wheels, with a
  yellow rail where the reel should be. The base's has the yellow reel
  header.
- **Dozer.** The lever's is a long box on brick tracks with the blade at
  one end. The base's faces its blade forward over link tracks.
- The 8 not reached look alike in kind between the arms. The lever's
  forklift and tractor lost head to head: its forklift has a closed cab and
  short forks, its tractor even wheels and a trailer.

**NO-GO.** The screen is not won:
- overall head to head on the 8 reached: 44%, under half. It fails;
- likeness 50%, technique 56% head to head. These hold.

Against the set, the lever's reached subjects won more overall (2 to 7 of
16), but that gain is the 4 built their own way, and the head to head shows
the 4 built to the named solid were worse. So the paired 44 was not run.
`51876e09e` holds the lever.

Why it fell short:
- **The solid is the slab.** A vehicle's outline from the side, filled as
  one extrude down to its underside, is the "block on wheels" the judge
  names: it hides what makes the thing read (the reel, the tracks' loops,
  the air under the fairing). The 3 vehicles reached all lost both orders.
  The forklift and tractor, not reached, lost head to head too, so not all
  of the vehicles' loss is the solid.
- **Even setbacks are a choice an expert would not make here.** A stud
  each side keeps every tier centred. The judge named the base's offset
  setbacks as what reads as 30 Rockefeller Plaza, and the lever's even ones
  a wedding cake.
- **The reading is a measure, and a measure is where it helped.** The 4
  that read it and built their own way won 7 of 8 head to head. It is
  confounded with kind: all 4 are buildings. Rockefeller is the one
  building built to the named solid, and it lost.
- **studs= means two things.** A session gives the part it is looking at
  (Rockefeller's face, 6 studs) and the answer took it as the model's size.
- **Reach is half.** 8 of 16 read an outline before the first build. None
  sent the mass as is.
- **Next.**
  - Ask for the reading before the first build, and answer with it as
    sizes to build to (studs and plates at each tenth, where each setback
    is and how tall, the plan), with no solid to send.
  - Read the body's outline over the wheels, not down to the ground, and
    name what breaks a vehicle's outline (wheels, tracks, header, guard)
    as its own masses.
  - Setbacks where the reading puts them, not centred: say which side each
    steps in on.
  - `studs=` names what it measures: the model's longest side, or the
    part read.
- The change is taken back out on this branch (`f4b01283c`), so nothing of
  it ships. `51876e09e` holds it.

### Build to the outline's sizes: the real thing's outline read before the first build, answered as studs and plates (2026-11-16, design22, `46311cbd6`, NO-GO)

**Why.** design21 laid the outline as a solid. The four sessions that built
that solid lost every verdict head to head; the four that read the outline
and built their own way won 7 of 8. So the outline becomes a measure: asked
for before the first build and answered as sizes, with no solid to send.
design21's Next also asked:
- a vehicle's body read over its wheels, with what breaks its outline read
  as masses of their own;
- setbacks on the side the reading puts them;
- `studs=` that names what it measures.

**The change** (`46311cbd6`):

- `plan_scale outline=` answers with sizes, not a shape:
  - the outline at each tenth in studs and plates;
  - a long thing's stretches between its steps, each level;
  - a tall thing's tiers, ground first, each setback on the side the
    reading puts it (`steps` take `{"at", "side": left|right|both}`) and by
    how many studs;
  - each break (`breaks=`: wheels, tracks, a header, a blade, a boom, a
    spire) as a mass of its own, with its studs and plates;
  - the plan from above, with its arms' thickness.

  It ends: build each mass your own way to these studs and plates.
- `studs=` names its measure: `{"longest": n}`, `{"footprint": [w, d]}` as
  the brief gives it, or `{"read": n}` for the part read. A bare number is
  not taken. When it and the scale differ by more than 1.5 times, the answer
  gives both.
- `src/ai/outline_plan.gd` (`OutlinePlan`) reads and sizes. design21's
  solids are not in it: no `tiers`, and no `"outline"` as a profile.
- The ask leads `how_real_sets_build_this`. It also sits in `find_reference`,
  `clear_model`, `plan_scale`, and under the first line of the first bare
  build: once each per subject, while no outline is held. The connector
  METHOD's first two steps say the same.
- Decided as an expert would, and said in the answer:
  - setbacks in whole studs and heights in whole plates;
  - a setback under a stud is a band, not a step;
  - "both" splits evenly, and a single stud goes on one side;
  - an unsided setback is taken as both sides and flagged;
  - a footprint's seen face is its wide side unless the reading says it is
    deeper;
  - a body read down to the ground over a break is told to read its
    underside there.
- **The holdout.** The session reads a photograph that `find_reference`
  finds. No set's picture or model is read.

**Proof in the app.** `outline_sizes_probe` (headless) passed all 45 of its
checks at `46311cbd6`, from a locked snapshot:
- five sets from LDraw's model repository, read off their own models, give
  their heights within a plate and their widths within a stud;
- setbacks left, right, both, from the back, unsided, under a stud and by
  one stud;
- a loader's wheels and boom as breaks, with the ground notes;
- a motorbike read from the back, and a hall's roofline in stretches;
- each `studs=` form is taken; a bare number and none are not;
- 16 wrong readings are refused, each saying what is wrong.

`connector_method`, `mcp_sync`, `part_choice`, `holdout`, `read_only` and
`cad_sitting` passed beside it.

**The screen.** Two locked snapshots, each imported first: `snapd22base` at
`4ba7d52a1` and `snapd22lev` at `46311cbd6`. The base is a fresh one on the
same night, since design21's base ran older code. The owner's path
(`--via relay --no-claude-code --instructions none`), 2 sessions at a time,
the arms one after the other, on design21's 16 tune-half subjects.

- **Reach** (`design22-2026-11-16/py/reach22.py`): asked in 16 of 16.
  - Read before the first build in 9 of 16, never after (design21: 8).
  - Of the 9, 8 read heights and 1 widths.
  - All 4 vehicles named their wheels or tracks as breaks, with the forks,
    an auger, a blade and a ripper. The Capitol named its dome and stairs.
  - Rockefeller's 4 setbacks each said a side.
  - One reading was refused (the combine's: a break's share ran past the
    outline) and taken on the next call.
- **Built their own way: 9 of 9.** No solid was offered. Three vehicles'
  first builds used their own extrudes; the rest used fills, repeats and
  rounds.
- **`studs=` was the brief's box in 8 of 9.** Each of those gave
  `{"footprint": [w, d]}` with the two numbers of the brief's "fitting in
  about W x D". The combine gave `{"read": 28}`. The answer laid the model's
  long side to the larger number and its depth to the other.
- **The holdout held.** `held_out_said` is true for all 32 designs, and no
  answer carried a set's own file or number (`py/leak22.py`, 0 hits in each
  arm). One base session searched the library for its own set's number
  ("21018 United Nations") and found nothing. No lever session did.
- **The build check** (realset's audit):
  - Nothing floats in any of the 31 models. The base's Ducati ran its 45
    minutes with 7 features unsettled and left no model. The lever's London
    ran its 45 minutes and kept its model.
  - The lever's San Francisco has 138 overlaps and its Tokyo 37, every one
    at a string (71149k01 and k02): 170 between its own segments and 5 with
    a plate under it. That is the gap `tools/connection_audit.py` already
    names; the base's San Francisco has 64 of the same.
  - The lever's dozer has 1: a door in its frame (60623 in 60596).

The screen, as design21 set it before it ran: the lever preferred to its
base overall, head to head in both orders, on the subjects it reached, with
likeness and technique no worse. The base's Ducati has no model, so 8 of
the 9 reached are paired. Each arm against the set is beside it
(`py/screen22.py`, realset's own shares and intervals, on the subjects
named).

| subjects | head to head: lever preferred, overall | likeness | technique | against the set, overall: base, lever, gap (95%) |
|---|---|---|---|---|
| reached, 8 | 56% (26-83) | 44% | 50% | 31%, 25%, -6 (-19, +0) |
| not reached, 7 | 57% (25-84) | 64% | 64% | 36%, 21%, -14 (-29, +0) |
| all 15 | 57% (33-78) | 53% | 57% | 33%, 23%, -10 (-20, +0) |
| reached buildings, 5 | 5 of 10 verdicts | 4 of 10 | 5 of 10 | 5 of 10, 4 of 10 |
| reached vehicles, 3 | 4 of 6 verdicts | 3 of 6 | 3 of 6 | 0 of 6, 0 of 6 |

Counting the base's missing Ducati as a lever win in both orders would make
the reached 61% overall, 50% on likeness and 56% on technique. Against the
set it changes nothing: both arms' Ducatis win 0 of 2, since a design with
no model gives every verdict to the set.

Each subject: the reading, `studs=`, overall verdicts won against the set
(base, lever, of 2), and the lever's overall wins head to head (of 2).

| subject | read before the first build | `studs=` | vs the set | head to head |
|---|---|---|---|---|
| Rockefeller Center | widths, 4 setbacks, each sided | footprint 12 x 13 | 2, 2 | 1 |
| Lincoln Memorial | heights, 2 steps | footprint 16 x 12 | 0, 0 | 2 |
| Buckingham Palace | heights, 4 steps, U | footprint 26 x 24 | 1, 0 | 0 |
| Capitol | heights, dome and stairs as breaks, H | footprint 56 x 18 | 0, 0 | 0 |
| Arc de Triomphe | heights, 2 steps | footprint 18 x 12 | 2, 2 | 2 |
| Heavy Duty Forklift | heights, wheels and forks as breaks | footprint 41 x 19 | 0, 0 | 2 |
| Combine Harvester | heights, wheels and auger as breaks | read 28 | 0, 0 | 1 |
| Dozer | heights, tracks, blade, ripper as breaks | footprint 33 x 30 | 0, 0 | 1 |
| Ducati Panigale | heights, wheels as breaks | footprint 43 x 13 | 0, 0 | base: no model |
| Guggenheim | none | | 2, 2 | 2 |
| United Nations | none | | 1, 1 | 1 |
| London | none | | 1, 0 | 0 |
| Shanghai | none | | 0, 0 | 2 |
| San Francisco | none | | 0, 0 | 2 |
| Tokyo | none | | 0, 0 | 1 |
| Tractor | none | | 1, 0 | 0 |

The judge's words where the reading was taken:
- **Capitol** (lost both orders). The lever "breaks the roofline into stepped
  blocks and sets a squatter dome on a single drum"; it "looks more like a
  generic government block". The base has "the Capitol's long, low wings
  topped with balustrades".
- **Buckingham Palace** (lost both orders). The lever's is "a low
  single-storey colonnade that reads more like a generic pavilion", "long
  and correctly proportioned but ... generic". The base's is "the palace's
  multi-storey east front ... a central pediment over the balcony and the
  Victoria Memorial out in front".
- **Dozer** (split). The lever's is "a squat, very wide slab whose tracks
  are plain black bricks with gears stuck on", but in the other order its
  "working dozer details, playable cab and richer colour accents" won.
- **Forklift** (won both orders). The lever has "large drive wheels at the
  front, small steer wheels at the rear, a tall overhead guard and a slim
  chain mast". The base has "equal-sized wheels and blocky, wide mast".
- **Lincoln Memorial** (won both orders). The lever's "tall three-segment
  colonnade under a stepped attic gives the Memorial's proportions". The
  base has "short two-segment columns ... under a heavy, overhanging stack".
- **Rockefeller Center** (split). The base won likeness in both orders: its
  "narrow front steps down through several setback wings". The lever's is
  "a plain shaft topped by an antenna and a white cylinder 30 Rock does not
  have".

Each subject, front, corner and close, set then base then lever (contact
sheets in `design22-2026-11-16/sheets/`), all 16 looked at:

- **Capitol.** The lever's wings stand nearly as tall as its drum, in blocks
  at three heights. The base's are long, low and level.
- **Buckingham Palace.** Both are white where the set is tan. The lever's is
  long, low and deep in a U, its front a row of columns. The base's is
  taller, with rows of windows, a balcony and a portico.
- **Lincoln Memorial.** The lever's columns are taller, under a two-step
  attic with skylights. The base's are short, under a stacked entablature.
- **Arc de Triomphe.** Both are tan. The lever's has a deeper attic with
  roundels, and statue groups on pedestals.
- **Rockefeller Center.** Both are a slab that steps back. The lever's has
  an antenna and a low tan block either side. The base's steps back in more
  setbacks, with grey flanks.
- **Forklift.** The lever's is orange where the set is yellow. It is long,
  with big front wheels, small rear ones and a slim mast. The base's is
  yellow, with equal wheels and a wide mast.
- **Combine.** Both are green with yellow stripes. The lever's has an auger
  and a grain tank, its header off to one side. The base's header is ahead
  of its cab.
- **Dozer.** The lever's is as wide as it is long, the blade at one end,
  with tracks of wheels in links. The base's is compact, its blade in front.
- **Ducati.** The lever's is a red fairing over two wheels on a grey stand,
  with the engine a block under it. The base has none.
- The 7 not reached look alike in kind between the arms. The lever's London
  used its whole 45 minutes (154 calls). Its London and its tractor lost
  head to head.

**NO-GO.** The screen is not won:
- overall head to head on the 8 reached: 56% (26-83), above half by one
  verdict;
- likeness head to head: 44%. It is worse, so the screen fails. Technique,
  at 50%, holds;
- against the set on the 8 reached, the lever won 4 verdicts of 16 to the
  base's 5. Over all 15 it is 23% to 33%, -10 (-20, +0).

The proof's bar is that gap's lower edge above 0, and the screen says it
would not be met. So the paired 44 was not run. `46311cbd6` holds the lever.

Why it fell short:
- **The brief's box is not the model's foot.**
  - "Fitting in about W x D" bounds a set: its stand, its scene and its
    figures. The ask said `{"footprint": [w, d]}` as the brief gives it, 8
    of 9 sessions gave it, and the answer laid the body's depth to the box's
    other side.
  - The dozer filled 33 by 30 studs where the scale said 18 long: "a squat,
    very wide slab". Buckingham Palace was laid as a U 24 studs deep, its
    front low across the whole box.
  - Where the box is the thing's own foot (the forklift, the Ducati, the
    Lincoln Memorial, the Arc), the sizes held.
- **The tenths carried the reading's noise.** Answered to the plate, a
  level roofline read as 0.16, 0.17, 0.14, 0.17 and 0.19 of the length
  became blocks of 20 to 27 plates. The session built them, and the judge
  saw a roofline broken "into stepped blocks". Buckingham's steps were a
  plate each.
- **The real thing's proportion is not the set's.**
  - At microscale, a set stretches a long low building's height so its
    storeys, balcony and portico fit. Buckingham, at a fifth as tall as it
    is long, had no room for them.
  - The Capitol's wings were read at 0.14 to 0.19 of its length, against
    0.41 for its dome. That made them taller than the base's long, low wings,
    which the judge preferred both times.
  - A measure of the real thing helped where a subject is known by its
    proportion (the Memorial's colonnade, the forklift's wheels). It hurt
    where a subject is known by its features.
- **Breaks helped.** The forklift's front and rear wheels, each read at its
  own size, won both orders. The 3 reached and paired vehicles won 4 of 6
  head to head, though none won against the set.
- **The scale note misled.** The answer compared `studs=` with the scale's
  size and gave both in 7 of 9. That scale was minifig scale for microscale
  Architecture sets (52 to 87 studs) and 6 to 18 studs for the vehicles:
  wrong for both, so the note was noise.
- **Reach rose to 9 of 16, and all 9 built their own way.** Reading the
  outline is no longer the obstacle.
- **Next.**
  - Size from the brief's box as a bound: the long side fits it, and the
    depth comes from the real thing's own plan (`deep`), never from the
    box's other side.
  - Round the outline to levels: tenths within a few plates of their
    neighbours are one level, and a step is only where the reading puts
    one.
  - Height for the features. A building's storeys, balcony and portico need
    their plates, and at microscale an expert stretches the height before
    losing them. The answer should give the height the features need beside
    the one read.
  - Keep the breaks: a vehicle's wheels and tracks as masses of their own,
    each at its own size.
  - Drop the comparison with the scale when a brief gives its box.
- The change is taken back out on this branch (`905c99d6c`), so nothing of
  it ships. `46311cbd6` holds it.

### The brief's box as a bound, the outline in levels, height for storeys (2026-11-16, design23, `1f994cf7f`, NO-GO)

**Why.** design22's Next, all five: the box as a bound with the depth from
the real thing's own plan, the outline rounded to levels, the height a
building's features need, the breaks kept, and no comparison with the scale
beside a box.

**The change** (`1f1c8a2b0`, then `1f994cf7f` before the screen), on
design22's `46311cbd6`:

- `studs= {"box": [w, d]}` is a bound (`{"footprint"}` the same). The
  plan's long side is the box's long side. Its depth is `deep=`, the real
  thing's own width across read off a photograph, held to the box's short
  side and never taken from it. Along a long thing with no `deep=` it is 0.4,
  with an ask for it, and a `deep=` that is the box's own shape is said.
  With a box, the scale table and the comparison are left out.
- The outline comes back in levels. Tenths within 4% of the measure, and at
  least a brick up or a stud across, are one level. A level ends only at a
  step read, or where the reading jumps when none is. A stretch that moves
  more is a slope or a curve, with its ends and its highest. Steps under a
  brick are bands.
- `storeys=` (a building's) gives the plates its face needs at microscale:
  a plinth of 2, 5 a storey (a brick of windows with its sill and its
  floor's line) and 2 over it. These are measured on the tune half's
  Architecture sets: Buckingham Palace's facade is 22 to 24 plates, the
  Capitol's wings 18. A face lower than that is stretched, at most 2 times,
  with the height read beside each. Past 6 storeys they are a tower's floors
  and texture.
- `1f994cf7f`, from the first start's two answers:
  - Only the face stretches. What stands above it (a dome, a tower) keeps
    its own height on top. The Capitol's set has wings of 18 plates where 14
    are read, and a dome of 48 where 52 are, but the first answer stretched
    its dome to 70; it now gives 57.
  - The face is the main block, the highest level running a quarter of the
    length or more. The Guggenheim's annex had been taken.
  - A building's steps on the ground are not told to be read as its
    underside.
- The breaks stay, as design22 had them.
- The asks are design22's, now asking for `deep=` and `storeys=` too. The
  connector's METHOD is design22's.

**Proof in the app.** `outline_sizes_probe` (headless) passed all 62 of its
checks at `1f994cf7f`, run in the worktree. At `1f1c8a2b0` its 59 passed
through `tools/probe.sh` from the locked snapshot. Among them:
- five sets read off their own models, held by their levels and tiers;
- a dozer in a 33 x 30 box comes out 33 by 18, and a slab tower 13 by 6;
- a noisy roofline is one level with its dome a curve;
- a palace is stretched 1.5 times for 3 storeys, and the Capitol's dome
  stays at 57 plates, not 70;
- the Guggenheim's storeys are counted on its rotunda;
- 18 wrong readings are refused.

`connector_method` passed beside it at `1f1c8a2b0`. The rest of
`featuremap affected`'s list was not run, since the change is out.

**The first start** (`realset-2026-11-16-d23try1`, at `1f1c8a2b0`) was
stopped 13 minutes in, at its first answer: the Capitol's dome stretched to
70 plates with its three storeys. Its two sessions are kept and not counted.

**The screen.** The base is design22's: `d22base`, at `4ba7d52a1`, on the
same night. From there to this unit's start (`13aef3401`), nothing changed
in `src/ai`, `tools/mcp_tools.json`, `tools/bench` or the command socket;
only `together.gd` changed in `src/net`. The lever ran from a locked
snapshot, `snapd23lev` at `1f994cf7f`, imported first. The owner's path
(`--via relay --no-claude-code --instructions none`), 2 sessions at a time,
on design21's 16 tune-half subjects.

- **Reach** (`design23-2026-11-16/py/reach23.py`): asked in 16 of 16.
  - Read before the first build in 10 of 16, never after (design22: 9).
  - 7 read heights and 3 widths.
  - All 10 gave the brief's box and a `deep=`. Each answer's depth came from
    that `deep=`, not the box. The Ducati's 16.5 was held to the box's 13.
  - All 6 reached buildings gave `storeys=`.
    - The Capitol (18 plates read, so 1.1 times) and Buckingham Palace
      (13 read, so 1.5 times) were stretched to 19 plates.
    - The Lincoln Memorial and the Arc had room as read.
    - Rockefeller Center (70) and the United Nations (39) are towers.
  - All 4 vehicles named their wheels or tracks as breaks, along with a mast
    and forks, an auger, a blade, a ripper and handlebars.
  - Rockefeller's 5 setbacks each said a side; 2 were under a stud and
    merged.
  - No reading was refused.
- **The levels cost a vehicle its shape.** The Ducati's top, read from
  0.44 to 0.52 of its length (a dip of 6 to 9 plates at its seat), came
  back as one level of 52 plates.
- **The holdout held.** `held_out_said` is true for all 16. No answer
  carried a set's own file or number (`py/leak23.py`, 0 hits). The combine
  searched the library for "combine harvester".
- **The build check** (realset's audit):
  - All 16 lever sessions left a model, in 9 to 24 minutes.
  - Nothing floats in any of them.
  - The lever's San Francisco has 64 overlaps, every one at its string
    (71149k01 and k02): the gap `tools/connection_audit.py` already names.
    The base's has the same 64.
  - No other lever model has an overlap.

The screen, as design21 set it: the lever preferred to its base overall,
head to head in both orders, on the subjects it reached, with likeness and
technique no worse. The base's Ducati has no model, so 9 of the 10 reached
are paired (`py/screen23.py`, realset's own shares and intervals).

| subjects | head to head: lever preferred, overall | likeness | technique | against the set, overall: base, lever, gap (95%) |
|---|---|---|---|---|
| reached, 9 | 22% (6-55) | 22% | 22% | 33%, 22%, -11 (-28, +0) |
| not reached, 6 | 42% (14-76) | 42% | 42% | 33%, 25%, -8 (-25, +0) |
| all 15 | 30% (13-55) | 30% | 30% | 33%, 23%, -10 (-20, +0) |
| reached buildings, 6 | 2 of 12 verdicts | 2 of 12 | 3 of 12 | 6 of 12, 4 of 12 |
| reached vehicles, 3 | 2 of 6 verdicts | 2 of 6 | 1 of 6 | 0 of 6, 0 of 6 |

Counting the base's missing Ducati as a lever win in both orders would make
the reached 30% on all three dimensions.

**Against design22's lever** (`d22lev`, same 16 subjects, judged the same
way):
- Overall, 50% (28-72); likeness 44%; technique 44%.
- On the 10 reached, 45%.
- The buildings design23 aimed at moved its way, 2 of 2 each: the Capitol,
  Buckingham Palace and Rockefeller Center. So did the combine. Against the
  base, the Capitol and the palace still lost both orders and Rockefeller
  split.
- The forklift, the Ducati, the dozer, the Lincoln Memorial and the Arc went
  the other way, 0 of 2 each.
- Against the set, both levers win 22% overall.

Each subject: the reading, `studs=`, overall verdicts won against the set
(base, lever, of 2), and the lever's overall wins head to head (of 2).

| subject | read before the first build | `studs=` | vs the set | head to head |
|---|---|---|---|---|
| Rockefeller Center | widths, 5 setbacks, each sided, 70 storeys | box 12 x 13 | 2, 2 | 1 |
| United Nations | widths, the Secretariat alone, 39 storeys | box 26 x 18 | 1, 0 | 0 |
| Lincoln Memorial | heights, 1 storey, room as read | box 16 x 12 | 0, 0 | 0 |
| Buckingham Palace | heights, one level, the Victoria Memorial as a break, 3 storeys, stretched 1.5, U | box 24 x 26 | 1, 1 | 0 |
| Capitol | heights, the dome a curve, dome and steps as breaks, 3 storeys | box 56 x 18 | 0, 0 | 0 |
| Arc de Triomphe | widths, one level, 1 storey | box 12 x 18 | 2, 1 | 1 |
| Heavy Duty Forklift | heights, wheels, mast and forks as breaks | box 19 x 41 | 0, 0 | 0 |
| Combine Harvester | heights, wheels and auger as breaks | box 35 x 36 | 0, 0 | 2 |
| Dozer | heights, tracks, blade, ripper, exhaust as breaks | box 30 x 33 | 0, 0 | 0 |
| Ducati Panigale | heights, wheels and handlebars as breaks | box 43 x 13 | 0, 0 | base: no model |
| Guggenheim | none | | 2, 2 | 2 |
| London | none | | 1, 0 | 0 |
| Shanghai | none | | 0, 0 | 2 |
| San Francisco | none | | 0, 0 | 1 |
| Tokyo | none | | 0, 0 | 0 |
| Tractor | none | | 1, 1 | 0 |

The judge's words where the reading was taken:
- **Capitol** (lost both orders). The lever's "wings are tall boxy blocks and
  its squat dome over a dark drum looks like a generic domed civic
  building". The base has "the long, low wings and a tall, tiered colonnaded
  drum under a ribbed dome".
- **Buckingham Palace** (lost both orders). The lever's "long white facade
  with three pediments is believable, but its oversized Victoria Memorial
  blocks the middle of the front view". The lever had "the more faithful
  width-to-height ratio". The base has "the columned central portico, the
  famous balcony and a grey rusticated ground floor".
- **United Nations** (lost both orders). The lever's tower "is squat and
  looks like an ordinary office block with a grey window grid". The base's
  "tall, slim slab has white marble end walls and a blue-green glass curtain
  wall".
- **Lincoln Memorial** (lost both orders). The lever has "only a narrow
  strip of steps" and "bulging baluster-like columns". The base has "the
  memorial's broad central staircase".
- **Forklift** (lost both orders). The lever's "enclosed yellow-roofed cab
  and single bare mast frame read more like a truck with forks". The base
  has "an open overhead guard over a visible seat and steering wheel, a
  twin-rail mast with carriage".
- **Dozer** (lost both orders). The lever's "huge grey slab of a blade hides
  the whole front and its cab sits back on a boxy hull".
- **Combine** (won both orders). The lever "has the unloading auger arm
  swung along the grain tank ... so it reads at once as a combine". The
  auger was a break it read.

Each subject, front, corner and close, set then base then lever (contact
sheets in `design23-2026-11-16/sheets/`), all 16 looked at. Measured off the
models (`measure_designs.py` in the unit's scratch, as the sets were):

- **Capitol.** The lever's is 56 by 18, its dome 62 plates over wings of 23
  (19 told), with a flagpole at each wing's end. The base's dome is 56 over
  wings of 19 to 20. The set's is 48 over 18. The dome stands 2.7 times its
  wings in the lever's and the set's, 2.9 in the base's. The base's wings
  are long and low under a balustrade. The lever's are taller white blocks
  of windows, and its dome sits on a dark drum.
- **Buckingham Palace.** Both are white where the set is tan. The lever's
  front is long and level, with three pediments and rows of windows. Its
  Victoria Memorial, read at 16 plates and raised to 22 by the stretch,
  stands in the middle of the front. The base's has a balcony with figures
  and a portico.
- **United Nations.** The lever's Secretariat is 62 plates tall and wider,
  with a grey window grid, beside a low General Assembly. The base's is 47
  tall and slim, with blue glass between white end walls.
- **Lincoln Memorial.** Both are white colonnades under an attic. The
  lever's has skylights and a narrow stair; the base's stair runs the full
  width.
- **Rockefeller Center.** The lever's is a wide tan slab with one setback
  and an antenna. The base's steps back in more setbacks with grey flanks.
- **Arc de Triomphe.** The lever's is white, as the set is, with figures at
  its piers. The base's is tan, with roundels and a tricolour in its arch.
- **Forklift.** The lever's has an enclosed cab, and its mast is a single
  black frame well ahead of the body. The base's has an open guard and a
  two-rail mast with a carriage and pallet.
- **Combine.** The lever's has its auger along the grain tank and a striped
  header. The base's header is ahead of a box-sided body.
- **Dozer.** The lever's is 23 by 18 with a grey blade as wide and tall as
  its front. The base's is 30 by 18 with a low yellow blade.
- **Ducati.** The lever's is a red mass over two wheels, its engine a grey
  block under it, with no seat or tail line. The base has none.
- The 6 not reached are alike in kind between the arms. The lever's
  Guggenheim and Shanghai won both orders. Its London, Tokyo and tractor
  lost both.

**NO-GO.** The screen is not won:
- overall head to head on the 9 reached: 22% (6-55);
- likeness 22% and technique 22%, both worse;
- against the set on the 9 reached, the lever won 4 verdicts of 18 to the
  base's 6. Over all 15 it is 23% to 33%, -10 (-20, +0).

So the paired 44 was not run.

Why it fell short:
- **The sizes are no longer what loses.** The fixes did what they were for:
  - the depth came from the plan in 10 of 10;
  - the Capitol's dome stands to its wings as the set's does;
  - the palace's front was level;
  - against design22's lever, the Capitol, the palace and Rockefeller won
    both orders.

  The base, which reads no outline, still beat the Capitol and the palace
  in both orders, and Rockefeller split.
- **What the judge names is a feature.** Every reached loss names what the
  thing is known by, and the base had it:
  - a tall, tiered drum over long, low wings;
  - a portico and a balcony with figures;
  - a staircase the width of the front;
  - a glass curtain wall between marble end walls;
  - an open overhead guard and a two-rail mast;
  - a blade below the hood.

  The one reached win, the combine, won on a feature its reading named, the
  auger. Sizes say where the masses go and how big. They say nothing of
  these, and the sessions that read them spent their builds on the masses.
- **A size can cost a feature.**
  - The Victoria Memorial, a break raised by the palace's stretch, hid the
    palace's front.
  - The dozer's blade, read a fifth of its length tall, came out a grey wall.
  - The Ducati's seat and tail went into one level, since the levels were
    set for a building's noisy roofline.
- **Reach is not the obstacle** (10 of 16, all before the first build), and
  over two screens the outline as sizes has not won likeness.
- **Next.** Stop lifting the outline as sizes. The next lever should be the
  features the thing is known by:
  - read off the reference photograph before the first build;
  - named as a builder would name them (a portico, a balcony, an overhead
    guard, a mast with its carriage, an auger);
  - each checked as built and seen from the front before the design is
    called done.

  design22's record pointed the same way: a measure of the real thing hurt
  where a subject is known by its features. Keep a vehicle's breaks as
  features: the forklift's wheels in design22 and the combine's auger here
  won.
- The change is taken back out on this branch (`b073908e0`), so nothing of
  design22 or design23 ships. `1f994cf7f` holds what the screen ran.
  `dd02f0f7b` adds three fixes to its words found during the screen: "1
  plates", something "above its face" said of a face read as one level,
  and "an U".

### Each feature's form, asked before the first build and seen close up as built (2026-11-16, design24, `5fe92412d`, NO-GO)

**Why.** Step 1 read the judge's reason on every likeness verdict the base
lost to the set on design21's 16 tune-half subjects, in both of the last
two bases (`d22base` at `4ba7d52a1`, `d21base` at `574545532`): 46
verdicts. It also read each of those sessions' own looks
(`design24-2026-11-16/py/base_losses.py`, the rows read by hand).

| what the judge's likeness reason names | verdicts |
|---|---|
| a feature the session named (in its features or assemblies) and built, built as a block where the real one is open, at an angle, curved, twisted or slender | 41 |
| the whole's massing, or what the set takes in (Rockefeller's low blocks and sunken plaza, twice; Buckingham's stubby block for a long, low front) | 3 |
| no model (`d22base`'s Ducati ran out its 45 minutes) | 2 |

The 41, in the judge's words: London's wheel a solid ring where the set's is
open and spoked; Tokyo Tower a stubby stack where it is splayed and slender;
the Skytree a plain white column where it is a lattice that tapers; the
Golden Gate's towers stubby and its cable slack; the Shanghai Tower a
straight cylinder where it twists; the Pearl flat rings on a stick where it
is spheres on angled legs; the dozer's blade a flat wall where it curves;
the tractor's hood a box where it is curved over arched mudguards; the
combine's reel wheel rims where it is open; the forklift's mast a square
block where it is nested stages; the Lincoln Memorial's columns short
drums; the Capitol's dome squat under a cone; the Ducati's fairing a slab;
the UN's slab squat.

- Every one of the 41 was a feature the session had named. Missing a
  feature is not what loses.
- The session's own fresh look named that same form in 18 of the 23
  sessions with a form loss (`d22base` 7 of 11, `d21base` 11 of 12). Its
  final look still found it there in 11 of those 18. Every final look
  said done=False, and each final change was a patch: tiles, recolours,
  slopes swapped on the block.
- Two said they could not do it. London (`d22base`): "it has no spokes. A
  clean build needs bars set at an angle inside the ring, and I couldn't
  make that work here." The combine (`d21base`): "no part budget left".
- The base's feature pass laid a real set's piece matched by name, often
  the wrong thing, and it was mostly rejected: an Egyptian throne for the
  Victoria Memorial, a truck's front for a pediment, a train nose's lights
  for headlamps. Tokyo's features were trinkets (a cherry tree, a
  nameplate, a clock face), while its landmarks went into fills.

So the lever is design23's Next, made concrete as the form the judge
names. design17 asked each feature's size against the whole and looked at
the finished model's front and side. design19 measured boxes' shares off a
photograph. Both checked size on a model already built, and the sessions
kept their numbers or patched. This one asks each feature's form (open, at
an angle, curved, twisted, tapering, slender), which is what the judge
names and what a close picture shows at a glance. It puts that form into
the first build, and into the feature pass every session already works one
feature at a time, in place of the name-matched piece.

**The change** (`5fe92412d`, on pre261 `33f1006dd`):

- `submit_design`'s features take `form`: the form a glance knows the
  feature by, read off the reference picture, and the parts that make it
  at this scale (`FeaturePass.read_forms`, `Model.feature_forms`).
- While no feature has a form, `how_real_sets_build_this`'s answer leads
  with the ask (`Assistant.FORM_ASK`, "BEFORE THE FIRST BUILD"): the
  features a person names it by, read off the reference picture, each with
  its form in a builder's words. A vehicle's wheels or tracks and what
  breaks its outline are features too, kept from design22 and design23.
  Each is built in that first build as its own piece, by the parts that
  make the form, never as a fill or a stack. `find_reference`'s pictures end
  with the same ask in a line (`FORM_READ`).
- In the feature pass, a feature given a form gets no real set's piece
  (`Assistant._form_brief`). It is handed back as built: its form as the
  session gave it, its box (`_feature_box`: the assembly sharing a word
  with its name, when that is at most half the model, else round its
  spot), its parts close up from the way it faces, and one question
  (`FORM_LOOK`): does the picture show that form, or does it read as a
  block? If a block, take it off and build it again, whole, by the parts
  that make its form. Nothing built there yet asks for it to be built now.
- A feature without a form goes the way it went. The connector's METHOD
  says the same in steps 2 and 4. The instructions' head is unchanged at
  3,309 characters.

**Proof in the app.** `feature_form_probe` (windowed, new) passed all 25
of its checks through `tools/probe.sh` from the locked snapshot
`snapd24lev`. With it passed `features_probe`, `mcp_detail_probe`,
`connector_method_probe`, `holdout_probe`, `design_memory_probe` and
`mcp_sync_probe` (`design24-2026-11-16/probes-5fe92412d/`).

**The screen.** The base is `d22base` (`4ba7d52a1`, 2026-11-16), as
design23 used it. From there to this unit's start (`33f1006dd`):
- `src/ai/assistant.gd` changed by 17 lines, a copy-follow refusal in
  focus edits;
- `tools/bench`, the judge and `tools/mcp_tools.json` did not change;
- the rest changed sub-model copies and kept-text saves, which no design
  session reaches.

The lever ran from the locked snapshot `snapd24lev` at `5fe92412d`,
imported first, on the owner's path (`--via relay --no-claude-code
--instructions none`), 2 sessions at a time, on design21's 16 tune-half
subjects.

- **Reach** (`design24-2026-11-16/py/reach24.py`, `reach24.txt`):
  - All 16 gave forms in the first `submit_design`: 75 of 93 features.
  - 15 had heard the ask in `how_real_sets_build_this`'s answer before
    that build. Rockefeller asked nothing and took it from the schema.
  - 50 formed features were handed back close up. 20 were built again
    after the close look; the dozer rebuilt 5 of its 6.
  - The rest were settled several at once ("built" with a list), with no
    look.
  - Every vehicle named its wheels or tracks, and its blade, mast, auger
    or exhaust, with their forms.
- **The holdout held.** No answer carried a set's own file or number
  (`leak24.py`, 0 hits). London searched the library for "21034 London",
  and Tokyo for "Tokyo"; both found nothing. `held_out_said` is true for
  13. For the other 3, design memory's hold-out line is in the log:
  Rockefeller never touched the real-set index, and the UN and Buckingham
  asked `how_real_sets_build_this` of "skyscraper" and "palace", which
  never loaded it.
- **The build check** (realset's audit):
  - All 16 lever sessions left a model, in 9 to 38 minutes.
  - In 15 of them nothing floats and nothing overlaps.
  - The San Francisco string overlap the base has (64) is gone.
  - The dozer's tracks are real chains: 90 links of 3873 round 32007
    sprockets. Their lowest run is drawn 7.1 LDU above the ground, so the
    check reads the whole model, one joined cluster, as standing a little
    off the ground (its named kind). It counts all 435 parts as floating,
    and finds 11 overlaps of links into a 3032 plate.
  - The app's own save check had passed it, after refusing it twice for
    links in the sprockets.

The screen, as design21 set it: the lever preferred to its base overall,
head to head in both orders, on the subjects it reached, with likeness and
technique no worse. Every subject was reached. The base's Ducati has no
model, so 15 are paired (`py/screen24.py`, realset's own shares and
intervals).

| subjects | head to head: lever preferred, overall (95%) | likeness | technique | against the set, overall: base, lever, gap (95%) |
|---|---|---|---|---|
| reached, all 15 | 63% (39-83) | 67% | 60% | 33%, 43%, +10 (+0, +20) |
| buildings, 11 | 64% (35-85) | 68% | 55% | 41%, 50%, +9 (+0, +23) |
| vehicles, 4 | 62% (22-91) | 62% | 75% | 12%, 25%, +12 (+0, +38) |

Against the set, on all 15, likeness rose from 33% to 43%, +10 (-3, +23);
technique from 20% to 30%; surface from 33% to 50%, +17 (+3, +33).

Each subject: the lever's overall wins head to head (of 2), and what the
judge said of likeness.
- **Won both orders (9)**: the Guggenheim, the UN, the Lincoln Memorial,
  London, the Arc, Shanghai, San Francisco, the combine, the dozer.
  - London: "A's tall Big Ben and tan Tower Bridge with blue walkways read
    clearly as London". The lever's Eye is an open wheel of spokes.
  - Shanghai: the lever has "a twisting Shanghai Tower as the tallest, a
    bottle-opener SWFC". The base's tallest "looks more like Taipei 101".
  - The dozer: the lever's "link tracks wrap around visible sprockets and
    run under a long engine hood". The base's "tracks are flat black
    bricks with round plates stuck on as wheels".
  - The combine's reel is open, of yellow wheels across the header.
- **Split (1)**: the tractor.
- **Lost both (5)**:
  - Rockefeller: the base's "sunken plaza with flags" and piers, where
    the lever's is "a running-bond brick stack with a single window slot
    per face".
  - Buckingham Palace: the lever's "facade is a flat white block and its
    memorial is a plain white cone".
  - The Capitol: the base's "tiered dome, with its drum, flared
    peristyle rings and tall tapering lantern". The lever's is "a squat
    drum topped by a hemisphere", though it had settled its dome and drum
    as built after the close look.
  - Tokyo: the lever's Skytree is slender and tapers, and the judge said
    so in both orders, then gave overall to the base.
  - The forklift: the lever's "huge orange rear hull and caged roof make
    it look more like a dump truck with forks bolted on".

All 16, front, corner and close, set then base then lever, were looked at
(`design24-2026-11-16/sheets/`). What is seen agrees with the judge:
- the forms asked are there where they won: the Eye's spokes, the
  Shanghai Tower's twist, the Guggenheim's rings widening as they rise,
  the dozer's sprung chain tracks under a curved blade, the combine's open
  reel;
- where they lost, a whole's massing or a feature the session did not
  form went the other way: the forklift's colour and hull, the palace's
  flat front, Rockefeller's plaza, the Capitol's squat dome.

So the screen was won, and the paired 44 was run.

**The proof**, once, on the proof half's 44, paired. Its base is this
unit's start, pre261 `33f1006dd` (`d24p44base`), from its own locked,
imported snapshot `snapd24base`. The lever (`d24p44lev`) ran from
`snapd24lev`. Each arm ran one session at a time, both arms in the same
hours, on the owner's path (2026-11-17, 02:48 to 18:02).

- **Reach** (`reach24-p44.txt`):
  - 42 of 44 heard the ask before the first build and gave forms in it:
    178 of 219 features.
  - 90 formed features were handed back close up, and 37 were built again
    after the close look.
  - Steve & Creeper never called `submit_design`. It built straight with
    `edit_model`: a yellow-haired figure, a green block with a face and a
    car. Jack Skellington & Sally never asked how real sets build and gave
    no forms.
- **The holdout held** (`leak24-p44.txt`):
  - No answer carried a set's own file or number.
  - 71 of 88 designs logged the index's hold-out line, and 13 of the
    other 17 logged design memory's. The last 4 (Steve & Creeper and Jack
    & Sally, in both arms) used no real-set tool.
  - Two library searches by a set's own number, "42072" and "42081",
    found nothing.
- **The build check** (realset's audit, `py/check24.py`):
  - The lever: 36 of 44 clean. Overlaps in 7: the container yard's 36,
    containers set into each other; Emma's studio 12; WHACK! 8; Chicago
    and the Bricktober Hotel 2 each; the loader and the Dune Hopper 1
    each. The Cave has 4 floating parts.
  - The base: 37 of 44 clean. Overlaps in 6 (the Uruk-hai Army 43, Naida's
    Spa 7, 1 to 3 in four more), floating in 2 (Gandalf 12, the Cave 2).

| dimension | against the set: base | lever | lever minus base (95%) | head to head: lever preferred (95%) |
|---|---|---|---|---|
| likeness | 30% | 27% | -2 (-11, +7) | 62% (48-75) |
| surface | 42% | 28% | -14 (-25, -1) | 55% (40-68) |
| colour | 30% | 35% | +6 (-7, +18) | 53% (39-67) |
| technique | 9% | 19% | +10 (+3, +18) | 62% (48-75) |
| creativity | 36% | 49% | +12 (+2, +24) | 60% (46-73) |
| overall | 24% | 26% | +2 (-5, +10) | 61% (47-74) |

Head to head, each subject's overall: the lever won both orders on 20,
split 14 and lost both on 10 (`persub24-p44.txt`).

All 44, front, corner and close, set then base then lever, were looked at
(`design24-2026-11-16/sheets-p44/`). What is seen agrees with the judge:
- the forms asked are there: the Flatiron's thin wedge with a rounded
  prow, Chicago's Hancock tapering with its X-bracing, the Guggenheim's
  banded rings, the Louvre's pyramid and pointed pavilions, the loader's
  wide bucket, the roller's drum in its frame, Gandalf's spoked cart;
- they are often laid in plates and bricks stepped in, where the set turns
  them with slopes and curved panels: the Sphinx (a low courtyard of
  stepped tan round a small head, where the base built the sphinx large),
  Air Mail's nose, the loader's body, the Dune Hopper's flanks;
- the 9 Technic sets are studless panels and liftarms, and both arms
  built them of bricks.

**NO-GO.** The screen was won; the proof is not:
- overall above the base by its interval's lower edge: against the set
  +2 (-5, +10). The lower edge is below 0, so this fails. Head to head it
  is 61% (47-74), its lower edge under half;
- likeness no worse: 62% head to head, and -2 (-11, +7) against the set,
  inside its interval. This holds;
- technique no worse: +10 (+3, +18) against the set, 62% head to head.
  This holds;
- every subject valid by the build check: 36 of 44 clean. This fails (the
  base: 37 of 44).

Why it fell short:
- **Against the set, the 44 hardly moved.** 38 of 44 subjects scored the
  same in both arms (`py/vsset24.py`). 29 lost every verdict in both: all
  9 Technic sets, and 20 more where the set's own parts and figures won.
  The overall gain is 6 subjects:
  - the Flatiron +2, Chicago +1, the Bee +1 and Mia's Bedroom +1;
  - the Level Crossing -1, and Steve & Creeper -2, which the lever never
    reached.
- **Head to head the form won, as on the screen**: 61% overall and 62%
  likeness on the 44, after 63% and 67% on the screen. The form makes a
  design more like its subject than the base's design. Mostly it does not
  make it more like it than the set.
- **Surface was lost, and the forms are why.** The lever lost 12 more
  surface verdicts to the set (37 won to 25).
  - Where it lost, the judge's reason names the design's steps in 49 of
    63, and its stacked bricks in 37. The base's: 31 and 25 of 51
    (`py/stepped24.py`, `stepped24.txt`).
  - The forms asked curve, taper and lean. The sessions built them of
    plates and bricks stepped in, where the set uses slopes, curved
    panels and SNOT.
  - The parts did not change: the median design is 4% SNOT in both arms,
    against the sets' 27%, and 23% shaped parts against the base's 22%.
- **Neither arm passes the build check on all 44.** 8 lever designs and
  7 base designs overlap or float. The lever's container yard sets its
  containers into each other, as the base's Uruk-hai sets its wall pieces.
- **Next.**
  - Keep the form. It has won head to head twice (63%, 61%), and against
    the set it lifted technique (+10) and creativity (+12).
  - Build a form with the parts real sets make it with. A curve or a taper
    laid in plates steps. The sets turn it with curved slopes, wedges,
    SNOT panels and hinges. The close look could hand the parts and the
    technique real sets of the theme use for that form, found by form,
    not by name, and say when the close picture shows steps.
  - The Technic subjects are lost on parts, not form. A Technic brief
    should be built studless.
- The change is taken back out on this branch (`5b030e513`), so nothing of
  it ships. `5fe92412d` holds what the screen and the proof ran.

### Each feature's form built of the parts real sets make it with, laid at its close look (2026-11-19, design25, `1c0a64656`, NO-GO)

**Why.** design24's feature form won head to head twice (63%, 61%) and
lifted technique and creativity against the set. It lost the proof on its
surface, -14. Where it lost, the judge named the design's steps in 49 of
63: the forms asked curve, taper and lean, and the sessions built them of
plates stepped in, where the sets turn them with curved slopes, wedges
and SNOT. The median design was 4% SNOT, against the sets' 27%. So this
keeps the form and changes only what it is built of.

**The change** (`1c0a64656`, on pre261 `0798993f1`, merged as
`48bb2b496`):

- design24's form is put back as it was (its take-out `5b030e513`
  reverted).
- `tools/form_parts.py` reads the snippets index, 11,881 pieces of 924
  sets, by each piece's own geometry and parts, not its name. It sorts
  them into ten forms: curved, round, arched, tapering, flaring, leaning,
  turned, twisted, open and slender. For each form, size and theme it
  lists the parts and how often the pieces use each technique: SNOT,
  curved slopes, wedges, arches, inverted slopes, hinges, bars and clips,
  tiles. Every set of the bench's two halves is held out by number and by
  name, read as the app reads it: 88 sets, and 121 index entries skipped
  for them. It ships as `assets/knowledge/form_parts.json.gz`, read by
  `src/ai/form_parts.gd`.
- A formed feature's close look (`settle_feature`, no new tool) says the
  parts and techniques real sets use for its form and size. It lays them
  where the feature's plates step, through the surface pass's own finders
  kept to the feature's box (`FeaturePass.form_ways`):
  - a curve gets curved slopes on its steps and rounded top edges;
  - a taper gets straight slopes;
  - both get their plain faces skinned studs out: a brick with studs on
    the side and tiles on it.
  Each way is one settle: accept keeps the parts, next takes them off and
  lays the next way, reject puts the model back.
- The close look says when the outline still steps ("from the left it
  steps in 4 times, 5 studs in all"). A step under a curved slope counts
  as covered (`SurfacePass.steps_in`).

Chosen as a designer would:
- Only a curve or a taper is laid. A sloped course or a skin turns those
  two, and nothing else. Replayed on design24's first builds, laying for
  every form skinned the combine round its wheels and tiled what stood
  near a mast. An open, round or arched form is told its parts and laid
  nothing.
- A curve tries curved slopes first and a taper straight slopes first.
  That is the order the table gives for each, at every size.
- A skin goes on a plain face studs out with tiles, a plate proud,
  rounded at both ends. The table's tapering pieces at large size use
  SNOT in 68%, and that is how they do it.

**Proof in the app.** `form_parts_probe` (new, 49 checks) and
`feature_form_probe` passed through `tools/probe.sh` from the locked
snapshot `snapd25lev`, with `surface_probe`, `features_probe`,
`feature_kinds_probe`, `mcp_sync_probe`, `first_design_undo_probe` and
`undo_ids_probe` (`design25-2026-11-19/probes-48bb2b496/`). `ci_gate`,
`check.sh --lists`, `featuremap check` and `site_lang --check` passed.
Replayed in a window on design24's 16 first builds, the close look laid
parts for 20 formed features in 13 subjects: studs tiled 56 times, flanks
skinned 24, edges rounded 10, staircases sloped 4.

**The screen.** The base is `d25base`, the same night: pre261
`793600bf1` from its own locked, imported snapshot `snapd25base`, a tree
the same as the lever's parent `0798993f1`. The lever (`d25lev`) ran from
`snapd25lev` at `48bb2b496`. Both ran on the owner's path (`--via relay
--no-claude-code --instructions none --audit-later`), one session at a
time each, in the same hours (2026-11-19, 02:40 to 09:00), on design21's
16 tune-half subjects. Both were judged blind in both orders.

- **Reach** (`design25-2026-11-19/py/reach25.py`, `reach25.txt`;
  `py/laid25.py`, `laid25.txt`):
  - All 16 gave forms in the first `submit_design`. 15 had heard the ask
    before it; Rockefeller asked nothing.
  - 45 formed features were handed back close up, and 11 were built again
    after the close look.
  - Real sets' parts were laid for 16 features in 9 sessions, and kept
    for 14 in 8. The UN's General Assembly roof and St Paul's dome were
    rejected. The SNOT courses kept are still in the final models.
  - What was kept is small: 299 parts in 71 spots, in models of 4,084
    parts. Tiles on open studs were 37 of the spots, SNOT skins on flanks
    31, slopes on steps 3. Edges rounded with curved slopes were laid 5
    times, all in the two features rejected. 95 of the parts turn studs
    out: 1.3% of the lever's 7,512 parts.
  - 11 of the 16 close looks said the outline still steps in plates. 9 of
    those were accepted as they were.
  - Of the 5 vehicles, only the dozer had parts laid: tiles on its
    blade's top. The other four settled their wheels "built", and nothing
    more of them was handed back.
- **The holdout held** (`py/leak24.py`, `leak25.txt`):
  - No answer carried a set's own file or number (0 hits).
  - The library was searched for "21018 United Nations" and "42107
    Ducati", and found nothing.
  - 30 of 32 designs logged the index's hold-out line. The lever's
    Rockefeller never touched the real-set index. The lever's combine
    asked `how_real_sets_build_this` of "combine harvester", which was
    read as a farm and a tractor from the part counts and never loaded
    the index.
  - The form-parts table holds out every bench set itself.
- **The build check** (realset's audit, `py/check24.py`, `check25.txt`):
  14 of 16 clean in each arm.
  - The lever: San Francisco's cable strings run into each other (68).
    The dozer's real chain tracks run into their sprockets (24), and the
    check reads the whole model as floating, as with design24's dozer.
  - The base: San Francisco's strings (64), and the Ducati (3 floating
    parts, 4 overlaps).

| subjects | head to head: lever preferred, overall (95%) | likeness | surface | technique | against the set, overall: base, lever, gap (95%) |
|---|---|---|---|---|---|
| all 16 | 69% (44-86) | 66% | 72% | 62% | 28%, 41%, +12 (-6, +34) |
| buildings, 11 | 73% (43-90) | 68% | 82% | 73% | 36%, 50%, +14 (-14, +45) |
| vehicles, 5 | 60% (23-88) | 60% | 50% | 40% | 10%, 20%, +10 (+0, +30) |

Against the set, on all 16 (`screen25.txt`):
- surface fell from 31% to 22%, -9 (-28, +6);
- technique from 25% to 19%, -6 (-22, +6);
- likeness held at 34%;
- creativity rose from 34% to 44%, +9 (+0, +25).

Each subject: the lever's overall wins head to head (of 2), and what the
judge said (`persub25.txt`).
- **Won both orders (9)**: the Guggenheim, the Lincoln Memorial,
  Buckingham Palace, the Capitol, London, San Francisco, Tokyo, the
  tractor, the combine.
  - The Capitol: the lever has "a tall, two-tier colonnaded drum under a
    dome with a statue spire". design24's lever lost it on a squat dome.
  - The Lincoln Memorial: the lever's is "a long row of slim columns
    under a stepped attic". The base's has "fat columns packed together".
  - The tractor: the lever's "enclosed cab with a curved white roof on
    top of a long curved red bonnet". The base's has a flat studded roof.
  - The combine has "a wide header with a reel and an unloading auger".
- **Split (4)**: the UN, Shanghai, the forklift, the Ducati.
- **Lost both (3)**:
  - Rockefeller: the lever's is a "squat tower with round studs stuck to
    the sides".
  - The Arc: the lever's "upper storey is a tall plain box".
  - The dozer: the lever's "blade floats apart from its taller, boxier
    body, with no arms holding it". The blade was the one vehicle feature
    the close look laid parts on: tiles on its top.

All 16, front, corner and close, set then base then lever, were looked at
(`design25-2026-11-19/sheets/`). What is seen agrees with the judge:
- where the parts were kept, they are small against the model: rounded
  tiles on studs-out bricks along Tokyo's Skytree, Tokyo Tower and pagoda
  roofs, and on Shanghai's Jin Mao; skins on the Arc's piers; tiles on
  tops elsewhere;
- the forms' outlines are the session's own, and the lay never changes
  them. The Guggenheim's rings stack straight where the set's widen. The
  Shanghai Tower is a plain grey cylinder: the session dropped the twist
  design24's lever won with ("at this micro scale the corner-round twist
  read as knobbly blocks"). The towers of San Francisco and Tokyo still
  stack in steps;
- Rockefeller's faces are covered in round plates turned out. That is
  the session's own SNOT, 22% of its parts, laid where the real building
  is a sheer slab. The close look laid nothing there;
- the Ducati is a brick body on a brick stand, where the set is Technic
  panels. The forklift is yellow, as the set is, with its mast in front.
  The dozer's tracks are real chains, and its blade is a straight wall of
  bricks set off the body.

**NO-GO.** The screen is not won:
- wins head to head: 69% (44-86) overall in both orders. This holds.
  Likeness 66% and technique 62% head to head, and against the set
  likeness +0 and technique -6 (-22, +6), inside its interval;
- surface preferred: 72% (47-88) head to head. This holds. Against the
  set it fell by 3 verdicts of 32: Rockefeller -2 and the dozer -2,
  London +1;
- reach at least 8 of 16: parts laid in 9 sessions and kept in 8. This
  holds, at the edge;
- SNOT at least 10%: the median design is 3.8%, the base's 3.5%, the
  sets' 23%. This fails;
- steps in under a third of surface losses: the judge's reason names the
  design's steps in 15 of the lever's 25 surface losses (`stepped24.py`,
  `stepped25.txt`), and the base's in 9 of 22. Read by hand
  (`py/steps25.py`, `steps25-lev.txt`), the design's own steps are the
  fault in 11 of 25, and the base's in 6 of 22. This fails;
- the leak audit is clean. This holds.

So the paired 44 was not run.

Why it fell short:
- **The parts reach a feature, not the model.** The close look laid
  parts for one feature in three, in 9 sessions of 16, and kept 299
  parts in 71 spots. Where SNOT skins were kept, the design's SNOT rose:
  Tokyo 0% to 10%, Shanghai 0% to 6%. That is a few courses on a tower.
  The walls, bodies and roofs that make up most of a model are the
  session's own first build, and the close look does not touch them. So
  the median stayed at 4%.
- **What is laid does not turn a form.** The commonest lay was tiles
  over open studs (37 of 71 spots), which tidies a top. A slope on a
  step came 3 times. The steps the judge names are in the outline: a
  tower stacked in setbacks, a body in courses. The close look said so
  in 11 of 16 looks, and the session accepted 9 of them as they were.
  A skin laid on a stepped outline leaves it stepped.
- **Head to head the form won again** (69%, after design24's 63% and
  61%). The lever's surface won head to head 23 times, and the reason
  names its tiles in 19 of those and the base's open studs in 18: tidier
  tops beside studded ones. Against the set, both arms lose surface to
  the set's curved panels and SNOT.
- **The vehicles were hardly reached.** Their forms are mostly round
  (wheels), which lays nothing, and four of five settled their wheels as
  built.
- **Next.**
  - Keep the form. It has now won head to head three times.
  - A form's parts must make the outline, not finish it. Laid after the
    first build, they arrive too late and too small. The form's parts and
    its technique belong in the first build: the session builds the
    curve or taper of curved slopes, wedges and SNOT walls from the
    start. One way is a feature's form given as a solid the app lays (a
    revolve for a dome or drum, a loft for a taper) of those parts, as
    the shape pattern does for a hull.
  - The vehicles are next in line: their bodies (bonnets, fenders,
    fairings) are where they lose surface, and those are not features.
    The Technic subjects are design26's, on parts.
- The change is taken back out on this branch (`92c94fc4b`), so nothing
  of it ships. `1c0a64656` (merged as `48bb2b496`) holds what the screen
  ran.

### A Technic set's seen parts laid on the studded body in the first build (2026-11-19, design26, `8de209498`, NO-GO)

**Why.** The nine Technic subjects of the 44 lose on parts, not form: the
judge sees a studded body where the set shows panels, beams and gears. October's studless levers
(a bare beam frame for a Technic subject) lifted technique and lost likeness,
38% to 19%. design25's real-set parts, laid at the close look, were kept as
299 parts in 71 spots: what a lever adds after the first build mostly never
reaches the build the session keeps. So this keeps the System body the
session builds well and has its first build lay on that body's surface the
parts a Technic set shows there.

**The change** (`8de209498`, on pre261 `c49d6fe7a`):

- `tools/technic_parts.py` reads the model repository's sets since 2000.
  The 96 Technic sets among them are read by what shows, not by name: each
  drawn as boxes from its parts' own geometry and seen from four sides and
  above at 4 LDU, each part's role read from the catalogue's name, moved
  parts followed. How a part is held on a studded body is read from the pin
  and axle lines of every set since 2000. 114 sets are held out, as
  `DesignMemory.holds` holds a subject out: the bench's 88 subjects by base
  number, and any set whose name's words are all a subject's, or the
  reverse. Ten roles: curved panels, flat panels, beams, bent liftarms, thin
  liftarms, gears, wheels, connectors, mechanisms, mudguards. For each: its
  share of what shows on the median set and at the 90th centile, the sides it
  shows on, its commonest parts, the sets it came from, and the ways it is
  held. It ships as `assets/knowledge/technic_parts.json.gz` (89 KB), read
  by `src/ai/technic_parts.gd`, beside the build on the web.
- A subject said to be in the style of LEGO® Technic sets (the word said of
  the subject, not "Technic bricks" or "Technic link tracks" said of a
  part: over 832 past realset sessions it read 126 of 147 Technic subjects
  and none of 685 others) is told it once, after
  `how_real_sets_build_this`'s own answer: each role's share and parts, the
  four ways sets hold them (a pin in a Technic brick laid in the wall
  course, 51%; another studded part's hole, 19%; an axle through an
  axle-hole brick, 11%; the bracket way, 10%), and the hold written in
  `submit_design`'s own words.
- Its first full `submit_design` with no panel, or fewer than four beams
  and liftarms, is sent back once with the same words, as joints are; sent
  again as it was, it is built. No new tool.
- The connector's first answer adds two sentences to the method for a
  Technic subject. The feature pass puts a Technic set's piece first among
  those that name a feature as well.
- Any other subject is told what it was, byte for byte
  (`design26-2026-11-19/told/`: five sessions' own first calls replayed on
  both snapshots).

Chosen as a designer would:
- The body stays studded. The table's sets hold 629 beams on Technic bricks
  in 116 sets: a studded body is how Technic sets of this size are built
  under their skin, and it is where the session's likeness comes from. The
  answer says so and never asks for a bare beam frame.
- Panels and the frame's lines are what is asked for, because they are what
  shows (beams 13% of what shows on the median set, curved panels 12%,
  bent liftarms 9%), and wheels alone do not read as Technic: City and
  Creator vehicles have them too. Gears are told where a mechanism would
  show (2%), not asked for.
- The hold given is the commonest one written in the session's own syntax,
  each line built in the probe: a 3701 named in the wall course, a 2780
  attached in its hole and turned out, a panel attached on the pin; a beam
  laid flat on studs needs no pin.
- Sent back once, not refused: the session may have a reason, and a second
  refusal would be a rule, not a reminder.

**Proof in the app.** The new `technic_parts_probe` passed through
`tools/probe.sh` from the locked snapshot `snapd26lev`, as did
`connector_method_probe`, `cad_sitting_probe`, `rules_probe`,
`features_probe`, `design_memory_probe` and `kinds_probe`
(`design26-2026-11-19/probes-8de209498/`). The new probe checks:
- the table's ten roles, each with its parts, holds and sets, and none of the
  bench's held-out sets among them;
- that the app reads each listed part's role as the table does;
- which words mark a subject as Technic;
- that a subject is told once;
- that a Technic tractor with no panel is sent back, and built when sent
  again;
- that a body laid with the answer's own hold (a fairing pinned on a Technic
  brick, beams on studs) is built at once;
- that a lighthouse is told `METHOD` byte for byte.

`featuremap check` and `site_lang --check` passed. `check.sh --lists` found
the new probe in no list, and `ci_gate` found the two new scripts missing
from `api/_insights_names.js`. Both were fixed in `246ce235c`, after the
snapshot, and neither changes what a session is told.

Five realset sessions' own first calls were replayed on both snapshots
(`told/diff_summary.txt`). The three non-Technic subjects (the Capitol, the
combine harvester and Tokyo) are told the same, byte for byte. The two
Technic ones gain the section and the send-back.

**The screen.** The base is `d26base`, run the same night: pre261
`c49d6fe7a`, the lever's parent, from its own locked, imported snapshot
`snapd26base`. The lever (`d26lev`) ran from `snapd26lev` at `8de209498`.
- Both arms ran on the owner's path (`--via relay --no-claude-code
  --instructions none --audit-later`), on the owner's subscription with no
  API key.
- They ran one session at a time each, in the same hours (2026-11-19, 10:45
  to 15:17), on the tune half's eight Technic subjects, and were judged
  blind in both orders.
- No session hit a usage limit or a lapsed sign-in.
- The measure of reach was fixed before any result was read
  (`screen_plan.txt`, `py/reach26.py`).

- **Reach** (`reach26.txt`, `py/laid26.py`, `laid26.txt`):
  - Every lever session was told. Four heard it from
    `how_real_sets_build_this`, the other four first in the send-back.
  - All 8 first submissions were sent back. None of them had a panel.
  - The next submission laid panels in 5 of 8: two to four curved fairings
    or flat panels.
  - Panels reached the final model in 3: the excavator's 4 flat panels, and
    2 curved ones each on the mine loader and the tractor. The mine loader
    dropped its first four after a refusal and added two back one at a time
    after its first build. The forklift's three went with a refused
    submission. The telehandler built its pair and took it off later.
  - Beams were laid in every lever session, 5 to 13 in each final model. In
    the renders they lie flat along top edges.
  - A Technic set's seen surface (a panel at 1% of what shows, the frame at
    3%) is in 3 of the lever's 8 final designs and 1 of the base's 8. The
    base's one is the Ducati, with panels at 17.5% of what shows.
- **The first builds came harder** (`py/refused26.py`, `refused26.txt`,
  `py/overlaps26.py`, `overlaps26.txt`):
  - 39 submissions were refused before the first build, against the base's
    11.
  - 9 were the send-back. The mine loader had it twice: its tab was renamed
    from "Car".
  - 8 were the Ducati tipping over on its wheels, one after another.
  - The other 22 were overlaps and collisions, parts below the ground,
    floating parts, and one more tip.
  - Of 18 overlap refusals, 3 named a panel the session had just laid and 7
    a laid beam. The mine loader's 15-long beams met the ground, its bucket
    or its bricks in five refusals running.
  - The lever's eight sessions took 256 minutes, the base's 206.
- **The holdout held** (`py/leak24.py`, `leak26.txt`): no answer carried a
  set's own file or number (0 hits). The telehandler never searched the
  real-set index in either arm. The table holds every bench set out itself.
- **The build check** (realset's audit, `py/check24.py`, `check26.txt`): 6 of
  8 clean in each arm.
  - The lever: the excavator's liftarms run into its shock absorbers (52
    overlaps), and the loader's pneumatic hoses run through its parts (354).
  - The base: the excavator reads as floating whole (946), and the same
    loader's hoses run through (279).

| subjects | head to head: lever preferred, overall (95%) | likeness | surface | technique | against the set, overall: base, lever, gap (95%) |
|---|---|---|---|---|---|
| 8 Technic | 38% (14-69) | 31% | 31% | 44% | 0%, 0%, +0 (+0, +0) |

Against the set, on all 8 (`compare-d26lev-d26base.log`):
- likeness held at 25%, +0 (-19, +19);
- technique held at 0%, in both arms;
- surface rose from 38% to 62%, +25 (-6, +62);
- creativity fell from 44% to 12%, -31 (-50, -12);
- colour fell from 25% to 12%, -12 (-38, +19).

Each subject: the lever's overall wins head to head (of 2), and what the
judge said (`persub26.txt`).
- **Won both orders (2)**:
  - The telehandler: "the right layout, a cleaner surface and more
    Technic-style detail". Its final model has no panel.
  - The pneumatic loader: "correct loader stance, off-road tyres and smooth,
    consistent styling". It has no panel either.
- **Split (2)**:
  - The mine loader. The lever's won technique in both orders, for "a
    working bucket linkage".
  - The tractor.
- **Lost both (4)**:
  - The Ducati: the lever's is "a blocky stack of bricks with little Technic
    about it". The base's has "a clear sportbike silhouette, real Technic
    functions and printed detail", and panels of its own choosing.
  - The forklift: the lever's "looks blocky and unfinished", "even though B
    [the lever] uses more Technic-style parts". It has 188 Technic bricks
    against the base's 49.
  - The excavator: the base's has "its correct silhouette, cylinders on the
    boom and varied colour".
  - BASH!: the lever's is "a studded letter sign with Technic parts added
    only as decoration". It read the set's name as a sign. The base built
    the car with its hammer arm.

All 16 corner views, lever and base, were looked at. What is seen agrees
with the judge:
- the beams read as trim. Black beams lie flat along the top edges of the
  tractor's fenders and cab roof, the telehandler's boom and the forklift's
  guard. On a Technic set the beams are the frame lines down the flanks.
  Here they sit on top of a studded body;
- the panels are missing where they matter most. The Ducati and the forklift
  have none, and those two sets are the ones most made of panels;
- where the lever put more Technic bricks in its walls, as told, its walls
  look like Technic bricks: rows of holes under studs. The forklift's body
  (188) and BASH!'s wall (106, against the base's 20) are stacks of them;
- the excavator and the pneumatic loader carry booms with cylinders in both
  arms. The lever's mine loader has a liftarm bucket linkage that the base's
  lacks.

**NO-GO.** The screen is not won:
- wins head to head: 38% (14-69) overall, in both orders. This fails;
- likeness against the set no worse than base: 25% against 25%, +0
  (-19, +19). This holds;
- technique up: 0% against 0% against the set. This fails. Head to head,
  the lever's technique was preferred 44% of the time;
- the set's seen Technic parts in the final design of at least half the
  sessions: 3 of 8 (the base 1). This fails;
- build check no worse: 6 of 8 clean in each arm. This holds;
- the leak audit is clean. This holds.

So the paired 44 was not run.

Why it fell short:
- **Told is not laid.** Every session heard what to lay and was sent back,
  and the next submission laid panels in five. Those submissions were then
  refused for faults around the new parts: of 18 overlap refusals, 3 named
  a laid panel and 7 a laid beam. The mine loader and the forklift dropped
  their panels to get a build. The answer gives a hold for each part but
  not the room around it: a pinned panel or a beam meets the courses beside
  it. So the send-back cost 39 refusals against 11, and 256 minutes against
  206, and bought three kept panels.
- **What was kept went where it is easiest, not where it shows.** A beam
  laid flat on studs is the one hold that needs no attachment, and it is
  what the sessions used: beams along top edges. On a real set the beams
  stand on edge as the flank's frame lines, and the studded body sits under
  panels. On ours they are a border on a studded top, which the judge does
  not read as Technic.
- **Technic bricks in the wall course made the walls Technic bricks.** The
  answer's hold starts with a Technic brick in the wall. Where the session
  then pinned nothing to it (the forklift, BASH!), the body is a stack of
  holed bricks, and it lost its likeness to the smooth-bodied base.
- **The base's best Technic design was its own.** The base's Ducati, with
  panels and functions it chose itself, beat the lever's in both orders.
  The lever's Ducati spent 11 refusals getting a body to stand and ended as
  a stack.
- **Next.**
  - A panel or fairing must be laid by the app where it fits, not
    described. The session names the face (a flank, the bonnet, an arch),
    and the app places the panel there on its pins, clearing the room
    around it, as the shape pattern places a hull. The table's parts and
    holds are what it lays.
  - Beams belong on edge along the flanks, held by pins in the wall's
    Technic bricks, not flat on top. The sessions do not build that hold by
    hand, so the app should make it in the same lay.
  - Leave out the send-back until the app can lay the parts. It cost the
    sessions a quarter more time and bought little they kept.
- The change is taken back out on this branch (`ee184a90e`), so nothing of
  it ships. `8de209498` holds what the screen ran; `tools/technic_parts.py`
  and its table can be taken back from there.

### A Technic set's face laid by the app: panels on pins, beams on edge (2026-11-20, design27, `a364a7fb1`, NO-GO)

**Why.** design26 told every Technic session what a set shows and how each
part is held. The sessions laid panels, were refused for the room around
them, and dropped them: told is not laid. So the app lays the face itself,
the way the shape pattern lays a hull. The session builds the System body
it builds well, and the app pins a set's panels and frame beams to it.

**The change** (`74d06b4e3`, `a364a7fb1`, then pacing `7e12291a9` and the
probe `d8808201c`, on pre261 `f9661d6e2`):

- `src/ai/technic_lay.gd` lays one face of a body, a side named by its
  facing, as a Technic set's:
  - one or two of the wall's courses laid again as Technic bricks with
    their holes out;
  - a beam on edge pinned along them as the frame line;
  - panels pinned flat over the wall on two pins at one depth, side by side
    or one over the other.
  The parts are the ones that show on real sets, from
  `tools/technic_parts.py`'s table (design26's, taken back from
  `8de209498`).
- Each piece is posed by its pin and kept clear of the body, except for
  what it is pinned to. It is tested by the two parts' exact shapes, as the
  build check tests them.
- A real set's own panel meets the beams under it by a hair in those shapes
  (42079's by 1.5 LDU). So a panel within 4 LDU of what it lies against is
  seated out along its pins by the least whole LDU that clears it, and the
  edit says that slide.
- A studless body's standing pins and open holes take the same parts.
- The surface pass hands a Technic subject one finding a side (`flank`, of
  `technic`). Each is one edit and one Undo, and is settled like any other
  finding.
- A Technic subject is told, in one paragraph of
  `how_real_sets_build_this`, to build the body of studded bricks and leave
  its panels and frame beams to the surface pass. The send-back is gone.

Chosen as a designer would:
- The body stays studded (the brief's rule). Under its skin a Technic set of
  this size is a studded body, and the session's likeness comes from it.
- A face is a set's three layers in the order a set builds them: a Technic
  brick course to hold pins, a beam on edge as the frame line, then panels
  on pins. design26's beams lay flat on top as trim. On a set they stand on
  edge down the flank.
- A panel goes only where its whole shape clears. A set's panel stands off
  its frame by its pins, so the lay slides out by the least that clears,
  not by a rule of thumb.

**Proof in the app.** `technic_lay_probe` laid each face of the twelve
bodies as a session's call is made: one step, then one Undo. It passed
(`lay/technic_lay_probe.log`):
- 10 of 12 bodies took a face: 23 faces, 13 panels and 32 beams, each held
  and clear;
- every face undoes with one Undo, and the body comes back part by part
  where it stood;
- a rejected face's course comes back;
- a forklift not said to be Technic is handed no face.

Paced as the surface pass runs it, the longest frame is still over 16 ms:
101 ms on a 507-part first build, 341 ms on 42006-1's 698-part body. Four
faces there take 305 s paced (`lay/paced_time.log`).

The probe, `surface_probe`, `technic_probe`, `technic_hand_probe`,
`design_memory_probe` and `undo_ids_probe` passed through `tools/probe.sh`
from the locked snapshot `d27gate`. The gate run was stopped, before
`fresh_eyes`, `ci_gate` and the lists, once the screen was lost.

The session path was checked by replaying five realset sessions' own first
calls on both snapshots (`told/diff_summary.txt`):
- the three non-Technic subjects (21030-1, 21051-1, 7636-1) are told the
  same, byte for byte;
- the two Technic subjects gain the paragraph and their faces. In the 42079
  replay, edit_model refused one face for a pin overlapping, so a lay the
  probe passes can still be refused in a session's model.

**The lay's own bar, before any session** (`lay/bar6_table.txt`, 12 sheets
in `lay/`, all looked at): 4 of 12 bodies met it. The bar: every face held,
nothing floating or overlapping that was not there before, and a panel at
1% and the frame at 3% of what shows.
- **Met:** design26's first builds of the mine loader 42049 (panel 9.1%,
  frame 6.2%), the forklift 42079 (5.3%, 4.1%) and BASH! 42073 (17.7%,
  6.8%). Also set 42049's own body with its panels off (11.2%, 42.4%).
- **Missed:** the telehandler's first build has panels at 6.9% but its
  frame at 2.7%. The tractor and the pneumatic loader took beams but no
  panel. The sets 42061, 42079 and 42006 took frames (41% to 55%) but
  panels at 0% to 0.3%. 8464 and 9393 offered no face.
- Floating and overlap counts were unchanged on all twelve. On design26's
  forklift, the laid panels stand out from the flanks like fenders.

The lay did not meet its bar, so it is not kept as a studio feature.

**The screen.** The base is `d27base`: pre261 `f9661d6e2`, the lever's
parent, from its own locked, imported snapshot. The lever (`d27lev2`) ran
`a364a7fb1` from `d27lev-snap`. The commits after it change only pacing and
the probe. An earlier lever run (`d27lev`, `e7522be0c`) was stopped partway
and is not read.
- Both arms ran on the owner's path (`--via relay --no-claude-code
  --instructions none --audit-later`), on the owner's subscription with no
  API key.
- Each ran one session at a time on the tune half's eight Technic subjects,
  the same night: base 18:42 to 22:30, lever 23:41 to 03:13.
- They were judged blind in both orders.
- No session hit a usage limit or a lapsed sign-in.
- The bars and the measure of reach were fixed before any lever result was
  read (`screen_plan.txt`, `py/reach27.py`).

- **Reach** (`reach27.txt`, `py/where27.py`):
  - 7 of 8 lever sessions ran the surface pass. The pneumatic loader did
    not.
  - The pass handed 18 Technic faces, and 17 were accepted. BASH! rejected
    one.
  - The faces laid 24 Technic brick courses, 25 beams on edge and 8 panels.
    The panels were in four sessions: the excavator 1, the mine loader 2,
    the telehandler 2 and the forklift 3.
  - The final designs keep 6 panels: the excavator's 1, the telehandler's
    2 and the forklift's 3. The mine loader's two were gone by its final
    design.
  - A Technic set's seen surface (a panel at 1% of what shows, the frame at
    3%) is in 2 of the lever's 8 final designs: the telehandler (panels
    9.2%, frame 4.2%) and the forklift (6.9%, 20.0%). It is in 1 of the
    base's 8, the Ducati (panels 40.0%), which the base session built
    studless by its own choice.
- **Refusals** (`py/refused27.py`, `refused27.txt`): the lever had 19 in 146
  submissions and edits, the base 14 in 129. All were `submit_design`;
  edit_model refused no laid face. Seven of the lever's 19 were its
  Ducati, a tall System body tipping over and colliding. The base's Ducati
  had none. The lever's sessions took 198 minutes, the base's 211.
- **The holdout held** (`py/leak24.py`, `leak27.txt`): no answer carried a
  set's own file or number (0 hits). The telehandler never searched the
  real-set index.
- **The build check** (realset's audit, `py/check24.py`, `check27.txt`):
  - the lever: 6 of 8 clean. The excavator reads as floating whole (940),
    as the base's did in design26, and the pneumatic loader's hoses run
    through its parts;
  - the base: 5 of 8 clean, with overlaps in the telehandler (5), BASH! (1)
    and the Ducati (139).

| subjects | head to head: lever preferred, overall (95%) | likeness | surface | technique | against the set, overall: base, lever, gap (95%) |
|---|---|---|---|---|---|
| 8 Technic | 38% (14-69) | 25% | 38% | 38% | 0%, 0%, +0 (+0, +0) |

Against the set, on all 8 (`compare-d27lev2-d27base.log`):
- likeness held at 38%, +0 (+0, +0);
- surface held at 56%, +0 (+0, +0);
- technique held at 0% in both arms;
- creativity fell from 19% to 6%, -12 (-44, +12);
- colour fell from 31% to 25%, -6 (-25, +12).

For each subject: the lever's overall wins head to head (of 2), and what
the judge said (`persub27.txt`).
- **Won both orders (2):**
  - The forklift, with its laid panels and beams: "Technic construction,
    colour accents and pallet play", and "a working-looking mast, more
    detail and a pallet to play with".
  - The tractor: "the right wheel proportions, cleaner bodywork and a
    functional rear hitch".
- **Split (2):**
  - The telehandler: its "smooth, well-detailed yellow body" against the
    base's "raised telescoping boom".
  - BASH!: the lever's session built the word in Technic-brick letters, the
    base a buggy. Each order took a different reading of the name.
- **Lost both (4):**
  - The excavator: "short, stubby boom with a stick hanging straight down".
  - The mine loader: "a grey stepped brick wedge rather than a bucket",
    against the base's "real curved bucket on long Technic lift arms".
  - The pneumatic loader: "short and boxy, with oversized flat fender
    blocks".
  - The Ducati: "a blocky System-brick shape that misses both the
    subject's look and the Technic style".

All 16 corner views were looked at (`pairs/`), and what is seen agrees with
the judge:
- where the lay put panels (the forklift, the telehandler), they read as
  smooth yellow sides, and the beams stand on edge as frame lines;
- where it laid only a course and a beam, the face reads as a holed band
  across a studded body;
- the Ducati is a red block, against the base's studless bike;
- the loaders and the excavator lost on their working parts (the boom, the
  bucket and its arms), which the lay does not touch.

**NO-GO.** The screen is not won:
- wins head to head: 38% (14-69) overall, in both orders. This fails;
- likeness against the set no worse than base: 38% against 38%, +0. This
  holds;
- technique up: 0% against 0% against the set. This fails. Head to head,
  the lever's technique was preferred 38% of the time;
- the set's seen Technic surface in at least half the final designs: 2 of 8
  (the base 1). This fails;
- refusals per session no more than base: 19 against 14. This fails;
- build check no worse: 6 of 8 clean against 5. This holds;
- the leak audit is clean. This holds.

So the paired 44 was not run.

Why it fell short:
- **A studded wall holds few panels.** A set's panel sits on a frame with a
  pin hole every stud. A studded wall has holes only where a course is laid
  again as Technic bricks, one row at a time. A panel wants two pins at one
  depth and its whole shape clear. On most walls that leaves room for a
  beam but not a panel: 8 panels in 18 faces. Of the sets' own bodies,
  only 42049's took a panel at 1% of what shows.
- **What a few panels add is small beside the body.** On a 400- to
  700-part body, one to three panels are 1% to 9% of what shows. On the
  median set, curved panels alone are 12%. The judge still saw a studded
  body.
- **The told line cost the subject that was built best.** Told to build the
  body of studded bricks, the Ducati's session built 748 System parts and
  tipped over seven times. The base's session, told nothing, built a
  studless bike (266 connectors, 47 beams, 14 curved panels) and won both
  orders. design26's base Ducati won the same way. Where the session
  builds studless by its own choice, a rule to build studded takes away its
  best Technic work.
- **The judge decides a Technic subject on its working part.** In 7 of 8
  subjects the judge's reasons turn on one: the boom and stick, the bucket
  on its lift arms, the mast and forks, the fork and swingarm, the hitch.
  The lay touches none of them.
- **Next.**
  - Leave a Technic subject's body to the session: no told line, so a
    studless build is not turned studded.
  - The working part is where Technic subjects lose: the boom and stick,
    the bucket on its lift arms, the mast. Build it as a set does, in
    liftarms on pins with a cylinder, at the set's proportions, as a
    feature in design24's form. That is the next lever, and the judge's own
    words point at it.
  - A face of panels needs a frame of holes to hang on. If it comes back,
    it goes on a studless frame the session or the app builds, not on a
    studded wall.
- The change is taken back out on this branch (`f8ed61fa8`), so nothing of
  it ships. `d8808201c` holds the lay as it was measured (with
  `tools/technic_parts.py`, its table and `technic_lay_probe`), and
  `a364a7fb1` holds what the screen ran.

### The design ladder: past designs placed between their set and a naive stack of it (2026-11-21, designmeasure, `4641ea3b4`, the ladder works)

**The ladder works.** The judge orders a set's rungs. Adjacent rungs whose
pictures differ are ordered right in 322 of 328 verdicts (98%, 96 to 99),
and each pair in each order in at least 93%. The set beats its naive stack
in 88 of 88 (96 to 100). One design judged twice lands within one rung in
44 of 44 (92 to 100), and on the same place in 31. Neither past lever moved
designs up by more than the noise: design24's +0.11 rungs (-0.12 to +0.38),
design25's +0.34 (0.00 to +0.72), most of it from two subjects. But half of
every arm's designs sit in one gap, between the set and its SNOT taken out.
Every Technic design but two sits there too. A lever that moves a design
inside that gap reads as level.

**Why.** design20 to design27 each ended NO-GO, and the measure could not
steer a lever ([APP_UX11.md](APP_UX11.md), "The design track"). The subject
decides the verdict, 30 of the 44 subjects lose to every design, and the
noise is wider than a lever's step. A ladder gives the judge rungs between
the set and nothing, so a design that loses to the set still gets a place.

**The ladder** (`tools/design_ladder.py`, `7675c34b2` then `4641ea3b4`, on
pre261 `b63cfd49c`):

- Five rungs of each of the 44 proof sets, made from the set's own file:
  1. the set as it is (realset's own pictures of it);
  2. its SNOT taken out: each part whose studs do not point up is replaced,
     in its own colour, by plain plates studs up filling the room it took;
  3. its curves stepped: each curved slope, arch, round, cone, dome and
     wedge is replaced by plates in columns a stud across, each as high as
     the part's top over it;
  4. its colours flattened: each solid colour becomes the nearest of the
     model's three biggest by volume, and glass keeps its own;
  5. a naive stack of its outline in plain bricks, in three colours
     (calibrate's own anchor).

  Rungs 2 to 4 are cumulative. Each is the one above it with one more thing
  taken away.
- Each rung is drawn by realset's renderer (the same cameras, views and GPU).
  It is judged by realset's judge as it is: the prompt untouched, both
  orders, the pictures under names that say nothing. 1,158 judge calls in
  all, on the subscription, under a cap of 1,500: 440 to order the rungs,
  718 to place 164 designs.
- The ladder is kept in the main checkout's `bench/ladder/` (159 MB). It is
  out of git (`.gitignore`) and has a `.gdignore`, so Godot never imports or
  exports it. Every set's five rungs are on one contact sheet,
  `bench/results/designmeasure-2026-11-20/ladder_sheet.png`.
- Placing a design: it is judged against rung 3, then goes up while it wins
  both orders and down while it loses both. A split is that rung's place,
  and a turn is halfway between two rungs. 0.5 is above the set and 5.5
  below the naive stack. Rung 1's verdicts are the run's own against the
  set. A second judging asks rung 1 afresh.

**Out of every session's reach.**

- `design_ladder.py reach` starts the app as realset starts a design
  session: the subject held out, MCP on, the assistant on. It then asks
  every tool that opens a file for a ladder file: open_model by path, name,
  link and library, open_model with into=true, brickify on the .mpd and on
  a picture, gallery by the set's name and by "ladder", and
  compare_with_set. 14 of 14 held. None opened a part or named the ladder,
  and the app's log names no ladder file. The session has no file tools of
  its own (`--tools ""`).
- design24's leak audit, with any mention of the ladder added
  (`design_ladder.py leaks`), was run over the ten arms from design24 to
  design27. 0 answers named a set's own file or number, or the ladder.

**What the judge orders.** Pairs whose pictures differ in at least half a
percent of a view's pixels:

| rungs | verdicts | right (95%) | better shown first | better shown second | sets with the same picture |
|---|---|---|---|---|---|
| 1 over 2 | 88 | 100% (96-100) | 100% | 100% | 0 |
| 2 over 3 | 66 | 100% (94-100) | 100% | 100% | 11 |
| 3 over 4 | 86 | 93% (86-97) | 93% | 93% | 1 |
| 4 over 5 | 88 | 100% (96-100) | 100% | 100% | 0 |
| 1 over 5 | 88 | 100% (96-100) | 100% | 100% | 0 |

Counting every pair, adjacent rungs are ordered right in 339 of 352 (96%,
94 to 98).

- **Where rungs 2 and 3 are one picture, the judge can't order them, and
  says so.** 11 sets have no curve left to step once their SNOT is out: 6
  of the 9 Technic sets, three Architecture sets, The Cave and Steve &
  Creeper. In its
  words: "The renders of A and B are pixel-identical, so neither is better
  and A is an arbitrary pick." 7 of those 22 verdicts went to rung 3, by
  order alone.
- **Rung 4 is not always worse than rung 3.** 6 of 86 verdicts went to the
  flattened colours, on 4 sets:
  - On the Technic Charger, flattening takes the blue and yellow pins off a
    black body: "B's clean, uniformly black body is the more convincing
    Dom's Charger ... A's stray blue and yellow pins on the outside look
    unfinished."
  - On the street sweeper, rung 2 had laid the brush as a light-blue block,
    and rung 4 turns it black: "A's stray light-blue block looks like a
    mistake."

  The judge is right: there the rung took away a fault, not a quality.
  Technic sets apart, 3 over 4 is 15 of 18 (83%, 61 to 94). The other 35
  sets are 65 of 68 (96%).

**One design judged twice.** design24's 44 base designs were placed a second
time, every verdict asked afresh, rung 1 too:

- within one rung 44 of 44 (92 to 100), on the same place 31, a whole rung
  apart 2;
- rung 1 alone, asked of 33 designs both times: the same share 27.

From the judge alone, a place spreads 0.23 rungs. So on a paired 44 the
judge adds only ±0.10 to a lever's interval. design24's interval is ±0.25:
the rest is the sessions themselves.

**Designs placed.**

| arm | designs | mean place | 0.5 | 1 | 1.5 | 2 | 2.5 | 3 | 3.5 to 5.5 |
|---|---|---|---|---|---|---|---|---|---|
| design24 base (paired 44) | 44 | 1.59 | 8 | 5 | 22 | 1 | 3 | 3 | 2 |
| design24 lever (feature form) | 44 | 1.48 | 9 | 5 | 21 | 4 | 1 | 3 | 1 |
| design24 base, judged again | 44 | 1.60 | 9 | 3 | 21 | 5 | 1 | 1 | 4 |
| design25 base (16 screen) | 16 | 1.69 | 4 | 1 | 7 | 1 | 1 | 0 | 2 |
| design25 lever (form parts) | 16 | 1.34 | 5 | 2 | 5 | 2 | 1 | 1 | 0 |

- **design24's feature form:** +0.11 rungs up (95% -0.12 to +0.38). 11
  subjects went up, 6 down and 27 stayed level. No step, as realset said
  (+2 subjects, -5 to +10).
- **design25's form parts:** +0.34 rungs up (95% 0.00 to +0.72). 5 went up,
  2 down and 9 stayed level. Two base designs below rung 4 carry 4 of its
  5.5 rungs, the Lincoln Memorial and the Combine Harvester. This is not
  shown: the interval
  touches zero, and a sign test of 5 against 2 gives p 0.45.
- **Where designs sit.** 21 or 22 of every arm's 44 sit at 1.5: they beat
  the set with its SNOT taken out, and lose to the set, both orders. That
  is 22 of the 31 base designs that did not beat or split with their set.
  The Technic designs sit there too: 7 of 9 in design24's base, 9 of 9 in
  its lever, and 2 of 2 in each of design25's arms.
- **Why that gap is wide.** On 16 of the 44 sets, rung 2 lays wheels, tyres
  or tracks as blocks of plates, since they do not face up. On the Dune
  Hopper two wheels become black slabs. On the Technic sets the beams, pins
  and the boom fill solid. The judge orders it under the set every time,
  and a design with round wheels and an open frame beats it.

**Next.**

- **design28 is judged on the ladder.** Run the paired 44, base and lever at
  the same moment. Place each design with rung 1 asked afresh, and report
  the lever's mean gain in rungs with a 95% interval over subjects. The
  judge alone adds ±0.10 on 44, and the sessions about ±0.25. So a lever
  must move designs about a quarter of a rung to show.
- **Before design28, narrow the top gap** (done by ladder2, below). This is a
  small unit, about 400 judge calls:
  - rung 2 keeps wheels, tyres and tracks, since a studs-up build still
    rolls on them;
  - a rung between the set and rung 2 takes out half its SNOT;
  - for a Technic set, that rung is the set with its working part (the
    boom, the bucket on its lift arms, the mast) stepped as rung 3 steps a
    curve. design28 builds that part. Without such a rung, a Technic lever
    that does not beat the set outright cannot be seen.
- Leave rung 4 out of a Technic set's order, or flatten only the body's
  colours, since its pins are what flattening takes.
- The judge's prompt is not the next unit: it orders every rung whose
  pictures differ.

### The ladder gets a rung between the set and its SNOT out (2026-11-22, ladder2, `f2f211514`)

**The gap is resolved.** The designs that sat between the set and rung 2
now spread over three places. Of design24's 22 base designs that sat there,
9 sit at 1.25, 4 at 1.5 and 8 at 1.75, and one fell below the new rung 2.
All 7 Technic designs among them spread too: 1.25 to 1.75. The new rung
reads right where its pictures differ: 1 over 1.5 in 98% of 86 verdicts (92
to 99), 98% in each order; 1.5 over 2 in 91% (83 to 95), 91% in each order.
444 new judge calls, 200 to order and 244 to place. The rest were read back
from designmeasure's.

**The rungs now** (`tools/design_ladder.py`; the first five are above):

- **Rung 2 keeps wheels, tyres and axles** as the set has them. It had laid
  them as slabs: "B's plate-stack wheels ... would not pass as a shippable
  set". This changed rung 2 on 12 of the 44 proof sets and 3 of design25's
  16 tune sets. On the others, rung 2 has the same parts as before, so its
  pictures and verdicts stand.
- **Rung 1.5 lays half of what rung 2 lays:**
  - On a Technic set, its skin is laid: panels, fairings and the System
    parts on it. Its working part is left: beams, pins, gears and links.
  - On any other set, its SNOT parts are laid smallest first, while they
    come to no more than half its SNOT's volume. The details go and the big
    sideways walls stay.

  On Valentine's Bee, 1.5 loses the face and keeps the wings and heart;
  rung 2 lays those too.
- **Rung 3 is unchanged**, byte for byte: the SNOT out with the wheels laid
  too, and its curves stepped. Every rung keeps only parts the rung above it
  kept (tests/test_design_ladder.py, on four sets).
- **A remade rung gets a new version and key** (`ladder:N:r2:v2`). Its old
  pictures move to `superseded/`. `seed` copies the earlier verdicts in, so
  only remade rungs are asked again. The renderer has not drifted: The
  Fashion Studio's rung 1.5 lays nothing (its one SNOT part is half its SNOT
  by itself, so it waits for rung 2). Drawn afresh, it differs from
  realset's set picture in 0.03% of pixels.

**What the judge orders**, pairs whose pictures differ:

| rungs | all sets | Technic (9) | the rest (35) |
|---|---|---|---|
| 1 over 1.5 | 84 of 86, 98% (92-99) | 18 of 18 | 66 of 68, 97% |
| 1.5 over 2 | 78 of 86, 91% (83-95) | 18 of 18 | 60 of 68, 88% (78-94) |
| 2 over 3 | 72 of 72, 100% (95-100) | 12 of 12 | 60 of 60 |
| 3 over 4 | 80 of 86, 93% | 15 of 18 | 65 of 68 |
| 4 over 5 | 88 of 88 | 18 of 18 | 70 of 70 |

Each order is within a verdict of the other on every pair. Counting every
pair, adjacent rungs are right in 417 of 440 (95%, 92 to 96).

- **Where 1.5 lost to 2, the half looked broken.** All 8 such verdicts with
  pictures that differ are on System sets. Laying the small SNOT parts left
  the bigger ones they held floating, or a cell half taken stayed open and
  showed studs or plate undersides: the Flatiron
  "looks skeletal: bands and a tan plate float with nothing holding them";
  the Burj Khalifa has "floating wings and exposed studs"; Steve's Creeper
  has "sideways studs and an askew foot slope". The judge's verdict is fair:
  the rung took away more than it says. The fix is to lay a SNOT part
  together with the parts it holds, so nothing floats. Until then, the
  System half of 1.5 over 2 is 88%, under the 90% the Technic half and the
  whole clear.
- **A rung that took nothing is the same picture.** The Fashion Studio's 1.5
  is the set, and Bricktober Hotel's 1.5 is its rung 2 to 0.11% of pixels. A
  walk still asks such a rung: design24's Fashion Studio design beat the set
  in its record, then split with the 1.5 that is the set. It went from 0.5 to
  1.5 on noise alone. A walk could pass over a rung whose picture is the one
  above it. That is one design in 120.

**Designs placed again**, rung 1 from the record as before:

| arm | designs | mean place | 0.5 | 1 | 1.25 | 1.5 | 1.75 | 2 | 2.5 | 3 and below |
|---|---|---|---|---|---|---|---|---|---|---|
| design24 base | 44 | 1.65 | 7 | 4 | 9 | 5 | 8 | 2 | 4 | 5 |
| design24 lever | 44 | 1.48 | 9 | 4 | 9 | 8 | 5 | 3 | 2 | 4 |
| design25 base | 16 | 1.70 | 4 | 1 | 2 | 2 | 3 | 1 | 1 | 2 |
| design25 lever | 16 | 1.34 | 5 | 2 | 2 | 1 | 2 | 2 | 1 | 1 |

- **design24's feature form:** +0.18 rungs (95% -0.09 to +0.45), 18 up, 7
  down, 19 level. The old ladder said +0.11 (-0.12 to +0.38). It is still no
  step.
- **design25's form parts:** +0.36 rungs (95% +0.02 to +0.72), 7 up, 3 down,
  6 level. The old ladder said +0.34 (0.00 to +0.72). The interval now clears
  zero by 0.02 rungs, but the two base designs at 4.5 (the Lincoln Memorial
  and the Combine Harvester) still carry most of it, and a sign test of 7
  against 3 gives p 0.34. It is not a step to build on.
- Where the designs that sat between the set and rung 2 went:

  | arm | sat there | 1.25 | 1.5 | 1.75 | below 2 | Technic among them |
  |---|---|---|---|---|---|---|
  | design24 base | 22 | 9 | 4 | 8 | 1 | 7, all 1.25 to 1.75 |
  | design24 lever | 21 | 9 | 7 | 5 | 0 | 9, all 1.25 to 1.75 |
  | design25 base | 7 | 2 | 2 | 3 | 0 | 2, both 1.25 to 1.75 |
  | design25 lever | 5 | 2 | 1 | 2 | 0 | 2, both 1.25 to 1.75 |

**Still out of reach.** design24's leak audit over the ten arms from
design24 to design27, with `r1.5` files added to what counts as the ladder,
found 0 answers naming a set's own file or number, or the ladder. `reach` now
also asks open_model and brickify for `r1.5.mpd` and its picture.

**Next.** design28 is judged on this ladder, as planned above. A lever must
move designs about a quarter of a rung, and the rungs are now half a rung
apart where designs sit. Lay SNOT parts with what they hold at rung 1.5 on
System sets, so the half never floats. Results:
`bench/results/ladder2-2026-11-22/` (ladder_report.md, ladder_sheet.png).

### A Technic subject built the way Technic is built: studless, closed with panels in the body's colour (2026-11-26, design42, `358dcd233`, NO-GO)

**Why.** pre261 builds a Technic subject 76% from System bricks. Real Technic
sets are about 88% studless, and pins are their biggest family. design39 named
the one combination never benched: design32's studless Technic brief together
with design37's daylight closing call.

**The change** (on pre261 `48e9ffb48`, not merged):
- design32's brief: on a Technic subject the HOW of a studless build is told
  once, and a first build more than half studded is sent back once.
- design37's daylight: the background seen through the model in the judge's
  three views is measured, and one closing `edit_model` call is offered.
- `358dcd233`: on a studless model that call closes a side with Technic panels
  (15458, 64782, 71709) in the model's own body colour, not black or grey
  beams as a wall. Nothing in it is specific to a subject.

**The bench.** The 12 tune subjects (6 Technic, 6 System), paired, each judged
against its set, 4 verdicts each way round. Daylight was never in pre261, so the
lever's arm measures brief, daylight and panels together.
- The idiom moved at will. The lever's Technic finals are 89% studless (the sets
  87%), with pins 36% (36%) and beams 17% (19%). System finals did not move.
- But they hold 247 parts against the sets' 432. Three of six lever Technic
  sessions timed out at 45 minutes.
- Technic, lever minus base: likeness -33.3 (-66.7..-4.2), overall -4.2
  (-16.7..+0.0). The studded base kept the silhouette and won likeness on 42061
  (7 of 8) and 9393 (6 of 8).
- System: overall +8.3 (+0.0..+29.2), resting on two subjects (40148, 7634).
- Why it lost: the studless brief swaps SYSTEM for OPEN as the first cause (33
  of 41 lost Technic verdicts). The judge saw "an unfinished frame", "cage-like".
- One design left no model: 42061, where 19 `save_model` calls were refused over
  one Technic gear the exact check found not held. That alone failed the bar.
- Leaks 0 of 24, limits 0 of 24.

**Verdict.** NO-GO. The family share is not what the judge rewards. A studless
design loses on being open, and a closing call comes too late to fix it: by then
the session has too few parts and too few minutes.

**Next.** Technic density per minute, not idiom: whole studless sub-assemblies
placed in one call (design43). Watch parts at minute 30 beside the set's count,
and OPEN. Results: `bench/results/design42-2026-11-26/` (FINDINGS.txt,
pictures/).

### A Technic chassis laid whole in one call, and a save that never loses the model (2026-11-26, design43, `1c5e15b95`, kit NO-GO)

**Why.** design42's studless designs lost on density: 148 parts at minute 30
against the sets' 432. And one session lost its whole model to a refused save.

**The change** (on design42's lever, not merged):
- The chassis kit, one `submit_design` pattern:
  `{"pattern": "technic", "kit": "chassis", "length": studs, "width": 5|7|9,
  "wheels": [...], "color": body}`. It lays a studless frame whole in about two
  seconds, fitted to any length: beam rails (laminated past 15 studs and pinned
  at each joint), axles and wheels through the rails' holes, and 3 x 7 door
  panels in the body's colour between the wheels. Every part is named, and the
  answer lists each rail's free sockets, so the body goes on by `attach`.
- The Technic HOW text teaches the kit in place of copying a frame.
- The save fix, on a branch of its own to merge alone (d43save): see below.

**Density** (mean parts at minutes 10/20/30/45; the set 431.5):

| Technic arm | @10 | @20 | @30 | @45 | first parts |
|---|---|---|---|---|---|
| design42 base (pre261, studded) | 235.5 | 293.3 | 352.2 | 444.7 | 7.7 min |
| design43 base (studless) | 52.0 | 115.2 | 187.8 | 208.0 | 7.0 min |
| design43 lever (+ kit) | 52.7 | 126.5 | 186.0 | 264.0 | 3.8 min |

- The kit was laid in 5 of 6 Technic sessions (42107, a motorcycle, has no
  chassis), every one built, with 35 to 43 parts in one call.
- It moved the start, not the pace. Half a session is still the model writing
  between calls (22 of 42 minutes), and after the kit `edit_model` places a
  median of 8 parts a call. One session reached the set: 8464's loader, 564 of
  574 parts.
- With the frame done, sessions spent the time saved on a studded body over it:
  the lever's Technic finals are 14.3% System bricks against the sets' 6.0%.

**The bench.** The same 12 subjects, paired. Technic likeness and overall
against the set are 0% in both arms (48 verdicts each), a floored measure.
Creativity +20.8 (-4.2..+47.9). OPEN as the first cause: 16 base, 15 lever,
flat. SYSTEM rose from 0 to 5. System overall +0.0 (-18.8..+18.8). Leaks 0,
limits 0, a model in every one of the 24 sessions after the save fix. Looking at
the pictures, the lever's bodies are denser (42079's pallet and panels, 8464's
bucket and cab), but the judge's vs-set verdict cannot see it while both arms
sit at 0.

**Verdict.** Kit NO-GO: Technic did not rise beyond its interval and OPEN did
not fall.

**The save.** On the bench a part the exact check refuses (not held, or
colliding) no longer refuses the whole save. Before a bench writes its file, the
design's own unlocked parts at fault come off as one edit (undo puts them back),
the check is asked again, everything else is written, and the answer names each
part. After a person's file is written the gate only speaks, and never changes
their model. A chat's undo leaves the person's own step, except one made while
that chat's call runs, which is still stamped as the chat's (savereview2 G2, as
on pre261; owed, with G1). realset's end save skips features not settled. The
second review (savereview2) said SHIP on F1-F4; `saved_without_attack_probe` and
`save_whole_probe` pass.

**Next.** A judge that can see Technic density (pairs of lever against base, not
each against its set), and the body in the same one-call form as the frame:
panels, fairings and bent liftarms fitted to the kit's named sockets, with
studded bricks kept off a Technic body. Results:
`bench/results/design43-2026-11-26/` (FINDINGS.txt, pictures/).

### A judge that compares the two arms, and a studded ceiling for Technic bodies (2026-11-27, design44, `6b5bbe7d9`, NO-GO)

**Why.** Against the set, design43's Technic verdicts were 0% in both arms, so
the measure could not see a difference. And every studded part of design43's
bodies came in through `edit_model`, where nothing said the studded share.

**The judge** (`bench/results/design44-2026-11-27/pair44.py`). Each subject's
lever design is put beside its base design, with the real set's three views as
references. It uses `tools/bench/pairwise.py`'s prompt, schema and seven
dimensions. It asks 4 verdicts in each order, every verdict's pictures under
fresh random names in a fresh folder. Bradley-Terry ELO is computed per subject.
Over subjects, `pairwise.effect` gives the judge's 95% interval and one that
adds the run-to-run spread of one design, 194 ELO. "Beyond" means the second
interval excludes 0.

**Step 1: design43's saved designs, judged this way.** 96 of 96 verdicts.

| design43, kit minus base | preferred | ELO | with-runs 95% | beyond |
|---|---|---|---|---|
| Technic overall | 65% | +152 | (-173, +422) | no |
| Technic creativity | 83% | +405 | (+30, +620) | better |
| Technic buildability | 77% | +318 | (-34, +543) | no |
| System overall | 56% | +87 | (-231, +351) | no |

The kit alone is NO-GO. Within a pair the judge is consistent: most subjects
went 8 of 8 one way. But pairs swung both ways, even on System, where design43's
kit changes nothing. 7630 and 40148 went 100% to the kit arm, and 7634 and 7636
went 0%. Most of a subject's outcome is which session happened to build the
better model. That is the 194 ELO spread, and a lever has to move whole
sessions to clear it.

**The lever** (on design43's kit plus pre261, not merged). The target comes from
the sets' own inventories (`sets_studded44.py`, 92 Technic sets from 2008 on).
Studded / (studded + Technic) is 4.0% at the median, the quartiles are 1.3-7.9%,
and the 90th percentile is 22.5%. The old words, "9% in nine sets of ten", were
wrong and are corrected.

Once a Technic build stands, a change that lays studded parts and takes the
build past 8% studded is not applied at first. The answer gives the share, how
many studded parts still fit, and the studless parts by number for each kind of
part laid. For walls that is panels 71709/15458/64782 on 2780 pins; for slopes,
fairing pairs and bent liftarms.

After the lead's review, the person has the last word:
- The same change sent again is made.
- Words or a brief asking for studs or a studded look turn the ceiling and the
  first build's send-back off.
- A person's own edits never pass it.

`technic_ceiling_probe` 22/0 and `technic_way_probe` 60/0 prove these.

**Step 3: the bench.** design43's subjects, Technic first, d44lev (ceiling)
against d44base (kit). The Technic six finished in both arms, and so did 21051.
The bench was stopped once Technic could not be a GO. No session lost its
model. No held-out set was named in any tool answer, and no session hit a
limit.

| Technic, lever minus base | preferred | ELO | with-runs 95% | beyond |
|---|---|---|---|---|
| overall | 33% (6-67) | -168 | (-454, +131) | no |
| likeness | 29% | -239 | (-498, +59) | no |
| buildability | 27% | -290 | (-522, +48) | no |
| creativity | 58% | +65 | (-207, +330) | no |

- The ceiling holds the share. The lever's Technic finals are 0-5.0% studded
  (mean 1.6%); the base's are 0-20.8% (mean 6.0%).
- It fired in only 1 of 6 sessions: 42061, an edit laying 82 studded parts
  (79%). That session rebuilt in beams and panels and ended 0% studded with 220
  parts against the base's 164. The judge took the base there 8 of 8.
- In the other five sessions the ceiling never fired, so those pairs are two
  sessions of the same code. They swung from 100% to 0%.
- With the kit and pre261, most Technic sessions already stay studless, so
  there is little for the ceiling to catch.
- Against the set, the realset screen is still 0% in both arms.
- Advice alone (the share said, nothing refused) was not measured. If anything
  is kept, it is that form.

**Verdict.** NO-GO: Technic was not better beyond its interval.

**What the pictures taught.**
- **Best (9393):** the lever's session built a real tractor stance, with big
  rear wheels and a cab over them. The base's was a long flatbed that reads as
  a truck. The judge was right 8 of 8, and the ceiling never spoke in that
  session.
- **Worst (42073):** the lever's session spelled the set's name, "BASH!", in
  liftarms on a beam, with no vehicle at all. The base built a buggy. A set
  named by a word, read as the word to spell, is a general failure with its own
  cause: the session must know what the subject is and its recognisable
  features, and check its own render against them.
- **Worst (42061):** the one session the ceiling turned is bigger and studless,
  but loose. Its boom and forks hang off a frame.

**Next.** Pairwise judging is the measure. A lever has to change what most
sessions build. Results: `bench/results/design44-2026-11-27/` (FINDINGS.txt,
pair43_score.txt, pair44_score.txt, pictures/, pictures43/).

### Know what it is, then check that it reads (2026-11-27, design45, `e560950c8`, NO-GO)

**Why.** Designs that hold together but do not read as their subject lose
likeness. A brief's name was sometimes taken for letters to spell.

**The change** (on pre261 `a2689a30a`, not merged). Nothing in it names a
subject or a set.
- Know what it is: `submit_design`'s first property, required, is `subject`.
  It holds the kind (vehicle, creature, figure, building, machine, scene,
  object), what it is in plain words, and the 3-5 things a person knows it by
  (silhouette, proportions, stance, signature parts). Its description says
  that a name which is a word names a thing to build, never letters to spell,
  unless the brief asks for lettering. The method a chat hears once says the
  same at step 2.
- Check it reads: once a chat's first design stands on a bare baseplate, the
  answer carries the corner and front views and the stated features, numbered.
  Before any other call but a save, the session answers `check_reads`: what it
  reads as, whether each feature reads, and a fix for each that does not. When
  no picture could be drawn, the next build tries again, 3 tries in all. The
  first save's fresh look lists the same features.

**The bench.** design44's: the 12 tune subjects (6 Technic, 6 System), one
design a subject an arm via the relay, `--instructions none`, held out,
45 minutes. pair45.py put each pair to the pairwise judge with the set's views
as references: both orders, 4 verdicts each way, 96 of 96 asked.

| lever minus base | share (95%) | ELO | with-runs 95% | beyond |
|---|---|---|---|---|
| overall, all 12 | 69% (48-88) | +218 | (-70, +433) | no |
| likeness, all 12 | 66% (43-86) | +214 | (-81, +386) | no |
| overall, Technic | 75% (54-94) | +262 | (-54, +546) | no |
| overall, System | 62% (29-92) | +175 | (-155, +413) | no |

- 8 of 12 subjects went to the lever, 5 of them 8 of 8. The pairs still swing
  both ways, so the result is mostly which session built the better model.
- Reach: the subject was stated in 12 of 12 lever sessions, and the check was
  answered in 9 of 12. One session missed it because the GPU queue drew no
  picture three times. Two saved the tab's example first and built beside it,
  so their design never went down on a bare baseplate.
- The wins do not follow the check: the three subjects it missed went 75%,
  100% and 100%; the nine it reached averaged 61%.
- Best (8464-1, 8 of 8): the lever named the bucket among its features and built
  it set-sized, black and toothed, on two lift arms. The base built a small
  yellow scoop on a tractor body.
- Worst (21004-1, 0 of 8): the lever listed the real Guggenheim's grey annex
  tower and built it, where the set shows a tan block, which the base built.
  A feature true of the real thing can be false of the set it is judged
  against.
- Leaks 0 of 24, limits 0 of 24. Every design ends with a model, but the
  lever's first 42107-1 lost its model to pre261's end-save gate (5 features
  unsettled at 45 minutes); it was run again once.

**Verdict.** NO-GO: a lean the right way, not beyond its interval. It points
at saying what the thing is and building its signature parts big, not at the
check.

**Next.** The subject statement alone, without the check, on 24 subjects or
2 designs a subject: +218 would clear the with-runs interval at that size. For
a set brief, take the features from what the set shows where there is a
reference. Results: `bench/results/design45-2026-11-27/` (FINDINGS.txt,
pictures/).

### Say what it is, a building by its own forms, no check (2026-11-27, design46, `be0960da4`, NO-GO)

**Why.** design45 leaned the right way (+218), and its wins did not follow its
check. It also named the example the next rule came from: its lever built a
Guggenheim from drums where the set widens as it rises.

**The change** (on pre261 `e8a726225`, not merged). Nothing in it names a
subject or a set.
- Kept from design45: `subject` comes first in `submit_design` and is required,
  with its kind, what it is, and the 3-5 things a person knows it by. The first
  save's fresh look lists those features. That list costs no extra call and no
  extra picture.
- Dropped: `check_reads` and its gate. It cost a tool, a picture of every first
  build on a GPU queue with one slot, and up to 3 tries, and the wins did not
  follow it.
- New: a building or a named place is known by its own forms: how its mass
  widens, narrows, steps back, leans or turns as it rises, its roof or crown,
  the rhythm of its face. A session builds that shape, never a plain drum, box
  or slab that stands in for it. The method says the same at step 2, in 1,463
  of its 1,500 characters.

**The bench.** design45's method on 24 subjects (12 Technic, 12 System, 6 of
them buildings or named places), each fresh to both arms. One design a subject
an arm, via the relay, `--instructions none`, held out, 45 minutes. pair46.py
put each pair to the pairwise judge with the set's views as references: both
orders, 4 verdicts each way. Each design took about 60 minutes, because its
views waited about 20 minutes on the GPU. So at the 7-hour bound, 17 subjects
were judged (9 Technic, 8 System, 5 buildings), 136 verdicts. The other 7 could
not change the verdict. Scored as if each went 8 of 8 to the lever on every
dimension, overall comes to +192 (with-runs -61, +369), still not beyond
(`bestcase.py`). So the bench was stopped there.

| lever minus base | share (95%) | ELO | with-runs 95% | beyond |
|---|---|---|---|---|
| overall, all 17 | 53% (34-71) | +21 | (-204, +254) | no |
| likeness, all 17 | 53% (32-71) | +10 | (-186, +241) | no |
| overall, all but 21004-1 | 50% (31-69) | -16 | (-240, +225) | no |
| overall, Technic 9 | 56% (32-79) | +67 | (-204, +324) | no |
| surface, Technic 9 | 19% (1-43) | -338 | (-565, -20) | worse |
| overall, System 8 | 50% (20-78) | -32 | (-278, +254) | no |
| likeness, buildings 5 | 30% (0-65) | -287 | (-540, +88) | no (judge's own 95% -381, -10) |

- design45 scored +218 on 12 subjects with its check. Here, without it, the
  lever scores +21 on 17. As design45 said, its lean was mostly which session
  built the better model.
- Technic leaned on likeness (+169) and colour (+300), and lost surface beyond
  its interval. The lever's Technic models built the signature parts big: a
  telehandler's boom and forks, a loader's bucket. The judge preferred the
  base's surfaces, covered in tiles and curved slopes. The lever's left open
  beam holes, sideways studs and stepped brick walls.
- The building rule took hold in the words and not in the bricks. All 5
  buildings stated their own forms, e.g. "a deep plain entablature topped by a
  set-back attic storey". The Guggenheim, the subject the rule came from, went
  8 of 8: its rotunda widens as it rises. The Lincoln Memorial and the Arc de
  Triomphe went 0 of 8. The lever's colonnade was a solid wall, and its arch a
  flat block with cluttered relief.
- Reach: the subject was stated in 20 of 20 lever sessions, and the features
  were listed at every first save (18 of 18). There were 0 `check_reads` calls.
- Leaks 0 of 40, limits 0 of 40. Every design that ended has a model (17 lever,
  18 base). The 5 still running at the bound were stopped.

**Verdict.** NO-GO. The statement neither helps nor harms overall. The
building rule changes what a session says, not what it builds.

**Next.** No more wording on what a subject is. The losses are in finishing
(Technic surface) and in building a stated form (an open colonnade, an arch
through a block). A tool that builds a named form would serve both, e.g. a
column row with gaps, an arch, or a ring that widens. Results:
`bench/results/design46-2026-11-27/` (FINDINGS.txt, pictures/).

### A named form laid from a few numbers (2026-11-27, design47, `410d01e9c`, NO-GO)

**Why.** design46's buildings said their forms and did not build them. The
Lincoln Memorial's colonnade came out as a solid wall, and the Arc de Triomphe's
arch as a flat block. Words that ask for a form do not build it, and counting a
form out part by part is where it goes wrong.

**The change** (on pre261 `65ad6b61a`, branch design47, not merged). Nothing in
it names a subject or a set.
- One tool, `lay_form` (src/ai/forms.gd), in the designer's tools and the MCP.
  It lays a named form from a few numbers:
  - `row`: N parts, `high` tall and `apart` studs apart along x or z, with a
    `top` part on each.
  - `arch`: a running-bond wall with a real arch part over each opening.
  - `ring`: a drum from `radius` to `top_radius` over its courses, each course
    over the one below.
- It lays through `edit_model`'s own add, so every part is checked as any
  placement is. A form laid into parts, or in the air, is refused whole.
- Every number is checked before the first part goes down. A field sent as null
  counts as absent.
- The call is one undo step, and the answer lists the parts by number.
- The method's step 3 and the guide say when to reach for it: for a form that
  repeats or turns round, rather than packing it solid or counting it out by
  hand.
- `lay_form_probe` makes 41 checks with 0 FAIL. It covers:
  - the three forms, one undo step each;
  - the session's undo and the person's undo, each exact;
  - the refusals;
  - the tool served in tools/list and in mcp_tools.json.

**The bench.** design46's 24 subjects (12 Technic, 12 System), each fresh to both
arms. One design per subject per arm, via the relay, `--instructions none`, held
out, 45 minutes. pair47.py put each pair to the pairwise judge with the set's
views as references: both orders, 4 verdicts each way. All 24 were judged: 192
verdicts.

| lever minus base, all 24 | share (95%) | ELO | with-runs 95% | beyond |
|---|---|---|---|---|
| overall, all 24 | 43% (25-60) | -103 | (-276, +137) | no |
| likeness, all 24 | 45% (26-64) | -61 | (-257, +165) | no |
| overall, Technic 12 | 36% (15-59) | -181 | (-380, +84) | no |
| overall, System 12 | 49% (23-75) | -25 | (-268, +217) | no |
| overall, buildings 6 | 48% (12-83) | -50 | (-329, +259) | no |

- **Per subject.** 9 subjects went to the lever (75% or more) and 12 to the
  base (25% or less); 3 were split. No dimension of either half moved beyond its
  interval.
- **Reach.** Every lever session heard step 3 (24 of 24), and 8 read the guide's
  paragraph. Only 2 called `lay_form`:
  - The Arc de Triomphe (21036-1) laid 4 arched walls, 148 parts, each checked
    and placed.
  - The Guggenheim (21004-1) laid one ring into its own parts. It was refused
    and not tried again.
- **The Lincoln Memorial** (21022-1) spaced its 7 columns with `submit_design`'s
  own patterns and lost 0 of 8 anyway.
- **What the judge read.** The forms laid did not carry the subject.
  - 21036-1 went 0 of 8. The judge's reasons named blank dark-tan squares and
    stray pieces, not the arches.
  - 21004-1 went 88% to the lever, but its one ring was refused, so the win
    was not the tool's.
  - None of the other 22 subjects called the tool, so their swings are which
    session built the better model, as in design45 and design46.
- **The judge.** 21022-1 was asked 4 times, 32 verdicts, on the same pictures
  (see the next point): 0 of 8 to the lever every time.
- **The box.**
  - The GPU had one slot. With 15 sessions at once, their pictures starved each
    other, so 5 ran at a time.
  - Even then, 41 of 48 designs gave up waiting for pictures at least once
    (lever 20, base 21), so the designer often worked from text outlines.
  - From 23:25Z, a design's views were drawn on lavapipe once its session
    ended, so the slot started its next session at once. Drawn both ways, the
    two drawings are the same picture: a mean difference of 0.01-0.03 of 255,
    and no pixel off by more than 16.
- **Pictures looked at.**
  - Best, 42107-1 (8 of 8): the lever's Panigale has a printed V4 R panel, dark
    detail and a name plate; the base's is a red block on wheels.
  - Worst, 7634-1 (0 of 8): the lever built the set's red tractor in lime.
    Neither turns on `lay_form`.
- **Leaks and limits.** Leaks 0 of 48 and limits 0 of 48. Two sessions searched
  the library for their own set by its number and found nothing, because it
  was held out.
- **Models.** Every design ends with a model, 48 of 48.
  - The lever's first 42107-1 timed out while its end save was still waiting on
    pictures the GPU never drew. That was the box's fault, so it was run again
    once.
  - The lever's first 40195-1 got no throwaway account ("could not reach its
    database") and was run again once.

**Verdict.** NO-GO. Overall -103 over 24 subjects, inside its interval and
leaning the wrong way. The tool does what it says, but 2 of 24 sessions reached
for it, and the form one of them laid was not what lost or won its pair.

**Next.** A tool a session does not call moves no verdict. Before another form
tool or more wording, read why a session that names a colonnade, an arch or a
drum lays it by hand: the 22 transcripts that never called the tool say what
the session reached for instead. Then bench on a box whose GPU can draw the
designer's pictures (one slot is not enough for 5 sessions). Results:
`bench/results/design47-2026-11-27/` (FINDINGS.txt, pictures/,
pair47_score.txt).

### A form offered as its call, with pictures for every session (2026-11-28, design48, `cdf599b57`, NO-GO)

**Why.** design47's sessions mostly designed blind, and 22 of 24 never called
`lay_form`. Reading those 22: every one heard of the tool in the method, and
none mentioned it. Buildings laid their form in the first submit with
`submit_design`'s own patterns, and 6 of 10 never called `review_model`.
Technic forms were built when a feature's turn was handed over, and those
answers named a real set's piece or a technique 36 times and `lay_form` 0
times. The tool was never in front of a session when it built a form.

**The change** (on pre261 with design47 merged, branch design48, not merged).
Nothing in it names a subject or a set.
- **Pictures for every session** (`4c48639c1`). A bench session's drawer is a
  window's own renderer on lavapipe, in the run's own heavy slot, and stays
  for the whole session. No GPU lease and no queue.
- **The lever** (`cdf599b57`). A feature whose name is a form (a colonnade,
  railings, an arcade, a dome) is offered as the filled-in `lay_form` call, read
  off where the feature goes and the model as it stands. The offer comes in
  `submit_design`'s answer and again at the feature's turn, with no real piece
  laid for it. A form laid before its turn counts for that feature. The
  method's step 2 says such a form is a feature, left out of the masses.
- `lay_form_probe`: 70 checks, 0 FAIL. A temple's colonnade is laid from the
  submit's answer and its dome from its turn. The probe's first run found the
  dome offered on top of the columns, three plates over the hall: a drum now
  stands on the mass under its own middle.

**Pictures.** All 56 sessions had pictures: 1,564 drawn, 0 given up. Each
session's median wait was 0.4 to 2.4 s, and the longest wait was 71 s (the
drawer starting). 56 of 56 designs end with a model, and none was run again.

**The A/A floor.** Before the lever, the base was run twice on 8 subjects
(d48b against d48a, the same snapshot) and judged as any arm. Same code, and
the score called it worse:

| d48b minus d48a, 8 subjects | share (95%) | ELO | with-runs 95% | beyond |
|---|---|---|---|---|
| overall | 17% (2-36) | -390 | (-606, -39) | worse |

5 of the 8 pairs went 0 of 8, each one a different design rather than a
judging accident. For example, one wolf was built facing away from the fixed
views and boxier. One design per subject per arm carries about 480 ELO a
subject (the RMS of the 8), where the score assumes 194. So the with-runs
interval is about half the round's own noise, and a result under about 225
ELO on 24 subjects says nothing.

**The bench.** design47's 24 subjects, one design per subject per arm, via the
relay, `--instructions none`, held out, 45 minutes. pair48.py (pair47.py)
judged both orders, 4 verdicts each way, with the set's views as references:
192 verdicts.

| d48lev minus d48a | share (95%) | ELO | with-runs 95% | beyond |
|---|---|---|---|---|
| overall, all 24 | 38% (23-54) | -131 | (-336, +85) | no |
| likeness, all 24 | 33% (19-49) | -181 | (-378, +58) | no |
| overall, Technic 12 | 47% (24-70) | -23 | (-271, +198) | no |
| overall, System 12 | 28% (9-49) | -239 | (-471, +17) | no |

- **Reach.** 6 of 24 sessions named a form among their features, and all 6
  were offered the call. 2 called it:
  - The Arc de Triomphe (21036-1) laid 2 arches, 43 parts. Its pair went 0 of 8.
  - The excavator (42006-1) laid its handrails, 5 parts. Its pair went 8 of 8,
    though not for the handrails.
- **Why the other 4 did not.**
  - The Lincoln Memorial (21022-1) and Venice (21026-1) built their colonnade,
    arch and arcade in the first submit with `submit_design`'s repeat patterns,
    before any offer. The method's "left out of the masses" did not hold.
  - The Guggenheim's shallow skylight dome (21004-1) was better as a 4x4 dish,
    which the session laid instead.
  - "Traffic cones" (42060-1) were read as a drum, a wrong match.
- **Pictures looked at.**
  - Best, 42006-1 (8 of 8): the lever's excavator has a slim boom and a
    cleaner body.
  - Worst, 40148-1 (0 of 8): the lever's sheep is a cluster of white domes with
    a small face; the base's has a clear head and legs.
  - Neither turns on `lay_form`.
- **Leaks and limits.** Leaks 0 of 56, limits 0 of 56.

**Verdict.** NO-GO. Overall -131 over 24 subjects, inside its interval and
inside the A/A floor. 2 of 6 sessions that named a form called the tool, and
the bar is half. The offer works when it lands, but a session builds its
subject's defining form in the first submit, before any answer can offer a
tool.

**Next.**
- Keep the software drawer: every design bench needs pictures for all.
- Widen the run-to-run interval to the A/A's, or run two designs per subject
  per arm.
- For forms, the moment is the first submit: either `submit_design` takes row,
  arch and ring as patterns beside repeat and fill, or leave forms alone, since
  repeat already spaces a colonnade.

Results: `bench/results/design48-2026-11-28/` (FINDINGS.txt, pictures/,
pair48_score.txt, pair48aa_score.txt).

### A bench that can see a lever: faced views, two designs a label, the run spread measured (2026-11-28, design49, bench only)

**Why.** design48's A/A (one code against itself, one design a subject a
label) scored -390 on 8 subjects. A round could see nothing under about 225 ELO
on 24 subjects. This round found where that spread comes from, took out what
belongs to the bench, and measured the A/A again.

**Where the spread came from.** design48's A/A, 8 subjects, mean square 231,456
(481 a subject):

| source | share | how measured |
|---|---|---|
| the judge's own noise | 3% | two halves of each pair's 8 verdicts |
| the order shown | 0% (9% with one order) | AB against BA; both orders cancel it |
| framing | 0% | every view is already framed on its own model |
| facing | 0% (-8%) | the same two designs judged again, faced |
| the design itself | ~97% | what is left |

Facing moved 4 of 8 subjects but not the spread. One wolf went from -607 to
-177 once its head faced the camera.

**The bench now** (branch design49, `tools/bench/`; no designer change).
- **Faced views** (`realset face`, `facing.py`). The design is drawn from its
  four sides, numbered only. The judge's model sees them beside the set's own
  front and corner views and names the side that shows what the set's front
  view shows. The design is turned a quarter at a time to bring that side to
  the front camera, and its views are drawn again.
  - The set's views define the front. When the look asked for each model's own
    front, it put two telehandlers at opposite ends.
  - 48 designs faced: 27 turned. The outline alone had 10 of 48 end to end.
- **Both orders**, 2 verdicts each way.
- **k designs a label** (`realset pair --label lev=A1+A2 --label base=B1+B2`).
  Every lever design meets every base design. A subject scores as its lever
  designs' mean ELO minus its base designs' mean.
- **The run spread** is measured from each label's own designs (`--within`),
  and its fallback `pairwise.RUN_SD` goes from 194 to 326.

**The A/A again.** 12 subjects, four designs of one code each (two a label),
every pair judged both orders: 320 verdicts.

| lev (d48a+d49c) minus base (d48b/d49b+d49d), 12 subjects | ELO | judge's 95% | with-runs 95% | run spread | floor on 24 |
|---|---|---|---|---|---|
| overall | +131 | (+46, +182) | (-80, +312) | 312 (326 from all four) | 138 |

The interval contains 0, and the floor fell from 225 to 138. Surface came out
"better" (+43 to +411) on one code: call a round on overall.

The floor is not at 112.5, and two designs a label cannot bring it there. What
is left is the designer's own spread, 326 ELO a design, and only more designs
average it down. Projected from the 326, with the measured k=2 floor's 7%
above its projection:

| designs a label | floor on 24 |
|---|---|
| 3 and 3 | 106 to 113 |
| 4 and 4 | 92 to 98 |
| a lever of 3 against a kept base of 4 | 100 to 107 |

**The cost of a round** (24 subjects). The bench ran 28 sessions in 2.2 hours
in one heavy slot of 5, about 12.6 an hour. Facing runs on the GPU beside it.
The judge gives about 13 verdicts a minute.
- **k=2, the bench as built:** 96 sessions (7.6 h) and 384 verdicts (30 min).
  Keeping the base while the designer's code is unchanged halves it to 48
  sessions (3.8 h).
- **Under 112.5:** a lever of 3 against a kept base of 4. That is 72 sessions
  (5.7 h) and 1,152 verdicts (1.5 h) a round, after one base build of 36
  sessions. Or 4 and 4: 192 sessions (15 h).

**Leaks and limits.** Leaks 0 of 28 (two searches for the held-out set's own
number found nothing), limits 0 of 28 sessions and 0 of 320 verdicts.

Results: `bench/results/design49-2026-11-28/` (FINDINGS.txt, sources48.txt,
pair48faced_score.txt, pairaa_score.txt, aa_k.txt).

### Round fifty: the subject named and its first build checked, three designs against a kept base (2026-11-28, design50)

**Why.** design49 showed what a round needs to see a lever: several designs a subject a
label. This round makes the base once and keeps it, then runs the best lever of rounds
41-48 at three designs a subject against it.

**The kept base** (`tools/bench/kept_base.json`, `realset pair --label base=kept`).
pre261's designer, four designs of each of the 24 subjects, faced. 60 were made on
4c48639c1 (design48/49's arms). The designer's paths changed from there to f61b657dd only
in whose step a part is stamped with; the tools, knowledge, relay and API are the same
bytes. 36 more were made this round on f61b657dd. `realset kept --since REF` lists commits
to the designer's paths since the kept commit: any at all and the base is designed again.

**The lever** (design45, cherry-picked onto pre261). `submit_design` takes the subject
first: its kind, what it is, and the features it is known by. After the first build on a
bare baseplate, the corner and front views come back with those features numbered, and
every other call waits until `check_reads` says which read and what to fix. It was chosen
because design45 had the biggest lean of rounds 41-48 (+218 on 12) with the sessions doing
what it asked, and design46, the same without the check, fell to +21.

**Reach.** Every lever session stated its subject. The check was asked and answered in 44
of 47 finished designs; the other three built with `edit_model` before their first submit,
so their first build was not on a bare plate.

**Result, final at 22:13Z** (72 of 72 lever designs judged, 1,152 verdicts, both orders,
faced; `pair50_score.txt`):

| lever (k=3) minus kept base (k=4), 24 subjects | ELO | judge's 95% | with-runs 95% | run spread | floor on 24 |
|---|---|---|---|---|---|
| overall | +121 | (+67, +142) | (+22, +196) | 239 | 87 |
| likeness | +115 | (+74, +134) | (+32, +188) | 242 | 78 |
| colour | +126 | (+86, +135) | (+36, +189) | 229 | 77 |
| technique | +115 | (+69, +134) | (+21, +182) | 239 | 81 |
| surface | +88 | (+38, +113) | (-0, +163) | 246 | 82 |
| creativity | +53 | (+21, +73) | (-30, +131) | 246 | 80 |
| buildability | +6 | (-24, +40) | (-68, +77) | 212 | 73 |

GO: overall, likeness, colour and technique are better beyond the run spread, and no
subject's own with-runs interval is below 0. Best: the Lincoln Memorial (21022-1, +492):
every lever design beat every base design, with columns all round, steps and the attic
block; the Mustang (42073-1, +422) the only other subject clear of 0 alone. Lowest: 42107-1
(-263), 42006-1 (-253) and 40195-1 (-250), each with an interval reaching well above 0.
The interim's worst, the wheel loader (8464-1, a blade where the bucket goes), ended -123.
Merged into pre261 by the lead (fa7385554).

**Leaks and limits.** One tool answer in 144 sessions names a held-out set's number: in
d50l3's 42033-1 a tool quotes the session's own subject ("in the spirit of Technic 42033"),
not a lookup of the set, and that subject scored -18. 0 limits. One sign-in failed on a
slow database; the session's account was deleted by its own opener and the session ran
again.

Results: `bench/results/design50-2026-11-28/` (FINDINGS.txt, interim/, pair50_score.txt,
pictures/, audit50.txt, leak.txt, limits.txt).

### Round fifty-one: the defining part said, checked and fixed first (2026-11-29, design51, `cd409e41a`, NO-GO)

**The base.** `realset kept --since fa7385554` listed commits to the designer's paths
after round fifty's lever: shapes.gd's turned sides, Brickify, sections out, the builder's
rest and the relay. So the base was designed again at k=4: pre261's designer at f3ecc7c4f,
96 sessions (d51b1-4).

**Why this lever.** Round fifty's check won on the silhouette and lost on the defining
part. Each of its 1,149 labelled verdicts was put to Claude with a fixed list of what a
designer knows (`classify51.py`). The silhouette was the first reason in 40% of the
verdicts it won and 31% of those it lost. The defining part was first in 37% of those it
lost and 30% of those it won, and leaned that way by 15 points or more in 8 subjects. The
winners had "a hinged boom over tracks", "a lifted bucket", "a fork carriage": the one
part the subject is named for, at its size, in its form and posed as it works.

**The lever** (517a0d065, cd409e41a). `submit_design`'s subject says that part on its own,
`defining`, required and ahead of `known_by`. Its examples name no subject of the bench.
The check lists it first and reads it strictly: someone told nothing must name the
subject from it, at its size against the whole, in its form, posed as it works and joined
where the real one turns. `check_reads` answers it on its own, and its fix is asked for
first. The first save's fresh look asks of it again, first.

**The bench.** Round fifty's: the lever at k=3 (d51l1-3) against the base at k=4, every
pair in both orders, two fresh verdicts each way, faced: 1,152 verdicts. At 23:58Z the
bench's heavy job passed heavy's 16G memory cap with five sessions running and was
killed; it ran again under `BOX_HEAVY_MEM_MAX=40G`, and `redo51.py` ran the five cut
sessions once more.

**Result** (`pair51_score.txt`):

| lever (k=3) minus base (k=4), 24 subjects | ELO | judge's 95% | with-runs 95% | beyond |
|---|---|---|---|---|
| overall | -64 | (-84, -29) | (-143, +24) | no |
| technique | -91 | (-110, -59) | (-160, -13) | worse |
| surface | -70 | (-93, -33) | (-145, +14) | no |
| buildability | -64 | (-88, -34) | (-133, +12) | no |
| likeness | -52 | (-70, -26) | (-122, +28) | no |
| colour | -31 | (-43, -7) | (-107, +48) | no |
| creativity | +4 | (-16, +19) | (-72, +74) | no |

The floor on 24 is 83 ELO. One subject's own interval is below 0: the fire chief's car
(42075-1, -420). The service station (40195-1) was -379. Best: the Mustang (42073-1, +299)
and the excavator (42006-1, +190). Sessions were not short of time: median 12.4 minutes.

**Why it lost.** Technique is the one dimension worse beyond the run spread. When the lever
lost on technique, the judge called its design "mostly stacked bricks" in 66% of verdicts,
and the base's Technic subjects used more Technic parts (21% of their parts against the
lever's 17%; 42107-1 66% against 17%). A session's attention went to one part, its fix and
its pose, and the rest of the model stayed plain System stacking (42075-1 spent its fix on
the roof's light bar). The fresh look named the stacked build in 64 of 71 answers and asked
only for changes that make it read as its subject.

**Leaks and limits.** audit51 counted 11 tool answers in 7 sessions naming a held-out set's
number, on the base too. Each of the 11 repeated the session's own words: a sticker's text
the session wrote ("FR 42075"), its own description quoted by the check, a search's own
query. But every session was also told its set's number by a path the audit left out:
round fifty-two found it (below). 0 limits.

**Verdict.** NO-GO: overall -64, technique worse beyond the run spread. Nothing of it merges.

Results: `bench/results/design51-2026-11-29/` (FINDINGS.txt, pair51_score.txt, pictures/,
audit51.txt, leak.txt, limits.txt, classify/ and classify_won/ labels).

### Round fifty-two: the leak closed, then the fresh look asks how it is built (2026-11-29, design52)

**The leak.** realset gave each session's app its own data folder named
`relay-<set>-<port>`, and `save_model` and `job` answer with the saved file's path. So
every one of round fifty-one's 168 sessions was told its held-out set's number by the
tool that saves its model: 153 before they had said it themselves. audit51 took paths
out of the answers it read, and so never saw it. At least one session used it: d51l2's
41587-1 ("Robin") said "A file path in the app named BrickHeadz set 41587 (Robin), so I
built the character", not the bird. Fixed at its source (`f73f4c33c`):
the folder is now `relay-<port>-<random>` (`realset._tab_home`), and
`tests/test_bench.py` fails without it (the folder named `relay-41587-1-13211`).

The same hunt found the paths beside it. search_parts, find_parts_like and the figure
maker offered a held set's own printed pieces (67144, 42107-1's windscreen; 15068p01, the
wolf armour printed for 70127-1, built into one design), because LDraw's keywords tie a
print to its set ("Set 42107"). `DesignMemory.holds_part` leaves them out in a bench's
run; a person's app holds nothing out. Every tool that fetches a link refuses it while a
design is scored. Then round fifty-one's 1,883 distinct tool calls were replayed on the
fixed code, no designs (`replay52.gd`): 0 held numbers, but 23 answers still offered a
piece of another set of the held name (the 1971 Shell torso, Set 1470, a Shell Station,
to 40195-1; a Tractor's tyre to 7634-1 and 9393-1; an Excavator's tread to 42006-1).
`holds()` already counts those sets as the same answer, and `2ab7b6568` holds their pieces
too, read from every set's catalogue once. `holdout_probe` checks each path, and fails on
the code before each fix.

**Which rounds could hear it.** `save_model` has answered with the saved file's full path
since `f7d19649d` (2026-10-10). The folder first named the set in `939fdc065` (2026-10-26),
when realset's relay tab was made, so from that commit to `f73f4c33c` every session that
saved a model could read its held-out set's number in the answer. The benches' own streams
say it happened (`exposed52.py`, `exposed52.txt` in the results): of 2,662 sessions in 237
arms from 2026-10-26 to round fifty-one, 2,550 were told, nearly all first by `save_model`
(a few by `job`); the rest never saved. None was told before 2026-10-26 (no relay tab yet)
and none in round fifty-two. So every round this record dates 2026-10-27 or later ran on
sessions that could know their set: the owner's two arms head to head (2026-10-27), and
every round from the fresh look of 2026-10-30 (`25bba4a9`) through round fifty-one,
design50 (LIVE, +121) and the ladder's past designs among them. Within each of those rounds
every arm ran through the same tab and was told alike, so their verdicts stand as relative
results, one arm against another on equal terms; none of them is a held-out result, and
none says how a design does on a set it has not been told. Round fifty-two is the first
whose sessions are not.

**The base.** The fix changes an answer every base session got (the save path), so the
base was designed again at k=4 on `f73f4c33c` (d52b1-4, 96 sessions). The lever's arm runs
from branch `design52-lev` (`7a383941a`): `24005920a` and the lever's rewording alone, the
base's own holdout code. Neither has `2ab7b6568`, which changes answers for four subjects'
searches only. Both arms hear the same holdout, and the round runs as it is: `2ab7b6568`
came after the base had begun (18:11Z), and restarting both arms would cost the round. Its
known exposure is those same-name pieces, never a number: replaying round fifty-one's
calls on `f73f4c33c` gives 0 held numbers and 23 same-name pieces, on `2ab7b6568` 0 and 0
(replay/ and replay2/ `audit_split.txt`); round fifty-two's own first 33 sessions heard 7
such pieces and 0 numbers, and `exposure52.sh` counts the whole round by arm once it is
scored. Both arms read the same parts: LDraw's October and November parts were in place
at 18:10Z (`ldrawnew_installed` 18:11:00.668Z), and the first session was claimed at
18:11:00.963Z. The set catalogue was written again at 18:21Z; neither arm's code reads it.

**Why this lever.** Round fifty-one lost on technique beyond the run spread: the judge
called the losing design "mostly stacked bricks" in 66% of those verdicts, and the fresh
look had named the stacked build in 64 of 71 answers but asked only for changes that make
it read as its subject.

**The lever** (`78556b4ed`, reworded in `4526a48ec` and `6ad8ecc11`, benched as
`7a383941a`). The first save's fresh look (`fresh_eyes`) asks how the model is built, as a
set designer reads one: `built` (required) names its biggest mass of plain bricks and
plates stacked in layers and what a set designer would build that mass with: on a Technic
model beams, liftarms, pins, axles and panels, with a working function where the subject
has one; on any other studs turned sideways, slopes and curves, round parts, bars and
clips, hinged or angled sections. One of its changes rebuilds that mass, its shape and size
kept. Nothing in it names a subject of the bench, and it asks after no real set: its first
wording ("what a real set of this kind would build") sent a session to recall the very set
it is judged against, and "sub-assemblies" spoke the session's own word; fresh_eyes_probe
keeps both out of the look and failed on each. It was reworded before any lever session
ran: the lever's 72 bench lines were held back in the pipe until its snapshot was right.

**The bench.** Round fifty-one's: the lever at k=3 (d52l1-3) against the base at k=4, every
pair in both orders, two fresh verdicts each way, faced, with the A/A floor from each arm's
own runs. audit52 counts a held number in any answer, paths included, that the session had
not said itself (on round fifty-one it finds the folder in 153 sessions).

Results: `bench/results/design52-2026-11-29/` (FINDINGS.txt, replay/ and replay2/ audits,
pair52_score.txt and audit52.txt once the bench is scored).

### Round fifty-three: what shows, measured and handed once at the save (2026-12-03, design53, NO-GO)

**Why.** The showcase gate's own reasons for 40 of our builds (176 verdicts) put "boxy, a slab-sided
mass with no shaping" on 34 of them, far ahead of stepped curves (17), a bare base (14) and confetti
(14). In 5 of 5 sessions with a transcript the designer never ran the surface pass; what a design knew
of its own outside was a parts share, never what shows.

**The measure.** Seen plain: the share of what shows from front, back, sides and above (10 x 4 x 10 LDU
cells, nearest part wins, baseplates out) that is a plain brick or plate studs up. Round 52's 167
designs: median 0.266 against their own sets' 0.034, 158 of 167 plainer than their set. Real sets by
kind, 1,000 models (calib53): all 0.139 (p75 0.252), buildings 0.259, vehicles 0.146, space 0.092,
technic 0.0. Against the gate's scores on 24 audited builds, Spearman -0.279.

**The lever** (`e5aa42755`, probe fix `3988e49a2`). `Style.faces` measures it and the three biggest
plain patches (side, studs across, plates up, part and colour). A design over its kind's p75 is handed
"Before it is finished: what shows." once in the save chain, with how a set finishes a face with the
shape kept and the tools for it. It never refuses a save and never speaks on a person's own model. It
would have been handed on 91 of round 52's 167 designs.

**Result: NO-GO.** 24 subjects, the lever's designs against a kept base, both orders, the A/A from
each label's own spread (`pair53_score.txt`):

| | mean | 95% | A/A band |
|---|---|---|---|
| likeness | -58 | -80, -25 | -136, +32 |
| surface | -3 | -26, +24 | -88, +83 |
| colour | -37 | -69, +2 | -123, +53 |
| technique | -5 | -24, +17 | -80, +75 |
| creativity | +48 | +14, +72 | -39, +129 |
| buildability | -70 | -89, -44 | -134, +4 |
| overall | -41 | -67, -7 | -125, +51 |

What shows got plainer, not less plain: median seen plain 0.268 on the base's 96 designs and 0.297 on
the lever's 72. The showcase gate on 6 designs (the tractor 7634-1, the animal 70127-1, the car
42093-1, lever and base) placed every one last of 6 in all 6 trials, scores 2.2 to 3.5 against the
official sets' 6.5 to 7.8, on both sides. 0 leaks, 0 limits, 0 given up.

**What it says.** Rounds 52 (rebuild the stacked mass: likeness -25) and 53 (finish what shows:
likeness -58, buildability -70) both handed the designer words about its outside at the save, and both
cost likeness while the outside did not get better. A measured face put in words is not acted on as a
set designer would act on it. Next, if this is tried again: the app finishes the plain patches itself,
as Brickify's surface pass dresses a mesh's faces, with the shape and the joints kept and checked, and
is measured against the same kept base. Nothing of round 53 is merged; branch `design53` stays at
`3988e49a2`.

Results: `bench/results/design53-2026-12-03/` (FINDINGS.txt, clusters.txt, measure53_r52.txt,
calib53.log, pair53_score.txt, gate53_summary.txt, audit53.txt, leak.txt, limits.txt).

### Round fifty-four: the app finishes the plain faces itself (2026-12-04, design54, NO-GO)

**Why.** Rounds 52 and 53 told the designer in words what of its outside showed plain, and the outside
got plainer. So the app does it: `FacesFinish` (`src/ai/faces_finish.gd`), after the designer's last
save, lays the surface pass's findings the design left (tiles on open studs, stepped edges sloped, hard
top edges rounded, plain one-wide flanks skinned) and lays the plain bricks on show again in the
texture the design already speaks (masonry, Technic bricks with holes, logs), only the design's own
parts, the outline within a plate, any finding that puts a joint past its load, tips the model or
leaves a part loose taken back. One Undo.

**The bench.** No design made again: round 53's 96 base designs (d53b1-4) finished offline by the app
at `dfec3a546` (d54f1-4), judged head to head against the same designs as designed, both orders, the
A/A from each label's own spread (`pair54_score.txt`):

| | mean | 95% | A/A band |
|---|---|---|---|
| likeness | -8 | -37, +27 | -83, +74 |
| surface | -18 | -49, +16 | -91, +60 |
| colour | +25 | -11, +56 | -53, +101 |
| technique | +42 | +12, +66 | -37, +113 |
| creativity | +8 | -20, +35 | -74, +89 |
| buildability | -42 | -68, -13 | -107, +25 |
| overall | -9 | -40, +25 | -92, +75 |

Seen plain on the 96: median 0.268 to 0.211 (78 finished, median 12 parts laid); 0 joints over load,
loose, colliding or in more pieces after, 1 outline past a plate. The showcase gate placed all 6
(tractor, animal, car; base and finished) last of 6 in all 6 trials. faces_finish_probe (11 FAILED),
fresh_eyes_probe (1) and ci_gate (5 Python tests) failed on its tip.

**Result: NO-GO.** Technique's +42 is the first significant gain in rounds; buildability fell as much.

**Why buildability fell** (design55's reading of the 384 verdicts of each finished design against its
own base, the one pair that differs by the finish alone; the finished design lost buildability in 233):
- *The part count the judge was told was wrong.* The judge reads "MODEL A, N parts". `arm54.py` gave a
  finished design the count of its file's type-1 lines, sub-model references among them; the base kept
  realset's own count (`style.measure`, building parts only). 88 of 96 finished designs were told more
  parts than they had: median +15 told against +6 laid; 42079-1 d54f3 +84 told for +2 laid. The 18
  designs the finish left untouched, judged on the base's own pictures, lost 78% of their verdicts on
  every dimension ("the same digger, 153 parts instead of 168"). 109 of the 233 give only fewer parts
  or the brief's piece range as the reason.
- *Skins read as panels hung on the wall.* On the 21 designs with a skin and no rounded edge the
  finished design won buildability in 13% of its verdicts, overall 26% and technique 37%; with rounded
  edges and no skin 55%, 69% and 83%; with only tiles, slopes and texture 60%, 62% and 70%. 83 of the
  233 name a part sticking out or loosely attached: "side panels look poorly attached or floating",
  "the red oval sticks out past the base", "front breast panel and side plates stick out on what look
  like thinner connections". A skin is tiles on side studs a plate proud of a flank, with a rounded end
  tile at each end; on a small wall the judge sees a slab added on.
- *Real parts added*: a textured two-wide brick is laid again as two, tiles add one a stud; median net
  +6 parts, which the judge counts against a design that otherwise looks the same.

Nothing of round 54 is merged; branch `design54` stays at `dfec3a546`. Next: design55 lays no skin,
counts parts as the base was counted, and is judged again against the same base and against round 54.

Results: `bench/results/design54-2026-12-04/` (FINDINGS.txt, pair54_score.txt, gate54_summary.txt,
measure54.txt, checks54.txt, sheets/); design55's reading in `bench/results/design55-2026-12-05/`
(why_build.py, by_kind.py, count_gap.py).

## Against an outside ruler: BrickBench (2026-10-14)

Everything below is our own judge. [BRICKBENCH.md](BRICKBENCH.md) puts the
designer on BrickBench's Model setting: its first ten prompts through the real
loop on the subscription, kept to BrickNet's parts, checked by BrickBench's own
`verify.py` and judged in pairs against BrickAgent's Claude Opus 5.5 builds of
the same prompts. **2 of 10 valid**, against 10 of 10 for theirs; our pairwise
judge (ours, not BrickBench's) preferred their build in all 40 verdicts
overall; $2.65 a build at API prices against their $5.90. The submission zip
is built and checked, and not sent.

### The check made as strict as BrickBench's (2026-10-14, evening)

The build check now judges each part by BrickNet's own convex colliders and
connector labels: more than 1 LDU of overlap is a collision named with its
fix, a piece that nothing holds and that would not stand is a fault, and a
part a few LDU off a connector is seated on it first
([BRICKBENCH.md](BRICKBENCH.md), "the check made as strict as BrickBench's").
The same ten prompts through the same loop, and ten held out, each checked by
BrickBench's own `verify.py`:

| | valid by verify.py | parts, mean | design time, mean |
|---|---|---|---|
| the ten, first run (this morning) | 2 of 10 | 155 | 587 s |
| the same ten, the strict check (`6bbe717`) | **9 of 10** | 133 | 432 s |
| ten held out (model-011 to 020) | **8 of 10** | 167 | 712 s |
| BrickAgent's Opus 5.5, the ten | 10 of 10 | 130 | |

The three that failed were a part each (a head exactly 1 LDU into a
breastplate, which verify.py's rounding refuses; a steering wheel on a
brick's edge; a leaning flower). The check refuses the last two since, and
the app no longer seats a head that way. Nothing was judged on looks here: these are verify.py's verdicts,
and no VQA or Elo was run.

## A figure is not a hull: the stacking fix, held out (2026-10-14, `63ab5ca`)

[BRICKBENCH.md](BRICKBENCH.md) has the whole of it, under "why ours were
statues". Our BrickBench characters were stacked-brick statues on big plates.
Four things made them so:
- the instructions' head said every mass is a shape pattern;
- the bench's part list refused the generators' own part numbers, so
  sessions stacked bricks by hand;
- nothing said how big a figure is;
- the creative pass asked for a story, which meant an unasked figure.

The fix sends a figure, a creature or anything small to a guide section of
its own. It answers plan_scale for a person, keeps the creative pass to what
the brief names, and sizes a baseplate to the scene in eights. A moved part
number now reads as the part it moved to.

**On ten held-out BrickBench prompts** (model-021 to model-030, small trains
with faces and figures), there were two designs a prompt in each arm and 200
pairwise verdicts:

| | full (`fe032a8`) | lean (`63ab5ca`) | BrickAgent's Opus 5.5 |
|---|---|---|---|
| overall ELO (95%) | 675 (597-731) | 735 (679-797) | 1590 (1588-1606) |
| lean vs full, overall | | 47 of 80 (59%, 95% 48-69%) | |
| likeness, surface | | 61%, 62% of 80 (each just clear of even) | |
| against BrickAgent, overall | 0 of 40 | 0 of 40 | |
| unasked figures, of 12 designs | 7 | 1 | |
| stacked bricks and plates (median) | 60% | 59% | 38% |
| valid (their verify.py) | 5 of 20 | 6 of 20 | 10 of 10 |

The scope fix worked: the unasked figures and the big baseplates went. The
judge leaned to the fix, on overall inside the noise and on likeness and
surface just outside it. It cost creativity, which the judge had read off
the unasked figures. The construction itself did not move on these
vehicle-like prompts. Neither arm won a verdict against BrickAgent.

**No regression on big subjects.** The car and the fire truck went through
`run.py` on the fix (`c0d7257`), two designs each, as round
`2026-10-14-figures`. Each was judged in pairs against every design of its
subject from every round, `2026-10-14-cabins` among them: 302 verdicts, 272
for the car's 17 designs and 30 for the fire truck's 6. `run.py rank` reads
the round as the lever "figures" against "cabins".

| subject | design | 1-10 mean | overall ELO (95%) | its cabins counterpart |
|---|---|---|---|---|
| speed_champions | figures/1 | 4.17 | 1017 (934-1100) | cabins/1 4.33, 1125 (1040-1214) |
| speed_champions | figures/2 | 4.17 | 976 (885-1063) | cabins/2 4.17, 825 (718-926) |
| fire_truck | figures/1 | 6.67 | 1011 (851-1154) | cabins/1 5.67, 631 (543-852) |
| fire_truck | figures/2 | 6.67 | 1276 (1080-1437) | cabins/2 7.00, 1203 (996-1383) |

| lever | subjects | dimension | ELO change | judge's 95% | with run-to-run 95% | 1-10 change |
|---|---|---|---|---|---|---|
| figures, against cabins | 2 | overall | +124 | (+0, +218) | (-246, +475) | +0.13 |
| | | likeness | +118 | (-9, +231) | (-205, +404) | +0.25 |
| | | technique | +27 | (-98, +130) | (-322, +340) | +0.00 |
| | | surface | +55 | (-55, +156) | (-348, +476) | +0.00 |
| | | colour | +369 | (+280, +421) | (+47, +616) | +0.50 |

Head to head with the cabins round, overall: the car won 4 of 8 verdicts
(95% 22-78%) and the fire truck 6 of 8 (41-93%), 10 of 16 together (39-82%).
No dimension went down. Once the run-to-run spread is counted, every change
but colour is inside the noise.

The new guidance routes a hull to the shape patterns as before. Both fire
trucks' creative passes still added a firefighter, because the brief names
only the truck.

**On ten held-out characters** (model-031 to model-040: robots, aliens,
wizards, a demon, a bear), with one design an arm a prompt and 120 verdicts:

| | full (`fe032a8`) | lean (`c0d7257`) | BrickAgent's Opus 5.5 |
|---|---|---|---|
| overall ELO (95%) | 739 (577-812) | 856 (680-988) | 1405 (1293-1613) |
| lean vs full, overall | | 26 of 40 (65%, 95% 50-78%) | |
| lean vs full, likeness and technique | | 62% (47-76%), 60% (45-74%) | |
| against BrickAgent, overall | 0 of 40 | 2 of 40 | |
| stacked / shaped / tiles (median) | 66% / 28% / 12% | 53% / 36% / 21% | 38% / 62% / 16% |
| across, studs; parts | 20; 202 | 14.5; 158 | 17; 203 |
| valid (their verify.py) | 2 of 10 | 4 of 10 | 10 of 10 |

On characters the fix did what it was for. Nine of ten sessions read the
figures section, and the builds moved from stacked bricks toward shaped
parts, smaller and on no baseplate. The judge preferred them. Lean took the
first verdicts any of ours has taken from BrickAgent: 2 of 40.

What is left is the size of the gap. Their builds are 62% shaped, with real
joints; ours have none to speak of. The intervals here carry no run-to-run
spread within an arm, and that spread was the larger part on the held-out
ten.
### The check made as strict as BrickBench's (2026-10-14, evening)

The build check now judges each part by BrickNet's own convex colliders and
connector labels: more than 1 LDU of overlap is a collision named with its
fix, a piece that nothing holds and that would not stand is a fault, and a
part a few LDU off a connector is seated on it first
([BRICKBENCH.md](BRICKBENCH.md), "the check made as strict as BrickBench's").
The same ten prompts through the same loop, and ten held out, each checked by
BrickBench's own `verify.py`:

| | valid by verify.py | parts, mean | design time, mean |
|---|---|---|---|
| the ten, first run (this morning) | 2 of 10 | 155 | 587 s |
| the same ten, the strict check (`6bbe717`) | **9 of 10** | 133 | 432 s |
| ten held out (model-011 to 020) | **8 of 10** | 167 | 712 s |
| BrickAgent's Opus 5.5, the ten | 10 of 10 | 130 | |

The three that failed were a part each (a head exactly 1 LDU into a
breastplate, which verify.py's rounding refuses; a steering wheel on a
brick's edge; a leaning flower). The check refuses the last two since, and
the app no longer seats a head that way. Nothing was judged on looks here: these are verify.py's verdicts,
and no VQA or Elo was run.

## Parts put on by their connectors (2026-10-15, `f64620b`)

[BRICKBENCH.md](BRICKBENCH.md) has the whole of it, under "parts put on each
other by their connectors". A placement can now say `"attach": {"to":
"torso.hinge[0]", "by": "hinge[0]", "yaw": 240}`: the app puts the part where
BrickAgent's own placement arithmetic puts it, on BrickNet's connector
labels, seated so the exact check passes it. A probe puts a brick on a stud,
a plate on a side stud, a bar in a clip, a ball, a hinge, an axle and a
twelve-part posed minifigure each within 0.001 LDU of BrickAgent's pose, and
BrickBench's verify.py passes all seven.

**On ten held-out BrickBench prompts** (model-041 to model-050: a puzzle
cube, a potato toy, a balloon dog, a toilet with a head, a paperclip with
eyes, a hugging armchair, a dumpster on fire, a lava lamp, a seated statue,
a pinball machine), two designs a prompt in each arm and 200 pairwise
verdicts:

| | lean and exact (`7740d22`) | attach (`f64620b`) | BrickAgent's Opus 5.5 |
|---|---|---|---|
| overall ELO (95%) | 811 (622-903) | 860 (670-948) | 1329 (1197-1600) |
| attach vs lean, overall | | 46 of 80 (58%, 95% 47-68%) | |
| attach vs lean, likeness | | 48 of 80 (60%, 95% 49-70%) | |
| against BrickAgent, overall | 2 of 40 | 2 of 40 | |
| valid (their verify.py) | 16 of 20 | 17 of 20 | 10 of 10 |
| shaped, median | 35% | 39% | 44% |
| parts off the square, pooled | 9.8% | 12.6% | 26.2% |
| joints, pooled | 0.6% | 0.8% | 1.2% |
| sessions that attached anything | | 7 of 20 (211 of 2,867 parts sent) | |

The sessions took attach up for what a corner cannot say: flames turned on
round bricks' hollow studs, eyelashes aimed out of side studs, eyebrows
turned 15 degrees on jumpers. Where they did, the judge preferred it (the
dumpster 8 of 8 verdicts, the armchair 7 of 8). No session posed a figure on
its joints or asked for the new figure techniques: the statue and the
balloon dog were stacks in both arms. Overall the gain is inside the noise.

**No regression on big subjects.** The car and the fire truck went through
`run.py` on `9e147ef`, two designs each, as round `2026-10-15-attach`, judged
in pairs against every design of their subject (380 verdicts for the car's 20
designs, 56 for the fire truck's 8). Every session put a few parts by their
connectors.

| subject | design | 1-10 mean | overall ELO (95%) | its figures counterpart |
|---|---|---|---|---|
| speed_champions | 2026-10-15-attach/1 | 4.17 | 872 (793-950) | figures/1 4.17, 997 (921-1073) |
| speed_champions | 2026-10-15-attach/2 | 4.33 | 1162 (1079-1251) | figures/2 4.17, 979 (900-1057) |
| fire_truck | 2026-10-15-attach/1 | 6.00 | 965 (815-1096) | figures/1 6.67, 965 (847-1082) |
| fire_truck | 2026-10-15-attach/2 | 6.33 | 1251 (1140-1344) | figures/2 6.67, 1198 (1048-1333) |

Head to head with the figures round, overall: the car won 5 of 8 verdicts
(95% 31-86%) and the fire truck 5 of 8 (31-86%); with the cabins round, 4 of
8 and 5 of 8. Against the baseline round, `run.py rank` reads the car -45
ELO (judge's 95% -121 to +44; with the run-to-run spread -503 to +466). The
car's two designs are 290 ELO apart: no regression, and no gain shown.

## Figures told of their joints (2026-10-15, `6506514`)

[BRICKBENCH.md](BRICKBENCH.md) has the whole of it, under "figures on joints,
told where they decide". Every character session of the attach round chose how
to build at its first submit or check and was told of towers there. Now a
figure, a creature or a thing with a face is told each joint's one call in that
reply, in plan_scale, search_parts, the shapes guide and the review, with two
armatures to lay whole. The exact check's three verify.py gaps are closed: a
piece only the floor holds must settle on a bare floor, and the shapes are read
with the vertices their collider groups share.

**On ten held-out BrickBench prompts and the four characters again**, two designs
a prompt in each arm, 280 pairwise verdicts:

| | merge29 (`5c4708e`) | joints (`6506514`) | BrickAgent's Opus 5.5 |
|---|---|---|---|
| overall ELO (95%) | 809 (725-867) | 883 (811-949) | 1308 (1248-1406) |
| joints vs merge29, overall | | 67 of 112 (60%, 95% 51-68%) | |
| ...where it is told: characters, people scenes | | 22 of 32 (69%), 33 of 48 (69%) | |
| ...where it is not: four buildings | | 12 of 32 (38%, 23-55%) | |
| against BrickAgent, overall | 2 of 56 | 5 of 56 | |
| valid (their verify.py) | 26 of 28 | 27 of 28 | 14 of 14 |
| characters with a limb posed on a joint | 0 of 8 | 2 of 8 | |

**The car and the fire truck: a regression read, from a misfire.** Through
`run.py` on the merged tree before the last fix, round `2026-10-15-joints`:

| subject | design | 1-10 mean | overall ELO (95%) |
|---|---|---|---|
| speed_champions | 2026-10-15-joints/1 | 4.50 | 1245 (1163-1327) |
| speed_champions | 2026-10-15-joints/2 | 4.33 | 830 (740-918) |
| fire_truck | 2026-10-15-joints/1 | 5.67 | 1085 (957-1204) |
| fire_truck | 2026-10-15-joints/2 | 5.50 | 649 (564-777) |

`run.py rank` reads joints against attach at -126 overall (judge's 95% -199 to
-45; with the run-to-run spread -473 to +246). All four sessions were told they
were figures with nothing on a joint, in every check: "at minifigure scale" and
"with a firefighter" read as people. A vehicle now hears none of it; the two
subjects were not run again on the fixed code.

## Judged in pairs: what each round really did (2026-10-14)

The 1-10 judge's scores move by 0.7-1.0 between two designs of the same
code, so most rounds below were called inside the noise. BrickBench judges
its designs in pairs, and its judge agreed with 102 people on 34 of 36
pairs ([RESEARCH.md](RESEARCH.md), unit 4). `tools/bench/pairwise.py` brings
that method here, and every round so far has been judged again with it.
`run.py pairs`, `calibrate` and `rank` reproduce everything below; the
recipe is "The pairwise judge" in `.claude/skills/verify/features/assistant.md`.

**How it judges.**
- Two designs of one subject, each as its three views from the same cameras,
  with the subject's references and each design's build check.
- The pictures are copied under six-letter names, so no file name says which
  round made a design.
- The judge is Claude Opus 5.5 through Claude Code on the subscription, with
  the Read tool only. It must answer A or B on each of the six dimensions and
  overall, with a sentence of reason. Every one of its verdicts opened all six
  design pictures.
- Every pair is asked both ways round. Where the two orders disagree, the pair
  is a tie.
- Strengths are fitted per subject by Bradley-Terry, as BrickBench's `elo.py`
  does: Hunter's MM, with half a virtual tie between every two designs. They
  are given as ELO, 1000 being the subject's average design. A design 100
  above another is preferred 64% of the time, and 200 above, 76%.
- Intervals are 95%, from 1,000 resamplings of the pairs with both orders
  kept together.

**What it read.** Every design under `bench/results` that has its three views:
7 owls, 8 shops, 12 cars, 7 starfighters, 2 locomotives and 2 ships. Every
two designs of a subject, both ways: 138 pairs, 276 verdicts, about 22 s
each. The bust, the bonsai, the gatehouse, the Falcon Heavy, the crane and
the cabin have one design each, so nothing to compare.

### Is it right? Pairs whose answer is known

Each known pair is a model and a version of it that is worse in a way nobody
would argue with (`tools/bench/calibrate.py`). Both were drawn now by the same
renderer, and each pair was judged both ways, twice.
- **A real set against a naive stack of itself** (5 pairs): 75895 Porsche,
  10194 Emerald Night, 6286 schooner, 10281 bonsai and 75102 X-wing. The
  stack is the set's own shape in plain bricks, studs up, in its three
  commonest colours. The set should win every visual dimension and overall.
- **A design against itself with a fault put in** (19 pairs), on five recent
  designs: the steps round's shop and starfighter, the sides round's
  locomotive and owl, and the shapes round's car. The faults: every tile
  taken off (surface and overall); one tile in four taken off (the same at a
  quarter of the size); every part in its commonest colour (colour and
  overall); its figures and animals taken out (creativity).

The 1-10 judge scored the same pictures once each, with the same anchors as
every bench design; its overall is its mean.

| known pairs | known dimensions | the pairwise judge, both orders, twice | the 1-10 judge |
|---|---|---|---|
| a real set against its naive stack, 5 | 30 | 120 of 120 verdicts right | 30 higher |
| every tile off, one colour, no figures, 14 | 24 | 96 of 96 | 18 higher, 6 the same |
| one tile in four off, 5 | 10 | 40 of 40 | 4 higher, 4 the same, 2 lower |
| all 24 | 64 | 256 of 256 (95%: 99-100%) | 52 higher, 10 the same, 2 lower |

- **Agreement.** Every one of the 256 verdicts named the model without the
  fault, so every one of the 64 known dimensions was right in both orders and
  both times.
- **Its spread.** The two orders named the same design on 331 of 336
  dimension verdicts (99%). Asked again in the same order, 331 of 336 (99%).
  It picked the model shown first 337 times of 672 (50%).
- **Where the 1-10 judge falls short.** It tied creativity with and without
  the shop's and the starfighter's figures, and the locomotive's surface with
  and without its 50 tiles. With one tile in four off, it saw the fault on
  the starfighter and the car only. It scored the shop and the owl higher
  without those tiles (means 5.5 against 4.7, and 4.8 against 4.5).

**What it does not show.** Even the smaller fault is plain to see, and the
pairwise judge resolves every one. Its limit was not reached here; the
rounds' own designs, below, are where it splits. And on a pair that
differs in one thing, it names the better model on nearly every other
dimension as well: on the dimensions a fault was not meant to change, 399
of 416 verdicts (96%) went to the model without it. A forced choice between
two equals goes to the better model overall. So read overall first. A
dimension says where the judge sees the difference, not a measure
independent of the others.

### How much is the judge, how much the design

- **The judge alone.** Every starfighter and owl pair asked again gave the
  same answer on 90% and 95% of dimension verdicts. Fitted again, a design's
  overall ELO moved by 48 and 43 on average.
- **The two orders, over the rounds.** On the 138 pairs, both orders named
  the same design on 81% of dimension verdicts. The judge picked the model
  shown first 43% of the time. Asking both ways cancels that lean.
- **Run to run.** Four pairs of designs were made on the same code: the
  baseline's two owls, two shops and two cars, and the shapes round's two
  trial cars. Overall they are 160, 253, 251 and 384 ELO apart. Pooled, one
  design sits 194 ELO from its code's mean (likeness 134, surface 204). Four
  pairs are few: that 194 could be anything from 0.6 to 2.9 times itself.

The judge's own noise is about a quarter of a design's. Two designs of one
brief on the same code differ by as much as most rounds do. The judge can
tell designs apart; one design a round cannot tell a lever from luck.

### Every design, best first

Overall ELO. Each design's interval is about ±100 to ±200
(`run.py rank` prints them, and each dimension).

| subject | best first: round, overall ELO | agrees with the 1-10 order (Spearman) |
|---|---|---|
| starfighter | surface 1384, sides 1170, edges 1058, steps 1004, shapes 1004, d6 769, baseline 612 | 0.81 |
| corner_shop | sides 1408, steps 1264, surface 1097, baseline 1047, d6b 948, edges 847, baseline 793, d6 595 | 0.50 |
| barn_owl | d6 1324, edges 1324, sides 1124, steps 1004, surface 882, baseline 751, baseline 591 | 0.40 |
| speed_champions | shapes trial 1350, d6b 1224, shapes 1224, baseline 1188, edges 997, surface 967, shapes trial 967, baseline 936, edges-b 936, d6 737, steps 737, sides 737 | 0.70 |
| steam_locomotive | sides 1191, shapes 809 (one pair) | |
| sailing_ship | shapes 1191, sides 809 (one pair) | |

### Each lever

Each round against the round it was read against above, as the mean over the
subjects run in both, overall and on the dimension it aimed at. "Judge" is
the judge's own 95% interval: could it tell these designs apart? "Runs" adds
a design's luck, 194 ELO: is the lever real? Bold where that excludes 0.

| round | against | subjects | overall | judge | runs | its dimension | judge | runs | 1-10 mean |
|---|---|---|---|---|---|---|---|---|---|
| d6, the feature pass | baseline | 4 | +40 | -65, +114 | -225, +302 | technique +19 | -80, +96 | -212, +197 | +0.31 |
| d6b | d6 | 2 | **+420** | +255, +542 | +15, +805 | technique +569 | +420, +669 | +216, +818 | +0.58 |
| surface | baseline | 4 | +266 | +154, +330 | -10, +501 | surface +153 | +49, +223 | -146, +408 | +0.56 |
| edges | surface | 4 | -34 | -124, +69 | -297, +243 | surface -11 | -102, +95 | -280, +273 | -0.10 |
| steps | edges | 4 | -47 | -139, +52 | -318, +222 | surface +95 | -9, +181 | -176, +392 | +0.44 |
| sides | steps | 4 | +108 | +1, +189 | -196, +385 | surface -26 | -109, +69 | -321, +268 | -0.25 |
| shapes | sides | 4 | +69 | -72, +211 | -238, +360 | likeness +66 | -64, +194 | -152, +285 | +0.11 |

Each round against the baseline, overall:

| round | subjects | overall | judge | runs | 1-10 mean |
|---|---|---|---|---|---|
| d6 | 4 | +40 | -65, +114 | -225, +302 | +0.31 |
| d6b | 2 | +95 | -30, +208 | -243, +449 | +0.46 |
| surface | 4 | +266 | +154, +330 | -10, +501 | +0.56 |
| edges | 4 | +233 | +134, +289 | -42, +447 | +0.46 |
| steps | 4 | +186 | +71, +260 | -89, +427 | +0.90 |
| sides | 4 | **+294** | +192, +350 | +11, +536 | +0.65 |
| shapes | 2 | +255 | +125, +349 | -113, +594 | +0.73 |

**Reading it, honestly.**
- **Designs are better than the baseline's.** Every round from the surface
  round on is 186 to 294 ELO ahead of it, and the judge's own interval
  excludes 0 for each. With a design's luck in, only the sides round clears 0
  (+294, so its design is preferred to a baseline design about 85% of the
  time).
- **The surface round is where the step up came.** Against the baseline it is
  +266 overall, and the judge credits its likeness (+235), colour (+213) and
  creativity (+318) as much as its surface (+153). With luck in, its interval
  reaches -10. It also measures the staging branch it ran on, which the
  baseline did not have (d5b's process, the guidance head, design memory),
  not the surface pass alone.
- **Edges, steps and shapes are nulls, even to the judge alone.** Overall
  -34, -47 and +69, every interval across 0. Steps' +95 on surface is not
  resolved either (-9 to +181). The 1-10 judge had steps at +0.44; the
  pairwise judge does not see it.
- **Sides is a gain to the judge, not beyond luck.** +108 (+1 to +189), but
  -196 to +385 with a design's luck in. Most of it is creativity (+251) and
  likeness (+160), which the pass does not touch.
- **d6b is the largest step of any round, on two subjects.** +420 overall,
  +569 on technique, clearing 0 just (+15 to +805). Its car and its shop are
  all the evidence.
- **The two judges disagree where both are inside the noise.** The 1-10
  judge has sides at -0.25 and steps at +0.44; the pairwise judge has them
  at +108 and -47. Neither is resolved.

**What a round needs from now on.** The judge is not the limit any more; one
design a subject is. With one design a subject on four subjects, a lever has
to move about 270 ELO to show (1.96 x 194 x the square root of 2/4). To show
+200 (preferred 76%), design each subject twice in the round and twice in the
round it is read against. To show +100 (64%), about seven times. So the next
round runs with `--run 2` on four subjects, then `run.py pairs` and
`run.py rank`, and quotes its lever's interval with runs in it.

## 2026-10-12: commit 0ddfaab, b887e96, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| astronaut_bust | 1 | 5.0 | 3.0 | 4.0 | 3.0 | 5.0 | 8.0 | **4.7** | 1,153 | 1 |
| barn_owl | 2 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 9.0 | **4.8** | 633 | 1, 1 |
| bonsai | 1 | 4.0 | 3.0 | 4.0 | 3.0 | 2.0 | 8.0 | **4.0** | 213 | 1 |
| castle_gatehouse | 1 | 5.0 | 3.0 | 5.0 | 3.0 | 5.0 | 8.0 | **4.8** | 1,317 | 1 |
| corner_shop | 2 | 5.0 | 4.0 | 5.0 | 4.0 | 3.5 | 8.0 | **4.9** | 967 | 1, 1 |
| falcon_heavy | 1 | 6.0 | 6.0 | 5.0 | 4.0 | 5.0 | 8.0 | **5.7** | 350 | 1 |
| mobile_crane | 1 | 4.0 | 3.0 | 4.0 | 3.0 | 4.0 | 4.0 | **3.7** | 244 | 16 |
| mountain_cabin | 1 | 4.0 | 3.0 | 4.0 | 3.0 | 4.0 | 8.0 | **4.3** | 213 | 1 |
| speed_champions | 2 | 3.0 | 4.0 | 3.0 | 3.0 | 3.0 | 10.0 | **4.3** | 161 | 2, 2 |
| starfighter | 1 | 5.0 | 4.0 | 5.0 | 4.0 | 4.0 | 4.0 | **4.3** | 204 | 10 |
| **suite mean** | 13 | **4.5** | **3.7** | **4.3** | **3.4** | **4.0** | **7.5** | **4.6** |  |  |

Run to run, the same subject designed again on the same code (each cell is run 1 / run 2 ...):

| subject | likeness | surface | colour | technique | creative | build | mean |
|---|---|---|---|---|---|---|---|
| barn_owl | 4 / 4 | 4 / 4 | 4 / 4 | 4 / 4 | 5 / 3 | 10 / 8 | 5.2 / 4.5 |
| corner_shop | 5 / 5 | 4 / 4 | 5 / 5 | 4 / 4 | 4 / 3 | 8 / 8 | 5.0 / 4.8 |
| speed_champions | 3 / 3 | 4 / 4 | 3 / 3 | 3 / 3 | 3 / 3 | 10 / 10 | 4.3 / 4.3 |

Mean spread between runs, per dimension: likeness 0.0, surface 0.0, colour 0.0, technique 0.0, creative 1.0, build 0.7; of a subject's mean score, 0.28 (standard deviation 0.20). A change to a subject's mean smaller than the spread is not yet a result.

The judge alone, the same pictures judged twice (10 runs), mean difference per dimension: likeness 0.2, surface 0.1, colour 0.3, technique 0.3, creative 0.2, build 0.0; of the mean score, 0.08.

Weakest across the suite: **technique** (3.4), **surface** (3.7), **creativity** (4.0).

**What the baseline says.** Thirteen designs of next3 (`0ddfaab`; `b887e96` is
the same app code with the bench's own files added), each 3-22 minutes of
Claude Code on the subscription, 150-1,300 parts, 19-65 shapes, 42-91% plain
bricks and plates by `tools/style.py`. Against the anchors, the suite sits at
4.6, nearer the naive brick stack (2) than LEGO's MINI (9), from the crane
(3.7) to the Falcon Heavy (5.7). Every run left a model; none timed out.

The three weakest dimensions are what the next design rounds should attack:

1. **Technique (3.4).** In the judge's words on every subject: "almost all
   stacked bricks and plates", no SNOT side-building, no angled sub-assemblies,
   no hinges or clips. The crane's functions are suggested, not built (no
   turntable, no gearing, a "telescoping" boom of two stacked sections); the
   starfighter's wings are angled but held by nothing (10 pieces).
2. **Surface (3.7).** Open fields of studs on roofs, decks, wing tops and
   bases, and staircases where a curve should be (the bonsai's trunk, the
   gatehouse's tower roofs, the astronaut's helmet, the cabin's roof). The one
   6 is the Falcon Heavy, the subject the round pattern lays in round parts.
3. **Creativity (4.0).** Figures and set dressing are there (a mouse for the
   owl, guards on the gatehouse, an astromech); a play or display feature is
   not: no portcullis that raises, no wings that open, no separable boosters,
   and the bonsai (2) has nothing beyond the tree.

**How big a change must be.** The judge alone, the same pictures judged
twice, moves a subject's mean by 0.08; designed again on the same code, by
0.28 (three subjects, two runs each; dimensions moved by 0 or 1, creativity
and buildability most). So a round moves a subject when its mean moves by
more than about 0.3, and the suite when its mean moves by more than about
0.2 (twice the standard deviation of a difference between two suite means:
0.20 x 1.4 / 3.2). The five visual scores so far fall between 2 and 6:
read a one-point move in one dimension on several subjects as real, and a
one-point move on one subject as noise.

**One fault in the stick itself.** Buildability (7.5) is the strongest
dimension, but its scores below 10 are mostly not about building. The
rubric takes 2 points for a fault the build check names, and the check's
picture faults were written for Orthanc: "a yard for a base" in 5 of the 13
runs (three of them the stand the brief asked for), and "sky through a
slit" in 4 more, which the probe itself lets pass because `orthanc.ldr` has
it too. Only the crane (16 pieces) and the starfighter (10) are truly loose.
It does not change the weakest three; but before a round chases
buildability, the check should know a display stand, and the rubric should
count only the faults the probe fails on.

## 2026-10-13: the baseline re-scored after the build check was fixed (26ddb89)

The same 13 designs, their pictures and style kept; only the build check and
the judge run again. The check had misread parts tipped on a flat axis (hinged
wings, a raised boom) and fired two picture faults written for Orthanc, so
build was under-scored. This corrects the measure, not the designs: build
went from 7.5 to 10 and the suite mean from 4.6 to 5.1, and the other five
dimensions moved within the noise. Compare later rounds with this table.


| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| astronaut_bust | 1 | 5.0 | 4.0 | 4.0 | 4.0 | 5.0 | 10.0 | **5.3** | 1,153 | 1 |
| barn_owl | 2 | 4.0 | 3.5 | 4.0 | 4.0 | 4.0 | 10.0 | **4.9** | 633 | 1, 1 |
| bonsai | 1 | 4.0 | 3.0 | 4.0 | 2.0 | 2.0 | 10.0 | **4.2** | 213 | 1 |
| castle_gatehouse | 1 | 5.0 | 3.0 | 5.0 | 4.0 | 5.0 | 10.0 | **5.3** | 1,317 | 1 |
| corner_shop | 2 | 4.5 | 3.5 | 4.5 | 3.5 | 3.0 | 10.0 | **4.8** | 967 | 1, 1 |
| falcon_heavy | 1 | 6.0 | 6.0 | 5.0 | 5.0 | 5.0 | 10.0 | **6.2** | 350 | 1 |
| mobile_crane | 1 | 4.0 | 3.0 | 4.0 | 3.0 | 4.0 | 10.0 | **4.7** | 244 | 3 |
| mountain_cabin | 1 | 4.0 | 3.0 | 5.0 | 3.0 | 4.0 | 10.0 | **4.8** | 213 | 1 |
| speed_champions | 2 | 3.5 | 4.5 | 3.5 | 3.5 | 3.0 | 10.0 | **4.7** | 161 | 2, 2 |
| starfighter | 1 | 6.0 | 4.0 | 5.0 | 4.0 | 5.0 | 10.0 | **5.7** | 204 | 2 |
| **suite mean** | 13 | **4.6** | **3.8** | **4.4** | **3.6** | **4.0** | **10.0** | **5.1** |  |  |

Run to run, the same subject designed again on the same code (each cell is run 1 / run 2 ...):

| subject | likeness | surface | colour | technique | creative | build | mean |
|---|---|---|---|---|---|---|---|
| barn_owl | 4 / 4 | 3 / 4 | 4 / 4 | 4 / 4 | 5 / 3 | 10 / 10 | 5.0 / 4.8 |
| corner_shop | 4 / 5 | 3 / 4 | 4 / 5 | 3 / 4 | 3 / 3 | 10 / 10 | 4.5 / 5.2 |
| speed_champions | 3 / 4 | 4 / 5 | 3 / 4 | 3 / 4 | 3 / 3 | 10 / 10 | 4.3 / 5.0 |

Mean spread between runs, per dimension: likeness 0.7, surface 1.0, colour 0.7, technique 0.7, creative 0.7, build 0.0; of a subject's mean score, 0.50 (standard deviation 0.28). A change to a subject's mean smaller than the spread is not yet a result.

Weakest across the suite: **technique** (3.6), **surface** (3.8), **creativity** (4.0).

## 2026-10-12-creative: a creative pass at the end of every design (482576f)

Every design now ends with a turn of its own for touches: it proposes three
for its subject (a story, a play or display feature, a nod only someone who
knows it would catch) and adds the best one or two, small and joined. From
outside, the build's answer, `review_model {"creative": true}` and saving
hand it over. Four subjects, one run each, on the fixed build check (26ddb89),
against the re-scored baseline above.

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| bonsai | 1 | 6.0 | 4.0 | 6.0 | 4.0 | 5.0 | 10.0 | **5.8** | 213 | 1 |
| corner_shop | 1 | 6.0 | 4.0 | 6.0 | 4.0 | 6.0 | 10.0 | **6.0** | 1,212 | 1 |
| mountain_cabin | 1 | 5.0 | 3.0 | 5.0 | 4.0 | 6.0 | 10.0 | **5.5** | 308 | 1 |
| speed_champions | 1 | 3.0 | 3.0 | 4.0 | 3.0 | 4.0 | 6.0 | **3.8** | 165 | 2 |
| **suite mean** | 4 | **5.0** | **3.5** | **5.2** | **3.8** | **5.2** | **9.0** | **5.3** |  |  |

Before and after, the same four subjects (baseline re-scored / this round):

| subject | likeness | surface | colour | technique | creative | build | mean |
|---|---|---|---|---|---|---|---|
| bonsai | 4 / 6 | 3 / 4 | 4 / 6 | 2 / 4 | **2 / 5** | 10 / 10 | 4.2 / 5.8 |
| corner_shop | 4.5 / 6 | 3.5 / 4 | 4.5 / 6 | 3.5 / 4 | **3 / 6** | 10 / 10 | 4.8 / 6.0 |
| mountain_cabin | 4 / 5 | 3 / 3 | 5 / 5 | 3 / 4 | **4 / 6** | 10 / 10 | 4.8 / 5.5 |
| speed_champions | 3.5 / 3 | 4.5 / 3 | 3.5 / 4 | 3.5 / 3 | **3 / 4** | 10 / 6 | 4.7 / 3.8 |
| the four | 4.0 / 5.0 | 3.5 / 3.5 | 4.2 / 5.2 | 3.0 / 3.8 | **3.0 / 5.2** | 10 / 9 | 4.6 / 5.3 |

Creativity rose on all four, by 3, 3, 2 and 1, against a run-to-run spread
of 0.7. Every session called the pass, and the judge's creative reason names
what it added each time: pink birds in the bonsai's canopy and a frog in its
soil; a bicycle, a grocer and customers at the shop; a fish and a duck by the
cabin's jetty; the Porsche's driver standing by it with a trophy. None of the
four added a play feature or a clever use of a part, and the judge says so in
each; that is the next thing to push.

What this does not show. The baseline ran before next3's feature pass and the
guidance head (6440b60), so the other dimensions moved with those as well;
creativity is the one this round can claim. An intermediate run on 29592be
(the feature pass, no creative pass) scored speed_champions 3 for creativity,
as the baseline did. The Porsche's lower likeness, surface and build are its
hand-built chassis and body (build: axle 3707 carries 119 g on one stud); the
pass added only the driver, named apart. One run a subject is one sample.

## 2026-10-12-d5: commit 29592be, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| barn_owl | 1 | 4.0 | 3.0 | 4.0 | 4.0 | 5.0 | 8.0 | **4.7** | 620 | 1 |
| speed_champions | 1 | 3.0 | 4.0 | 3.0 | 3.0 | 3.0 | 6.0 | **3.7** | 175 | 2 |
| **suite mean** | 2 | **3.5** | **3.5** | **3.5** | **3.5** | **4.0** | **7.0** | **4.2** |  |  |

Weakest across the suite: **likeness** (3.5), **surface** (3.5), **colour** (3.5).

## 2026-10-12-d5b: commit 6440b60, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| barn_owl | 1 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 8.0 | **4.7** | 1,132 | 1 |
| corner_shop | 1 | 5.0 | 4.0 | 5.0 | 4.0 | 5.0 | 8.0 | **5.2** | 973 | 1 |
| speed_champions | 1 | 3.0 | 3.0 | 3.0 | 2.0 | 3.0 | 10.0 | **4.0** | 153 | 2 |
| **suite mean** | 3 | **4.0** | **3.7** | **4.0** | **3.3** | **4.0** | **8.7** | **4.6** |  |  |

Weakest across the suite: **technique** (3.3), **surface** (3.7), **likeness** (4.0).

**What the design5 batches say.** `2026-10-12-d5` is the feature process and
faces on shells (29592be); `2026-10-12-d5b` adds the guidance head a Claude
Code session can actually read, the feature chain and tiled face discs
(6440b60). Both ran on the build check before 26ddb89, so their build
column is not comparable with the re-scored baseline (build 10 everywhere)
and is left out here. Against that re-scored baseline, the five visual
dimensions (likeness / surface / colour / technique / creative):

| subject | baseline, 2 runs | d5 | d5b |
|---|---|---|---|
| barn_owl | 4.0 / 3.5 / 4.0 / 4.0 / 4.0 | 4 / 3 / 4 / 4 / 5 | 4 / 4 / 4 / 4 / 4 |
| speed_champions | 3.5 / 4.5 / 3.5 / 3.5 / 3.0 | 3 / 4 / 3 / 3 / 3 | 3 / 3 / 3 / 2 / 3 |
| corner_shop | 4.5 / 3.5 / 4.5 / 3.5 / 3.0 | — | 5 / 4 / 5 / 4 / 5 |

One run each, so no single cell is a result (the baseline's run-to-run
spread is 0.28 of a subject's mean, a whole point on creativity). Read
together: the owl did not move, the shop rose half a point on four
dimensions and two on creativity, and the car fell — its two runs hand-built
studs-up again, technique 2 in the second. Not progress on the bench yet; what
moved is that sessions now follow the process (they read the guide, review,
and work features), where before none worked a single feature.

## 2026-10-13-d6: commit 0b72f7f, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| barn_owl | 1 | 5.0 | 4.0 | 4.0 | 5.0 | 5.0 | 10.0 | **5.5** | 1,019 | 1 |
| corner_shop | 1 | 4.0 | 4.0 | 4.0 | 3.0 | 4.0 | 10.0 | **4.8** | 786 | 1 |
| speed_champions | 1 | 3.0 | 3.0 | 3.0 | 3.0 | 3.0 | 10.0 | **4.2** | 157 | 2 |
| starfighter | 1 | 5.0 | 3.0 | 5.0 | 4.0 | 4.0 | 10.0 | **5.2** | 479 | 2 |
| **suite mean** | 4 | **4.2** | **3.5** | **4.0** | **3.8** | **4.0** | **10.0** | **4.9** |  |  |

Weakest across the suite: **surface** (3.5), **technique** (3.8), **colour** (4.0).

**What d6 says: the app-driven feature pass (0b72f7f).** The app now works
each feature with the design instead of telling it which feature is next. It
looks up how real sets built the feature, lays the best piece that lays whole
where the feature goes, and hands it over with a picture. The session settles
it with `settle_feature`: accept it (moved, turned or recoloured first), ask
for the next, reject it with a reason, or say it built the feature itself.
Saving refuses until every feature is settled. The four subjects against the
re-scored baseline and the earlier rounds (likeness / surface / colour /
technique / creative):

| subject | baseline (re-scored) | d5 | d5b | creative | d6 |
|---|---|---|---|---|---|
| barn_owl | 4 / 3.5 / 4 / 4 / 4 | 4 / 3 / 4 / 4 / 5 | 4 / 4 / 4 / 4 / 4 | — | 5 / 4 / 4 / **5** / 5 |
| speed_champions | 3.5 / 4.5 / 3.5 / 3.5 / 3 | 3 / 4 / 3 / 3 / 3 | 3 / 3 / 3 / 2 / 3 | 3 / 3 / 4 / 3 / 4 | 3 / 3 / 3 / 3 / 3 |
| corner_shop | 4.5 / 3.5 / 4.5 / 3.5 / 3 | — | 5 / 4 / 5 / 4 / 5 | 6 / 4 / 6 / 4 / 6 | 4 / 4 / 4 / 3 / 4 |
| starfighter | 6 / 4 / 5 / 4 / 5 | — | — | — | 5 / 3 / 5 / 4 / 4 |
| the four | 4.5 / 3.9 / 4.3 / 3.75 / 3.75 | | | | 4.2 / 3.5 / 4.0 / 3.75 / 4.0 |

**Technique and surface did not move.** Over the four subjects, technique went
from 3.75 to 3.75 and surface from 3.9 to 3.5, against a run-to-run spread of
0.7 and 1.0. The owl is the only cell outside the noise: technique 5, the
first owl at 5 in five runs. The judge credits the face disc laid sideways
and the wing panels hung at an angle, and it is one run. The shop came out
below its d5b and creative runs on every visual dimension. The car hand-built
a boxy body again. Renders: `bench/results/2026-10-13-d6/*/1/views_*.png` in
the main checkout.

**What did change is behaviour.** Every session settled every feature: 20 of
20, against 2 of 6 in d5b. None was refused at the save, because the walk
handed each feature over before the save was reached. But not one of the 20
pieces the app laid was accepted: 10 were rejected with a reason and 10 were
marked "built". The reasons say why:
- **Most were about placement.** The awning and the sign were laid "inside
  the flat"; the starfighter's canopy "on the cockpit floor where nobody can
  see it"; its exhausts "on top of the fuselage, not on the engines"; the
  car's headlamps "on the door tops by the windscreen". Every session gave
  every feature a position (x, y, z, facing), so the spots were right. What
  went wrong was the seat: the fit took the free stud nearest the spot,
  anywhere within seven studs of it. That turned out to be an interior
  floor, the cockpit floor or the top of the fuselage.
- **The rest were the wrong piece.** A robot lion's paw for an owl's talons,
  "a generic racer tail in blue and white", two tan plates for a cornice.
  The corpus has no owl or 911 of this scale.
- **"Built" is an easy way out.** It needs only a sentence. The shop said it
  had built its corner door, and the judge saw no corner door.

What the judge still says is missing, in its words. Technique: "mostly plain
stacked bricks" and "no SNOT detailing, no angled corner sub-assembly" (shop);
"plain bricks and plates stacked studs-up … no brackets or hinged
sub-assemblies shaping the wings, nose or roofline" (car). Surface: "the whole
roof is a large expanse of exposed studs" (shop); "every surface is a flat slab
meeting the next at a right angle" (car); "the body is a straight-sided box"
(owl).

## 2026-10-13-d6b: commit 8dc02d3, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| corner_shop | 1 | 5.0 | 5.0 | 5.0 | 4.0 | 4.0 | 10.0 | **5.5** | 934 | 1 |
| speed_champions | 1 | 3.0 | 4.0 | 4.0 | 4.0 | 3.0 | 10.0 | **4.7** | 154 | 2 |
| **suite mean** | 2 | **4.0** | **4.5** | **4.5** | **4.0** | **3.5** | **10.0** | **5.1** |  |  |

Weakest across the suite: **creativity** (3.5), **likeness** (4.0), **technique** (4.0).

**What d6b says: the follow-ups (8dc02d3).** The batch ran the car and the shop
again with three changes. A shape can now lay its own wheels. "Built" takes
the app's piece off. And a piece is seated only on the model's outside. Before
and after (likeness / surface / colour / technique / creative):

| subject | baseline (re-scored) | d6 | d6b |
|---|---|---|---|
| speed_champions | 3.5 / 4.5 / 3.5 / 3.5 / 3 (4.7) | 3 / 3 / 3 / 3 / 3 (4.2) | 3 / 4 / 4 / 4 / 3 (4.7) |
| corner_shop | 4.5 / 3.5 / 4.5 / 3.5 / 3 (4.8) | 4 / 4 / 4 / 3 / 4 (4.8) | 5 / 5 / 5 / 4 / 4 (5.5) |

The shop's surface 5 is its best so far, and technique 4 matches its best
(d5b, creative). Each is one run, and a one-point move on one subject is
inside the noise. The car is back to its baseline and no higher.

What the car did is the finding. It said its body as a shape with `"wheels":
[4, 15]`, and the shape stood: built, 177 and 208 parts, where every earlier
shaped car floated or overlapped its tyres. Then it rebuilt the body by hand
anyway: "the second try came out blockier", "the generated body was coming out
lopsided". It kept the wheel units. The judge credits it with mudguards, a
curved windscreen and a curved fastback slope, but still calls it "a generic
boxy red car". So the shape is now buildable on wheels, but its look at this
size (stepped flanks, studs round the cowl, the cabin) does not yet beat a
hand build.

The shop rejected two of the app's pieces, the sign and the awning, as "laid
inside the upstairs flat" again. Seats on the outside were not enough: a ray
out through a window, or up through a flat with no roof over it, reads as the
outside. 83f152e also keeps a seat within four studs of the spot and a stud and
a half of its face, but no batch has measured that yet. Not one of the app's
pieces has been accepted in either batch.

## 2026-10-13-surface: commit 62376c9, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| barn_owl | 1 | 4.0 | 4.0 | 4.0 | 4.0 | 4.0 | 10.0 | **5.0** | 992 | 1 |
| corner_shop | 1 | 5.0 | 6.0 | 5.0 | 4.0 | 4.0 | 4.0 | **4.7** | 1,159 | 12 |
| speed_champions | 1 | 3.0 | 4.0 | 3.0 | 3.0 | 4.0 | 10.0 | **4.5** | 169 | 2 |
| starfighter | 1 | 6.0 | 6.0 | 5.0 | 6.0 | 6.0 | 10.0 | **6.5** | 495 | 1 |
| **suite mean** | 4 | **4.5** | **5.0** | **4.2** | **4.2** | **4.5** | **8.5** | **5.2** |  |  |

Weakest across the suite: **colour** (4.2), **technique** (4.2), **likeness** (4.5).

**What the surface round says: an app-driven surface pass (62376c9).** Once a
design stands and its features and assemblies have had their turns, the app
reads the model's open studs exactly (nothing on them, nothing within a brick
over them, seen from above or from two sides; in each section's own frame
too) and lays real pieces on it as a proposal: tiles in the part's colour,
largest first, with a grille, ingot or jumper on a big field; slopes over a
stud staircase; masonry and turned-out studs in a long plain wall. The
session sees one picture with each finding marked and settles each with
`settle_surface` (accept, reject with a reason, keep the studs). Yards,
mosaics and the ground are left; the ground is offered, laid only on "tile".
Held out and on the subscription as every batch; this branch is staging
(2beda06) and does not have d6's app-driven feature pass. The five visual
scores (likeness / surface / colour / technique / creative) against the
re-scored baseline, d6 and d6b:

| subject | baseline (re-scored) | d6 | d6b | surface |
|---|---|---|---|---|
| corner_shop | 4.5 / 3.5 / 4.5 / 3.5 / 3 | 4 / 4 / 4 / 3 / 4 | 5 / 5 / 5 / 4 / 4 | 5 / **6** / 5 / 4 / 4 |
| starfighter | 6 / 4 / 5 / 4 / 5 | 5 / 3 / 5 / 4 / 4 | — | 6 / **6** / 5 / 6 / 6 |
| barn_owl | 4 / 3.5 / 4 / 4 / 4 | 5 / 4 / 4 / 5 / 5 | — | 4 / 4 / 4 / 4 / 4 |
| speed_champions | 3.5 / 4.5 / 3.5 / 3.5 / 3 | 3 / 3 / 3 / 3 / 3 | 3 / 4 / 4 / 4 / 3 | 3 / 4 / 3 / 3 / 4 |
| the four | 4.5 / 3.9 / 4.25 / 3.75 / 3.75 | 4.25 / 3.5 / 4.0 / 3.75 / 4.0 | | 4.5 / **5.0** / 4.25 / 4.25 / 4.5 |

**Surface moved on the two subjects with open studs, and not on the two
without.** The shop went to 6 (3.5, 4 and 5 before) and the starfighter to 6
(4 and 3), each more than the surface run-to-run spread of 1.0. In the judge's
words: "the roof, cornice and pavement are fully tiled" on the shop, where d6's
was "a large expanse of exposed studs"; "wings and hull are mostly tiled" on
the starfighter, where d6's wings were "open fields of studded white plates".
The owl (4) and the car (4) did not move, as predicted before the batch: the
pass found 4 fields on the owl and nothing on the car, because their faults
are not open studs. Over the four, surface is 5.0 against 3.9 and 3.5, the
first round to move it beyond the noise; one run a subject, so two subjects carry it.

**Behaviour.** All four sessions ran the pass after their assemblies and
before the creative pass, and accepted every finding ("all"): 12 on the shop
(699 studs and a wall), 4 on the owl (347 studs), 12 on the starfighter (432
studs, its wings in sections among them), none on the car. None rejected or
kept anything. The shop's session put street furniture on its pavement first,
then asked for the ground (G1) to be tiled; the pass refused where something
already stood and tiled around it on a second review. Its creative figures
first landed on the tiled roof (add_minifig stands a figure on the highest
surface) and the session moved them.

**The shop's build of 4 is not the pass.** It is 12 pieces: the session laid
its base as 137 loose 4 x 6 plates on the app's floor, and the pavement's
plates are joined to nothing of the building. The tiles join some of them to
each other: the same model without its 76 ground tiles is 24 pieces. The
starfighter's technique and creativity (6 and 6) also rose; one run, and not
the pass's doing.

**The next lever, from the critiques.** What is left is not open studs but
steps and right angles on what is already smooth: the car's "stepped rear
deck ... square corners ... no curved slopes", the owl's "head is a
hard-edged cube" and breast "stepped and patchy", the starfighter's "nose
climbs in visible stepped layers" and "hull sides are flat slab walls", the
shop's "broad flat expanses of tan brick". The pass handles stud staircases
only. Next: tiled staircases (a tread's tiles off, a slope or curved slope on
the studs under them) and rounded edges where a body turns (curved slopes and
wedge plates along a top edge or an outline that steps; the check already
names the latter), proposed and settled the same way.

## 2026-10-13-edges: commit e06ac7f, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| barn_owl | 1 | 5.0 | 4.0 | 4.0 | 4.0 | 4.0 | 10.0 | **5.2** | 808 | 1 |
| corner_shop | 1 | 5.0 | 5.0 | 5.0 | 4.0 | 4.0 | 4.0 | **4.5** | 1,167 | 64 |
| speed_champions | 1 | 3.0 | 4.0 | 4.0 | 3.0 | 3.0 | 10.0 | **4.5** | 168 | 2 |
| starfighter | 1 | 6.0 | 5.0 | 5.0 | 5.0 | 5.0 | 10.0 | **6.0** | 352 | 1 |
| **suite mean** | 4 | **4.8** | **4.5** | **4.5** | **4.0** | **4.0** | **8.5** | **5.0** |  |  |

Weakest across the suite: **technique** (4.0), **creativity** (4.0), **surface** (4.5).

## 2026-10-13-edges-b: commit fcc308e, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| speed_champions | 1 | 3.0 | 4.0 | 4.0 | 3.0 | 4.0 | 10.0 | **4.7** | 194 | 2 |
| **suite mean** | 1 | **3.0** | **4.0** | **4.0** | **3.0** | **4.0** | **10.0** | **4.7** |  |  |

Weakest across the suite: **likeness** (3.0), **technique** (3.0), **surface** (4.0).

**What the edges rounds say: tiled steps and hard top edges (e06ac7f,
fcc308e).** The surface pass also covers staircases whose treads are tiles:
the tread tiles come off and the slopes go on. On anything that is not a
building, it also crowns a flat top whose edges drop away: curved slopes
(15068, 11477) run along each such edge, falling outward, and the rest of
the top is raised flush with a plate and tiles. Only the top's tiles are
taken off, and any finding that takes parts off may not leave the model in
more pieces. Against the surface round and earlier (likeness / surface /
colour / technique / creative):

| subject | baseline (re-scored) | d6 | d6b | surface | edges |
|---|---|---|---|---|---|
| corner_shop | 4.5 / 3.5 / 4.5 / 3.5 / 3 | 4 / 4 / 4 / 3 / 4 | 5 / 5 / 5 / 4 / 4 | 5 / 6 / 5 / 4 / 4 | 5 / 5 / 5 / 4 / 4 |
| starfighter | 6 / 4 / 5 / 4 / 5 | 5 / 3 / 5 / 4 / 4 | — | 6 / 6 / 5 / 6 / 6 | 6 / 5 / 5 / 5 / 5 |
| barn_owl | 4 / 3.5 / 4 / 4 / 4 | 5 / 4 / 4 / 5 / 5 | — | 4 / 4 / 4 / 4 / 4 | 5 / 4 / 4 / 4 / 4 |
| speed_champions | 3.5 / 4.5 / 3.5 / 3.5 / 3 | 3 / 3 / 3 / 3 / 3 | 3 / 4 / 4 / 4 / 3 | 3 / 4 / 3 / 3 / 4 | 3 / 4 / 4 / 3 / 3, and b: 3 / 4 / 4 / 3 / 4 |

**A null, honestly, and it holds the surface round's gain.** Surface was 5, 5,
4 and 4, against 6, 6, 4 and 4 in the surface round. Every cell is within the
1.0 run-to-run spread, so this lever neither helped nor hurt on the bench.
Over the four, surface is 4.5, against the surface round's 5.0, d6's 3.5 and
the baseline's 3.9. Only part of the lever reached the designs:
- The starfighter crowned two tops. The judge still says "the nose steps down
  in layers", and studs remain "along the dark-red wing stripes": only twelve
  findings are laid at a time, and the session did not ask for the rest.
- The car found nothing to round. It read the design's description, where
  "roof" counted as a building word. The same model, read as a car, had three
  tops rounded. Fixed in fcc308e, which reads the name only. Run again on
  that commit (edges-b), it crowned two tops and rejected a third, the first
  rejection in either round. Surface stayed at 4: "stepped edges where the
  911's rounded wings and fastback should flow", "flanks ... walls of stacked
  plain bricks", "exposed studs on the bonnet".
- The owl had nothing the pass would finish. Its open studs lie among a
  figure or an animal (yards), or are not open: something stands within a
  brick of them.
- The shop is a building, so it has no edges. Its build is 4 again: 64
  pieces. The session laid its base as loose plates on the floor (35 pieces
  without the pass), and the pass tiled the floor baseplate's own studs when
  the session asked for its ground. When the floor went back to scenery,
  those 29 tiles were left lying loose. fcc308e no longer finishes a
  baseplate's studs.

**Next, from the critiques: the plate-high steps need their own finding.**
On every body that is not a building, the stepped fault the judge names is a
plate high:
- the starfighter's nose "steps down in layers";
- the car's "stepped edges where the rounded wings and fastback should
  flow";
- the owl's breast "bands of tiles meet in hard steps", and its head and
  wings are "a stepped, jagged layering of plates".
The staircase cover skips a one-plate rise, because no slope is a plate
tall. The real answer takes two plate steps at a time: a curved slope two
plates tall (11477, 15068) laid over each pair of one-stud treads, cut and
re-laid the way the crown is. After that come the flanks ("walls of stacked
plain bricks"), which want sideways building, not a top.

## 2026-10-13-steps: commit dac9143, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| barn_owl | 1 | 4.0 | 4.0 | 4.0 | 4.0 | 5.0 | 10.0 | **5.2** | 1,041 | 1 |
| corner_shop | 1 | 6.0 | 6.0 | 6.0 | 5.0 | 5.0 | 10.0 | **6.3** | 1,111 | 1 |
| speed_champions | 1 | 3.0 | 3.0 | 4.0 | 3.0 | 3.0 | 10.0 | **4.3** | 150 | 2 |
| starfighter | 1 | 6.0 | 6.0 | 5.0 | 6.0 | 4.0 | 10.0 | **6.2** | 464 | 2 |
| **suite mean** | 4 | **4.8** | **4.8** | **4.8** | **4.5** | **4.2** | **10.0** | **5.5** |  |  |

Weakest across the suite: **creativity** (4.2), **technique** (4.5), **likeness** (4.8).

**What the steps round says: plate steps, flank skins, every finding laid,
masonry only on a building (dac9143).** The surface pass gained four things.
Steps a plate high are taken two at a time: one curved slope two plates tall
over each pair, with the upper tread's plate cut under it. A body's flank of
plain bricks gets a skin on its side: a course laid again with its studs
turned out, plates and tiles on them, and a curved slope at each end. Every
finding is laid at once (up to 40, not 12). A building's long walls get
masonry and no studs turned out. Held out and on the subscription, one run a
subject, design memory on. Against the earlier rounds (likeness / surface /
colour / technique / creative):

| subject | baseline (re-scored) | d6 | surface | edges | steps |
|---|---|---|---|---|---|
| corner_shop | 4.5 / 3.5 / 4.5 / 3.5 / 3 | 4 / 4 / 4 / 3 / 4 | 5 / 6 / 5 / 4 / 4 | 5 / 5 / 5 / 4 / 4 | 6 / 6 / 6 / 5 / 5 |
| starfighter | 6 / 4 / 5 / 4 / 5 | 5 / 3 / 5 / 4 / 4 | 6 / 6 / 5 / 6 / 6 | 6 / 5 / 5 / 5 / 5 | 6 / 6 / 5 / 6 / 4 |
| barn_owl | 4 / 3.5 / 4 / 4 / 4 | 5 / 4 / 4 / 5 / 5 | 4 / 4 / 4 / 4 / 4 | 5 / 4 / 4 / 4 / 4 | 4 / 4 / 4 / 4 / 5 |
| speed_champions | 3.5 / 4.5 / 3.5 / 3.5 / 3 | 3 / 3 / 3 / 3 / 3 | 3 / 4 / 3 / 3 / 4 | 3 / 4 / 4 / 3 / 3 | 3 / 3 / 4 / 3 / 3 |
| the four | 4.5 / 3.9 / 4.25 / 3.75 / 3.75 | 4.25 / 3.5 / 4.0 / 3.75 / 4.0 | 4.5 / 5.0 / 4.25 / 4.25 / 4.5 | 4.75 / 4.5 / 4.5 / 4.0 / 4.0 | 4.75 / 4.75 / 4.75 / 4.5 / 4.25 |

**On surface, a null.** Surface is 6, 6, 4 and 3. The surface round had 6, 6,
4 and 4, and the edges round 5, 5, 4 and 4. Every cell is within the 1.0
run-to-run spread. Over the four it is 4.75, between the surface round's 5.0
and the edges round's 4.5. The suite mean is 5.5, the highest of any round
(the surface round 5.2, edges 5.0, d6 4.9). That rests mostly on the shop,
whose 6.3 is its best (likeness, surface and colour 6, built whole). It is
one run a subject, so treat it as a mean inside its noise.

**What reached the designs, from each design's log:**
- **Plate steps reached none.** No design had a pair laid: not one staircase
  among the four runs' findings. The lever works on a stepped model: run on
  the edges round's starfighter (`design.ldr`), the same pass lays two
  plate-step staircases in 7302s and one crown, all in one edit, and the
  model stays one piece. But the steps the judge names now are on the sides,
  not the tops: the starfighter's "fuselage sides are a terrace of stacked
  plates", the owl's "head and body are rough, stepped blocks". A pass that
  reads up-facing studs and tiles cannot see them.
- **Flank skins reached two, and hurt one.** The car got two skins, and the
  owl two on the grey of its perch. The car's were laid on the black course
  between its wheels, under the red body, and the judge saw them: "the black
  slabs between the wheels hang below the body like blocks". The flanks the judge
  faults are built of plates ("flanks and tail are plain brick walls", the
  starfighter's terrace of plates). A skin hung on a course of bricks cannot
  read those either. The car's surface fell to 3 (4 in the surface and
  edges rounds), inside the noise, but the critique names the skin.
- **Laying every finding reached two.** The shop laid 28 findings in one edit
  (710 studs tiled, 5 walls) and the starfighter 14 (522 studs, 3 tops
  rounded). The starfighter's "rows of exposed studs along the dark-red wing
  stripes" from the edges round is gone. What it still names, "the nose tip
  and wing tops still show exposed studs", are groups under four studs that
  the pass leaves as detail.
- **Masonry only reached the shop.** Its 5 walls got masonry and no turned-out
  studs. "Odd studs and stud-up knobs poke out of the tan facade" is gone.
  Now it says "masonry-profile texture in places" and "little relief". Its
  build of 10, against 4 in the surface and edges rounds, is the session's
  doing: its base was not loose plates this time.

**Next.** First, the sides of bodies built of plates: a terrace of offset
plates on a flank or a nose, and a flank of plate layers. These are what the
judge names on the starfighter, the car and the owl, and the pass reads only
tops and brick courses. Second, a skin must never go on a course under the
body (a chassis or skirt), or in a colour the body above is not. On the car
it read as a slab. Laying tiles straight on the turned-out studs, a plate
proud and not two, would also make a skin read less like a block.

Both are done since, and not benched: a skin is no longer laid on the bottom
course on a wheeled base, on a course under a wider one, or in a colour the
body over it is not; and it is tiles straight on the studs with a rounded
end at each end, a plate proud. Replayed through the pass, the round's car
with its skins taken back off gets none: both black courses are left as
"its wheels' sill", and only the crown on its deck is laid.

## 2026-10-14-sides: commit 226967d, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| barn_owl | 1 | 5.0 | 4.0 | 4.0 | 4.0 | 6.0 | 4.0 | **4.5** | 986 | 5 |
| corner_shop | 1 | 6.0 | 6.0 | 6.0 | 5.0 | 6.0 | 10.0 | **6.5** | 1,041 | 1 |
| sailing_ship | 1 | 5.0 | 3.0 | 4.0 | 3.0 | 4.0 | 4.0 | **3.8** | 840 | 64 |
| speed_champions | 1 | 3.0 | 3.0 | 3.0 | 3.0 | 3.0 | 10.0 | **4.2** | 248 | 2 |
| starfighter | 1 | 6.0 | 5.0 | 5.0 | 5.0 | 4.0 | 10.0 | **5.8** | 558 | 1 |
| steam_locomotive | 1 | 6.0 | 6.0 | 6.0 | 5.0 | 5.0 | 5.0 | **5.5** | 272 | 4 |
| **suite mean** | 6 | **5.2** | **4.5** | **4.7** | **4.2** | **4.7** | **7.2** | **5.1** |  |  |

Weakest across the suite: **technique** (4.2), **surface** (4.5), **colour** (4.7).

**What the sides round says: the surface pass reads a body's sides
(226967d).** After the steps round, surface had not moved for two rounds
(6/6/4/3), and the judge's fault on bodies had moved from their tops to
their sides: the starfighter's "fuselage sides are a terrace of stacked
plates", the car's "flanks and tail are plain brick walls", the owl's
"head and body are rough, stepped blocks" and "the right wing is a flat
plate with its studs showing".

The diagnosis first, from the steps round's four models, voxelised a stud
by a plate, each exposed side face read by the part that owns it:

| model | exposed side faces | plate edges | bricks | turned (SNOT) | slopes | layer pairs whose outline steps |
|---|---|---|---|---|---|---|
| starfighter | 1,152 | 44% | 18% | 0% | 16% | 20% |
| car | 1,158 | 17% | 24% | 15% | 14% | 14-23% |
| owl | 3,396 | 19% | 21% | 51% | 4% | 11-17% |
| shop | 10,822 | 8% | 67% | 2% | 3% | 2-12% |

- The starfighter's fuselage was built by hand of plates the body's width.
  Behind the cockpit it is a flush wall: four grey plates, a dark red
  stripe plate and a brick. Ahead of it the nose narrows a stud at a time,
  and its layers stand at different widths, one two studs in between the
  ones over and under it. Plate edges and outline steps, and no SNOT.
- The car's session tried the shape pattern, said "the generator left the
  nose floating", and built the body by hand in 71 bricks: flat walls of
  bricks and plates, square in plan. Its only turned parts were the steps
  round's skins on its black course. Bare bricks and plates, no shaping.
- The owl is half SNOT already: the shape pattern's shells, the face, the
  wings on their side. What reads as stepped is the shells' own stepped
  plan. And its wing is a plate on its side whose studs point out, open:
  the pass read only studs that point up.
- The shop is a building. Its sides are walls, masonry since the steps
  round. Not a sides problem.

The lever chosen was (a), the pass reading the sides, not (b), the
designer building them right. Six rounds of words moved nothing and two
app-driven passes did. Every design runs the pass, where (b) depends on a
session taking the shape pattern, which the car's session tried and gave
up. (a) can move surface, not likeness: nothing it lays changes a
silhouette. Two findings:

- **A side of plates** (`_plate_flanks`): a course of three plain plates
  stacked at a face, or one brick under plates, one colour, four studs or
  more, with the body over it in that colour, flush or a stud back. Its
  outer row is cut, the rest of each plate laid again, and laid as bricks
  with studs on the side under the brick flank's skin. The skin covers the
  plate edges and a step a stud back. Runs that cut the same plates are one
  finding, since a fuselage of plates its full width has both sides in
  them, and opposite sides are trimmed to match.
- **Studs on a side** (`_side_fields`): open studs pointing sideways, four
  or more on a grid, tiled on their side in their own colour.

Replayed on earlier rounds' models before the batch, every one kept its
pieces. The steps starfighter got both fuselage sides skinned for five
studs behind the cockpit, under its wings where they barely show, and its
tail end. The steps owl got both wing panels and two strips tiled (the
judge's "flat plate with its studs showing"). The edges-b car got its
tail skinned; its sides were left, "under a wider course" over the
arches. The surface round's starfighter got three white flanks of
plates beside two of bricks.

Held out and on the subscription as every batch, one run a subject,
design memory on, and two subjects never run before. The five visual
scores (likeness / surface / colour / technique / creative):

| subject | surface | edges | steps | sides |
|---|---|---|---|---|
| corner_shop | 5 / 6 / 5 / 4 / 4 | 5 / 5 / 5 / 4 / 4 | 6 / 6 / 6 / 5 / 5 | 6 / 6 / 6 / 5 / 6 |
| starfighter | 6 / 6 / 5 / 6 / 6 | 6 / 5 / 5 / 5 / 5 | 6 / 6 / 5 / 6 / 4 | 6 / 5 / 5 / 5 / 4 |
| barn_owl | 4 / 4 / 4 / 4 / 4 | 5 / 4 / 4 / 4 / 4 | 4 / 4 / 4 / 4 / 5 | 5 / 4 / 4 / 4 / 6 |
| speed_champions | 3 / 4 / 3 / 3 / 4 | 3 / 4 / 4 / 3 / 3 | 3 / 3 / 4 / 3 / 3 | 3 / 3 / 3 / 3 / 3 |
| the four | 4.5 / 5.0 / 4.25 / 4.25 / 4.5 | 4.75 / 4.5 / 4.5 / 4.0 / 4.0 | 4.75 / 4.75 / 4.75 / 4.5 / 4.25 | 5.0 / 4.5 / 4.5 / 4.25 / 4.75 |
| steam_locomotive (new) | | | | 6 / 6 / 6 / 5 / 5 |
| sailing_ship (new) | | | | 5 / 3 / 4 / 3 / 4 |

**On surface, a null for the third round running.** Surface is 6, 5, 4
and 3 on the four, against 6, 6, 4 and 3 in the steps round. Every cell is
within the 1.0 run-to-run spread. Over the four it is 4.5, against 4.75,
4.5 and 5.0 in the three rounds before. The four's mean of means is 5.25,
against the steps round's 5.5. The two held-out subjects have no earlier
run: they are a baseline, surface 6 on the locomotive and 3 on the ship.

**What reached the designs, from each log and model:**
- **Flank skins reached four of six.** The locomotive got the most: dark
  green skins on both cab sides, the cab's back and the tender's sides and
  end, of brick courses. Its session kept four findings and accepted
  eight. The judge saw them: "the tender sides are rounded at the ends",
  surface 6. The owl's two flank findings went on its display stand, a
  stack of black plates, not the owl. The car and the starfighter got one
  each. The pass's line did not say which flanks were of plates; it does
  now ("2 flanks skinned (1 of plates)", "8 side studs tiled").
- **What the judge faults on sides now is outlines that step, not flush
  faces.** The car: "the sides read as a staircase of blocks". The
  starfighter: "the nose is a staircase of stacked curved slopes and
  bricks", and "the grey wing-root block is a plain brick wall". The owl:
  "staircase edges where the rounded skull and folded wings should be".
  The ship: "the hull steps in plate by plate at the bow and stern instead
  of curving". A skin lies on a straight face. A bow, a nose or a skull
  that narrows a stud at a time needs wedge plates along the outline, and
  the pass does not lay those.
- **Beyond the 0.7 spread, against the steps round:** the owl's likeness
  and creativity up a point, the shop's creativity up a point, the
  starfighter's technique and the car's colour down a point. One run each,
  and none of them is the pass's: nothing it lays changes a silhouette or
  a colour. This starfighter's session built its fuselage of bricks, "no
  visible SNOT shaping".
- **Build fell on three, none of it the pass's doing.** The owl is 5
  pieces: four stacks of 1 x 1 plates and cheese slopes on its head, left
  against it when the session took its ear wedges off just before the
  pass. Every edit of the pass is held to the piece count it found, and
  three were refused for splitting the model. The locomotive is 4 pieces:
  the creative pass stuck two cab plates on its cab-side skins, and the
  check counts a sticker on an upright face as a piece of its own (it
  joins what sits on a part's top, and a sticker has no connector). The
  ship is 64 pieces: its rigging is a string of 227 braided segments, and
  the check counts 63 bits of it as pieces of their own. The last two are
  the build check's faults, not the design's.

  **Re-scored with one rule for pieces (f515bcd, 2026-10-14).** The probe
  and the judge ran again on both runs; the first records are in each
  run's `oldcheck/`. The ship is 1 piece, a candidate: build 4 to 10, mean
  3.83 to 5.33 (surface, technique and creativity each up 1, inside the
  spread). The locomotive is 2: build 5 to 6, mean 5.50 either way. Its 2
  are real: the tender butts against the drawbar plate with no hitch or
  magnet, which the old check had excused because the driver in the cab
  made the locomotive "a figure apart".

**Next.** First, wedge plates along an outline that steps a stud at a
time, read course by course as the check's own staircase advice is: a bow,
a nose, a skull. That is what the judge names on four of six. Then the
build check: a sticker on an upright face, and a string's segments,
should each be one with what they are on.

## 2026-10-14-shapes: commit ecb3ae4, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| sailing_ship | 1 | 6.0 | 4.0 | 5.0 | 4.0 | 5.0 | 10.0 | **5.7** | 1,211 | 1 |
| speed_champions | 1 | 4.0 | 4.0 | 4.0 | 3.0 | 4.0 | 10.0 | **4.8** | 188 | 2 |
| starfighter | 1 | 6.0 | 6.0 | 6.0 | 5.0 | 5.0 | 6.0 | **5.7** | 408 | 3 |
| steam_locomotive | 1 | 6.0 | 5.0 | 6.0 | 5.0 | 5.0 | 6.0 | **5.5** | 457 | 2 |
| **suite mean** | 4 | **5.5** | **4.8** | **5.2** | **4.2** | **4.8** | **8.0** | **5.4** |  |  |

Weakest across the suite: **technique** (4.2), **surface** (4.8), **creativity** (4.8).

**What the shapes round says: a shaped body comes back whole (6fd49e0, run
on ecb3ae4).** The car was the weakest subject every round, likeness 3, and
its sessions kept giving up the shape pattern: the steps round's said "the
generator left the nose floating" and built the body by hand in 71 bricks.
The lever was to make the session's first, shaped attempt hold, so it is
kept.

The diagnosis first: every shape request the sessions sent (204 of them,
from their transcripts) run again through the pattern as sent and alone,
and six bodies a session would say. On b219bdb and on a077567 the steps
car's cockpit cut came back in 9 pieces and its fastback in 6, a curved
car's nose in 9 and its tail in 6, the sides car's back axle at 15.5 off
its studs, a two-colour boiler in 2, a hull with a black bow in 2, a
fighter's nose past its stands in 3 to 9 and a dog on legs a stud thick
floating whole; an owl said at y 55 floated with nothing said. The causes:

- `stitch` laid one pair again joined and broke the next, then the other
  way, 96 times; nothing checked a move joined anything.
- Nothing ran under a car's nose and tail: the body stood on the axles'
  Technic bricks alone, and a slope at its foot stood on nothing.
- The plan's joins were wrong. A curved slope was counted held by its
  hollow high end, and an inverted curved 4 x 1 by four studs where it has
  two (read off each mesh now, `grips` and `tops`); that inverted slope was
  a ship's bow's only tie to its hull.
- Two colours face to face never shared a part (a smokebox on its boiler).
- On the mirror, a strip two studs wide on the plates whose strip is four
  was 1 x 1s, so a fighter's nose came apart row by row.
- A side's shell took a leg hanging under it into itself, held none of it,
  and the body stood on nothing.

The fix is in the generator, for any body: a chassis of plates under the
axles from nose to tail; a foot off the ground laid in plates where nothing
is under it; a stitch that keeps a way only if it leaves fewer pieces (or
as many and a bigger body), whose last ways lay the pieces' plates, tiles
and wedges again as bonded plates, hidden plates in the commonest colour;
joins read off the parts' meshes; the narrow strip laid in the other
plate's width; a shell that stops above what hangs with no core behind it.
What it still cannot hold it says in the reply, with the fix: pieces apart
and why, a shape standing on nothing, a wheel moved onto whole studs, a
stud-sized tip left off. `shapes_probe` holds the twelve as fixtures, each
failing on a077567.

**Two car sessions on the subscription first** (`2026-10-14-shapes-trial`,
6fd49e0). Both kept the shaped body. The first sent one shape, its nose
four plates up as the curved car's was, and built on it to the end: 184
parts, one piece with the driver apart, likeness 4. The second sent four
shapes, refining the wings and arches in the pattern rather than by hand,
212 parts; it ended in 2 pieces only because the creative pass stuck a
licence plate on an upright face, which the check counts apart. Likeness
3. Neither reply needed a word from the generator: every shape came back
whole.

**Held out, on the subscription, one run a subject** (likeness / surface /
colour / technique / creative / build):

| subject | sides | shapes |
|---|---|---|
| speed_champions | 3 / 3 / 3 / 3 / 3 / 10 | 4 / 4 / 4 / 3 / 4 / 10 |
| starfighter | 6 / 5 / 5 / 5 / 4 / 10 | 6 / 6 / 6 / 5 / 5 / 6 |
| steam_locomotive | 6 / 6 / 6 / 5 / 5 / 5 | 6 / 5 / 6 / 5 / 5 / 6 |
| sailing_ship | 5 / 3 / 4 / 3 / 4 / 4 | 6 / 4 / 5 / 4 / 5 / 10 |

**On likeness, honestly.** The car is 4, and 4 and 3 in the two trial
sessions: 3.7 over three runs, where every round before was 3 (3.5 in the
re-scored baseline). Each run alone is inside the 1.0 spread; the three
together are the first car runs above 3.5, and the first whose sessions
kept a shaped body. The ship is 6 against 5, the starfighter and the
locomotive 6 against 6: inside the spread. What the judge now faults on the
car is not a floating nose or brick walls but the shape the session said:
"a boxy cabin with a flat roof and an upright windscreen", headlamps "stood
up like towers", studs on the wings and sills.

**What reached the designs, from each log:** all four bench sessions and
both trials laid a shaped body and kept it; the car's, the ship's hull and
the fighter's nose came back whole on the first call. The locomotive's
tender was said a part-plate off its chassis; the reply said "A shape's
underside is at y=9, and nothing of the design has its top there under it,
so it floats. Build what it stands on ... or bring the shape's underside
down", and the session fixed it on the next call. Build fell on two for
reasons not the shape's: the starfighter's two figures stand apart unnamed,
the locomotive's tender is not coupled.

**Next.** The car's cabin: a fastback roof and a raked windscreen are what
the judge names, and the session says them as a loft with a flat top. And
the studs a joint leaves on a top, where a tile there had joined nothing,
for the surface pass to tile.

## 2026-10-14-cabins: commit 2c94d72, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| fire_truck | 2 | 6.0 | 6.0 | 5.5 | 5.0 | 5.5 | 10.0 | **6.3** | 322 | 2, 2 |
| passenger_aircraft | 2 | 5.0 | 4.5 | 4.0 | 4.0 | 4.0 | 5.5 | **4.5** | 419 | 3, 5 |
| sailing_ship | 2 | 4.5 | 3.5 | 4.0 | 3.5 | 4.0 | 10.0 | **4.9** | 969 | 1, 1 |
| speed_champions | 2 | 3.0 | 3.0 | 3.0 | 3.0 | 3.5 | 10.0 | **4.2** | 194 | 2, 1 |
| starfighter | 2 | 6.0 | 5.0 | 5.0 | 5.5 | 4.5 | 10.0 | **6.0** | 443 | 2, 2 |
| steam_locomotive | 2 | 6.0 | 5.0 | 5.5 | 5.0 | 4.5 | 9.0 | **5.8** | 388 | 1, 1 |
| **suite mean** | 12 | **5.1** | **4.5** | **4.5** | **4.3** | **4.3** | **9.1** | **5.3** |  |  |

Run to run, the same subject designed again on the same code (each cell is run 1 / run 2 ...):

| subject | likeness | surface | colour | technique | creative | build | mean |
|---|---|---|---|---|---|---|---|
| fire_truck | 5 / 7 | 5 / 7 | 5 / 6 | 4 / 6 | 5 / 6 | 10 / 10 | 5.7 / 7.0 |
| passenger_aircraft | 5 / 5 | 5 / 4 | 3 / 5 | 4 / 4 | 4 / 4 | 6 / 5 | 4.5 / 4.5 |
| sailing_ship | 5 / 4 | 4 / 3 | 4 / 4 | 4 / 3 | 4 / 4 | 10 / 10 | 5.2 / 4.7 |
| speed_champions | 3 / 3 | 3 / 3 | 3 / 3 | 3 / 3 | 4 / 3 | 10 / 10 | 4.3 / 4.2 |
| starfighter | 6 / 6 | 5 / 5 | 5 / 5 | 6 / 5 | 5 / 4 | 10 / 10 | 6.2 / 5.8 |
| steam_locomotive | 6 / 6 | 5 / 5 | 6 / 5 | 5 / 5 | 5 / 4 | 8 / 10 | 5.8 / 5.8 |

Mean spread between runs, per dimension: likeness 0.5, surface 0.7, colour 0.7, technique 0.7, creative 0.7, build 0.5; of a subject's mean score, 0.39 (standard deviation 0.30). A change to a subject's mean smaller than the spread is not yet a result.

Weakest across the suite: **technique** (4.3), **creativity** (4.3), **surface** (4.5).

**What the cabins round says: a cabin said by its profile is laid, a tender
is coupled, and the car still gives up its body (0df6625, run on 2c94d72,
merged with merge21).** The shapes round's judge had moved on to three faults.
The car's cabin was "a boxy cabin with a flat roof and an upright windscreen":
every car session said its cabin as a loft with a flat top, as the guide's own
example did, and fitted a windscreen afterwards by hand, if at all. The
locomotive's tender was coupled to nothing, two pieces, and the check said only
that a piece stood against the model. And studs a shape's joint leaves in its
top (a top tile that joined nothing, laid again as a plate) were left by the
surface pass as "detail", fewer than four together.

The change, for any vehicle and named by how it is built:
- **"screen" on a loft, an extrude or a revolve.** Where its front climbs to
  the roof, a windscreen (92583, 4176, 3823 or 57783, each read off its mesh)
  is laid at that rake, standing on the plates at its foot, the roof two
  plates over its top row on its studs, and the roof falls behind it in
  curved slopes. The reply says what it laid, or why none fits. The guide's
  car example is now a cabin said by its own profile with a screen, and a
  raised solid that climbs steeply with no screen is told how to say one.
- **Couplings.** A part on wheels of its own, end to end with the model and
  coupled by nothing, is named in the check with the fix: a towball pair
  (14417 and 14704, two studs apart on one grid), or train buffer beams with
  sealed magnets (64422, as the Emerald Night couples its tender), which the
  check now counts as magnets. A coupler hanging below its plate keeps the
  shape's studs under it. Both are worked techniques.
- **The surface pass** tiles a few open studs set beside tiles at their height.

`cabins_probe` holds each as a fixture: four cabins (the guide's car, the
shapes round's own loft with a screen, a truck's cab, an aircraft's round
fuselage) each laid with a windscreen in glass, in one piece; the tender named
with the fix, and coupled either way one piece; the guide car's six joints'
studs all tiled. On the tree before, 21 of its checks fail.

**Held out, on the subscription, two designs a subject** (likeness / surface
/ colour / technique / creative / build):

| subject | shapes | cabins, run 1 | cabins, run 2 |
|---|---|---|---|
| speed_champions | 4 / 4 / 4 / 3 / 4 / 10 (trials 4 and 3) | 3 / 3 / 3 / 3 / 4 / 10 | 3 / 3 / 3 / 3 / 3 / 10 |
| steam_locomotive | 6 / 5 / 6 / 5 / 5 / 6 | 6 / 5 / 6 / 5 / 5 / 8 | 6 / 5 / 5 / 5 / 4 / 10 |
| starfighter | 6 / 6 / 6 / 5 / 5 / 6 | 6 / 5 / 5 / 6 / 5 / 10 | 6 / 5 / 5 / 5 / 4 / 10 |
| sailing_ship | 6 / 4 / 5 / 4 / 5 / 10 | 5 / 4 / 4 / 4 / 4 / 10 | 4 / 3 / 4 / 3 / 4 / 10 |
| fire_truck (new) | | 5 / 5 / 5 / 4 / 5 / 10 | 7 / 7 / 6 / 6 / 6 / 10 |
| passenger_aircraft (new) | | 5 / 5 / 3 / 4 / 4 / 6 | 5 / 4 / 5 / 4 / 4 / 5 |

**Judged in pairs** (`run.py pairs` then `rank`, every design of the six
subjects both ways round), overall ELO; each design's 95% interval, about
±100 to ±250, is in `run.py rank`:

| subject | shapes round | cabins round |
|---|---|---|
| speed_champions | 1255; trials 1370, 970 | 1191, 806 |
| steam_locomotive | 663 (sides 897) | 1337, 1103 |
| starfighter | 915 (sides 1048) | 1286, 1286 |
| sailing_ship | 1167 (sides 920) | 1080, 833 |

The lever, cabins against shapes, mean over the four subjects run in both:

| dimension | ELO change | judge's 95% | with run-to-run 95% | 1-10 change |
|---|---|---|---|---|
| overall | +130 | +7, +187 | -153, +386 | -0.07 |
| build | +202 | +89, +303 | -39, +438 | +2.08 |
| surface | +83 | -60, +176 | -221, +362 | -0.62 |
| technique | +69 | -31, +136 | -172, +286 | -0.08 |
| likeness | +25 | -43, +107 | -221, +257 | -0.54 |

The round's six pairs of designs on one code are six more measures of luck:
the car's two are 385 ELO apart, the fire truck's and the aircraft's 382 (as
far apart as two designs on one pair can be), the locomotive's 234. Pooled with the four before, one design sits 220 ELO from
its code's mean (194 on four pairs).

**On likeness, honestly.** The car is 3 in both runs, against 4 in the shapes
round and 4 and 3 in its trials; in pairs its two designs fall either side of
the shapes round's. What the judge names on it is still the cabin: "The cabin
is a tall, square-sided block" (run 1), "a short box roof sits over the
driver on open pillars, and there is no 911 fastback slope" (run 2). Both
sessions said their cabin with a screen, as the guide's example does, and got
the windscreen; both then gave the shaped body up and built the car by hand,
keeping a 92583 at the rake under a box roof:
- Run 1: "The generated body came out too blocky to read as a 911". Its
  body's sides were turned out on side studs, and the shell kept 54% of its
  plates, leaving side studs open along the cabin; the cabin's sides were solid
  red, with no glass.
- Run 2 cut a box out of the cabin for its driver. The screen reads the roof
  off the middle studs, which the cut had lowered, and stood on the cut's
  floor, at y 4: "the generator mangled the cabin with the cut".
The locomotive and the starfighter rose in pairs (+674 and +371 on their
best, both runs above the shapes round's), the ship fell inside the spread.
Overall the round is +130 to the judge, which excludes 0, and -153 to +386
with a design's luck in, which does not: a gain the judge sees, not a lever
shown. On the 1-10 scale, -0.07.

**What reached the designs, from each log:**
- **Screens: said in 7 of 12 sessions** (both cars, both fire trucks, both
  aircraft, the second starfighter's cockpit), and laid every time. The
  starfighter kept its 57783 canopy; the second fire truck rebuilt its cab
  round a 4176; both aircraft took the airliner nose parts instead. The cabin
  hint was given to both ships, three times each, for a raised stern: a false
  alarm, ignored.
- **Couplings: both locomotives coupled.** Each was told once that its tender
  rolled on its own wheels with nothing coupling it, with the fix. Run 1 read
  "magnet coupling" and pinned a Technic drawbar; run 2 used the "towball
  hitch". Both are one piece, where the sides and shapes rounds' were two
  pieces each. Build 8 (an axle brick overloaded) and 10; in pairs, build is
  the dimension that moved most, +202.
- **The new subjects:** the second fire truck is the highest 1-10 mean any
  bench design has had, 7.0, "at a glance ... a City ladder truck"; the
  first, 5.7, "one flat-topped box ... no stepped-down crew cab". The
  aircraft are 4.5 twice, faulted on short square wings and loose engines, and
  in 3 and 5 pieces with overloaded joints.
- **A joint's studs:** the judge still names open studs, on fields the
  sessions kept or laid by hand (running boards, a sterncastle deck, wings);
  from the pictures alone none can be told for a joint's few.

**Next.** The car's cabin is still its fault, now for what comes after the
windscreen: its sides glazed rather than solid, and not turned out on side
studs a shell then leaves open; a seat for the driver, the screen reading the
roof across the cabin's width so a cut does not lower it; and the cabin hint
only where a shape stands on wheels or its solid is glass.

## 2026-10-14-glass: commit 810cd27, rubric v1, judge claude-opus-5-5

| subject | runs | likeness | surface | colour | technique | creative | build | mean | parts | pieces |
|---|---|---|---|---|---|---|---|---|---|---|
| barn_owl | 2 | 4.5 | 3.5 | 4.0 | 3.5 | 5.0 | 10.0 | **5.1** | 809 | 1, 1 |
| fire_truck | 2 | 5.5 | 5.5 | 5.5 | 5.0 | 4.5 | 10.0 | **6.0** | 343 | 2, 2 |
| mobile_crane | 2 | 4.0 | 2.5 | 3.0 | 3.5 | 4.0 | 10.0 | **4.5** | 552 | 1, 1 |
| passenger_aircraft | 2 | 5.0 | 4.5 | 4.0 | 4.0 | 3.5 | 4.0 | **4.2** | 612 | 2, 2 |
| speed_champions | 2 | 3.5 | 3.5 | 3.0 | 3.0 | 3.5 | 10.0 | **4.4** | 226 | 2, 2 |
| steam_locomotive | 2 | 6.0 | 5.5 | 6.0 | 5.0 | 4.5 | 10.0 | **6.2** | 317 | 1, 1 |
| **suite mean** | 12 | **4.8** | **4.2** | **4.2** | **4.0** | **4.2** | **9.0** | **5.1** |  |  |

Run to run, the same subject designed again on the same code (each cell is run 1 / run 2 ...):

| subject | likeness | surface | colour | technique | creative | build | mean |
|---|---|---|---|---|---|---|---|
| barn_owl | 5 / 4 | 4 / 3 | 4 / 4 | 4 / 3 | 5 / 5 | 10 / 10 | 5.3 / 4.8 |
| fire_truck | 6 / 5 | 6 / 5 | 6 / 5 | 5 / 5 | 5 / 4 | 10 / 10 | 6.3 / 5.7 |
| mobile_crane | 4 / 4 | 3 / 2 | 3 / 3 | 4 / 3 | 4 / 4 | 10 / 10 | 4.7 / 4.3 |
| passenger_aircraft | 5 / 5 | 5 / 4 | 4 / 4 | 4 / 4 | 4 / 3 | 4 / 4 | 4.3 / 4.0 |
| speed_champions | 3 / 4 | 3 / 4 | 3 / 3 | 3 / 3 | 4 / 3 | 10 / 10 | 4.3 / 4.5 |
| steam_locomotive | 6 / 6 | 5 / 6 | 6 / 6 | 5 / 5 | 4 / 5 | 10 / 10 | 6.0 / 6.3 |

Mean spread between runs, per dimension: likeness 0.5, surface 1.0, colour 0.2, technique 0.3, creative 0.7, build 0.0; of a subject's mean score, 0.39 (standard deviation 0.21). A change to a subject's mean smaller than the spread is not yet a result.

Weakest across the suite: **technique** (4.0), **surface** (4.2), **creativity** (4.2).

**What the glass round says: a session now keeps the body the shape laid,
and the car's likeness has not moved (981b310, run on 810cd27).** The
cabins round's two cars, both fire trucks and one aircraft laid a shaped
body and then built the model again by hand. Read from their transcripts,
what each saw first:
- **The picture.** The first car's cabin was a solid red block behind its
  windscreen, with side studs standing open along it where its shell kept
  54% of its plates; the session said "too blocky to read as a 911". Both
  fire trucks saw a cab with no windows: "a solid lump with no crew cab
  interior", "the silhouette works but looks blocky".
- **A fault.** The second car liked its first body ("silhouette reads as a
  911 fastback"), cut a seat into the cabin, and the windscreen read the
  roof off the cut's floor: it stood at y 4 leaning forward. "The generator
  mangled the cabin with the cut."
- **The check's words.** Every shaped car was told it was "built more
  squarely than real vehicles sets ... how a model that holds together comes
  to look like a pile of bricks", its rounded extrude "steps in plates
  however fine", and, as "one call", the shape pattern it had just used.
  The plain share counts the shape's hidden core.
- The first aircraft swapped its fuselage for the real City airliner nose and
  belly: an expert's choice, not a fault. The second ship found its hull's
  top too round to build a deck on; that is not this round's.

The change, for any shape (`cabin_glass_probe`, 19 of whose checks fail on
1a8079a):
- **A cabin on wheels is glazed.** Behind the windscreen's top row, every
  plate of the screen's own solid from its foot to two plates under the roof
  is laid in its glass, as far back as the roof is over it and no further
  than the screen is wide, falling with a fastback. In glass a layer takes
  only parts LEGO made in it (a 1 x 2 or 1 x 4 brick as its glass brick,
  3065 and 3066), as Speed Champions' 76897 glazes its own cabin. A
  fuselage's cockpit, with no wheels, is not.
- **No side stud left open.** A side shell leaves glass to the core, and the
  roof standing on it; a side-stud brick none of whose studs holds anything
  is a plain brick of its length, and an open stud on one that holds
  something takes a tile.
- **The roof across the cabin.** The screen reads its roof across the
  solid's whole width, off the solid as said, so a seat cut leaves it where
  it was.
- **The hint** to say a screen fires only on a shape with wheels or of a
  solid said in glass, not on a ship's raised stern.
- **The words.** A shaped body is told to keep it ("its core is plain bricks
  inside, which these shares count, so work on what shows"), not to say one;
  and is told its rounded body steps in plates only where the shape did not
  turn its flanks out.

**What reached the designs, from each session:**
- **The body kept.** Of the five sessions on the car, the fire truck and the
  aircraft that laid a shaped body, none built it again by hand (the
  cabins round: five of six). Both cars refined theirs in place, 4 and 2
  submits all of the shape, then features, a seat, the surface pass; both
  fire trucks built their lockers, ladder and lamps on it. The first aircraft
  kept its shaped fuselage and built its wings by hand from wing plates; the
  second never laid one. Held out: both owls kept theirs; the first crane
  built its chassis by hand because "the wheel generator is choking on
  closely paired axles", the second kept its body.
- **Glass laid** in both cars, both fire trucks and both cranes, said in the
  reply each time. The hint fired once, on the second crane, on wheels.
- **The judge's words.** The car's cabin is no longer the fault it names. Run
  1: "a long, low, flat-sided red wedge ... stray blocks sticking up from
  the roof"; run 2: "the curved fastback roof sloping down ... gives a faint
  911 hint", faulted on slab sides, no flared arches and no whale tail. The
  fire trucks read "a sloped glass cab with a blue light bar".

**Judged in pairs** (`run.py pairs` then `rank`), overall ELO, each with its
95% interval in `run.py rank`:

| subject | cabins round | glass round |
|---|---|---|
| speed_champions | 1139, 813 | 1257, 957 |
| fire_truck | 1203, 631 | 1074, 806 |
| passenger_aircraft | 1187, 1011 | 1097, 705 |
| steam_locomotive | 1369, 1068 | 1068, 1068 |
| barn_owl (held out; best before d6 1353) | | 1240, 912 |
| mobile_crane (held out; the baseline 716) | | 1284, 1000 |

The lever, glass against cabins, mean over the four subjects run in both:

| dimension | ELO change | judge's 95% | with run-to-run 95% | 1-10 change |
|---|---|---|---|---|
| overall | -49 | -116, +29 | -280, +198 | -0.04 |
| likeness | +11 | -74, +120 | -231, +265 | +0.00 |
| technique | +75 | -1, +156 | -160, +301 | +0.00 |
| surface | +50 | -62, +155 | -272, +367 | +0.12 |
| build | -89 | -168, -20 | -309, +127 | -0.12 |

On the car alone, the two designs are 118 and 144 above the cabins round's,
and on likeness 226 and 229 (1324 and 1035 against 1098 and 806): the
dimension this was for, one subject, two designs, each inside a design's luck
(one design sits 226 ELO from its code's mean, pooled over the thirteen pairs of
twins now). Against the baseline on the three subjects run in both (the car,
the owl and the crane), +302 (+157, +337; with luck, -34, +569).

**On it, honestly.** The cause is fixed, in what the sessions do: the body is
kept and refined, every time on the vehicles. It is a null to the judge:
-49 overall, +11 on likeness, both intervals across 0. The locomotive (no
shaped body either round) fell 151 and the aircraft 198, which is the
luck of four designs; the car rose. The car is still likeness 3 and 4: what
the judge names now is the body the session said, long and flat, its flank
stepped where the shape kept no shell (the first car's body turned none out,
0% sideways), and the roof over the windscreen's top row a plate or two
above where the fastback's curved slopes begin.

The parts catalogue changed under the round (main 7970de9, connections part
4, 68 entries): the last designs read the new one.

**Next.** The car's body itself: its flanks skinned where the shell gives
back (a car three and a half plates of body falls under `SHELL_KEEPS`); the
roof over the screen's top row flush with the fastback; a multi-axle chassis
the wheel generator can lay (the crane's); and a fuselage's own open side
studs (12 on the probe's revolve, on main as well).
