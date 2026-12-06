// Opaque plastic under a cut-away (SeeInside), one-sided and two-sided
// parts both. Both sides are drawn: for a part with a dependable outside the
// back faces past the plane are the faces the cut makes (cut_cap in
// plastic_body.gdshaderinc), and for one without they are its surfaces.
// Which, BrickWorld sets per batch: a uniform, not a shader each, so a cut
// links one program where it linked two.
//
// One of the cut variants BrickWorld.set_cut swaps in while a cut is on;
// the shading is plastic_body.gdshaderinc's, as for every other variant.

shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

#define PLASTIC_CUT

#include "res://src/render/plastic_body.gdshaderinc"
