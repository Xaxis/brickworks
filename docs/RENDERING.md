# Rendering: toward a set's own product shots

The owner, 2026-10-29: "Should build more advanced rendering features for
effects and hyper realistic backgrounds (and hyper realistic rendering) such
that Lego might use for its actual product renders."

This is the research, the recommendation, and what the first slice
(render340) built and measured. The renderer itself is described in
`src/render/studio_render.gd`'s header and in the verify skill
(`.claude/skills/verify/features/view.md`, `photo-real render`,
`studio renderer`, `product look`).

## The answer in ten lines

1. A realtime Product look in Godot gets most of the way to a product
   shot. It is built (Render, Look, Product; render_model `look=product`).
   It costs nothing in the window and nothing more in render time.
2. The last of the way is light transport that a rasteriser fakes: glass in
   front of glass, light bounced through clear parts, caustics, true soft
   area light, and a real bevel on every edge. That is a path tracer's job.
3. The path tracer to use is Cycles, through Blender run headless. Do not
   bundle it. Call it on the desktop when Blender is installed, as Render
   already calls ffmpeg. Run it on a GPU worker for people on the web.
4. Parts reach Blender as the LDraw file itself, through ldr_tools_blender
   (MIT), which already maps LDraw colours to Cycles materials. ImportLDraw
   (GPLv2+) is the fallback with the richer look options.
5. LuxCore (Apache-2.0) and Mitsuba 3 (BSD) are not worth the extra work.
   Neither has an LDraw importer, and Mitsuba is a research renderer.
6. On the web, the realtime look is what runs in the tab, with fewer effects
   under Compatibility. A path-traced still is a server job.
7. The realtime Product look stays free, as docs/PLANS.md (plans332) keeps
   renders free. The desktop, which is Pro there, simply draws it with more.
8. Server path-traced stills cost real GPU time, so they suit Pro: a monthly
   allowance, then metered.
9. A real geometric bevel needs the full mesh build again (about 1.5 h on 20
   cores, 2.1 GB, 46,476 files) and more triangles in the window. Do it for
   the Cycles export only, never for the window's meshes.
10. Next, in order: R2 Cycles on the desktop, R3 the server worker, R4 logo
    studs and the bevel at export, R5 lifestyle scenes, R6 the web's look.

Since APP_UX3 pathtrace (2026-10-31), Best is path traced in the app itself
where the card has Vulkan's ray tracing pipeline: soft shadows and light
bounced off the floor and between parts, in seconds (section 5c). Cycles is
still the way to a real bevel and caustics. Since photoreal28 (2026-11-26),
Best in a browser is path traced too, on the visitor's own graphics card:
the desktop's shaders ported to WebGL2 at the export (section 5ac).
Since photoreal1 (2026-11-21), Best in the Product look is judged blind
beside real photographs. Its studs carry the logo, its edges and slopes are
moulded, and light bends through clear parts. The judge still finds the
photograph every time, now less sure (section 5e, with what is left).

## 1. What makes a LEGO® product render read as real

Each line says what the eye uses, then what we do about it.

**The plastic.**
- **Opaque parts are ABS.** ABS is a dielectric with a polished-mould
  gloss. Product shots show a broad soft lobe under a sharp highlight, and
  the reflection strengthens towards the silhouette (Fresnel). Pale
  colours glow a little in shadow because light scatters under the surface.
- **Clear parts are polycarbonate, not ABS.** Newer ones are MABS
  ([BrickNerd, "Every type of plastic used by LEGO"](https://bricknerd.com/home/every-type-of-plastic-used-by-lego-5-20-22);
  [BrickNerd, "A clear path forward for transparent bricks"](https://bricknerd.com/home/a-clear-path-forward-for-transparent-bricks-1-21-22)).
  A clear part refracts what is behind it and tints it; it does not veil it.
- **Chrome is a vacuum-metallised mirror.** Metallic paint is a satin metal
  with flake in it. Pearl is a pigmented sheen that brightens towards the
  edges. Rubber has no polish at all.
- **The community renderers model exactly these classes.** ImportLDraw's
  Cycles materials are plastic, transparent, rubber, chrome, metal,
  pearlescent, glow, glitter, speckle and fabric
  ([ImportLDraw](https://github.com/TobyLobster/ImportLDraw)), and
  ldr_tools_blender's are similar
  ([ldr_tools_blender](https://github.com/ScanMountGoat/ldr_tools_blender)).
  Our FINISHES in `plastic_body.gdshaderinc` already sort every LDraw
  colour into the same classes.

**The geometry.**
- **Real edges are rounded**, and every highlight runs along those rounds.
  A model with razor edges reads as CG at once.
- **Bricks leave a hair of gap between them.** We already draw that seam in
  the window.
- **Studs carry the logo**, which LDraw has as logo-stud primitives.
  ImportLDraw offers all three as options: bevel edges, gaps between
  bricks, and the logo on studs. It also offers slightly concave walls "for
  more natural reflections".
- **Mould seams and faint sink marks** matter only in close-ups.

**The light.**
- **A studio set:** a large soft key, a fill to lift the shadow side, and a
  rim from behind that draws a line along every top edge and stud.
- **An HDRI environment**, which is also what the gloss reflects.
- **A contact shadow and ambient occlusion** where parts meet the floor and
  each other.

**The camera.**
- **A normal-to-long lens** (50-100 mm full-frame), low, three-quarter: the
  box-front view.
- **A little depth of field** on hero shots; none on catalogue shots.

**The background.**
- **A seamless sweep:** white for catalogue shots, a soft gradient or a dark
  backdrop with a pool of light for hero shots.
- **Lifestyle scenes:** a table, a shelf, a child's room. These are
  composited or built sets, a later unit.

**The finish.**
- **A film-like tone curve** that rolls highlights off rather than clipping
  them.
- **Colours that hold their hue.** LEGO's palette is the brand, so a red
  must stay red.
- **Light grading.**

## 2. Godot 4.7's realtime ceiling

What the engine offers, for this project, on this box (RX 6700 XT, Godot
4.7.2):

| Effect | Forward+ (desktop) | Compatibility (every browser) | Used |
|---|---|---|---|
| PBR plastic, metallic, roughness, specular | yes | yes | yes, already |
| Clear coat (CLEARCOAT, CLEARCOAT_ROUGHNESS) | yes | not drawn | Product |
| Subsurface scattering (SSS_STRENGTH) | yes, screen-space, scale in world units | no | no: BACKLIGHT, keyed to lightness, instead |
| Refraction (hint_screen_texture) | yes | wrong picture in a viewport | no longer: render340-342's glass, until render353 (section 5b) |
| Multiply blend (blend_mul) | yes | yes | Product, clear parts: every surface tints what is behind it (render353) |
| SDFGI global illumination | yes | no | Good and Best, already |
| VoxelGI | yes, needs a bake per model | no | no: SDFGI needs no bake |
| SSAO | yes | no | yes, already; deeper in Product |
| SSIL | yes | no | **no**: its half-size checker of samples showed as dashes at Good |
| SSR | yes | no | **no**: Godot will not draw it in a viewport with a transparent background, which the render's scene viewport is ("Screen-space reflections are not supported in viewports with a transparent background") |
| Volumetric fog | yes | no | not yet (haze for lifestyle scenes, R5) |
| DOF | post blur, or many frames through a lens | the lens only | the lens, already (Best) |
| Tone mapping | Linear, Reinhard, Filmic, ACES, AgX (agx_white, agx_contrast) | the same curves | Product: Filmic |
| Antialiasing | MSAA, TAA, FXAA, FSR | MSAA, FXAA | frames averaged under jitter, already |
| Soft shadows | PCSS-like, by light angular size; atlas to 8192 | basic PCF | area key sampled across frames, already |

What we found while building it:

- **AgX turned red to orange.** It rolls bright colours off to white
  through a hue path that takes a saturated red through orange. The sports
  car's bricks came out the orange of a traffic cone
  (`bench/results/render340-2026-10-29/`, the first product render).
  Filmic keeps red red. Product uses Filmic, with saturation ×1.18 and
  contrast ×1.06 put back.
- **The HDRI's radiance map needs `Sky.PROCESS_MODE_QUALITY`.** It costs
  nothing that matters, because it is filtered once per render.
- **The soft key hatched grey faces with its own shadow at Good.** Its
  filter spreads over many texels of the shadow map, and a face turned
  from the light lies behind the map across that spread. Normal bias
  moves the test a texel or two and did not reach. The product key's
  depth bias is 0.12 (render342, section 5a).

**Our meshes** (`tools/build_meshes.py`, `tools/ldraw/meshfile.py`):
- **Smooth normals except across LDraw type-2 edge lines**, so creases are
  hard. Within a smooth group each face counts by its angle at the corner,
  so a round wall's normals point straight out however LDraw cut its quads
  (section 5al).
- **No bevel, no logo studs, no gap.** The seam is drawn in the shader from
  the part's box.
- **Size:** 46,476 distinct shapes, 2.1 GB, quantised to 10 bytes a vertex.
  A full build is about 1.5 h on 20 cores (its own header). Each part's
  connectors, and so its studs, are in the file.

**Reachable in realtime:**
- **Achieved.** A well-lit studio shot of glossy plastic with rounded
  box-edges and stud rims, clear parts seen into and through (their own
  walls and tubes, and other clear parts behind them, render353), metals
  reflecting a studio, soft area shadows, contact shadow and AO, a lens,
  and a graded film curve. That is the after pictures below.
- **Not reachable.** Light bent by a clear part (render353's glass tints
  what is behind it and does not move it). Light through clear parts:
  their shadows are grey, not coloured. Caustics. Edges rounded where they
  are not on the part's box or a stud's rim: a slope's edge. True
  subsurface glow in white bricks.

**Cost on the web against the desktop:**
- **Compatibility has no SDFGI, SSAO, clear coat or quality soft shadows**,
  and draws in a browser's one thread.
- **What Product gives a browser:** the glass, the bevel normal, the
  rig, Filmic and the backdrops. A browser's sky is not used for
  reflections, because it lit wrongly there (see `_dress`).
- **Best's 32 frames there** cost what they always did. The product
  shaders add a branch per fragment, and a clear part a second pass,
  which is nothing next to that.

## 3. An offline path tracer

| | **Cycles (Blender)** | **LuxCoreRender** | **Mitsuba 3** |
|---|---|---|---|
| Licence | Cycles: Apache-2.0 ([cycles](https://projects.blender.org/blender/cycles)); Blender: GNU GPL ([blender.org/about/license](https://www.blender.org/about/license/)) | Apache-2.0 ([luxcorerender.org](https://luxcorerender.org/)) | BSD-3-Clause style ([mitsuba3](https://github.com/mitsuba-renderer/mitsuba3)) |
| LDraw path | ldr_tools_blender (MIT), ImportLDraw (GPLv2+): import an .ldr/.mpd and build the materials | none: would need our own exporter and materials | none: our own scene writer |
| GPU | CUDA, OptiX, HIP (AMD), Metal, oneAPI | OpenCL, CUDA | CUDA, LLVM (CPU) |
| Denoiser | OpenImageDenoise, OptiX | OIDN | none built in |
| Headless | `blender -b -P script.py` | the SDK or pyluxcore | Python |
| Size | a Blender install, several hundred MB (unmeasured) | smaller, but a plugin to maintain | a pip wheel |
| Fit | best: a maintained importer, every finish mapped, the bevel, logo and gap options already there | good engine, nothing for us | a research renderer, wrong tool |

**Licensing.**
- **Calling Blender as a separate program** (a subprocess, the way Render
  calls ffmpeg) is use, not linking. Brickworks's code stays its own, and
  the add-ons run inside Blender.
- **Bundling Blender in our packages** would mean shipping GPL software:
  its source offered with it, and its size in every download.
- **So: don't bundle.** Find it where it is installed (as
  `RenderOutput.ffmpeg` finds ffmpeg) and say how to get it when it is
  not. A server worker runs Blender on our machine and ships nothing.

**Render time.** Not measured in this unit: Blender is not installed on
this box. That is R2's first measurement. These are estimates from
experience with LDraw scenes, and are to be replaced by numbers:
- **GPU:** a 1080p still of a few hundred to a few thousand parts, a few
  hundred samples with denoising, is tens of seconds on a current
  mid-range card.
- **CPU:** minutes.
- **Turntables:** 36 to 72 such frames, so minutes on a GPU and an hour or
  more on a CPU.

**Desktop, or server for web users.**
- **Desktop:** free to us, needs Blender, no upload.
- **Server:** needs the model uploaded (an .ldr is kilobytes), a queue, a
  GPU worker, and a picture back.
- **Server cost** is GPU time × the rate. At an assumed $0.50-$1 per hour
  for a rented consumer-class GPU (an assumption to check at R3), a 60 s
  still is 1-2 cents and a 36-frame turntable 30-60 cents. That is cheap
  per render, but unbounded without a limit, which is why it belongs to a
  plan.

**Parts to materials.** ldr_tools_blender maps LDraw colours to Cycles
materials by colour code and LDConfig finish. Our `PartLibrary.BrickColor`
finish numbers are the same classes, so for a custom part, or a colour
LDConfig lacks, our finish can be passed through as a material override.
Prints that Brickworks draws itself (`PartPrints`) export as textures,
which both importers read. That export needs checking in R2.

**Recommendation.**
- **Cycles via Blender headless**, importing with ldr_tools_blender, behind
  Render's quality choice as a fourth grade, "Studio (path traced)".
- **On the desktop** when Blender is found. On the web, a server job.
- **The realtime Product look stays the preview and the default.**

## 4. The look gap today, and after the first slice

Three models (plus the orrery), Best, 1280×720, hero view, on Forward+ on
the GPU (`tools/probe.sh render_probe -- --model=…`). Pictures are in
`bench/results/render340-2026-10-29/`:
- `*_best.png`: before;
- `*_product.png`: after, Product with the gradient backdrop;
- `*_before_after.png`: side by side;
- `sports_car_product_dark_dof.png`: dark backdrop at f/4;
- `crop2.png` and `crop8.png`: the edge dashes before and after the fix.

| Model | Parts | Before (window look) | After (Product) |
|---|---|---|---|
| sports_car | 187 | 3,859 ms | 4,230 ms |
| corner_shop | 797 | 5,441 ms | 5,393 ms |
| barn_owl | 1,032 | 4,314 ms | 4,273 ms |
| orrery | 520 | 4,925 ms | 4,565 ms |

The gaps before, against a real product shot:
1. The plastic was matte, with one soft highlight and no gloss on top. It
   read as clay or a CAD view.
2. Edges were razor sharp, with no line of light along them.
3. The clear windscreen was a grey veil.
4. Pearl gold read as flat mustard, and chrome as grey plastic in its
   finish's drawn studio.
5. The sweep was one flat colour, with no fall of light.
6. The tone was ACES at the window's settings: fine, but video-game
   contrast.

After: 1, 2 (on box edges), 3 (in front of opaque parts), 4 and 5 are
closed, and 6 is a film curve. What is still visibly short of a LEGO
product shot:
- edges that are not on a part's box (slopes, curves) are still sharp
  (stud rims rounded in render353);
- no logo on the studs (traced at Best, Product look, since photoreal1,
  section 5e);
- clear behind clear (closed in render353, section 5b);
- no light through clear parts (refracted at Best, Product look, since
  photoreal1);
- black read as mid-grey, and at Good grey faces were hatched (both
  fixed in render342, section 5a);
- no lifestyle scenes.

The rest needs the path tracer.

**The bevel**, three ways:
- **A real bevel at the mesh build.** Every part's shapes are built again
  (1.5 h on 20 cores) and uploaded again (2.1 GB). It adds a chamfer strip
  on every crease, an estimated 30-60% more triangles, which the window
  pays for at every frame. Not worth it for the window.
- **A real bevel at Cycles export.** ImportLDraw and ldr_tools_blender
  already do this, per render, in Blender. This is the plan (R4).
- **The normal trick, built here.** The normal near the edges of the
  part's body box is bent as a rounded box's would be: within a bevel's
  width, at least 0.6 LDU and 2.2 pixels.
  - It never invents a round, but it misses edges that are not on the box.
  - It costs a few ALU operations per fragment, in the render's shaders
    only.
  - A round a pixel or two across is seen at its average turn, with its
    gloss spread. Drawn exactly, its highlight came out as dashes along
    every edge at Good (`crop2.png` against `crop8.png`).

## 5. The first slice, as built

- **The look.** `RenderSettings.look` is "window" or "product". In the
  dialog it is the Look row; over MCP, render_model's `look`.
  - Product stages the render's copy of the model with
    `BrickWorld.product`, which draws each batch in its
    `PRODUCT_SHADERS` variant (`plastic_product*.gdshader`, defining
    `PLASTIC_PRODUCT` in `plastic_body.gdshaderinc`).
  - The window's BrickWorld never sets it, and its shaders compile without
    the product code.
- **Plastic** (opaque ABS, plain finish): roughness 0.3-0.38, specular
  0.35 under a clear coat of 0.55 at roughness 0.07 (one surface's 4.5%
  shared by the two lobes), and a little colour-keyed glow in shadow.
- **Chrome:** metal at roughness 0.06, reflecting the studio's sky.
- **Metallic:** metal at 0.34 under a clear coat.
- **Pearl:** metallic 0.65 under a coat.
- **Rubber:** roughness 0.8.
- **Transparent:** the screen behind, bent by the normal, times the
  colour itself (LDConfig's value is the part against white), with a low
  specular so its edges reflect and its face is not veiled. Replaced in
  render353 (section 5b).
- **Light** (`StudioRender.PRODUCT_RIG`, Forward+):
  - the key is the window's own key;
  - a fill sits low on the camera's left;
  - a rim comes from behind and above;
  - all three sit over the softbox HDRI, which is also the ambient light
    and what everything reflects, its room flagged down to 20% and its
    softboxes left whole (`studio_sky.gdshader`, `PRODUCT_ROOM`).
  - A chosen photographed place still replaces the rig, as it did.
- **Backdrops** (`RenderSettings.BACKDROPS`, one table for the dialog and
  render_model):
  - white, a plain sweep;
  - gradient, near-white falling 42% by the edges;
  - grey;
  - dark, near-black with a pool of light, falling 80%.
  - The fall is `fall` and `pool` in `studio_backdrop.gdshader`, measured
    along the sweep from the model.
- **Depth of field:** Best's lens, already there. render_model's
  `depth_of_field` asks for f/4 focused 40% back, and draws at Best.
- **Tone:** Filmic, white 4, saturation 1.08, contrast 1.03, exposure 0.7
  of the window's (`PRODUCT_*`; render342 set them on colour swatches).
- **AO:** SSAO at intensity 1.6 and radius 10 LDU. SDFGI at Good and Best,
  as before.

Proof (`tools/probe.sh product_render_probe`, on the GPU, 2026-10-29):
- every batch of the render's copy in a product shader (6 of 6), and none
  of the window's;
- the picture differs from the window look's by 0.116;
- white corners 0.95;
- gradient 0.96 under the model, 0.83 in its corners;
- dark corners 0.01;
- detail 0.0113 sharp, 0.0090 at f/2;
- **the window's frame on the card 2.624 ms before and 2.614 ms after**,
  with its environment unchanged.

## 5a. Black, the hatching and colour (render342)

The owner wants renders good enough for product shots. Three things kept
the first slice short of that.

**Black read as mid-grey on the white sweep.** The causes, as measured
on 2x4 swatches at Good (`product_render_probe`'s swatches):
- **The reflected room (the root cause).** The softbox HDRI is brought
  to an average of one, which is as bright as the key light, and most of
  it is a white cyclorama and a lit floor. Every glossy face mirrored 4-6%
  of that room. Black's own colour is 2%, so the reflection was three
  times the plastic. Halving the sky took black's mean lightness from
  0.218 to 0.162 on its own.
- **The gloss counted twice.** Specular 0.5 (4%) under a coat of 0.55
  (another 2%) is half as much again as ABS's one surface reflects.
- **Not the tone curve.** ACES in Filmic's place took black only from
  0.218 to 0.196. **Not the bevel normal**, which is a line along each
  edge, and **not ambient light**: halving ambient energy moved black by
  0.003.

The fix is what a product photographer does: black flags round the
subject. The product look's sky is the same softbox studio with its room
at 20% and its softboxes (over six times the average) whole, so highlights
stay crisp and black stays black. The plastic's specular is 0.35 under the
coat. Black's bricks now average 0.17 (0.13 in the window look; 0.155 is
LDraw's own #1b2a34). Dark bluish grey stays 3 dE from its own colour,
not crushed into black.

**The hatching on grey faces at Good** was the soft key's own shadow (see
section 2): grain on a light grey face of 0.038, 0.006 with shadows off,
0.024 at a normal bias of 6 (render340 set 3), 0.0069 at a depth bias of
0.12.
The window look's renders still show it at Good (0.034). The same bias
would fix them, but they are outside this unit.

**Colour.** Mean colour of the middle of each swatch's lit face (the face
the key lights and the camera sees, a fifth in from each edge), against
LDConfig's value, CIEDE2000 (about 1 is the least an eye tells apart):

| Colour | LDraw | Before (render340) | dE | After (render342) | dE |
|---|---|---|---|---|---|
| black | #1b2a34 | #2d3031 | 7.0 | #26292a | 6.3 |
| dark bluish grey | #646464 | #706e6b | 4.5 | #6d6b68 | 3.2 |
| dark red | #720012 | #8c181f | 5.9 | #810914 | 3.6 |
| dark blue | #19325a | #273d6a | 3.9 | #1b3360 | 1.2 |
| red | #b40000 | #ca0f0e | 4.8 | #be0504 | 2.2 |
| yellow | #fac80a | #eacb0a | 4.8 | #e2c506 | 5.4 |
| blue | #1e5aa8 | #2266b8 | 4.3 | #1b5fad | 1.9 |
| green | #00852b | #19a033 | 9.5 | #0a9229 | 4.8 |
| white | #f4f4f4 | #dbdad7 | 5.8 | #dad8d6 | 6.1 |
| tan | #d7ba8c | #d3bd90 | 2.4 | #ceb98e | 2.7 |
| light bluish grey | #969696 | #a6a3a0 | 4.8 | #9f9d9a | 3.0 |
| trans clear | #fcfcfc | #e2e2e2 | 5.4 | #d9d9d8 | 7.5 |
| trans red | #c91a09 | #e48480 | 25.5 | #ca1b0f | 0.8 |
| trans dark blue | #0020a0 | #7c84da | 32.5 | #0e23ac | 1.9 |
| trans yellow | #f5cd2f | #e7d890 | 11.8 | #dbc62e | 5.4 |
| trans green | #237841 | #8acd9f | 28.6 | #2b8648 | 4.9 |
| **mean, the six bright** | | | **5.28** | | **3.85** |
| **mean, the five clear** | | | **20.77** | | **4.11** |

The clear colours were washed to pastels for two reasons:
- **The glass model.** The hue was kept at full strength, with a sixth of
  the light let past untinted.
- **The engine.** At Good and Best, Godot lights a clear part's reflection
  from its global illumination, where the white sweep is at full
  strength. At glass's own specular that laid a white veil over the face.

Now what gets through is the screen times the colour, and the specular is
low enough that only the edges reflect.

Two other things moved the exposure:
- **The meter counted the look's glass.** It is drawn opaque, and so dark
  on the meter's clear background. The meter now leaves it out, as it
  already left out the window look's see-through glass.
- **The plain sweep's level crept** towards white over its four rounds in
  the curve's shoulder. Its gain now follows the last round's answer.

A film curve compresses white against a saturated colour, so the two are
traded: white comes out #dad8d6 while red, blue and green sit on their
own. Brighter exposures ran the colours past LDraw's and white was still
short.

Pictures: `bench/results/render342-2026-10-29/`:
- `*_best_gradient_before_after.png`: Best, gradient, render340 then
  render342;
- `*_good_white_before_after.png`: Good on the white sweep;
- `crop_*.png`: the black parts and the grey faces, at 3x;
- `swatches_before_after.png`: the swatches.

## 5b. Clear parts, the web, and stud rims (render353)

**Clear parts read as solid.** Trans red, blue, yellow and green had their
colour after render342 but looked like opaque plastic
(`bench/results/render342-2026-10-29/swatches_before_after.png`). The
cause, found on the swatches and a clear wall in front of a trans-red one:
- **The glass was one surface deep.** It read the picture behind it from
  a copy of the screen, which the engine makes once, after the opaque
  parts and before any clear one, and it drew only its nearest surface
  (a depth prepass with alpha 1). So a clear brick's own far walls, tubes
  and studs were never behind it, and on the plain sweep its face was the
  floor times one flat tint: a solid.
- **Clear behind clear was not there at all.** The clear wall's face over
  the trans-red wall came out #d0d0d0, the sweep (red by 0.00, as
  r - (g + b)/2).
- **Not the balance of absorption and transmission, the refraction's
  strength, the clear coat (off on glass) or the sweep's brightness.**
  Each moves the tint, none puts the far side of the part in the picture.

The fix: every surface of a clear part, front and back, multiplies what is
behind it by what one surface lets through (`plastic_product_glass.gdshader`,
blend_mul, the batch's first pass): the square root of LDConfig's colour
per surface, so a wall at normal incidence gives the colour render342
matched, more plastic gives more colour (a ray along a wall, within 4 LDU
of the box's edge, counts 2.5 walls), and the bend of the ray inside
(ABS about 1.5) keeps the slant short. A multiply needs no order, so no
sorting and nothing inside out. Then the reflections are added on top
(`plastic_product_trans`, premultiplied with alpha 0): the key and rim on
every surface, inside ones too, which is what outlines the tubes, and
the rounded edges at specular 0.7 for a bright rim (0.15 face on, as
before, so no veil). The refraction's bend is given up: on a brick's flat
face it moved nothing, and a thin wall moves little.

Measured (`product_render_probe`, Good, white sweep; the before is
main at 7864e6c4 with the same probe):

| | Before | After |
|---|---|---|
| trans clear | #d9d9d8, dE 7.5 | #ededec, dE 3.2 |
| trans red | #ca1b0f, dE 0.8 | #d4211b, dE 3.5 |
| trans dark blue | #0e23ac, dE 1.9 | #1d24a3, dE 1.5 |
| trans yellow | #dbc62e, dE 5.4 | #f0cb25, dE 1.2 |
| trans green | #2b8648, dE 4.9 | #2a6b38, dE 4.4 |
| **mean, the five clear** | **4.11** | **2.76** |
| a clear wall over a trans-red one | #d0d0d0, red by 0.00 | #a85251, red by 0.34 |
| the same on nothing (no backdrop) | black: alpha 1.00, lightness 0.16 | glass: alpha 0.98, lightness 0.65 |
| the window's frame on the card | 2.620 ms | 2.604 ms before the renders, 2.609 after |

The opaque colours are where render342 left them (bright mean 3.86;
black's bricks 0.179, under 0.19, the stud rims' highlights the 0.007).

**On nothing** (the None backdrop, a transparent picture) there is
nothing behind the glass to tint, and it would come out clear; before, it
came out black. There the glass is blended as the window's is, its colour
in the picture's alpha (`over_nothing`, set by StudioRender).

**The web.** Under Compatibility the old glass's screen read came back as
the wrong part of the picture: the sports car's windscreen showed a flat
taupe patch with pieces of the red bodywork in it
(`compat/sports_car_before.png`). The multiply reads nothing, so the same
glass draws there. `PREMUL_ALPHA_FACTOR` does not compile under
Compatibility (`premul_alpha` undeclared in the GLES3 scene shader), so the
reflections are premultiplied by hand. Compatibility's picture is sRGB, so
the multiply is the linear factor to the 1/2.2 there.

In Chromium on SwiftShader (`product_render_flow.mjs`, Quick, 720p, the
web build of main at 7864e6c4 against this one, each served locally):
- main's clear glass is white: the black wall behind it shows only at its
  ends, 0.11% of the picture grey and near black, and the check fails;
  here 1.25%, and it passes (at least 0.5%);
- the red glass is red on every backdrop (0.86% on white, 0.13% on dark);
- the render's longest frame is no longer than main's: 512 ms against 619
  for the first picture, which compiles the shaders, then 28-49 ms
  against 36-78.

**Stud rims.** The box's round left every stud a knife edge. A stud's top
edge is now rounded the same way (`stud_rim`: the 6 LDU stud on the 20 LDU
grid from the part's box corner, standing to the box's top), so each stud
carries a ring of light. Slopes' edges are still sharp: their plane is not
in anything the shader is given.

Pictures, `bench/results/render353-2026-10-29/`:
- `desktop/*_before.png`, `*_after.png`, `*_before_after.png`: Forward+,
  Good, white sweep: swatches (`swatches.ldr` there), sports_car,
  corner_shop, barn_owl;
- `compat/`: the same under Compatibility (the desktop binary with
  `--rendering-method gl_compatibility`, Xvfb);
- `web/`: the web build in Chromium on SwiftShader
  (`tools/web/product_render_flow.mjs`): the glass walls on each backdrop,
  and the three models;
- `before/`: the probe's pictures and output on main.

## 5c. Best path traced in the app (APP_UX3 pathtrace)

- **Where.** `PathTracer.available()`: a RenderingDevice with Vulkan's ray
  tracing pipeline and buffer device addresses. The RX 6700 XT on RADV has
  the pipeline but not ray queries, so the tracer is raygen, miss and
  closest-hit shaders (`src/render/path_tracer.glsl`), not a compute pass.
  Never on the web or under Compatibility: there Best is frames averaged,
  as before, and Render's quality note says why.
- **What it traces.** The staged copy of the model, every MultiMesh batch
  as instances of one bottom-level structure per mesh, and the sweep. The
  light is the photographed place (importance-sampled, with MIS) or the
  window's sky, and the rig's lights; only the key casts a shadow, as in
  the window. Plastic is a diffuse base under a GGX coat; clear parts are
  thin tinted glass. Six bounces. The sweep lights the model as its own
  colour and is scaled to the backdrop's lightness for the eye alone.
- **Exposure** is metered as the raster's is, so a traced picture is as
  light as the window; tone mapping is the window's own curve, exactly.
- **Passes.** Each frame the card is given about 28 ms of tracing (8 for
  the render queue), timed by the card's own timestamps: a band of rows
  while a whole sample is more than that, up to 32 samples when it is
  less. The window's frame time is no measure of it: under Xvfb a frame is
  25-30 ms of copying whatever the card does, and the card has room.
- **Measured** (`tools/probe.sh pathtrace`, RX 6700 XT, 1400x900 window):
  - the car at 1280x720 and 256 samples in 3.3-4.2 s (the bar is 60 s;
    before the card timed its passes, one sample a frame, 11.5 s);
  - its RMSE against 4,096 samples 0.0083 (bar 0.02); 16 samples 0.031;
  - a column's shadow widening from foot to tip, 4.0, 7.5 and 12.2 LDU,
    where frames averaged draws 4.2, 7.8 and 12.0: both soft;
  - under a white shelf over an orange floor, orange 0.318, 0.272 and
    0.375 traced against 0.262, 0.207 and 0.331 frames averaged: the
    floor's light, where frames averaged has only its sky and the
    backdrop's colour reflected;
  - three queued renders of the car at 960x540 and 128 samples in 22 s,
    one after another, while the window turned every frame: its median
    frame 28 ms and 95% within 51, against 35 and 55 turning with nothing
    drawn on a box shared with other jobs.
- **The render queue** (File, Render queue…; `render_queue` over MCP)
  draws pictures one after another with Render's settings while the
  window is used. Each keeps the view and the model as they were when
  added. Its tracer shares the bottom-level structures with Render's,
  builds new ones a few a frame, and meters in four frames, so starting a
  picture does not hold the window.
- **Not done.** A transparent picture stays frames averaged (its contact
  shadow on nothing is the raster's). No denoiser: 256 samples are clean
  enough on the car, and Cycles keeps OIDN for R2.

## 5d. Lights in the model, and plastics that glow (APP_UX5 lights)

- **What a model keeps.** Up to 8 lights (`SceneLights`, a `0 !BRICKWORKS
  LIGHT {json}` line each after the file's first line): a bulb, a spot, a sun
  or a square panel, its place and aim in the file's coordinates, colour,
  strength, a spot's cone, a bulb's radius or a panel's side, and shadows.
  Strength 1 lights a face 100 LDU from a lamp, or any face turned to a sun,
  as the window's key does; a lamp falls off with the square of distance.
  Older Brickworks and other LDraw readers pass over the lines.
- **What is read, and what is kept as it is.** Only the main model's lines,
  up to an MPD's second `0 FILE` (or `0 !DATA`, or its first `0 NOFILE`): a
  sub-model's lights and saved views are its own, and stay in it. At most 4
  of the 8 are suns: the studio's three lights, the sky (Good) and four suns
  are eight, the most either renderer draws, so the tracer and the raster
  always light the same. Each number is rounded to the thousandth a file
  keeps before it is checked, so a strength that would be written as 0 is
  refused, with why. A line that is no light (not `{`-words, past the first
  64 tried, of a kind there is not, a ninth light, a fifth sun) is not read
  and stays in the file word for word: where it was in someone else's file,
  after the lights in Brickworks' own (written whole); the open says how
  many and why on the status bar. A save takes out exactly the lines the
  open read (`SceneLights._sorting`, the one rule for both), writes a light
  read and not changed since in its author's words, and keeps the file's
  line ends.
- **Rasterised** as Godot's own lights (`StudioRender._place_lamps`): an
  OmniLight3D, a SpotLight3D (its edge the rim to the power 3, which Godot
  takes as `spot_angle_attenuation` 1/3: it raises the rim to the
  reciprocal, and at 3 the floor beside the car had a third of the light), a
  DirectionalLight3D; a panel a spot opened to 80 degrees falling off as the
  cosine, its size softening the shadows. **Path traced** by the tracer's
  `from_lamps`, the same fall, cone and edge, the panel a true square of
  light, each lamp's random numbers a stream of their own.
- **Nothing outside a spot changes.** The exposure and the sweep's level
  are metered with the lamps hidden, as a photographer meters the set and
  then adds a lamp; the lamps are bounced by neither the raster's global
  illumination (`light_indirect_energy` 0) nor the tracer (first surface
  only), so the draft shows the light Best draws, and a pixel whose surface
  is outside the cone is the same pixel. Their bounce is what is given up.
  For that the same settings draw the same picture: the tracer's samples
  take their numbers from their own index and the seed, not from how its
  passes fell (a pass's size follows the card's timing, and changes only
  between whole samples); and a raster picture in one piece is drawn wider
  and cut back when it has occlusion, as pieces were, since its last
  column came out darker and not the same twice.
- **Dark** (Render's Light, `lighting` "dark"; `render_model light=dark`):
  the studio's three lights and the sky put out, the ambient 0.025, the
  sweep beyond the lights' reach 4% of its colour, no metering. The neons
  (Trans Neon Green, Orange, Yellow, Red) and Glow In Dark give off light, as
  Eyesight draws them: the plastic shaders' `glow` (2.0 times their colour)
  and, rasterised, a light at each 80-LDU lump of them (12 at most, no
  shadow); traced, their faces are lights of their own, opaque and clear.
- **On Compatibility** (the web's renderer), which draws at most 8 bulbs
  and spots on one thing (`max_lights_per_object`; the stage's batches are
  one thing each, so in effect the set, and spots counted apart): while
  anything glows the glow keeps at least 2 lights of its own
  (`GLOW_KEPT`), the model's bulbs making room by the dimmest given to the
  one nearest it (where the two are, by energy), and the glow's lumps
  gathered into the lights it has (a few rounds of k-means weighted by
  power), so its energy only ever goes into a glow light, never a bulb.
  Folded into the nearest bulb instead (the first design), 8 bulbs over a
  neon grid drew the glow from where the bulbs hang, the picture's mean
  177.6 to 117.6 and its far floor black. Now, the mean / the floor left /
  right of the grid with 0 and 8 bulbs: Forward+ 171.2 / 134.0 / 168.3 and
  174.9 / 154.7 / 168.3; Compatibility 175.3 / 139.8 / 169.8 and 175.6 /
  155.4 / 166.1 (the left floor, under the bulbs, rising as on Forward+).
  Compatibility
  adds light in sRGB, so Dark there is calibrated against Forward+ on the
  card through zink: exposure x2, lamps x4 over `BrickWorld.light_energy`,
  and the model's suns sharing what Forward+ gives them together (it adds
  in linear light and encodes the sum, so 4 equal suns light about 1.9 times
  one: each is scaled by the sum's 1/2.2th power over the sum of the
  powers). The car's mean under 0 to 4 suns: Forward+ 18.4, 103.7, 134.5,
  151.8, 162.3; Compatibility 22.6, 109.2, 140.6, 158.5, 166.5 (it was 9.9,
  24.0, 33.7, 41.7, 48.8). No exposure and lamp energy alone brought one
  sun and four within 15% (24 pairs tried).
- **Measured** (`tools/probe.sh lights`): see the probe's numbers in its
  run log; the bar is 0 px changed outside the cone both ways (on
  Compatibility, which draws a shadowed light in passes of its own, none
  more than a level apart and none lighter on the whole: 92,700 px came
  out a level apart, more of them darker, the mean -0.135 of a level) and
  the
  floor the spot lights beside the car 15% and 10 levels lighter, on a grey
  sweep (the car's roof is black), and the plate round a neon 1 x 1 three
  times as light as round a Trans Green one.

## 5e. Beside real photographs (photoreal1)

On 2026-11-21 the owner asked whether Render makes bricks look like real
bricks. Until then no render had been put beside a photograph: the path
tracer had been measured for speed and noise only. This unit built the
bench first, measured, then changed the tracer and measured again.

**The bench.**
- **Six close-ups** of real parts in free-licence photographs
  (`tools/photoreal/photos/`, credited in docs/ATTRIBUTION.md):
  - a black 2x4 on leather;
  - a red 2x4 slope;
  - a grey 1x3 on a table;
  - a clear round 1x1;
  - three 2x2s from above;
  - a green plate's corner in macro.
- **Four real sets** beside their own product pictures
  (`vendor/rebrickable/set_pictures/`): 6512 Landscape Loader, 6532 Diesel
  Dumper, 6657 Fire Patrol Copter and 6660 Hook & Haul Wrecker. All are from
  before 2000, so none is in realset's held-out pool (which starts at 2000).
- **The probe** (`tools/probe.sh photoreal`) draws each shot at Best,
  Product look, matching its photograph: same model, angle, lens, framing,
  backdrop, depth of field and size, at 256 samples, path traced.
- **The judge** (`tools/bench/photoreal.py judge`) is blind. It is Claude
  (claude-opus-5-5, on the subscription) shown the photograph and the render under
  opaque names, both cropped to the same shape and size and saved as JPEG
  at 92. Each pair is shown in both orders. It is asked which picture is
  the photograph of real bricks, how sure it is, and what gives the render
  away. That makes 20 trials a round.
  - A render as real as the photograph is picked half the time.
  - Each "before" round was drawn the same day, from a locked worktree at
    pre261 (16744b131).

**What changed** (Best, Product look only: `PathTracer.product`). The
window's own look and its Best are drawn as before.
- **The logo on every stud**, raised 0.15 LDU with rounded flanks. It is
  drawn as a normal from the letters' distance field in the closest-hit
  shader, on any stud top whose part has studs (`part_body_top`). No mesh
  build is needed.
- **Rounded edges.** The product look's bevel and stud rim, from
  `plastic_body.gdshaderinc`, are now in the tracer and drawn exactly,
  with no pixel-averaging. A part alone no longer gets the painted dark seam.
- **A slope's moulded grain**: two octaves of normal noise on a straight
  slope's face, with a satin coat instead of a mirror.
- **Light bent through clear parts.** The tracer refracts at index 1.585
  (polycarbonate), with total internal reflection inside.
- **Gloss that varies across a face.** Each part also gets its own shade
  and faint scuffs. These made no measurable difference; see the rounds
  below.
- **No sampling sparkle.**
  - One sample may give at most 3x what its exposure draws as white
    (`PRODUCT_MOST`; the window look's Best keeps 40).
  - The resolve cleans the picture: each pixel becomes the weighted mean
    of its neighbours within 3 px. A neighbour is weighed down by how far
    it is, and by how unlike it is in units of the noise a mean of 256
    samples carries (`PRODUCT_DENOISE` 3.0). Edges and logos are kept.

**The numbers.** Pick rate means how often the judge chose the photograph;
"sure" is its mean confidence, from 0.5 to 1.

| Round | Code | Close-ups (12) | Sets (8) | All (20) |
|---|---|---|---|---|
| before | pre261 | 12 found, sure 0.963 | 8 found, 0.877 | 1.00, 0.929 |
| after1 | logo, bevel, refraction | 12, 0.932 | 8, 0.866 | 1.00, 0.906 |
| before2 | pre261, depth of field added to the shots | 12, 0.958 | 8, 0.885 | 1.00, 0.929 |
| after2 | + denoise 1.2, uneven gloss | 12, 0.920 | 8, 0.861 | 1.00, 0.896 |
| before3 | pre261, the macro reframed | 12, 0.958 | 8, 0.895 | 1.00, 0.933 |
| after5 | + sample cap, denoise 3.0 | 12, 0.920 | 8, 0.849 | 1.00, 0.891 |
| after7 | + per-part tone, scuffs, dust | 12, 0.927 | 8, 0.866 | 1.00, 0.903 |
| **final** | dust taken out (c95d80f51) | **12, 0.920** | **8, 0.868** | **1.00, 0.899** |

Read plainly:
- **The judge still finds the photograph every time**, before and after,
  in close-ups and sets, in both orders. The bar was a lower pick rate,
  and it was not met.
- **It is less sure.** The three before-rounds scored 0.929, 0.929 and
  0.933; the five after-rounds 0.891 to 0.906. No shot became more certain.
  The closest is set 6512, at 68 (before 72 and 80).
- **Dust backfired.** Flecks of dust were called "white firefly speckles"
  and taken out. The scuffs and the per-part shade moved nothing that
  can be measured (0.891 against 0.899).

What it said, verbatim:
- The black 2x4, before: *"B is a flat, matte, untextured model with
  path-tracer noise."*
- The black 2x4, after: *"B looks like a clean CG model with a flat,
  featureless background and noisy blur that comes from the renderer."*
- Three 2x2s, before: *"B's studs are blank, its surfaces are perfectly
  flat and matte, and its edges are razor sharp."*
- Three 2x2s, after: *"B's bricks look perfectly uniform, with the same
  logo and the same shadow on every stud."*

The render's tells it named, out of about 100 a round:

| Tell | before3 | final |
|---|---|---|
| too clean: no wear, dust, scratches, mould or gate marks | 22 | 24 |
| too uniform: colour, gloss, every stud alike | 16 | 29 |
| sampling noise or grain, mostly in out-of-focus areas | 17 | 17 |
| backdrop: featureless sweep, hard horizon | 16 | 14 |
| edges too sharp | 9 | 10 |
| logos (missing before; "too perfect" after) | 11 | 8 |
| faceted round parts | 4 | 3 |
| clear parts | 10 | 8 |
| a figure stood beside the vehicle | 5 | 3 |

**Time.** The car at Best, Product, 1280x720, 256 samples, three runs
each. The pre261 tree and this one ran at the same moment, twice:
- 3.20 s against 3.86 s;
- 4.06 s against 3.50 s.

Both are well under the 8.4 s bar, and the difference is the card's noise.

**Pictures.** `bench/results/photoreal1-2026-11-21/side_by_side/` has one
row per shot: the photograph, before3, and final. `all_before_after.jpg`
holds all ten rows. Each judge's every verdict is in `judge_<round>.json`
beside them.

**What is left, in order** (biggest share of the tells first):
1. **The sweep on pure white for set shots.** Every set's own picture is
   a cut-out on white with a soft shadow. Ours shows the sweep's floor
   meeting its wall (14 tells). It needs a shadow catcher: the backdrop
   drawn at exactly its colour wherever the model casts no shadow.
   - Best cannot do this today. It never path traces a picture with
     nothing behind the model (`RenderSettings.traced_here`), so a
     transparent cut-out falls back to raster frames averaged.
   - The tracer already carries the coverage it would need (the resolve's
     alpha).
   - A try at judging the sets cut out onto white stopped there:
     comparing a raster cut-out with a traced render would mix two
     changes.
2. **Noise in out-of-focus areas** (17 tells). At f/11 to f/22, 256
   samples leave grain in the blur. Options: more samples for the lens
   alone, or a denoiser that knows depth, normal and albedo (the
   tracer's first hit can write them).
3. **Variety a real part has.**
   - Uniformity was named more after than before (16 to 29), once the
     logo made every stud alike.
   - Each stud's logo should differ slightly in depth and sharpness, as
     moulds wear.
   - Gate marks belong on the studs of the parts that have them.
   - Scuffs a judge does not read as procedural.
   - Any added point detail must be larger and softer than a firefly.
4. **Clear parts tinted too deep.** The tint is the colour at each face,
   so a pane seen through both faces gets its colour squared. 6660's
   Trans Medium Blue windscreen came out deep blue where the photograph
   shows it pale. The fix is absorption by thickness (Beer–Lambert).
5. **Faceted round parts**: the silhouettes of 16-sided primitives. This
   needs higher-resolution primitives (48-sided) in the mesh build, which
   was not this unit's. Prove it on the harness parts first.
6. **What the bench cannot fix in the renderer.**
   - The close-ups' photographs sit on leather, stone and tabletops; ours
     on a plain sweep. That is R5's lifestyle scenes.
   - OMR stands 6657's and 6660's figures beside the vehicle; the box
     seats them.
   - Old sets' plastic is yellowed and faded in their photographs.

## 5f. Staged as the photographs, and colour fitted to them (photoreal2)

The owner's ask, the same day: match the staging and calibrate the colour
against the photographs before anything else, and be honest in the
numbers. photoreal1's judge had been comparing staging as much as
rendering: a sweep's horizon against a cut-out on white, a pool of light
against a tent.

**Staging taken out first** (bench copies only; no set file changed).
- **The shadow catcher.** Best, Product, path traced on a backdrop draws
  the backdrop at exactly its colour, darkened only where the model keeps
  light from it (each light once and the sky four times, weighed by the
  light each brings, so a big soft light's shadow is as soft as it is).
- **A light tent** where a photograph has one (the product look, studio
  light, a light backdrop):
  - white walls at `TENT_FILL` 0.4 and a panel overhead at 3 more;
  - a soft key where the rig's key stands (`TENT_KEY`, 0.45 rad from its
    middle to its edge), which the light's turn moves;
  - a dark port where the camera stands, which a glossy top mirrors.
- **Photographed places** (the window and daylight HDRIs) only for the
  room photographs: the black 2x4, the green plate and set 6657.
- **The white card.** Exposure is metered as a photographer meters: a
  white card where the model stands, on the floor, `PHOTO_EV` (0.33) stops
  over the paper's own light.
- **Framing, lens and figures** fitted to each photograph
  (`tools/photoreal/shots.json`). In the bench copies, 6660's driver is
  seated in the cab and 6657's pilot, who stood beside the copter, is
  taken out. The judge still names 6657's empty cockpit: its picture's
  pilot sits inside, which the OMR file does not have.

**The same-day before.** photoreal1's renderer with the staging matched,
drawn from a locked worktree (4b3250dbf), judged three times. The rounds
agree within 0.002:

| Round | Close-ups (12) | Sets (8) | All (20) |
|---|---|---|---|
| before1 | 12 found, sure 0.917 | 7, 0.815 | 19, 0.877 |
| before2 | 12, 0.914 | 7, 0.823 | 19, 0.878 |
| before3 | 12, 0.915 | 7, 0.825 | 19, 0.879 |

**How colour is measured.** Each close-up has a box on its lit faces in
the photograph and the same face in the render (`faces` in shots.json,
drawn before any fitting). Each box's colour is the mean CIELAB (D65) of
its pixels with the lightest and darkest fifths dropped. The distance is
CIEDE2000. `python3 tools/bench/photoreal.py colour TAG` writes the table.

**What the measure found.** Three faults, each fixed at its root:
- **A white backdrop's model was drawn a stop too light.** Inverting the
  curve at 1.0 never stopped below the top in floating point
  (1.055 − 0.055), so the search ran on to twice white.
- **A low camera metered the wall.** The card was read from everything
  that was not the model, which for the red slope (13° up) was mostly the
  sweep's rise. That is lit less than the floor, so the model came out
  twice as light as the card. The card's picture now leaves the rise
  black (`path_tracer.glsl`), and only the floor is read.
- **The plastic was dull.** LDraw's colours, kept exactly as the file
  says, came out duller and darker than a camera draws the same parts.

**The camera, fitted.** The probe's `--raw` writes each picture's light
before any exposure or curve. A camera was fitted to the tent close-ups'
faces from that light, so each try costs no render:
- saturation in linear light, as a camera's colour matrix gives it
  (`PHOTO_LINEAR_SATURATION` 1.6);
- `camera_curve`: linear to 0.6, then a shoulder reaching white at 2.5
  times white, so a lit red keeps its shading. A narrow shoulder clipped
  the red slope to flat pure red. Since round 66 (5bo) the shoulder bends
  a colour's brightest and dimmest channels and keeps its hue; bent one
  channel at a time, a lit yellow turned lemon;
- no contrast or saturation after the curve: contrast round 0.5 capped
  white at 0.91, and the paper's goal ran off the top again.
- A full 3x3 matrix fitted no better. It turned LDraw yellow orange, so
  it was not used.

**ΔE2000 on each close-up's faces** (main faces carry the bar of 5):

| Shot | Face | Before | After |
|---|---|---|---|
| black 2x4 (room) | top, main | 39.3 | 38.3 |
| | long side | 14.3 | 15.3 |
| red 2x4 slope (tent) | slope, main | 14.9 | **1.9** |
| | end | 11.8 | 21.3 |
| grey 1x3 (tabletop) | long side, main | 26.5 | 18.3 |
| clear round 1x1 (cut-out) | body, main | 32.9 | 48.2 |
| three 2x2s (tent) | green top, main | 8.2 | **4.2** |
| | red top, main | 13.7 | **3.1** |
| | blue top, main | 7.1 | **3.5** |
| green plate (room) | top, main | 13.4 | 23.6 |

Read plainly:
- **Every tent face is under 5**, on two photographs from two cameras.
- **The room and cut-out photographs are not.** In each, the face is lit
  by a light we do not have:
  - the black 2x4's top mirrors a bright window (L* 62 on black plastic);
  - the grey 1x3's long side is in a lamp's deep shade (L* 13);
  - the green plate's top carries a sheen;
  - the clear brick was cut out from a dark surround, so it shows dark
    teal where ours, in front of white paper, shows light.
- None of the three HDRIs at any of eight turns brought them within 10:
  `--turns=… --lighting=…` sweeps, in the unit's scratch.
- **The red slope's shaded end is 21 off.** The photograph's end is a
  sixth of its lit face's light; the tent's fill leaves ours at half.

**Renderer tells, in the brief's order.**
- **The logo's true outline.** Letters 0.2 LDU high, strokes 0.6 wide
  (a fifth of the letter height, as the real logo's), flat on top with
  steep flanks. Strokes a whole LDU wide were read as "LE¢O".
- **Clear parts absorb by thickness (Beer–Lambert).** The colour is lost
  over `GLASS_DEPTH`, 8 LDU, along the path inside, in place of a tint at
  each face. A pane seen through both faces is no longer squared. (5am
  tried a dye band in place of one exponential a channel; judged worse.)
- **A soft area light without a crescent in the studs**: the tent's key.
- **Variety without fireflies.** Each stud's logo is turned, offset,
  deepened and softened a hair by its own hash. A third of the studs
  carry a gate dimple.
- **Edges.** A rounding drawn on a flat face turns its normal right round
  to the next face. At the model's outline that half faced away from the
  eye: lit by nothing and reflecting nothing, it drew two pixels of black
  down every silhouette. The judge named it on the black 2x4 in every
  round until it was fixed.
  - A rounding now faces the eye at least as its face does at a glance
    (0.25), and its paths leave by the rounded normal.
  - The outline shows a soft highlight instead, as the photograph's does.
  - The last round named no outline.
- **The slope's grain**: finer than photoreal1's, as shallow. A deeper,
  coarser grain was read as "blotchy procedural noise": the denoise
  takes its glints for sampling grain.
- **Not done: the denoise guided by albedo and normal.** It is the
  grain's real fix, and the clear brick's "smeared edges".

**The judge** (claude-opus-5-5, the same prompt, both orders, 20 trials):

| Round | Code | Close-ups (12) | Sets (8) | All (20) |
|---|---|---|---|---|
| before, three rounds | photoreal1's renderer, staged (4b3250dbf) | 12, 0.914 to 0.917 | 7, 0.815 to 0.825 | 19, 0.877 to 0.879 |
| after1 | camera, tent key, Beer–Lambert (da72622af) | 12, 0.913 | 8, 0.843 | 20, 0.885 |
| after2 | + legible logo, fine grain, gate dimples (aa773ad1b) | 12, 0.902 | 6, 0.811 | 18, 0.865 |
| **after3** | + no black outline (2b0e8db15) | **12, 0.908** | **7, 0.820** | **19, 0.872** |

- **The bar was not met.** It was the photograph found 16 times or fewer
  in 20, or a mean confidence of 0.80 or less.
- **The judge cannot tell after from before.** The three after-rounds
  found it 18 to 20 times, sure 0.865 to 0.885, mean 0.874. The before's
  three rounds were 19 times, 0.877 to 0.879.
- Set 6512 is a coin toss in every round (55 to 60), taken for the
  photograph in one order or both. Every close-up was found, in both
  orders, in every round.
- **What it names** (tells a round, before1 against after2):
  - clean, no wear: 28 against 30;
  - uniform: 34 against 29;
  - backdrop: 18 against 15;
  - noise: 15 against 10;
  - edges: 16 against 14;
  - saturated: 4 against 9.
- "Oversaturated" is new, said of reds and greens whose mean colour is
  within 5 of the photograph's. It is the flatness of a saturated face
  with no wear on it, not its colour.

**Time.** The car at Best, Product, 1280x720, 256 samples: 1.99, 2.01 and
2.33 s, against the before's 1.20 to 1.64 s the same day (the bar is
8.4 s). The white card's metering and the tent's key cost the difference.

**Pictures.** `bench/results/photoreal2-2026-11-21/side_by_side/` has one
row per shot: the photograph, photoreal1's renderer staged, and
photoreal2. The colour tables are `colour_before.json` and
`colour_after.json`; every verdict is in `judge_<round>.json`.

**What is left, in order:**
1. **Wear and variety on the plastic.** This is the judge's first tell in
   every round: scuffs, dust and mould marks it does not read as
   procedural, and a face's tone varying across it.
2. **The denoise guided by albedo and normal**, so a grain's glints and a
   clear part's edges survive it.
3. **The room photographs' light.** Their lights cannot be matched with
   the three HDRIs we have. A light placed per shot (a lamp, a window
   panel) would let the black 2x4's top mirror a window, as its
   photograph does.
4. **The backdrops' texture** (leather, stone, desk): R5's lifestyle
   scenes. They are the judge's third tell.
5. **A clear part's photograph needs its surround.** The cut-out's dark
   teal cannot be reached in front of white paper.

## 5g. Gloss that mirrors the lights, colour fitted per colour (photoreal3)

The owner's ask, 2026-11-22: real gloss that reflects the light first, then
form, focus and wear; measure against the photographs and be honest in the
numbers.

**Measured first.** `tools/bench/photoreal.py gloss TAG` writes each
close-up's highlight share and peak (pixels over the face's median L* by
10 or more) in boxes on its tops and studs, and its main faces' L* spread,
photograph beside render. On photoreal2's tree the photographs' tops had
highlights the renders did not: the green 2x2 8.0% of its top at +27 L*
against 0.0% at +8; the blue 8.4% at +30 against 0.1% at +10. Two causes:
- **The camera's saturation clipped them.** `PHOTO_LINEAR_SATURATION` 1.6
  pushed a lit red's green and blue below zero and clamped them, so a
  highlight on a red top came out the same red as the face. It is 1.3 now,
  and the colour it gave is in the albedo instead (below).
- **The plastic's gloss was a blur.** Half the coat was a broad lobe of its
  own that smeared every light it mirrored into the face's colour, and the
  tent had nothing for a top to mirror but its walls.

**Gloss** (`src/render/path_tracer.glsl`).
- ABS is one clear skin over its colour: a sharp coat at index 1.55
  (`ABS_F0` 0.0465 face on, Schlick to all of it at a glance), roughness
  0.07. A stud's top is satin (0.3); a hairline scratch roughens the coat
  (0.6), so on a top that mirrors the dark camera it shows as a faint light
  line.
- The tent has two soft boxes behind the model (`TENT_BOX` 8, `tent_box`),
  each 1.2 rad wide from 2 to 38 degrees up, sampled by the lights as the
  panel is. The panel overhead is 60 degrees across (`TENT_TOP` 6).
- A stud leans a hair (up to 0.06 rad, its own), its logo has flanks that
  catch the light, and a moulded face sinks 0.05% towards its middle, so
  each reflection bends a little, as a real part's do.

**Form.** Red, green, blue and black take albedos fitted to the
photographs (`PathTracer.PRODUCT_ALBEDO`): each face's light in the
photograph, uncurved through `camera_curve` and with the camera's
saturation undone, over the render's, times the albedo it was drawn
with. Not a global saturation: each colour is moved only as far as
its own photograph says. A slope's grain is now small round bumps, flat
between, each a glint; the noise of bumps everywhere before veiled the
face pink and read as "procedural noise".

**Focus.** The close-ups that are sharp from front to back in their
photographs are drawn at the f-number that keeps them so at their framing
(`f_stop` in `shots.json`: 64 for the black 2x4 and the slope, 32 for the
grey and the clear round). The denoise is guided by what each pixel first
meets, its normal and its albedo's lightness summed beside the light
(`guide`, binding 10 and resolve binding 2): a neighbour turned another way
or of another albedo is kept apart, so flat faces are cleaned harder
(`PRODUCT_DENOISE` 3 to 5) and a bump, a logo's flank or a clear edge
keeps its edge.

**Wear.** The stud's injection gate is a nub in a ring a millimetre
across on about one stud in three, which the gloss catches as a dot; the
half-millimetre dimple before was too faint for the judge to see. Edge
scuffs were tried and taken out: the judge read them as "dashed
artifacts" along every edge.

**The logo reads across the part.** The black 2x4's photograph shows its
logos running over the brick's width; ours ran down its length, and from
its camera read upside down: "mirrored, garbled lettering" in every round.
It runs along the part's z now. The three 2x2s and the green plate are
turned a quarter in their bench files, so theirs still read as their
photographs' do; the judge has not called a logo mirrored since.

**Rooms.** In a photographed place the backdrop is a table, not paper:
what the model mirrors, or is lit by, past the table's edge is the place's
panorama, where the sweep's rise hid it before. The eye still sees the
backdrop as before; the tent and the studio are untouched. The grey 1x3's
photograph is a room's daylight from its left, not a tent: a sweep of
turns and lights puts it at daylight turned 270. A window panel that the
black 2x4's top would mirror was tried first and made no difference; it
was the sweep's rise that hid it, and with the room now seen it has not
been tried again.

**The judge** (the same model, prompt, 20 trials in both orders). The bar
was found at most 16 of 20 or a mean confidence at most 0.80, against a
same-day before.

| round | what it had | found | sure |
|---|---|---|---|
| before 1, 2, 3 | photoreal2's tree | 20, 18, 20 | 0.881, 0.861, 0.874 |
| a1 | the coat, the albedos, the saturation, focus | 19 | 0.869 |
| a2 | soft boxes, satin studs, stud lean, sink, scuffs | 19 | 0.868 |
| a3 | the guided denoise, the slope's bumps, no scuffs | 19 | 0.868 |
| a4 | the gate, scratches that scatter | 18 | 0.844 |
| a5 | the room past the table, the grey's daylight | 20 | 0.871 |
| a6 | the logo across | 18 | 0.852 |
| a7 | the green plate turned (final) | 18 | 0.859 |

- **The bar is not met.** 18 of 20 at 0.859 is inside the before's own
  spread (18 to 20, 0.861 to 0.881; three rounds 0.020 apart, not within
  the 0.01 asked). Every round since a1 sits from 0.844 to 0.871: nothing
  here moved the judge beyond its noise.
- Every close-up was found in both orders in every round. Every miss in
  every round, before and after, is set 6512 (sure 55 to 62), taken for
  the photograph in one order or both.
- **What it names now:** clean plastic with no dust, wear or yellowing,
  first in nearly every verdict; featureless backdrops; uniform colour; the
  slope's texture as noise; sets sharp from front to back. The logo and
  the gate tells it named are gone; its other tells are not about gloss.

**Gloss and colour, before (photoreal2's tree) and after (a7).** ΔE2000 of
each main face against its photograph:

| shot | face | before | after |
|---|---|---|---|
| three 2x2s | green top | 4.2 | 2.6 |
| three 2x2s | red top | 3.1 | 2.6 |
| three 2x2s | blue top | 3.5 | 0.3 |
| red slope | slope | 1.9 | 1.6 |
| grey 1x3 | long side | 18.3 | 13.1 |
| green plate | top | 23.6 | 19.4 |
| black 2x4 | top | 38.3 | 39.1 |
| clear round | body | 48.2 | 48.0 |

Highlights (share of the box, peak over the face's median L*), photograph,
before, after:

| shot | box | photograph | before | after |
|---|---|---|---|---|
| three 2x2s | green | 8.0%, +27 | 0.0%, +8 | 0.4%, +15 |
| three 2x2s | blue | 8.4%, +30 | 0.1%, +10 | 0.4%, +15 |
| three 2x2s | red | 0.3%, +14 | 0.0%, +4 | 0.0%, +10 |
| red slope | slope | 0.4%, +14 | 0.3%, +4 | 0.3%, +7 |
| black 2x4 | studs and top | 1.2%, +23 | 0.5%, +16 | 0.9%, +24 |
| grey 1x3 | stud and top | 38.5%, +46 | 4.1%, +33 | 4.8%, +32 |
| green plate | studs | 32.7%, +28 | 1.2%, +17 | 7.3%, +21 |

- The tent's faces are all within 5 (they were 4.2 at worst; 2.6 now).
- The highlights' peaks came most of the way to the photographs' (+8 to
  +15 against +27 on the green top); their share did not. A real top's
  highlight is a broad sheen of a window or a softbox over much of it; ours
  are the edges of the soft boxes on the studs and rims.
- The L* spread of a face (a real top's shading across it) is still a
  third to a tenth of the photographs': 1.8 against 7.8 on the green top.
- The black 2x4 (its top a window's reflection at L* 62 against our 18)
  and the clear round (a cut-out on dark teal) are where they were.

**Time.** The car at Best, Product, 1280x720, 256 samples: 2.21, 2.33 and
2.37 s (the bar is 8.4 s; photoreal2's 1.99 to 2.33 s). The window's own
frame is not touched: everything here is in the path tracer's product
look.

**Pictures.** `bench/results/photoreal3-2026-11-22/side_by_side/` has one
row per shot: the photograph, photoreal2's tree, and this. Every verdict is
in `judge_<round>.json`; the colour and gloss tables are
`colour_p2before1.json`, `colour_a7.json`, `gloss_p2before1.json` and
`gloss_a7.json`.

**What is left, in order:**
1. **Wear, dust and age.** The judge's first tell in every verdict of every
   round. Fine dust on a top, a part's tone varying across it, white
   plastic yellowed, as a used brick's are, without reading as point noise.
2. **The backdrops' texture** (leather, stone, desk): R5's lifestyle
   scenes. Every close-up's second tell.
3. **A top's broad sheen and its shading across it.** A softbox seen in a
   top as a large soft gradient, not only on the rims: the L* spread is a
   third of the photographs'.
4. **The room photographs' light.** With the room now seen past the table,
   a window panel per shot could let the black 2x4's top mirror its window.
5. **A clear part's photograph needs its surround**, as 5f said.

## 5h. One picture at a time, the scenes matched, the judge's tells (photoreal4)

The owner's ask, 2026-11-22, continued: the bricks in a render should look
like real LEGO® bricks, judged blind beside real photographs.

**A measure that can see progress.** The paired judge (5e) found the
photograph 18 to 20 times in 20 in every round of 5f and 5g while the
pictures visibly improved: shown two pictures, it keys on any difference
between them, staging as much as rendering. `photoreal.py solo` shows
every photograph and every render alone, shuffled into one pool in a
random order, and asks "a photograph of real LEGO bricks, or a computer
render?" with the chance it gives a photograph and why (`SOLO_PROMPT_VERSION`
1; the paired prompt is unchanged). It reports the photographs and each
tree's renders apart, close-ups and sets apart, per round, and the spread
of the rounds. `photoreal.py tally` groups the tells either judge names.
- **It is stable**: three rounds of two trials each move a tree's mean by
  0.01 at most.
- **It did not separate photoreal2 from photoreal3** (the same day, three
  rounds each): photoreal2's renders 0.119 to 0.129, photoreal3's 0.117 to
  0.122, none called a photograph; the photographs 0.807 to 0.812. Both
  trees' renders read as renders alone; 5g's gloss moved neither judge.
- **Set 6512's picture is itself a render.** Alone, the judge gives it
  0.05, as low as our renders, and every paired miss of 5e to 5g was it.
  It is marked `photo_is_render` in `shots.json` and counted apart from the
  photographs ("reference render"); the paired judge still shows it, so its
  two trials are found in no round.

**Scenes that differ only in the rendering.** A set's camera is fitted to
its photograph's outline, not by eye: `photoreal.py masks` floods each
photograph from its border to its parts' outline (a soft shadow is
backdrop; `mask.far` where a shadow is darker), and `photoreal_probe
--fit` renders the outline alone at a quarter size and moves yaw, pitch,
roll, zoom, shift and focal length while the overlap (intersection over
union) grows, halving its steps. The fitted camera is in `shots.json`.

| shot | what differed from the photograph | what changed | outline overlap before, after |
|---|---|---|---|
| set 6512 | camera by eye; the model's own file absent | its own `set_6512.mpd`, camera fitted, `mask.far` 130 | 0.62, 0.85 |
| set 6532 | camera by eye; the tractor straight on its trailer joint; the driver turned | `set_6532.mpd`: the tractor turned 20 degrees on its joint, the driver seated and facing as photographed; camera fitted | 0.72, 0.87 |
| set 6657 | the pilot stood beside the copter, out of the photograph | the pilot seated in the cockpit facing the camera, as photographed; camera fitted | 0.58, 0.89 |
| set 6660 | the cab's glass a darker blue; the driver's arms down | glass trans light blue (43, from 41); arms forward 35 degrees; camera fitted | 0.64, 0.82 |

The prints were already the photographs' (5f). 6660's overlap stops at
0.82 because its photograph's white B-pillar meets its white paper, and
the flood takes the pillar as backdrop. Matching the scenes did not move
the solo judge on the sets (0.045 before, 0.048 after): it never named the
staging alone, only beside the photograph.

**The judge's tells, biggest first.** Each was measured by the solo judge
on the renders alone (one round of three trials, all on, then each taken
away with `photoreal_probe --without=KEY`); kept only where a measure
moved.

| tell | what it is | renders' mean, on | without it | kept as |
|---|---|---|---|---|
| a lens's softness | the camera's own blur: each pixel blended with its eight neighbours | 0.270 | 0.157 | on in the product look (`PRODUCT_SOFTNESS` 0.6) |
| parts never quite square | each part turned and lifted a hair, its own (`_seated`) | 0.270 | 0.186 | on (`PRODUCT_SEATING` 1.0; sets 2.5) |
| dust | a film on tops that face up, and motes | 0.270 | 0.238 | on (`PRODUCT_DUST` 0.3) |
| the backdrop's paper | broad unevenness and fibre in the sweep and the shadow catcher | 0.155 | 0.139 | per shot only (`paper`) |
| the camera | sensor grain matched to each photograph's measured noise, fall-off, fringes | 0.155 | 0.137 | per shot only (`grain`, `vignette`, `aberration`) |
| age | whites yellowed, colours dulled, gloss worn in patches | 0.155 | 0.159 | per shot only (`age`): it moved the whites' colour, not the judge |

- **Age** moved the measure it was for: the pale parts' b* (a white's
  yellow) inside each set's outline, photograph against render, 6532 10.3
  against 1.0 before and 7.8 after; 6660 10.1 against 0.0 and 8.4. It did
  not move the solo judge (0.159 without, 0.155 with). It is a shot's
  setting, off in the app.
- **The camera** settings match each photograph's own (sensor noise from
  `photoreal.py camera`, Immerkær's estimate over its non-white pixels):
  the app has no photograph to match, so they are off there.
- Glass scratches and the worn gloss ride on age; neither changes a part
  with `age` 0.

**Tried and taken out.**
- **Each part's own tone and broad swirls** across a face (older parts
  differ by batch; flow lines): renders 0.245 against 0.252 beside them,
  paired 19 of 20 at 0.839. It moved nothing.
- **The sun fade** ("a few parts faded much more than the rest"): it was
  never measured alone, and in a close-up of one part which way its number
  fell decided the shot: the red slope went to ΔE2000 5.7 from its
  photograph, past the tent's 5.

**Each part is one number.** A part with a print or a window is drawn in
one batch per surface (a printed head in two, a torso in four), and the
tracer numbered each batch's instance on its own: seating moved a print
apart from its part, and each surface wore its own way. The number is now
the part's place (`PathTracer._part_key`), the same for all its surfaces,
checked on a printed head, a torso and a window drawn in a window.

**A sticker rides on its part** (stickerbest, 2026-12-31). A sticker is a
part of its own, a film 0.25 LDU thick laid flush on a face, so it had a
place of its own and was seated its own way: up to about half an LDU from
its part at seating 1, more played with, and its part's face came through
it. Whole stickers vanished from Best at some places in a picture (a
lineup's apron dress at x 280, not at x 300; 14% of the films' pixels at
seating 1 and 40% at 2.5 in `sticker_best_probe`). `PathTracer.riders` seats
a film with what it lies on (`Stickers.lies_on`, as the build check and the
booklet say), and parts one film lies across as one, as a sticker across
two tiles holds them in line; the raster's played-with stage the same. A
model with no sticker is staged exactly as before.

**Best draws a print's picture** (stickerbest, the same night). The tracer
read a part's points, normals and corners, never where a print's picture
lies on them, so every print made in the app and every person's sticker
came out as blank plastic in Best and on the desktop share card. A printed
surface's shape now keeps its texture coordinates (rounded with it), every
picture in the set is laid side by side in one atlas, read from its file's
bytes (a picture read back off the card waits for the frame, and on the web
it is not there), and the closest hit says where in the atlas it hit, kept
inside its own picture; the raygen lays the ink over the plastic by its
cover, in linear light, as the window does, and wears it with the plastic.
Clear plastic is printed on in neither. The browser's Best is the same
shader: it reads the shapes' numbers after the instances' and the places
after the normals, as `page_tracer.js` packs them, because a fragment shader
gets 16 textures on many cards and the tracer's own were 16. A model with no
print traces exactly as before (`print_best_probe`).

**The judges** (the same day; the solo three rounds of two trials, with the
photographs; f3 the final renders):

| | solo: renders called a photograph | solo: mean chance, per round | paired: found | paired: sure |
|---|---|---|---|---|
| photographs | 54 of 54 | 0.893 to 0.899 | | |
| photoreal3 (a7) | 0 of 60 | 0.116 to 0.137 | 18 of 20 (5g) | 0.859 (5g) |
| photoreal4 (f3) | 7 of 60 | 0.209 to 0.237 | 18 of 20 | 0.824 |

- **The solo bar is met.** Photoreal4's lowest round (0.209) is above
  photoreal3's highest (0.137); the rounds spread 0.021 and 0.028.
  Photoreal4's renders are called a photograph 7 times in 60, photoreal3's
  never.
- The gain is in the close-ups (0.165 to 0.285): the green plate 0.33 to
  0.71 (called a photograph 6 of 6), the 2x2s 0.12 to 0.33, the slope 0.24
  to 0.38. The sets rose a little (0.064 to 0.120: 6532 0.07 to 0.14, 6657
  0.10 to 0.14, 6660 0.04 to 0.16) and none is called a photograph.
- **One shot's number is a lottery.** f1, with each part numbered by its
  instance, had the black 2x4 at 0.78 (6 of 6 called a photograph: "small
  dust specks, fine scratches, tiny nicks"); f3, the same code with the
  parts numbered by place, has it at 0.09. Where the specks and scratches
  fall decided it. f1's renders came to 0.259 to 0.265 in all, f2's (with
  the fade) 0.215 to 0.233: a tree's mean over ten shots holds, a shot's
  does not.
- **The paired bar is not met**: 18 of 20 (both misses set 6512, a render
  beside a render) at 0.824, against at most 16 or 0.80. Beside its
  photograph every other shot is still found, sure 0.62 to 0.95; the
  three 2x2s fell most (0.83 to 0.70).
- **What both still name:** no wear (79 of the solo's render tells for
  photoreal4), uniform plastic across parts and faces (76), logos and
  studs (32) and the backdrop (30).

**Colour, gloss and time.** The tent's faces against their photographs:
green top 2.5, red top 2.9, blue top 0.8, the slope 1.8 (all within 5;
5g's 2.6, 2.6, 0.3, 1.6). The sets' whites (b* of their pale parts inside
the photograph's outline): 6532 7.8 against the photograph's 10.3 (a7
1.0), 6660 8.4 against 10.1 (a7 0.0); 6657 4.7 against 14.3. Highlights
and L* spreads are where 5g left them (the green top's spread 2.8 against
7.8). The car at Best, Product, 1280x720, 256 samples: 2.48, 2.53 and
2.55 s (the bar is 8.4 s).

**Pictures.** `bench/results/photoreal4-2026-11-22/side_by_side/`: one row
per shot, the photograph, photoreal3 (a7) and this (f3). The verdicts are
`solo_p2p3.json`, `solo_p3p4_f3.json` and `judge_f3.json` (f1 and f2 beside
them).

**What is left, in order:**
1. **Uniformity across a set's parts.** Real parts of one colour differ a
   little from each other in tone and gloss, by batch and by age; ours are
   one material. The first tell in the sets.
2. **The close-ups' backdrops** (leather, stone, desk), as 5g said.
3. **A top's broad sheen** and its shading across it (L* spread a third of
   the photographs').
4. **The paired judge** will find any staging left: 6660's B-pillar, the
   minifigs' printing on a small face, and 6512, which no render can pass.

## 5i. The judge's tells, one change at a time (photoreal5)

The owner's ask, 2026-11-22, continued. Each of the judge's tells got one
change, committed alone. A locked snapshot of the tree after each change
was drawn (`photoreal_probe`, 256 samples, seed 1), and all of them were
judged in one pool with photoreal4's final (f3) and the photographs: the
solo judge, three rounds of two trials (`solo_p5w1.json`). A change stayed
only if the tree's mean over all ten shots rose over the tree before it.

| tree | the change | solo, per round | close-ups | sets | called a photograph | kept |
|---|---|---|---|---|---|---|
| f3 | photoreal4's final, judged again today | 0.246 0.227 0.236 | 0.29-0.33 | 0.12-0.13 | 11 of 60 | |
| s1 | stud logos: tall, narrow letters slanted a fifth, as a real stud's; a half-millimetre gate | 0.242 0.245 0.227 | 0.30-0.32 | 0.11-0.13 | 8 of 60 | yes |
| s2 | a part resting on the floor is turned only about the vertical, never lifted | 0.231 0.215 0.230 | 0.29-0.31 | 0.11-0.12 | 5 of 60 | no |
| s3 | a dark hairline under each part: its sides' lowest 0.6 LDU darkened, their gloss gone | 0.240 0.257 0.255 | 0.32-0.34 | 0.12-0.14 | 11 of 60 | yes |
| s4 | the close-ups' surfaces: leather under the black 2x4, a stone counter under the green plate | 0.164 0.153 0.161 | 0.17-0.19 | 0.12-0.13 | 0 of 60 | no |
| s5 | wear with a shot's age: wider scratches over more of a part, edges rubbed matt | 0.174 0.165 0.179 | 0.18-0.20 | 0.13-0.14 | 1 of 60 | yes |
| s6 | an edge's rounding varies along it, 0.3 to 0.9 LDU | 0.155 0.157 0.164 | 0.16-0.17 | 0.14-0.16 | 0 of 60 | no |
| s7 | a matte desk's specks and smudges under the grey 1x3 | 0.222 0.234 0.241 | 0.28-0.30 | 0.13-0.15 | 9 of 60 | yes |

The photographs: 0.901 to 0.914, 54 of 54.

- **The logos.** Verdicts that called our logos mirrored or garbled fell
  from 11 (f3) to 4 (s1); the black 2x4's, upside down to the camera as in
  its photograph, is still read as "mirrored" (6 in s7). The tree's mean
  did not move (0.236 against 0.238), and the logo was kept for its tell.
- **Contact** cut "floating" from 17 verdicts to 13 but the tree fell
  (0.225 against 0.238), and was taken out.
- **Seams** rose 0.026 and were kept.
- **Leather and stone** were the largest fall: every verdict on the black
  called its floor a "procedural Voronoi" texture, and the plate's counter
  "flat procedural speckle" (the black 0.70 to 0.04, the plate 0.62 to
  0.26). Both were taken out. Our black's glossy sides mirrored the
  pattern, a second tell.
- **The desk** under the grey 1x3 took it from 0.10 to 0.68, and its
  "blotchy denoiser" mottle and "diagonal shadow wedge" left the verdicts:
  they were the paper's fine fibre mirrored in its glossy faces. The desk
  has no fine grain. Other shots on paper may gain from the same, untried.
- **Edges** with a rounding that varies fell 0.014 in every round, the
  close-ups most, and were taken out.
- **Wear** rose 0.014, the sets 0.01. It rides on a shot's age, which is 0
  in the app, so the app's plastic is unchanged.
- **One shot's number is still a lottery.** The red slope, which neither
  s4 nor s7 touched, went 0.21 to 0.24 at s4 and 0.24 to 0.48 at s7.
  Only changes of 0.05 or more in the tree's mean are clear; s1, s2, s5
  and s6 are inside that.

**The final tree** (logos, seams, wear and the desk; `solo_p5fin.json`,
judged the same day beside f3 and s7):

| | solo, per round | close-ups | sets | called a photograph | paired: found, sure |
|---|---|---|---|---|---|
| photoreal4 (f3) | 0.236 0.232 0.224 | 0.30-0.32 | 0.11-0.13 | 10 of 60 | 18 of 20, 0.824 (5h) |
| photoreal5 | 0.242 0.228 0.212 | 0.27-0.31 | 0.13-0.15 | 8 of 60 | 18 of 20, 0.831 |

- **The bars are not met.** The trees are not separated: the close-ups'
  lowest round (0.269) is under photoreal4's highest (0.310), the sets'
  (0.128) a hair under it (0.129). The paired judge's two misses are
  still only set 6512.
- Without the contact change the red slope fell to 0.18 (0.58 in s7), and
  verdicts naming no contact shadow or a floating part rose from 22 to
  29. Contact is the first tell to try again, judged on more than one
  draw of each tree.
- The tent's faces are where they were: 2.5, 2.9, 0.8, the slope 1.8.

**The car at Best** (Product, 1280x720, 256 samples), each snapshot's
median: 2.46, 2.53, 2.46, 2.58, 2.49, 2.71 and 2.36 s; the final tree
2.58 s.

**What is left, in order:**
1. **Contact**: "almost no contact shadow" is the commonest tell on the
   close-ups; the hairline under a part on white reads to some verdicts
   as a cut-out's outline.
2. **The black 2x4**: its plastic is a dull blue-grey where the
   photograph's mirrors the room (ΔE2000 39 on its top), and its logo
   reads as mirrored.
3. **Sets show no logo on their studs** at a set's distance; the
   photographs' do.
4. **Speckle**: the grain of 256 samples on dark faces, read as a path
   tracer's.
5. **Colour**: the red slope reads crimson beside its photograph's orange
   red, though its measured face is ΔE2000 1.8.

## 5j. The ceiling: Cycles on the same scenes, and what carries the gap (photoreal6)

The solo judge calls the photographs a photograph at about 0.90 and our
renders at 0.21 to 0.24 (5h, 5i). Two units tuned one tell at a time and
never moved the tree's mean much, against a gap of 0.65. So before building
again, this unit asked two things: how far a production path tracer gets
with the same geometry, and which factor carries the gap.

**The answer.** The renderer does not carry the gap:
- Cycles, with ldr_tools_blender's LEGO materials, drew our own scenes at
  0.19, against our tracer's 0.23.
- A real photograph keeps 0.85 even with its fine surface smoothed away
  (dust, scratches, texture, noise, JPEG).

What both renderers share is the staging: the light, the backdrop and its
shadow, and the exposure. The judge names the backdrop in 74 to 77 of 80
verdicts and the light in 70 to 75, in both renderers alike.

One factor moved the judge well beyond its noise: the camera's processing.
A camera's sharpening and the photograph's own JPEG took the close-ups from
0.29 to 0.40-0.43 in three pools. The sets did not move.

**The bench** (`tools/photoreal/cycles/`, the verify skill's `photoreal
cycles`). It is a tool on this box and never part of the app or its build.
- **Blender 5.2.4 LTS**, in `~/.local/opt/blender-5.2.4-linux-x64` (the
  official build, its sha256 checked). It is not bundled and not installed
  system-wide.
- **ldr_tools_blender 0.5.3** (MIT), in
  `~/.local/opt/ldr_tools_blender-0.5.3`. It needs Blender 5.1 or later.
- **Cycles runs on the CPU.** The RX 6700 XT's HIP needs `/dev/kfd`, which
  belongs to the `render` group, and this user is not in it.
- **One scene for both renderers.** `photoreal_probe -- --cycles` reads
  each shot back from the render it has just drawn. It writes the parts
  where they stood, seated as the tracer seats them, as flat LDraw. It
  writes the camera, lens, tent or place, key, sweep and the exposure the
  white card metered as JSON. `--draw=N` draws a tree again with the
  tracer's seed N.
- **`render.py`** imports the parts through ldr_tools_blender with its own
  materials: Cycles' subsurface (Burley), smudged gloss, a bevel, logo
  studs, 48-sided round primitives and a hair of gap between parts.
  - Colour: each colour takes the albedo our tracer draws it with, so the
    plastic is the same. ldr_tools' own table drew the black brick slate
    blue, because it uses #1B2A34 straight from LDConfig.
  - Light: the tracer's own tent formula as an environment, with its key
    as a sun of the same size and strength, or the same HDRI turned as the
    tracer turns it.
  - The sweep is a shadow catcher.
  - Sampling: 256 samples, adaptive at 0.01, with OpenImageDenoise.
    The brief asked for 1024. At the box's load of 50 to 140, a 1024-sample
    tree took over five hours, so the trees were drawn at 256. Our own
    tracer at 4096 samples scored as at 256 (below), so noise is not what
    the judge reads.
- **`finish.py`** draws the backdrop as the tracer's catcher draws it. Then
  it gives the picture the tracer's own finish: softness, the same
  exposure, vignette, linear saturation, camera_curve, sRGB and grain. So
  the two pictures differ only in how the light was drawn.
- **The photograph side** (`photo_trees.py`): each
  photograph as the judge is shown it, judged as a tree of its own. It is
  judged once as it is, as a control, and once through a 5-pixel median,
  which takes out what a render lacks and keeps the shapes, light and
  framing.

**The pools.** Each tree was drawn twice (seeds 1 and 2). Each was judged
solo (2 rounds of 2 trials a draw, so 80 verdicts a tree) in a pool with the
ten photographs, as `solo_<pool>.json` and `table_<pool>.md` in
`bench/results/photoreal6-2026-11-22/`. photoreal5's final tree (p5) is in
every pool. Across five pools it scored 0.227, 0.238, 0.226, 0.220 and
0.227, so the judge's noise on a two-draw tree is about ±0.01. Its
close-ups are 0.28 to 0.31 and its sets 0.13 to 0.14.

| tree | what differs from p5 | pool | mean | close-ups, per round | sets, per round | called a photograph |
|---|---|---|---|---|---|---|
| photographs | | p6main | 0.912 | 0.908 0.906 | 0.922 0.923 | 36 of 36 |
| p5 | photoreal5's final, our tracer, 256 samples | p6main | 0.227 | 0.302 0.273 | 0.139 0.136 | 10 of 80 |
| **cy** (the ceiling) | Cycles with ldr_tools' materials | p6main | **0.192** | 0.192 0.183 | 0.189 0.206 | 8 of 80 |
| p5clean | 4096 samples | p6main | 0.217 | 0.275 0.271 | 0.129 0.141 | 10 of 80 |
| p5camera | a camera's sharpening, then the photograph's JPEG | p6main | 0.295 | 0.427 0.400 | 0.119 0.114 | 19 of 80 |
| cycamera | cy, the same | p6main | 0.252 | 0.276 0.273 | 0.230 0.206 | 18 of 80 |
| p5camera | the same, again | p6camera | 0.293 | 0.404 0.406 | 0.128 0.124 | 20 of 80 |
| p5camera | the same, again | p6camparts | 0.264 | 0.360 0.367 | 0.110 0.119 | 14 of 80 |
| p5jpeg | the JPEG alone | p6camparts | 0.250 | 0.358 0.318 | 0.121 0.114 | 14 of 80 |
| p5sharp | the sharpening alone | p6camparts | 0.228 | 0.274 0.310 | 0.130 0.134 | 10 of 80 |
| photoasis | a photograph, judged as a tree (control) | p6photo | 0.818 | 0.891 0.905 | 0.696 0.699 | 36 of 40 |
| photosoft | the photograph through a 5-pixel median | p6photo | 0.768 | 0.844 0.848 | 0.650 0.655 | 36 of 40 |
| cy | the ceiling, again | p6sss1 | 0.171 | 0.184 0.184 | 0.153 0.147 | 4 of 80 |
| cynosss | Cycles with no subsurface (first draw) | p6sss1 | 0.157 | 0.206 0.178 | 0.100 0.109 | 3 of 40 |
| cy | the ceiling, again | p6geom | 0.172 | 0.180 0.183 | 0.154 0.160 | 5 of 80 |
| cyplaingeom | Cycles with plain studs, 16-sided primitives, no gap | p6geom | 0.119 | 0.120 0.108 | 0.125 0.127 | 0 of 80 |

The photograph side's sets include 6512, whose "photograph" is itself a
render (0.05). Without it, the three photographed sets are 0.92 as they
are and 0.86 smoothed.

**The factors, ranked** (each against p5 in its own pool):
1. **The camera's processing, +0.07** (+0.066, +0.026, +0.068 in three
   pools; Cycles +0.060). It all comes from the close-ups (+0.13, +0.05,
   +0.13); the sets lose 0.02. Neither half alone does it: the JPEG alone
   gives +0.01 and the sharpening alone -0.01. The judge reads "sharpening
   halos and JPEG blockiness" as a phone's picture.
2. **The fine surface, 0.05 of a photograph.** A photograph with its dust,
   scratches, plastic texture, sensor noise and JPEG blocks smoothed away
   drops from 0.90 to 0.85 (close-ups) and from 0.92 to 0.86 (sets). The
   judge names wear in 79 or 80 of every 80 render verdicts. Yet wear is
   not what makes a photograph a photograph: it is only the easiest
   difference to put into words.
3. **The renderer, -0.035.** Cycles scored under ours:
   - It gained on the sets (0.19-0.21 against 0.14), where its logo studs
     and rounder primitives show. 6660 rose from 0.17 to 0.46.
   - It lost on the close-ups, where its shadow catcher lost the contact
     shadow. "Floating" or no contact shadow is named in 48 of its 80
     verdicts, against 19 of ours. The grey 1x3's sky gave a blue shadow,
     which the judge read as a "blue-tinted shadow polygon".
   - Its logo tells were fewer (25 against 33) and its seam tells fewer
     (27 against 42).
4. **Noise, none.** 4096 samples scored 0.217 against 256's 0.227.
5. **Geometry, +0.05 inside Cycles.** Without its logo studs, 48-sided
   primitives and gap, Cycles fell from 0.172 to 0.119: close-ups by 0.07
   and sets by 0.03. Its logo tells rose from 22 to 58 of 80. Our tracer's
   bump-drawn logos are named in 33 to 40 of 80. So real logo geometry is
   the second lever, after the light.
6. **The plastic lit from inside, none.** Cycles without its subsurface
   scored 0.157 against its own 0.171 in one pool, on its first draw (the
   second was queued). The close-ups gained 0.01 and the sets lost 0.05,
   which is about the noise on a set mean.

Both Cycles swaps only rank what is inside a ceiling that is itself under
ours.

**What lies outside the renderer.** Both renderers stand at about 0.2 on
the same staging. A photograph keeps 0.85 without its fine surface. So the
gap is in what both were given:
- the light: the tent formula and its key, or the HDRI turned;
- the backdrop: a seamless sweep and its catcher's soft shadow;
- the exposure and tone.

The judge's tells after wear are exactly these. It names the backdrop in
74 to 77 of 80 verdicts ("featureless", "seamless", "idealised soft
shadow") and the light in 70 to 75 ("even studio lighting", "no real
falloff"), in both renderers alike. The brief's light factor, an HDRI
fitted per photograph, is the next measure. This unit did not draw it.

**The ceiling is under the bar.** Cycles itself scores 0.19, under
photoreal5's own trees. So no renderer swap meets photoreal5's bars:
- the close-ups' and sets' lowest rounds above photoreal5's highest;
- 15 of 60 called a photograph;
- logo tells under 5 of 60.

**Step 3: the camera's processing, built into our renderer.** The
product look's camera gets two settings of its own, as it has grain and
vignette (RenderSettings `sharpen`, `jpeg`):
- `sharpen` is an unsharp mask after the curve, in the resolve shader: a
  Gaussian 1.2 pixels wide over the samples' own mean, with a two-level
  threshold.
- `jpeg` sends the finished picture through Godot's JPEG at that quality
  and back (StudioRender._through_jpeg), on a worker.

Both are on Best only. Compatibility gets neither, because its picture
never passes the tracer's resolve. The Product look's own values are none
(PRODUCT_SHARPEN, PRODUCT_JPEG 0), so a render outside the bench is
unchanged and the car's time is untouched. Whether the Product look should
process its pictures by default is the owner's call: it would put a JPEG's
blocks into every Best picture.

The first draw put each shot through its photograph's own processing:
sharpen 0.6, then JPEG 90 for the close-ups and 75 for the sets (6512 none).
Drawn twice from p6snap2 and judged beside p5 and the same processing
applied afterwards (`table_p6step3.md`):

| tree | mean | close-ups, per round | sets, per round | called a photograph |
|---|---|---|---|---|
| p5 | 0.227 | 0.284 0.293 | 0.131 0.138 | 9 of 80 |
| p5built (the processing, drawn by our renderer) | 0.260 | 0.367 0.359 | 0.107 0.104 | 16 of 80 |
| p5camera (the same, applied afterwards) | 0.253 | 0.334 0.347 | 0.125 0.116 | 12 of 80 |

Built in, the processing does what it did as a pass afterwards. The
close-ups rose by 0.07, and their lowest round (0.359) is above
photoreal5's highest (0.31). The sets fell by 0.03, as they did in every
pool. So it is kept only where it moved: the close-ups' shots carry it, and
the sets' have none (`shots.json`).

Judged again as kept, two draws from p6snap2 (`table_p6final.md`):

| tree | mean | close-ups, per round | sets, per round | called a photograph |
|---|---|---|---|---|
| p5 | 0.229 | 0.264 0.310 | 0.136 0.149 | 8 of 80 |
| p5kept | 0.265 | 0.354 0.370 | 0.117 0.121 | 15 of 80 |

Some checks on what was kept:
- **Unprocessed shots are untouched.** p5kept's set pictures are
  pixel-identical to p5's. So with no processing asked for, the code and
  the pre261 merge draw exactly what photoreal5 drew.
- **The judge's noise.** Those identical set pictures still scored 0.142
  in one tree and 0.119 in the other. So the judge's noise on a set mean
  is about 0.02. The sets' falls with the processing (0.02 to 0.03) are
  at that noise: no gain, rather than a loss.
- **Against photoreal5's bars:**

| bar | photoreal6 (kept) | met |
|---|---|---|
| close-ups' lowest round above photoreal5's highest (0.31) | 0.354 | yes |
| sets' lowest round above photoreal5's highest (0.15) | 0.117 (pictures unchanged) | no |
| at least 15 of 60 called a photograph | 15 of 80 (11 of 60) | no |
| logo tell under 5 of 60 | 36 of 80 | no |
| paired judge at most 16 of 20, or sure at most 0.80 | 19 of 20, 0.836 (p6cam_d1) | no |
| tent faces within ΔE2000 5 | green 2.5, red 3.0, blue 0.8, slope 2.0 | yes |
| the car at Best no slower than 2.9 s | 2.70 and 3.02 s, against photoreal5's 3.10 and 3.15 at the same moments | yes, against photoreal5 at the same load |
| the model unchanged | no processing by default; unprocessed pictures pixel-identical | yes |

**The car.** It asks for no processing, so its time cannot move. Timed in
turn at load 57 to 77, as the probe's median of three:
- before (p6snap1, photoreal5's code): 3.10, then 3.15 s;
- after (p6snap2): 2.70, then 3.02 s.

At that load photoreal5's own code is over 2.9 s too.

**The probes**, from p6snap2, all passed: photoreal (11), product_render
(18), pathtrace (20), lights (102), render (41), edges (25), lineart (36)
and motions_render (33). `tools/check.sh --lists`, `site_lang --check`
and `featuremap check` passed. ci_gate's suite failed only on the docs
site's list, which now names the Cycles bench as internal. pre261 moved by
95 commits after p6snap2, so it was merged again (7bcbdbd60, none of them
touching the tracer or the bench). ci_gate passed on that merge. The eight
probes were queued again on it (p6snap3), with the unit's report.

**Running it.** On 2026-11-22 the box held up to 75 brickworks jobs in
heavy's queue, at load 50 to 140. This unit's runs went through two slot
servers in its scratch, one command file at a time. Each tree's pictures
are in `shots/photoreal/<tag>/` of the snapshot worktrees:
- p6snap1 (10854b3a0) holds p6_d1/d2 (p5), c_d1/d2 (cy), cns/cg (the Cycles
  swaps), p6c (p5clean), p6j/p6s/p6q (camera, sharpening, JPEG), cj
  (cycamera) and photoasis/photosoft.
- p6snap2 (599e7ad87) holds step 3's p6cam_d1/d2.

## 5k. Staged as photographs are: the light, the surface, the camera (photoreal7)

photoreal6 found the gap was the staging, not the renderer: Cycles on the
same scenes scored no better. Its judge's reasons were the backdrop
("featureless", "a CG void") and the light ("no falloff", "evenly lit").
Both come from how a picture was staged. The tent's lights sit at
infinity, and the sweep is a shadow catcher drawn flat at its own colour.

A product photograph's light stands near the model. So photoreal7 builds a
**stage**, a choice the app offers (`RenderSettings.stage`, Render's
Background, `StudioRender.STAGES`). It is not a backdrop tuned to one
shot. Each stage has:
- **A near key.** A soft box near the model, a ball in the tracer
  (`scene.near`), sampled once per bounce with its shadow. Its light falls
  off with the square of the distance and across its face (a cosine
  power, `near_aim.w`). The side nearer it is lighter, and the floor
  darkens away from it. It is turned as the rig's key is, raised
  `STAGE_KEY_RISE` degrees, `STAGE_KEY_FAR` model radii away, and gives
  the middle `STAGE_KEY_SHARE` of the tent's key.
- **A surface lit as any surface is.** It is not a shadow catcher
  (`stage.x`), except **Photographed on white**, which keeps the catcher.
  Paper gets its fibres, a desk its specks. A wooden table, a leather desk
  pad and terrazzo get a photographed tile at its real size: Poly Haven's
  CC0 diffuse maps in `assets/surfaces/`, binding 11, with each one's
  displacement map in alpha. That height tilts the floor's normal
  (`stage_relief`), so leather's pebbles catch the key. Each has its own
  roughness, so wood and terrazzo carry a sheen. A table runs on behind
  the model as far as in front, so its far edge is seen only at the
  horizon, and past it is the room: the lighting's HDRI, or the window's.
- **The camera.** The white card where the model stands is still metered
  for exposure (`_meter_card`, at the 60th percentile on a textured
  stage). Its colour is read too (`_floor_colour`; the card is drawn
  white, so this is the light's colour, not the surface's), for a white
  balance (`balance`, the share of the card's cast taken out). A camera's
  tone curve (`tone`) bends the encoded picture by an S through 0, a half
  and 1, in the resolve (`camera_tone`). Both apply to every photographic
  product picture, staged or not (`PRODUCT_TONE` 0.5, `PRODUCT_BALANCE` 1).

With no stage and tone and balance 0, every new buffer field is zero or one
and no random number is drawn, so a render is pixel-identical to
photoreal6's. Only Best on the desktop draws a stage, a tone curve or a
white balance. Compatibility and the web draw a stage's colour alone, and
the web export leaves `assets/surfaces/` out.

**What the judge said.** Seven trees, two draws each, judged solo (two
rounds of two trials, the photographs in the pool) in three runs, each run
with photoreal6's kept tree (p6) beside them:

- **A**: the stages (paper, desk, leather, white) with each shot's own
  fitted key.
- **B**: A with the camera (tone 0.5, balance 1).
- **C**: B with the camera's finish (sharpen 0.6, JPEG 90) on the sets too.
- **D**: photoreal6's staging with the tone curve alone.
- **E**: photoreal6's staging with the tone curve and white balance.
- **F**: E with LDraw's raised logo (`p/logo5.dat`) baked into a height map
  in place of the drawn strokes (4076cfbd9, taken out at c16955560).

| run | tree | close-ups, per round | sets, per round | called a photograph |
|---|---|---|---|---|
| 1 | p6 | 0.363 0.323 | 0.131 0.136 | 13 of 80 |
| 1 | A | 0.326 0.323 | 0.131 0.133 | 12 of 80 |
| 1 | B | 0.366 0.355 | 0.121 0.118 | 16 of 80 |
| 1 | C | 0.395 0.365 | 0.116 0.119 | 18 of 80 |
| 2 | p6 | 0.340 0.310 | 0.141 0.144 | 11 of 80 |
| 2 | B | 0.368 0.375 | 0.123 0.131 | 16 of 80 |
| 2 | D | 0.341 0.335 | 0.151 0.147 | 15 of 80 |
| 2 | E | 0.344 0.379 | 0.136 0.161 | 15 of 80 |
| 3 | p6 | 0.327 0.343 | 0.145 0.134 | 12 of 80 |
| 3 | E | 0.360 0.363 | 0.140 0.158 | 16 of 80 |
| 3 | F | 0.335 0.331 | 0.139 0.156 | 16 of 80 |

- **The judge's noise.** B's and C's close-ups were the same pictures, byte
  for byte, and scored 0.366 and 0.355 in one tree, 0.395 and 0.365 in the
  other. So a close-up round moves about 0.03 by the judge alone.
- **The light and the surface (A) did not gain.** Close-ups fell 0.02 and
  the sets held. Per shot it went both ways: the grey 1x3 on the desk rose
  from 0.31 to 0.47, and the red slope on white fell from 0.47 to 0.23 (the
  judge: "almost no contact shadow, the brick appears to float"). The
  black 2x4 on leather fell from 0.21 to 0.09. On paper the sets drew a
  horizon where the photographs' sweep has none ("a visible floor/backdrop
  horizon line"). So a stage stays a choice and is not the default. The
  bench's shots ask for none. Its key keeps the fitted rule (below).
- **The camera gained, in every run.** The tone curve and white balance
  lifted the close-ups over the same tree without them: B over A by 0.036
  (run 1), E over p6 by 0.037 (run 2) and 0.027 (run 3). In runs 2 and 3,
  E's lowest close-up round is above p6's highest. They cost the sets
  nothing: E's sets are 0.006 and 0.009 above p6's. The red slope rose
  from 0.44 to 0.47 without them to 0.64 to 0.68 with them, in all five
  toned trees. The tone curve alone (D) gained 0.013, within the noise.
  So both are the product look's own (`PRODUCT_TONE` 0.5,
  `PRODUCT_BALANCE` 1). The tent's faces stayed within ΔE2000 2.7 of their
  photographs (E: green 2.7, red 1.6, blue 2.6, the slope 2.1).
- **The camera's finish stays off (step 5).** On the sets (C over B) it
  moved them by 0.002. photoreal6 found no gain on the close-ups either.
  So `PRODUCT_SHARPEN` and `PRODUCT_JPEG` stay 0: no gain, so no default.
- **The logo (step 4) was not the letters' shapes.** LDraw's own raised
  letters, judged beside the same tree with the drawn strokes, scored the
  close-ups 0.025 to 0.03 lower in both rounds. The judge named the logos
  in 44 verdicts of 80 against 40. Its words were the same: "identical on
  every stud", "mirrored", "rotated inconsistently". So the bake was taken
  out. What gives the logo away is that every stud's is the same, and the
  angle it is seen at, not the letters' outlines.

**The fitted key (step 1).** For each shot, the staged key was turned
round the model (8 ways), raised (15, 40, 65 degrees), moved (2.5 or 6
radii) and brightened (half, 1 or 2 times the tent's key): 96 small draws
each, scored against the photograph by `tools/photoreal/fit_light.py`
(the correlation of their logged lightness, blurred a little):

| shot | turn | rise | far | share | score |
|---|---|---|---|---|---|
| black_2x4 | 225 | 40 | 2.5 | 2 | 0.746 |
| red_slope_2x4 | 0 | 40 | 2.5 | 2 | 0.962 |
| grey_1x3 | 225 | 65 | 6 | 0.5 | 0.945 |
| trans_round_1x1 | 270 | 40 | 6 | 2 | 0.751 |
| three_2x2_top | 90 | 15 | 2.5 | 0.5 | 0.979 |
| green_plate_macro | 270 | 15 | 6 | 2 | 0.486 |
| set_6512 | 135 | 15 | 2.5 | 2 | 0.832 |
| set_6532 | 90 | 65 | 2.5 | 2 | 0.822 |
| set_6657 | 225 | 65 | 6 | 0.5 | 0.928 |
| set_6660 | 270 | 40 | 6 | 0.5 | 0.929 |

The rule is the median of each: rise 40 degrees, 4 radii away (4.25), at
twice the tent's key (`STAGE_KEY_RISE`, `STAGE_KEY_FAR`,
`STAGE_KEY_SHARE`). The turn is the rig's, as before: where a photograph's
key stood depends on the shot, not on a rule.

**Against the brief's bars** (the kept tree is E: photoreal6's staging
with the product look's own tone and white balance):

| bar | photoreal7 (kept) | met |
|---|---|---|
| close-ups' lowest round above photoreal6's highest | 0.344 over 0.340 (run 2), 0.360 over 0.343 (run 3) | yes, in both runs |
| sets' lowest round above photoreal6's highest | 0.136 under 0.144, 0.140 under 0.145 (the means 0.006 and 0.009 above) | no |
| at least 15 of 60 called a photograph | 15 and 16 of 80 (of 72 with a photograph) | no |
| logo tell under 5 of 60 | 39 and 40 of 80; LDraw's letters 44 | no |
| paired judge at most 16 of 20, or sure at most 0.80 | 18 of 20, 0.837 (p7e_d1; photoreal6's 19, 0.836) | no |
| tent faces within ΔE2000 5 | green 2.7, red 1.6, blue 2.6, slope 2.1 | yes |
| the car at Best no slower than 2.9 s | 2.32 and 2.56 s, against the unit's base 2.35 and 2.75 at the same moments (in turn, load 50 to 62) | yes |
| the model unchanged | a render reads the model and writes nothing to it | yes |
| unprocessed pictures of the old staging pixel-identical when no stage is chosen | 10 of 10 byte for byte against photoreal6's draw 1, with tone and balance 0, at the final code | yes |

The judge's tells for the kept tree, in 80 verdicts: wear 80 ("perfectly
clean, uniform plastic with no yellowing or scuffs"), backdrop 76, light
70, edges 56, speckle 51, logos 40. The next lever is wear: a set's parts
yellowed and scuffed unevenly, part by part, and a stud's logo that
differs from the next.

## 5l. No two parts alike (photoreal8)

photoreal7's judge named our sameness in nearly every verdict: "perfectly
uniform yellow with no variation from piece to piece", "every stud is
identical", "the three bricks line up exactly". A real model's parts come
from different batches, have been handled differently, and sit as the
moulds' tolerance lets them. photoreal8 draws that, part by part, and only in the
picture. The model and its file are never changed. Each variation is
seeded by the part's place (`PathTracer._part_key`), so the same model
renders the same every time.

**Measured on the photographs first.** These are the targets, and a lever
may show no more than they do:
- **Colour.** Between neighbouring parts of one colour facing one way
  (`face_lab`, the lightest and darkest fifths of a box left out), the
  CIEDE2000 is 2.1 (6532's yellows), 3.2 and 4.2 (6660's and 6657's reds),
  and 2.6 and 4.2 (6660's whites). Hue and chroma are 1.0 to 2.6 of it.
  photoreal7's renders differ by 0.8 and 1.1 between reds: one colour,
  one batch. Their whites already differ by more than the photographs'
  (3.5 and 8.6), from photoreal4's yellowing, which is each part's own.
- **Gloss and wear.** Across one face of each of six white parts on
  6660's side, the lightness's spread is 0.2 to 3.8 on five and 15 on the
  sixth (scuffed and specked). The render's are 0.4 to 3.2.
- **The seat.** Seen from above (three_2x2_top), the photograph's three
  bricks are square to each other within 0.01 degrees, 0.13 to 0.17 LDU
  off line across, and 0.39 and 0.60 LDU apart. photoreal4's seating
  turned ours 0.36 degrees apart and slid them 0.05.

**The levers.** Each is a `RenderSettings` value (below 0, the product
look's own, `StudioRender.PRODUCT_*`), drawn only where Best is path
traced, in the Product look:
- **batch** (path_tracer.glsl `batch_of`): a part's colour turned in
  Oklab, so a stray is as far to the eye in every colour. At 1 its hue
  turns by up to 4 degrees, its chroma by up to 8 percent and its light by
  up to 12 (a pale part's 4, since its age already strays it), each by a
  bell held within 1 sd (`batch_bell`). Two of 6657's reds then differ by
  2.4, against its photograph's 4.2.
- **handling** (`handled_of`, `print_of`): a part's polish its own (20
  percent, sd), dulled and scuffed the more the part has been handled
  (most parts a little, a few a lot: the square of its own number). The
  most handled third show a fingertip's print in what they mirror, 12 by
  15 mm on one of its sides, in ridges half a millimetre apart. Only the
  faces a hand touches, never an underside.
- **studs** (closest hit `stud_logo`, raygen's stud top): each stud's logo
  its own depth and softness, some with grime where the letters meet the
  top, and each stud's top its own sheen. The amount goes to the closest
  hit in the instance's fourth word (`info.w`, 0 to 255).
- **play** (`PathTracer._seated`): photoreal4's seating as the photograph
  measures it. A part's turn about the vertical is `PLAY_TURN` (0.15) of
  the seating's, and its slide across `PLAY_SHIFT` (1.5) times it. Drawn,
  the three bricks are square to each other within 0.12 degrees and one
  stands 0.16 LDU off line.

Two first tries were wrong, and the pictures said so before the judge did.
The batch first turned the hue in linear RGB, and moved a red part 0.1 to
0.4 in the picture: a saturated red is drawn with its green and blue at 0,
so only its light can carry a stray. Handling first only dulled the polish
a little, and changed no face's spread on the trucks.

With all four at 0, every new buffer field is zero and no new random number
is drawn, so a render is pixel-identical to photoreal7's: 10 of 10 shots
byte for byte from every code snapshot the unit drew, the last at 447c372fb.
Compatibility and the web draw none of them. They have no path tracer, and
a part's colour there is its colour.

**What the judge said.** Solo, two draws each, two rounds of two trials,
the photographs in the pool, in three runs, each with photoreal7's kept
tree (base) beside them:

| run | tree | close-ups, per round | sets, per round | called a photograph |
|---|---|---|---|---|
| 1 | base | 0.313 0.324 | 0.156 0.152 | 15 of 80 |
| 1 | batch, first stray | 0.347 0.314 | 0.156 0.151 | 15 of 80 |
| 1 | batch, twice that | 0.420 0.416 | 0.154 0.166 | 20 of 80 |
| 1 | handling | 0.295 0.293 | 0.170 0.175 | 13 of 80 |
| 1 | studs | 0.377 0.379 | 0.138 0.141 | 20 of 80 |
| 1 | play | 0.360 0.348 | 0.160 0.146 | 19 of 80 |
| 1 | all four (batch's first stray) | 0.335 0.331 | 0.174 0.174 | 16 of 80 |
| 2 | base | 0.360 0.336 | 0.154 0.151 | 16 of 80 |
| 2 | batch twice, studs, play | 0.379 0.400 | 0.158 0.158 | 18 of 80 |
| 2 | that and handling 0.5 | 0.318 0.292 | 0.170 0.168 | 11 of 80 |
| 3 | base | 0.348 0.337 | 0.160 0.169 | 17 of 80 |
| 3 | kept, its bells held within 1.5 sd | 0.379 0.357 | 0.163 0.159 | 17 of 80 |
| 3 | **kept, its bells held within 1 sd** | **0.392 0.373** | **0.174 0.191** | **19 of 80** |

- **The judge's level moves between runs.** The same base pictures scored
  0.313 and 0.324 on the close-ups in run 1, 0.360 and 0.336 in run 2. So
  a tree is compared only with the base judged beside it.
- **batch, studs and play each gained.** Over the base in run 1, the batch
  at twice its first stray lifted the close-ups by 0.10 (the black 2x4 from
  0.17 to 0.47), the studs by 0.06 and the play by 0.035. The first stray
  was within the noise. So the batch's stray was doubled, and all three are
  the product look's own (`PRODUCT_BATCH`, `PRODUCT_STUDS`, `PRODUCT_PLAY`
  1).
- **Handling lowered the close-ups and lifted the sets, in both runs.**
  A close-up is one part. When that part is a handled one, its scuffs are
  "spread evenly like a procedural texture" (the black 2x4 fell from 0.17
  to 0.07). Among many parts of a set, a few handled ones read as real
  (6660 rose from 0.17 to 0.24). It gained on neither at once, so
  `PRODUCT_HANDLING` stays 0. Next for it: scuffs gathered where a hand
  holds a part, not spread over every face.
- **Held within 1 sd.** Unheld, the batch drew three_2x2_top's green
  brick 5.9 from its photograph's colour (2.7 with no stray), past the
  tent's bar of 5, and held within 1.5 sd still 5.2. A batch that far off
  never leaves the factory, so each of its bells is held within 1 sd
  (`batch_bell`): the green is 3.7. Held so, the kept tree lifted the
  close-ups by 0.040 and the sets by 0.018 over the base beside it (run 3),
  its lowest round above the base's highest in both.

**Against the brief's bars** (the kept tree is batch, studs and play at 1,
the batch's bells held):

| bar | photoreal8 (kept) | met |
|---|---|---|
| close-ups' lowest round above photoreal7's highest | 0.373 over 0.348 (run 3; run 2, before the hold, 0.379 over 0.360) | yes |
| sets' lowest round above photoreal7's highest | 0.174 over 0.169 (run 3; run 2 0.158 over 0.154) | yes |
| at least 15 of 60 called a photograph | 19 of 80 (of 72 with a photograph; the base 17) | yes |
| the wear or uniform tell under 40 of 80 | wear 76 of 80 (the base 78), "uniform" 67 (the base 75): the backdrop, the light and the edges are called uniform as often as the plastic | no |
| paired judge at most 16 of 20, or sure at most 0.80 | 20 of 20, sure 0.844 (photoreal7's 18 of 20, 0.837) | no |
| tent faces within ΔE2000 5 | green 3.7, red 1.6, blue 2.7, the slope 1.3 | yes |
| the car at Best no slower than 2.9 s, or than photoreal7 in turn | medians 2.06, 2.18, 2.39 and 2.29 s at load 26, against photoreal7's 2.06, 2.21, 2.06 and 2.00 in turn (ABBA twice): under 2.9 s, and about 0.15 s (7 percent) slower than the base. At load 80 both pass 2.9: 3.07 and 2.85 against the base's 2.96 and 2.71 at load 60 to 73 | under 2.9 s, yes; as fast as the base in turn, no |
| the model unchanged | the levers act in `PathTracer.stage` and the shader; the bench's models are unchanged after every draw (git status) | yes |
| pixel-identical with the variation off | 10 of 10 byte for byte against photoreal7's tree, all four at 0, at 447c372fb | yes |

The judge's tells for the kept tree, in 80 verdicts (run 3, the base's in
brackets): wear 76 (78), backdrop 74 (74), light 69 (71), logos 44 (44),
edges 44 (49), speckle 40 (49), plastic 33 (46), floating 13 (18). The
paired judge still names "identical studs with no gate marks", "garbled,
overlapping LEGO lettering", "minifig head has no printed face" (6660) and
"perfectly uniform, spotless plastic". The face is there: in our 6660 the
driver sits higher than in the photograph, so the cap stands through the
roof's glass and the face is hidden behind its edge. The next
levers: a stud's gate mark and its logo's lettering, handling's scuffs
gathered where a hand holds a part, and 6660's driver seated as built.

## 5m. Where hands leave their marks (photoreal9)

photoreal8's judge still named the same things: no wear, the backdrop, the
light, the stud lettering ("garbled, overlapping", "mirrored") and, on 6660,
a driver with no face. photoreal9 measured the photographs for each, built
what they show as render-only levers, and judged each alone and together.

**Measured on the photographs first** (each picture's backdrop outside the
model's mask, in CIELAB, against photoreal8's kept draw):
- **The tables.** The close-ups' surfaces vary by 12 L* (the leather), 11.7
  (the desk) and 18 (the stone) across the frame; ours by 9, 2.4 and 3. The
  desk falls 6.4 L* darker from right to left; ours by 0.2. The leather's
  grain is 3.5 near the camera and 0.9 far off (a shallow depth of field);
  ours is 0.2 at both.
- **The shade.** Under the two white-backdrop sets (6532, 6660) the shade is
  3 to 4 b* bluer than the lit white (b* -4.2 and -3.2); ours is 2.8 and 1.4
  yellower. Under the close-ups on white it is within 1 of ours.
- **Wear.** Of the close-ups, only the black 2x4 is handled: pale scuffs
  along its top's edges and specks. The rest are clean.
- **Studs.** The photographs' letters read as single raised strokes. Ours
  read as outlined strokes, which the judge calls garbled. three_2x2_top shows
  a gate mark on 2 of its 12 studs.
- **6660's driver.** The set's car base (4212b) has a 2 x 2 open centre,
  and the driver sits in it, his face turned to the camera. Ours sat on the
  base's studs, 20 LDU higher, with his cap 9 LDU up through the roof's
  glass and his face hidden.

**The levers.** Each is drawn only where Best is path traced, in the
Product look, and is seeded by the part's place. The model and its file are
never changed.
- **rubbed** (`RenderSettings.rubbed`, path_tracer.glsl `gathered_wear`):
  handled wear where hands and stacking touch a part, not spread over every
  face. Patchy scuffs, matt and a little paler, within half a millimetre of
  the body's edges, most near its top. Hairline scratches across that band.
  Each stud's top rim rubbed and its wall streaked up and down. Dust in the
  corner at each stud's foot. Every part gets some, and some get more (its
  own number). Kept as a lever, 0 unless asked (below).
- **Letters, tried and taken out.** Each stud's letters were moulded crisp
  (a flank a tenth of an LDU, so a stroke is one stroke), with rough, pale
  tops and the gate mark wider. Two versions were judged in two pools, and
  both lowered the close-ups, by 0.04 and 0.035. three_2x2_top lost its
  "garbled LEG0" tell, but the black 2x4 fell from 0.38 to 0.18 ("stud logos
  look like a flat texture", "printed flat, not raised").
- **The room's walls, tried and taken out.** The tent's walls were made
  bluer than its lamps. The shadow catcher's shade moved by 1 b*, even with
  walls far bluer than any room's, because the shade is lit mostly by the
  lights the walls do not colour. The photographs' gap is 6 to 7.
- **The stage, not built.** The leather at 750 LDU drew as speckled sand,
  since it is a colour with no relief. The terrazzo's chips came out pink
  against the photograph's grey stone. On grey_1x3, no aperture from f/4 to
  f/16 blurred the desk as the photograph does without also blurring the
  brick's far end (`measure9`'s near and far grain).

**Off is the old picture exactly: two versions of the shader.** A shader
with the levers compiled in but all at 0 moved 20,000 pixels of
three_2x2_top by up to 11 levels. The compiler orders and fuses the arithmetic
differently once there is more code, and the closest hit's added code alone
was enough to do it. So `path_tracer.glsl` has `#[versions]`. "plain" is
photoreal8's code, byte for byte, and "marks" adds the levers under
`#ifdef MARKS`. `PathTracer` makes the marks pipeline only when a picture
asks for wear (`marked`, `_make_marked`). Its hit table's range is the
plain one's, so the staged instances find their hit group in either. With
rubbed at 0, 20 of 20 pictures (10 shots, both seeds) match photoreal8's
kept draws byte for byte, at 13eb4a8fa plus this change.

**What the judge said.** Solo, two draws each, two rounds of two trials,
the photographs in the pool, photoreal8's kept draws (base) in every pool:

| pool | tree | close-ups, per round | sets, per round | called a photograph |
|---|---|---|---|---|
| 1 | base | 0.434 0.397 | 0.151 0.152 | 21 of 80 |
| 1 | letters | 0.367 0.383 | 0.157 0.170 | 20 of 80 |
| 1 | rubbed | 0.406 0.403 | 0.184 0.166 | 21 of 80 |
| 1 | driver seated | 0.411 0.404 | 0.154 0.161 | 22 of 80 |
| 1 | all three | 0.338 0.360 | 0.161 0.170 | 16 of 80 |
| 2 | base | 0.365 0.388 | 0.164 0.159 | 19 of 80 |
| 2 | letters as high as photoreal8's | 0.340 0.343 | 0.173 0.167 | 16 of 80 |
| 2 | rubbed, driver seated | **0.448 0.448** | 0.154 0.149 | **24 of 80** |
| 2 | all three | 0.400 0.390 | 0.153 0.144 | 20 of 80 |
| 3 | base | 0.386 0.362 | 0.194 0.191 | 20 of 80 |
| 3 | rubbed, driver seated | 0.394 0.370 | 0.139 0.138 | 18 of 80 |
| 4 | base | 0.338 0.331 | 0.160 0.165 | 13 of 80 |
| 4 | rubbed, driver seated | 0.364 0.364 | 0.147 0.138 | 18 of 80 |
| 4 | that, his head turned | 0.376 0.403 | 0.148 0.138 | 18 of 80 |

- **The wear lifted the close-ups by 0.025 on the mean of four pools,
  within the judge's noise.** It was beyond the noise in pool 2 only. It
  lifted the black 2x4, whose photograph is handled, in all four pools (0.38
  to 0.46, 0.18 to 0.72, 0.19 to 0.44, 0.24 to 0.41). It lowered the grey
  1x3, whose photograph is clean, in all four ("uniform blotchy noise on the
  faces"). It moved the sets by -0.015 on the mean. So `PRODUCT_RUBBED`
  stays 0, and the wear is drawn only when asked for, as photoreal8's
  handling is.
- **A picture alone moves 0.1 to 0.2 between pools.** The base's identical
  black 2x4 scored 0.38, 0.18, 0.19 and 0.24, and its 6660 scored 0.18,
  0.23, 0.32 and 0.21. Pool 4's two kept trees differ only in 6660, yet
  their close-ups differ by 0.03. Only a tree judged beside its base, over
  many pools, says anything.
- **The driver is seated as built** (tools/photoreal/models/set_6660.mpd).
  He sits in the base's open centre, his cap 3 LDU under the roof's glass,
  his head and cap turned 55 degrees to the camera as the photograph shows
  his face. 6660 scored 0.02 to 0.18 below the base in each pool, inside
  that shot's own spread. The tells are the same as before ("no LEGO logo
  on the studs", spotless plastic, the white void). The model is the set's
  bench model, so it is kept as the set is built.

**Against the brief's bars** (the kept tree: photoreal8's look, the wear
lever off, 6660's driver seated):

| bar | photoreal9 | met |
|---|---|---|
| close-ups' lowest round above photoreal8's highest (0.392) | the wear and driver: 0.448 in pool 2, 0.370, 0.364 in pools 3 and 4 | no |
| sets' lowest round above photoreal8's highest (0.191) | 0.138 to 0.184 | no |
| at least 24 of 80 called a photograph | 24 (pool 2), then 18 and 18 | once |
| the backdrop tell under 50 of 80, the light tell under 50 | backdrop 75 to 78, light 61 to 68 | no |
| the wear tell under 60 of 80 | 75 to 80 | no |
| paired judge at most 18 of 20, or sure at most 0.80 | 18 of 20, sure 0.82 (the kept tree, its close-ups photoreal8's own pictures; with the wear on 18 of 20, 0.83; photoreal8 was judged 20 of 20) | yes, within the paired judge's own noise |
| tent faces within ΔE2000 5 | green 3.7, red 1.6, blue 2.7, the slope 1.3 (the levers on and off alike) | yes |
| the car at Best within 2.9 s | medians 2.80 and 2.85 s with the wear on, at load 60 (off by default: the plain pipeline, as photoreal8) | yes |
| the model unchanged | the levers act in the shader; the bench's 6660 model is corrected, as the brief asked | yes |
| pixel-identical with every lever off | 20 of 20 byte for byte | yes |

**Desktop, Compatibility and the web.** All of it is drawn by the desktop's
path tracer at Best. Compatibility and the web draw none of it, since they
have no path tracer. The web could have the wear cheaply. `gathered_wear`
needs only a hit's place in its part's box, which the raster's product
material can have from the instance's box. The edge band and the dust ring
would then be a roughness and albedo change in that shader, at about the
cost of its existing edge highlight.

**Next.** The judge's three tells are unchanged on every tree: the white
void ("seamless pure white background"), the light, and spotless plastic.
For the sets, it also says the studs have no LEGO logo. At a set's
distance the letters' relief is under a pixel, so a stud there needs its
logo drawn as the eye resolves it, not as geometry. The tables need relief,
not colour: leather's cells and stone's grain shaded by a normal from the
surface's own texture. The wear on light colours reads as noise: its scuffs
should follow the edge, not a 3D noise.

## 5n. The stage matched to the photographs by measure (photoreal10)

photoreal9 measured what each photograph's stage shows and found the
render's tables flat, its desk evenly lit and its shade yellower than the
photographs'. photoreal10 built each as a lever and tuned it until the
render's own measure was within 20% of the photograph's (within 1 b* for the
shade), before any judge was asked.

**The measure.** `tools/photoreal/stage_measure.py` is photoreal9's
measure9: the backdrop outside the model's outline, in CIELAB. One fix,
`--frame-fix`: the outline seeds the whole frame edge as backdrop, so where
the render's frame cuts the model (6532's yellow front) 40 yellow pixels at
b* +64 were counted in the shade's core and moved its b* by +3. With the fix
the photographs' numbers stay as they were, except where a photograph's own
frame cuts a part (green_plate_macro's core).

**The levers.** Each is drawn only where Best is path traced, in the
Product look, on a backdrop, and is seeded by the place. The model and its
file are never changed. Each is 0 unless asked
(`StudioRender.PRODUCT_TABLE`, `_TABLE_LIGHT`, `_FILL`).
- **table** (`RenderSettings.table`, with `surface` 1 a desk, 2 a leather
  pad, 3 a stone counter): the table's own relief and colour
  (`table_height`, `table_normal`, `table_paper`). The leather has domed cells
  about 1.5 mm across with thin creases between them. The stone has grains a
  few tenths of a millimetre across over a mottle. The desk has an orange
  peel and broad blotches. The relief's normal is in the denoiser's guide;
  without it the filter smoothed the relief away.
- **table_light** (the model's radii): the light falls off across the table
  from a lamp that stands near it, toward the staged key, by the inverse
  cube of the distance (`table_falloff`). A photograph's desk is never lit
  evenly.
- **fill**: the shade is tinted towards daylight's fill by as much of the
  light as the model keeps from it (`shadow_marked`). The open floor stays
  the backdrop's colour exactly, and the deepest shade is the bluest. Tinting
  the fill against the key, as photoreal9 tinted the walls, moved the shade
  by 1 to 3 b* whatever the strength: most of what lights the open floor
  lights the shade too, and their ratio kept the colour.
- **The lens.** The black 2x4's leather is drawn at f/45, focused at 0.3 of
  its depth (it was f/64 at 0.45), so its grain falls off with distance as the
  photograph's does. This is the shot's own camera, set in the bench's shots
  file with the table.

**Measured, photograph : before : after** (`--frame-fix`; after is the
judged draws, both seeds, the tables from tables_dN and the shade from
all_dN):

| measure | photograph | before | after |
|---|---|---|---|
| leather spread (black_2x4) | 12.0 | 9.0 | 9.4, 9.4 |
| leather grain far / near | 0.91 / 3.46 | 0.21 / 0.19 | 0.86 / 3.45, 0.86 / 3.35 |
| desk spread (grey_1x3) | 11.7 | 2.4 | 9.5, 9.5 |
| desk fall, right less left | -6.4 | +0.2 | -7.0, -7.0 |
| stone spread (green_plate_macro) | 17.6 | 3.0 | 15.9, 15.6 |
| 6532 shade b* (fill 0.75) | -4.2 | -0.1 | -4.8, -4.9 |
| 6660 shade b* (fill 0.75) | -3.2 | +1.4 | -3.2, -3.0 |

The leather's spread is the one measure short: 22% under, 0.2 outside
the band. Deeper relief, darker creases, more tone per cell and a broader
tone all left it at 9.3 to 9.4. The spread is taken over the lit part, at a
quarter of the picture's size, where the cells are a pixel or two across.

**Judged.** One solo pool with the photographs, each tree drawn twice in a
snapshot, beside photoreal9's kept draws (the mean chance the judge gave a
photograph, per round; bench/results/photoreal10-2026-11-23):

| tree | close-ups | sets | called a photograph |
|---|---|---|---|
| photoreal9 | 0.370 0.389 | 0.157 0.167 | 17 of 80 |
| tables | 0.490 0.484 | 0.192 0.210 | 31 of 80 |
| fill | 0.404 0.421 | 0.150 0.152 | 20 of 80 |
| both | 0.521 0.554 | 0.150 0.147 | 30 of 80 |

The tables tree's sets are photoreal9's pictures byte for byte, so their
rise of 0.035 to 0.04 is the judge's noise. The tables lifted the black 2x4
from 0.27 to 0.65 and the grey 1x3 from 0.32 to 0.65; the green plate stayed
at 0.68 to 0.71. **Kept: the tables**, in the bench's shots
(tools/photoreal/shots.json). A table is the photograph's own, so the
product look's default stays without one. **The fill is not kept**: alone it
moved the close-ups by 0.03, at the noise, and the sets it was built for by
-0.01. With the tables it added 0.03 and 0.07 (the grey 1x3 to 0.84), which
it did not do alone. It stays a lever, 0 unless asked.

What the judge still names, of 80 verdicts on the tables tree: the backdrop
71 (photoreal9 75) and the light 63 (69). Leather and stone were tried once
before as a colour with no relief, and the judge called both procedural
(photoreal5). Now their relief is drawn, and they gained. The paired judge
on the kept tree found the photograph 18 times in 20, sure 0.827, the same as
photoreal9's 18 and 0.823. The tent's four main faces stay within ΔE2000 5
(1.3, 3.7, 1.6, 2.7). The car at Best took 2.05, 2.14 and 2.88 s.

**Tried and taken out, never judged.** A lever that could not reach its
number was not judged.
- **Letters as single raised strokes.** The photographs' strokes are
  lighter than the stud's top (photoreal10's logo measure, signed: +0.51 of each stroke's
  contrast, +1.9 L* at a set's distance). A rounded ridge at full height drew
  them darker (-0.16 to -0.36), because its walls stand near 45 degrees and
  mirror the floor. At a third or half of that height they turn lighter but
  faint (+0.27 to +0.40 L* at distance). A smooth finish on the walls did not
  change the sign.
- **Wear along part edges** in place of scuffs from a noise. The close-ups
  carry no age, so it drew nothing there. On the sets an edge is a pixel or
  two, and the faces' own grain (0.16 against the photographs' 0.04) does not
  come from the wear. No measure could see it.

## 5q. The plastic itself: five things real parts have, judged one at a time (photoreal13)

Every verdict on photoreal10 to photoreal12 named the plastic as the main
tell: the parts too clean, too even, their edges ruled. photoreal13 drew five
things a real part has, each as a lever on photoreal10's stage. Each was then
judged alone beside the photographs, against the same tree with all five
off, in one pool, at one moment, on the same seeds. The pictures are the
app's own: File › Render, Best, Product, as a person draws them
(`tools/photoreal/app_shots.py --older`, photoreal10's stage).

**The five** (commit 1b8320906 keeps all of them):
- **logo**: each stroke of the stud's letters as a rounded ridge with no flat
  top, as the mould raises it.
- **edge**: each edge's rounding (`ROUND`, 0.6 LDU) strays along it, half as
  much again either way, each part its own way. A nick here and there widens
  it to twice that, so the line of light along the edge breaks. A slope's face is also rounded into the part's ends: photoreal10
  drew that edge as a ruled corner.
- **lint**: dust settled on what faces up, as specks a few hundredths to
  a fifth of a millimetre across, thicker in patches and at each stud's
  foot, with now and then a curl of fibre.
- **mould**: one injection gate per part on one stud's top, whitened by
  the stress, and a faint sink over each tube.
- **sheen**: each part's gloss its own, its colour drifting a hair across it.

**Judged** (solo, 2 rounds of 2 trials, the photographs in the same pool,
600 verdicts, none lost: bench/results/photoreal13-2026-11-23/solo_p13pool;
the pictures side by side: arms_grid.jpg there):

| arm | called a photograph | mean p | close-ups | sets |
|---|---|---|---|---|
| all five off (photoreal10) | 11 of 80 | 0.188 | 0.271 | 0.062 |
| logo | 4 of 80 | 0.159 | 0.218 | 0.069 |
| **edge** | **16 of 80** | 0.223 | 0.333 | 0.059 |
| lint | 10 of 80 | 0.184 | 0.266 | 0.062 |
| mould | 12 of 80 | 0.189 | 0.275 | 0.060 |
| sheen | 11 of 80 | 0.186 | 0.270 | 0.059 |
| all five | 14 of 80 | 0.228 | 0.337 | 0.063 |

The edge's gain is on one picture and one seed, and it is not noise there.
On seed 1, red_slope_2x4 was called a render 4 times of 4 with the edges
off, in every arm that leaves them off. With the edges on, alone or with
the other four, it was called a photograph 4 times of 4. The judge's words
changed from "crisp, regular edge bevels" and "sharp, perfectly straight
edges and corners" to "the side faces have small surface flaws". On seed 2
the slope was already called a photograph 4 of 4. green_plate_macro went
from 7 of 8 to 8 of 8.

**Kept: the edges**, on unless asked off (`StudioRender.PRODUCT_EDGE` 1,
`RenderSettings.edge`). The amount goes to the card in each part's record,
in the byte of `info.w` above the studs' (`PathTracer.edge`), because the
closest hit reads no scene. **Taken out**, rather than left as levers:
- **logo** lost green_plate_macro, every one of its 8 calls (0.28 against
  0.65). The judge saw the letters "rotated inconsistently from stud to
  stud, some upside down", "garbled or mirrored". A rounded ridge lit from
  the side reads as sunk on some studs and raised on others.
- **lint, mould and sheen** moved nothing the judge sees. With lint on, "no
  dust" was still named in 78% of the verdicts (82% with it off). With the
  gates drawn, missing "mould marks" were named in 42% (46%). With sheen,
  "uniform colour" was named in 90% (90%). At the judge's 1024 pixels a
  speck a fifth of a millimetre across is a pixel or two on a close-up. The
  gate's ring was made twice as big once before (photoreal3), and the judge
  then called it "garbled marks inside the logo".

**Confirmed on the kept tree** (76a70e95a, imported, no runtime patch),
its edges on against `--without=edge`, on four seeds, in a second pool
(360 verdicts, none lost: solo_p13confirm). Without the edges the pictures
are photoreal10's within the pass split's 4 levels (10 of 10 shots, seed
1), and with them the judged edge arm's within 4:

| tree | called a photograph | mean p | close-ups | sets | paired |
|---|---|---|---|---|---|
| edges off (photoreal10) | 29 of 160 | 0.217 | 0.313 | 0.073 | 19 of 20, sure 0.860 |
| edges on (photoreal13) | 32 of 160 | 0.251 | 0.368 | 0.076 | 19 of 20, sure 0.859 |

The mean p is higher with the edges on every seed, in both rounds (8 of 8:
seed 1 0.249 against 0.212, seed 3 0.246 against 0.179). In the first pool
it was higher on both seeds in both rounds too (4 of 4). red_slope_2x4 is
called a photograph 16 of 16 times with them and 13 of 16 without. The
count, 32 of 160 against 29, is a small gain. Scaled to the brief's 80
verdicts, the two pools give 16 and 16 against photoreal10's 15 in
photoreal12's pool. **The bar (above 15 of 80, beyond the noise) is not
met.** The edges are kept because they are a consistent gain at no cost.
The paired judge holds (19 of 20 against 19 of 20).

**Time.** The car at Best, Product, 1280x720, 256 samples, drawn at the
same moment with the edges and without (photoreal_probe --car, three
renders each, four rounds, each tree started first twice): the median of
12 renders is 2.87 s with the edges against 2.73 s without, 5% more. The
round medians overlap (on 2.47 to 3.21 s, off 2.51 to 2.79 s). The edge
adds two value noises to each hit, and only near an edge does it change
the normal.

**What the judge still names**, of the 80 verdicts on the edge arm (with
the edges off in brackets): the backdrop or what the model stands on 85%
(86%), the light or the shadow 82% (81%), "uniform" colour or gloss 94%
(90%), no dust 68% (82%), no scratches or wear 72% (81%). The edges took
some of the dust and wear tells, the only ones that moved. On black_2x4 the
photograph's top mirrors a bright room and ours is dark. That is the
staging, not the plastic: photoreal12 measured it at 5.7 stops of top over
side in the photograph, against -1.3 in photoreal11's render.

## 5r. A large source behind the model, measured then judged (photoreal14)

photoreal13's verdicts named the light next to the plastic: a black
brick's top drawn as dark as its sides, where the photograph's top is 7.4
stops over its side. In the photographs, a glossy top mirrors something large and
bright behind the model: a window or a softbox. photoreal14 added one, render-only, seeded, off unless asked:
a rectangle (`RenderSettings.source`, `source_rise`, `_turn`, `_wide`,
`_tall`, `_fall`, `_key`; path_tracer.glsl `source_light`, `source_pick`
uniform on its plane, one-sample MIS with the BSDF), 90 by 50 degrees,
sharp-edged, behind the model, rising with the camera's pitch so a flat
top mirrors its middle. A way towards it passes the sweep (`lit_mask`),
as a softbox stands in front of the paper.

**Measured first** (tools/photoreal/reflect_measure.py, each close-up's
top against its side in stops and its edges' lines of light, the boxes
in shots.json `reflect`; bench/results/photoreal14-2026-11-23/
reflect_table.txt and reflect_default.txt):

| close-up | photograph | photoreal13 | fitted | the default kept |
|---|---|---|---|---|
| black_2x4 top/side | +7.42 | -2.09 | +7.30 | +7.30 |
| grey_1x3 top/side | +0.95 | -1.93 | +0.96 | +4.54 |
| green_plate top/side | +3.05 | +0.88 | +2.47 | +2.45 |
| green_plate top edge line | 3.1 px | 8.8 | 5.0 | 4.9 |
| red_slope top/side | +1.77 | +1.32 | +1.44 | +1.33 |
| red_slope slope top line | 2.3 px | 5.9 | 2.4 | 5.8 |
| red_slope slope foot line | 2.8 px | 1.2 | 1.1 | 1.2 |
| trans_round top/side | -0.37 | +0.12 | +0.24 | +0.12 |
| three_2x2 stud rim line | 3.5 px | 2.9 | 3.0 | 3.0 |

Three lines no source reaches: the red slope's foot (the bevel rounds
only a box's own edges, none at the slope's crease), and the grey and
green top edges (their width is the edge's shape, whatever the light).

**Judged after** (solo, 2 rounds of 2 trials, two draws an arm, the
photographs in each pool). The fit by measure, each shot its own, gained
nothing beyond noise twice (p14pool +0.018, p14confirm none). The black
brick's fit on every table did gain, and in every round and draw:

| arm (pool) | called a photograph | mean p | close-ups | sets |
|---|---|---|---|---|
| off: photoreal13's tree (p14tables) | 19 of 80 | 0.262 | 0.394 | 0.065 |
| **on every table: 128, the key at 0.05** | **28 of 80** | 0.337 | 0.515 | 0.071 |
| on, with a thinner logo (p14logo) | 17 of 80 | 0.262 | 0.387 | 0.074 |
| on (p14logo) | 28 of 80 | 0.325 | 0.487 | 0.083 |

grey_1x3 went from 0.13 to 0.58 and black_2x4 from 0.24 to 0.41. In
the tent the source lost the red slope (0.53 against 0.75), so the tent
has none: its pictures are byte for byte as before. That arm (128 on a
table, `SOURCE_KEY` 0.05) was made the default on a table, then taken off
again (below). The judge preferred
it over its measured mismatch on grey (+4.5 stops against +0.95): matching
the numbers is not what the judge rewards. The thinner logo (strokes
with gaps between the letters, one gate a part) was read as outlined lettering and taken out.

**The table kept its colour** (photoreal14b). Drawn first, the tables paled
towards the source, most on the whole car at the app's camera: wood and
terrazzo nearly white. Proved by the app's own renderer, the car on each
table at 1280x720 and 256 samples, five ways (bench/results/
photoreal14-2026-11-23/spill/): not the white balance (off, nothing moved:
within 0.3), not the meter (its exposure and card colour the same whether
the table mirrors the source or not), but the table's own gloss. The white
card the exposure is metered on is matte, so a table mirroring a 90 by 50
degree source was brighter than the card says white is: its glare as bright
again as its own colour. Schlick's glance term kept it even with the
table's specular at 0, so the table now takes only the source's diffuse
light, and the bounce leaves the source to the light's pick for it
(`on_table`, `SOURCE_SPILL` 0). At the meter's own level, the table's
colour is within CIEDE2000 4.6, 6.7, 3.5 and 3.9 of the source off (desk,
wood, leather, terrazzo; 7.4, 29, 39 and 30 mirrored), and a black brick's
top still mirrors it: +7.45 stops over its side, +7.42 in the photograph.
Beside the car on the side its lamp stands, the source-off picture is
brighter than its own colour, in a pool of the lamp's light; a table lit by
the source has no pool, so a patch there is darker than off (CIEDE2000 desk
5.1, wood 16.5, terrazzo 16.7, leather 20.3).

**Judged again, and off in the app.** The pools above were drawn with the
table mirroring the source, so the fixed tree was judged once more against
it off, from a locked snapshot (e68902b36), draws 9 and 10 (solo, 2 rounds
of 2 trials; bench/results/photoreal14-2026-11-23/solo_p14fixpool):

| arm | called a photograph | mean p | draw 9 | draw 10 | close-ups, rounds 1 and 2 |
|---|---|---|---|---|---|
| off | 16 of 80 | 0.261 | 0.267 | 0.255 | 0.387, 0.397 |
| on, the table keeping its colour | 18 of 80 | 0.278 | 0.279 | 0.277 | 0.408, 0.429 |

On led by 0.012 and 0.022 a draw, under the 0.03 a default needs: the
first pools' gain was mostly the pale, glaring table, which the photographs
do not have. So `StudioRender.PRODUCT_SOURCE` is 0: off in the app, the
photo bench asks for it (`SOURCE_LEVEL` 128 on a table) until its judge
keeps it, and a person's Render on a table draws as it did before
photoreal14, byte for byte. The light-and-shadow tell is named on 94% of
the fixed tree's verdicts. (That judge kept one blind name a picture, and
its "0.012 and 0.022" was one draw of it. Judged again by the fixed judge,
the source lifted every table close-up in every draw and is on: 5t.)

## 5s. The moulded skin's breakup, measured then judged (photoreal15)

The judge names "uniform colour and gloss" on nearly every verdict, and in
the close-up photographs a top's highlight is broken and wobbly where ours
is ruled. photoreal15 added four levers for moulded ABS's own unevenness,
render-only, seeded by the part, in the tracer's marks version only (the
plain version draws every default picture, byte for byte as before):
`peel`, an orange-peel waviness of the skin (two octaves of noise on the
normal, cells of 2.5 LDU, path_tracer.glsl `peeled`); `sink`, a dip just
off each stud's foot and over each tube (`sunk`); `polish`, sharper tops
than satin sides (`polish_split`); `scuff`, a few hairlines and pits
(`sparse_scuffs`). Each is `RenderSettings.peel` and so on, and
`StudioRender.PRODUCT_*` 0.

**Measured first** (tools/photoreal/breakup_measure.py, boxes and lines in
shots.json `breakup`; bench/results/photoreal15-2026-11-23/
measure_table.txt): a face's mottle in stops once its plane and broad
shading are taken out, a highlight line's or a mirrored outline's wobble in
pixels, the dip by a stud's foot. Tolerances, set first: mottle within 30%,
wobble within 0.5 px, dip within 0.2 stops.

| close-up | photograph | off | peel 0.5 | peel 1 |
|---|---|---|---|---|
| three_2x2 green top mottle | 0.026 | 0.022 | 0.034 | 0.051 |
| three_2x2 blue top mottle | 0.022 | 0.018 | 0.025 | 0.043 |
| red_slope end mottle | 0.034 | 0.029 | 0.030 | 0.035 |
| red_slope top strip mottle | 0.138 | 0.012 | 0.021 | 0.046 |
| black_2x4 mirrored stud outline | 2.13 px | 0.24 | 0.24 | 0.26 |
| green_plate top mottle | 0.34 | 0.04 | 0.04 | - |
| green_plate dip by a stud | -0.76 | -0.07 | -0.07 | - |

Peel at 0.5 fits the tent's tops; above it they turn blotchy. The
photographs' large numbers are not the skin: wear, dust and the room each
top mirrors. No lever reaches them without spoiling the tent, so those
shots were reported, not fitted. Sink moved no measure (the dip -0.07 at
any depth) and polish moved its one target the wrong way, so neither was
judged.

**Judged** (solo, 2 rounds of 2 trials, draws 11 and 12, the photographs in
the pool, from a locked snapshot of 714695819; bench/results/
photoreal15-2026-11-23/solo_p15pool):

| arm | called a photograph | mean p | draw 11 | draw 12 | close-ups, rounds 1 and 2 |
|---|---|---|---|---|---|
| off | 21 of 80 | 0.280 | 0.263 | 0.296 | 0.417, 0.424 |
| peel 0.5 | 16 of 80 | 0.255 | 0.258 | 0.252 | 0.378, 0.367 |
| scuff 2 | 12 of 80 | 0.227 | 0.225 | 0.228 | 0.315, 0.349 |
| peel and scuff | 16 of 80 | 0.255 | 0.265 | 0.246 | 0.382, 0.368 |
| photoreal14's source on the tables | 24 of 80 | 0.317 | 0.366 | 0.269 | 0.482, 0.483 |
| the source, peel and scuff | 30 of 80 | 0.363 | 0.382 | 0.344 | 0.568, 0.545 |

Every lever lost to the off arm: peel by 0.044 a round in draw 12, scuff
by 0.03 to 0.08 in every round and draw (red_slope's hairlines read as
render marks). With the source on, peel and scuff led the source alone by
0.026 and 0.006 in draw 11, under the 0.03 a default needs; their draw-12
lead came from grey_1x3, whose two pictures differ in 2,034 pixels of
786,432. So all four stay at 0, and a person's Render draws as before.

**The judge's noise is the picture's name.** The off arm and the source arm
share seven byte-identical pictures a draw (the tent and the sets). Repeats
of one picture agree within 0.024; byte-identical twins under two blind
names differ by up to 0.37 (three_2x2_top in draw 12: 0.66 and 0.28). So a
pool's rounds repeat each verdict rather than adding new ones, and an arm's
mean over ten shots carries about 0.024 of noise from the names alone. A
lever worth keeping has to lead across draws and shots, not rounds.

## 5t. A judge whose noise is measured, and the levers judged again (photoreal16)

**A blind name is a seed.** photoreal15's fourteen twin pairs were asked
again an hour later, six more times each, at their own paths in their own
folder. Every old gap came back (old gap against new, r 0.99):
three_2x2_top in draw 12 scored 0.65 under one name and 0.29 under the
other, ten verdicts each, with the same bytes in the same folder. The judge
reads one picture two ways ("small flaws, a real photograph" near 0.65,
"garbled logos, a render" near 0.3), and the exact prompt, of which the
file name is a part, settles which. Most names leave both open; some lock
one. Position and neighbours played no part. Ten pictures under eight fresh
names, three times each, shuffled into one pool, showed no pull from a
verdict's place in the pool (r +0.01 against what is left once its name's
mean is taken out) or from the verdict asked just before it (r +0.04). The
judge only ever opened its own file. The old judge kept one name a picture
for every round, so its rounds repeated one draw. It also ran inside the
checkout, so each verdict's context held a path naming the unit, "solo"
and "blind", and main's newest commits.

**The fix** (`tools/bench/photoreal.py`, `_fresh`): every verdict, solo or
paired, photograph or render, sees its picture under a fresh random name,
alone in a fresh folder in the system's temporary folder, outside any
checkout, and the copy is taken away after. Rounds are shuffled as before.
An arm is scored as the mean over its shots of each shot's mean verdict,
with a bootstrap 95% interval (the shots drawn again, then each picture's
verdicts). Against a base it is scored shot by shot, a picture the same in
both arms counting as one. Any byte-identical twins give the judge's own
noise (`score`; several pools' verdicts add up).

**Measured** (two pools from a locked snapshot of 8df1b3205, draws 11 to
14, 2 rounds of 2 trials each, the photographs in; the off arm asked twice
under two labels; 1,680 verdicts, 0 errors;
bench/results/photoreal16-2026-11-23/solo_p16pool and solo_p16pool2):

| twins | difference (95%) | tells apart at 95% |
|---|---|---|
| off and its twin, first pool (4 verdicts a picture) | +0.017 (+0.001 to +0.046) | 0.023 |
| the second pool | -0.001 (-0.019 to +0.014) | 0.016 |
| both (8 verdicts a picture, 40 pictures) | +0.008 (-0.001 to +0.023) | 0.012 |

The first pool's twin interval missed 0 by 0.001. One shot carried it:
three_2x2_top, whose verdicts split 0.3 and 0.65 within a picture. Drawn
from the pools' own verdicts, the same interval holds 0 for 98.7% of 300
simulated twin pairs. The second pool held 0, and so did both together.
With fresh names an arm's mean repeats between pools: off 0.298 and 0.292,
the source's lead +0.104 and +0.107. The old judge's twin gaps had a
spread (sd) of 0.099, and the same pictures moved by 0.095 a picture (sd)
between the old judge and the new.

**The levers judged again** (both pools; against off, shot by shot):

| arm | mean (95%) | against off, all shots | close-ups | the shots it changes |
|---|---|---|---|---|
| off | 0.295 (0.116 to 0.512) | | | |
| the source on tables (photoreal14) | 0.400 (0.185 to 0.619) | +0.106 (+0.000 to +0.259) | +0.176 (+0.006 to +0.409) | +0.352 (+0.043 to +0.690), 12 pictures of 12 ahead |
| peel 0.5 | 0.253 (0.088 to 0.476) | -0.042 (-0.127 to +0.008) | -0.074 | three_2x2_top -0.36 to -0.46 in every draw |
| source, peel and scuff | 0.384 (0.157 to 0.619) | +0.089 (-0.061 to +0.265) | +0.145 | three_2x2_top -0.32 to -0.39 in every draw |

The source changes only the three table close-ups and lifts every one in
every draw: grey_1x3 from 0.12 to 0.82, black_2x4 from 0.28 to 0.61,
green_plate from 0.87 to 0.91. Over all ten shots its interval starts at
0.000 only because a resample of ten shots draws none of those three 2.8%
of the time, and there the two arms are the same pictures. So the source
is kept: `StudioRender.PRODUCT_SOURCE` is `SOURCE_LEVEL` (128) on a table
under the studio's light, and none in the tent. Peel turns the top-down
three_2x2 from "real" to "render" in every draw, and it drags the
source-peel-scuff arm below the source alone, so both stay at 0. With
peel and scuff added to the source, black_2x4 rose to 0.78 (0.61 with the
source alone, and peel alone lowers it), so the source with scuff and
without peel is the next arm worth judging.

**The design ladder's realset screen is built the same way, and is left as
it is.** realset.shown copies a model's views into one folder per set,
bench/results/blind/<set>/, under a name fixed by the model's key
(pairwise.opaque). The judge runs in that folder, inside the checkout.
realset.ask keeps each ordered pair's verdict on disk under its two names
and reads it back, so asking again repeats it. Both orders are asked, so
position is balanced, but a set's side carries one name in every
comparison of that set, and each rung one more. A design's place on a
ladder is therefore one draw of each pair of names. Fresh names for every
ask, and a folder outside the checkout, would make its verdicts samples
(tools/design_ladder.py, place_one and order; realset.ask and shown).

## 5u. A set photographed, not floating (photoreal19)

Close-ups were called photographs about 0.6 of the time, whole sets 0.03
to 0.10, and every set verdict named "a seamless pure white infinite
background" and "flawless uniform plastic with no wear or dust". Beside
the set photographs the judge holds, our sets differ in what they stand
on: the photographs' sweep is clipped white like ours, but glossy, the
model's colours bounced and faintly mirrored under it, its shade a cool
lavender and tight to the model. Ours was a neutral grey shade, broad
and soft, on paper that mirrors nothing.

**The floor** (`RenderSettings.floor`, `StudioRender.PRODUCT_FLOOR`,
`_floor_of`; path_tracer.glsl's photo version, `floor_kept` and
`floor_over`): on the bare seamless paper (the shadow catcher, with no
table's relief and no surface of its own), it is drawn as a product
photograph's. Exposed past white (`FLOOR_OVER` 1.6 on a white
sweep), so only the shade near the model shows; that shade cooled toward
the fill's daylight as it deepens; the light the parts send down onto it
(a blocked sample traces the part and lights it) laid on in their colour;
and glossy (`FLOOR_F0` 0.04, `FLOOR_GLOSS` 0.3), the model mirrored in
it a little and blurred. A lit stage, a table's relief and a surface are
their own and left as they were: the judge saw the floor only on the
bare seamless, and with it on the gallery card's desk (CardPhoto.LOOK, a
table on the catcher) took a pink bounce and a gloss nobody judged. The photo version is the marks version with this, so
the plain and marks versions compile to the same SPIR-V as before.

**Handled plastic** (judged, taken out). Each part's gloss a shade its
own, soft dull patches, hairline scratches where it was rubbed, specks
of dust on what faces up, a hazed windscreen and a deeper sink. It moved
no set (+0.002), and it lost two close-ups in every draw: grey_1x3 0.80
to 0.38, red_slope_2x4 0.82 to 0.62. Its dulled patches evened out the
scuffs the judge had read as real ("small dust specks and scuffs on the
top face") and the slope's glinting grain ("an even noise pattern"). A
version that only adds marks drew within 0.7% of the pixels of the
close-ups, its specks lost in what a top mirrors. Neither is kept; the
first is a81721153.

**The logo is not drawn mirrored.** black_2x4's camera looks at every
stud from the far side: its renders' logos read upside down, as the
photograph's do, and turned half a turn they read LEGO, which a mirrored
logo never does (bench/results/photoreal19-2026-11-24/logo). Crisp
upside-down italic letters read as mirrored; the photograph's are worn
soft.

**Judged** (photoreal16's solo judge, fresh names, draws 11 to 14 of
the 10 shots from locked snapshots of a81721153, 2 trials, 4 rounds,
2,000 verdicts, 0 errors; bench/results/photoreal19-2026-11-24):

| arm | mean (95%) | against src, all shots | close-ups | sets |
|---|---|---|---|---|
| src (the app's defaults) | 0.395 (0.182 to 0.612) | | | |
| src again (twin) | 0.397 | +0.000 | +0.000 | +0.000 |
| floor | 0.412 (0.196 to 0.633) | +0.020 (+0.005 to +0.043) | +0.025 (+0.001 to +0.059) | +0.012 (+0.003 to +0.021) |
| handled skin | 0.334 (0.153 to 0.535) | -0.062 (-0.156 to +0.005) | -0.104 (-0.249 to +0.007) | +0.002 (+0.001 to +0.003) |
| both | 0.380 (0.186 to 0.597) | -0.015 (-0.100 to +0.039) | -0.035 (-0.169 to +0.061) | +0.014 (+0.005 to +0.023) |

The floor leads src on every shot it changes, in nearly every draw:
three_2x2_top 0.55 to 0.64 (4 draws of 4), red_slope_2x4 0.82 to 0.86
(4 of 4), set_6532 0.058 to 0.078 and set_6657 0.048 to 0.070 (4 of 4
each), set_6512 and set_6660 by a few thousandths (4 of 4). The table
shots are the same pictures. So it is on: `PRODUCT_FLOOR` is 1. The sets
are still far from the photographs (0.06 against 0.93): every set
verdict still names flawless plastic and a seamless backdrop.

## 5x. A photograph's focus on a whole model, fitted then judged (photoreal23)

photoreal22 read every verdict since photoreal5 and found depth of field
the set tell most tied to the judge's number (r +0.75): "everything in
focus" on 0.58 of our set verdicts and none of the photographs'. Under
photoreal20's and 21's lamps the focus words and the number moved
together, and so did the colour, so those pools could not say which one
the judge reads. This arm moves the focus alone.

**Where a photograph focuses.** `tools/photoreal/dof_measure.py` measures
an edge's width (px at 1024 wide) in boxes on the near, middle and far
parts of each set. Each photograph is focused on its driver, in the middle
of the model, not on its nearest feature: 6532's head 2.80 against 5.00
near and 4.05 far, and 6660's cab 1.93 against 3.85 and 3.80. 6657's
photograph is sharp nearly throughout (2.37 to 2.67).

**The fit** (bench/results/photoreal23-2026-11-26/sweep, 112 variants of
the product camera's softness, the f-number, the focus across the model's
depth, and a sharpen; the miss is the RMS log ratio of the three widths):

| set | photograph near / middle / far | src | fitted | miss src → fitted |
|---|---|---|---|---|
| 6532 | 5.00 / 2.80 / 4.05 | 5.16 / 3.07 / 3.92 | 4.91 / 2.92 / 4.20 | 0.060 → 0.033 |
| 6660 | 3.85 / 1.93 / 3.80 | 4.26 / 2.46 / 3.95 | 4.27 / 2.26 / 3.67 | 0.151 → 0.109 |
| 6657 | 2.67 / 2.37 / 2.65 | 3.02 / 2.62 / 2.42 | 2.65 / 2.48 / 2.74 | 0.106 → 0.032 |

The fitted values are softness 0 and f/10 at 0.42 of the depth (6532), f/9.5
at 0.5 (6660), and f/16 at 0.30 (6657). 6512's picture is itself a render
with everything in focus, so it only lost the softness. Taking off
`PRODUCT_SOFTNESS` sharpened 6532's driver only from 3.07 to 2.96. The
rest of the soft middle was the focus plane sitting behind him. On 6660
no lens gets the cab under 2.26: a sharpen of 0.3 reached 2.14, but it was
left out, because that is the camera's processing, not its focus. The
colour did not move (CIEDE2000 against the photographs 3.00, 5.36 and
6.10, against src's 3.00, 5.35 and 6.06).

**Judged** (photoreal16's solo judge, fresh names, the four sets at
draws 11 to 22 from a locked snapshot of pre261 3aa31d158, 2 trials, 4
rounds; the close-ups and the car are src's bytes):

| arm | sets (95%) | against src, sets | all ten shots | set verdicts: depth of field a photo tell / "everything in focus" |
|---|---|---|---|---|
| src | 0.057 (0.040 to 0.074) | | | 0.40 / 0.34 |
| src again (twin) | 0.057 | +0.000 | +0.000 | 0.37 / 0.33 |
| focus fitted | 0.057 (0.038 to 0.076) | -0.000 (-0.003 to +0.003) | -0.000 (-0.001 to +0.001) | 0.56 / 0.20 |
| twice the blur (another pool) | 0.065 (0.045 to 0.082) | +0.008 (+0.000 to +0.015) | +0.003 (-0.000 to +0.007) | 0.70 / 0.09 |

The fitted focus changed what the judge said, and not its number. On 6532
it named depth of field as a photo tell in 0.94 of its verdicts (src 0.70),
"everything in focus" fell from 0.34 to 0.08, and the number stayed at 0.080.
6660's photo tell rose from 0.14 to 0.36 and its number stayed at 0.044.
So the r +0.75 was the lamps moving both at once. The focus words are read
off the picture; they do not decide it.

Twice the blur (half the fitted f-number, the focus kept) rose on
every photographed set: 6660 +0.017 and 6657 +0.011 in 12 draws of 12, 6532
+0.006 in 8. Yet 0.90 of its verdicts called it "synthetic-looking
depth-of-field blur", and 6532's far wheel goes past the photograph's
(6.47 px against 4.05). Its all-shot interval does not clear 0. Focus is at
most a lever of about 0.01 on sets that stand 0.87 below their
photographs. Nothing changes: `PRODUCT_SOFTNESS` stays 0.6, the app's lens
stays off, and tools/photoreal/shots.json keeps its lenses. Of
photoreal22's two candidates, the plastic's colour as photographed is the
one left to judge alone.

## 5y. The sets' plastic as photographed (photoreal24)

The lead's look at 6660 found four differences from its photograph:

- the photograph's whites are warm cream, ours cool;
- its windscreen is pale, ours saturated cyan;
- its hook is a warm grey, ours bluish;
- its hubs read white, ours grey.

**The models are right.** The hubs are white 15 and read grey from the light: the photograph's whites sit at
L92-98, as bright as its backdrop. The hook is old light grey 7. The app's 7 is LDConfig's #8A928D
(L59.8). Rebrickable's #9BA19D is 6 L brighter. The photographed hook is L70.7 with b* +12: age. Old
dark grey 8 is in none of the photographed sets.

**Fitted.** The photo probe takes a shot's `"colours"` (LDraw code to hex) for that shot alone and puts
them back after it. Each set's families were fitted by colourfit's pixel-weighted CIEDE2000. That brought
the sets from 3.00 / 5.35 / 6.06 to 2.31 / 1.72 / 2.76 (6532, 6657, 6660). What is left is lightness: the
photographs' exposure and floor shade, not plastic.

**Judged** (photoreal16's solo judge, draws 11 to 22, 2 trials x 4 rounds; bench/results/photoreal24-2026-11-26):

| arm | sets against src (95%) | 6532 | 6657 | 6660 | 6512 |
|---|---|---|---|---|---|
| each set's plastic fitted | +0.002 (-0.006 to +0.009) | -0.009 | +0.008 | +0.010 | same pictures |
| paler clear tints only (43 #dafbff, 46 #ffe253) | -0.004 (-0.006 to -0.001) | same pictures | -0.006 | -0.004 | -0.006 |

The fitted sets move about 0.01 each way and not at all together. The tints alone lose, and the judge
names the pane's "glowing cyan edges": thick edges keep their colour, so a paler face sets them apart. So
colour stays as it is: 43, 46, 7 and 15 keep LDConfig's values. The set renders still sit near 0.06
against their photographs' 0.93. What the photographs earn is age and variation (named in 0.71 and 0.88 of
their verdicts); no render earns either.

## 5z. Every tell at once, then each taken out (photoreal25)

Each lever alone had moved the judge by about zero, while it names five or six tells on every render.
So this round put them all on at once, each at the strength its own round measured best:

- **F**: the fitted focus (5x);
- **C**: each set's own plastic (5y);
- **W**: wear and age. On the sets that is shots.json's age, handling 1.0, dust 0.4 and seating 2.5. On the
  close-ups it is rubbed 1.0 and their dust;
- **K**: the camera: 1024 samples, shots.json's grain, vignette and aberration, and JPEG at the
  photographs' own quality (75 on Rebrickable's set pictures, 90 on the close-ups) with sharpen 0.6 on
  the close-ups;
- **E**: photoreal18's rounded edges, on the sets only.

Then it took each one out in turn. All pools used photoreal16's solo judge on ten shots, draws 11 to 16;
the files are in bench/results/photoreal25-2026-11-26.

| against src (95%) | photographed sets | close-ups | all ten shots |
|---|---|---|---|
| all five levers | +0.113 (+0.055 to +0.153) | -0.047 (-0.161 to +0.028) | +0.006 (-0.069 to +0.070) |
| src again (twin) | +0.002 (-0.002 to +0.006) | -0.009 | +0.005 |

The sets moved about ten times as far as any single lever had (the floor's +0.012 in 5u): 6532 0.08 to
0.21, 6657 0.07 to 0.12, 6660 0.05 to 0.20, each in 6 of 6 draws, in two pools with two seeds. The ten-shot number did not move, because grey_1x3 (-0.27) and
three_2x2_top (-0.10) fell as far.

What each lever carries (all minus all-without-it, paired by draw, on the photographed sets):

| lever | carries | read |
|---|---|---|
| W wear and age | +0.092 (+0.030 to +0.134) | carries it: 6532 +0.11, 6660 +0.13, 6657 +0.03, 6 of 6 each |
| E rounded edges | +0.024 (+0.004 to +0.051) | 6532 only (+0.053), as in photoreal18 (+0.027) |
| K camera | +0.015 (-0.017 to +0.040) | 6657 only (+0.037) |
| F focus | -0.020 (-0.083 to +0.024) | nothing; 6532 is better without it |
| C plastic | -0.026 (-0.046 to -0.006) | costs: the cream fit loses 6532 again |

The words agree. With W out, wear stops being a photo tell (0.17 to 0.01) and so does "variation in the
plastic" (0.12 to 0.00).

**Nothing becomes a default.** W is the photographed sets' history (thirty-year-old, handled plastic):
bench content. A user's new model is not dusty or yellowed. E helps one set, and photoreal18 measured
three_2x2_top -0.106 with it on a close-up, so as a default a close-up would get worse. The port was taken
back out (3e36ec52d), because even off it moves the default bytes by up to 6 levels on 0.23% of
pixels. The close-ups' own wear and camera are bench content too: W costs three_2x2_top and black_2x4,
and K costs grey_1x3. The car is in no arm, and its pictures are the same bytes in every arm.

The sets still stand at 0.12 to 0.21 against their photographs' 0.93. The tells no lever touched are now
the most named:

- the stage: seamless pure white with an idealised soft shadow, named in 0.99 of the verdicts, while the
  photographs' shadows are a photo tell in 0.83;
- the edges ("crisp, uniform edge bevels", 0.90);
- the wear itself, read as "procedural-looking micro-scratches".

The judge now names a render tool more often (0.30 to 0.40).

## 5aa. The stage measured from the photographs, and played-with plastic as a choice (photoreal26)

5z left the stage as the most named tell. So this round measured it from the photographs, not from
the judge. On each photographed set, and the same way on our draws (bench/results/photoreal26-2026-11-26,
scripts/stage26.py), it measured:

- the open floor's brightness and how it falls off;
- the shade's profile: how much darker the floor is at 0-1, 1-2, 2-4, 4-8, 8-16 and 16-32% of the
  model's height from it, how wide it reaches, and its colour;
- the parts' colour bounced onto the floor;
- the shade pixel for pixel against the photograph, whose camera each shot is fitted to.

What the photographs show, against src:

- **The floor.** 6532's and 6660's is clipped white, as ours is. Neither falls off.
- **The shade.** It is fainter and narrower than ours. On 6532 its rings are 1.6, 0.6 and then 0 L*;
  ours were 6.3, 4.3, 2.6 and 1.4.
- **Its colour.** It is lavender (a* +2 to +4, b* -2), where ours was a daylight fill's blue (a* 0,
  b* -3).
- **Bounce and gloss.** 6532 has a warm glow under its yellow front. No bounce or gloss lever reaches it.
- **Where the shade falls.** It lies under the chassis, away from the camera. Ours falls toward the
  camera, cast by the tent's low soft boxes behind the model.
- **6657 and 6512.** 6657 is daylight on a beige board, with a hard cast shadow. 6512's "photograph" is
  a render on a grey gradient. Neither is the tent's stage.

**The fit.** The floor alone was fitted, through new bench levers (RenderSettings `floor_boxes`,
`floor_over`, `floor_key`, `floor_shade`, `floor_bounce`, `floor_f0`, `floor_rough`), so the model's own
light was kept. The best setting was:

- the sweep exposed further past white (2.4 for 1.6);
- more of the key on the floor (1.5);
- the shade most of the way to lavender (0.8).

| error from the photographs | 6532 | 6660 | red_slope | trans_round | three_2x2 |
|---|---|---|---|---|---|
| shade, pixel for pixel (L*), src | 1.29 | 1.01 | 0.38 | 0.26 | 1.64 |
| shade, fitted | 0.88 | 0.90 | 0.30 | 0.20 | 0.98 |
| shade's tint (a*b*), src | 2.4 | 4.3 | 2.0 | 8.3 | 2.5 |
| shade's tint, fitted | 0.7 | 2.4 | 0.3 | 6.3 | 1.6 |

What did not help:

- Taking the soft boxes off the floor moved the shade the right way, but made it twice as dark
  under 6660.
- The bounce and a glossier floor moved nothing.
- The tables, black_2x4, grey_1x3 and green_plate_macro, are untouched byte for byte.

**The judge did not move.** One pool, photoreal16's solo judge, ten shots, draws 11 to 16, 2 trials by
4 rounds, seed 261:

| against src (95%) | photographed sets | close-ups |
|---|---|---|
| the fitted stage | +0.005 (-0.001 to +0.013) | +0.002 (-0.024 to +0.023) |
| the fitted stage, Played with | +0.176 (+0.058 to +0.287) | -0.207 (-0.412 to -0.018) |

The sets did not move beyond the interval, so **the stage is not a default.** The levers stay at
photoreal19's values unless asked, and a picture without them is byte for byte src's.

The words say why. "Soft, idealised shadow" is a render tell in 0.98 of the fitted stage's set
verdicts, and the photographs' "soft, natural contact shadows" are a photo tell in 0.96. The same
shade is named for whichever verdict the plastic has already decided. Played with takes it to 0.91.

**Played with, as a choice.** photoreal25's wear and age are now Render's Plastic row (RenderSettings
`plastic`, StudioRender `PLAYED_*`):

- **New** is the default. A person's model is new, and the default bytes do not change.
- **Played with** draws age 1.0, handling 1.0, dust 0.4 and seating 2.5, at Best in the Product look.
  Any of the four asked for by number still wins.

On the sets it is +0.18 (6532 +0.21, 6660 +0.26, 6657 +0.06, each in 6 of 6 draws), and "yellowed"
becomes a photo tell. On new single parts it costs: grey_1x3 -0.60, black_2x4 -0.47, three_2x2_top
-0.19. That is why it is a choice for a model that has been played with, and never the default.

## 5ab. The stud logo's hand, and Played with in the browser (photoreal27)

**The logo is right.** The judge called black_2x4's logo "mirrored" in 27 to 46 of 48 verdicts
(photoreal26's pool), and never the photograph's. Turned by the same angle, the render's stud and the
photograph's both read "LEGO" upright, left to right, and three_2x2_top's top view reads upright in
both. The text runs along the stud's +z with its letters' tops toward +x, and z × x is +y, toward the
eye: right in the part's own space, and Godot's space is LDraw's turned, never mirrored. Only the path
tracer draws a logo (the raster's parts have plain studs), so there was nothing to fix. What the judge
reads as mirrored is near upside-down text with crisp, doubled strokes.

**Played with where nothing traces rays.** A browser, the simpler graphics mode, a card without ray
tracing and a picture on nothing all draw Best by averaging raster frames, and Played with drew there
as New. Now the raster's Product plastic draws it from the same RenderSettings levers
(`StudioRender._raster_wear`):

- `plastic_body.gdshaderinc` under `PLASTIC_PRODUCT` takes `wear_age`, `wear_dust` and
  `wear_handling`, and copies the tracer's own wear: whites and greys yellowed, each part its own amount
  (a number per part from where it stands on the stage, `wear_stage`); handled patches; finger marks;
  hairline scratches; and knocked edges. Where the coat is worn, the gloss is blurred rather than
  taken away.
- Dust is only what Played with adds beyond New's. The tracer's New already carries `PRODUCT_DUST`'s
  film, and the raster's New stands for it. The whole of `PLAYED_DUST` turned every top milky, three
  times the tracer's shift from New. The tracer's motes come out of its denoise as part of the film,
  so here the film takes their share evenly. Drawn sharp, they read as grit on every top.
- The stage seats each part as the tracer seats its copy, by `PathTracer.seat`.
- New's uniforms are 0, so its bytes are as before: byte for byte against the baseline on all eleven
  shots drawn.

The note under Plastic no longer says Played with needs path tracing.

**The stud logo in the browser.** The judge named "studs with no LEGO logo" in 332 of the browser's 480
New verdicts. The raster's Product plastic now raises the tracer's logo (`stud_logo`, stroke for stroke,
the same way round) at Best only (`stud_logos`, `StudioRender._raster_logos`). Best's 32 averaged
frames resolve letters finer than a pixel, where Quick's and Good's single frame would alias.

**What the judge said of the browser's Best.** photoreal16's solo judge, the ten shots, one draw (the
raster draws the same picture at every draw: 11 and 12 match to 2 pixels in a million), 6 trials by 8
rounds, 48 verdicts a picture, three pools (seeds 271, 272 and 273). Every browser picture sits at the
floor: 0.03 to 0.17 called a photograph, against the photographs' 0.93.

| against New (95%) | all shots | close-ups | sets |
|---|---|---|---|
| Played with, pool 1 | +0.010 (+0.001 to +0.024) | +0.016 (+0.001 to +0.038) | +0.001 |
| Played with, pool 2 | +0.009 (+0.001 to +0.023) | +0.016 (+0.003 to +0.036) | 0.000 |
| New with the logo, pool 2 | +0.006 (-0.000 to +0.017) | +0.012 (+0.002 to +0.026) | -0.001 |
| New with the logo, pool 3 | +0.007 (+0.000 to +0.019) | +0.013 (+0.002 to +0.030) | -0.001 |
| Played with and the logo, pool 2 | +0.019 (+0.003 to +0.040) | +0.031 (+0.006 to +0.061) | +0.002 |
| Played with and the logo, pool 3 | +0.019 (+0.003 to +0.041) | +0.032 (+0.007 to +0.063) | +0.001 |

The judge names the studs (no logo, plain) as a render's tell in 331 and 327 of New's 480 verdicts, and
in 114 and 99 once the logo is drawn; Played with's 318 become 110 and 112. It reads the logo as
"mirrored" in 71 of 960, all but 5 on black_2x4: from that camera the word is upside down, as it is in
the photograph, and both read LEGO turned half round. green_plate_macro gains the most (+0.045 and
+0.055; +0.092 and +0.097 with Played with). No shot falls in both pools by more than the pools differ
on an unchanged pair: set_6532's Played with is -0.001 in one pool and -0.004 in the other.

## 5ac. Best path traced in the browser, on the visitor's card (photoreal28)

**What runs.** The desktop's own tracer, not another one. `tools/web/tracer_port.py` turns
path_tracer.glsl's raygen and closest hit into one GLSL ES 3.00 fragment shader at the export
(tracer.js beside index.html). The raygen's main becomes a fragment drawing a band of rows into two
RGBA32F targets, the running sum and the guide, read back the next pass. The closest hit becomes a
function, the storage buffers become data textures 2048 texels wide, and `traceRayEXT` becomes a walk
of two-level trees that `page_tracer.js` builds in the page: one per shape (binned SAH), and one over the
placed parts. The same Scene, Pass and Resolve blocks, the same samples by their own index and the seed,
and the same plain, marked and photo versions. `PathTracer` gives the page what it gives the card on
the desktop (`PageTracer`, base64 one way and JavaScript buffers back). No tracer of anyone else's is
in it, so no licence is to be recorded: it is our own shader text, ported by our own script, with our
own trees. tracer.js (about 420 KB) is fetched only when a path-traced Best starts, so a first visit
loads nothing more: the first screen's scripts are the same 220 and 7,390,694 bytes
(`start_closure.closure`, before and after).

Where the browser has no WebGL2 float targets, or draws without a graphics card (SwiftShader,
llvmpipe: minutes a picture), Best stays frames averaged and the result says which. `?tracer=on` asks
for the tracer anyway, `?tracer=off` turns it off.

**The same picture as the desktop's.** At the same seed the browser's tracer draws the desktop's Best
sample for sample. On the card through EGL (`gpu28.py`, the shaders and textures the page gets), the
four close-ups differ from the desktop's draw 11 by 0.05 to 0.09 of 255 on average, under 0.01% of
pixels by more than 8. The desktop's own draws 11 and 12 differ by 0.3 to 1.7, 0.5% to 5% of pixels.
black_2x4's white mirrored top, the logos, the terrazzo and the focus are all there. On a set
(set_6532, sheets/set_6532.jpg) the raster's grey ground and waxy plastic give way to the
desktop's white studio, glossy plastic, clear headlights and soft shadow, and the browser's picture
and the desktop's cannot be told apart by eye.

**The first compile.** A shader has no calls, so each `trace()` is copied in where it is called, and
the closest hit with it. A shadow ray's walk through clear parts reads only which part and how far, yet
it carried the whole moulded surface (logos, wear) into seventeen places. The card's first compile
took 11 s to link and 47 s more at the first draw, and Chrome's GPU process would sit through it. That
walk now asks for the bare hit (`RT_BARE`, the port's own flag). The walk itself was copied in
too: through_masked held two of them, the solid parts and then the clear parts' faces, and it is
copied into every shadow ray, so 34 of the shader's 37 walks were there. One `walk()` in a loop
now does both, leaving 20. On llvmpipe its pictures are the same to the bit. On the card they
differ by 0.03 of 255 on average, in 1% of pixels: float rounding on the clear parts' paths.
The photo version's first compile with no shader cache, on a loaded box (gpu28.py, the link and
then GL_COMPLETION_STATUS_KHR, as the page waits): 16.6 s + 124.6 s before, 14.5 + 100.2 with
`RT_BARE`, 4.7 + 49.2 with the one walk. And it traces 2.4 to 2.6 times faster: a set
1,130 → 473 ms a sample a megapixel, a close-up 205 → 77, measured in turn A B A B in one lease.
A browser without KHR_parallel_shader_compile could only learn whether the tracer compiled by
asking for its link status, which waits out the compile on the page's own thread. There Best
stays frames averaged, and the result says the page would freeze.

**Pacing.** A pass is given only after the last one's fence has signalled. It is a band of rows sized
to 12 ms of the card where the browser times the card's work (EXT_disjoint_timer_query_webgl2, in
Chrome). Firefox and Safari do not time it, and there the frames' gap paces it. The browser holds the
next frame until the card has drawn this one, so a pass is always done by the next frame however long
it took. The page's own frame is timed first, over three frames given no pass. The band grows while
frames come within 6 ms (or 35%) of it and shrinks past 18 ms (or 100%) more. At 60 a second that
is the 22 and 34 ms it was first given. A fixed 22/34 ms starved the tracer wherever the studio's
own frames were slow (25 a second, or SwiftShader): the band sat at its smallest. A picture shown
part way down a block divides each part by its own count, and Finish now waits for the block to
reach the last row. Through the script's fetch, the first compile and the metering, the dialog
said "setting up the model 0%". It now says what it waits on.

**The bench reset the card.** The bench's first harness gave the card whole pictures of a set in one
pass, past the kernel's 10 s, and the ring was reset four times (15:42). The page never gives a whole
picture. The bench now gives bands of about 150 ms.

**Time to a clean picture.** On this box's RX 6700 XT, with the shipped shader, a sample of a
megapixel takes 58 to 78 ms for a close-up and 408 to 649 ms for a set. red_slope takes 337 and
three_2x2_top 278 (much of the picture is the bright, rough backdrop), and trans_round 443
(clear plastic). The default Best is 1920x1080 and the tracer has 12 ms of each 16.7 ms frame. So
a close-up's 256 samples take about a minute here and a set's 6 to 8 minutes. A mid laptop's card is
about a quarter of this one. In a 30 s Best it reaches about 35 samples of a close-up and 4 to 6 of
a set. SwiftShader is the floor, and it does not trace unless asked (`?tracer=on`). On the bench
page at 256x215, its first sample came after 26 s and 8 samples after 81 s. Its frames came every
16.7 ms (p95 20.5) except one of 8.1 s at the first draw, where SwiftShader compiles the shader in the
GPU process. In the app it meters the light at 20 s a sample.

**The judge.** photoreal16's fixed solo judge, as photoreal17 to 27 ran it: 6 trials of 8 rounds,
each picture scored against the browser's raster, intervals by bootstrap over trials. Pool c28, nine
shots, the browser's tracer at 256 samples:

| | close-ups | sets |
|---|---|---|
| raster | 0.051 | 0.034 |
| tracer, 32 samples | 0.385 | 0.045 |
| tracer, 256 samples | 0.723 | 0.057 |
| desktop Best | 0.775 | 0.057 |

Against the raster, shot by shot, the tracer at 256 is ahead beyond its interval on every shot.
Close-ups +0.672 (+0.528 .. +0.803). The four sets +0.007 (+0.005 .. +0.009), +0.039, +0.036 and
+0.011. Against desktop Best it is within 0.012 on eight of the nine. The ninth is three_2x2_top
(0.444 against 0.683, and 0.370 against 0.653 in pool a28). Its two pictures are 0.28 of 255
apart, nothing over 30, so the judge is telling apart pictures no one could. Pool d28 put the
desktop's draws 11 and 12 side by side on that shot and on black_2x4. The two desktop draws were
0.076 and 0.173 apart, and the tracer was as far from draw 11 (-0.183 and +0.165). Over the two
shots the tracer scored 0.609, draw 11 0.618 and draw 12 0.493.
At 32 samples nothing has settled: grey_1x3 scores 0.105 against 0.820 at 256. The guided clean
leaves a fine grain in the shadow and on the dark brick (sheets/grey_spp_crop.jpg), and the judge
reads it as a render. Pool e28 added 128 samples. At 128, every set, trans_round, green_plate,
red_slope and three_2x2_top are within 0.010 of 256. black_2x4 is 0.154 short and grey_1x3 0.689
short: grey_1x3 scores 0.113 at 32, 0.119 at 128 and 0.808 at 256. The judge wants about 256
samples of a close-up before its number stops moving.

**30 s on a mid laptop: not yet.** Pool f28 judged what such a Best leaves (`laptop28.sh`). Each
shot was drawn at the default Best's 2.07 megapixels, at the samples a card a quarter of this one
reaches in 30 s: 33 to 45 of a close-up, 7 of red_slope, 9 of three_2x2_top, 4 to 6 of a set. Then
it was made the judge's size. Against the tracer at 256: green_plate +0.010, black_2x4 +0.045,
three_2x2_top +0.265 (the judge again), trans_round -0.011, but grey_1x3 -0.502 and red_slope
-0.658. The sets score 0.032 (0.027 .. 0.038), the raster's 0.033: in 30 s on such a card a set
has nothing over the raster, and it looks grainy (sheets/laptop30.jpg). So this round is NO-GO on
its own bar. Waited for, the browser's Best is the desktop's. Finished at 30 s on a modest card,
a set is not. What is left is a clean that holds at 4 to 8 samples: an edge-avoiding filter over
several passes, guided by the normals and albedo the tracer already writes, in place of the one
7x7 pass. Then f28 again.

## 5ad. Denoised in the browser, and never worse than the raster (photoreal29)

**The filter.** The desktop's only denoiser is the resolve's one 7x7 guided pass (`cleaned()`),
which wants about 256 samples. The browser now goes past it with SVGF's spatial part
(`src/render/page_denoise.frag`, run by page_tracer.js before the resolve). There are five à-trous
passes, 1, 2, 4, 8 and 16 pixels apart, on a 5x5 B3 kernel. The ported tracer sums two more targets
for it. u_more holds the eye's first hit: its albedo and its depth along the camera. u_even holds the
even samples' light and kind apart from the odd ones. So each pixel has two halves of its samples.
Their difference is the pixel's measured noise, never an assumed one, and the passes carry that
variance on, weights squared. Two neighbours are averaged as far as they are alike in light (in units
of that noise, blurred 3x3), albedo, normal, depth (against the surface's own slope) and kind
(plastic by lightness, clear plastic, the sweep, nothing).
Three things the pictures taught:

- SVGF divides the light by the albedo and filters that. Here the clear coat's white reflection,
  divided by a saturated blue's red channel, came back fifty times over and turned the white print
  on a minifig's overalls pink. The light is filtered as it is, and the albedo is an edge stop.
- An edge out of focus is a band of pixels, each a mean of the part and what is behind it, from 1
  to 5 samples. By luck some are all part and some all backdrop, and their guide is as noisy as
  their light. Every stop held them apart, and the blurred edge stayed torn. Where the halves of
  most pixels round a pixel met different kinds, only the light stops the filter, in units of how
  the band's light varies. A print's line is two pixels wide, a third of those, and stays sharp.
- Each pass is drawn in bands of half a megapixel. On this box's card a pass over 2 Mpx takes
  9-27 ms in all, so about 100 ms on a mid laptop's card.

**Never worse.** Best in a browser draws Best's frames averaged first (10% of the bar) and keeps
showing them while the trace refines behind ("Path tracing behind this picture: N of 256 samples").
Each second the page measures what the denoise leaves on the model (`PageTracer.gauge`: the halves'
noise after the passes, relative to the light, over a 4x4 grid of every 16x16 pixels). The cells
are copied into a buffer behind a fence and read a second later, once the card has drawn them, so
the page's thread never waits on the card for the measure (read at once, the traced page on
SwiftShader was held 2.4 s once); an older measure is grainier, so the switch only comes later.
The end's decision measures and reads at once. It shows
the traced picture only once that is under `StudioRender.TRACED_NOISE`, and then says "Path
traced, still refining". Finish now, a lost context or the end keep whichever picture is better,
and the result says when it kept the frames.

**The judge** (pool g29: photoreal16's solo judge, 6 trials x 8 rounds, the ten shots). Each shot
was drawn as a mid laptop's 5, 15 and 30 s leave it (f28's sample counts at a sixth, a half and
all of them; `laptop29.sh`, one `gpu --brief` job a shot), then denoised. d is the light stop at 8
standard deviations, e at 4.

| label | close-ups | sets |
| --- | --- | --- |
| raster | 0.047 | 0.033 |
| d, 5 s | 0.450 | 0.031 |
| d, 15 s | 0.587 | 0.036 |
| d, 30 s | 0.600 | 0.046 |
| e, 30 s | 0.653 | 0.049 |
| tracer, 256 samples | 0.655 | 0.057 |

Against the raster, shot by shot, both 30 s arms are ahead beyond the interval on every shot. The
sets with e: +0.010, +0.015, +0.036 and +0.003. With d: +0.011, +0.007, +0.022 and +0.010. f28's raw
30 s sets had scored 0.032 against the raster's 0.033. At 30 s, e on the close-ups is the tracer at
256 (0.653 against 0.655). grey_1x3, f28's worst at -0.502, scores 0.884 against 256's 0.824.
At 5 s a set has one sample. Two sets are below the raster (-0.004 and -0.005, beyond the
interval) and two tie it. So at 5 s those sets must keep the frames.

**Where to switch.** With d, every draw that left 0.059 or less (`laptop29`'s measure, the app's
own) scored at or over the raster: at 15 s the sets by +0.001 to +0.005, at 30 s by +0.007 to
+0.022. Every set's first sample left 0.166 or more. So `TRACED_NOISE` is 0.1, and at a mid
laptop's pace a set switches at its second or third sample. A close-up switches at its first
measure (0.010 to 0.032 at 5 s), and so does the clear round (0.033, +0.009). red_slope's first
sample left 0.218 and scored +0.103: it keeps the frames a few seconds longer than it had to.
Pool h29 judged e at 5 and 15 s too. There set_6532 at 15 s was 0.002 under the raster (beyond
the interval) though it left only 0.043, where d's draw left 0.040 and scored +0.005. e is ahead
at 30 s, but no level of e's noise separates its draws as cleanly. So the page filters with d
(`DENOISE_TUNE`, light stop 8).

Bar by bar: the 30 s draws, denoised, beat the raster beyond the interval on every close-up and
every set. What Render shows at 5, 15 and 30 s is the raster where the trace left over 0.1 and the
trace where it left under, and in g29 every one of those scored at or over the raster. The first
screen is the same 220 scripts and 7,390,694 bytes. Sheets: `sheets/grey_1x3.jpg`,
`sheets/set_6532.jpg`, `sheets/red_slope_2x4.jpg` (the raster, raw and denoised at 30 s,
denoised at 5 and 15 s, and 256).

What is left. The à-trous leaves a faint grid in a shadow on white at 5 samples. An edge out of
focus is softer than raw but still not smooth. Both show only at twice the judge's size. The
desktop's Best still has only the 7x7 pass. It traces at 256 on a card that traces rays, so it
does not need this, but it could use the same filter for Finish now.

## 5ae. A whole set beside its photograph: the scene first, then a high-key exposure (photoreal30)

**The tells.** photoreal16's solo judge on the four sets, today's desktop Best (pre261) over four
draws, 192 verdicts (pool p1, `bench/results/photoreal30-2026-11-27/scripts/tells30.py`). The share of
verdicts naming each, render tells:

| tell | share |
| --- | --- |
| plastic pristine, no wear or dust | 0.99 |
| shadow soft, idealised | 0.95 |
| backdrop a seamless white | 0.94 |
| plastic one flat colour and gloss | 0.94 |
| seams between parts too even | 0.74 |
| no sensor noise | 0.63 |
| edges crisp, bevels identical | 0.58 |
| light even, CG | 0.52 |
| clear parts glassy | 0.48 |
| focus, depth of field | 0.44 |
| minifigs | 0.40 |

Looked at beside the photographs, three things were wrong before any look: 6532's model stood 6%
too large and to the left of where its photograph has it; 6657's photograph is lit by a hard sun
from behind and to the right, its shadow falling to the left, where ours came from the other side;
and every white part was darker than the photographs'. On 6660's door the photograph reads 254, 249,
237 and ours 215, 213, 200 (the card metered at `PHOTO_EV` draws a white part's lit side at L 86; the
photographs have theirs at the paper's own white, as a high-key product photograph does). Two tells
are the models' own and left: 6660's antennas stand up where the photograph's lie back, and the
photographed minifigs face the camera.

**The scene first.** `tools/photoreal/shots.json` now has the photographed sets (thirty years old)
played with (`"plastic": "played"`, Render's own Played with) and 6532 framed as its photograph (zoom
1.461, shift -0.023, 0.008, from the model's box in both). 6512's picture is a render and stays New.
6657's daylight turned to 230 degrees cast its shadow to the left as the photograph's falls, but the
daylight's sun is low where the photograph's is high: the shadow came out long, a glare ran along
the nose, and the judge put 6657 lower in both pools that had it (pool p5, the same draws with and
without: 0.16 against 0.23; p4, fresh draws: 0.147 against today's 0.219). So its light stays as it
was.

**Then the looks** (pool p2: 3 trials x 3 rounds, four draws an arm, the photographs and
photoreal29's tracer at 256 in the same pool; the sets, mean p):

| arm | sets | against the scene matched |
| --- | --- | --- |
| photoreal29's tracer at 256 (g29: 0.057) | 0.059 | |
| today's desktop Best, today's bench | 0.161 | -0.066 (-0.192 .. +0.007) |
| c: the scene matched | 0.227 | |
| c + parts moulded 0.5 LDU under the grid | 0.190 | -0.037 (-0.130 .. +0.022) |
| **c + half a stop high-key** | **0.316** | **+0.089 (+0.015 .. +0.177)** |
| c + a whole stop | 0.176 | -0.052 (-0.225 .. +0.067) |

- **High-key** (`RenderSettings.high_key`, `StudioRender.PRODUCT_HIGH_KEY` 0.5, `_meter_card`): the
  card where the model stands is metered half a stop past `PHOTO_EV`. 6660's door draws 227, 226, 221.
  It took "plastic one flat colour" from 0.98 to 0.77 and "shadow idealised" from 0.97 to 0.76. A
  whole stop washed the colours out and lost what half had gained.
- **Only on paper.** Beside the close-ups (pool p3), half a stop greyed the black 2x4 on leather in
  every draw (0.64, 0.50, 0.77 to 0.15, 0.08, 0.17) and held the parts on white. A product
  photograph on a table is exposed for the table, so high-key is a paper backdrop's (`PAPER_WHITE`
  or lighter): on a coloured one the card is kept, and the three table close-ups draw byte for byte
  as pre261's.
- **Moulded under the grid** (`RenderSettings.clearance`, `PathTracer.clearance`, `_narrower`): a real
  brick is 7.8 mm on an 8 mm grid, so each part was drawn 0.5 LDU narrower across, about its middle,
  each instance's own transform (parts under 10 LDU across untouched). The slot showed, the judge
  did not move ("seams too even" stayed at 0.74), so `PRODUCT_CLEARANCE` is 0, a lever for asking.

**The bar** (fresh draws 21-24, 3 trials x 4 rounds, today's tracer at 256 as base; sets from pool
p6 on the final tree and bench, close-ups from p4, which 6657's light does not touch):

| | sets | 6512 | 6532 | 6657 | 6660 | close-ups |
|---|---|---|---|---|---|---|
| today's tracer at 256 (photoreal29's g29) | 0.061 | 0.036 | 0.090 | 0.079 | 0.041 | 0.651 |
| today's desktop Best (pre261) | 0.173 | 0.035 | 0.201 | 0.212 | 0.242 | 0.652 |
| photoreal30 | **0.399** | 0.036 | 0.633 | 0.233 | 0.694 | 0.669 |

Sets against today's tracer +0.337 (95% +0.076 .. +0.609), against today's desktop +0.226 (+0.008 ..
+0.444). Close-ups against today's tracer +0.018 (-0.056 .. +0.101), against today's desktop +0.017
(-0.008 .. +0.047): within. 6512's photograph is itself a render and nothing reads it as a
photograph, so it holds every column at about 0.036.

**What a person's render gained.** The bar's arms differ in the scene as well as the renderer: the
bench now plays with the three old sets and frames 6532 as its photograph, which Render already
offered. The renderer's own share is high-key's +0.089 (+0.015 .. +0.177) over the matched scene
(pool p2); the rest of the +0.226 over today's desktop is the bench matching its scenes. Compare
rounds on the same scenes from here on.

Sheets, each set's photograph beside today's tracer at 256, today's desktop Best and this round's
(draw 22), in `bench/results/photoreal30-2026-11-27/sheets/`: `set_6532.jpg`, `set_6660.jpg`,
`set_6657.jpg`. The first screen is
the same 220 scripts and 7,399,110 bytes.

What is left. The plastic is still read as pristine in nearly every verdict, played with or not,
and the shadow on white as soft. The photographs' sets show dust in the studs' corners and a matt
haze on the most handled faces that Played with draws fainter. photoreal29's à-trous filter is not
yet the desktop's: its raygen would sum the albedo, depth and even samples as page_tracer.js does,
and the five passes run as a compute shader before the resolve.

## 5af. The browser's denoise on the desktop, and the shadow on white (photoreal31)

**Not merged (NO-GO).** The filter and `floor_rise` below live on branch `photoreal31` (eb8fc82d5) only;
the app keeps the 7 x 7 and has neither setting. This section is the round's record.

Every arm here is drawn on photoreal30's bench (`tools/photoreal/shots.json` as photoreal30 left it:
the old sets played with, 6532 framed as its photograph, high-key on paper), at Best's 256 samples,
fresh draws 21-24 for the sets and 21-23 for the close-ups. Each arm is that file with one key added
to every shot. The judge is photoreal16's solo judge, 3 trials x 4 rounds (192 verdicts an arm on the
sets, 216 on the close-ups), base today's desktop Best (t31: pre261 with photoreal30 merged). Results and scripts are in
`bench/results/photoreal31-2026-11-27/`.

**The denoise built.** The raygen sums what the eye first met (its albedo and depth) and the even
samples apart, as page_tracer.js does (`path_tracer.glsl`'s `more` and `even`). page_denoise.frag is
a compute shader, `path_tracer_denoise.glsl`: the light and its variance from the two halves, five
à-trous passes 1, 2, 4, 8 and 16 apart between two pictures in turn, then the light and coverage,
seven dispatches. With the filter on, the resolve reads its output in place of `cleaned()`.
`tools/web/tracer_port.py` swaps the browser's in, and `tests/test_page_tracer.py` holds them. The
first draws had no filtered light: an untyped list given to a typed `Array[RDUniform]` dropped the
filter's uniform sets. The lists are typed now.

**Judged against today's 7 x 7** (the light stop is how far apart in the noise's standard
deviations two neighbours' light may be and still be averaged; the browser's is 8 at its 4 to 8
samples):

| arm | pool | sets | against t31 | close-ups | against t31 |
| --- | --- | --- | --- | --- | --- |
| a31: light stop 8 (the browser's) | p1, p2 | 0.110 | -0.293 (-0.553 .. -0.037) | 0.555 | -0.128 (-0.253 .. -0.019) |
| l4: light stop 4 | p3 | 0.164 | -0.227 (-0.439 .. -0.021) | | |
| l2: light stop 2 | p3, p4 | 0.357 | -0.034 (-0.252 .. +0.122) | 0.567 | -0.096 (-0.285 .. +0.049) |
| l1: light stop 1 | p3, p4 | 0.259 | -0.132 (-0.396 .. +0.007) | 0.579 | -0.083 (-0.288 .. +0.052) |
| t31: today's desktop Best | | 0.391 to 0.404 | | 0.663 to 0.683 | |

By shot (p3 and p4), l2 against t31:

| | 6512 | 6532 | 6657 | 6660 | black_2x4 | green plate | grey_1x3 | red slope | three_2x2_top | trans round |
|---|---|---|---|---|---|---|---|---|---|---|
| t31 | 0.035 | 0.590 | 0.234 | 0.706 | 0.658 | 0.804 | 0.777 | 0.894 | 0.772 | 0.071 |
| l2 | 0.033 | 0.748 | 0.290 | 0.357 | 0.490 | 0.815 | 0.907 | 0.888 | 0.233 | 0.069 |

At 256 samples the 7 x 7 leaves a faint grain on a flat face, and the judge reads it as a camera's.
At the browser's stop the filter takes it, and "no sensor noise" rose from 0.43 to 0.76 of the
verdicts, with the plastic read flatter. A lower stop keeps more of it. At 2 the sets tie within
the interval, with 6532 and 6657 up, but 6660 loses half (its verdicts name "studs lack logo") and
three_2x2_top loses two thirds (looked at close, the red top has scratch-like marks and specks the
7 x 7 draws fainter). No stop met the bar: no worse on the close-ups, and better
on the sets beyond the interval. So the desktop's Best keeps the 7 x 7 and the filter is a lever:
`RenderSettings.denoise_light` (`StudioRender.PRODUCT_DENOISE_LIGHT` 0, `PathTracer.denoise_light`).
At 0 the resolve takes a negative denoise as the 7 x 7's, and the filter's four pictures are a pixel
each, so a render that does not ask pays nothing for it (they are about 530 MB at 4k). Today's bench
drawn by default is byte for byte t31's, close-ups and sets, and asked for at 2 byte for byte l2's.
Asked for, the seven dispatches took 66.3 ms on the card at 4k (`pathtrace_probe`, which holds them
under 150 ms).

**The shadow on white.** Mapped in bands of lightness beside the photographs
(`shadow_bands31.py`), a photograph's shade is deepest right under the model and gone a little way
out. Ours is lighter under the body and a faint grey all round it, because the tent's walls and
boxes send light in low, from near the floor's horizon. That light reaches under a raised body and
greys a wide ring. `RenderSettings.floor_rise` (`photo_gloss.z`, `PRODUCT_FLOOR_RISE` 0) fades the
tent's light on the floor from nothing at the horizon to all of it at `FLOOR_RISE` (a sine of 0.5)
up, so the floor is lit from above, as the panel lights it. It is general, with no per-set light.

| arm | pool | sets | against |
| --- | --- | --- | --- |
| r31: a31 + floor_rise 1 | p1 | 0.115 | a31 +0.005 (twins of 4 identical pictures: -0.011, the pool tells 0.014) |
| s31: l2 + floor_rise 1 + floor_key 2 | p5 | 0.407 | l2 +0.043 (-0.011 .. +0.140) |
| t31 in the same pool | p5 | 0.396 | l2 +0.038 (-0.105 .. +0.246) |

The core under the body darkened and the ring cleared, and "shadow idealised" went from 0.69 to 0.64.
The sets did not move beyond their interval (6660 0.352 to 0.538, 6532 0.761 to 0.749, 6657 0.285
to 0.307), so floor_rise stays 0, a lever.

The bar's probes and flows are in FINDINGS.txt. Sheets, each photograph beside today's desktop Best and
this round's arm, in `bench/results/photoreal31-2026-11-27/sheets/`: `set_6532_l2_d21.jpg`,
`set_6660_l2_d21.jpg`, `set_6660_s31_d21.jpg`, `black_2x4_l2_d21.jpg`, `three_2x2_top_l2_d21.jpg`.

What is left. The tells the judge names on the sets are still the plastic's pristine faces (0.98),
the seamless white (0.95) and its flat colour (0.66), not the clean. A denoise for the desktop's
fewer samples (its window's Best while it gathers) may still take the filter, and is unjudged.

## 5ag. Light under the skin (photoreal32)

**Not merged (NO-GO).** The lever below lives on branch `photoreal32` (b604613d4) only; the app has
no such setting. This section is the round's record. Bench, base, judge and draws are photoreal31's
(5af): photoreal30's `shots.json`, Best's 256 samples, sets drawn 21-24 and close-ups 21-23, the solo
judge at 3 trials x 4 rounds, base today's desktop Best (t31). Results and scripts are in
`bench/results/photoreal32-2026-11-27/`.

**What the photographs' faces carry that ours do not** (measured on the bench's photographs beside
t31 at the judge's frames: `measure/`, `look/`, scripts `faces32.py`, `boxes32.py`, `shade32.py`):

- A colour's lightness spreads wider across a photographed part: the red slope's middle half spans
  5.9 L* in its photograph and 1.3 in ours; black_2x4's grey 16.0 against 7.1.
- A photographed red keeps its hue as it lightens (h 37 to 45 from L* 10 to 70 on the red slope, 37-39
  on three_2x2_top's). Ours turns pink in its lightest pixels (h 31 and 27 at L* 60-80 on the slope,
  32 in three_2x2_top's lightest tenth). A lit yellow is lemon in ours (h 96-100 on 6512, 6532 and
  6660, against 89-95 in the photographs); 6532's and 6660's shaded yellows are amber in the
  photographs (h 72-77) where ours are 77-83, though 6512's go the other way.
- Flat tops carry a finer texture: black_2x4's black 2.1 times ours, grey_1x3's white 3 times. The red
  slope's moulded grain is the other way round (ours 1.5 times the photograph's).
- At a set's scale (`look/c6660_door.jpg`): dust specks and a fibre on 6660's windscreen, a lit white
  edge soft and luminous, faint seams. Ours has crisp edges, darker seams and a spotless windscreen.

**Built: light under the skin.** ABS is lit from inside. Light goes in under the clear skin, scatters
off the pigment and comes out a little way off, so a shade's edge softens in the part's own colour
and a white stays bright in its shade. At the eye's first plastic hit, a share of the samples
(`RenderSettings.subsurface`) light the hit at a point drawn round it from Burley's normalised
diffusion (2015). Its mean free path is `subsurface_reach` LDU over 1.85 - A + 7|A - 0.8|^3 for each
channel's albedo A, so a red's fringe is red and a white's is wide. A short bare probe finds that
point on the part's own skin. The body's diffuse is weighed there by the profile over the draw's
chance, and the gloss is lit there too, a hair from the hit. A point past an edge finds no skin, and
the hit lights itself. The browser's port takes the same code. It is general, has no per-set
content, and at 0 draws no random number. Lit the first way (the gloss at the hit, the body under the
skin, two lights a sample), a set took 1.4 to 1.8 times as long.

The second form also made the desktop's shadow rays, the walk through clear parts and the probe
bare. They ran the whole closest hit (moulding, logos, grain) only to be told whether something
was there; the closest hit now returns at once when the payload asks for a bare hit, as the port's
walk already did. Today's bench drawn with the lever at 0 matches t31 to within 1/255 on a few
pixels (6512, 6532 and 6660 on one to three rows; three_2x2_top 0.025% of pixels, at most 2). The shader's
arithmetic was reordered. The six other pictures are byte for byte. The car did not get measurably
faster.

**Judged** (pool s1 the sets, c1 the close-ups; u3 and u6 the lever at 1 with reach 3 and 6 LDU):

| arm | sets | against t31 | close-ups | against t31 |
| --- | --- | --- | --- | --- |
| t31: today's desktop Best | 0.318 | | 0.696 | |
| u3: reach 3 | 0.268 | -0.051 (-0.119 .. +0.003) | 0.668 | -0.028 (-0.088 .. +0.019) |
| u6: reach 6 | 0.309 | -0.010 (-0.058 .. +0.036) | 0.686 | -0.009 (-0.044 .. +0.022) |

By shot: 6532 0.459 / 0.318 / 0.386 (t31 / u3 / u6), 6660 0.555 / 0.487 / 0.596, 6657 and 6512
level; black_2x4 0.744 / 0.592 / 0.676, three_2x2_top 0.789 / 0.715 / 0.734, the grey, green and
red slope a hair up. trans_round, which has no opaque plastic, drew byte for byte in all three arms
and scored within 0.003 (the pool tells 0.005 apart). The tells on the sets did not move: plastic
pristine 0.99 / 0.98 / 0.97, uniform colour 0.82 / 0.89 / 0.83, seamless white 0.92 / 0.94 / 0.92.

**Why it moved nothing.** At the judge's 1024 pixels a set is about one LDU a pixel. The profile
softens a shade's edge by a pixel or two, and the studio's light is broad, so a face's light barely
changes across it. A set drawn with it at reach 6 differs from t31 by 0.36 to 0.83/255 on average,
as t31's own draw 21 differs from its draw 22 (0.36 to 0.90). On the close-ups (ten pixels an LDU) the stud's shade side and the
slope's grain soften, and black_2x4 and three_2x2_top read a little less real. The probe looks only
along the hit's normal, so the light that goes round an edge (a lit face glowing into the shaded
face beside it, the clearest sign of a translucent part) is left out, by design of the cheap probe.

**Time.** The car at Best (`photoreal_probe --car --car-under --car-reach`, interleaved with
pre261's, two rounds, median of three): pre261 5.42 and 6.69 s, the branch at 0 5.95 and 7.22,
reach 3 5.47 and 7.40, reach 6 5.65 and 11.68. The box drifted between rounds. The sets, not
interleaved, against t31's draws: reach 3 1.29 times, reach 6 1.45 times. Both are over the 1.15 bar
on the sets.

**Browser and desktop.** The page's tracer (tracer_port.py's GLSL ES with page_tracer.js's packing,
run on the card through EGL as in photoreal28) drew the red slope at reach 6 from the desktop's own
capture, 256 samples. The two agree in the mean (each channel within 0.3/255) and by eye, but differ
by 2.1/255 a pixel, 13% of pixels by more than 8, where photoreal28's pair differed by 0.05 to 0.09.
Averaged over 4 to 16 pixel blocks they differ as two desktop draws of the shot do (0.75 to 0.40
against 0.75 to 0.25): the same picture from parted random streams, not a bias. A control at today's
defaults was queued on the card and stopped unrun. Nothing merges, so this bar decided nothing.

**Next.** The largest measured gaps are not in the plastic. A colour's lightness spread and hue in
the light come from the light and the camera's curve: the reds' pink and the yellows' khaki are
where the light is strongest. The plastic's next step is the light that goes round an edge: probes
along the two tangents as well as the normal (King et al. 2013), with the edge's own normal there.
At a set's scale, dust and fine scratches on clear parts are what a windscreen shows. A hazed
windscreen was tried in handled plastic (5u) and moved no set; sharp specks were not.

## 5ah. A shelf's dust, and the window a part mirrors (photoreal33)

The lead's read of photoreal32's black_2x4 sheet named five tells, largest first: the room a black
part mirrors, wear, edges, focus, the floor. This round measured all five on the bench, built the two
largest, and judged them as photoreal31 did (5af): photoreal30's `shots.json`, Best's 256 samples,
sets drawn 21-24 and close-ups 21-23, the fixed solo judge at 3 trials x 4 rounds, base today's
desktop Best (t31, still pre261's renderer). Results and scripts are in
`bench/results/photoreal33-2026-11-27/` (`measure/`, `sheets/`, `solo_*`).

**Measured** (photograph against t31 at the judge's frames; `scripts/measure33.py`,
`tools/photoreal/reflect_measure.py`):

| tell | measure | photograph | t31 |
| --- | --- | --- | --- |
| 1 the room mirrored | black_2x4 top over its side | +7.42 stops | -1.22 |
| | green_plate's top over its side | +3.05 | -1.04 |
| | black_2x4's top, L* | 65 | 12 |
| 2 wear | the sets' fine texture, sd of L* a 2 px blur takes out (6532 red, yellow, blue; 6660 red, blue) | 2.8, 1.0, 4.0; 1.7, 1.6 | 1.4, 1.4, 1.9; 1.4, 1.8 |
| | the judge's set verdicts calling the plastic clean | 0.00 | 0.75 |
| 3 edges | the line of light along an edge, px wide (grey_1x3's top edge; three_2x2_top's stud rim) | 10.2; 3.5 | 3.9; 2.1 |
| 4 focus | an edge's width behind the part over on it (black_2x4; green_plate) | 1.95; 4.33 | 0.87; 3.09 |
| 5 floor | black_2x4's leather, thin dark lines (ridge p90/p50) | 5.5 | 25.7 |

The room is the largest gap by far on the two close-ups photographed by a window; the studio table
(red slope, +1.77 against +1.47) and the daylight grey 1x3 (+0.95 against +1.18) are near their
photographs already. On the sets the judge's commonest tells after the white background are "no
dust or scratches" and the clear parts.

**Built: dust specks on played plastic** (path_tracer.glsl `mote_at`, `mote_amount`). A set that has
stood on a shelf carries sharp grit and fluff a tenth of a millimetre to half a millimetre across on
every top and windscreen, where photoreal4's soft dust film is never a point. One speck in a 2 LDU
cell's chance, its size and pale or dark colour from the cell's hash and the part's own number, laid
flat on the face it lands on. Its amount is the dust asked for times the age squared: Played with
(age 1, dust 0.4) has them all, a new part none, the close-ups' slightly aged parts (age 0.3, dust
0.5 to 0.6) a ninth to a seventh as many.
Tops take them, sides an eighth as many, a clear part's skin 0.6 as many, where it hides what is
behind it. The browser's port takes the same code. Three bugs found on the way:

- A speck was a sphere kept inside its cube, and a part's faces lie on whole LDU, on the cubes'
  sides: no speck met a face. It is now measured across the face, on a grid set off whole LDU.
- `surface_of`'s normal is the triangle's as its file wound it, out of the part or into it; a speck
  asked for one facing up and met none on the 6660's hood. A level face now takes them either way.
  photoreal4's dust film reads the same normal the same way and so lies on only some tops; it is
  left as the judge has seen it all along (a next step to measure).
- A clear part's scratches were read at whatever its mirrored ray met, not at the glass.

**Built and taken out: the window's room mirrored.** photoreal14's large source (5r), on by default
on a studio table, was given to the window and daylight places. Daylight lost its sun's shadow (the
6657) and blackened the grey 1x3's sides, so it went at once. By the window it closed the measured
gap: black_2x4's top +6.07 stops over its side (photograph +7.42), green_plate's +2.52 (+3.05). The
judge then read the black 2x4 as a render in 36 of 36 verdicts (t31: 3 of 36; 0.72 to 0.03). Its
logos, legible at last, were called mirrored in 34 (they are not, 5ab), and its top a CG mirror in
25: one flat white, where the photograph's has a gradient across it and its studs' tops mirror the
window too. The green plate rose a little (0.84 to 0.90). It is not kept.

**Judged** (s1 the sets; c1 the close-ups; b33 the specks with the window source, c33 the same with
specks up to 1 mm in a 3 LDU cell, branch `photoreal33c`; d33 the specks alone, this branch):

| arm | sets | against t31 | close-ups | against t31 |
| --- | --- | --- | --- | --- |
| t31: today's desktop Best | 0.302 | | 0.679 | |
| b33: specks, window source | 0.631 | +0.328 (+0.105 .. +0.474) | 0.640 | -0.040 (-0.310 .. +0.117) |
| c33: larger specks, window source | 0.647 | +0.345 (+0.106 .. +0.534) | 0.567 | -0.112 (-0.358 .. +0.047) |
| d33: specks (pool c1d, its own t31 0.687) | (b33's pictures) | (b33's) | 0.784 | +0.097 (+0.068 .. +0.127) |

By set (t31 / b33 / c33): 6532 0.459 / 0.877 / 0.895, 6657 0.225 / 0.723 / 0.814, 6660 0.491 / 0.887 /
0.846; 6512, new plastic and so speckless, drew byte for byte in every arm and scored 0.035 in each.
The judge names what it sees: "dust specks on the dump bed and tires", "uneven scuffed gloss on the
red". The share of set verdicts calling the plastic clean (`scripts/pristine33.py`, which reads
"clean" only of the plastic) fell from 0.75 to 0.28 (b33) and 0.25 (c33), and those naming its age
as a photograph's evidence rose from 0.29 to 0.71 and 0.75. No set is lit by the window, so d33's
sets are b33's, byte for byte (drawn again at draw 21 to be sure), and b33's set result is d33's.

By close-up (t31 / b33 / c33): black_2x4 0.722 / 0.032 / 0.032, green_plate 0.839 / 0.902 / 0.891,
grey_1x3 0.781 / 0.926 / 0.842, red slope 0.887 / 0.923 / 0.924, three_2x2_top 0.767 / 0.846 /
0.606, trans_round 0.080 / 0.210 / 0.109. The larger specks read as blobs on three_2x2_top's tops.
d33 against its pool's t31, every close-up higher: black_2x4 0.868 / 0.741, green_plate 0.916 /
0.821, grey_1x3 0.923 / 0.818, red slope 0.927 / 0.885, three_2x2_top 0.849 / 0.777, trans_round
0.219 / 0.079 (photographs 0.97, 0.95, 0.95, 0.92, 0.87, 0.89). Close-up verdicts calling the plastic
clean fell from 0.20 to 0.04.

**Time.** The car at Best (`photoreal_probe --car`: Product, 1280x720, 256 samples, three renders a
run), pre261 and this branch interleaved, three rounds: pre261's medians 5.10, 5.51 and 4.80 s, the
specks' 4.77, 5.06 and 5.30 s (0.98 times). A new part asks for no speck and `mote_at` returns at its
first line. A first timing ran against a pre261 snapshot whose `.godot` was copied from this branch's
tree, so its imported tracer was this branch's (an imported RDShaderFile is what runs, not the
`.glsl`); it is not counted. `scripts/snap33.sh` now takes `SNAP_FROM`, and pre261's snapshot copies
the pre261 worktree's import.

**The browser's Best and the desktop's agree** (`scripts/pair33.sh`: what the desktop gave its tracer
at draw 11, packed as `page_tracer.js` packs it, run through `tracer_port.py`'s GLSL ES on the card at
256 samples): black_2x4 differs from the desktop's by 1.6/255 a pixel on average and 0.26/255 over
16 px blocks, set_6660 by 0.15/255 and 0.13/255, every speck in the same place on the hood and the
windscreen (`sheets/pair_*_desktop_page.jpg`). The port needed no change.

`render_open_check`'s first open (the Render dialog's draft in a software-drawn browser, budget 250
ms a frame) ran over by 2 to 97 ms on the final export in 6 of 7 turns, and pre261's export, run at the
same moment, over by 49 ms in 1 of 4: the longest frames 192 to 347 ms against 211 to 299. The draft
links the same six programs at the same sizes in both, and the page's tracer is not fetched until
Best is asked for, so nothing this round changed runs in it; the frames wait in `getParameter` on
the browser's GPU process, with the box loaded by other projects' runs.

**Checks** from a locked snapshot of the final code: pathtrace_probe 20 ok, product_render_probe 18,
render_probe 55, lights_probe 102, motions_render_probe 33, none failed. source_probe fails only on
its time, the car's Best on a table under an absolute 2.9 s: run beside pre261's snapshot, the final
code went over on one table of four (the desk, 3.51 s), pre261 on three (the desk 3.44, leather 3.30,
terrazzo 3.18); every other check passed in both (30 and 28 ok). `product_render_flow` fails the same four checks as pre261 (the red glass 0.39, 0.39 and 0.33% red
against 0.5%; on white the model 1.5% of the picture against 2%).

**Next.** The window's room is still the largest measured gap, and a source alone is not it: the
photograph's top mirrors a window with a gradient across it and a stud's top mirrors it too, where
ours drew one flat white and black studs. The leather's cells are named in 34 of t31's own 36
black_2x4 verdicts, though they called it a photograph. Then the dust film's tops (above) and the
edges' line of light.

## 5ai. The window a part mirrors, as a room, and the leather's grain (photoreal34, not kept)

This round built 5ah's two "next" tells, the window room and the leather, and judged each against
today's desktop Best (d33, pre261 with photoreal33) as 5ah did: Best's 256 samples, close-ups drawn
21-23, the fixed solo judge at 3 trials x 4 rounds. Neither is kept: the room lost by far, the
leather changed nothing the judge could see. Results, sheets and both levers as patches
(`window_room34.patch`, `leather34.patch`) are in `bench/results/photoreal34-2026-11-28/`.

Only the black 2x4 and the green plate stand on a table under Window light, and only the black 2x4
on leather; red_slope_2x4 was drawn in every arm at every draw and came out byte for byte d33's, and
no set stands on a table or in the window's light. So each lever was judged on the shots it changes.

**The room** (`tools/photoreal/room_by_window.py`, kept as a bench tool). The loft hall is
photographed from the middle of its room: its windows reach 23 degrees up, and a camera looking down
at 40 degrees sees a level top mirror the plaster above them (0.27 times the panorama's mean). The
tool draws the panorama again from a table by the window: the room taken as a box of the size its
photograph shows, each way from the table met with the box's walls, the photograph read where that
point of the wall is, and turned so the window stands behind the model, a little to its left, as
StudioRender's turn puts it whatever the camera's heading. The sun through that window (800 against
a sky of 50 to 100) is clipped to the sky's level, or it puts a hard glint on every satin stud top.
How near the window is was set by the photographs: from 1.2 m the window lit the table less, the
exposure rose to meet it, and every top mirrored the sky at white (the black 2x4's top 0.97, the
green plate's 0.84; photographs 0.32 and 0.35); from 0.6 m the tops measure as the photographs do:

| measure (draw 21) | photograph | d33 | the room at 0.6 m |
| --- | --- | --- | --- |
| black_2x4 top over its side | +7.42 stops | -1.22 | +5.41 |
| black_2x4 top | 0.32 | 0.01 | 0.50, a gradient across it |
| green_plate top over its side | +3.05 | -1.04 | +2.49 |
| green_plate top | 0.35 | 0.14 | 0.36 |

The judge (pool cu34, 72 verdicts an arm) called it a photograph far less: 0.203 against d33's 0.889,
-0.686 (-0.824 .. -0.536). The black 2x4 was called a photograph in 0 of 36 verdicts (d33 36 of 36):
its top and studs "chrome-like", "mirror-chrome", and its logos, now legible, "mirrored" in 33 (they
read as the photograph's do: `sheets/logo_*`). The green plate fell from 36 to 12, its top grey under
a sheen that covers the whole plate, where the photograph's sheen lies over part of a green top.
Measured right and judged wrong: in the photograph the stud tops stay dark while the top around them
shines, where ours mirror the window as brightly as the top does (why theirs stay dark is not
measured here). A window mirrored at the photograph's strength is
not, alone, what makes a black brick read as a photograph; d33's dark top already does.

**The leather** (`table_height` and `table_paper`, kind 2). 5ah's cells had creases cut a cell's width
in, thin dark lines round every cell (ridge p90/p50 25.7, the photograph's 5.5). Here the pebbles are
1.6 mm across, fall softly into shallow creases, and the larger are parted again by finer creases at
0.45 of the size; the colour darkens a little in the creases. Ridge 12.2. Judged alone (pool le34, the
black 2x4 on the loft hall as before, 36 verdicts an arm): 0.880 against d33's 0.881, -0.001 (-0.016
.. +0.016); both called a photograph 36 of 36, the floor named as a pattern in 17 verdicts against
21. Free, and no gain the judge can show while d33's black 2x4 is called a photograph every time.

**Not reached:** the edges' line of light and focus on the close-ups. The close-ups judged here are
near their photographs already (d33 0.88 to 0.89 against the photographs' 0.96 to 0.97); the sets
(0.63, 5ah) hold the room to grow, and in photoreal33's set verdicts the white seamless background,
clean plastic and even light are named far more than edges (about one in five).

## 5aj. ABS mirrors blurred: the photograph's width, and what it costs (photoreal35, not kept)

5ai's room had the photographs' brightness and the wrong sharpness: the judge called the black 2x4
"chrome". This round blurred what moulded ABS mirrors to the photograph's width and judged it as 5ai
did (d33 the base, draws 21-23 for close-ups and 21-24 for sets, 3 trials x 4 rounds). It is not
kept. The lever is `bench/results/photoreal35-2026-11-28/gloss_blur35.patch` (with 5ai's room and
leather under it).

**The lever.** A least roughness for moulded ABS's skin (`RenderSettings.gloss_blur`, in the scene's
free `marks.y`), added to each face's own roughness as two blurs add (`(r^4 + b^4)^(1/4)` in GGX
alpha), so a handled patch or a stud's satin top stays rougher. A slope's moulded grain kept its
own: blurred, its glints went and the face read flat. At 0 the pictures are byte for byte 5ai's.

**The width, measured** on the black 2x4 in 5ai's room (draw 21; `breakup_measure.py`'s mirrored
stud: how many pixels the stud's mirror image takes to go from dark to the top's level):

| gloss_blur | stud mirrored, side | stud mirrored, foot | top | green plate top edge |
| --- | --- | --- | --- | --- |
| photograph | 7.3 px | 14.0 px | 0.33 | 7.3 px |
| 0 (5ai) | 1.6 | 9.4 | 0.50 | 3.6 |
| 0.15 | 2.0 | 11.6 | 0.59 | 4.0 |
| 0.20 | 2.8 | 12.4 | 0.64 | 4.8 |
| 0.30 | 4.6 | 14.0 | 0.62 | 5.6 |
| 0.40 | 7.5 | 14.6 | 0.49 | 6.4 |

0.35 was judged. Two arms: s35, 5ai's room with the blur; u35, the blur on the loft hall as pre261
draws Window light. No set stands by the window, so the sets were judged once (s35).

**Judged** (pools cu35, oc35, st35):

| pool | d33 | arm | against d33 (95%) |
| --- | --- | --- | --- |
| black 2x4 + green plate, s35 (room + blur) | 0.896 | 0.359 | -0.537 (-0.824 .. -0.225) |
| black 2x4 + green plate, u35 (blur alone) | 0.896 | 0.899 | +0.004 (-0.005 .. +0.015) |
| the other four close-ups (s35 = blur alone there) | 0.729 | 0.575 | -0.156 (-0.435 .. -0.002) |
| the four sets | 0.635 | 0.653 | +0.018 (-0.005 .. +0.057) |

The blur took "chrome" off the room: 0 of 36 verdicts on the black 2x4 (5ai: 30). But the room's
black 2x4 was still called a photograph 0 of 36 times (5ai: 0): its top is a pale satin grey under a
window that fills it, its logos are lit and "mirrored" in 31 (they face as the photograph's do:
`sheets/black_2x4_logos_photo_s35.png`), and the leather, lit by the window too, is "procedural" in
17. The green plate fell from 36 to 26 under a milky haze.

Without the room the blur changed nothing the judge could see on the window close-ups, and cost the
top-down studio shot its gloss: three_2x2_top 0.849 (36 of 36) to 0.277 (1 of 36), "plastic looks
matte, without real gloss", "uniform flat lighting". Its photograph shows small crisp glints of the
softbox on the stud rims; blurred to the black 2x4's width they spread to nothing. grey_1x3 went
0.926 to 0.879. One set gained: 6657, daylight, 0.741 to 0.816 (its d33 verdicts name "fairly
uniform gloss on the red bricks"); the other three held.

What this says. The photographs disagree with a single roughness: the black 2x4 mirrors a stud
softly, the three 2x2s mirror a softbox crisply. One haze for all ABS can match one of them. And
sharpness is not what makes today's renders read as renders: of d33's 408 verdicts here, 5 name
gloss, a sheen or a reflection at all. They name the background (318, which the photographs share),
clean plastic (327) and even light (165).

Where the gap is, for a later round (d33 against its photograph, this round's pools):
trans_round_1x1 0.21 against 0.90, its tells a faceted, polygonal cylinder silhouette (11 of 36),
idealised refraction, no contact shadow, and a bright cyan where the photographed part is a dark,
aged teal; set_6657 0.74 against 0.95; the black 2x4 0.88 against 0.97. set_6512 is at its ceiling:
its reference is itself a render (0.04, ours 0.04). Edges were named on close-ups only for the
transparent round's facets, and focus only on it and 6512, so 5ah's line of light and focus on
close-ups were not built.

Best's time is unchanged: the car at 256 samples 5.39 s against pre261's 5.73 (medians of three
runs each, interleaved).

## 5ak. What "clean" and "background" mean, round parts drawn round, and a backdrop lit by the key (photoreal36)

5aj counted the judge's tells by kind; this round read the two big kinds, "clean" and "background",
verdict by verdict (d33's 408 against the photographs' 108, photoreal35's pools), sorted each tell
into the first cluster whose words it has, and built two levers: round parts drawn round, which the
lead kept as a general fix (on branch photoreal36; no pool better beyond its interval, so not a GO
on the judge), and the top cluster's, a backdrop lit by the key, which is not kept
(`bench/results/photoreal36-2026-11-28/backdrop36.patch`; the round parts alone are `round36.patch`).

**The clusters** (verdicts naming it, d33 / photograph; `clusters_all.txt` in the results):

| cluster | d33 | photo | where |
| --- | --- | --- | --- |
| even backdrop: "plain clean white background" | 155 | 28 | 6657 47, 6532 37, red slope 34, three 2x2 32 |
| clean plastic: "very clean uniform black faces" | 75 | 0 | 6512 44, black 2x4 15, 6657 13 |
| cut-out white: "pure white featureless background" | 69 | 13 | 6660 39, 6512 18, 6532 11 |
| no shadow: "pure white background with no ground shadow" | 44 | 15 | trans round 34 (its photograph 7) |
| idealised refraction: "idealized clean transparent refraction" | 37 | 0 | trans round 29, 6512 8 |
| saturated colour: "very saturated, uniform green" | 37 | 0 | green plate 19 |
| procedural pattern: "looks almost like a procedural Voronoi texture" | 36 | 0 | black 2x4's leather 23, 6512 12 |
| soft CG shadow, crisp geometry, even light | 22, 15, 12 | 0, 0, 3 | mostly 6512 (itself a render) |

The backdrop clusters are the photographs' too: the judge calls the photographs' white backdrops
"plain" and "clean" and still says photograph (p 0.83 where d33 is so named). Measured, the
photographs' open backdrop does vary more (0.21 to 0.54 stops across it against d33's 0.03 to 0.36),
but 6657's is the only coloured seamless one, and the table's own falloff (5n's table_light) laid
on it darkens the far paper top to bottom (24 radii: 0.47 stops) where its photograph's 0.19 stops
run across the frame; a lever of its own was built after the round parts (below). The other aim
is the clear round brick: 0.21 against its photograph's 0.90, named "faceted, polygonal cylinder
silhouette" in 35 of 36 verdicts.

**Why it showed its sides.** LDraw draws it from 16-sided primitives, and its normals leaned: the
part meshes average a corner's normal by triangle area, and a cylinder's wall is quads each split
corner to corner the same way, so a corner owns a whole quad on one side and half of one on the
other and its normal turns 3.75 degrees along the circle (measured on the 1 x 1 round brick: every
arc's ends leaned unequally). Interpolated across the two triangles of a quad, the wall's refraction
broke into diagonal bands. This is in every look and every round part, not only Best's.

**The lever** (`PathTracer.rounded`, `true_normals`; `RenderSettings.rounding`, PRODUCT_ROUNDING 0.5):
each corner's normal again by its triangles' angles (the quad on each side counts 90 degrees, so it
points straight out; `true_normals` is gone since 5al, where the meshes are made so), then each edge whose ends' normals part as an arc's do is cut at the point on
the curve they describe (Phong tessellation at a half, within 0.06% of a circle's radius), for every
triangle on it so no crack opens, up to three times, wherever its middle lies more than half a pixel
of the picture off the curve at the nearest of that part's bricks. A close-up's round brick goes
from 384 triangles to 2,400 (16 sides to 64); the car, whose studs are under a pixel, from 13,729 to
16,432 in 66 ms, once. The browser draws the same shapes (they are made before PageTracer.shape):
desktop and browser agree on the clear brick and the black 2x4 (mean 1.0 and 1.6 of 255).

**Judged** (fixed solo judge, 3 trials x 4 rounds, base d33; draws 21-23, sets 21-24):

| pool | d33 | r36 | against d33 (95%) |
| --- | --- | --- | --- |
| black 2x4 + green plate | 0.889 | 0.905 | +0.015 (-0.004 .. +0.041) |
| grey 1x3, red slope, three 2x2, trans round | 0.727 | 0.719 | -0.008 (-0.030 .. +0.009) |
| the four sets | 0.633 | 0.628 | -0.005 (-0.030 .. +0.013) |

The tell went: the clear brick's "faceted" or "polygonal" from 35 of 36 verdicts to 12. Its score
did not (0.213 to 0.171, called a photograph 0 of 36 either way): what is left of it is "pure white
background with no shadow" (36 of 36; its photograph is a cut-out with none either), "perfectly
clean transparent plastic with no dust or scratches", "idealized, uniform refraction" (32), and a
bright cyan where the photographed brick is a dark, aged teal. The black 2x4's studs, round at last
(`sheets/black_2x4_studs_zoom.jpg`), took it from 0.864 to 0.895, inside the pool's interval. No
pool is better beyond its interval: NO-GO on the judge.

Best's time is unchanged: the car 6.20 s against pre261's 6.31 (medians of three runs each,
interleaved, the box loaded), and again on the kept code 5.82 s against 6.36.

For a later round: the normals' lean is a fault of the part meshes themselves
(`tools/ldraw/geometry.py compute_normals`, by area), seen in every look; weighting by angle there
fixes it for the raster too, and needs the meshes built again (done in 5al). The clear brick's
remaining tells are its plastic, not its shape.

**The top cluster's lever: a backdrop lit by the key (not kept).** The lead asked for a lever aimed
at "background" before judging again. Where the judge can see it is the coloured paper: a white
paper is exposed past white, so the photographs' and ours read 1.00 across. On a set's floor (the
photo version) the key became a lamp some model radii from the model, towards the staged key:
its light on the paper by the inverse square of the distance and the cosine at the paper, over
what it gives the floor under the model; beyond the sweep, where a way meets nothing, the paper
rising behind as far past it as the sweep reaches, facing the eye. A white paper hides what it
loses, never what it gains. A first try that clamped the paper at its colour did nothing at all:
the near floor gains (clamped) and on 6657, seen nearly level, most of the frame is beyond the
sweep. Measured on 6657 (`backdrop36.py`, the open backdrop's spread in stops, its photograph
0.25): 24 radii 0.16, 48 radii 0.20, 96 radii 0.24; at 48 the black 2x4, green plate and grey 1x3
pictures were byte for byte the same (not the photo version) and the white shots all but so.

Judged with the round parts (rl36, locked snapshot at c7cb4014b, same draws and judge):

| pool | d33 | r36 (round parts) | rl36 (+ backdrop) | rl36 against d33 (95%) |
| --- | --- | --- | --- | --- |
| black 2x4 + green plate | 0.889 | 0.905 | the same pictures as r36 | (as r36) |
| grey 1x3, red slope, three 2x2, trans round | 0.730 | 0.720 | 0.729 | -0.000 (-0.016 .. +0.013) |
| the four sets | 0.633 | 0.634 | 0.578 | -0.055 (-0.173 .. +0.013) |

(The second and third rows are new pools with all three arms, seeds 37 and 38 as before; r36 there
-0.010 and +0.001.) set_6657 fell from 0.738 to 0.509, called a photograph 23 times in 48 where d33
was 45 and r36 46, and the judge still named its backdrop even 48 times in 48: "very clean
seamless gradient backdrop", "noise-free seamless gradient background", "seamless, noise-free
gradient". A smooth fall across the paper is what a Studio or Mecabricks render's gradient
background looks like. The photograph's backdrop is named for something else: "paper backdrop with
uneven gradient and slight noise", "uneven, warm-to-cool ambient light", and it is darker at the
top (the paper rising away from the light), where ours grew lighter (the rise faces the key more
squarely than the floor). The close-ups did not move: three 2x2's paper is light enough to be
partly past white (0.03 to 0.04 stops at any distance). Not kept.

For a later round: what reads as a photograph's backdrop is uneven, not graded: light that falls
away behind the model, irregular (paper that is not flat, a room's light on it), warm to cool, with
the camera's noise on it. A smooth gradient alone is a render's tell.

## 5al. Normals by angle in the part meshes, every look (meshnormals)

**The fault.** `tools/ldraw/geometry.py compute_normals` averaged a corner's faces by area. LDraw
cuts every cylinder's quads corner to corner the same way, so a ring's corner has a whole quad on
one side and half of one on the other, and its normal leaned 3.75 degrees towards the side cut
through it: the top ring one way, the bottom the other, a twist down every wall. Raster Fast and
Good, the site's viewer and the part pictures drew it; only Best put it right, at run time
(`PathTracer.true_normals`, 5ak).

**The change.** Each face counts by its angle at the corner (`_corner_weights`), the standard
angle-weighted normal, which is the same however a surface is cut. A triangle narrower than the
mesh file's 1/64 LDU step counts with the square of its width: by angle alone a near-straight
sliver, whose direction is the rounding of LDraw's four decimals, turned a corner of 46 parts in
3,036 by over a degree (3626bpb3's by 11). The smoothing groups, and so every crease, are decided
by the same code as before. The app's own builder of made parts (`PartForge._normals`) does the
same arithmetic, so a made part is still the pipeline's part byte for byte.

**Measured on the meshes the app loads** (`src/dev/normals_probe.gd`: the round brick, the 2 x 4,
the car's wheel and every car part, 6,612 round corners): the mean lean +3.79 degrees before, every
round part leaning; +0.000 after, the worst part 4624 at +0.007, a single corner at most 0.13 (the
1/64 LDU steps). LDraw's 4-4cyli alone: 3.80 to 0.0005.

**true_normals dropped.** On photoreal36's test set and the car, with the new meshes, it still
turned 23% of corners by over 0.1 degree: of 17,569 such corners, 17,231 by no more than the tilt
the 1/64 LDU steps give their faces, 336 where two colours meet (it sees one surface, so it averaged
half a corner), 2 else. What it changed was its own noise, so it is gone. `PathTracer.rounded`
stays: it finds the arcs from the parts' own normals (the close-up's round brick 384 triangles to
1,952), and Best's time on the car is 5.26 s against pre261's 5.64 (medians of three interleaved
runs, the box loaded: 0.93x).

**The rebuild.** `tools/build_meshes.py --joints-from assets/generated` redraws every part and
keeps its joints byte for byte (15 minutes on 8 workers, not 90). 25,534 of 27,554 meshes changed;
every catalogue field but the mesh name is the same, joints identical, exact shapes carried.
13 parts have 3 to 6 corners one 1/64 LDU step from where they were: two points less than a
thousandth apart, welded into one in one build and kept apart in the other. Counted from the
meshes as edges whose two faces store different normals, hard edges went from 16,691,167 to
16,691,024; per part (`bench/results/meshnormals-2026-11-28/hardflip.json`): 9,604 edges hard only
before, apart 0.5 to 12.5 degrees, are where two smoothing groups meet on a curve: by area they
leaned differently, by angle both point straight out and store the same numbers (4318's ring at
146 LDU, 12.5 degrees apart before); 872 hard only before and 10,256 hard only after are apart
under 0.5 and 0.1 degree (two groups' normals on two sides of the weld's 1/4096 step, no shading
between them); and 77 edges on 31 parts are new and real, 0.3 to
11 degrees: a point LDraw wrote twice a thousandth apart, two welded points to the normals, which
by area happened to get one normal and by angle get two (30361dpsk's printed side: 3.8 and 8
degrees). The weld, not the weighting, is at fault there; welding across the 1/1000 grid's
boundary is the fix, for a later round.

**What it looks like** (`bench/results/meshnormals-2026-11-28/sheets/`, before, after and the
difference x8, Good and Best): on Good the round brick's and the studs' walls lose the twist (up
to 16 of 255 on the wall, the bands following each quad's diagonal); Best is the picture it was,
as true_normals made it so at run time. The car's Best differs most on a highlight on the seat's
edge (38 of 255); its windscreen (3823) is the same within 0.15 degree everywhere but one point of
its frame, whose six corners turn 12.2 degrees (its faces there weigh differently by area and by
angle; true_normals had left it as it was, past its 12 degree bound).

## 5am. Plastic as it photographs: one colour table; clear plastic tried (photoreal37, NO-GO)

photoreal36's judge named, on the render alone, "clean plastic" 75 times, "idealised refraction"
37 and "no shadow" 34 (mostly the clear round brick), "saturated colour" 37 (the green plate); the
lead saw black read navy beside its photograph and clear parts far too saturated, casting no
shadow. This round measured each colour first, then moved the material, never a test part.

**Measured** (pre261 53288c4a2 at draw 21 beside each photograph as the judge is shown it, Oklab;
`scripts/measure37.py`, `measure_base_d21.txt` in the results; close-ups by their faces split at
the median into lit and shaded halves, sets by colour class, the lightest and darkest 30%):

| colour | where | photograph L, C, hue | pre261 L, C, hue |
| --- | --- | --- | --- |
| green | three 2x2's top, lit | 0.547, 0.171, 145 | 0.629, 0.211, 143 |
| green | green plate's top, shaded | 0.511, 0.153, 147 | 0.490, 0.167, 143 |
| blue | three 2x2's top, lit | 0.533, 0.175, 255 | 0.601, 0.182, 253 |
| red | three 2x2's top, lit | 0.567, 0.232, 28 | 0.580, 0.238, 29 |
| yellow | 6512, lit | 0.829, 0.143, 94 | 0.915, 0.192, 105 |
| black | 6512, lit (a, b) | 0.314 (-0.000, +0.003) | 0.310 (-0.003, +0.014) |
| trans yellow | 6660's lights, G/R of sRGB, median | 0.86 | 0.70 |

Green and blue were a tenth too light and green a fifth too saturated; red was right; yellow too
green and too saturated; black's lightness right and its hue blue (b +0.014 against +0.003). The
black 2x4's navy studs are mostly the window's blue sky mirrored, not the albedo. The trans round's
photograph is a dark, aged teal on a cut-out (L 0.41 against our 0.83): not fitted to. The
windscreens (trans light blue) already sat within 0.01 of their photographs' chroma.

**Colour, the arm kept for the judge, not shipped** (w3, on branch `photoreal37` at `8bdf14b1b`:
`src/render/plastic_colour.gd`, `PlasticColour.ALBEDO`): one table of linear albedos keyed by the
palette's sRGB, read by every grade of the product look. It replaced the tracer's own
`PathTracer.PRODUCT_ALBEDO` (5g), which only Best reads: `BrickWorld` drew the product look's copy
of the model in it (`_shown_colour` when `product`), so Fast and Good on the card's raster drew
what Best draws (Good's black swatch, #26292a and blue-grey, became #191918, dE 1.1 from its
target; `product_render_probe`'s swatches wanted the table's colour, not LDraw's); the window look
kept the palette. Judged no better than pre261 (below), it stayed on its branch: photoreal39 took
it out of the clear-part work so that only clear parts differ from pre261, and Best still reads
`PathTracer.PRODUCT_ALBEDO`. Black is neutral (0.0082 a channel; pre261's
Best black leaned blue), yellow's green is 0.50 (the palette's 0.578; 6532's yellow 103 -> 101
degrees, its photograph 96), white warm (0.925, 0.902, 0.872), red photoreal3's fit a twentieth
darker (0.575). Green and blue keep photoreal3's fit, which Best already drew: the photographs
measured them a tenth darker (green also a fifth less saturated), and drawn at that depth (the
second arm, w2, within 0.02 in Oklab of the three 2x2s' photograph) the judge called the bricks
flat and "highly saturated" and scored them 0.85 -> 0.76. On the branch the Cycles reference
(`tools/photoreal/cycles/render.py FITTED`) held the same numbers, and `tests/test_plastic_colour.py`
failed if the two differed.

**Judged** (photoreal16's fixed solo judge, 3 trials x 4 rounds, seed 37, photoreal36's pools:
close-ups at draws 21-23, sets 21-24; pre261 `b37` and its A/A `a37` at draws 31-34 in the same
pools at the same moment; `solo_*` in the results, the second arm's as `solo_*w2`). Against `b37`:

| arm | close-ups cu | close-ups oc | sets | worse than pre261 beyond the A/A |
| --- | --- | --- | --- | --- |
| A/A, beside w2 / beside w3 | +0.004 / +0.004 | +0.002 / +0.001 | -0.043 / -0.021 | - |
| w2: green and blue at the photographs' depth, the clear plastic below | +0.009 (-0.002..+0.025) | -0.039 (-0.086..+0.008) | -0.068 (-0.171..-0.005) | three 2x2s 0.85 -> 0.76, clear round 0.20 -> 0.12, 6657 0.70 -> 0.47 |
| w3: the table as kept, clear plastic as pre261 | +0.009 (+0.000..+0.026) | +0.002 (-0.002..+0.008) | -0.018 (-0.048..-0.001) | none |

The black 2x4 rose in both arms (0.888 -> 0.906, 0.895 -> 0.913; its A/A 0.002); nothing else
moved beyond its A/A. w3 is pre261 within the judge's reach, black a little better: no interval
clear of 0, so no GO. Tells (`scripts/tells37.py`, broad words): w2 cut "saturated" on the green
plate 15 -> 4 and "refraction" on 6512 28 -> 20 while scoring lower; w3's are pre261's
(saturated 65 against 55 and its A/A 68; refraction 57, 57; no shadow 44 against 41 and 54).

**Clear plastic, tried, not kept** (`glass37.patch` in the results, against 53288c4a2; it ported
to the browser's GLSL ES and drew there):
- *A dye band, not one exponential a channel* (`glass_kept`): light keeps the part of a channel
  the dye does not take and exp(-d / 4 LDU) of the rest, the palette's colour at `GLASS_DEPTH`.
  A thick body keeps its hue (6660's trans-yellow lights G/R 0.70 -> 0.76, the photograph 0.86),
  but loses the darker rims a long path through a wall gives: the clear round brick read flatter
  and more "idealised" (0.20 -> 0.12).
- *A shadow through it* (`through_masked`, `glass_crossing`): 1 - Schlick at each face a shadow
  ray crosses, none past the critical angle leaving. On the tent's white floor the clear round
  brick's shadow moved only a little (its darkest tenth 239/248/250 -> 238/246/251): the
  shadow the judge misses there is the cut-out backdrop's, not the plastic's.
- *Rough refraction* (`GLASS_ROUGH`): 0.12 frosted 6660's cab where its photograph shows the
  seat plainly; 0.04 was judged.
- *Counted once*: after a bounce the path marked itself "sharp" at every clear face, so light
  `direct()` had already taken through the part (`through_masked`) was added again at full
  weight: what is under a windscreen is lit about twice and tinted twice (6660's cab floor deep
  cyan). Weighed as any bounce's light, the cockpits went darker, towards what is there, and
  6657 scored lower (0.70 -> 0.47; its A/A's spread 0.12). It is a real double count left in
  pre261: a next round should land it alone, judged, before any glass look on top.

**Probes and time** (w3, 8bdf14b1b, a locked snapshot; pre261 beside it): pathtrace, product_render,
render and photoreal probes 0 FAIL (pre261 fails photoreal's car time on the loaded box, 8.66 s
against 8.4). Best's time, interleaved with pre261 over six rounds, 1.08x by the median round,
where pre261 against itself gave 1.06x; w3's tracer is pre261's shader byte for byte.

## 5an. Light through clear parts counted once, and the paper a windscreen mirrors (photoreal38, NO-GO)

photoreal37 found pre261 counting light through clear parts twice. This round built that fix
alone, measured what it does to every cockpit against its photograph, and modelled the light the
double count had stood in for. Nothing shipped: the fix alone is judged worse on 6660, the
cheap model of the missing light is worse on 6657, and the full model, at or over the A/A on
every shot, makes Best a quarter slower. pre261's tracer stands; the arms are on branch
`photoreal38`.

**Counted once** (`75e45ddbc`; desktop Best and the page's tracer by `tracer_port.py`):
after a bounce, a path marked itself `sharp` at every clear face, so the sky and the tent it then
reached were added at full weight, though `direct()` at the surface it left had already taken them
through the part (`through_masked`). The fix weighs them as any bounce's light (the balance
heuristic), against the way the path left by (`last_way`), not the way it meets the sky after the
part bent it: `direct()` sampled the way it left by, and only that way's weight sums to one with
it. A sibling, the same double count by another road: `on_table` was reset by every clear face, so
a table's source, which `direct()` takes alone off a table, was added again through a clear part;
the fix keeps whether the surface the path left was a table (`left_table`).

The fix changes only shots with clear parts (the five other close-ups are w3's bytes) and makes
them a little darker (-0.017 to -0.026 Oklab L on 0.2-3% of a picture's pixels).

**Measured before judging** (`measure38.py`; each set's cockpit or window, a box of its own in
the photograph and in the render, Oklab, draw 21; `measure_p21.json`). The fix moved four of
seven regions a little further from their photographs, all darker; two did not move, and 6660's
windscreen came closer:

| region | photograph L | pre261 dL | fix dL | paper dL (either arm) |
| --- | --- | --- | --- | --- |
| 6657 canopy | 0.713 | -0.144 | -0.147 | -0.064 |
| 6657 pane | 0.765 | -0.099 | -0.099 | -0.046 |
| 6660 windscreen | 0.750 | +0.015 | +0.007 | +0.080 |
| 6660 cab floor | 0.630 | -0.067 | -0.083 | +0.062 |
| 6660 upper pane | 0.872 | +0.070 | +0.070 | +0.087 |
| 6512 canopy | 0.893 | -0.033 | -0.043 | +0.004 |
| 6532 headlights | 0.860 | -0.071 | -0.092 | -0.048 |

Their spread said why (`veil38.py`, the darkest 2% of L seen through the glass against
the darkest 2% of a black part in the open, a tyre or a skid): in the photographs what is behind
a windscreen sits under a veil, +0.211 (6660), +0.213 (6657) and +0.431 (6512) lighter than the
open blacks, the white backdrop mirrored in the glass. pre261 had +0.033, -0.074 and -0.016, the
fix +0.030, -0.070 and -0.014: a cockpit was as dark as a tyre, and darker at a glance, where a
face mirrors most. A clear face mirrored only the sky and the lights (its own ray, added where it
escaped); where the mirrored way met the paper or a part, it mirrored nothing. The double count
had lifted some of what the missing reflection left dark.

**The missing light, modelled three ways:**
- *The paper and the parts lit in full* (`2a9fcffbe`): at every clear face, `mirrored_light()`
  lights what the mirrored way meets: a part by `direct()`, the paper as the eye sees it with its
  shadows (`paper_seen`: `floor_kept`, `shadow_marked`). The veil becomes +0.244, +0.106 and
  +0.351, and every region in the table moves by the "paper" column (within 0.005 L). The paper's
  colour is the backdrop the judge is shown beside it, so nothing was fitted. But it is a second
  copy of the lights in the shader: Best's car 1.26x by the median round (1.61, 1.26, 1.06), the
  page's first compile with no shader cache 232 s against pre261's 89-91 s, each sample about
  three times as long.
- *The mirrored way followed by the main loop* (`042af7912`): the first clear face leaves its
  way owed and the loop traces it once the path through the glass ends, so there is no second
  copy (the page's first compile 133 s). Yet Best's car took 1.40, 1.66 and 2.19 times pre261's,
  most likely from the owed state the whole loop carries. Its first two judge rounds sat below
  the A/A, and it was stopped there.
- *The paper alone, from the hit the face's ray already finds* (`f5e41da05`): no new trace; the
  paper at its colour and its fall along the sweep, without the model's shadow, and a mirrored
  part still black. The pictures are the full arm's within 0.0001 mean L (0.06-0.6% of pixels over
  0.02); Best 0.85-1.00x, the page's first compile 98 s, each sample as long as pre261's. Where
  the windscreen's foot mirrors paper in the model's shadow, it shows a light wedge
  (`sheets/set_6657_*`, `look/q_6657_zoom.png`), and the judge marks 6657 well down for it.

**Judged** (photoreal16's solo judge; pre261 `b37` and its A/A `a37` are photoreal37's draws,
which pre261 draws today byte for byte; close-ups at draws 21-23, sets 21-24; `solo_*` and
`pershot_*.txt` in the results). Against `b37`, with the A/A beside each at the same moment:

| arm | shots (pool) | all | A/A | the shots that decide |
| --- | --- | --- | --- | --- |
| fix alone | 5 clear (`cl38f`) | -0.029 (-0.061..-0.006) | -0.024 (-0.050..-0.006) | 6660 -0.031 against -0.020 (-0.028..-0.011) |
| fix alone | 6660 alone, 6 trials (`cl38s`) | -0.033 (-0.049..-0.022) | -0.015 (-0.022..-0.009) | worse beyond the A/A, twice |
| paper and parts in full | all 10 (`cl38r`) | -0.006 (-0.030..+0.008) | -0.013 (-0.038..+0.002) | every clear shot at or over; 6660 +0.014 against -0.014 |
| paper and parts in full | 6657 / 6660 alone (`cl38q`, `cl38s`) | -0.090 / +0.008 | -0.069 / -0.015 | both inside or over |
| paper alone | 5 clear (`cl38p`) | -0.047 (-0.111..+0.001) | -0.032 (-0.058..-0.011) | 6657 -0.171 against -0.075 (-0.144..-0.003) |
| paper alone | 6657 alone, 6 trials (`cl38q`) | -0.197 (-0.245..-0.150) | -0.069 (-0.110..-0.029) | worse beyond the A/A, twice; 6660 +0.012 |

The two single-shot pools (`cl38q`, `cl38s`) were declared before they ran, to settle the one
shot each arm had lost. The fix alone's four probes (photoreal, pathtrace, product_render,
render) had 0 FAIL, and Best's car took 0.93x; the Python suite had 0 FAILED with the paper arm.

**Next:** the full arm is the physics, and its cost is the second copy of the lights. Time it
with the mirrored parts left black, so that only the paper with its shadows (`paper_seen`) is
added. If that is cheap, it should carry the veil, 6660 and 6657 together: the shadow is what
the paper arm lacked on 6657.

## 5ao. The paper a clear face mirrors, taken by a share of the samples (photoreal39, NO-GO)

Round 38's Next, built: from a clear face, add only the paper with its shadows (`paper_seen`),
leave mirrored parts black, add no second copy of the lights. The desktop tracer and the page's
are one source (`tracer_port.py`). The branch carries round 38's double-count fix
(`a09adf76f`) under it. Nothing shipped. The last arm holds or wins every set's cockpit against
its photograph and keeps the page's first compile, but Best's car takes 1.11x on the card, and
trans_round_1x1 is judged worse beyond the A/A. pre261's tracer stands; the arms are on branch
`photoreal39`.

**Drawn at once, it cost the card its registers.** The first arm (`67cb691d7`) let the eye's first
clear face, where its mirrored ray met the paper, run the shadow catcher's own code on that paper
(weight `f`), and then sent the path on through the face. The catcher was not copied: the same
call sites served both. It won 6660 (+0.021 and +0.020 against A/As of -0.016 and -0.018), 6657
and 6512 on both pools (`cl39a`, `cl39b`), but Best's car took 1.33x on the card (4 pairs,
1.08..1.54). One shadow ray in place of the catcher's estimators (a reservoir over its lights and
sky, `ac011f828`) cost as much: 1.24x in two pairs, 1.32x beside pre261 in a triplet. The card's
statistics (`RADV_DEBUG=shaderstats`) show why. The ray-gen shader spilled 686 VGPRs before and
1374 with the mirror (small version 114 and 270), and its latency rose 1.66x. The path going on
through the face (`from`, `way`, `carried`, `inside`, `absorb`) and the paper's weight stayed live
across every trace the catcher makes, where on the paper seen straight on all of that is dead. The
cost was the live state, not the rays.

**The eye's first face alone left trans_round dark inside.** That arm lost trans_round_1x1 on both
pools (-0.102 and -0.077 against A/As of -0.031 and -0.008), beyond the A/A. Its outer wall
mirrored the paper, but the stud's inner faces, seen through the wall, kept pre261's dark arcs
right beside it. Round 38's full arm mirrored at every clear face and held that shot.

**A share of the samples.** Now, at every outer clear face on the eye's path whose mirrored ray
meets the paper, a share of the samples as large as the face's reflectance (`min(f, 0.9)`) turns
down the mirrored way. The next step's own trace finds the paper, and the shadow catcher draws it
as it draws the paper seen straight on, since a path through clear parts is still `straight`. The
rest go on through, carried up by `1 / (1 - share)`. The expected picture is the first arm's
(both branches weighed). Which samples take the paper is spread evenly over each pixel's
(`paper_pick`, a golden-ratio sequence on the sample index from a per-pixel start, remapped at each
face), so the share a pixel takes is the face's to within a sample and no grain is added. Nothing
new stays live but that one number. The catcher and its estimators are the double-count fix's
again, with no new trace site, so the page gains no walk loop (its photo shader 125,884 bytes;
pre261 122,819, with the double-count fix). Spills: 788 and 127 against pre261's 686 and 114, and
latency 1.04x and 1.00x.

**Judged** (`photoreal.py solo`, 3 trials x 4 rounds, against `b37` with the A/A `a37` beside
it; per shot in `pershot_cl39*.txt`). The split arm (`a2e875e99`), the 5 clear shots twice:

| shot | `cl39g` split | `cl39g` A/A | `cl39h` split | `cl39h` A/A |
| --- | --- | --- | --- | --- |
| set_6660 | +0.026 (+0.018..+0.035) | -0.019 | +0.028 (+0.021..+0.036) | -0.016 |
| set_6657 | -0.021 (-0.077..+0.031) | -0.035 | -0.006 (-0.047..+0.033) | -0.075 |
| set_6532 | -0.006 | -0.022 | -0.010 | -0.011 |
| set_6512 | +0.003 | -0.002 | +0.001 | -0.003 |
| trans_round_1x1 | -0.056 (-0.081..-0.032) | +0.037 (-0.020..+0.100) | -0.066 (-0.094..-0.040) | -0.006 (-0.050..+0.044) |

The veil is what the photographs show: 6660 wins beyond the A/A on both runs, as round 38's full
arm did, and 6657 now holds with its shadow. trans_round still loses, by less than with the eye's
first face alone (-0.102 and -0.077), and the sheets show where. At its outline the brick's
outer wall meets the eye at a grazing angle, its reflectance near one, so most of those samples
take the paper and the rim fades into the white backdrop. In the photograph, and in pre261, that
rim is the brick's darkest line. The whole set (`cl39z`, all ten shots): 0.712 against
pre261's 0.720 (-0.008), the A/A -0.020, so the set holds; trans_round again -0.076 against an A/A
of -0.022 (-0.063..+0.020). The non-clear close-ups, byte for byte pre261's, moved by at most
0.006, which is the judge's own noise.

**Timed.** Best's car (`cartime39.gd`, the card's own timestamps, one `gpu --brief` job a run,
adjacent pairs with the order turned): the split arm 1.114x on the card, median of 6 pairs
(1.077..1.350); its own time 0.97x. Above 1.05x on all six pairs, though the one adjacent A/A of
pre261 against itself gave 1.135, so the box's noise is that large; the same-moment pairs did not
run within the bound. The page's first compile, one pair at the same moment: 123.0 s against
pre261's 130.9 s (0.94x); the eye-first arm with one shadow ray took 1.93x. An arm with the
mirrored paper ending its path (`08065c32e`, no floor gloss after it) was imported and snapshotted
but not timed within the bound. Nothing changed byte for byte where nothing is clear: the five non-clear
close-ups are pre261's (draw 21). The four probes were stopped once the timing had failed.

**Next:** two things, both measured before any arm. The time: the split keeps the registers, so
what remains is the work of the samples that take the paper (the catcher's estimators, then the
floor's gloss path) and the spills the double-count fix brought (788 against 686). Time the fix
alone against pre261 at the same moment. Then cost the paper samples by `paper_pick`: count them
on Best's car, and time them with one shadow ray each, which now adds no live state across the
path. The look: measure the rim of each clear part in its photograph (the band one pixel inside
the outline, Oklab L against the paper) and what the paper reaches sideways. A real sweep ends,
and past it a grazing wall mirrors the dark room. If the rim is dark because the paper ends,
bound the mirrored paper to the sweep's real extent, which is a property of the scene, not of
trans_round.

## 5ap. The mirrored paper only where the photographs show paper (photoreal40, NO-GO on time)

Round 39's Next: bound the mirrored paper to where a photograph shows paper. The branch
`photoreal40` carries round 39's split arm (`a2e875e99`) and its record under it. Nothing shipped.
The second arm wins or holds every clear shot against its A/A twice, trans_round_1x1 included for
the first time since round 38's full mirror, but Best's car takes 1.06x on the card against a
bar of 1.05x.

**Where the mirrored ways land.** A diagnostic render coloured each clear face by where its
mirrored ray met the sweep. On trans_round_1x1 the face mirrors the floor towards the camera, the
side rims the floor beside and behind the brick, and the shoulder and the stud's top ring the
wall; only the bottom ring mirrors floor the picture shows. On 6660 the windscreen and the roof
panel mirror the wall behind the model, the cab's side window the floor towards the camera, and
the trans-yellow studs' tops the wall. Bounding the paper to the picture's frame (a first try,
not judged) took nearly all of it from the sets, the windscreen's veil with it.

**Arm 1 (`a552c3449`): the rise and the floor the picture shows.** A mirrored way that meets the
floor past the picture's edge gets the room's light (`lit_from`), as a way that meets nothing
does. The rise behind the model and the floor in the picture stay paper. No new trace: the test
is on the hit the mirrored ray already finds (`in_frame`). The rims went dark again, as in pre261
and the photograph, and the sets held. But the judge still put trans_round as far below pre261 as
round 39 did. And 6660's trans-yellow studs kept round 39's cream: a quarter of each stud's own
pixels (yellow in hue) under chroma 0.10, against 6 to 7% in the photograph and 4 to 5% in pre261
(`studs40.py`, Oklab). Both are top faces that mirror the wall high above the model, over the
picture's top edge.

**Arm 2 (`38d080004`): the rise only up to the picture's top edge.** Nothing says a real sweep
reaches that high; the photographs show paper up to the frame. Above the line where the
picture's top edge meets the wall, the rise is the room's. The windscreen keeps its veil, so what
it mirrors lies beside the picture, below that line. The studs' tops and trans_round's shoulder
go dark, as in the photographs.

Judged (`photoreal.py solo`, 3 trials x 4 rounds against `b37`, the A/A `a37` beside it; per shot
in `pershot_cl40*.txt`), the five clear shots twice for each arm:

| shot | arm 1 `cl40a` | `cl40b` | arm 2 `cl40c` | `cl40d` | A/A (c, d) |
| --- | --- | --- | --- | --- | --- |
| set_6660 | +0.022 | +0.025 | +0.011 (+0.003..+0.019) | +0.011 (+0.001..+0.021) | -0.017, -0.018 |
| set_6657 | +0.025 | +0.018 | +0.008 | +0.016 | -0.108, -0.078 |
| set_6532 | -0.001 | -0.005 | -0.009 | -0.010 | -0.019, -0.020 |
| set_6512 | +0.001 | +0.000 | +0.001 | +0.002 | -0.003, -0.003 |
| trans_round_1x1 | -0.057 (-0.081..-0.033) | -0.069 (-0.089..-0.049) | +0.024 (-0.003..+0.052) | +0.016 (-0.019..+0.052) | +0.011, -0.033 |

The A/As of arm 1's pools were -0.013 on 6660 both times and -0.004 and -0.005 on trans_round.
Arm 2 is the first since round 38's full mirror at or above pre261 on trans_round, and 6660 wins
beyond its A/A, by less than arm 1. Studs on 6660 (draw 21; back stud, front stud): the
photograph L 0.900 / 0.889, chroma 0.171 / 0.173, cream 7% / 6%; pre261 0.845 / 0.806, 0.171 /
0.160, 4% / 5%; arm 1 0.880 / 0.855, 0.145 / 0.144, 26% / 24%; arm 2 0.850 / 0.822, 0.169 /
0.161, 5% / 6%. Arm 2's studs have the photograph's chroma, a little darker than it, as pre261's.

**Timed at the same moment.** Round 39's adjacent pairs could not tell 1.05x: one adjacent A/A
gave 1.135. Two `gpu` jobs that meet once both are granted waited behind the other slot's
40-minute probes, and the first pair met 80 s apart. So each pair is one `gpu --brief` job
running both renders at once (`carpair40.sh`): pre261 started first in odd pairs, the arm in
even ones, each followed by an A/A pair of pre261 against itself. Best's car (`cartime40.gd`, the
card's own timestamps, median of three renders a run), 6 pairs each:

| | arm / pre261, card | its A/A, card |
| --- | --- | --- |
| arm 1 | 1.050 (1.027..1.067) | 1.011 (0.978..1.020), spread 0.042 |
| arm 2 | 1.060 (1.022..1.085) | 1.009 (0.983..1.033), spread 0.050 |

The two arms compile to the same code (844,568 bytes, 804 spilled VGPRs, against pre261's
835,388 and 686), so the split arm's own cost is about 1.05x to 1.06x on the card. Every pair of
either arm is above its A/A's median. Static latency (`RADV_DEBUG=shaderstats`, no cache): arm 2
2,233,608 against 2,164,370 (1.03x), the small version 1.00x. The page's first compile was
queued and not reached within the bound; arm 2's page shader is 127,472 bytes against
pre261's 122,819 and round 39's 125,884, which compiled at 0.94x. Non-clear close-ups byte for
byte pre261's at draw 21 for both arms (`bytes.txt`).

**Next:** the look is there; the time is not. What costs the 5% is the split's paper samples
going on through the catcher's estimators, and the spills the double-count fix brought (804
against 686). Time the double-count fix alone against pre261 the same way (one lease, both at
once), and count the paper samples on Best's car by `paper_pick`. If the fix's spills are most of
it, keep the live state across the catcher's traces down (the reflected way and its weight)
before anything else. Arm 2 is the look to keep.

## 5aq. Round 40's look at pre261's time (photoreal41, GO)

Round 40's Next: find where its 6% went and cut it at its cause, the look unmoved. The branch
`photoreal41` carries round 40's arm 2 (`38d080004`) and record (`8939eb09b`), and the cut
(`1bc14e757`).

**Where the time went.** The card's own compile statistics can be had without the card: RADV's
null device (`RADV_FORCE_FAMILY=navi22`, `RADV_DEBUG=shaderstats`, no shader cache) compiles the
imported SPIR-V exactly as the RX 6700 XT does, matching round 40's on-card numbers to the byte
(`rtstats.c`, a pipeline with the tracer's layout; `stats41.sh`). The photo version's raygen,
which Best's car is traced with:

| | spilled VGPRs | code bytes | scratch VMEM | static latency |
| --- | --- | --- | --- | --- |
| pre261 | 686 | 835,388 | 2,685 | 2,164,370 |
| the double count's fix alone | 740 | 838,084 | 2,796 | 2,171,310 |
| round 40 (arm 2) | 804 | 844,568 | 2,925 | 2,233,608 |
| round 41 | 627 | 840,840 | 2,563 | 2,140,167 (0.989x) |

The fix alone, timed the same way as round 40 (three same-moment pairs against pre261), took
1.007x on the card (1.004..1.026). Paper samples are not where it went: on Best's car a tracer
whose samples say what they did found 0.14% of all samples taking the mirrored paper (16,567
pixels with any), against 6.0% whose eye path meets a clear face at all (`carcount41.gd`). The
cost was register pressure. To weigh the sky a path escapes to, the fix kept the bounce's
chance, the way it left by and the surface's facing alive round the whole bounce loop, and round
40 added the paper's pick and kept the absorption of the clear part a path is inside as three
floats. Live across every trace the catcher and `direct()` make, they spilled.

**The cut.** Nothing is computed differently; it is computed where it is used.
`lit_pdf` reads no random number and no path state, so the weight the sky gets after a bounce,
`balance(pdf, lit_pdf(l, n))`, is worked out at the bounce and one float goes round the loop
(`last_weight`, 1 while nothing has been bounced and after the floor's mirror), not the seven
numbers. The clear part a path went in at is kept by its index, and its absorption read from
it where the path crosses it. Two more were tried and dropped: folding the first hit's guide
into `guided` at the first event (643 spilled with the others, worse than without, and it moves
the page port's swaps) and keeping "inside" as the part's index (645).

**The look did not move.** All ten shots at draw 21 are round 40's arm 2 byte for byte (close-ups
and sets, `bytes.txt`), so round 40's judge pools and the studs' cream share stand as they are;
the non-clear close-ups are pre261's byte for byte too.

**Timed at the same moment** (`carpair41.sh`, round 40's method: one `gpu --brief` lease running
both, the order turned each pair, an A/A of pre261 beside each), Best's car, 6 pairs:

| | round 41 / pre261 | A/A, pre261 / pre261 |
| --- | --- | --- |
| card (the tracer's timestamps) | 1.002 (0.968..1.043) | 1.010 (0.983..1.082) |
| own time (the main thread) | 0.978 (0.968..1.128) | 0.992 (0.927..1.039) |

Round 40's arm 2 was 1.060 (1.022..1.085) the same way. Static latency 0.989x pre261 for the
photo version, 1.005x for the plain one (1,361,368 against 1,354,811; 101 spilled against 114).

**The browser's Best**, the page's tracer (`tracer_port.py --glsl`) on the card by photoreal37's
`gpu32.py` on round 38's pack of trans_round_1x1, both in one `gpu` lease. The first compile, no
shader cache, 3 pairs: 0.943x pre261 (0.941..0.993), the photo shader 127,804 bytes against
122,819. A cold pair cannot time frames: whichever compiles first traces while the other is
still compiling. So for the frames each pair first fills its own Mesa cache, then runs both
again at once, compiling from the cache in a moment, 64 samples, 4 a pass: the median pass
0.993x pre261 (0.989..0.997), 2 pairs (`coldpair41.sh`, `framepair41.sh`).

**Next:** round 40's look at no cost on the card. What a register costs is now measured without
the card in seconds (`stats41.sh` on an import of the shader alone), so a look's next round can
see its spills before it is timed.

## 5ar. The light across a backdrop is uneven (photoreal42, GO)

Count the judge's tells again on today's Best (round 41) and build the largest kind as a property
true of every set's photograph. Branch `photoreal42` from pre261 (`b78663527`): the arm
`033b9bb6b`, a gentler one `01cfd0af7` (dropped) and the rule `b3b82622e`.

**The tells.** Photoreal17's solo judge (3 trials, 4 rounds) on all ten shots, today's Best at
draws 21-24 (close-ups 21-23) and pre261 again at draws 31-34 as its A/A: 720 verdicts outside
set_6512, whose reference is itself a render, grouped by 5aj's words, a verdict counting once a
kind (`tells_t42_5aj.txt`, an example crop of each beside its photograph in `sheets/kinds/`):

| kind | clear shots | the others | all | the photographs' own |
| --- | --- | --- | --- | --- |
| background | 0.99 | 0.48 | 0.73 | 0.50 |
| clean | 0.98 | 0.48 | 0.73 | 0.32 |
| light | 0.50 | 0.11 | 0.31 | 0.17 |
| edges | 0.15 | 0.01 | 0.08 | 0 |
| logo | 0.05 | 0.10 | 0.07 | 0 |
| noise | 0.13 | 0 | 0.07 | 0 |
| focus, gloss | 0.04, 0.03 | 0, 0 | 0.02, 0.02 | 0 |

The background is the largest (529 verdicts, clean 526, most of each in the same phrase), and
still the largest with each phrase in one kind only (5ak's way: 0.63 against the photographs'
0.39, `tells_t42_phrases.txt`). Where the photographs share it,
nothing in the render can move: a white sweep exposed past white is "a very clean white
background" in both. Where they do not, it is on 6657's paper (94 of 96 verdicts on ours, none of
12 on its photograph) and the black brick's leather (37 of 72, none of 12).

**What it is.** Every photograph's backdrop, where it is not exposed past white, has light that
spreads 1.3 to 3.4 times as far as ours: the 5-95% of its light in stops, blurred to a
twenty-fifth of the frame, on the frame's outer 15% (`backdrop_spread.txt`). The photograph's is
not a gradient but broad, irregular patches; a smooth fall across the paper read as a render's
(5ak). A window's or a lamp's light is not even where it lands, and paper and tables are not flat.

**The property** (`uneven_at` in path_tracer.glsl, `StudioRender.PRODUCT_UNEVEN`, 0.6): the light
on the backdrop is multiplied by 2 to the power of 0.6 times two octaves of the shader's smooth
noise, cells three of the model's radii across, so broad patches a model or two wide. One amount
for every shot. None on a cut-out (a backdrop with no grain, `scene.wear.z` 0), whose backdrop is
its colour exactly, and none where a light falling off across the table is drawn (`table_light`):
that falloff, matched to its photograph in 5n, already is the light's unevenness there.

| broad spread, stops | photograph | pre261 | round 42 |
| --- | --- | --- | --- |
| set_6657 (paper) | 0.59 | 0.32 | 0.37 |
| three_2x2_top | 0.28 | 0.08 | 0.20 |
| black_2x4 (leather) | 4.13 | 3.02 | 3.31 |
| grey_1x3 (desk, falloff light) | 0.84 | 0.51 | 0.51 |
| green_plate_macro (falloff light) | 3.92 | 3.08 | 3.08 |

**How the rule came.** At 0.6 everywhere (`033b9bb6b`) two pools at different seeds both scored
grey_1x3 lower than pre261, -0.013 (-0.019..-0.007) with its A/A at +0.008, its desk's spread
past its photograph's (0.96). At 0.4 (`01cfd0af7`) its spread was its photograph's (0.82) and it
lost the same, -0.014, while 6657's gain fell to +0.030: the amount was not why. grey_1x3 and
green_plate_macro are the two shots whose table has a falloff light, and the noise counted that
light twice. The rule was found from one shot's loss; it is a rule of the scene, not of a shot.

**Judged.** Every picture of round 42 is byte for byte either the 0.6 arm's (black_2x4,
red_slope_2x4, three_2x2_top, set_6657) or pre261's (grey_1x3, green_plate_macro and the four
cut-outs), at every draw (`bytes.txt`), so the two pools of the 0.6 arm are its judgement
(`pershot_u1_both.txt`, 72 verdicts a close-up and 96 a set an arm):

| shot | round 42 - pre261 | A/A |
| --- | --- | --- |
| set_6657 | +0.083 (+0.059..+0.109) | -0.062 |
| black_2x4 | +0.045 (+0.032..+0.059) | +0.004 |
| three_2x2_top | +0.014 (+0.008..+0.020) | -0.008 |
| red_slope_2x4 | +0.002 (-0.002..+0.006) | +0.009 |
| grey_1x3, green_plate_macro, the four cut-outs | 0 (pre261's bytes) | |

The background's share of the verdicts in those pools: 0.53 against pre261's 0.57 (A/A 0.59);
on the non-clear shots 0.41 against 0.46. The black brick's leather is named 6 times in 72 where
it was 30. 6657's paper is still named in all 96 ("a very clean seamless backdrop") while its
mean rises from 0.72 to 0.80, so the gain is in how much it is believed, not yet in what is said.

**Time.** The card's compile statistics (`stats41.sh`'s way): no new spill in any version (photo
627, marks 139, plain 101, as pre261); static latency photo 1.0016x, marks 1.0015x, plain the same.
Best's car, same-moment pairs with an A/A beside each, 4 pairs: with its own white seamless,
which the property does not reach, card 0.993 (0.949..1.007), A/A 1.010; on a grained backdrop
(paper 1.0), which it does, card 1.020 (1.010..1.027), A/A 1.004. The browser's Best on round 38's
pack of set_6660 given a grained backdrop: first compile 0.996x (0.994..0.996, 3 cold pairs), the
median pass 1.004x (1.001..1.007, 2 warm pairs); on trans_round_1x1's 0.935x.

**Where a person sees it.** Nowhere yet. A person's Best is a cut-out (no grain) unless a
Background stage is chosen, and a stage's surface is lit as any surface is, not drawn by the
shadow catcher this lives in. The photo bench's papers and tables are drawn by it.

**Next:** the same uneven light on the Background stages (On paper, On a desk, the tables),
where a person's render has a backdrop with grain; and 6657's paper, believed more but still
named, whose spread is still under its photograph's.

## 5as. The uneven light where a person sees it, and what it was (photoreal43, NO-GO)

Bring 5ar's uneven light to every Background stage a person can choose, the same general property,
judged where a person sees it. Branch `photoreal43` from round 42 (`0cf4c6562`: pre261 did not hold
it yet): the stage arm `460cdff9a` with `d4c3bdf56` (the photo version, which draws no stage, left
as it was), then `b42fa33ef`, which measures the light from where the model stands. Neither ships;
the code here is round 42's.

**Where it reaches.** A stage's surface is lit as any surface is (`StudioRender._lit_stage`: On
paper, On a desk, the wooden table, the leather pad, terrazzo), so the arm multiplies what the eye
sees of it by the same `uneven_light` the shadow catcher's paper has, `PRODUCT_UNEVEN` (0.6) a unit
of its noise, in `scene.relief.y`, with the model's radius in `relief.z`; none on the white card the
exposure is metered from. "Photographed on white" is the shadow catcher's, as before. Without
`d4c3bdf56` the photo version took it too and grey_1x3 and green_plate_macro changed; with it the
ten bench shots and the white stage are byte for byte round 42's (`bytes.txt`), no new spill in any
version, and the photo version's code exactly round 42's (`stats/`).

**Judged** on the bench's three sets on each stage (`stageshots43.py`: each set's own camera and
light, the stage and its colour as the dialog sets them), at draws 21-22 and again at 31-32, each
time beside round 42 at the same draws and an A/A of round 42 at the other two
(`pershot_stages_both.txt`, `pershot_stages_rep.txt`, 48 verdicts a shot an arm a pair of draws):

| stage | 6532 | 6657 | 6660 |
| --- | --- | --- | --- |
| paper | +0.016, -0.145 | -0.001, +0.023 | -0.004, -0.023 |
| desk | +0.022, +0.009 | 0.000, +0.019 | +0.008, +0.018 |
| wood | 0.000, +0.012 | -0.006, +0.001 | -0.023, -0.018 |
| leather | +0.024, +0.030 | +0.012, -0.006 | +0.031, -0.001 |
| terrazzo | +0.021, +0.029 | +0.006, +0.011 | 0.000, +0.010 |

(the arm minus round 42 at draws 21-22, then at 31-32). Paper's 6532 at 31-32 (-0.145, -0.230..-0.061,
both judge seeds) and wood's 6660 at both pairs of draws lose; the background tell is named in 610 of
720 verdicts against round 42's 613.

**What it was.** Every stage picture the arm drew is brighter than round 42's: the median ratio of
the pixels it changed 1.02 to 1.09 on all fifteen, at every draw. The noise is measured from the
sweep's origin, which is where the model stands (`scene.sweep_origin`), so at the model every scene
has the same noise, +0.49: 2^(0.6 x 0.49) = 1.22, the backdrop round every model 0.29 stops
brighter, the same in every picture, the patches only farther out. Round 42's own bench draws show
it too: of the pixels it changed, 82% brighter on 6657, 89% on black_2x4, 80% on three_2x2_top, 78%
on red_slope_2x4. On paper, already exposed near white, brighter is whiter and flatter: 6532's paper
at 31-32 is "very clean, even white".

**Measured from the model** (`b42fa33ef`): the noise less its value where the model stands, so the
light there is the light the exposure was metered for and the patches are lighter and darker round
it, on the catcher and the stages alike. Every stage picture is now a little darker than round
42's, not lighter (the changed pixels 1.5 to 5.6 levels down on average, 6660 the most), and it is
judged the same way, both pairs of draws pooled, 96 verdicts a shot an arm (`pershot_v3_stages.txt`;
the A/A within 0.022 of round 42 on every one):

| stage | 6532 | 6657 | 6660 |
| --- | --- | --- | --- |
| paper | +0.022 | +0.171 (+0.097..+0.241) | -0.041 (-0.059..-0.023) |
| desk | +0.021 | +0.017 | +0.010 |
| wood | +0.017 | -0.001 | -0.020 (-0.036..-0.005) |
| leather | +0.064 | +0.003 | +0.029 |
| terrazzo | +0.006 | +0.008 | -0.011 (-0.021..0.000) |

6657, whose photograph is grey paper by a window, gains most on paper; 6660, photographed on white,
loses on paper, wood and terrazzo. The background tell is named in 601 of 720 verdicts against
round 42's 603 (A/A 605; `tells_stage_background_v3.txt`): not down. On the bench it reaches the
four shots round 42 reached (the other six and the white stage byte for byte round 42's) and takes
back what round 42 won (`pershot_v3_bench.txt`, two seeds, 48 verdicts a shot an arm):

| shot | measured from the model - round 42 | A/A |
| --- | --- | --- |
| set_6657 | -0.076 (-0.117..-0.040) | -0.118 |
| black_2x4 | -0.011 (-0.021..-0.002) | -0.015 |
| three_2x2_top | +0.004 (-0.003..+0.009) | +0.008 |
| red_slope_2x4 | +0.003 (+0.000..+0.006) | -0.004 |

Round 42 won +0.083 on 6657. What it won was mostly the backdrop round the model lit 1.22 times
brighter, nearer the photograph's light grey paper (`sheets/bench_6657_d21.jpg`: before round 42,
round 42 and measured from the model beside the photograph), not the patches: the patches alone are
worth little there. So what is live since rel-m367 is a backdrop 0.29 stops brighter round every
model on the photo bench's papers and tables, with patches farther out; 5ar's words for it hold
only for the patches.

**The stages' tells** (`tells_stage_background.txt`, `tells_shadow_*.txt`). On the stages the
background is named in 0.85 of round 42's verdicts, and not for evenness: "hdri sky backdrop" past
the table (6657, whose light is daylight), "seamless gradient backdrop with no texture" behind the
desk, "smeared, stretched wood texture", "floor looks like a repeating texture map" on terrazzo, and
on paper "very clean, even white background". The shadow is named in 0.55 of them (792 of 1,440),
and in none of the photographs' 72; on the bench it is 0.15 against the photographs' own 0.16, the
cut-outs' "no shadow", which the photographs share. On the stages it is "soft, idealized contact
shadows" or "ambient-occlusion shadows" (0.37: desk 81% of its verdicts, leather 64%, paper 57%), a
blue-purple tint in 6657's shadow on paper (6%), and a weak contact shadow under 6532's front on
terrazzo (4%). 6657's photograph, on grey paper by a window, casts one shadow with a direction and an
edge.

**Time.** Neither costs Best anything on the card. The car's Best, four same-moment pairs with the
order turned and an A/A of round 42 beside them (`timing/`): the stage arm on the paper stage 1.011
(A/A 0.997), on the wooden table 1.002 (A/A 0.998); measured from the model on the paper stage 1.003
(A/A 1.012), and on the photo bench's grained paper (paper 1.0) 0.999 (A/A 1.016). The browser's
Best on set_6660's pack given the paper stage (`stagepack43.py`), cold (no shader cache), four pairs with the order
turned beside four A/A: the first compile 1.022 for the stage arm (A/A 0.977) and 1.020 measured
from the model (A/A 1.013), its median pass 0.977 (A/A 1.005). The card's raygen (`stats41.sh`'s
way): no new spill in any version (photo 627, marks 139, plain 101); static latency plain 1.0025x,
marks 1.0014x, photo the same.

**Next:** two things this separated. The backdrop's level against the model, which round 42 set by
accident and which the judge rewards where a photograph's backdrop is light: measure it on the
photographs against ours (the backdrop next to the model, in stops from the model's lit faces) and
build it as a property of its own, named, before any patches go on it. Then the stages' shadow
(measured here, not built): a staged key casts its shadow with the room's light filling it from
everywhere, so it reads as ambient occlusion; measure the cast shadow's depth and edge on the
photographs against the stages', and build what makes one shadow with a direction.

## 5at. A table's set lit by one small key from behind (photoreal44, GO)

Round 43 counted the judge naming the shadow in 0.55 of the verdicts on a person's Background
stages and in none of the 72 on the photographs, most often "soft, idealized contact / ambient
occlusion" (0.37). Branch `photoreal44` from pre261 (`484d28a4d`): the first arm `56ebb6332`
(every lit stage), the rule `1c4f319fd` (a table under the studio's light).

**Measured.** The photographs cast one shadow with a direction and an edge: 6657's on white falls
to the right from a light on the left, sharp at each foot and opening away from it, and the
bench's table photographs are each lit from behind on the left, the shadow coming forward into
the picture (`look/photos_tables.jpg`, read by eye on a grid, `grid44.py`). pre261's stages had
none of that: their staged key stood where the rig's key stands, wherever the camera was, a
model's radius across (29 degrees at four radii), and on a table under the studio's light the
large source (5t) stood behind the whole set as a window does. Between the two the shadow was a
pool round the model with no direction.

**The build** (`StudioRender._light_turn`, `_keyed_table`, `STAGE_KEY_TURN` -120, `STAGE_KEY_SIZE`
0.35, `SOFT_KEY_SIZE` 1): on a desk, wood, leather or terrazzo under the studio's light, the rig,
the room and the staged key turn together so the key stands 120 degrees round from the camera to
its left, behind the model, as a photographer stands a set on a table against one light; the key
is 10 degrees across, so the shadow is sharp where it meets the model and widens away from it;
the large source is no longer on by default (`RenderSettings.source` asks for it, at
`SOURCE_LEVEL`). **Light from** turns the light from there. With no source, a table's shot takes
the plain version, not marks (`_tracer.marked`), so round 42's uneven backdrop (5ar) does not
reach a table: it never reached a person's stage (5ar, where a person sees it).

**The tent and a place's light keep theirs.** The first arm turned every lit stage. It won every
studio table and lost two others (`pershot_a1_stages.txt`, both pools, A/A beside each): paper
in the light tent, 6532 -0.529 (-0.596..-0.462, A/A +0.045) and 6657 under daylight -0.135 on
paper and -0.029 on leather. A set photographed on white is lit softly from the front; under a
photographed place's light that place's own key leads. So the rule is a table under the studio's
light. Each of the rule's 60 stage pictures (five stages, three sets, draws 21, 22, 31 and 32) is
byte for byte the first arm's (the 32 on the studio's tables) or pre261's (the 12 on paper and the
16 of 6657 under daylight) (`bytes_a2.txt`), so the first arm's pools are its judgement.

**Judged** (photoreal17's solo judge, 3 trials, 4 rounds, two pools with seeds 4401 and 4402,
draws 21-22 and 31-32, pre261 at the same draws and at the others as the A/A):

| stage | set_6532 | set_6660 | A/A (6532, 6660) |
| --- | --- | --- | --- |
| desk | +0.053 (+0.043..+0.063) | +0.136 (+0.126..+0.146) | -0.001, +0.002 |
| leather | +0.403 (+0.338..+0.465) | +0.299 (+0.249..+0.358) | -0.005, -0.005 |
| terrazzo | +0.077 (+0.065..+0.088) | +0.305 (+0.258..+0.352) | -0.002, +0.001 |
| wood | +0.103 (+0.090..+0.116) | +0.180 (+0.153..+0.212) | -0.002, +0.006 |
| paper, and 6657 under daylight | 0 (pre261's bytes) | 0 (pre261's bytes) | |

**The shadow's tells** on the studio tables, 384 verdicts an arm (`tells_a2.txt`): "soft" 0.19
against pre261's 0.38 (A/A 0.35); floating, offset or no contact 0.05 against 0.10 (A/A 0.08); any
shadow named 0.55 against 0.58 (A/A 0.57), because noise in the shadow is named more, 0.25 against
0.18 (A/A 0.21), and now and then "a crisp single-light shadow" (0.06). Over every stage "soft" is
0.27 against 0.38.

**Time.** Best's car on the desk, same-moment pairs, the order turned: card 0.692x pre261
(0.660..0.723, 4 pairs, A/A 1.003), the plain version and no source; on paper card 0.950x (A/A
0.973), the same code. The browser's Best on set_6660 on the desk (each tree's own capture,
packed as page_tracer.js packs it, pre261's page shader on both at once, the order turned, 3
pairs): the median pass 1.008x (0.985..1.009). The bench's ten pictures are byte for byte
pre261's: no bench shot stands on a person's stage.

**Next:** the noise in a table's shadow, now lit only by the room; and 6657 under daylight on
paper and leather, whose photographed place's own key still leads.

## 5au. A table's white balance read off the light on the model (photoreal45, GO)

Round 44's tables read white plastic cream or beige (the lead's look at its sheets: 6660's cab,
the wheel hubs, the minifig's torso), where pre261's read grey-white. Branch `photoreal45` from
round 44 (`a5a82914b`, not yet in pre261 when it began): the grey card `a05f77e81`, counted by
size `51c4654de`, the rule `13abe82d6`.

**Measured** (Oklab, white and light grey parts masked by a marker render of each set, the
lightest 30% of a part colour's pixels its lit faces, draws 21, 22, 31 and 32,
`measure_g2.txt`). The photographs' white lit faces: chroma C 0.013 (6660), 0.038 (6532), 0.045
(6657). pre261's tables 0.033-0.047; round 44's 0.051-0.061, its middle band 0.051-0.097 (wood
the most), hue 83-96, cream. At the same lightness as pre261's, so it is a cast, not exposure.
The balance was read off the white card on the floor round the model, lit by the white key from
behind; the faces the camera sees are lit by the warm room and the table.

**The build** (`StudioRender._meter_card`, `_model_colour`, path_tracer.glsl `look.w` -2): a
photographer sets a custom balance on a grey card held where the subject stands. On a table
keyed from behind (`_keyed_table`, where `_light_turn` turns the key behind the model) the second
metering round draws every part grey at its own lightness, clear parts grey, the stage its own
colour where its light reaches the model, and the balance is the model's colour. The exposure is
still the white card's. Two ways to read that colour were drawn: summing the pixels' light
(`a05f77e81`) let the key-lit faces outweigh the rest and hardly moved white (0.049-0.057); each
pixel's colour over its own luminance, averaged, counts every face the camera sees by its size,
as a card facing the camera reads (`51c4654de`, 0.038-0.047). Weighting by lightness fell
between. Pixels darker than a twentieth of the mean are left out (grain at 48 samples).

**Where the card and the model share a light it is not used.** Read off the model on every lit
stage, the tent on paper lost 6532 -0.245 (-0.340..-0.146, A/A +0.016) and 6657 -0.061, and 6657
under daylight -0.014 on leather and -0.003 on terrazzo (`pershot_g2_stages.txt`): the floor card
was already the light on the model there. The rule's 60 stage pictures are byte for byte the
counted arm's (the 32 on the studio's tables) or round 44's (the 28 on paper and of 6657 under
daylight), and its 10 bench pictures round 44's (`bytes_g3.txt`).

**White after** (the studio's tables, 4 draws): 6532 C 0.038-0.042, 6660 0.039 (desk), 0.046
(wood), 0.047 (leather), 0.045 (terrazzo); the cast alone (the band's mean a, b) 0.029-0.038 on
all eight, against round 44's 0.047-0.056. Light grey on 6532 turns a little cool (hue 166-210, C
0.019-0.033; the photograph's is warm, 0.025 at 73). White still reads darker than in the
photographs (lit L 0.79-0.84 against 0.85-0.99): that is the exposure, read off the floor card,
not the balance.

**Judged** (photoreal17's solo judge, 3 trials, 4 rounds, two pools with seeds 4501 and 4502,
draws 21-22 and 31-32, round 44 at the same draws and at the others as the A/A):

| table | set_6532 | set_6660 | A/A (6532, 6660) |
| --- | --- | --- | --- |
| desk | +0.024 (+0.009..+0.038) | +0.015 (+0.004..+0.027) | +0.003, -0.004 |
| leather | -0.008 (-0.098..+0.078) | +0.020 (-0.056..+0.094) | -0.004, -0.030 |
| terrazzo | +0.078 (+0.059..+0.101) | +0.096 (+0.024..+0.164) | +0.000, -0.002 |
| wood | +0.013 (-0.005..+0.030) | +0.090 (+0.031..+0.152) | +0.007, +0.012 |
| paper, and 6657 under daylight | 0 (round 44's bytes) | 0 (round 44's bytes) | |

Leather 6532 is level: its two pools split +0.189 and -0.205.

**The shadow's tells** on the studio tables, 384 verdicts an arm (`tells_g3.txt`): "soft" 0.15
against round 44's 0.17 (A/A 0.18); any shadow named 0.47 against 0.55 (A/A 0.54).

**Time.** Best's car on the desk, same-moment pairs, the order turned, 4 pairs: the card 1.013x
round 44 (0.945..1.035; A/A 0.957), its own time 0.983x (A/A 1.041); the grey card is the
second metering round's, which round 44 drew too. The browser's Best on set_6660 on the desk,
each tree's own capture and its own page shader (`tracer_port.py --glsl`), both at once, the
order turned, 3 pairs: the median pass 1.001x (0.965..1.001; A/A 1.001). The page shader draws
the grey card (the packed scene with `look.w` -2, `look/page_grey_6660.png` in the scratch).

**Next:** white on a table is still darker than the photographs' (the exposure is the floor
card's, lit by the key behind); and light grey's cool turn on 6532.

## 5av. Which tell decides, and a shelf's dust in patches (photoreal46, NO-GO)

**Not merged (NO-GO).** The dust below lives on branch `photoreal46` (`b825215c3`) only; the app
keeps round 45's even specks. Branched from round 45 (`d2a94ca90`), which pre261 did not hold
when the round began. Results and scripts are in `bench/results/photoreal46-2026-11-30/`.

**What decides a verdict now.** Round 45's Best was judged on every stage in one fresh pool
(`solo_m45`): photoreal17's solo judge, 3 trials and 4 rounds, seed 4601. The five lit stages
were drawn at draws 21, 22, 31 and 32 with the three judged sets, and the bench's nine shots at 21
and 22. `tells46.py` puts each phrase of the judge's own words in one kind, first match wins
(5ak's way). It splits the reason into clauses and drops the conclusion words ("path-traced",
"Blender", "render"). A kind "decides" a verdict that answered render when the reason names it.
Mean p: desk 0.148, wood 0.209, terrazzo 0.275, paper 0.362, leather 0.389, the bench 0.816, the
photographs 0.926. The bench's sets drew no render verdict at all. Decides, on render verdicts
(`tells_m45.txt`):

| place | first | second | third | fourth |
| --- | --- | --- | --- | --- |
| tent (paper, 6532 and 6660) | dirt pattern 0.91 | clean plastic 0.48 | tracer noise 0.46 | stud logo 0.43 |
| tables (studio's light) | tracer noise 0.74 | clean plastic 0.51 | stud logo 0.49 | dirt pattern 0.47 |
| daylight (6657, every stage) | clean plastic 0.93 | sky and horizon 0.82 | edges 0.28 | shadow 0.18 |
| every stage | clean plastic 0.67 | tracer noise 0.43 | dirt pattern 0.37 | sky and horizon 0.34 |

The judge's words for the tent's tell: "The dark specks are spread evenly over every white and
red surface, like a procedural dirt texture." For the tables' tell: "the shadows and dark areas
show the speckled noise that path-traced renders leave, not sensor grain." For the plastic: "The
plastic is too clean and evenly coloured, with no scratches, dust or mould marks."

**Measured against the photographs.** Specks on pale faces (`specks46.py`, each render at its
photograph's size): a pixel over 14 levels darker than its 7 x 7's median, once a blob. Round 45
had about the photographs' count (6660: 2.72 in 10,000 pale pixels in the photograph, 2.20 on
paper, 3.15 on the bench), but more of them dark grit: 0.06-0.24 of them more than 40 levels
under their surround, against the photographs' 0.00-0.04 (`specks_r45.txt`). The noise
(`texnoise_r45.txt`, draws 21 and 22, which differ only in the tracer's seed, at the render's
size): in the darks and middle tones the fine detail is 1.2-2.4 levels, and the two draws
correlate only 0.14-0.37 there, so about three quarters of it is sampling noise. On the whites
they correlate 0.44-0.89, the surface's own. At the photograph's size (`grain_r45.txt`) the
darks of 6532 and 6660 carry 1.1-1.7 times their photographs' fine detail (6660 on the bench
1.54 levels against 0.89); 6657's carry less than its photograph's.

**The build** (`path_tracer.glsl` `dust_lies`, `DUST_PATCH` 24, `DUST_GATHER` 2, `DUST_GRIT` 5): a
shelf's dust lies in drifts. Each part carries its own share, 0.3 to 1.5, and the patches are 24
LDU across with half of every face clear. Four specks in five are pale lint, and the dark grit is
smaller. The tops' soft mottle follows the same patches. New plastic is untouched: set_6512 (age
0) is byte for byte round 45's at both draws. Measured, the specks came closer to the
photographs: grit 0.11 to 0.02 on 6660 on paper (photograph 0.04). Clustering went 3.71 to 4.22
(photograph 5.02), and the count fell a fifth to a quarter, 2.20 to 1.68 there against the
photograph's 2.72 (`specks_u1.txt`).

**Judged** in two pools at once, seeds 4611 and 4612. The arm was drawn at draws 21-22 and 31-32 on
the stages and 21 and 22 on the bench. Round 45 is the reference at the same draws, and round 45
at the other draws is the A/A. Arm minus round 45, by pool:

| label | pool 1 | pool 2 | A/A |
| --- | --- | --- | --- |
| bench | -0.192 | -0.203 | +0.023, -0.022 |
| paper | -0.134 | -0.125 | +0.006, -0.006 |
| terrazzo | -0.136 | -0.140 | +0.001, -0.030 |
| leather | -0.212 | -0.065 | -0.089, +0.142 |
| wood | -0.059 | -0.092 | -0.002, -0.030 |
| desk | -0.015 | -0.009 | +0.005, -0.007 |

**Why it lost** (`tells_u1_{u,b,a}.txt`). The tell it was built for fell. Dirt pattern on the
tent went from 0.90 to 0.39 (A/A 0.89) and on the tables from 0.46 to 0.13 (A/A 0.49). But
clean plastic rose. On the tent it went from 0.44 to 0.68 (A/A 0.34), and on the tables from 0.45
to 0.84 (A/A 0.51). The bench's sets, with no render verdict in round 45, drew 24 of 72. There
the judge reads the patches as "small scuff marks that look like an added texture, not real
wear". Mean p on every stage fell from 0.281 to 0.182 (A/A 0.280). The even dark specks were what
held off "spotless" on the tables. Fewer and paler ones leave the plastic reading new, and
gathered into patches they read as a texture laid on. Best's car on the desk, the card,
same-moment pairs with the order turned, 4 pairs: 0.995x (0.936..1.027; A/A 1.046). The browser
was not timed (NO-GO).

Sheets, each photograph beside round 45 and this arm, in `bench/results/photoreal46-2026-11-30/sheets/`:
`set_6660_paper_u1_d21_zoom.jpg` (the white pillar), `set_6660_bench_u1_d21.jpg`,
`set_6532_desk_u1_d21.jpg`.

**Next.** On the tables the first tell is the tracer's noise in the darks. About three quarters
of the darks' fine detail is sampling noise that `cleaned()` leaves in. The plastic's dust is a
balance the judge reads both ways. An arm that only gathers the specks into patches, and keeps
round 45's dark share, would show which half lost.

## 5aw. The darks cleaned as wide as their own grain asks (photoreal47, NO-GO on time)

**Not merged (NO-GO: not judged within the bound).** The build below is on branch `photoreal47`
(`9807862aa`) only. Branched from pre261 (`8a7ee3cec`: round 45 with round 46's record). Its two
shader imports, a few seconds of work, waited in heavy's queue for 3 h 41 min (03:02 to 06:43;
brickworks had 85 to 134 jobs waiting behind a load of 80 on 24 cores). Only a first look was
drawn before the 5-hour bound. Nothing was judged or timed. Results and scripts are in
`bench/results/photoreal47-2026-11-30/`.

Round 45's first tell on the studio's tables is the tracer's noise in the darks. In 5av it
decides 0.74 of the render verdicts there: "the shadows and dark areas show the speckled noise
that path-traced renders leave, not sensor grain".

**The target is the photographs' grain, not none.** Measured at the photograph's own size, in
the darks (lightness 12-60, Immerkaer's mask over pixels off an edge, 5av's `grain_r45.txt`):

| set | photograph | round 45, desk | round 45, bench |
| --- | --- | --- | --- |
| 6532 | 0.65 levels | 0.92 levels | |
| 6660 | 0.89 levels | 1.03 levels | 1.54 levels |

**Where it comes from.** Draws 21 and 22 differ only in the tracer's seed. Their raw mean light,
before the clean, was kept as `.exr` (desk and leather, 6532 and 6660; `rawnoise_base.txt`,
`offclean_base.txt`, `rangew_base.txt`, `rawcorr_base.txt`). How much a pixel's mean varies from
one seed to the other, as a share of its own light:

| where | share of its light |
| --- | --- |
| the model's darks | 0.08-0.24 |
| the model, lit by the key | 0.02-0.03 |
| the table in shade | 0.06-0.16 |
| the table, lit | 0.01-0.02 |

On a table keyed from behind, the faces the camera sees are lit only by the room and by light
off the table. Few of the paths find that light, so a sample there varies several times more for
its level than where the key reaches. Three causes were ruled out:

- **Not a pattern.** The noise is white: neighbours 1, 2, 4 and 8 pixels apart correlate -0.03
  to +0.01.
- **Not fireflies.** The light's kurtosis is 10-20 only in the darkest band, the model's darkest
  3%, and `cleaned()`'s own firefly test takes 0.00% of pixels.
- **Not the light stop.** A neighbour on the same face keeps 0.75-0.90 of its weight from the
  noise alone, so the stop is not too tight.

The window is too small. Cleaned over the same 7 x 7 without the guide, the model's darks lose
only 1.5-2.4x of their noise, and the lit table 3-6x. Seven pixels across average too few
samples of a light that noisy.

**The build** (`path_tracer.glsl` `squares`, `path_tracer_resolve.glsl` `grain_share` and
`cleaned`):

- **Measured, not assumed.** The tracer sums each sample's light squared beside its light. From
  the two sums the resolve reads how much grain each pixel's mean carries: its samples' spread
  over the root of their count, averaged over the pixel and the eight round it.
- **Wider where it is grainy.** Where that grain passes `WIDE_FROM` (3%) of the light, the same
  guided clean is taken again over a 7 x 7 of neighbours `WIDE_STEP` (2) pixels apart. It keeps
  every stop the near one has: the light against the near result, coverage, the surface's turn
  and its albedo. It is mixed in as the grain goes to twice `WIDE_FROM`.
- **Lit faces unchanged.** A face the key lights carries less grain and is cleaned as before.
- **General, not fitted.** It belongs to the denoise, not to a shot: any scene's grainy pixels
  get it, by measure.
- **Not in the browser.** The browser cleans with its own filter (`page_denoise.frag`, which
  measures its own variance), and `tracer_port.py` gives it no squares, so there the wide clean
  never mixes in.

Every version and stage of both shaders compiles (`shader_check47.gd`, 0 with errors). `godot
--check-only` passes, and so does `test_page_tracer.py`: the port finds every swap.

**The first look.** Draws 21 and 22, the three judged sets on desk, leather and paper. Two
variants were drawn: `WIDE_STEP` 2 (the build) and 3. The seed noise is the two draws'
difference over root 2, in levels (`flatseed_v2v3.txt`). On pixels off an edge it fell by a fifth
to three tenths:

| stage, set | darks: round 45 | darks: step 2 | mid tones: round 45 | mid tones: step 2 |
| --- | --- | --- | --- | --- |
| desk, 6532 | 1.28 | 1.01 | 1.32 | 0.93 |
| desk, 6660 | 1.51 | 1.22 | 1.77 | 1.37 |
| leather, 6532 | 1.00 | 0.72 | 0.89 | 0.68 |
| leather, 6660 | 1.49 | 1.19 | 1.06 | 0.74 |
| paper, 6532 | 1.34 | 1.04 | 2.01 | 1.57 |
| paper, 6660 | 1.51 | 1.23 | 1.86 | 1.30 |

On edges it did not move (2.6-4.4 levels both ways). There the seeds differ in where the pixel's
samples fall on the edge, which no clean takes out. Whites (180-245) were left as they were.
Step 3 took a little less than step 2 everywhere.

At the photograph's size the darks moved toward their photographs, but not far
(`grain_v2v3.txt`):

| set, stage | photograph | round 45 | step 2 |
| --- | --- | --- | --- |
| 6532, desk | 0.65 | 0.92 | 0.89 |
| 6660, desk | 0.89 | 1.03 | 0.98 |
| 6660, leather | 0.89 | 1.00 | 0.91 |
| 6660, paper | 0.89 | 1.11 | 1.04 |

In the seed difference the flat white panels in shade are much calmer (`look/nd_cmp_desk_6660.jpg`:
round 45 left, step 2 right, the difference x8 under each).

**Why so little.** With 256 samples every dark pixel passes twice `WIDE_FROM`, so the wide clean
is mixed in whole. It still takes only a fifth to three tenths, so most of its 48 neighbours are
held back. The likely stops are the guide's: a turn of 0.01 (about 8 degrees), which the
plastic's surface bump reaches between pixels a few apart, and albedo 0.03, which the dust's
specks pass. That was not measured.

**Next.**
- **Judge it.** The two imports are kept in `res/`, so a later unit skips heavy's wait.
  `scripts/variant47.sh v2 9807862aa` makes the snapshot from them, then `scripts/go47.sh v2`
  draws the arm, judges it in two pools beside round 45 and times it.
- **Watch the side effect.** Check whether "too clean" rises where the speckle falls, as it did
  for round 46's dust.
- **Watch the time.** The extra rgba32f image the tracer reads and writes each pass is a cost
  against the 1.03x bar.
- **A larger lever.** Now that each pixel's grain is measured, the tracer itself can spend more
  samples where the grain is (adaptive sampling) rather than clean harder.

## 5ax. The darks cleaned from their neighbours' clean, and the texture a clean must keep (photoreal48, NO-GO)

**Not merged (NO-GO: the judge).** The build is on branch `photoreal48` only (`a635aed2b`, on round
47's `9807862aa` and pre261 `4da8df81f`). It did what the brief's measure asked: the darks' fine
grain at the photograph's size came down toward the photographs' on desk, leather and paper, never
under them, at pre261's time. The judge called it worse than round 45. On the bench, set 6532
fell from 0.86 to 0.16 and set 6657 from 0.80 to 0.37. The cause is round 47's wide clean, which
round 48 is built on and which was never judged. It takes out a band of the darks' texture that
the fine measure does not see, where the renders were already under the photographs. Results and
scripts are in `bench/results/photoreal48-2026-11-30/`.

**Which stop held the wide clean back** (`stops_v2.txt`: the share of round 47's wide neighbour
weight each guide stop keeps, alone and with the others, on round 47's own raw draws). On the
model's darks off edges the light stop keeps 0.58-0.70 alone and the turn stop 0.55-0.75; albedo
keeps 0.85-0.94. With all three, 0.39-0.55 is left. So light and turn hold it, albedo does not.
Loosening them moved the grain little and softened edges. On desk 6660 (photograph 0.89, round 47
0.98, edge strength 18.76): the turn stop at half its tightness gave 0.97; the light stop at half,
0.87 with edges 18.18; both, 0.85 with 18.09.

**Why loosening could not do it.** The wide clean's neighbours are raw means two pixels apart.
Two pixels side by side average sets of samples that share none, so whatever the weights, the
grain from one pixel to the next stays. Taking each neighbour's own near clean instead (a-trous:
a clean of cleans) took the same pixels to 0.82 with edges 18.82, unchanged.

**The build** (`path_tracer_resolve.glsl`, `path_tracer.gd`):

- **Two passes.** A first pass of the same shader (`NEAR_PASS`, a specialization constant) writes
  every pixel's 7 x 7 near clean to an image, `nears`. The second pass's wide clean takes its
  neighbours from there.
- **Only where the pixel's own grain says noise.** The neighbours' near clean is mixed in by
  `smoothstep(0.10, 0.15, grain_share)`, times coverage, so only the model's grainy pixels get it.
  Lit faces, the table and everything under round 47's `WIDE_FROM` are left as they were.
- **Not in the browser.** `tracer_port.py` swaps the image read for the in-place clean and drops
  the first pass. The browser's pictures are byte for byte pre261's.

**What it did** (`darks_v3.txt`, `bytes_v3.txt`):

- **Fine grain toward the photographs, not under.** The model's own darks are what the
  photographs show, since both are on white. Round 45, then round 48: desk 1.07 to 0.96 (6532)
  and 1.08 to 0.98 (6660); leather 0.95 to 0.78 and 1.08 to 0.97; paper 0.85 to 0.81 and 1.01 to
  0.93. The photographs' darks are 0.65 (6532) and 0.89 (6660). On all pixels at the photograph's
  size, desk 6660 went from 1.03 to 0.90 (photograph 0.89).
- **Edges unchanged.** 19.14 to 19.37 (desk 6532), 18.48 to 18.81 (desk 6660).
- **Bytes.** Outside the pixels it reaches, round 48's pictures are round 47's to the byte: 0
  pixels differ on desk, leather and paper, draws 21 and 22, all three sets. Inside, they match
  an emulator of the shader written in numpy (`resolve48.py`).
- **Time.** Best on the card (Best's car on the desk, four same-moment pairs, order turned):
  0.991x pre261 (0.829..1.091; an A/A 1.027). The browser's Best on set 6660: 1.007x (1.000..1.009;
  A/A 0.997).

**The judge** (two pools of 3 trials, `solo_v3p1`, `solo_v3p2`; `byshot_v3.txt`). The arm against
round 45 at the same draws, and round 45 at other draws as the A/A:

| shot | round 48 | round 45 | A/A |
| --- | --- | --- | --- |
| bench, set 6532 | 0.160 | 0.858 | 0.863 |
| bench, set 6657 | 0.371 | 0.801 | 0.791 |
| bench, set 6660 | 0.855 | 0.930 | 0.920 |
| bench, black 2x4 | 0.821 | 0.929 | 0.929 |
| paper, set 6532 | 0.326 | 0.634 | 0.641 |
| leather, set 6532 | 0.490 | 0.612 | 0.573 |
| wood, set 6660 | 0.256 | 0.390 | 0.369 |
| desk, set 6660 | 0.266 | 0.231 | 0.230 |

The A/A is within 0.04 everywhere. Round 45 on the bench is called a photograph for "dust specks
and small scuffs on the black tires and chassis, worn plastic". Round 48 is called a render for
"uniformly clean plastic" and "tiny dark speckles that look like added fake dirt". In the bench
tells (`tells_v3_u.txt`) clean plastic decides 0.81 of its render verdicts and the dirt pattern
0.60. The tyres show why (`sheets/tyre_6532.jpg`): round 45's rubber is mottled, round 48's is
smooth black, and the played-with dust's specks are left on a clean surface.

**Round 47 did it, and the measure missed it.** On the bench sets, round 45 to round 47 changes
15-28% of the pixels (3-7% by more than 2 levels); round 47 to round 48 changes 0.05-0.17% by more
than 2. The darks' texture by size at the photograph's size, as a difference of Gaussians off
edges (`bands48.py`, `bands_bench.txt`, `bands_stages.txt`), shows what went:

| bench, darks | fine | small (sigma 1-2) | mid (2-4) |
| --- | --- | --- | --- |
| 6532: photograph | 0.46 | 0.36 | 0.55 |
| 6532: round 45 / 47 / 48 | 0.57 / 0.57 / 0.55 | 0.31 / 0.21 / 0.21 | 0.60 / 0.56 / 0.57 |
| 6657: photograph | 1.44 | 0.52 | 0.52 |
| 6657: round 45 / 47 / 48 | 0.50 / 0.43 / 0.38 | 0.24 / 0.18 / 0.18 | 0.46 / 0.42 / 0.42 |
| 6660: photograph | 0.58 | 0.44 | 0.60 |
| 6660: round 45 / 47 / 48 | 0.92 / 0.84 / 0.71 | 0.56 / 0.37 / 0.36 | 0.86 / 0.70 / 0.69 |

The bar's measure (Immerkaer) sees only the fine band, and there the renders were above the
photographs. In the small band, texture a few pixels across, they were already under on 6532 and
6657. Round 47's wide clean, which reaches 13 pixels, took a third more out of it. On the studio's
tables it is the same: desk 6660's small band went 0.27 to 0.14 (photograph 0.44), paper 6532's
0.36 to 0.22 (photograph 0.36). The shots the judge dropped most are where it went furthest under.
On 6657 the fine band went under too: the photograph's darks carry 1.44, the renders 0.38-0.50.

**Next.**
- **Not round 47's wide clean.** It is not in pre261 and should not go in. Any clean that reaches
  more than a few pixels takes out the texture that reads as worn plastic.
- **Measure every band, not one.** A denoise change's bar is each band of the darks' texture at
  the photograph's size: none goes under the photograph's, and none where round 45 is already
  under goes lower. `bands48.py` measures it in seconds from the pictures.
- **If the fine grain must come down,** do it at the fine band only, the pixel against its 3 x 3,
  or by spending more samples where `grain_share` is high (adaptive sampling), which takes out
  only the seed's grain and none of the surface's.
- **The texture round 45 lacks** is in the small and mid bands on the tables (desk 6660: 0.27
  and 0.35 against the photograph's 0.44 and 0.60). That is the tyres' and plastic's own surface,
  and a lever there is a material one, not a denoise one.

## 5ay. A tyre traced as rubber, not as polished ABS (photoreal49, NO-GO)

**Not merged (NO-GO: one shot and the band bar).** The build is on branch `photoreal49` only
(`7869d20c7`, on pre261 `153c521ea`). Tyres were drawn as ABS: a black body under a near-mirror
clear coat. The judge named it. On paper, round 45's tyres are called renders for "sparkly white
specks on black tires like render fireflies". On the tables they are called "uniformly clean".
Round 49 traces them as rubber. The judge rose by 0.13-0.27 on four shots, well past its A/A, but
fell 0.15 on leather set 6532. The band bar failed on set 6532's tyres. Results and scripts are in
`bench/results/photoreal49-2026-11-30/`.

**Which surface** (`surf49.py`, `surf_r45.txt`, `surfwords_r45.txt`). Every surface of the three
judged sets was measured by band at the photograph's size, and the judge's words were sorted by
surface. The tyres had the largest gap the judge names. On 6660 the photograph's tyres hold about
twice round 45's texture at sigma 1-4 px (0.65 against 0.25-0.40).

**The build** (`brick_world.gd`, `path_tracer.gd`, `path_tracer.glsl`):

- **Which parts.** A part is rubber when the library calls it a tyre: its category is "Tyre", or
  its name starts with Tyre or Tire. Its batch carries the meta `rubber`, and `PathTracer.stage`
  gives it finish 9 (`FINISH_RUBBER`) only where the finish would be plain. A chrome or clear tyre
  keeps its own finish.
- **Its surface.** No coat, and one dielectric lobe: F0 0.04 at roughness 0.32
  (`RUBBER_ROUGHNESS`). Dust and specks go on it as on ABS.
- **Its skin.** In the part's own space, one octave of smooth noise 1.5 LDU (0.6 mm) across leans
  the normal by about 0.12, and each tyre gets its own (`rubber_skin`). The ABS grain bumps are
  skipped on it.
- **The window's look** is unchanged. The browser's port translates the same shader.

**Arms.**

- **r1:** roughness 0.45, two octaves, extra dust on the flanks. It read grey and grainy and was
  not judged.
- **r2:** roughness 0.32, octaves of 0.5 mm and 0.2 mm.
- **r3:** one octave, 0.6 mm. The finer octave was the first suspect for leather 6532, but taking
  it out changed nothing there.

**The judge** (two pools of 3 trials, `solo_r3p1`, `solo_r3p2`; `byshot_r3.txt`). Round 49
against round 45 at the same draws, and round 45 at other draws as the A/A:

| shot | round 49 | round 45 | A/A |
| --- | --- | --- | --- |
| paper, set 6532 | 0.876 | 0.610 | 0.635 |
| terrazzo, set 6660 | 0.748 | 0.505 | 0.543 |
| leather, set 6660 | 0.712 | 0.520 | 0.467 |
| wood, set 6660 | 0.509 | 0.381 | 0.419 |
| bench, set 6532 | 0.875 | 0.857 | 0.865 |
| leather, set 6532 | 0.463 | 0.612 | 0.579 |

Every other shot is within 0.025 of round 45. The close-ups and set 6657 have no tyres and are
round 45's pictures to the byte.

- **Paper 6532 rose** because of its tyres. Round 45's tyres are named in 42 of its 48 verdicts:
  the played-with dust's specks on jet black read as fireflies. With rubber's soft sheen behind
  them they read as dust, and no verdict of round 49's 48 names the tyres.
- **Leather 6532 fell** on noise. Round 49 was called a render 29 times in 48, round 45 17
  times. Its verdicts name noise or grain 42 times against 33, and blotchy, smeared or denoised
  shading 17 times against 6. r2 fell the same way, with "firefly-like white speckles on the black
  chassis" named 12 times against 6.
- **No tell rose past its A/A** (`tellbar_r3.txt`). The bar counts a tell's renders over all
  verdicts, not over the render verdicts alone. Over the render verdicts alone, an arm that wins
  verdicts looks worse on tells it never touched.

**Why leather 6532 fell** (`tyregrain49.py`, `tyregrain_r3.txt`, `tyregrain_r4.txt`). On each
stage's own tyre pixels, the texture was split between the surface and the grain. The surface is
what two draws share. The grain is what differs between them.

| leather 6532 tyres | round 45 | round 49 | no ripple |
| --- | --- | --- | --- |
| luma | 3.8 | 13.9 | 13.5 |
| grain, fine band | 0.12 | 0.32 | 0.28 |
| surface, small band | 0.30 | 1.13 | 1.02 |

- **It is the sheen, not the ripple.** A diagnostic arm with no ripple changed nothing there. Set
  6532's tread is blocky, and under one hard light every block catches the rough lobe. The tyres
  came out 3.6 times brighter and their grain more than doubled. That grain is the noise the judge
  names.
- **On 6660 the opposite.** The ripple carries the texture the photograph has: paper 6660's small
  band is 0.19 at round 45, 0.31 at round 49 and 0.11 without the ripple. The grain fell (leather
  6660: 0.34 to 0.16), because there the ABS coat's sharp mirror of the light was the grain.
- **On the bench** the tyres' median and 90th percentile luma are:

  | set | photograph | round 45 | round 49 |
  | --- | --- | --- | --- |
  | 6532 | 29 and 54 | 33 and 45 | 34 and 70 |
  | 6660 | 41 and 64 | 60 and 70 | 55 and 63 |

  The sheen is right on 6660 and too strong on 6532.

**The band bar** (`bandbar_r3.txt`). It failed, and failed the same way for r2:

- **Past the photograph on 6532.** On the bench, set 6532's tyres in the fine, small and mid bands
  are 0.45 / 0.41 / 0.62 in the photograph, 0.60 / 0.41 / 0.82 in round 45, and 0.75 / 0.65 /
  1.03 in round 49. Its darks and its tyres on paper went past the photograph in the same way.
- **The large band (sigma 4-8) went lower** on most places, against an A/A floor of 0.02.
- **The bench photograph of 6532 is soft** (focus). Its tyres hold less texture than round 45's
  already do, so no visible sheen can pass a bar of "no band past the photograph" there.
- **Tyre boxes on the stages miss the tyres.** `surf49.py`'s boxes are drawn on the bench camera,
  so its stage rows for "tyres" hold whatever dark pixels fall in them. `tyregrain49.py` masks
  each stage's own tyres.

**Time.** Best on the card (Best's car on the desk, four same-moment pairs, order turned) was
1.005x pre261 (0.969..1.019; A/A 1.018). The browser's Best on set 6660 was 0.993x (A/A 1.016).

**Not run.** The Python suite, `check.sh --lists` and the probes waited under `heavy` from about
20:10Z to 21:45Z (load 104 of 24 cores) and were stopped at the NO-GO.

**Next.**

- **Keep rubber.** It is the right material, and the judge says so where its sheen is right.
  Finish 9 and the ripple stay.
- **Stop the sheen doubling the grain under a hard light.** The grain is the rough lobe (a =
  0.10) finding the lit floor's bright pool by chance. Either tighten the lobe (roughness about
  0.2 at F0 0.04), or reach the pool by next-event estimation as a light is reached. Judge
  leather 6532 first.
- **Bar the tyres on their own pixels and on grain** (`tyregrain49.py`), not on surface texture
  that the photograph's focus blurs away.

## 5az. A tyre's lobe tightened, then made matte (photoreal50, NO-GO)

**Not merged (NO-GO: neither arm passes every bar).** The builds are on branch `photoreal50` only,
on round 49's r2 (`abbf84c9f`) merged up to pre261: t1 `c76f98140` (rubber's roughness 0.2, round
49's first idea) and f1 `5ab002ab7` (0.6). Round 49 guessed that leather set 6532's grain was
the rough lobe finding the lit floor's pool by chance, so a tighter lobe or reaching the pool by
next-event estimation would take it out. Measured, neither is the cause. t1 holds the four shots
round 49 raised and ties round 45 on leather 6532, but four tells rise and Best on the card took
1.04x. f1 takes the specks out and loses leather 6532 by 0.21. Results and scripts are in
`bench/results/photoreal50-2026-11-30/`.

**What the grain is** (`tyrequick50.py`, `tyres_leather6532_arms.txt`). Each diagnostic was one
change to round 49's r2 shader, drawn on leather at draws 21 and 22 and measured on set 6532's
own tyre pixels. Grain is the fine band's half difference of the two draws; specks are pixels more
than 12 levels over their 7 x 7 median, per thousand tyre pixels.

| leather 6532 tyres | luma | grain | specks |
| --- | --- | --- | --- |
| round 45 (ABS) | 3.8 | 0.12 | 1.3 |
| round 49 r2 (rubber 0.32) | 13.4 | 0.30 | 33 |
| no ripple (r4) | 13.4 | 0.28 | 19 |
| no direct sheen from the lights | 13.5 | 0.28 | 52 |
| no bounce off a tyre | 1.3 | 0.01 | 0.3 |
| a tyre's bounce sees only the sky | 5.4 | 0.06 | 23 |
| ABS on a tyre, its ripple kept | 16.2 | 0.35 | 59 |
| the table's light taken 8 times after a tyre's bounce, no bounce on | 13.3 | 0.24 | 51 |
| the same, 1 time | 13.3 | 0.27 | 50 |
| t1: roughness 0.2 | 13.8 | 0.30 | 50 |
| roughness 0.45 / 0.5 / 0.6 | 11.3 / 10.3 / 8.5 | 0.30 / 0.29 / 0.23 | 17 / 10 / 4 |

- **All of it is the bounce off the tyre.** Without it the tyre is black and clean. The lit table
  seen in that bounce is most of the light and most of the grain; the room past the table's edge
  gives the white specks.
- **The grain follows how bright the mirrored light is, not how it is found.** Its share of the
  luma is no larger than round 45's (0.022 against 0.032). Taking the table's light eight times
  where a tyre's bounce lands, or not bouncing on from there, left it nearly as it was (0.24,
  0.27), so reaching the lit pool by next-event estimation (round 49's second idea) would not take
  it out.
  What is left is the tread's own fine contrast met by each sample's own point in the pixel and on
  the lens.
- **A tighter lobe mirrors more.** At 0.2 the ripple cells and tread blocks each show the room's
  bright points sharply: 50 specks against 33. A matte face (0.6) spreads the same light into a
  broad sheen: 4 specks, the grain down to 0.23 and the luma to 8.5.
- **ABS on the same tyre is brighter still.** With round 49's ripple, the sharp ABS coat catches
  the lit table in many cells (16.2). Round 45's ABS tyre was dark because its flat faces mirror
  the shadow under the model.

**The judge** (two pools of 3 trials each, `solo_t1p1`/`p2`, `solo_f1p1`/`p2`; `byshot_t1.txt`,
`byshot_f1.txt`). Each arm against round 45 at the same draws, and round 45 at other draws as
the A/A:

| shot | t1 (0.2) | its A/A | f1 (0.6) | its A/A |
| --- | --- | --- | --- | --- |
| leather, set 6532 | -0.032 | +0.027 | -0.211 | -0.031 |
| paper, set 6532 | +0.201 | -0.033 | +0.200 | -0.010 |
| terrazzo, set 6660 | +0.297 | -0.030 | +0.083 | -0.004 |
| leather, set 6660 | +0.159 | -0.016 | +0.247 | -0.003 |
| wood, set 6660 | +0.302 | -0.014 | +0.059 | +0.010 |
| terrazzo, set 6532 | +0.040 | -0.013 | -0.034 | -0.003 |
| wood, set 6532 | +0.038 | +0.009 | -0.014 | -0.008 |
| desk, set 6660 | +0.040 | +0.004 | +0.005 | +0.006 |
| bench, set 6532 | +0.014 | -0.020 | +0.024 | +0.011 |
| bench, black 2x4 | -0.010 | -0.002 | +0.008 | +0.008 |

Every other shot is above round 45 or within 0.01 of it, for both arms.

- **Leather 6532 is decided by its draw** (`se50.py`). Round 45 against itself, draws 21-22
  against 31-32, differs by 0.19-0.32 in every pool (3.6-7 standard errors). The A/A in the table is
  two such swings netted across the pools. At the same draws, t1 was 0.03 under round 45 in each
  pool (0.5 and 0.7 standard errors): a tie. f1 was 0.23 and 0.19 under (4.3 and 4.4): a loss. A
  judge of leather 6532 alone at draws 21-22 (`solo_lq_*`) ranks the roughness the same way: 0.2
  +0.04, 0.45 -0.25, 0.5 -0.13, 0.6 -0.10.
- **The words there are not about the tyres.** In each arm's 48 verdicts on leather 6532, 43-46
  name grain or speckle on the yellow tipper. 12-19 name white specks on the black chassis, as
  often for round 45 as for either arm. f1 was called a render 38 times, round 45 18; t1 24
  against 20. The words do not say why a matte tyre loses.
- **Tells** (`tellbar_t1.txt`, `tellbar_f1.txt`). f1: none rise past their A/A and the sampling
  floor. t1: four. Clear parts in the tent (+0.15) and table surface in the tent (+0.05); shadow
  on the tables (+0.07); focus in daylight (+0.03). Daylight's pictures are round 45's to the
  byte, so at least that one is the floor letting chance through.

**Bytes.** The 34 pictures with no tyre (set 6657 on every stage and draw, and the bench's
close-ups) are round 45's to the byte, for both arms.

**Time.** Best on the card (Best's car on the desk, four same-moment pairs, order turned): f1 was
1.002x pre261 (A/A 0.999). t1 was 1.030x, then 1.059x at a busier moment (A/A 1.156 and 0.989).
Its eight pairs' median is 1.039x (0.989..1.221), past the 1.03x bar. The browser's Best on set
6660: f1 0.986x (A/A 0.966), t1 1.001x (A/A 0.982).

**Next.**

- **Confirm t1 rather than build again.** It holds the four shots (+0.16 to +0.30) and ties
  round 45 on leather 6532. Two more pools at new judge seeds settle its tells. Eight more card
  pairs at a quieter moment settle its time. If both hold, it ships with its suite. Its comment
  says the floor's pool is the same in every sample of a pixel; the grain measures above say
  otherwise, so rewrite it from this record.
- **Judge leather 6532 pool by pool, at the same draws.** Its own draws differ by up to 0.3, more
  than any arm has moved it. A net A/A across pools hides that.
- **The tyres' grain is not the next thing to take out.** Its share of their light is no larger
  than round 45's, and the judge does not name it.

## 5ba. A tyre's tread without white specks (photoreal51, NO-GO)

**Not merged (NO-GO: the specks are gone, and the judge's gain went with them).** The build is on
branch `photoreal51` only: s1 `2d961d18f`, round 50's t1 (`c76f98140`) merged up to pre261 with
the rubber's ripple taken out. On the lead's look, t1's treads threw single white specks, and a
render with them does not ship. Their cause is found and taken out as a property of the tracer:
no tyre in the four tyre shots or in leather 6532 has one in the zoomed sheets. But the judge's
gain on those shots was the specks. It reads them as a used tyre's scuffs and dust. Without them,
three of the four shots fall back to round 45's level and leather 6532 loses. Results and scripts
are in `bench/results/photoreal51-2026-11-30/`.

**What the specks are** (`vars51.py`, `tyrespecks51.py`, `tyres_variants.txt`, `tyres_x5.txt`,
sheets `leather_6532_front_t1_x1_x2_x3.jpg` and `_rear_`). Round 49 gave rubber a ripple
(`rubber_skin`): two octaves of cells, 1.2 and 0.54 LDU across, that lean the normal by up to 0.1.
Round 50's lobe (roughness 0.2, a = 0.04) is narrower than that lean, so each cell is a small
curved mirror. Where one faces the room's bright window, it gathers it into one white point. The
specks are the same pixels in every draw: across four draws a speck's pixel moves 3 to 5 levels,
while it stands 40 to 70 over its neighbours. So they are not noise, and more samples would not
take them out. Round 50's guess, a narrow lobe meeting the bright light at few samples, is half
right: the lobe is narrow, but the points are the ripple's shape, not chance. Each diagnostic was
one change to t1, drawn at the same draw. Specks are pixels over 18 levels above their 9 x 9
median, per thousand tyre pixels; they count the edges of a tread block's sheen too, so the
brightest point is the measure of a white speck:

| tyres | leather 6532: specks, brightest | terrazzo 6532: specks, brightest |
| --- | --- | --- |
| round 45 (ABS) | 3.2, 99 | 3.7, 100 |
| t1 | 29.3, 180 | 33.1, 178 |
| x2: the ripple leans 0.04, the lobe's own a | 17.0, 140 | 18.9, 139 |
| x3: the coarse octave alone | 23.2, 197 | 28.8, 194 |
| x1: no lean (built as s1) | 16.0, 109 | 17.9, 108 |
| x5: s1, the sheen's strength mottled (4 draws) | 16.5, 114 | 17.2, 114 |

- **The lean makes them, not the lobe.** A lean as small as the lobe's own spread still sparkles;
  the coarse cells alone sparkle more. With no lean each tread block has one soft sheen, and the
  brightest point on a tyre is round 45's.
- **s1, as built.** `rubber_skin` and its constants are gone; a tyre's normal is never leaned
  (closest_hit's slope grain skips rubber, as before). The comment on `RUBBER_ROUGHNESS` is
  rewritten from round 50's record.

**Bytes and time** (s1). The 34 pictures with no tyre are round 45's to the byte. Best on the card
(Best's car on the desk, eight same-moment pairs, order turned): 1.005x pre261 (0.959..1.168; A/A
1.084). The browser's Best on set 6660: 1.009x (A/A 1.060).

**The judge** (two pools at judge seeds new to these rounds, 5101 and 5102: `solo_s1p*`,
`solo_t1np*`, `solo_x5p*`, `byshot_*.txt`). Each arm against round 45 at the same draws, round 45
at other draws as the A/A. t1 is round 50's own pictures judged again at the same seeds, so the
three arms differ only in their tyres. x5 is s1 with the sheen's strength (specular) mottled by
the ripple's two octaves, 0.4x to 2x of 0.5: a strength scales a highlight where it falls and
cannot gather light into a point.

| shot | t1 | s1 | x5 | A/A over the three arms' pools |
| --- | --- | --- | --- | --- |
| paper, set 6532 | +0.207 | +0.014 | +0.183 | -0.027..+0.001 |
| terrazzo, set 6660 | +0.297 | +0.221 | +0.151 | -0.034..+0.062 |
| leather, set 6660 | +0.187 | +0.053 | +0.095 | -0.060..-0.007 |
| wood, set 6660 | +0.286 | +0.027 | +0.133 | -0.026..+0.070 |
| leather, set 6532 | -0.023 | -0.250 | -0.196 | +0.002..+0.029 |

On leather 6532, pool by pool at the same draws (`se50.py`, `leather6532_bypool_*.txt`): t1
+0.03 and -0.07 (0.6 and 1.9 standard errors), s1 -0.37 and -0.13 (9.6 and 3.3), x5 -0.32 and
-0.08 (7.4 and 1.7). Round 45 against itself swings 0.23 to 0.34 between its own draws there.

- **The gain was the specks.** On paper 6532, 33 of t1's 48 verdicts name the tyres ("scuffs and
  whitish wear marks", "tiny flecks on the tires") and all 48 call it a photograph. s1's name them
  9 times, and 38 call it a photograph. On leather 6532 in pool 1, t1 was called a photograph 22
  times of 24, s1 once, x5 6 times. There t1's pictures differ from s1's in 2,200-2,300 pixels,
  all on the tyres but about 200 (16 levels at most) beside them. With t1's tyres the judge reads
  the dump bed's speckle as dust (21 of 24); with s1's, as the tracer's noise (dust 6). White
  points on the tread make it read the whole set as a used one (`why_*.txt`).
- **x5's mottled sheen brings back part of it**: the four shots +0.10 to +0.18, each past its A/A.
  Not leather 6532.
- **Tells** (`tellbar_*.txt`, `tellnoise_*.txt`). The judge's noise on a tell, measured where the
  pictures are round 45's to the byte (daylight and the bench's close-ups), is 0.82 and 0.79 times
  the sampling floor. s1: none rise past their A/A and that noise. t1: one, the shadow on the
  tables (+0.07, as in round 50). x5's were not measured.

**Next.**

- **Rubber is no gain on this judge without the specks, and the specks do not ship.** The judge
  rewards a used tyre's look: flecks, scuffs, dust. A real worn tyre's are matte, light grey and
  fixed to the rubber, there under any light, not glints of a window. Build that wear as a
  property of rubber, diffuse and the same in every draw, first under Played with, where wear
  belongs. Judge it beside photographs of used sets, with the lead's look on zoomed sheets.
- **s1 is the clean base for it.** No specks, round 45 to the byte wherever there is no tyre,
  and Best in the same time.
- **Judge leather 6532 pool by pool, at the same draws.** A net A/A across pools hides its 0.3
  swing between draws.

## 5bb. Matte rubber, worn grey on the raised tread (photoreal52, NO-GO)

**Not merged (NO-GO: wood 6660 and leather 6532 lose in every arm).** The build is only on branch
`photoreal52`. w1 is `f8daa0bac`: round 51's s1 merged up to pre261, with a matte rubber lobe and,
under Played with, the raised tread worn light grey. The wear is built as round 51 asked: fixed to
the rubber, diffuse, and the same in every draw. Three more arms test it. In all four, matte rubber
wins leather 6660 and terrazzo 6660 by more than any A/A. In all four, wood 6660 and leather 6532
lose. The wear never moves the judge further than the matte lobe does without it. On the lead's
look, d2 was the closest. Results and scripts are in `bench/results/photoreal52-2026-12-01/`.

**The photographs first** (`tyrephoto52.py`, `tyrephoto_arms.txt`). This table is the bench's two
sets beside their photographs, in the same boxes. Each cell is three numbers about the tyre pixels:
the median luma, the 90th-percentile luma, and the share of tyre pixels in a sheen.

| tyres | set 6532 | set 6660 |
| --- | --- | --- |
| photographs | 33.5, 51.9, 0.07 | 39.0, 52.0, 0.07 |
| round 45 (ABS) | 35.1, 42.8, 0.04 | 61.9, 71.9, 0.53 |
| s1 (satin, 0.2) | 57.3, 74.0, 0.46 | 55.9, 65.9, 0.47 |
| w1: matte 0.55, wear 0.07 | 57.9, 74.7, 0.22 | 48.9, 61.9, 0.11 |
| m0: matte, no wear | 53.1, 66.1, 0.26 | 45.6, 52.9, 0.33 |
| d1: matte, sheen halved (F0 0.02), no wear | 41.7, 51.9, 0.06 | 33.6, 38.6, 0.04 |
| d2: d1 with wear 0.14 | 45.9, 71.0, 0.11 | 35.9, 72.4, 0.10 |

- **In the photographs, tyres are dark and matte, with a sheen on 7% of the tread.** s1's satin
  lobe mirrors the window on nearly half of it: that is the checker the lead saw. A matte lobe at
  F0 0.04 spreads the window's light over the whole tread instead, so the tyre's median sits 15 to
  20 levels above the photographs'. Halving the sheen's strength (d1) brings the median within
  8 levels of the photographs' and the sheen share to theirs, on both sets.

**What was built** (w1 as committed; each other arm is a `vars51.py` change of it, drawn from its
own snapshot).

- `RUBBER_ROUGHNESS` goes from 0.2 to 0.55.
- `rubber_worn()` gives how worn a tyre's surface is under Played with (`scene.wear.x`). It reads
  only the part's own box:
  - The axle runs along the box's odd side; the other two sides are the most nearly equal.
  - The tread top is the box's outer radius.
  - The wear is full over the outer 0.5 LDU and gone 3 LDU in.
  - `gloss_noise` at 4 LDU breaks it into patches, with an offset for each part.
- Worn rubber is lightened to `RUBBER_WORN` (0.07 linear) and roughened to 0.8.
- No part or model is named. The wear is the same under any light and in every draw.
- d1 and d2 set the rubber's `specular` to 0.25 (F0 0.02). m0 and d1 switch the wear off.

**Sparkle, bytes and time.** Specks are counted as in round 51 (`tyrespecks51.py`, four draws,
`specks_arms.txt`): pixels more than 18 over their 9 x 9 median, per thousand tyre pixels, with the
brightest point.

| tyres | leather 6532 | paper 6532 | terrazzo 6532 |
| --- | --- | --- | --- |
| round 45 | 3.3, 99 | 30.2 | 3.5, 96 |
| w1 | 2.9, 103 | 37.4 | 3.0, 97 |
| m0 | 3.0, 100 | 30.6 | 3.6, 98 |
| d1 | 2.7, 100 | 29.4 | 3.3, 97 |
| d2 | 4.0, 116 | 59.0 | 4.1, 119 |

- **On 6660**, every arm has a third to a half of round 45's specks, because round 45's glossy
  blocks count.
- **d2's lighter wear stands out of its darker rubber as specks on 6532**: twice round 45's count
  on paper, and the brightest point 17 to 23 levels higher. w1's wear adds a quarter on paper. m0 and d1
  are at round 45's level or below it everywhere.
- **Bytes.** In all four arms, the 34 pictures with no tyre are round 45's to the byte.
- **Time.** The card is Best's car on the desk, 8 same-moment pairs. The browser is Best on set
  6660, 3 pairs. Each arm is beside pre261.

| arm | card | browser |
| --- | --- | --- |
| w1 | 1.041x (0.986..1.072; A/A 0.993) | 1.015x (A/A 0.965) |
| d1 | 1.016x (0.951..1.060; A/A 0.998) | 1.003x (A/A 1.011) |
| d2 | 0.975x (0.847..1.044; A/A 0.978) | 0.990x (A/A 0.984) |

  d2 carries the same wear code as w1 and is faster, so w1's card is the pairs' spread, not a
  cost.

**The judge** (two pools at new judge seeds, 5201 and 5202: `solo_*p*`, `byshot_*.txt`). Each arm
is against round 45 at the same draws, and round 45 at its other draws is the A/A.

| shot | w1 | m0 | d1 | d2 | A/A in the arms' pools |
| --- | --- | --- | --- | --- | --- |
| paper, set 6532 | -0.033 | -0.004 | +0.144 | -0.035 | -0.015..+0.076 |
| terrazzo, set 6660 | +0.129 | +0.211 | +0.089 | +0.183 | -0.030..+0.026 |
| leather, set 6660 | +0.154 | +0.190 | +0.201 | +0.204 | -0.033..0.000 |
| wood, set 6660 | -0.075 | -0.061 | -0.040 | -0.077 | 0.000..+0.046 |
| leather, set 6532 | -0.144 | -0.168 | -0.206 | -0.165 | -0.028..+0.021 |

- **Leather 6532, pool by pool, at the same draws** (`leather6532_bypool_*.txt`). w1 is -0.25 and
  -0.04, m0 -0.22 and -0.12, d1 -0.28 and -0.14, d2 -0.25 and -0.09. The draws decide more than the
  arms do:
  - Round 45's own pictures read 0.65 to 0.75 at draws 21-22 at both seeds, and 0.41 to 0.54 at
    draws 31-32.
  - The arms read 0.41 to 0.54 at draws 21-22 and 0.31 to 0.38 at draws 31-32.
  - The tyres are named in 2 or 3 of 48 verdicts whichever arm, yet the calls of "photograph" fall
    from 25-32 of 48 to 9-14.
- **Wood 6660.** For w1, m0 and d1, 14 to 17 of 48 verdicts call the tyres perfectly clean or
  uniform (round 45: 10 to 12). d2's wear brings that to 6 (round 45: 7), but its "photograph"
  calls fall to 1 of 48 (round 45: 7), on other reasons.
- **Tells** (`tellnoise_*.txt`). The judge's noise on a tell, measured where the pictures are
  byte-identical, is 0.76 to 0.94 times the floor. Rises past it:
  - w1: one, gloss on the tables (+0.02, at its floor).
  - m0 and d1: one each, clear parts in the tent (+0.12 and +0.15).
  - d2: two, the shadow on the tables (+0.07) and on every stage (+0.04).
- **w1 against m0, and d2 against d1, are the wear's own effect.** It moves a shot by up to 0.18
  either way. Neither pair lifts any of the four tyre shots both times. It lifts leather 6532 by
  0.02 and 0.04, well inside that shot's swing.

**Next.**

- **Leave the tyres as they are.** Over rounds 49 to 52, seven rubber arms without specks have
  been judged: r2, s1, x5, w1, m0, d1 and d2. Each wins on 6660 where round 45's glossy checker
  was. Each loses leather 6532, and from this round on, wood 6660 too. Only round 50's white
  specks held leather 6532, and specks do not ship.
- **The wear belongs nowhere yet.** It gained over the matte lobe in no shot it was judged on.
  Under Played with, it does not earn a place in the default plastic. At the lightness that shows
  on the lead's look, it counts as specks.
- **If the line is taken up again, d1 is its base.** It is matte with its sheen halved, comes
  nearest the photographs' median and sheen, and passes specks, bytes and time. Before judging it, judge
  leather 6532 over eight draws a side. At fixed draws, that bar measures a change against those
  draws' luck: round 45 reads 0.3 apart between its own draws there.

## 5bc. Round 52's d1 over eight draws: tyres are matte rubber (photoreal53, GO)

**Merged (GO, the lead's call: no shot loses, and one wins at every draw).** Round 52's d1 is the
code on branch `photoreal53-d1` (`2ba5ac14d`, merged up to pre261). A tyre is traced as matte
rubber (roughness 0.55) with half a dielectric's sheen (F0 0.02). It has no coat, no wear code
and no arm switch. Over eight new draws a side (41-48), d1 loses no shot. It wins leather 6660 by
far more than any A/A, and its mean is above zero on the other four. The brief's bar also asked
that paper 6532 and terrazzo 6660, wins at round 52's two draws, stay above round 45's A/A. Over
eight draws they sit inside it. The lead judged that bar stricter than the evidence needs: over
eight draws, a tie inside the A/A is a tie, not a loss. Results and scripts are in
`bench/results/photoreal53-2026-12-01/`.

**How it was judged.** Each shot is drawn at the 8 draws, d1 and round 45 from locked snapshots,
the d1 snapshot holding round 52's checked d1 import. That shader differs from `2ba5ac14d` only by
a wear branch no value reaches (`age > 2.0` after a clamp to 1) and by comments. Two pools per
shot, photoreal16's fixed solo judge at new judge seeds (5301-5304), 3 trials a round, 4 rounds:

- Pool 1: d1 and round 45 at draws 41-44, and round 45 at 45-48 as the A/A.
- Pool 2: the halves swapped.

Leather and wood are in pools 5301-5302. Paper and terrazzo were drawn at 41 and 45 first. There
round 45's paper read 0.83 at one draw and 0.55 at the other, so two draws could not tell a win.
They were drawn at all 8 and judged in pools 5303-5304. Two A/As are given:

- **The pools' A/A**: round 45 at one half against itself at the other, one value per pool.
- **Round 45's spread**: every split of its 8 draws into two halves of four, from its mean at
  each draw over all its verdicts.

| shot | d1 - round 45, pool by pool | mean | draws d1 under | 95% over draws | pools' A/A | round 45's spread |
| --- | --- | --- | --- | --- | --- | --- |
| leather, set 6532 | +0.135, -0.026 | +0.055 | 4 of 8 | -0.021..+0.143 | -0.015, +0.023 | ±0.301 |
| wood, set 6660 | +0.086, -0.008 | +0.039 | 3 of 8 | -0.016..+0.112 | -0.003, -0.000 | ±0.050 |
| paper, set 6532 | +0.023, +0.118 | +0.070 | 3 of 8 | +0.007..+0.145 | -0.037, +0.042 | ±0.299 |
| terrazzo, set 6660 | +0.081, +0.089 | +0.085 | 4 of 8 | -0.032..+0.215 | -0.091, +0.098 | ±0.204 |
| leather, set 6660 | +0.340, +0.352 | +0.346 | 0 of 8 | +0.268..+0.431 | +0.049, +0.069 | ±0.216 |

- **The two shots that read as losses hold.** No pool and no mean is below round 45's spread, and
  both means are above zero. Against the pools' two A/A values, pool 2 sits 0.011 (leather 6532)
  and 0.005 (wood 6660) under the lower one, with standard errors of 0.045 and 0.013. Round 52's
  -0.206 on leather 6532 was its two draws' luck: round 45 reads 0.27 to 0.82 between its own
  draws on that shot.
- **Leather 6660 is the one clear win.** d1 is above round 45 at every draw. The judge calls it a
  photograph 86 times in 96, round 45 21 times.
- **Paper 6532 and terrazzo 6660 gain, but within the A/A.** Paper's mean is above the pools'
  A/A but its first pool is not, and both are inside round 45's spread. Terrazzo is inside both.
  At two draws (41 and 45) they read +0.042/+0.125 and +0.119/-0.037, inside their A/As too.
  Paired by draw, paper's interval just clears zero, so it is likely a small real gain; terrazzo's
  does not clear zero.
- **What the judge says about the tyres.** Over the four pools, paper's verdicts name the tyres
  in 101 of 120 for d1, 55 and 50 for round 45. For d1 the tyres carry "dust specks", read as a
  photograph's. For round 45 they are as often "firefly-like white speckles", read as a render's.
  On terrazzo they are named in 2 of 120 for d1, and 15 and 17 for round 45. On leather and wood
  they are named in 0 to 6 of 96.
- **The lead's look: the checker is weaker, not gone.** The sheet is
  `sheets/leather_6532_rear_photo_r45_d1.jpg`: the rear pair at three times the judge's pixels,
  with the photograph above.
  - On leather 6532, d1's front tyres read as dull rubber, nearer the photograph than round 45's
    flat black.
  - On the rear pair, the tread blocks on the near tyre's flank still alternate lit and unlit in
    their two staggered rows, most at draws 45 and 42. Round 45's tread there is near-black, with
    no blocks to see.
  - The photograph shows the same tyres from nearly the same angle, and its tread does not
    alternate. Every block face is the same dark grey, with black gaps and a faint light line
    along each block's top edge.
  - But the photograph was taken on white in a soft, even light. The leather stage lights the
    truck from one side (its shadows are hard-edged), so the blocks turned to that light catch it
    and the others do not. The photograph cannot say whether a real tyre under that light would
    show the checker.
  - Over the whole tyre they already agree: the 90th-percentile luma is 51.9 in both, and the
    sheen share is 0.07 in the photograph and 0.06 in d1 (5bb).

**Bytes and time.** The 34 pictures with no tyre are round 45's to the byte. Best's car on the
desk, 8 same-moment pairs on the card: 1.013x the median (0.976..1.059; the A/A pair 1.004x).
The browser was not timed again: round 52 timed this shader at 1.003x.

**What was built** (on top of round 52's `f8daa0bac`, which was not merged; the whole tyre change
against pre261 is in `brick_world.gd`, `path_tracer.gd` and `path_tracer.glsl`):

- `BrickWorld._rubber` marks a tyre's batch (its category is Tyre, or its name begins Tyre or
  Tire). `PathTracer.stage` gives that batch's solid ABS colours the rubber finish. The window's
  look and every other part are as they were.
- `surface_of` gives rubber `RUBBER_ROUGHNESS` 0.55, `RUBBER_SPECULAR` 0.25 (F0 0.02) and no coat.
  Dust, handling and specks go on it as on ABS, but no coat does. `SKIN_RUBBER` leans no normal
  (5ba).
- Round 52's wear (`rubber_worn`, `RUBBER_WORN`) is gone. It lifted no shot, and at a lightness
  that shows, it read as specks.

**Next.**

- **The rear tyres' checker on a table.** It is the one tyre tell left on the lead's look. A
  photograph of a tyre under the tables' one-sided light would say whether a real tyre shows it.
  Only then is it worth a round.
- **Any later round should be judged over eight draws.** On four of these five shots, round 45's
  own spread between halves of its draws is 0.2 to 0.3. Two draws cannot read a change smaller
  than that, whether it shows as a win or a loss.

## 5bd. Best's samples where its grain is, at the same count (photoreal54, NO-GO)

**Not merged: two bars fail.** Leather 6660 falls below round 53's A/A, and Best takes 1.33x as long
on the card for the same number of samples. The code is kept on branch `photoreal54-a1` (`6f35276b6`).
Results and scripts are in `bench/results/photoreal54-2026-12-01/`.

**Where the samples went.** On a table at 1024 px, every tile got its 128. Then 900 to 1,270 of the
4,096 tiles got more than 256, up to 1,024 (four times the count), and the median tile kept 128. Those
tiles are the darks: the shadow under the model, its dark parts and the shaded side of the stage.
Their grain measured 160 to 280 levels squared at the share, against a median of 2.5 to 16.

**How it was judged.** Each shot was drawn at the 8 draws 41-48 in both arms, from locked snapshots
holding each tree's own import: round 53's (`7f124e04`) and the arm's. Two pools ran photoreal16's
fixed solo judge at seeds 5401-5402, 3 trials a round, 4 rounds:

- Pool 1: the arm and round 53 at 41-44, and round 53 at 45-48 as the A/A.
- Pool 2: the halves swapped.

The bar is round 53's spread: every split of its 8 draws into two halves of four.

| shot | arm - round 53, pool by pool | mean | draws under | 95% over draws | round 53's spread |
| --- | --- | --- | --- | --- | --- |
| leather, set 6532 | +0.072, +0.093 | +0.083 | 3 of 8 | -0.061..+0.236 | ±0.319 |
| leather, set 6660 | -0.264, -0.180 | **-0.222** | 7 of 8 | -0.328..-0.115 | ±0.165 |
| wood, set 6660 | -0.101, +0.015 | -0.043 | 3 of 8 | -0.127..+0.025 | ±0.156 |
| paper, set 6532 | +0.161, +0.077 | +0.119 | 2 of 8 | +0.022..+0.250 | ±0.222 |
| terrazzo, set 6660 | -0.045, +0.320 | +0.137 | 2 of 8 | -0.018..+0.280 | ±0.203 |

- **Leather 6660, round 53's clear win, is lost.** The judge calls the arm a render on 65 of 96
  verdicts, against 27 for round 53. It names the shadow 43 times (against 20), and smear or
  denoising 18 times (against 5). Its reasons:
  - the white bricks' specks look evenly spread, "like path-tracing sampling noise" or a procedural
    grime texture;
  - the floor "looks like denoised path-tracing noise".
- **Paper 6532 likely gains.** It is above zero paired by draw, but inside the spread. Terrazzo gains
  inside the spread too.
- **The grain a person sees does not move.** The fine grain (luma minus its 1.5 px blur) was measured
  in each picture's darkest and lightest quarter, as the median over the 8 draws, in 8-bit levels:

  | shot | darkest quarter, round 53 → arm | lightest quarter, round 53 → arm |
  | --- | --- | --- |
  | leather 6532 | 2.22 → 2.21 | 5.12 → 5.09 |
  | leather 6660 | 4.52 → 4.50 | 7.13 → 7.13 |
  | wood 6660 | 5.12 → 5.10 | 6.15 → 6.14 |
  | paper 6532 | 7.26 → 7.18 | 0.75 → 0.75 |
  | terrazzo 6660 | 5.50 → 5.48 | 5.99 → 5.97 |

  The clean, kept as round 45/53's, reads each pixel's noise from its own count. So a tile given four
  times the samples is cleaned half as wide, and comes out with the same grain. What moves is the clean's
  width: it is narrower in the darks and wider in the tiles left at 128. On leather 6660 the judge
  reads the second as sampling noise and smear. The sheet sent before the judge is
  `sheets/darks_leather_d41.jpg`.

**Bytes and time.**

- **Bytes.** The 8 pictures the change must leave alone are round 53's to the byte: the window look
  at 256 samples, and the product look at 32 (under the 64 it starts at), with and without a desk,
  at seeds 1 and 2.
- **The card.** Best's car on the desk, 8 same-moment pairs: card time 1.330x the median
  (1.244..1.398) and own time 1.263x, against an A/A pair of 1.008x.
- **Why it is slower.** In 3 more pairs, each tile was given another tile's count: the same counts and
  the same samples in all, but not where the grain is. The card time was then 1.101x
  (1.075..1.139). About a tenth is the counts being uneven within a pass. The rest is where they go: a
  sample in the darks, among the model's parts and under it, costs the card more than one on the open
  table or the paper.
- **The browser.** The page's port of the resolve did not compile: GLSL ES 3.00 has no
  `unpackUnorm4x8`, so Best in a browser could not have drawn. `6f35276b6` unpacks the bytes by hand.
  With the fix, the ported shaders compile and draw set 6660. The pass is 1.003x round 53's over 3
  same-moment pairs (0.999..1.011; A/A 1.024). That run is 8 samples, under the 64 the sharing starts
  at, so it times only what the shaders added. The browser's sharing itself was never timed, and on
  the card it costs 1.33x.

**Next.**

- **Spend by the card's time, not by samples.** Even with the samples where they cost the same, the
  rule could not pass the time bar. A rule that weighs a tile's grain against its cost needs each
  tile's time, which the tracer does not measure.
- **A clean that keeps its width.** More samples only help the look if the clean does not narrow to
  match them. Raising a tile's count while keeping round 53's width would lower its grain. The
  leather 6660 loss says the tiles left at 128 must not get worse to pay for it.

**What was built** (branch `photoreal54-a1`, on round 53's `5a4ef31de` merged up to pre261):

- **The rule, the same on the desktop and in a browser.** Best's picture asks for its samples (256 unless
  the person sets fewer). Every pixel is given the first half of them. Then each 16-pixel tile's grain is
  measured as the picture shows it: the two halves of its samples are drawn through the look's own
  exposure, curve and sRGB, and the grain is the mean square of how many 8-bit levels apart the two
  draw, over four (the variance a pixel's mean of all of them carries). Round 47 measured the darks'
  grain the same way.
- **Where the rest go.** Each tile over one level of grain is given as many samples as bring it down
  to that level (its share times its grain over the level), at most four times the picture's count. A
  tile under it keeps its share. The level is found by halving (40 steps) so the samples in all are the
  picture's: no more and no fewer than the same picture drew before, to within the tiles' rounding down.
  This spends them where the grain is greatest, which on a table is the darks: the shadow under the
  model, its dark parts and the stage's shaded side.
- **What it is not.** It is not per model, stage, look or colour. It applies wherever Best cleans its
  picture (the Product look) at 64 samples or more. The window's look, a picture of fewer samples, and a
  picture with nothing measured draw every pixel the same, as before, to the byte. The clean is round
  45/53's: each pixel's noise is read from its own count, so a tile given more is cleaned no wider for
  it.
- **How the sums are kept.** Each pixel's sums stay its mean times the picture's count, so the resolve,
  the clean and the gauge divide by the picture's count as before. `samples_of` in both shaders maps
  the picture's count to a pixel's own: the same up to the share, then its tile's own count spread over
  the rest, so a picture half done has each tile half way to its own.
- **Desktop.** `PathTracer.adapt` is called by `StudioRender` when it cleans. `trace` ends a block at
  half the share (`_half` keeps a copy of the sums) and at the share. The resolve shader's measure mode
  writes each tile's grain as a float's bytes, and `shared_out` writes the counts to the `Quota` buffer
  both shaders read (binding 12 in the tracer, 4 in the resolve).
- **Browser.** The page already keeps its even samples apart for its clean, so the grain is read from
  them. The counts go in the place's table texture at `QUOTA_AT` (WebGL2 has only 16 texture units).
  `tracer_port.py` ports `samples_of` to read them there.
- **Proof, on the branch.** `tools/probe.sh pathtrace -- --only=shared` checks the rule on made-up
  grain, then the car in the Product look: half its samples everywhere, the grainiest tiles and the
  darks given the most, the picture's count in all. It also checks that the window look gives every
  pixel the same. That probe was not run, because the round stopped at its bars. `photoreal_probe`
  printed each draw's counts and grain in this round's 64 draws.
## 5be. The judge's top untried tell: the studs' letters (photoreal55, NO-GO)

**Not merged (NO-GO: no shot moved past round 53's A/A).** Round 55 read the judge's own reasons
on round 53 (pre261's Best), took the most-named one no round had tried, and built it as a
property of Best. It moved no shot past round 53's spread and lost none. The code is kept on
branch `photoreal55-g1` (`80c0a39e8`). Results, the ranked reasons and the scripts are in
`bench/results/photoreal55-2026-12-01/`.

**The ranked reasons.** Every verdict round 53's Best has had on the five table shots was read:
1,728 verdicts, 785 of them "render". Each verdict's reason and render tells were sorted into
kinds (`tells_round53.txt`, made by `scripts/tells55.py`). The count is the render verdicts whose
reason names the kind:

| kind | decides | named in all | rounds that tried it |
| --- | --- | --- | --- |
| dirt pattern | 588 (0.75) | 0.29 | 46 |
| tracer noise | 502 (0.64) | 0.44 | 47, 48, 54 |
| **stud logo** | **330 (0.42)** | **0.25** | **none: this round** |
| table surface | 326 (0.42) | 0.07 | none (one stage's material) |
| focus | 283 (0.36) | 0.14 | 23, 35 |
| clean plastic | 217 (0.28) | 0.47 | 15, 36, 46 |
| light | 212 (0.27) | 0.18 | 44 |
| geometry/alignment | 190 (0.24) | 0.06 | none |
| backdrop | 163 (0.21) | 0.42 (photographs 0.81) | 36, 42, 43 |
| edges/bevels | 154 (0.20) | 0.19 | none |

- **The stud logo was the top untried kind.** The judge never names it on a photograph. Most of
  it is wood 6660, which names it in 205 of its 298 render verdicts. Leather 6532 has 43 of 210,
  terrazzo 6660 45 of 176, paper 6532 17 of 53, leather 6660 20 of 48. The phrases are all one:
  "studs lack LEGO logo", "studs without LEGO logo", "no LEGO logo visible on the studs".
- **The table surface is next, but it is one stage's material.** Wood names it in 186 verdicts and
  terrazzo in 101. The brief allows no change made per stage.
- **The bench's two sets on white have no render verdicts.** The judge called them photographs in
  all 48 of round 53's verdicts, and in all 576 of this round's.

**What the look showed.** At the judge's pixels (the 1024 JPEG), the 6660 photograph's white
studs show their letters as soft dark marks. Round 53's studs show a faint grid of light
hairlines: the letters' lit flanks, with almost no dirt on most studs. The grime in the letters'
lee (photoreal8, 5l) was there, but its amount was `key_hash` from 0 to 1 a stud, at 0.45 of the
light at most.

**What was built** (`80c0a39e8`, only `path_tracer.glsl`; the browser's shader is made from it, so
the rule is the same there):

- In `stud_logo`, every stud's letters now hold at least `LOGO_GRIME_LEAST` (0.6) of the dirt the
  dirtiest stud holds, where before some held next to none.
- In `surface_of`, that dirt takes `LOGO_GRIME_DARK` (0.6) of the light at its densest (0.45
  before), times the part's age.
- New plastic (age 0) and the window look draw as before.
- A stronger arm (0.8 of the dirt, 0.85 of the light) was queued for import at the same time. It
  was taken out of the queue unjudged: this arm's import waited 1 hour 40 minutes for heavy's slot
  (load 100 to 130), which left time to judge one arm.

**The sheet before the judge** (`sheets/wood6660_d41_studs_r53_mine.jpg`, sent to the lead before
the pools): wood 6660 at draw 41, at four times the judge's pixels, round 53 beside this round.
The letters' strokes read a little darker, but still not as the photograph's dark letters. On the
6660 shots, about 1,450 of the judge's pixels moved by more than 6 of 255 in luma, by 9 on
average. On the 6532 shots, at most 11 did: its studs are mostly too small, or not white.

**How it was judged.** It was judged as round 54 was (5bd): eight draws a side (41-48),
photoreal16's fixed solo judge, two pools at new judge seeds (5501, 5502), 3 trials a round,
4 rounds.

- Pool 1: this round and round 53 at draws 41-44, and round 53 at 45-48 as the A/A.
- Pool 2: the halves swapped.
- Round 53's table pictures are round 54's (the same shaders to the md5). Its bench pictures were
  drawn here from a snapshot holding round 54's checked import.

| shot | this round - round 53, pool by pool | mean | draws under | 95% over draws | round 53's spread |
| --- | --- | --- | --- | --- | --- |
| leather, set 6532 | -0.107, +0.005 | -0.051 | 4 of 8 | -0.197..+0.081 | ±0.322 |
| leather, set 6660 | -0.001, +0.073 | +0.036 | 3 of 8 | -0.031..+0.113 | ±0.126 |
| wood, set 6660 | +0.063, +0.051 | +0.057 | 1 of 8 | +0.005..+0.109 | ±0.117 |
| paper, set 6532 | +0.001, -0.070 | -0.034 | 6 of 8 | -0.089..+0.001 | ±0.229 |
| terrazzo, set 6660 | -0.001, +0.093 | +0.046 | 3 of 8 | -0.066..+0.154 | ±0.233 |
| bench, set 6532 | +0.003, -0.002 | +0.000 | 5 of 8 | -0.005..+0.007 | ±0.018 |
| bench, set 6660 | -0.002, -0.003 | -0.003 | 6 of 8 | -0.006..+0.002 | ±0.019 |

- **Nothing falls, nothing rises past the A/A.** No pool and no mean is below round 53's spread,
  and none is above it.
- **Wood 6660 is likely a small real gain.** It is the shot where the tell lives. This round is
  over round 53 at 7 of its 8 draws, and the interval over draws clears zero. But +0.057 is half
  of round 53's own spread there.
- **The tell itself barely moved.** Wood 6660's verdicts named the logo among their render tells
  59 times in 96 for this round, against 66 and 65 for round 53 at the same and the other draws.
  Over all seven shots it was 107 against 119 and 114. The dirt pattern was named 141 times
  against 147 and 150, so the darker letters did not read as added dirt (`armtells55.txt`).

**Bytes and time.**

- The car at Best, window look at 256 samples and the product look's new plastic at 32, on no stage
  and the desk, seeds 1 and 2: all 8 pictures are round 53's to the byte (`bytes_outside.txt`).
- Best's played car on the desk, 8 same-moment pairs on the card: 1.009x the median (0.974..1.064;
  the A/A pair 1.043x).
- The browser's pass on the desk's set 6660, 3 same-moment pairs: 0.979x (A/A 0.990x). The port
  carries the change.

**Next.**

- **The letters must read at the judge's pixels before they are judged.** At 1024 a white stud's
  top is about 45 pixels across, and a 0.6 LDU band of dirt is about 2 pixels. Measure the
  photograph's letters there first: luma of the strokes and of the stud top between them, on 6660's
  white studs. Then build the letters to that contrast, and look at the sheet before any pool.
  The dirt may need to fill the letters' counters, or the strokes may need to shade darker.
  Thin dirt at their feet is not enough.
- **Then the untried kinds.** Geometry/alignment (190) and edges/bevels (154) are general
  properties. Table surface (326) is a material per stage, so it is not one.
- **The import queue is the round's clock.** Both strengths were queued at the start, and the
  first came out of heavy after 1 hour 40 minutes. At that load a four-hour round has room for
  one judged arm. Its strength has to be chosen from the look before the import, not after it.

## 5bf. The studs' letters as rounded ridges (photoreal56, merged on the lead's call)

**Merged, though the bar was not met.** The bar asked for wood 6660 above round 53's A/A. It came
out at +0.079, inside round 53's ±0.140. But it was over round 53 at all 8 draws, and its
interval over draws (+0.037..+0.133) clears zero. The tell it was built for nearly went: on wood
6660 the judge said the letters decided a render verdict 3 times in 96, against 52 and 59 for
round 53. No shot fell, the window look is the same to the byte, and Best takes as long. The
lead merged it on that (12-01): a removed tell with nothing lost is the ground the next round
stands on. The unit's own words below say NO-GO, as it reported.
Results, sheets and scripts are in `bench/results/photoreal56-2026-12-01/`.

**What the photograph's letters are, at the judge's pixels.** Each picture was resized to 1024
wide, as the judge gets it. A white stud's top is then about 45 pixels across and an LDU about 4
(`scripts/measure56.py`; the stud's top is an ellipse, its letters the inner 0.75 of it).

| stud (wood 6660, draw 41) | dark marks | their depth | mark width | light marks | spread |
| --- | --- | --- | --- | --- | --- |
| photograph, back stud 2 | 15% | 6.6 levels | 2.5 px | 7% | 3.5 |
| photograph, back stud 1 | 2% | 5.5 | 1.7 | 2% | 2.0 |
| round 53, back stud 2 | 10% | 6.5 | 1.5 | 0% | 2.5 |
| this round (0.32), back stud 2 | 24% | 8.0 | 2.3 | 9% | 4.5 |

- **The photograph's letters are soft marks.** They are 2 to 4 pixels wide and 6 to 7 levels
  under a top of about 245. A lighter flank runs beside them. A macro photograph of a stud
  (`tools/photoreal/photos/three_2x2_top.jpg`) shows why: each stroke is a rounded ridge about
  0.6 LDU wide, lit on one side and shaded on the other.
- **Round 53's letters were hairlines.** Their dark marks were as deep as the photograph's, but
  1.5 pixels wide. They lay in a regular grid of thin bars across a rectangle. The strokes were
  flat-topped, with flanks a fifth of an LDU wide, so each letter was drawn as an outline one
  pixel wide.
- **Coloured studs.** On 6532 the photograph's yellow studs show no letters. Its old grey and
  black studs show faint mottled marks. Ours show none on grey or yellow, before or after.

**What was built** (`photoreal56-v2`, `path_tracer.glsl` and `plastic_body.gdshaderinc`; the
browser's path tracer is ported from the first, so the rule is the same there):

- `logo_height` raises each stroke as a rounded ridge: `LOGO_RISE` (0.32 LDU) on its spine,
  falling as `(1 - x²)²` to the stud's top `LOGO_STROKE` (0.5 LDU) to each side. Before, it was
  a flat-topped bar 0.2 LDU high. A worn mould's `soft` widens the stroke, as before.
- The grime in the letters' lee keeps its band at the strokes' new foot.
- Best without a ray-tracing card raises the same letters (its copy of the rule in
  `plastic_body.gdshaderinc`).

**The look before the pool.** Three strengths (`LOGO_RISE` 0.22, 0.32, 0.45) rode one import.
That import waited in heavy from 12:23Z to 13:47Z and ran in 25 seconds. The sheet went to the
lead at 13:53Z (`sheets/sheet56_d41.jpg`, `back_wood_d41.png`, `back_wood_d41_str.png`):
photograph, round 53, then the three strengths at draw 41.

- **0.32 was this unit's pick.** Its marks' width (2.3 px) and lit flank (9%) were the
  photograph's (2.5 px, 7%). 0.22 left almost no lit flank, and 0.45 was twice as deep.
- **At three times the judge's pixels, every strength still reads as sharp bars.** The
  photograph's marks are soft blotches.
- **No word came from the lead by 14:30Z.** As said at 14:15Z, the pools then judged 0.32.

**How it was judged.** As round 55 judged (5be): eight draws a side (41-48), photoreal16's fixed
solo judge, two pools at new seeds (5601, 5602), 3 trials a round, 4 rounds, the halves
swapped between the pools. Round 53's table pictures are round 54's.

| shot | this round - round 53, pool by pool | mean | draws under | 95% over draws | round 53's spread |
| --- | --- | --- | --- | --- | --- |
| leather, set 6532 | -0.079, -0.011 | -0.045 | 5 of 8 | -0.124..+0.033 | ±0.294 |
| leather, set 6660 | +0.039, +0.043 | +0.041 | 4 of 8 | -0.012..+0.096 | ±0.129 |
| wood, set 6660 | +0.098, +0.061 | +0.079 | 0 of 8 | +0.037..+0.133 | ±0.140 |
| paper, set 6532 | +0.028, -0.019 | +0.004 | 3 of 8 | -0.028..+0.039 | ±0.195 |
| terrazzo, set 6660 | -0.019, +0.042 | +0.012 | 3 of 8 | -0.071..+0.091 | ±0.237 |
| bench, set 6532 | +0.013, +0.004 | +0.008 | 3 of 8 | +0.002..+0.015 | ±0.018 |
| bench, set 6660 | -0.004, +0.001 | -0.002 | 5 of 8 | -0.006..+0.003 | ±0.017 |

- **Nothing falls, and nothing rises past the A/A.** Wood 6660 is over round 53 at every one of
  its 8 draws, and the interval over draws clears zero. Round 55's darker dirt had +0.057 there,
  over at 7 of 8.
- **The tell the round was built for nearly went** (`armtells56.txt`). On wood 6660, the judge
  named the logo among a render's tells 24 times in 96, against 70 and 71 for round 53 at the
  same and the other draws. The logo decided the verdict 3 times, against 52 and 59. Over all
  seven shots it was named 62 times, against 118 and 114.
- **Where the logo is still named, the judge says it can't see it.** The 24 tells on wood
  6660 all read "studs lack visible LEGO logo detail" or "no LEGO logo visible on the studs".
  None says the letters look wrong. On the other 6660 shots the logo was named little before
  and after: leather 7 times (7, 6), terrazzo 7 (16, 14).
- **The judge still calls wood 6660 a render.** It did 77 times in 96, against 88 and 84. Its
  reason is now the dirt pattern, named 77 times (83, 81). Dirt is named more on terrazzo (31
  against 18 and 24) and leather 6532 (36 against 24 and 30).
- **The lead's look at the sheets.** Even stretched, ours read as a crisp grid of upright bars.
  The photograph's read as soft, irregular blotches on a soft-edged stud top.

**Bytes and time.**

- **Window look: 4 of 4 the same to the byte** (`bytes_outside.txt`). These are the car at Best,
  window look, 256 samples, on no stage and on the desk, seeds 1 and 2.
- **Product look: the 4 pictures differ, by design.** These are the same car in new plastic at
  32 samples. Its studs are moulded, and every stud's letters changed. On no stage 2% of the
  pixels differ, all on the model. On the desk 11% differ, but only about 2,300 by more than 8
  of 255. Those lie on the stud tops and the headlights' studs
  (`sheets/bytesdiff_desk_s1.png`). The rest are light bounced off the studs.
- **The card:** Best's played car on the desk, 8 same-moment pairs. The median was 0.999x
  (0.974..1.030; the A/A pair was 1.017x).
- **The browser:** the pass on the leather table's set 6660, 3 same-moment pairs. It was 0.984x
  (A/A 0.993x). The port carries the change: its shaders hold `LOGO_RISE`, and its pictures
  differ from round 53's on about 2,700 pixels by more than 8.

**Next.**

- **Take 0.32 if a removed tell is enough to merge.** The letters now read as letters to the
  judge: on wood 6660 they went from its top reason to almost never. Every shot held, the
  window look is unchanged to the byte, and the time is the same. What still fails the bar is
  the score, not the tell.
- **Wood 6660's next tell is the dirt pattern.** It is named in 77 of 96 verdicts. Round 46
  tried dirt, so read what the judge says of it now before building.
- **The letters' next lever is their shape and softness, not their strength.** They are still a
  crisp grid of bars where the photograph's are soft blotches. Change that (bars to blotches at
  the judge's pixels) if the letters come back as a tell. Deeper or higher ridges are not the
  lever: 0.45 only drew the same bars darker.
- **The import queue was the clock again.** One heavy wait (84 minutes) carried all three
  strengths, which worked. Snapshots copy pre261's `.godot`, so a branch based on an older
  pre261 than the one checked out fails `fresh_import --check`. Rebase onto the current pre261
  before making snapshots.

## 5bg. A photograph's dirt, and the grit gathered where a part is not wiped (photoreal57)

**NO-GO: a record only; the shader stays round 56's.** The change was built on branch
`photoreal57` (`1db0a1a48`, taken out again in the record's own commit), from round 56's merged
letters (`photoreal56go`, `74667432c`). It took the dirt tell off the white bricks (named in 70 of
672 verdicts, round 56 150) but put paper 6532 below round 56 at all 8 draws: on black plastic
under a high key the open faces' extra pale fluff reads as a path tracer's fireflies. Its one
import of three strengths waited in heavy from 15:07Z to 18:00Z (2 h 53 min, the load gate).
Results, scripts, sheets and the judge's pools are in `bench/results/photoreal57-2026-12-01/`.

**What the judge says of the dirt** (round 56's pools, `scripts/dirtcluster57.py`). Wood 6660 was
called a render in 77 of 96 verdicts, and dirt is named in 77 of them: specks 76, spread evenly 71,
a procedural or applied texture 73, on the white bricks 71. Not one says where on a part the
specks are wrong (edges 1, crevices 0). Leather 6532 says the same in 63 render verdicts and
terrazzo 6660 in 43. On the photographs the judge names something else: 6660's photograph is
"yellowed unevenly" (23 of 24) and scuffed or smudged (24), with a speck named once; 6532's has
dust specks on its black tyres and faint scuffs. The bench (the tent) draws the same specks as the
tables and is called a photograph 96 times in 96, so the specks are not wrong everywhere: they are
wrong on a white face the key lights from behind. (A first count put 46 of the wood verdicts at
the edges: the word "rim" matched inside "grime". The pattern now asks for the whole word.)

**What the photographs' dirt is, at the judge's pixels** (each picture 1024 wide, as the judge
gets it; `scripts/dirtmeasure57.py`). A speck is a pixel more than 6% darker than its 7 x 7 face
median, counted once a 3 x 3, per 1,000 flat face pixels; seams and stud letters are left out as
not flat. Round 56 over its 8 draws a shot:

| place (6660 unless named) | photograph | wood | leather | terrazzo | bench |
| --- | --- | --- | --- | --- | --- |
| cab door, open white face | 0.00 | 0.50 | 1.00 | 0.89 | 0.24 |
| cab pillar, open white face | 0.00 | 0.25 | 0.31 | 0.28 | 0.23 |
| front bricks' sides, with their joints | 7.60 | 3.34 | 0.00 | 2.17 | 8.94 |
| rear bricks' sides, with their joints | 7.25 | 9.62 | 10.80 | 10.47 | 10.22 |
| 6532 tyre flank, light specks | 21.8 | | 26.0 | (paper 13.5) | 10.4 |

- **A photograph's open white face has no dark point.** Its dark marks are along the joints
  between bricks and round the handle, a few pixels wide; over the open face it varies broadly
  (2-3% of its level over 15 px, yellowing and film), never in points. Its black tyres carry many
  pale specks.
- **Ours spreads its dark grit evenly over every face.** A dark speck on the open white door is
  2-3 pixels across at 20-40% under its face, one in every 1,000-4,000 face pixels: few, but
  every one is a point the photograph does not have, on the faces the eye reads first. The
  bench's softer, flatter tent light shows them shallower.

**What was built** (`path_tracer.glsl` `crevice_of`, `GRIT_OPEN`, `GRIT_GATHER`, `CREVICE`; a
property of the plastic, the same on every shot; the browser's path tracer is ported from this
shader, so the rule is the same there):

- **The dark grit lies where a part is not wiped.** `crevice_of` is 1 in a part's crevices: the
  joint along a side's foot where it meets the part below, and the ring round each stud's foot on
  the part's top, both `CREVICE` (1.5 LDU) wide with a soft edge, and 0 on an open face.
- **A crevice gathers more.** A crevice holds `GRIT_GATHER` (1.0) more specks, and all of its
  specks are grit. An open face keeps `GRIT_OPEN` (0.2) of its grit; its other specks are the pale
  fluff, which on white plastic shows little and on black shows pale, as the photographs' dust
  does. The count of specks on an open face is round 56's.
- **New plastic is untouched.** With no dust asked for (the window look, the product look's new
  plastic) `mote_at` returns before any of it, as before.
- With `GRIT_OPEN` 1 and `GRIT_GATHER` 0 the rule is round 56's. The crevice is read at the point
  shaded, not at the speck's centre (`surface_of` has no part transform to carry a speck's centre
  into the part's own space), so a speck across a crevice's edge is grit inside it and fluff or
  nothing outside, as grime pressed into a corner is.

**Why this and not round 46's patches** (5av). Round 46 cut the specks by a fifth to a quarter,
paled them and gathered them into 24 LDU patches. The dirt tell fell, but "clean plastic" rose on
every stage, and the patches read as "small scuff marks that look like an added texture". This
round keeps the count of specks on every face and moves only their darkness: dark where a
photograph is dark, at the joints and the studs' feet, and pale on the open faces.

**The look before the pool.** The import ran at 18:00Z, in 30 seconds, every version and stage
compiled. Draw 41 of wood 6660, leather 6532 and 6660 and the bench, at `GRIT_OPEN` 0.5, 0.2 and
0, beside round 56 and the photograph at the judge's pixels (`sheets/wood6660.png`,
`sheets/leather6532_bench.png`, `sheets/rows/`; `look/dirtmeasure_look.txt`), went to the lead
at 18:08Z:

| wood 6660, draw 41 | round 56 | 0.5 | 0.2 | 0 | photograph |
| --- | --- | --- | --- | --- | --- |
| dark points on the open cab door (`rows/wood_door.png`) | 3 | 2, 1 pale | 1, 2 pale | 3 pale | none |
| door specks over 15% deep, a 1,000 face px | 0.44 | 0.29 | 0.15 | 0.00 | 0.00 |
| pillar specks' depth | 0.45 | 0.18 | 0.18 | 0.18 | none |
| rear bricks' sides with their joints, dark | 7.54 | 7.91 | 7.91 | 7.91 | 7.25 |

The count of specks on the door holds; what changes is how dark they are. The leather tyres and
the bench's door are as they were within a speck. 0.2 was this unit's pick: two of three dark
points on an open face go pale, without the open faces going spotless (round 46's loss). The
lead had not answered in 20 minutes, so the pools judged 0.2 on this unit's own look. The look
held no paper shot, and paper is where it lost.

**The judge** (photoreal16's solo judge, two pools, seeds 5701 and 5702, 8 draws a side, the
halves of round 56's draws as its A/A; `judge57.txt`, `armtells57.txt`, `dirt_clusters57.txt`):

| shot | 0.2 − round 56, pool 1 / 2 | round 56's split A/A | draws under round 56 | verdict |
| --- | --- | --- | --- | --- |
| paper 6532 | −0.240 / −0.446 | ±0.177 | 8 of 8 | **below** |
| leather 6532 | +0.092 / +0.112 | ±0.309 | 2 of 8 | held |
| leather 6660 | +0.034 / −0.010 | ±0.107 | 3 of 8 | held |
| wood 6660 | −0.023 / +0.014 | ±0.130 | 4 of 8 | held, not over |
| terrazzo 6660 | +0.103 / −0.097 | ±0.334 | 4 of 8 | held |
| bench 6532 | −0.001 / +0.001 | ±0.007 | 4 of 8 | held |
| bench 6660 | −0.005 / −0.007 | ±0.009 | 5 of 8 | held |

- **Judge bar: fails** on paper 6532. Wood 6660 is not over round 56 at most draws (4 of 8 under,
  mean −0.004).
- **Dirt named less: yes,** everywhere but paper. Over the seven shots the dirt is named in 70
  render verdicts (round 56 150, its other half 148): wood 58 (81), leather 6532 6 (35), terrazzo
  5 (23). But wood is still called a render 83 times in 96, as round 56 was: with the specks gone
  quiet, its verdicts name the clean, flat, even plastic and the white tent.
- **Bytes: hold.** The car at Best with new plastic, window look 256 and product look 32, desk and
  no stage, seeds 1 and 2: 8 of 8 the same to the byte as round 56 (`bytes_outside.txt`).
- **Time: within noise, not proven to 1.03x.** Card median 1.039x over 8 same-moment pairs (own
  time 1.088x), against a same-moment A/A of one pair at 1.187x; the browser's pairs were stopped
  at NO-GO (`timing/`).

**The tells ranked again** (the arm's render verdicts against round 56's, two pools, 672 a side):

1. **Paper 6532: bright specks on the black tyres and dark plates read as fireflies.** Called a
   render 70 of 96 (round 56 13); the dirt decides 52 (6). "Small bright specks are scattered evenly
   over the black tires and dark parts, which looks like path-tracer firefly noise more than real
   dust." With `GRIT_OPEN` 0.2 nine in ten of an open face's specks are pale fluff, where round
   56 had one in two; on black plastic under the paper's high key that is a field of bright single
   pixels. The photograph's tyres do carry pale dust (21.8 a 1,000 against round 56's 13.5 on paper),
   but as fewer, softer, larger specks, not single bright pixels.
2. **Wood 6660: clean, even plastic and the tent.** Called a render 83 of 96 either way; dirt
   named 58 (81), the stud letters 20 (27). With the grit quiet, the judge says "perfectly clean
   and evenly coloured" and "a seamless white backdrop". The photograph's yellowing and smudges
   (2-3% broad unevenness, section above) are what wood now lacks.
3. **Leather and terrazzo: better, inside their A/A.** Leather 6532 is called a render 46 times
   (61), dirt named 6 (35).

**Next.** Keep this round's grit in the crevices, but let the grit an open face does not keep go,
not turn into fluff: then a black part's pale specks stay round 56's count, and a white face, on
which fluff hardly shows, looks as it did at 0.2. After that the wood shot's tell is broad
unevenness (yellowing, smudges), not points.

## 5bh. White on a table keyed from behind, and the grit an open face wipes off (photoreal58, photoreal59)

**READY: round 57's grit, w1 and g1 together.** Round 58 brought round 57's grit back as the base
(`1df60aa9c`) and built two arms on it; w1 was judged GO in round 58 and g1 in round 59, on w1
(branch `photoreal59`, w1 `0ec9a1e37` + g1 cherry-picked). Results, scripts, sheets and pools are
in `bench/results/photoreal58-2026-12-01/` and `bench/results/photoreal59-2026-12-03/`.

**w1: a table keyed from behind keeps a quarter of its key** (`studio_render.gd`,
`KEYED_TABLE_KEY_SHARE` 0.5 against `STAGE_KEY_SHARE` 2). On wood, leather and terrazzo round
57's whites read tan. The tan is lightness, not colour: the white's middle band sat at Oklab L
0.45-0.53 where the photographs' is 0.87-0.95 (dL −0.29..−0.41; the cast only 0.004-0.031). White
balance, the table's bounce and the room's colour moved the cast and not the lightness. The
lightness came from the exposure: it is metered on the floor card, which the key lights from
behind, while the faces the camera sees are lit by the room. A smaller key share raises the
exposure the card asks for, and so the room-lit fronts, without blowing the lit band as +1 EV
did. Paper, the seamless and the bench are not keyed tables and drew round 57's bytes. Judged
against round 57 over 8 draws: wood 6660 above its split A/A (+0.382 against ±0.204), the other
table shots held (`judge58_w1.txt`; its lines name the base "round 56", a label left over: the
pictures are round 57's); card 1.02x over 8 same-moment pairs, own time 0.98x.

**g1: grit an open face does not keep is wiped off** (`path_tracer.glsl` `mote_at`). Round 57
turned the grit an open face lets go into pale fluff, nine specks in ten, and on paper 6532's
black tyres that read as a path tracer's fireflies. Now that grit is not drawn at all; the
fluff stays round 56's, one speck in two, and the crevices keep all their grit. New plastic
(no dust asked for) returns before any of it. The browser's tracer is ported from this shader.

**The look** (`sheets/grit_6532_d41.png`, `grit_6660_d41.png` and the d45 pair: photograph |
w1 | w1+g1, whole and close on a black tyre and an open white face). Paper 6532's front tyre
had about ten single bright pixels with w1 and three with g1; leather 6532's a few fewer; the
6660 cab's white door on wood, leather and terrazzo looks the same. Nothing else moved. Counted
over the 8 draws, pale specks a 10,000 dark pixels (`specks59.txt`):

| shot | w1 | w1+g1 | photograph |
| --- | --- | --- | --- |
| paper 6532 | 8.24 (7.44..8.64) | 4.91 (4.36..5.31) | 13.57 |
| bench 6532 | 9.20 | 5.16 | |
| leather 6532 | 2.38 | 1.77 | |
| wood 6660 | 7.80 | 7.06 | 25.88 |
| bench 6660 | 7.52 | 5.26 | |

The fireflies are not all gone: round 56's fluff remains, by design. The photographs measure
higher (real dust and JPEG), but as softer, larger specks. On white, the faint grey points the
fluff made on wood 6660's door went from 0.46 to 0.20 a 1,000 face pixels and on its pillar
from 0.11 to 0 (`dirt59.txt`); every other face is as it was within a speck.

**The judge** (photoreal16's solo judge, two pools a group, 8 draws a side, w1's halves as its
A/A; seeds 5901/5902 on the four table shots the brief named, 5905/5906 on paper and the bench,
whose w1 pictures are round 57's bytes; `judge59_g1.txt`, `judge59_g1pb.txt`):

| shot | w1+g1 − w1, pool 1 / 2 | w1's split A/A | draws under w1 | verdict |
| --- | --- | --- | --- | --- |
| paper 6532 | +0.230 / +0.489 | ±0.289 | 0 of 8 | **above** |
| leather 6532 | +0.047 / −0.003 | ±0.333 | 3 of 8 | held |
| leather 6660 | −0.001 / +0.009 | ±0.035 | 4 of 8 | held |
| wood 6660 | +0.130 / +0.098 | ±0.237 | 1 of 8 | held (95% +0.018..+0.247) |
| terrazzo 6660 | +0.055 / +0.082 | ±0.123 | 2 of 8 | held (95% +0.008..+0.149) |
| bench 6532 | −0.002 / +0.001 | ±0.013 | 6 of 8 | held |
| bench 6660 | −0.005 / −0.008 | ±0.015 | 7 of 8 | held (−0.006, at 0.91) |

- **Judge bar: passes** over the seven shots, no shot below and paper above. On the brief's four
  table shots alone it is none below and none above: wood and terrazzo are over w1 at 7 and 6 of
  8 draws, but w1's split spread there is set by its own worst draws, wood d41 (0.35) and
  terrazzo d47 (0.58), which the judge called a render for "dust specks spread evenly, like a
  procedural texture". g1 lifts those draws to 0.85 and 0.90.
- **Tells named less: yes.** Over the 672 verdicts a side, called a render 51 times (w1 140); the
  grit decides 39 (136) and sparkle or fireflies decide 6 (111). Paper 6532 alone: a render 8 of
  96 (73), sparkle deciding 3 (72) (`tells59_g1.txt`, `tells59_g1pb.txt`).
- **Bytes: hold.** New plastic, window look 256 and product look 32, desk and no stage, seeds 1
  and 2: 8 of 8 the same to the byte as w1 (`bytes_outside.txt`).
- **Time: within noise.** Card median 1.017x over 8 same-moment pairs (own 1.005x), same-moment
  A/A 1.056x; the browser's pass 0.986x over 3 pairs (A/A 1.000x). source_probe's one fail is
  Best's absolute time on wood under load, which w1 fails too at the same moment of the day.

**Next.** Leather 6532 is the shot still called a render most (43 of 96): the judge names
"blotchy, smeared" shading on its yellow faces, a denoiser's mottle, not dirt. Wood's tell is
the broad unevenness a photograph's white has (yellowing, smudges), not points.

## 5bi. Spread samples: the sand on a shaded face (photoreal60)

Results, scripts, sheets and pools are in `bench/results/photoreal60-2026-12-03/` (`FINDINGS.txt`
first).

**The tell.** Over round 59's 672 verdicts a side (51 answered render, 43 of them on leather
6532), clean plastic decides most (48) but is said of the photographs too (half their verdicts).
The tracer's own noise is said of no photograph: speckle or grain decides 30, a denoiser's blotch
28, noise on the yellow faces 22 and on the ground 20 ("The yellow surfaces have a blotchy grain
that looks like leftover path-tracing noise rather than sensor noise", d43). On leather 6532 a
verdict naming it answers render 0.68-0.70 of the time, one not naming it 0.27. Drawn again at
1024 and 4096 samples, the sand and blotches on the dump bed's shaded faces fade: it is sampling
noise, not a surface.

**More samples is not the lever.** Round 59's own snapshot at 1024 samples (the proxy, 8 draws)
was judged worse on leather 6532 (−0.278, under round 59 at 7 of 8 draws; a render 87 of 96). The
clean's tolerance is `denoise / sqrt(samples)`, so four times the samples halves its width: the
leather and the ground come through crisp, "procedural texture" on the ground is named 66 times
(9) and the depth of field, which the judge reads as a photograph's, 8 times (51). Round 54 found
the same from the other side. The lever has to lower the noise at the same count.

**s1: spread samples** (`path_tracer.glsl`, the product look only). Each pixel's samples are an
Owen-scrambled Sobol (0,2)-sequence (Burley 2020's hash scramble, `spread2()`), every choice of a
path in a fixed slot of 24 (`spread_skip`), the even and odd samples separate replicates, past 24
slots the old random stream. Pixel place, lens, the lights' and sky's picks and the bounce's lobe
and way are spread; a binary choice and its pick share one point, its x spread again over the
part taken. Roulette and the table's gloss are not spread. The window look draws as before (its
pictures are round 59's to the byte). At 256 points against random the RMS error falls 25x on a
smooth light, 5.4x on a step, 2.2x on a small light. The browser's tracer is ported from this
shader.

The look (`sheets/shade_6532_s1_d43.png`, `shade_6660_s1_d43.png`): the shaded bed and side on
leather 6532 lose most of their sand, the larger blotches stay, fainter; the 6660 cab's white
door and glass are smoother. Fine grain on the shaded yellow falls 40% (0.0088 → 0.0053 of its
level), the blotch band 6%. The judge (seeds 6003/6004): leather 6532 −0.111 (±0.344), paper
+0.129 (every draw 0.85-0.88 where round 59's ran 0.40-0.87), the 6660 tables held, the bench
**below** (6532 −0.006 against ±0.004, 6660 pool 1 −0.018 against ±0.016). And the judge named
something new on leather 6532: "isolated, perfectly square black pixels ... like render NaN".

**The squares were s1's bug.** Black 9 x 9 squares, 41 on paper's 8 pictures, 6-10 on each other
table's, none in round 59's or the proxy's. A bounce that takes the coat spreads its x as
`(u - diffuse) - base`; for the first `u` at or over `fl(diffuse + base)` that rounds below 0 for a
quarter of shares, its square root in `ggx_normal` is NaN, and the clean spreads the one pixel
over its window. s2 (`37c1652ec`) holds the x in [0, 1), as `rand()`'s always was.

**s2: NO-GO.** Squares 0 on every table, the card 1.055x, the browser 0.989x, the window look the
same to the byte. The judge (seeds 6005/6006): leather 6660 +0.024 and terrazzo +0.038 above
round 59's split A/A, wood, paper and bench 6660 held, bench 6532 **below** (−0.007 against
±0.003), leather 6532 −0.213 (inside ±0.332, but under round 59 at 6 of 8 draws). On leather 6532
it called s2 a render 80 of 96 (round 59 44), naming speckle more (66 to 42), not less: "bright
white specks on the dark parts that look like path-tracing fireflies". Those specks are not the
sampler's. They sit at the same pixels in round 59's picture and s2's (27 of 32 within a pixel),
and at another draw's seed: the shelf dust's pale fluff on black, single sharp points that stand
alone once the sand round them is gone.

**Next.** Taking noise out, by the sampler or by the count, was judged worse on leather 6532 both
times: the photograph's lit yellow varies more at the blotch scale (0.0199 of its level) than
round 59's (0.0060), and what a smoother picture leaves bare reads as a renderer's. Measure the
photographs' dust on black parts (size, contrast, softness) against the fluff and make it read as
dust, not a lone bright point (a draw with the dust off first settles whether the specks are all
the fluff); then try s2 again over it. The clean's tolerance from each pixel's measured noise
(its even and odd halves, as the browser's `page_denoise` does) is the lever after that.
s2 stays on this branch, unmerged.

## 5bj. Shelf dust on black: one fleck, three faces (photoreal61)

Results, scripts, sheets and pools are in `bench/results/photoreal61-2026-12-03/` (`FINDINGS.txt`
first). Round 59 (photoreal59's g1 draws, which pre261 `7c70a885d` draws to the byte) is the
base; every arm was drawn at the same 8 draws, 41-48, at all five places.

**The cause.** Draw 42 again with the dust off (`--without=dust`): pale specks on black a
10,000 dark pixels fall on leather 6532 from 1.58 to 1.06, paper 6532 4.60 to 1.52, the bench's
6532 5.00 to 1.25 and its 6660 5.24 to 1.51 (`cause61.txt`). The fluff makes two thirds to three
quarters of them; the rest are the scene's own glints, at the same pixels either way.

**The photographs' dust on black** (`fluff61_d42.txt`, at the judge's pixels; a speck is a peak
12 levels or more over its face): 6532's 28.7 a 10,000 dark pixels, its rise over the face 19.6
levels at the median and 55 at the 90th, 11 px at half its rise (a disc 3.7 px across), its 8
neighbours 0.47 of the peak, 0.29 lone points (neighbours under 0.35); 6660's 57.6, 19.0 / 49.9
levels, 8 px (3.2), 0.41, 0.42 lone. Round 59's fluff alone: 1.3-7.2 a 10,000, 23-28.5 / 54-74
levels, 4-5.5 px (2.3-2.6), 0.35-0.42, 0.42-0.47 lone. A little brighter at the median, brighter
at the top, half the size, sharper, and a tenth as many.

**Four fleck arms** (`path_tracer.glsl` `mote_at`; the grit and every other face as round 59):

| arm | the fluff | on black (d42: rise p50 / p90, px, lone) |
| --- | --- | --- |
| r59 | 0.52 covering 0.9, a disc 0.15-0.7 LDU (size cubed), sharp from 0.55 of it | 23-28.5 / 54-74, 4-5.5, 0.42-0.47 |
| c1 `6fd2f7bee` | 0.52 at 0.25, a bell squared 0.75-1 LDU | 16-27 / 23-53, 6-10, 0.06-0.20 |
| c2 `75ec30abc` | 0.52 at 0.9, a bell 0.35-0.8 LDU | 26-37 / 49-109, 5-7, 0.22-0.37 |
| c3 `83337f7d2` | grey 0.3 at 0.45, a bell squared 0.75-1 LDU | 16-27 / 23-53, 6.5-9.5, 0.06-0.21 |
| c4 `06c4db2c3` | grey 0.3 at 0.5, round 59's discs and sizes | 16-21 / 24-55, 4-6, 0.30-0.38 (0.4-3.9 a 10,000) |

The look: `sheets/dust_6532_ARM_d42.png` and `dust_6660_ARM_d42.png` for c1, c3 and c4, `_d41`
for c2 (photograph | r59 | the arm, whole and x3 on the black parts). On the bench's 6660 tyre the
photograph shows dozens of fine pale flecks and scuffs, round 59 a few pale points, c4 almost
none.

What a fleck adds over black is its colour times its covering; what it takes from white is the
white less its colour, times the same. So a thinner pale fleck (c1) is dimmer on black and
fainter on white alike; grey lint (c3, c4) is dim on black and still marks white. How far each
moves a face, wood 6660 at d41, pixels a 10,000 moved by 8 levels or more (`faces61.txt`, the
same draw with the dust off as the base): on dark faces lighter r59 15.1, c1 20.1, c2 32.6, c3
20.2, c4 4.2 (by 22.1, 15.7, 22.0, 15.7, 15.6 levels); on mid faces darker 4.9, 2.9, 8.1, 9.3,
3.6; on light faces darker 1.7, 1.1, 2.0, 2.6, 1.3.

**The judge** (photoreal16's solo judge from the pinned tree `judgetree-9330067aa`, two pools an
arm, 3 trials and 4 rounds; round 59's split A/A over its own 8 draws; `judge61_c*.txt`):

| shot | c1 | c2 | c3 | c4 | r59's split A/A |
| --- | --- | --- | --- | --- | --- |
| leather 6532 | +0.210 held (1 of 8 under) | +0.062 held | +0.184 held (1 of 8) | +0.143 held (2 of 8) | ±0.28-0.35 |
| leather 6660 | −0.029 **below** | −0.012 held | −0.164 **below** | −0.058 **below** | ±0.018-0.023 |
| wood 6660 | −0.228 **below** | −0.150 **below** | −0.316 **below** | −0.251 **below** | ±0.015-0.045 |
| paper 6532 | +0.070 held | −0.202 **below** | +0.079 held | +0.073 held | ±0.14-0.18 |
| terrazzo 6660 | −0.151 **below** | −0.101 **below** | −0.162 **below** | −0.332 **below** | ±0.03-0.04 |
| bench 6532 | −0.001 held | +0.004 held | −0.002 **below** (pool 1) | −0.002 **below** (pool 1) | ±0.004-0.005 |
| bench 6660 | −0.015 **below** | −0.006 held | −0.006 held | −0.018 **below** | ±0.011-0.018 |
| called a render, of 672 (r59 in the same pools) | 53 (51) | 101 (50) | 89 (60) | 84 (40) | |
| sampler speckle decides (r59) | 7 (34) | 82 (30) | 63 (31) | 9 (23) | |
| tyre sparkle decides (r59) | 0 (9) | 67 (9) | 0 (8) | 0 (1) | |

- **c1** took the firefly tell away (tyre sparkle 0, speckle 7) and lifted leather 6532 at 7 of 8
  draws, but every 6660 table fell, called spotless, with "no dust, scratches or mould marks".
  Its marks on wood's mid and light faces fell by a third, and
  the windscreen's dark specks (the fluff seen against the bright room through the glass, where
  it hides what is behind it), which the judge counts for a photograph ("dust specks and
  scratches on the transparent windscreen"), faded.
- **c2** kept the strength in a soft bell: on black it was brighter than round 59 (the 90th
  percentile 72-95 levels over the 8 draws) and the judge named fireflies more, not less: paper
  6532 under round 59 at 8 of 8 draws, 47 of 96 a render, "white specks on the tyres look like
  path-tracing fireflies".
- **c3** was as dim as c1 on black and marked 6660's white and mid faces more than round 59 did;
  the judge read those marks as the sampler's: "the white plastic has fine speckled noise like a
  path-tracing sampler leaves" (speckle decides 37 of wood's 43 render answers).
- **c4** changed only the fluff's colour and covering: round 59's flecks, where they were, as
  large, grey. On black it lifted a quarter of the pixels round 59 did, and dimmer; on white it
  marked about as much (1.3 against 1.7). Leather 6532 and paper rose again, the firefly and
  speckle tells went (0 and 9), and the 6660 tables fell furthest, terrazzo −0.332: "the vintage
  truck has no dust, scratches or mould marks", "noise-free tires" (clean plastic decides 44 of
  terrazzo's 45 render answers).

**Bars: NO-GO.** No arm keeps every shot at round 59's A/A. The 6660 tables, which call round 59
a render 0 to 1 times in 96 on wood, leather and terrazzo, fall with every change to the fluff:
fainter, brighter, larger or greyer. What the judge calls fireflies on 6532's black is the dust
it counts for a photograph on 6660's: its black tyres, its windscreen and its white. Squares 0
in every arm's 56 pictures, as round 59's (`squares61.txt`). Time within noise: the card
1.007x, 1.003x, 0.991x, 0.988x over 8 same-moment pairs (same-moment A/A 1.002x, 0.997x, 1.013x,
1.004x), the browser's pass 1.017x, 1.006x, 1.010x, 0.995x over 3 pairs (A/A 0.996x-1.003x). New
plastic, window look and desk: 8 of 8 the same to the byte as round 59 for every arm
(`bytes_c*.txt`). s2 was not drawn: the brief runs it only over a fleck that passes.

**Next.** Keep round 59's fluff: on 6660 it is the dust. Two levers remain. The photographs' own
count: 28.7-57.6 specks a 10,000 dark pixels, each about 19 levels over black, against round
59's 1.3-7.2 at 23-28. Many more flecks, each dimmer, with as much light over black in all as
round 59's, mark every face more often and no one fleck as a point. Or leave the dust and take
the blotch out of leather 6532's yellow, where "fireflies" is said (32 to 51 of round 59's 40
to 60 render answers in an arm's pools are on leather 6532): the clean's tolerance from each
pixel's measured noise (5bi), then s2 over it. The four arms stay on branch `photoreal61`,
unmerged.

## 5bk. Fine dust: the photographs' many dim flecks beside round 59's few (photoreal62)

Results, scripts, sheets and pools are in `bench/results/photoreal62-2026-12-03/` (`FINDINGS.txt`
first). Round 59 (photoreal59's g1 draws; pre261 `faaf5ef92` draws the bench's d42 to the byte) is
the base; every arm drawn at the same 8 draws, 41-48, at all five places.

**The photographs' dust by tone and place** (`step1_faces62.txt`, `meas62.py`, at the judge's
pixels: a fleck is a peak 8 levels or more over its face's 9 px median; a 10,000 face pixels; the
bench is the clean comparison, a table's dark ground falls into black). On 6660's black tyres the
photograph holds 58 flecks a 10,000 on the tread and 63 on the flank, 14-17 levels over the face
at the median, 5-7 px; round 59 holds 13-14 at 18-19 levels, its 90th percentile 48-68 against the
photograph's 28-34. Its other black 89 against 18, red 42 against 11, dark grey 92 against 20, each
dimmer at the median (16-22 levels against 26-34). 6532's photograph is cleaner: tread 26.5, flank
14 (round 59 16 and 16), but its flecks are larger (10-12 px). White: the photographs' grain is
2-10x ours with no more flecks: the camera's noise, a different lever. The photographs' count,
rise and size together put 2-4x round 59's fleck light on black; the brief's "as much light as
round 59's" and "the photographs' count" cannot both hold, and the arms follow the count.

**The 6660 hub is cream; the photograph's is white** (`hub62.txt`). The file's colour is 15,
f4f4f4. The photograph's hub is sRGB (250, 244, 233), Oklab b +0.016, the same warmth as its cab.
Round 59's on the bench is (215, 208, 174), b +0.047 against its cab's +0.011; the same draw with
Played with's age off gives (213, 214, 213), b +0.001. So the cream is Played with's yellowing,
each part its own age and the hubs drawing a high one, and the hub's lower lightness (L 0.86
against 0.97) is the light: it sits in its tyre's shade. The judge names it the other way: over
rounds 59 and 61's 5,760 render verdicts on 6660, yellowed or cream white is a photograph's tell
5,655 times and a render's 49, hub and yellow in one render tell never. Not a lever; left as is.

**Fine dust** (`path_tracer.glsl` `fine_dust_at`; round 59's specks are `speck_at`, unchanged): a
second population in its own 1.5 LDU grid and numbers, a fleck in a cell with chance `FINE_SHARE`
x the plastic's dust amount, 0.8 of that on a side (`FINE_SIDES`; a speck keeps 0.12 there: the
photograph's tyres wear dust over the whole flank), 0.3-0.6 LDU across, a thin film of the fluff's
pale colour at `FINE_COVER` 0.12 at its middle fading to its rim. It draws only where no speck
does, so round 59's specks keep their bytes; New plastic and windows return before any dust.
Three strengths at d42 (`look62_d42.txt`): v1 `FINE_SHARE` 0.5, v2 0.5 at cover 0.2, v3 1.0. v2's
flecks rose 20-26 levels (round 61's bright flecks again), so it was dropped. Over the 8 draws
(`faces62_f3.txt`), f3 = v3 on the bench's 6660 tyres: tread 53 and flank 62 a 10,000 at 17-19
levels (p90 25-31), the photograph's count and rise; 3-4 px, smaller than the photograph's 5-7.
6532's flank 32-44 against its photograph's 14. Red, yellow and white within noise of round 59.
Round 59's own count (`speck59.py`, pale points 22 levels or more over black, `specks62_f3.txt`)
doubles on paper 6532 (4.9 to 9.1 a 10,000 dark pixels) and the bench (5.2 to 10.6-10.8), and
holds on the other four: the fine dust's brightest tenth crosses that line.

The look (`sheets/dust_6660_f3_d42.png`, `dust_6532_f3_d42.png`: photograph | r59 | f3, whole
and x3 on a black tyre and a dark top): on the 6660 tyre round 59 is a deep even black with three
or four lone points; f3 wears a fine dim pepper over the whole flank and the lugs, the nearest yet
to the photograph's grain (which reads more as a mottle with scuffs). The red hood is unchanged;
on wood the tyre is so dark (level 13-15 against the photograph's 36-42) that the dust hardly
shows: there the tone is the light's.

**The judge** (photoreal16's solo judge from `judgetree-9330067aa`, two pools an arm, 3 trials and
4 rounds, new seeds; round 59's split A/A; `judge62_f*.txt`, `words62_f*.txt`):

| shot | f1 `c5f7897c4` (half the count) | f3 `77afb9c11` (the count) | r59's split A/A (f1 / f3 pools) |
| --- | --- | --- | --- |
| leather 6532 | +0.068 held (under r59 at 3 of 8 draws) | +0.088 held (2 of 8) | ±0.239 / ±0.220 |
| leather 6660 | +0.004 held (4 of 8) | +0.016 held (0 of 8) | ±0.022 / ±0.018 |
| wood 6660 | −0.001 held (4 of 8) | +0.000 held (3 of 8) | ±0.018 / ±0.017 |
| paper 6532 | +0.063 held (0 of 8) | +0.078 held (0 of 8) | ±0.096 / ±0.112 |
| terrazzo 6660 | +0.014 held (2 of 8) | +0.009 held (1 of 8) | ±0.024 / ±0.024 |
| bench 6532 | +0.013 **above** (1 of 8) | +0.016 **above** (0 of 8) | ±0.008 / ±0.005 |
| bench 6660 | +0.007 held (1 of 8) | +0.009 held (1 of 8) | ±0.015 / ±0.013 |
| called a render, of 672 (r59 in the same pools) | 15 (31) | 16 (35) | |

Every shot's mean is at or over round 59's in f3, and over f1's on six of seven: the count is
the lever. In f3's pools the speck tell (fireflies, sparkles, specks, glitter) is named 231 times
against round 59's 272, a render tell 16 times against 22, and in a render answer's reason 8
times against 19. "Spotless" and "too clean" together are named 6 times against 12, all on
leather 6532 (in render answers' reasons 4 against 5; "too clean" alone 5 against 3, two of
them in photograph answers). Clean plastic decides 14 renders against round 59's 34, the
sampler's speckle 11 against 25, noise on yellow 10 against 25.

**Bars: GO for f3.** No shot below round 59's A/A, bench 6532 above in both pools. Squares 0 in
all 56 pictures (`squares62.txt`). The card 1.042x over 8 same-moment pairs (1.016-1.087; A/A
1.028x), the browser's pass 0.996x over 3 pairs (A/A 1.015x). New plastic, window look and desk:
8 of 8 the same to the byte as round 59 (`bytes_f3.txt`).

**s2 over f3** (`5660a4ef8` on branch `photoreal62s2`: round 60's spread sampler, `c87a4539d`
and its fix `37c1652ec`, cherry-picked over f3; `judge62_s2.txt`, `words62_s2.txt`). It passes
the bar too: above on leather 6660 (+0.032) and the bench's 6532 (+0.017), and wood +0.016,
terrazzo +0.018, paper +0.078, the bench's 6660 +0.006. But leather 6532 falls in both pools
(−0.067 and −0.069, under round 59 at 5 of 8 draws), and it is called a render 39 times in 672
against round 59's 29 in the same pools, the denoiser's blotch deciding 34 of them. "Spotless"
and "too clean" are named 20 times against 20; 19 of its render answers on leather 6532 name them
against round 59's 16. The card 1.095x over 8 pairs (A/A 1.013x), the browser's pass 0.984x;
squares 0; New plastic, window and desk 4 of 8 the same (the sampler draws every picture anew).
f3 is the better arm: s2 lifts the 6660 tables a little more but loses leather 6532.

**Next.** The fleck's size: f3's are 3-4 px where the photograph's are 5-12, so the count matches
with smaller, lone grains. And the tone of a black tyre on the tables (13-15 levels on wood against
the photograph's 36-42) is the light's, the "shade grey and matte" the photograph's tyre reads as.

## 5bl. Black on the tables: the room behind the photographer (photoreal63)

Results, scripts, sheets and pools are in `bench/results/photoreal63-2026-12-03/` (`FINDINGS.txt`
first). Round 62 (photoreal62's f3, `4f35dd6a7`) is the base; the arm drawn at the same 8 draws,
41-48, at all five places. The arm is `8a5e5f015` on branch `photoreal63`; this record holds
nothing of it.

**Black's tone and whose it is** (`step1_tone63.txt`, `meas63.py`, at the judge's pixels; a level
is the 9 px median's median in sRGB levels). 6660's photograph has its tyre's tread at 42.6 (2.47%
of a lit white face's light), its flank 36.5, its other black 24.2. Round 62 on wood and terrazzo
has the tread at 15-16 (0.56-0.62%), the flank 13-14 and the other black 23-25; under the bench's
tent the same tread is 33 (1.59%). So the plates and chassis are the photograph's already, and the
tyre on the keyed tables is 4.4x short in light. Of that, the camera's S (`camera_tone`,
`PRODUCT_TONE` 0.5) takes 2.0x (the tread is 1.13% before it), but it takes the same from the
plates, and 6532's photograph has its tyres deep (15-19 against round 62's 35-54), so a toe would
lift what is right. The bench and the table share the rubber and the camera; what parts them is
light, 2.8x of the 4.4x. With one light out at a time (`shares63.py`, `--raw` draws at d42), the
wood tread's light is 86% the room's, 63% by way of the table's bounce, 55% the rubber's own
sheen (terrazzo 94/42/46): the camera's side of the room is dark. Light grey's warmth (Oklab b,
lit half): the photographs +0.033/+0.037, round 62 on wood +0.027, on leather −0.006/−0.022 and on
terrazzo −0.020, already cool in the light before the S: the light's too.

**The photographs disagree with each other.** In like light, a product shot on white, 6660's tread
is 2.47% of its lit white and 6532's 0.54%: 4.6x. It is not a veil of lens glare: 6660's deepest
tenth of black is 8.8 levels, 0.27% of white, so a glare even over the frame is under a ninth of
its tread. One rubber cannot match both; on the bench round 62's 6660 tread is 1.5x short of its
photograph and its 6532 tread 4.9x over. And the judge never names round 62's black too dark: 0
times in 2,016 verdicts.

**The room behind the photographer** (`path_tracer.glsl` `room_behind`, `StudioRender`
`KEYED_TABLE_ROOM_BEHIND` 2, the source rows' z; only on a table keyed from behind, drawn as a
camera draws): a table photographed in a room has the room's walls and the photographer behind
the camera, lit by its windows. Added to the place's light in the sky's units (the place's mean is
1), falling off as the cosine from the camera's way, dark at its middle as the tent's port. The
key, the place and the exposure's metering are as they were. Its look before any code, the large
source turned behind the camera (`filllook63.sh`, d42): wood's tread 15.6 to 25.6 at 2, 34.4 at 8,
where the key's modelling went flat. Over the 8 draws (`tone63_g1.txt`) the tread is 26.2 on wood
and 26.1 on terrazzo, the flank 25-26, the other black 26-28 (the photograph's 24); leather 6532's
grey warms from −0.006 to +0.031 (the photograph's +0.033). Bench and paper are untouched.

The look (`sheets/black_tables_g1_d42.png`, `sheets/black_6532_g1_d42.png`: photograph | r62 |
g1, whole and close): on wood and terrazzo the tyre is a dark charcoal with its lugs parted, as
the photograph's, where round 62's was one black mass. But it wears a pepper of pale points over
its whole face: round 62's fine dust, too dark to see on a table under a grazing key, is lit from
the front, where the rubber's own light is low and a pale fleck's high. The truck's faces toward
the camera are lit evenly; on leather 6532 the ground turns from blue-grey to warm grey-brown and
the cast shadow nearly goes.

**The judge** (photoreal16's solo judge from `judgetree-9330067aa`, two pools, new seeds 6331 and
6332, 3 trials and 4 rounds; `judge63_g1.txt`, `words63_g1.txt`, `tells63_g1_*.txt`):

| shot | g1 − r62 (pool 1 / pool 2) | r62's split A/A | called a photograph, g1 / r62 of 96 |
| --- | --- | --- | --- |
| leather 6532 | −0.350 / −0.348 **below** | ±0.129 | 25 / 85 |
| leather 6660 | −0.292 / −0.347 **below** | ±0.018 | 52 / 96 |
| wood 6660 | −0.098 / −0.545 **below** | ±0.017 | 52 / 96 |
| terrazzo 6660 | −0.668 / −0.580 **below** | ±0.024 | 7 / 96 |
| paper 6532 | −0.000 / −0.004 held | ±0.013 | 96 / 96 |
| bench 6532 | −0.002 / −0.004 held | ±0.011 | 96 / 96 |
| bench 6660 | +0.000 / +0.001 held | ±0.005 | 96 / 96 |

g1 is under round 62 at 31 of the 32 table draws. Speckle and fireflies near black are named 531
times against round 62's 206 (its A/A 211), as a render tell 246 times against 7; the tyre's
sparkle and the sampler's speckle decide 220 and 224 of g1's 248 render answers (round 62's 0 and
6 of 11). Even light is a render tell 53 times against 5. Grey near black is named 99 times against
59 (A/A 55), as a render tell 49 against 1; "too dark" 0 against 0; washed out or flat 4 against 3.
The card 1.112x round 62 over 8 same-moment pairs (1.104-1.149; A/A 1.005x), the browser's pass
0.999x over 3 (A/A 0.984x).

**Bars: NO-GO.** Four of seven shots below round 62's A/A, none above; grey named more; the card
over 1.10x. Squares, bytes, probes and the suite were not run.

**Next.** Not the tyre's tone: the judge does not ask for it on the tables, the two photographs
disagree 4.6x on it, and light that lifts it lifts the fine dust into the sampler's speckle (fleck
size was gated on this step and not reached; when it is, round 62's sides overshoot 6532's tyre,
32-44 flecks a 10,000 against its photograph's 14, so the same general property should bring a
side's count down by the face's slope, never by a set's name). The weakest shot is still leather 6532 (round 62
0.69-0.78 against its photograph's 0.90): its render answers name clean plastic (9 of 11) and the
denoiser's blotch on the leather (answered render 0.28 when named, 0.04 when not).

## 5bm. The clean's tolerance from the measured noise (photoreal64)

Results, scripts, sheets and pools are in `bench/results/photoreal64-2026-12-03/` (`FINDINGS.txt`
first). Round 62 (`4f35dd6a7`) is the base. Two arms on branch `photoreal64` were drawn at the same 8
draws, 41-48, at all five places and the bench: n `8ed3fc918`, then w `5c3f05106`. This record holds
nothing of them.

**What reads as a render on leather 6532** (`step1_words64_r62.txt`; round 62's 2,016 verdicts held
41 render answers, all on leather 6532). Every render answer names clean plastic, and most also name
a tracer's noise beside it: speckle, blotch or smear on the yellow or in the darks. The judge never
says those words of its photographs. "Clean" alone is said of the photographs half the time (0.52),
so it decides only together with the noise.

**Whose variation it is** (`step1_meas64.txt`, octave bands of luma at the judge's pixels in sRGB
levels RMS: B1 1-2 px, B2 2-4, B4 4-8, B8 8-16). Noise is draw 42 minus draw 43 over √2. Surface is
4,096 samples with no clean.

On the yellow of leather 6532:

| | B1 | B2 | B4 | B8 |
| --- | --- | --- | --- | --- |
| photograph | 0.41 | 0.36 | 0.56 | 0.71 |
| round 62's picture | 0.54 | 0.25 | 0.31 | 0.23 |
| round 62's noise (the tracer's) | 0.45 | 0.23 | 0.25 | 0.14 |
| round 62's surface (the material's) | 0.57 | 0.21 | 0.26 | 0.19 |

- Round 62's 1-8 px variation is the tracer's noise, which the clean leaves behind.
- Its own 4-16 px variation is a third to a half of the photograph's.
- The noise is luminance: Oklab a/b is a tenth of L.
- The surface holds the plastic's own marks: 6660's black has 58 a 10,000 px, its photograph 114. The
  clean erases most of them (15 are left), because round 62's tolerance (a third of the level at Best)
  is wider than the real noise on most faces.
- More peel and scuff moved the marks and bands by less than a draw's own spread.

**Arm n, the measured noise alone.** The tracer sums each sample's radiance² and luminance² into a
`squares` image (binding 12). The resolve reads each pixel's variance of its mean, and merges a
neighbour only within denoise × 0.8 × √(var here + var there), 4σ at Best. On 6660's black it keeps 40
marks where round 62 kept 16, and 1 px noise on lit faces falls (6660 table 0.86 → 0.58, bench 6532
black 1.12 → 0.61). But on dim faces, where the measured noise is under a third of the level, it is
narrower than round 62's, and their noise rises (6532 table 0.34 → 0.40, grey 0.38 → 0.46).

**Arm w, wider only.** The tolerance is round 62's, widened to the measured one where that is more.
The 1 px noise is never higher than round 62's and is lower where it was highest (6660 table 0.86 →
0.53, bench 6532 black 1.12 → 0.60). The marks are round 62's. Red's blotch rises on 6532 (5.1 → 10.2)
and on the bench (31 → 37). Whole and at x3-x4 (`sheets/*_w_d42.png`), it looks the same as round 62;
the tipper's floor is a touch smoother. The browser's page shader stays round 62's in function,
because `tracer_port.py` swaps the squares out.

**The judge** (photoreal16's solo judge from `judgetree-9330067aa`, two pools for each arm, seeds 6441/6442
and 6451/6452; arm − round 62, beside round 62's split A/A in the same pools):

| shot | n | A/A | w | A/A |
| --- | --- | --- | --- | --- |
| leather 6532 | −0.230 / −0.165 **below** | ±0.172 | −0.037 / −0.105 held | ±0.135 |
| leather 6660 | +0.012 / +0.017 held | ±0.019 | +0.007 / +0.015 held | ±0.020 |
| wood 6660 | −0.028 / −0.022 **below** | ±0.023 | +0.010 / +0.000 held | ±0.024 |
| terrazzo 6660 | +0.028 / +0.013 held | ±0.024 | +0.017 / +0.017 held | ±0.022 |
| paper 6532 | +0.005 / +0.001 held | ±0.013 | −0.000 / −0.004 held | ±0.016 |
| bench 6532 | +0.006 / −0.004 held | ±0.011 | +0.003 / −0.009 held | ±0.012 |
| bench 6660 | +0.002 / +0.001 held | ±0.006 | +0.010 / +0.003 **above** | ±0.006 |

How often each word is named, arm against round 62 (`wordbars64_*.txt`, 672 verdicts each):

| word | n | w |
| --- | --- | --- |
| clean | 495 / 506 | 465 / 507 |
| blotch | 30 / 9 | 9 / 10 |
| smeared | 7 / 2 | 1 / 6 |
| speckle | 69 / 33 | 32 / 35 |
| noise | 154 / 155 | 132 / 142 |
| fireflies | 10 / 3 | 12 / 4 |

- In arm n, the dim leather's leftover noise was read as a procedural ground: on leather 6532,
  "procedural" was named 0.27 a verdict against 0.03.
- Arm w's fall in "clean" is on 6660, not on 6532 (281 against 282). All 12 of its "fireflies" are on
  6532. It answered render 31 times against 18, still for clean plastic beside speckle and blotch.

**Time and the rest.**

- Card: n 1.021x over 8 same-moment pairs (A/A 0.990x); w 1.016x (0.988-1.067).
- Browser: w 0.999x over 3 pairs (A/A 1.004x).
- Squares: 0 on every place for both arms.
- Window look: the same to the byte.
- Product look with new plastic: differs, as any general change to Best's clean must.
- Suite: 2559 passed, 0 failed, for each arm.
- check.sh --lists and the probes were stopped at the NO-GO.

**Bars: NO-GO.**

- n: two shots below round 62's A/A, and both word bars fail.
- w: leather 6532 not above its A/A, fireflies named more, and new plastic's bytes changed.

**Next.** The clean's tolerance is not what parts leather 6532 from its photograph. Narrower lost it,
and wider left it where it was. Step 1 says why: on the yellow, the photograph's 4-16 px variation is
about twice round 62's, and the material's own light at 4,096 samples holds no more, so no tolerance
and no sample count reaches it.

1. Measure first whose that band is, on every colour: the moulded face's own low-frequency relief
   (sink and flow bending its reflection), or the reflected room's gradient (6532's photograph is a
   product shot on white).
2. Then build it as a property of every moulded face, never of a shot.
3. Arm w's widening costs nothing and held every shot, so it can ride with that lever.

## 5bn. A moulded face's own body variation (photoreal65)

Results, scripts, sheets and pools are in `bench/results/photoreal65-2026-12-03/` (`FINDINGS.txt`
first). Round 62 is the base. Three arms on branch `photoreal65` were drawn at the same 8 draws, 41-48,
at all five places and the bench:

- r65 `ded4ecbc2`: the body stray at 0.0375.
- r65w `441ad096f`: r65 with arm w (round 64's `5c3f05106`).
- r65b `b74ed4a4c`: the stray at 0.12.

This record holds nothing of them.

**Whose the 4-16 px band is** (`step1_meas65_byface.txt`, `step1_relief_trials.txt`). Round 64's
yellow class mixed studs, hubs and the printed head into one number. Measured instead on each named
face, the photograph beside round 62's surface (4,096 samples, no clean), B4 / B8 in sRGB levels:

| face | photograph | round 62 |
| --- | --- | --- |
| 6532 yellow outer wall (side) | 0.47 / 0.43 | 0.14 / 0.10 |
| 6532 yellow far inner wall (side) | 0.22 / 0.31 | 0.22 / 0.34 |
| 6532 yellow front face (end) | 0.67 / 0.76 | 0.90 / 0.68 |
| 6532 yellow bed end (end) | 0.64 / 0.57 | 0.35 / 0.63 |
| 6532 yellow front tops (up, studded) | 1.30 / - | 0.68 / 0.80 |
| 6532 black tyres (side) | 0.81 / 1.11 | 1.53 / 1.64 |
| 6660 white side | 0.57 / 0.57 | 0.80 / 0.59 |
| 6660 white tops (up) | 0.73 / 0.83 | 0.69 / 0.81 |
| 6660 red bonnet (up) | 0.80 / 0.98 | 1.11 / 1.26 |
| 6660 red boom (side) | 0.79 / 0.78 | 1.02 / 1.11 |

- Round 62 already holds the band, or more, on every face but 6532's outer wall, and the 4-8 px of
  its bed end and studded front tops. On 6660 it has as much as the photograph, or more.
- It is not the room's gradient. A quadratic fitted to each patch takes 1 to 10 percent of the band on
  every face of both photographs that is not clipped white.
- It is not relief either. On the wall the band lies along the face's own colour (0.43), not white
  (0.15). Peel at 4 (a lean of 0.12) moved the wall by 0.13 but doubled a red bonnet's. Sink moved
  nothing.
- So the wall's surplus is in the light the body scatters, in soft patches about 10 px across.
- Not the JPEG either (`step1_jpeg_blocks*.txt`, `step1_photo_path.txt`). The judge writes every
  picture at 92, so round 62 carries the same 8 x 8 block edges. Put through the photograph's own path
  (1080 px at its tables, LANCZOS, 92), the wall stays at 0.15 / 0.11.

**The property.** Each moulded part's diffuse colour strays by a two-octave noise (cells of 3 and 1.35
LDU) in its own space. It is seeded by the part, so it holds still as the camera moves. It sits in
`surface_of`, so every version has it, and `tracer_port.py` carries it to the browser.

Through the product camera's per-channel shoulder, 0.0375 adds only 0.09 / 0.10 to the wall. 0.12
adds 0.31 / 0.33, but on 6660's white it goes past the photograph (0.82 / 0.70 against 0.57 / 0.57).

**The judge** (two pools for each arm, against round 62's split A/A in the same pools):

| shot | r65 | r65w | r65b | A/A |
| --- | --- | --- | --- | --- |
| leather 6532 | +0.039 held | −0.033 held | −0.156 **below** | ±0.115 |
| leather 6660 | −0.003 held | −0.001 held | −0.184 **below** | ±0.020 |
| wood 6660 | +0.000 held | +0.008 held | −0.086 **below** | ±0.022 |
| paper 6532 | +0.006 held | +0.003 held | +0.025 above | ±0.014 |
| terrazzo 6660 | +0.004 held | +0.009 held | −0.011 held | ±0.022 |
| bench 6532 | +0.013 **above** | +0.003 held | +0.033 above | ±0.013 |
| bench 6660 | +0.002 held | +0.004 held | −0.001 held | ±0.005 |

r65 on bench 6532 is under round 62 at 0 of 8 draws. On leather 6532 it is at +0.021 / +0.057, under
round 62 at 2 of 8.

Words, the arm against round 62 at the same draws (672 verdicts each):

| word | r65 | r65w | r65b |
| --- | --- | --- | --- |
| clean | 497 / 514 | 456 / 532 | 477 / 525 |
| perfect | 22 / 27 | 34 / 30 | 24 / 27 |
| CG | 5 / 6 | 3 / 4 | 5 / 1 |
| speckle | 23 / 28 | 35 / 28 | 22 / 34 |
| noise | 145 / 152 | 160 / 132 | 333 / 146 |
| fireflies | 0 / 2 | 8 / 3 | 1 / 0 |
| bumpy | 1 / 1 | 0 / 3 | 0 / 4 |
| blotch | 12 / 7 | 15 / 12 | 248 / 13 |
| mottle | 18 / 8 | 14 / 10 | 216 / 7 |

At 0.12 the judge reads the body's patches as the tracer's noise on the tables. At 0.0375 it names
them as mottle 18 times, and it says "clean", "perfect" and "CG" less.

**Time and the rest.**

- Card, 8 same-moment pairs: r65 1.010x (its one A/A pair 1.018x); r65w 1.016x (0.970x).
- Browser, 3 pairs: r65 1.000x (A/A 1.019x); r65w 1.006x (A/A 1.008x).
- Window look: the same to the byte, every arm.
- Product look with new plastic: differs, as a property of every moulded face must.
- Black squares: 0 in all 56 pictures of each arm and of round 62 (`squares65.txt`).

**Bars: NO-GO.**

- r65 passes every bar but one: leather 6532 is not above round 62's A/A (+0.039 against ±0.115).
- r65w names speckle, noise and fireflies more, and has no shot above.
- r65b has three shots below.

**Next.** The 4-16 px band is not what parts leather 6532 from its photograph: round 62 holds it on
every face but one wall and two faces' 4-8 px. The yellow's hue is off (`next_lever_hue.txt`, Oklab):

- On every yellow face of bench 6532, round 62 draws hue 100-103°. The colour it is given, LDraw's
  Yellow `F2CD37`, is 94.3°, and 6532's photograph is 90-94°. (6660's photograph has its yellow roof
  at 99.1°.)
- The product camera's shoulder (`camera_curve`, knee 0.6, top 2.5) works on each channel alone. A
  bright yellow's red passes the knee and is pressed down, while its green, below it, is not, so the
  colour turns green as it brightens. Offline, `F2CD37` at full light comes out (220, 204, 55), hue
  103.0°, which is exactly round 62's wall. At 0.6 of the light it keeps 94.2°. Plain clipping turns it
  too, at 1.4 of the light (103.5°).
- Red keeps its hue through the shoulder (30.2° at every light), because only its red is bright. So
  6660's lit bonnet, drawn at 22.2° against the photograph's 30.1°, is turned by something else, most
  likely what it reflects. Its boom keeps its hue (28.7° against 28.4°).

1. Shoulder the light's level and keep its hue (a luminance shoulder, or one that keeps each colour's
   ratios), then measure every colour's hue against its LDraw value, never against one photograph.
2. r65's stray at 0.0375 held every shot and lifted bench 6532, at no cost, so it can ride with that
   lever.

## 5bo. A camera shoulder that keeps each colour's hue (photoreal66)

Results, scripts, sheets and pools are in `bench/results/photoreal66-2026-12-03/` (`FINDINGS.txt`
first). Round 62 is the base. Two arms were drawn at the same 8 draws, 41-48, at all five places and
the bench:

- r66 `51b0d91cf` (branch `photoreal66`): `camera_curve` keeps the hue. Taken.
- r66s `a52bfde90` (branch `photoreal66s`): r66 with round 65's body stray at 0.0375 (`ded4ecbc2`).

**Which shoulder** (`meas66.txt`). Round 62's light before the camera (4,096 samples, `--raw`) was
finished offline through each candidate, on the same pixels. Oklab hue of 6532's yellow faces on the
bench; the colour the app is given, LDraw 14 `FAC80A`, is 90.2°:

| face | photograph | r62, each channel alone | luminance | hue (taken) | Oklab fix |
| --- | --- | --- | --- | --- | --- |
| bed wall | 94.0 | 103.0 | 98.5 | 90.0 | 94.3 |
| bed end | 92.6 | 102.6 | 97.3 | 89.4 | 93.5 |
| front face | 91.7 | 101.8 | 97.2 | 89.3 | 92.6 |
| front tops | 95.0 | 102.0 | 97.3 | 87.2 | 91.5 |
| hubs | 92.6 | 103.0 | 98.4 | 90.5 | 94.2 |
| bed inside | 91.0 | 100.1 | 94.4 | 79.3 | 85.7 |

- **Luminance** (the shoulder on the level, the channels scaled by it) is nearest the photograph's L
  and C, but a lit white takes a tint (C up to 0.048) and a channel can pass 1 and clip.
- **Oklab fix** (each channel alone, then the hue put back) drops the chroma to 0.12-0.16: washed out.
- **Hue** is the DNG SDK's `RefBaselineRGBTone`, the curve Adobe's raw converters draw with. The
  brightest and dimmest channels go through the shoulder, and the middle one keeps its place between
  them. A grey is drawn exactly as before, white still reaches white, and it has an exact inverse,
  which the white card's metering needs.
- Red keeps its hue under every curve (the bonnet's 22.3° against the photograph's 29.8° comes from
  something else).
- The bed's inside is lit mostly by the yellow bed itself, so the light reaching it is already orange
  (hue 76.0°); the hue-keeping curve shows that, at 79.3°. The photograph's is 91.0°.

**The rule, in every copy of the curve.**

- `path_tracer_resolve.glsl`'s `camera_curve` (the desktop's resolve). `tools/web/tracer_port.py`
  builds the browser's resolve from it, so the browser has the same curve with no edit of its own.
- `StudioRender._camera_level` is the shoulder of one level, used by `_toned` on a grey.
  `StudioRender._untoned_colour` undoes `camera_curve` for `caught`, which meters the backdrop's
  colour. Both run on the desktop and in the browser.
- `tools/photoreal/cycles/finish.py` (`camera_curve`, `uncurve_colour`), so Cycles' grade draws the
  same.

**The judge** (two pools for each arm, against round 62's split A/A in the same pools):

| shot | r66 | r66s |
| --- | --- | --- |
| leather 6532 | +0.124 **above** (95% +0.071..+0.185, over r62 at 8 of 8 draws) | +0.091 held |
| leather 6660 | +0.020 held | +0.035 above |
| wood 6660 | +0.011 held | +0.011 held |
| paper 6532 | +0.019 above | +0.029 above |
| terrazzo 6660 | +0.024 held | +0.020 held |
| bench 6532 | +0.009 held | +0.022 above |
| bench 6660 | +0.003 held | +0.001 held |

No shot of either arm falls below. r66 is the only one with leather 6532 above, so r66 is taken.

**The render tells the judge names** (its `render_tells` for each arm's pictures against round 62's
at the same draws, 672 verdicts each):

| word | r62 | r66 |
| --- | --- | --- |
| yellow named at all | 137 | 58 |
| colour off, wrong yellow | 0 | 0 |
| CG | 1 | 0 |
| flat | 5 | 1 |
| washed out | 0 | 0 |
| noise | 128 | 65 |

**Time.** Best on the card: 0.994x round 62 over 8 same-moment pairs (A/A 1.013). In the browser,
0.997x (A/A 1.001).

**Bytes** (`bytes_r66.txt`, round 57's `bytes57.gd` on the car). The window look at Best is the same
to the byte as round 62's, at both seeds, with and without the desk. Only the product camera's four
pictures differ.

**Look** (`sheets/look66_bench_d42.png`, `sheets/look66_leather_d42.png`). The tipper's yellow is the
photograph's golden yellow, not lemon. Two places go the other way:

- The bed's inside is more orange than the photograph's (see above).
- 6660's trans-yellow lights are amber, where the photograph has them lemon (about 99°). Their colour
  comes from what the glass absorbs, so the next lever is trans yellow's absorption, not the camera.

## 5bp. A colour's own bounce, and clear plastic's depth, as two bands (photoreal67)

Results, scripts, sheets and pools are in `bench/results/photoreal67-2026-12-04/` (`FINDINGS.txt`
first). Round 66 is the base. Three arms were drawn at the same 8 draws, 41-48, at all five places and
the bench:

- r67 `8f9e89fbf` (branch `photoreal67`): both rules below. Taken.
- r67b `6130365c9` (branch `photoreal67b`): the bed rule alone (bounces and the camera; glass as before).
- r67g `1d798c197` (branch `photoreal67g`): the glass rule alone.

**What was measured first** (`FINDINGS.txt` step 1):

- The tracer multiplies RGB per channel at every bounce. A real yellow's reflectance (upsampled four
  ways with colour-science: Jakob's sigmoid, Otsu's basis, pigment steps) keeps more of its own light
  each time it meets it again. LDraw 14 after two bounces: 69.5° in RGB, 74.3-81.4° in the spectra;
  after three, 53.5° against 63.7-76.3°. Red and blue barely move.
- The tipper bed's inside is a cavity of its own yellow: 75% of its light comes straight from the
  tent, 18% off yellow once, 5% twice, 2% more. That light is at 82.7° in RGB.
- Round 66's linear saturation (1.3) pushes a yellow's blue, already at 0, below 0, and the clip there
  turns the colour orange. Bed inside: photograph 91.0°, round 66 79.3°, the same saturation kept in
  the gamut 84.9°.
- LDraw 46 Trans Yellow, through 16, 24 and 40 LDU: 77.5°, 62.4°, 43.6° in RGB's exp(-a d); the
  photograph's lights (8-20 LDU of solid plastic) are at 96.2°, near the colour's own 93.5°.
- One rule fits every colour: a colour as two bands, each channel a share of the way from its dimmest
  channel to its brightest, light kept k times = p hi^k + (1-p) lo^k. A grey, and every colour's
  brightest and dimmest channels, are RGB's product exactly. Over 64 cases (25 solid colours at 2 and
  3 bounces, 7 clear at three depths) against the spectra, RGB's hue error is 6.45° mean, two bands
  10.03°, half way between them (geometric) 3.52°.

**The rules** (none names a colour, a shot or a set):

- A pigment's own bounce: light that bounced diffusely off a moulded part and next meets the same
  colour takes it half way to two bands (`PIGMENT_BANDS` 0.5, the spectra's fit): `met_again` scales
  the albedo by the ratio, which is 1 on a first meeting, on a grey, and on a mirrored bounce.
- The camera in the gamut: `camera_saturated` cuts a pixel's saturation to what keeps its dimmest
  channel at 0. A colour inside the gamut is saturated as before, so is every backdrop.
- Clear plastic's depth: `glass_kept` is two bands all the way (`GLASS_BANDS` 1; the photograph asks
  for more than the spectra). Through one part, each stretch keeps `kept(gone + t) / kept(gone)`, the
  path's distance in that part carried along (two bands are no exponential).

**Every copy.** `src/render/path_tracer.glsl` (the main loop's glass and bounces, and the shadow
rays' glass in `through_masked`); `src/render/path_tracer_resolve.glsl`'s `camera_saturated`, at both
places the saturation was. `tools/web/tracer_port.py` builds the browser's Best from those two files at
the export, so the browser has both with no edit of its own (`--glsl` at `8f9e89fbf`: the photo, plain
and marks tracers carry the rules, the resolve `camera_saturated`). `tools/photoreal/cycles/finish.py`
takes the same camera. `StudioRender`'s `caught` (the saturation undone to meter the backdrop) needs no
change: a real colour saturated by 1.3 keeps its dimmest channel at 0 or over, and the cut never acts.

**The judge** (two pools for each arm, against round 66's split A/A in the same pools; mean of
arm minus r66 over the pools):

| shot | r67 (both) | r67b (bed) | r67g (glass) |
| --- | --- | --- | --- |
| leather 6532 | +0.015 held | +0.029 held | +0.009 held |
| leather 6660 | -0.004 held | +0.011 held | -0.008 held |
| wood 6660 | -0.006 held | +0.003 held | -0.017 **below** |
| paper 6532 | +0.001 held | +0.004 held | -0.005 held |
| terrazzo 6660 | -0.004 held | +0.002 held | -0.008 **below** |
| bench 6532 | +0.004 held | +0.007 held | +0.005 held |
| bench 6660 | +0.001 held | -0.001 held | +0.003 held |

No shot of r67 or r67b falls below, and none rises above. The glass rule alone falls below on two of
6660's shots, where both rules together hold. The judge calls every picture of every arm a photograph
(0 of 672 answered render).

**The render tells the judge names** (`wordbars67_r67.txt`, 672 verdicts each):

| word | r66 | r66's A/A | r67 |
| --- | --- | --- | --- |
| colour off, wrong yellow, orange or amber | 0 | 0 | 0 |
| CG | 0 | 0 | 0 |
| flat | 1 | 3 | 0 |
| washed out | 0 | 0 | 0 |
| noise | 55 | 70 | 66 |

"Noise" is 11 more than round 66 at the same draws, and 4 fewer than round 66 on its own other draws:
inside the judge's spread.

**Hue on every colour's lit faces**, against LDraw and the photographs (round 66's bar: the bed's
inside and trans yellow within 5° of the photograph's, no colour round 66 brought within 3° moving
out), was still in heavy's queue at the round's bound, behind the release train's solo timing checks.
It lands in `hue67_r67b_r67g.txt` (r67 is measured first in it). Until then the hue bars are open.

**Black squares**: 0 in r67's 56 pictures (`squares67_r67.txt`).

**Time.** Best on the card: 1.026x round 66 over 8 same-moment pairs (1.012..1.069; A/A 0.972). In the
browser, 1.004x (A/A 0.994).

**Look** (`sheets/look67_bench_d42.png`, `sheets/look67_leather_d42.png`): the bed's inside loses round
66's orange and reads the photograph's golden yellow. 6660's trans-yellow lights go from amber to a
yellow nearer the photograph's lemon.

## 5bq. A fill card painted into a keyed table's room (photoreal68, NO-GO)

**Not merged (NO-GO: the judge fell on every table).** The build is on branch `photoreal68` only
(`b7a11b288` fill 0.3, `0a315c58d` fill 0.12, on round 67's `cbeb6391a`). Results and scripts are in
`bench/results/photoreal68-2026-12-04/` (`FINDINGS.txt` first).

**Where the faces turned away are dark** (`face68.py`, `face68_before_r67.txt`: each lit face's Oklab L
against the photograph's, 8 draws). Mean L minus the photograph's on faces turned away from the light:
bench (the white tent, like the photographs) -0.006 and -0.028, paper -0.019, leather -0.116 and -0.074,
wood -0.132, terrazzo -0.120. Tops are within 0.04 everywhere. So the deficit lives on the tables keyed
from behind (5at, 5bh): the room on the camera's side is dark, so a face turned to the camera gets a
quarter of a top's light or less. The exposure (tops right) and the camera (the bench's own) are not it.
On the bench what is left is by colour: white and yellow 0.03-0.07 under on every face, red and blue over.

**The build.** `StudioRender._filled_room`: a band of the table's room picture, 110 degrees round the
camera's way and 1-20 degrees over the table (below the lens), painted so a face turned to it gets
`TABLE_FILL` of the key's light. No rays added; the browser builds its room from the same picture. Bench
and paper drew byte for byte round 67's.

**Faces** (draws 41 and 45, `face68_fill_d41d45.txt`): faces turned away, mean L minus the photograph's,
leather 6532 -0.241 at round 67, -0.104 at 0.3, -0.064 at 0.5; leather 6660 -0.236, -0.098, -0.064; wood
-0.225, -0.092, -0.061. The red helmet passed its photograph at 0.3 (0.561 against 0.541).

**The judge** (two pools, mean minus round 67, round 67's split A/A at most 0.032 wide):

| shot | fill 0.3 | fill 0.12 |
| --- | --- | --- |
| leather 6532 | -0.645 below | -0.111 below |
| leather 6660 | -0.551 below | -0.016 held |
| wood 6660 | -0.554 below | -0.344 below |
| terrazzo 6660 | -0.671 below | -0.313 below |
| paper, bench | same bytes, held | same bytes |

The judge named sampling grain 366 times at 0.3 (36 at round 67), sparkle on the black tyres in 27% of
its render tells (none at round 67), and grain on the yellow faces. Close crops show both. The room is
picked in proportion to its light (`PathTracer.light_with`'s table); the key is a lamp the tracer aims at.
Light that comes mostly from the room is much noisier per sample, and the clean keeps the grain as
texture. At 0.12 the grain fell, but blotches and "even, soft light" took its place.

**Next.** A fill the tracer samples as it samples the key (a second near lamp, or the tent's front box
as `tent_box` gives the bench), timed against the 1.10x bar; never a brighter room. On the bench, a
colour round for the light colours.

## 5br. Light colours as light as the photographs', red and blue no lighter (photoreal69, NO-GO)

**NO-GO: nothing lands but this record.** Branch `photoreal69`: `c4a00fc5e` (the camera's shoulder)
and `db37aeca3` (red's and blue's fitted albedo dropped), on round 68's record `fd8356864` (round 67's
code; neither pre261 nor origin/pre261 held it or round 67's `cbeb6391a` when this round began). The
gentler shoulder brings the light colours to their photographs, but deepens every shadow on a keyed
backdrop by as much, and dropping red's fit puts red further under at every place. Results and scripts
are in `bench/results/photoreal69-2026-12-04/` (`FINDINGS.txt` first).

**What was wrong, by cause.** Each named face on the bench's two sets (the white tent, as the
photographs were taken), Oklab L of the mean linear colour over draws 41-48 against the photograph's
same face (`face69.py`; the light behind each pixel taken back through the camera exactly, `sim69.py`).
Three causes, told apart by their numbers (`fit69.txt`, `knee69.txt`):

- **The camera's shoulder (white, yellow, trans yellow).** At round 67 6660's white sides drew L 0.905
  against 0.979, its yellows 0.81 against 0.88, 6532's yellows 0.83-0.85 against 0.87-0.88, while grey
  and black sat within 0.03 of theirs. The light the photographs imply through our camera, over the
  light we drew, rose with a colour's lightness whatever its hue (white 2.0, yellow 1.76, red 1.45,
  black 0.75 on 6660): the signature of a curve, not of a colour. The shoulder started at 0.6 and reached
  white only at 2.5, so every face whose brightest channel sits up there was pressed. Exposure alone
  (one gain a set) left white and yellow 0.03 under and pushed blue to +0.10; the curve fits them both.
- **Red's and blue's reflectance (the colour table's fits).** Blue drew +0.094 on 6532's overalls, +0.068
  on paper, +0.049 on the studio 2x2's top, and more chromatic than its photographs (C +0.03), so its
  light, not a veil. `PRODUCT_ALBEDO` gave blue 1.44 times the table's and red 1.32 times (photoreal3,
  fitted under a camera that pressed a saturated face's brightest channel hard). With the gentler
  shoulder the fit for blue wants 0.63-0.69 of itself: the table's own.
- **Exposure, per photograph.** 6660's photograph is exposed about 20% brighter than 6532's (one gain a
  set fits 1.07 and 1.26). One rule cannot follow both; nothing here tries.

What none of this explains: red's top against its sides. 6660's red bonnet is +0.052 at round 67 while
its sides are -0.008; it is lighter and greyer than the photograph's (C 0.162 against 0.200), as a veil
on a top would be (the played plastic's dust film and the coat's mirror of the tent's top). Every rule
above moves a red top and a red side together.

**The build.** `camera_curve`'s knee at 0.8 and white at 1.6 (`path_tracer_resolve.glsl`,
`StudioRender.CAMERA_KNEE`/`CAMERA_TOP`, Cycles' `finish.py`): one rule for every colour, the browser's
resolve built from the same file (`tracer_port.py`). Red and blue take the colour table's own colour
(`PathTracer.PRODUCT_ALBEDO` keeps green, which is the table's, and black, measured darker). Nothing
is added to a picture's cost. Two arms, each drawn at draws 41-48 from a locked snapshot: a (the shoulder
alone, `c4a00fc5e`) at the bench, and c (the shoulder with the fits dropped, `db37aeca3`) at every place.
Round 67 was redrawn from `fd8356864` at the same draws, as its own draws had gone with its scratch.

**Results.** Per colour, every place with photographs (bench, leather and paper for 6532; bench,
leather, wood and terrazzo for 6660), mean dL against the photograph's same face, measured on round
67's own pixels (`face69_r67_c.txt`, faces n):

| colour | round 67 | c | |
|---|---|---|---|
| white (15) | -0.030 | -0.013 | nearer |
| yellow (17) | -0.062 | -0.037 | nearer |
| trans yellow (4) | -0.170 | -0.161 | nearer |
| blue (3) | +0.049 | +0.018 (mean abs 0.059 against 0.058) | over on bench and paper, under on leather |
| red (18) | -0.077 | -0.106 | further under |
| black (14) | -0.009 | -0.010 | the same |
| the bench's shadow under 6532's bed (1) | -0.028 | -0.150 | much darker |

On the bench alone (the bar's place), 6660's white sides went -0.074 to -0.041, its yellows -0.070 and
-0.075 to -0.044 and -0.048, 6532's yellows -0.026..-0.048 to -0.018..+0.006; blue's overalls +0.094 to
+0.065. Red: 6532's helmet +0.043 to +0.027, but 6660's bonnet +0.052 to +0.066 and its boom, side and
tyres' reds -0.008, -0.008, -0.024 to -0.038, -0.040, -0.056: five times further under, the tyres' twice. Arm a (the shoulder with the fits kept) drew red's faces lighter still (bonnet +0.068, helmet
+0.061) and blue +0.108. The studio close-ups (`close69_r67_c.txt`): red's 2x2 top +0.018 to -0.004,
blue's +0.049 to +0.025, green +0.086 unchanged.

Where c draws darker than round 67 by 12 levels or more (`darker69.py`, `look/darker_*`) is almost all
the backdrop's shadow under and beside the model, and the glass seen into it. The reason is the
backdrop's key (`StudioRender`'s caught light, `_untoned_colour`): the backdrop's light is chosen so its
lit part draws exactly its colour through the curve. A gentler shoulder needs less light for the same
white, so the same shadow, a share of that light, falls lower: with the backdrop drawn at 0.96, a shadow
with half its light drew 0.73 under the old shoulder and 0.62 under the new. The photographs' bench
shadow (L 0.803) sits on the old shoulder's (0.775), not the new one's (0.653).

The judge (photoreal16's solo judge from `judgetree-9330067aa`, two pools of 3 trials by 4 rounds, c
against round 67 at the same draws beside round 67's A/A, `judge69_c.txt`) put c below round 67's A/A on
six of seven shots: terrazzo 6660 -0.071 (8 of 8 draws under), leather 6660 -0.040, wood 6660 -0.031,
leather 6532 -0.023, paper 6532 -0.022, the bench's 6660 -0.011; only the bench's 6532 held (+0.011).
Two of c's 672 verdicts answered render (round 67's none). Its tells (`tells69_c_u.txt` against
`_b`): clean plastic named 494 times against 372 (0.73 of render tells against 0.55), denoiser blotch
165 against 71, even light and soft shadows 293 against 225: the lighter faces read as cleaner, flatter
plastic, and the deeper backdrop shadows' edges as blotches.

Card time 0.997x (same-moment pairs, median of 8; A/A 1.014), browser pass 0.994x (3 pairs; A/A 1.000).
Black squares 0 in 96 pictures. The Python suite on `db37aeca3`: 2559 passed, 0 failed (78 skipped);
check.sh --lists, featuremap check and site_lang --check clean. The probes were stopped on the verdict.

**What it means.** The light colours' shortfall is not the camera's curve: the curve that fits the
photographs' white and yellow faces gives their paper's shadow a fall it does not have. One curve
draws both from one camera, so the light colours are short of light, not of curve. Across every place
the model's faces draw under their photographs nearly everywhere (white, yellow, trans yellow, and red
at leather, wood, terrazzo and paper by 0.01-0.23) while the keyed backdrop draws its own colour, which
points at the light the model gets against the light its backdrop is keyed to. The exceptions are blue
(the 1.44 fit: over at bench and paper) and red's tops at the bench (a veil, as above).

**Next.** Keep the old shoulder. Measure the model's light against the backdrop's at each place (a
white face's L against its backdrop's lit L, photograph and render), and if the model is short by one
share at every place, give the model that light as a property of the studio's lamps against the
backdrop's key, not of any colour. Then drop blue's fit alone and judge red's top as a veil of its own.
## 5bs. A fill card the tracer aims at on a keyed table (photoreal70)

**The build.** `StudioRender._stage_fill`: on a table keyed from behind, a white card on the camera's
side, `STAGE_FILL_TURN` 150 degrees round from the key, `STAGE_FILL_RISE` 15 up, `STAGE_FILL_FAR` 3
model radii out, a radius round, `STAGE_FILL_STOPS` 2.5 under the key, facing the model's middle. It
is a lamp like the key (Scene `fill`, `fill_colour`, `fill_aim`; 12 zeros everywhere else), and
`path_tracer.glsl`'s `from_near` aims a way at it on the first surface the eye reaches (`fill_here`).
The browser's port reads the same scene row and the same shader.

**NO-GO; a record only.** Branch `photoreal70` stays at `dcc52b015`; nothing of it is merged. Results
are in `bench/results/photoreal70-2026-12-04/FINDINGS.txt`.

The arms, all at 2.5 stops, each judged on 8 draws in two pools against round 67:

- **f25** (`15c478ac7`) gave the card a shadow walk of its own. Its light came off the face's own lobe.
  The card ran 1.18x. A way aimed anywhere on a card some 20 degrees across seldom meets a glossy face's
  narrow lobe, and when it does it brings a spike: white specks on the black tyres, grain on the yellow.
- **p25** (`4a29ffed9`) shared one walk between the key and the card, the lamp walked picked at random by
  its share of the two's unshadowed light. The card's light came off a lobe as wide as the card
  (`FILL_WIDE` 0.5 times the sine of its half angle, as GGX alpha). The random pick was grain: where a face
  is lit by both, the card's light came to a few samples, divided by its small chance.
- **q25** (`04f2f4aca`) is p25 with the key's term written as round 67 wrote it when the card is off. p25
  had put it through a merged value, and paper moved by one level at 4 to 8 pixels.
- **g25** (`dcc52b015`) picks the walked lamp by the face: the one bringing more light unshadowed. Both
  lamps' light goes through that one walk, and nothing is random. It is biased: where the card is
  picked, a part shading the key from a face turned to the camera no longer darkens it.

| Keyed shot | f25 | p25 | g25 | Round 67's A/A (g25's pools) |
|---|---|---|---|---|
| leather 6532 | -0.124 below | -0.349 below | -0.131 below | -0.021..+0.014 |
| leather 6660 | -0.018 held | -0.019 below | -0.030 below | -0.022..+0.017 |
| wood 6660 | -0.089 below | -0.090 below | -0.210 below | +0.001..+0.002 |
| terrazzo 6660 | -0.143 below | -0.196 below | -0.280 below | -0.004..+0.001 |

Each cell is the arm minus round 67, the mean of the two pools.

**What the judge reads.** g25 took the grain away: "grain/speckle" was named 22 times against p25's 69,
and "tyre sparkle" 18 against 70. It still fell further. "Clean plastic" is named in 258 to 294 of 384
verdicts with the card (f25, p25 and g25) and 156 to 166 without it. It is the reason 69 of g25's 70
render answers give. The card did bring faces turned away from the key toward the photographs'
lightness: mean |L - photo| went from 0.097 to 0.079 (p25) and 0.082 (g25). But a camera-side card 2.5
stops under the key lights those faces evenly, the way a product shot does, and the judge reads that
evenness as a render. On the sheets the tow truck reads front-lit, its white sides one flat value and
the shadow under it lighter than round 67's.

**What held.** Bench and paper drew round 67's bytes at draws 41 and 45 (q25 and g25). Black squares: 0.
The card cost 1.08x (q25) and 1.05x (g25) in same-moment pairs, and 1.00x in the browser. The browser's
port draws the card as the desktop does.

**Next, if a fill is tried again.** Not a card that lights the camera's faces evenly. A light 4 or more
stops under the key was not judged: p35 at 3.5 stops was drawn at two draws only, with p25's random
pick. Or the lift could come from the room and the table's own bounce, which is uneven by nature.

**Round 67's draws redrawn.** Round 67's scratch was swept mid-round. Its draws were redrawn at
`fd8356864`. Paper came out cmp-equal to its own pictures at draws 41 and 45.

## 5bt. What "clean plastic" names, and a keyed table's key at a sixth (photoreal71, NO-GO)

**What the words name.** Of round 67's 4,320 verdicts, 2,070 name "clean plastic". Sorted by the thing
each phrase is about, most of it is not plastic:

| What the phrase is about | Verdicts | Where |
|---|---|---|
| The backdrop ("very clean white background", "smooth background blur") | 926 | every place; 159 of the photographs' 160 are this |
| The light ("very clean, even studio lighting") | 550 | leather 6532 286, leather 6660 164, wood 83, paper 12, bench 5, terrazzo 0 |
| The plastic: even 205, saturated 166, smooth 78 | 449 | mostly leather 6532's yellow |
| The image (processing, denoised) | 53 | |
| Edges | 46 | |
| Dust or wear | about 10 | |

The photographs are named "clean" in 54% of their render tells, round 67 in 37%. In the pools below
the judge called every keyed shot a photograph, round 67's and the arm's alike (0 of 768 answered
render), so "clean plastic" decides no answer. It lowers the judge's confidence, not its call.

**What the light measures.** On each named face (`meas71.py`: a plane fitted to Oklab L, then what is
left at 2 to 32 px), round 67 is not more even than the photographs. Its light's fall across a face is
the photographs' or more: the median ratio is 1.86, and it is smaller on 12 of 35 faces. What is left
after the plane is the same (median ratio 1.00). The gaps are elsewhere:

- On the keyed tables the faces turned from the key are darker: L 0.14 to 0.29 under the photographs'
  (leather 6532's bed inside 0.728 against 0.867, its front 0.583 against 0.869; the tow truck's red
  side 0.38 on wood and 0.36 on terrazzo against 0.58). On the bench the same faces are 0.03 under.
- The photographs' side faces get lighter lower down (the bed's inside +0.036 L per 100 px, its end
  +0.022). Round 67's do so less on the bench (+0.004, +0.008), and on the keyed tables they get darker
  lower down (leather's bed inside -0.015, the red side -0.058 on wood). On a dark table that is the
  table's colour: it bounces less than the photographs' white floor. It is not missing light, so it was
  not built.

**The build.** `KEYED_TABLE_KEY_SHARE` 0.33 in place of 0.5 (`769324f92`). This is round 58's lever
(5bh) taken further: a smaller key against the room raises the exposure the key-lit card asks for, so
the faces the room lights come up by the room's own light, uneven as it is. Round 70's card had lit
them evenly instead. Paper and the bench are not keyed tables and drew round 67's bytes (draws 41 and
45, cmp-equal). On the keyed tables the faces came up a little: their mean |L - photo| over 25 faces
went from 0.079 to 0.069 (leather 6532's front 0.583 to 0.621 against 0.869; the red bonnet 0.57 to
0.61 against 0.64), and their fall across a face stayed as it was (median ratio to the photographs'
2.14, then 2.08). Black squares: 0 in 34 pictures.

**NO-GO; a record only.** Branch `photoreal71` puts 0.5 back (`460f90cdc`); nothing of the arm is merged.
Results are in `bench/results/photoreal71-2026-12-04/FINDINGS.txt`.

| Keyed shot | k33 minus round 67 (pools) | Round 67 against itself |
|---|---|---|
| leather 6532 | +0.015 (+0.024, +0.006) held | -0.033..+0.033 |
| leather 6660 | +0.008 (+0.009, +0.007) held | -0.022..+0.022 |
| wood 6660 | +0.012 (+0.011, +0.014) held | -0.025..+0.025 |
| terrazzo 6660 | -0.008 (-0.009, -0.006) below in pool 1 | -0.008..+0.008 |

"Clean plastic" was named in 140 of 384 verdicts, against round 67's 142 in the same pools and 161 on
round 67's other half. That is no change. By shot it fell on leather 6532 (65 against 72) and wood
(25 against 30), and rose on leather 6660 (33 against 28) and terrazzo (17 against 12). No other tell
rose past round 67's own two halves. The card cost 1.00x over 8 same-moment pairs and the browser
0.99x.

**Next.** Lightness is not what the judge reads, here as in round 70. Terrazzo, the lightest table,
already scores as its photograph does (0.93 against 0.94) and has the least room to gain. The darker
tables gained a little. Two things the words point at were not tried: a meter that reads the whole
scene, table and all, as a camera's does, so a dark table is exposed for longer than a light one, not
one share for every table; and a room less like a photo studio than the loft hall the keyed tables
stand in.
## 5bu. The camera meters the scene: exposure and white balance as a camera's auto modes (photoreal72, NO-GO)

**What a camera would read.** Round 67's first looks were dumped at the card's exposure and balance (120
px) and read as a camera's meters (`meter72.py`). Two kinds of meter were read:

- A centre-weighted average meter (a bell a third of the frame wide). On the keyed tables it would
  move exposure by little: terrazzo -0.27 stops, wood -0.19, leather +0.32 (6660) and +0.39 (6532).
- A log-mean meter, which is matrix-like. It would open every keyed table, by +0.44 to +1.05 stops.
- The bench and paper read -1.6 to -2.3 stops, darker on both meters.

The centre-weighted average was built. It is the meter a camera's auto mode trusts with a subject in the
middle. The log-mean would have opened the white truck past the curve's top on the dark tables: the
frame's 99th percentile is already at 0.84 to 1.10 against the top's 2.5 of the card's white.

The whites were read from neutral too. The table below gives each table's mean Oklab distance from
neutral over the tow truck's 6 white faces, or the dumper's torso and grey plate (8 draws):

| Table | Photograph | Round 67 | A | B |
|---|---|---|---|---|
| terrazzo 6660 | 0.018 | 0.062 | 0.039 | 0.048 |
| wood 6660 | 0.018 | 0.079 | 0.045 | 0.044 |
| leather 6660 | 0.018 | 0.054 | 0.034 | 0.044 |
| leather 6532 | 0.026 | 0.059 | 0.065 | 0.063 |

The cast over the whole frame (Oklab b of its near-neutral pixels) told a different story. Only wood's
frame is warm: +0.040, against the photographs' +0.007. The other frames are near their photographs':
terrazzo -0.002, leather 6660 +0.003, leather 6532 +0.019 against +0.021. So on three of the four
tables, the whites' cream is not a cast the frame shows.

**The build.** `StudioRender._meter_scene` is a first look of its own: 120 px, 2 rounds, drawn after the
card's balance and read at `SCENE_DIM` 0.2 with no tone. `_camera_auto` then reads it:

- Exposure: the bell-weighted average against mid grey (`CAMERA_MID` 0.18 of the card's white). It only
  opens up, by at most `CAMERA_LIFT_MOST` 1 stop. It stops short of the curve's top at the 99th
  percentile.
- White balance: the near-neutral pixels (Oklab chroma under `CAMERA_GREY` 0.06, above 5% of the mean,
  under the card's white) are weighted by the bell. Their mean colour is the cast, at most
  `CAMERA_CAST_MOST` 0.04 chroma. There is no cast with greys under 1/50 of the samples.

It ran only on a table keyed from behind (`_card_off_subject`). There the bench's and paper's meters
read under 0 anyway, and their bytes had to stay. A person's own `high_key` and `balance` won. Desktop
and browser were alike: the page's tracer draws the same first look through the same StudioRender.

Two arms were tried:

- **A** (`5cdcd738f`) balanced on the subject's greys alone.
- **B** (`e1e17122b`) also counted the table round the subject, a grey pixel there a quarter of one on
  it (`CAMERA_AROUND` 0.25).

**NO-GO; a record only.** Branch `photoreal72` puts round 67's renderer back (`18f7909d4`); nothing of
it is merged. Results are in `bench/results/photoreal72-2026-12-04/FINDINGS.txt`.

| Keyed shot | A minus round 67 (pools) | B minus round 67 (pools) | Round 67 against itself |
|---|---|---|---|
| leather 6532 | -0.041 (-0.037, -0.045) below | -0.007 (+0.000, -0.015) held | -0.038..+0.038 / -0.028..+0.028 |
| leather 6660 | -0.036 (-0.048, -0.024) below | +0.006 (+0.004, +0.009) held | -0.030..+0.030 / -0.026..+0.026 |
| wood 6660 | -0.016 (-0.001, -0.031) below | -0.074 (-0.010, -0.139) below | -0.027..+0.027 / -0.024..+0.024 |
| terrazzo 6660 | +0.001 (+0.000, +0.002) held | -0.009 (-0.004, -0.013) below | -0.011..+0.011 / -0.007..+0.007 |

B's wood fell on one draw: draw 47 was judged at 0.37 against round 67's 0.90. Those verdicts called the
whites "pristine, no yellowing on a vintage set" and the blur's grain path-tracing noise.

Each arm pushed three reds' b past their photographs (`col72.py`):

- wood's red side: +0.069 went to +0.042 (A) and +0.041 (B), against the photograph's +0.055;
- wood's red front: +0.069 went to +0.039 and +0.038, against +0.048;
- terrazzo's red side: +0.060 went to +0.041 and +0.048, against +0.055.

The other measures:

- **Exposure.** It opened leather by about 0.3 stops: the tow truck's whites went from L 0.58 to 0.63.
  Wood and terrazzo kept theirs.
- **Tells.** "Clean plastic" was named 211 times for A against round 67's 137, and 171 for B against
  159. "Even light" was named 197 against 116, and 141 against 134.
- **Time.** B took 1.027x on the card (1.000..1.052) and 1.044x of its own time, over 8 same-moment pairs
  (A/A 0.995).
- **Bytes and black squares.** The bench and paper were cmp-equal to round 67 at draws 41 and 45. There
  were no black squares in 76 pictures.
- **The look.** The whites read whiter, most of all on wood. But the tables and the backdrop went
  lavender (A more), and the wood went grey.

**Why a camera cannot do it.** A white balance moves a red's b nearly as far as a white's. Where round
67's reds sit over their photographs' b, it is by 0.005 to 0.021. The tow truck's whites sit 0.036 to
0.061 farther from neutral than the photograph's. So any balance that takes the whites halfway pushes
those reds past.

Leather 6532's torso is warm (+0.085) while its grey plate is bluer than the photograph's (-0.026
against +0.031). That is light from round it, with opposite signs: no one balance helps both.

The photographs' whites sit at L 0.97 to 0.99, where sRGB holds little chroma. Ours sit at 0.52 to
0.64, where it holds more. And the judge reads cream as a photograph's tell: every verdict on round
67's tow truck (288 of 288) and on its photograph (48 of 48) named yellowed or aged whites as one.

**Next.** The whites' cream is light from where they stand, not the frame's cast: the yellow and red
round them, and the table, at a lightness the photographs' never reach. Two things could follow. One is
the subject's own exposure: a meter that exposes for the subject's lightest greys, as a photographer
exposes white plastic, so their chroma falls in the shoulder. The other is the room's colour on a white
card in our scene, measured beside the photographs'. Neither would be a white balance.

## 5bv. Exposing the whites as a product photographer would (photoreal73, NO-GO)

Round 72 left two things to measure: the subject's own exposure, and a white card in our scene beside
the photographs. Round 73 measured both on round 67's own pictures (draws 41 and 45). Each picture was
taken back through Best's camera exactly, to the light each pixel had before the curve: the tone S,
sRGB and the hue-keeping shoulder, with 100% of pixels round-tripping within one level. Then it was
drawn again through other cameras.

**The whites against the photographs** (Oklab, meas72's flat patches, through JPEG 92):

| Shot | Photograph L / C | Round 67 L / C | Opened until the whites match |
|---|---|---|---|
| bench 6532 | 0.870 / 0.026 | 0.750 / 0.039 | +1.04 stops; the bed end passes its photograph |
| bench 6660 | 0.980 / 0.018 | 0.895 / 0.023 | +1.16; red side, boom and tyres pass (side and boom at +0.45) |
| paper 6532 | 0.870 / 0.026 | 0.849 / 0.020 | +0.17; at +0.45 the bed end and helmet pass |
| leather 6532 | 0.870 / 0.026 | 0.617 / 0.059 | +0.93; the helmet passes at +0.45 |
| leather, wood, terrazzo 6660 | 0.980 / 0.018 | 0.556-0.610 / 0.054-0.079 | never within 3 stops; the red bonnet passes at +0.9 |

The photographs' lightest plastic sits at p95 L 0.993-0.997, with 1-11% at 250 or over. Round 67's sits
at 0.97 on the bench and 0.61-0.69 on the keyed tables, with none at 250. The photographs' paper is cut
out to 255, as ours is.

**A white card at the subject.** Two clean 6x6 white tiles stood where the tow truck stands, facing the
camera (`card73.ldr`). On the bench the card read L 0.938, C 0.001: its light was 0.86 stops under the
floor card the camera meters. On leather, wood and terrazzo it read L 0.62-0.67, C 0.006-0.007: 2.2 to
2.4 stops under. The rooms light a white card nearly neutral. To read as the photographs' white (L
0.98), the card needs +0.66 stops on the bench and +2.46 to +2.73 on the keyed tables. The bench's red
side and boom pass their photographs at +0.45, and the keyed tables' red bonnet at +0.9.

**The curve.** The search covered 24 shoulders (knee 0.5-0.9, top 1.2-3.5) and the camera's S at 0.5,
0.75 and 1.0, each with the exposure from -0.6 to +2.4 stops. No camera brings a keyed table's whites
nearer in L, and no farther in C, without pushing a red past its photograph. Their whites sit under any
knee, and opening up raises their C before it lowers it. Two cameras did best on the bench:

- **Knee 0.6, top 2.0.** It closes 6% of the bench's gap: whites \|dL\| 0.089 to 0.083 on 6532 and
  0.102 to 0.097 on 6660. But three faces that already sit past their photographs go farther: the red
  bonnet, the red front and 6532's helmet, each by 0.007-0.008 L.
- **A stronger S (0.75, knee 0.5, top 2.0).** It closes a third of 6660's gap. But it raises 6532's
  whites' C and all four keyed tables' (wood 0.050 to 0.058), and darkens the tyres on five shots (6660
  bench 0.272 to 0.259, against the photograph's 0.336).

**Where the gap is.** Read face by face, the photograph's light over ours (`ratio73.py`) is not one
factor, which is what one exposure would need:

- On bench 6660 the white faces want 2.2-2.3x, while the red faces want 0.75-1.14x.
- Two faces that both face up differ too. The photograph's white tops carry 5.25x the red bonnet's
  light, ours 1.89x.
- On the keyed tables the white faces want 5.8-12x, while the red bonnet wants 1.9x and the red faces
  turned to the camera 3.4-4.9x.

A camera bends light by its level, so it cannot give faces at like levels different factors. The
whites' light colour is not the cream either. Before the curve, the whites' own chroma is 0.040-0.072
(wood 0.085), against the photographs' 0.059-0.069 taken back through our camera. The cream is their
level: they sit under the knee, where the curve passes chroma whole.

**NO-GO; a record only.** Nothing in the renderer changed. Results are in
`bench/results/photoreal73-2026-12-05/FINDINGS.txt`. No judge was run, as no arm was built.

**Next.** Neither of these is a camera property:

- White against red, on every shot. Each candidate can be measured alone: the white's own lightness after
  age 1.0 (the clean card reads 0.938 facing the camera, the truck's aged whites 0.89-0.91), the red's
  albedo (0.60 linear), and the bonnet's own light (its sheen and its slope to the key).
- On a keyed table, the faces turned to the camera want 2-2.5x the light of the tops: the fill that rounds
  68 and 70 took up.
## 5bw. White beside red: the place, not the plastic (photoreal74, NO-GO)

Round 73 found that 6660's white faces need 2-4x the light of the red faces beside them. Round 74 measured each
material candidate alone, from round 67's renderer. All draws are Best at 256, draw 41, on the bench and the keyed
tables. Faces were read before the camera's curve, as round 73 read them; the tracer's raw EXR confirms one
exposure per picture (pre/raw 0.59-0.67 on every face). Record: `bench/results/photoreal74-2026-12-05/`.

The red "bonnet" is a flat tile on top, as horizontal as the white tops beside it. White tops over red tile: the
photograph 5.24, round 67 1.89. The photograph's whites clip (74-79% of their pixels have a channel at 248 or
more), so 5.24 is a floor.

| alone (bench 6660, tops / tile) | ratio | |
| --- | --- | --- |
| round 67 | 1.89 | |
| white ageing off | 2.13 | whites +7%, but the ageing's hue is the photograph's (G/R 0.93, B/R 0.72 against its 0.92, 0.71) |
| dust off | 1.90 | |
| red at LEGO's own 180,0,0 (0.456 for the fitted 0.60) | 2.10 | whites unmoved; red side 1.12x to 1.29x from its photograph |
| tent key at half | 1.98 | |
| red skin at the photograph's (from channels) | ~2.57 | 44% of the tile's light is grey skin, the photograph's 21% |

**The place.** We drew 6660 with every red part white, then with every white part red. A white part where the
tile is takes 1.80x the light of a white part on the tops (raw 2.003 against 1.115), and draws 245, 243, 235. A red
part on the tops takes 0.51 of the tile's place. Both faces are horizontal: the tops sit in the model's own shade
under the boom. At equal light ours is white/red 3.38. Place x1.79 (were the photograph's tops lit as its tile),
red at LEGO's value x1.11, and the photograph's red skin x1.36 give 2.70 of the 2.77 needed.

**Against LEGO's and published values.** White is LEGO's #F4F4F4, linear 0.905. Glossy white ABS with TiO2
reflects 92-96% in total (US6607794), a body of 0.88-0.92: no more than x1.05 is left. Yellowed ABS keeps L* about 95 (blue
absorbed). Our ageing costs about 1 L* more than that, and its hue matches the photograph's. Red is LEGO's #B40000
(0.456); a colorimeter (Bartneck: L*41 a*65 b*56) gives linear 0.55, so the fitted 0.60 sits above both.

**NO-GO.** The only material that moves the whites is ageing (x1.07), and it is right. Red's albedo and skin leave
the whites where they are (the card meters white) and take the red sides farther from their photograph. A white
past 0.905 would be fitted. **Next:** the light that reaches a shaded place in the tent (a top panel of 30 degrees
over walls at 0.4). The photograph's red side gets 0.73 of its tile's body light; ours gets 0.47, and 0.51 with the
key at half. Measure it as here, by trading colours, and only then bring red to LEGO's value with the photograph's
skin.

## 5bx. Same-colour parts as a modern set's: the batch bell measured (photoreal9, 2026-12-12)

Critics called Lambing Time's dark bluish grey roof "a patchwork of two greys" three rounds running. ideas17 traced
it to the renderer, not the build. The roof is 31 coplanar parts of one family and one colour. Across its crown the
column-to-column spread was 6.12 levels (sd) as rendered, 3.10 with the batch off and 1.32 with all variety off.
photoreal8 (5l) had taken the batch's bell from old sets: 6512, 6532, 6657 and 6660, 1980s parts with decades of
age. No set had a run of one colour.

**Measured on modern sets.** Review photographs of 2022-24 sets: Brickset's own, on a grey sweep under even light,
2400 px JPEG. They were used for measurement only and are not kept. Each run is one flat face of one colour,
marked as a polygon (`bench/results/photoreal9-2026-12-12/scripts/`, vario.py). Patches of 5 x 5 px with no seam,
stud edge or speck in them are drawn at random. The light's slow change, a plane, is taken out. Two patches a short
lag apart lie on one part; two lying 2 to 4 parts apart do not. The spread between parts is
sqrt((long² - short²) / 2), from robust spreads (1.4826 x the median absolute difference). ln Y is linear
luminance, so its spread is a factor of light, as `batch_of` draws it.

| set (year), run | Oklab L | stray in light (sd of ln Y) | in a, b (x100) |
| --- | --- | --- | --- |
| 10350 Tudor Corner (2024), dark bluish grey roof plates, from above | 0.68 | 3.0% (2.4% at a 16-40 px short lag) | 0.16 (0.04) |
| 10333 Barad-dûr (2023), dark bluish grey bricks in a pillar | 0.72 | 3.3% | 0.25, beside orange flames and brown furniture |
| 10297 Boutique Hotel (2022), medium nougat wall, unlit face | 0.70 | 1.4% | 0.08 |
| the same wall's face to the lamp | 0.73 | 4.8% | 0.47 |
| the same building, light nougat, tan, white | 0.90-0.95 | 0.8%, 0.8%, 0.4% | 0.18, 0.13, 0.02 |
| 10350, dark red roof tiles (two faces to the lamp) | 0.47 | 5.0%, 7.3% | 0.34, 0.47 |

A face turned to the lamp mirrors it, and each part's tilt mirrors it a little differently. The nougat wall strays
1.4% on its unlit face and 4.8% on its lit one. That is the tilt, which the tracer draws itself (play, seating), not
the batch. Dark greys stray more, as LEGO fans say, but only about 3%. The a, b stray falls to 0.04 at a longer short
lag, which takes out the JPEG's chroma blocks. Barad-dûr's 0.25 sits beside orange and brown. So a dark grey's tint
hardly strays at all.

**The bell, set to it.** Every moulded part already carries its own shade (the closest hit's 7%, sd 2.0%). That is
the photographs' whole stray for every colour but the dark greys. So at `PRODUCT_BATCH` 1, `batch_of` now draws:

| | photoreal8's bell | measured bell |
| --- | --- | --- |
| light | up to 12% (a pale part 3.6%), sd 8.6% | dark greys only (DBG, dark grey, black; light bluish grey not), up to 2.7%, sd 1.9%: with the own shade 2.8% |
| hue | up to 4 degrees | up to 1.3 degrees (sd about 1) |
| chroma | up to 8% | up to 2.7% |
| a grey's tint (b) | 0.004, pale only | 0.0007, any grey |

The first try drew a dark grey's tint at the photographs' looser measure (0.004, short lag 3-8 px). On the roof its
columns read warm and cool by eye, a two-tone in tint where the old bell had one in light. The cleaner measure gave
the tint above.

**On the roof** (Hero, light, 3840 x 2160, `v37b.ldr`; the pre261 base re-drawn byte for byte as ideas17's):

| render | crown column sd (ideas17's patchy.py, levels) | stray in light, same measure as the photographs | a, b |
| --- | --- | --- | --- |
| today | 6.12 | 9.6% | 0.00 |
| batch off | 3.10 | 5.1% | 0.00 |
| measured bell | 3.37 | 6.0% | 0.08 |
| the photographs' dark greys | | 3.0-3.3% | 0.04-0.25 |

The batch's share of the roof's patchwork went from 8.2% to 3.1% (each taken out of the batch-off render's in
quadrature). What is left, about 5%, is not the batch: the
render with every variety off still measures 4.6%. It comes from each part's own shade and the worn gloss, whose
broad patches are each part's own (`handled`, photoreal4). It is visible beside the photographs: a new set's
plastic is evenly glossy. That is the next lever, judged on its own.

**The judge, and plastic played with.** photoreal16's fixed solo judge (the 9330067aa tree rebuilt in the unit's
scratch, photographs hashed to 35af24eebb97 and 5757b3fc642f). Both arms ran in one pool: the base is pre261, and
the new arm is the measured bell at every shot. Draws 61-63, 2 trials x 3 rounds, 414 verdicts
(`bench/results/photoreal9-2026-12-12/judge_p9.txt`, `judge_pershot.txt`). The new arm scored -0.025 against the base
(95%: -0.060 to +0.001). The pool's own noise was +0.031: three byte-identical pictures (trans_round_1x1, which the
batch does not touch) scored that far apart under two labels. Two shots carried the whole difference, each through
one picture: draw 62's black_2x4 (0.25 against 0.75 and 0.84 at draws 61 and 63) and draw 62's set_6657 (0.36
against 0.78 and 0.83). The black brick's colour barely moved between the arms (median L 0.274 to 0.277, C 0.0098
to 0.0096). A picture read as a render six times in six is photoreal16's lock, not a colour. But 6657 is one of the
bench's sets drawn as plastic played with (photoreal26), a set thirty years old. Its photograph's reds really are
4.2 apart (5l), and the measured bell is a new set's.

So plastic played with keeps photoreal8's bell (`batch_of`'s `old`, the scene's `variety.w`, from
`RenderSettings.plastic` "played"), and new plastic, a person's model by default, gets the measured one. At draw 61
the three played sets are byte for byte pre261's, and every new-plastic shot is byte for byte the judged new arm's.

**The final tree, judged over six draws.** The same judge and the same base, with the new arm now the tree above
(played sets on the old bell). Draws 61-66, 2 trials x 3 rounds, seed 913, 774 verdicts
(`bench/results/photoreal9-2026-12-12/judge_final.txt`). New against base: -0.009 (95%: -0.030 to +0.006), close-ups
-0.015 (-0.051 to +0.011), sets +0.000. Twenty-four byte-identical pictures scored -0.000 apart (-0.010 to +0.008):
the three played sets and the clear round, which the batch does not touch. So this pool tells apart 0.009, and the
measured bell does not lower photo-likeness past it. Shot by shot, the black 2x4's -0.085 is its pictures' lottery.
Both arms ranged 0.40 to 0.83 by draw, the new arm lower in three draws and higher in one. three_2x2_top's -0.022 is
small but steady (lower in 5 draws of 6). It is the one shot of three saturated colours side by side, which now stray
less in hue and chroma. grey_1x3 gained +0.028.

**The two Ideas finals at the Hero** (light, 3840 x 2160). Each base was re-drawn byte for byte as ideas17's and
ideas18's own heroes. The pictures and sheets are in `bench/results/photoreal9-2026-12-12/heroes_finals/` and
`sheets/`.

- **Lambing Time v41.** Across the roof's lower row, the column spread falls from 3.71 to 2.73 levels (patchy.py's
  measure on v41's own lines). Its upper row already read one grey in both renders (2.07 and 2.05). By eye, the roof
  and the green planking each read as one colour. The dry-stone wall and the meadow are mixed on purpose, and they
  stay mixed.
- **The East Window v17c.** On the lit tan wall above the arch, the stray in light falls from 4.1% to 2.2%, and in
  a, b from 0.68 to 0.41. The photographs' tan measures 0.8% and 0.13. The tan reads as one batch, and the dark tan
  accents are as before.

## 6. Web and desktop

- **Desktop (Forward+):**
  - Product in full.
  - Then Cycles as a fourth grade when Blender is installed (R2).
- **Web (Compatibility):**
  - Product's shaders, rig, film curve and backdrops, without SDFGI, AO or
    clear coat.
  - Best path traced in the page on the visitor's own card, by the desktop's
    shaders ported to WebGL2 (photoreal28, section 5ac); frames averaged
    where the browser has no card or no float targets.
  - Product under Compatibility was drawn once in render340 (on the GPU
    under Xvfb, `--rendering-method gl_compatibility`, Good, 960×540,
    12.7 s): it compiled and drew, with the backdrop's fall, the rig and
    the curve, but the windscreen showed a pale patch where its refraction
    read the wrong picture (`sports_car_compat_product.png`).
  - render353 gave the glass a multiply that reads nothing (section 5b),
    and proves it in a browser: `tools/web/product_render_flow.mjs` opens
    a black wall behind clear glass and a white one behind trans red, and
    draws Product on each backdrop, failing on a flat picture, red glass
    that is not red, or a black wall that does not show dark through the
    clear glass.

## 7. The paid plan

docs/PLANS.md (branch plans332) puts Pro at the desktop app and Claude
builds without a limit. It rules out moving renders behind Pro: "client-side,
so patchable on the web", and "takes something away".

- **The realtime Product look follows that, and is free everywhere.** On
  the desktop it is fuller, and the desktop is Pro there, so Pro gets the
  best realtime look without gating anything.
- **Server path-traced stills and turntables** are new, cost us real GPU
  time, and cannot be patched round, since they run on our machine. They
  fit Pro as an allowance: say 20 stills a month, and turntables counted
  as frames. Past it they are metered or refused. The numbers come from
  R3's measured cost.
- **Desktop Cycles on the person's own Blender** costs us nothing. It goes
  with the desktop, so with Pro.

## 8. The remaining units, in order

Each says what it does and the bar it must reach. What Best's own look
still lacks beside real photographs, ranked by how often a blind judge
named it, is in section 5e's last list. Those come first: the bar for each
is a lower pick rate on `tools/bench/photoreal.py` than a same-day before.

1. **R2 Cycles on the desktop.**
   - **What:** Render's fourth grade, "Studio (path traced)". It writes
     the model as .mpd with our camera, the rig as area lights, the HDRI
     and the sweep. It runs `blender -b` with ldr_tools_blender (vendored
     at a pinned version, MIT), and reads the PNG back.
   - **Bar:**
     - the same 3 models path traced, next to this unit's after pictures,
       the camera matching to the pixel;
     - the measured time on this box's GPU and CPU, for a still and a
       36-frame turntable;
     - when Blender is missing, a plain "install Blender" message and the
       Product look offered instead;
     - render_model `quality=studio`;
     - the window untouched (product_render_probe).
2. **R3 path-traced renders on the server.**
   - **What:** an API job (the .mpd and the settings in, a PNG or WebP
     out) on a rented GPU worker, the queue on Supabase.
   - **Bar:**
     - a web user's render back in under 2 minutes at 1080p, measured;
     - the cost per still and per turntable, measured;
     - the Pro allowance enforced server-side (Admission);
     - a preview deploy proving it end to end (unit_preview.sh).
3. **R4 real geometry at export.**
   - **What:** the bevel, the gap between bricks and logo studs, on in
     the Cycles export (ImportLDraw-style options).
   - **Bar:** close-ups of a 2×4 brick and a slope against a photograph
     of the real part, the edge highlight and the logo matching, and the
     time added per render measured.
4. **R5 lifestyle scenes.**
   - **What:** a table, a shelf and a play mat, as HDRI-and-floor presets
     (Poly Haven CC0, recorded in ATTRIBUTION), in both the realtime and
     Cycles paths, with haze (volumetric fog) on the desktop.
   - **Bar:** each preset on 3 models; the model sitting on the surface,
     with its shadow and reflection; no stretched HDRI at the horizon.
5. **R6 the web's Product look.** Proven and the glass fixed in
   render353 (section 5b, `product_render_flow.mjs`); what is left is the
   frame budget below.
   - **What:** Product proven and tuned under Compatibility.
   - **Bar:**
     - `render_flow.mjs` presses Product and draws each backdrop;
     - no frame over the dialog's existing budget (`worst_frame_ms`);
     - pictures in Chromium on SwiftShader next to the desktop's;
     - unit_preview.sh pass.
6. **R7 the box-edge bevel's misses.** Stud rims done in render353
   (section 5b); slopes are left.
   - **What:** slopes and stud rims rounded in the realtime look, either
     from the LDraw edge lines baked into a per-part edge texture at build
     time, or a screen-space edge detect in the render's own pass.
   - **Bar:** the crops in `bench/results/render340-2026-10-29/` with
     slope and stud edges lit, no dashes at Good, and the window's frame
     unchanged.

## Sources

- Godot 4 docs:
  - [Environment and post-processing](https://docs.godotengine.org/en/stable/tutorials/3d/environment_and_post_processing.html)
  - [Standard Material 3D (clearcoat, refraction, subsurface)](https://docs.godotengine.org/en/stable/tutorials/3d/standard_material_3d.html)
  - [Renderer feature comparison](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
  - [Spatial shader built-ins](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html)
- Blender importers and renderers:
  - [ImportLDraw](https://github.com/TobyLobster/ImportLDraw): GPLv2+; Cycles and EEVEE looks, bevel, gaps, logo studs, concave walls, the finish materials.
  - [ldr_tools_blender](https://github.com/ScanMountGoat/ldr_tools_blender): MIT; instancing by part and colour, Cycles materials, models of hundreds of thousands of parts.
  - [Blender licence](https://www.blender.org/about/license/)
  - [Cycles](https://projects.blender.org/blender/cycles)
  - [LuxCoreRender](https://luxcorerender.org/)
  - [Mitsuba 3](https://github.com/mitsuba-renderer/mitsuba3)
- LEGO's plastics (hobbyist sources, not official):
  - [BrickNerd, every type of plastic used by LEGO](https://bricknerd.com/home/every-type-of-plastic-used-by-lego-5-20-22)
  - [BrickNerd, 2026 edition](https://bricknerd.com/home/every-type-of-plastic-used-by-lego-2026-edition-3-12-26)
  - [BrickNerd, transparent bricks](https://bricknerd.com/home/a-clear-path-forward-for-transparent-bricks-1-21-22)
- HDRIs: Poly Haven, CC0, in docs/ATTRIBUTION.md.
- Measurements: this unit's probe and renders,
  `bench/results/render340-2026-10-29/`.
