// The breath of everything standing in for content on its way: a
// skeleton's blocks (BwSkeleton) and a part's tile waiting for its picture
// (ThumbTile), one look for all of them (docs/APP_DESIGN_SYSTEM.md
// "Loading"; the owner, 12-07: everything that loads, one way). Full at the
// start of each breath, faint at its middle, eased both ways, as the site's
// .bone breathes (web/site.css breathe).
//
// It was a band of light crossing the parts bin's tiles; the welcome's
// lists, the library and the site breathed their own ways or not at all.
//
// Driven by TIME, so every placeholder on the window breathes together, as
// one surface loading, and runs no script while it waits; once nothing on
// screen is waiting nothing draws with this at all. A shader reading TIME
// has the window drawn every frame it is on it: only what is truly on its
// way wears it, and never under Reduce motion.
shader_type canvas_item;

// Seconds for one breath (BwTokens.MOTION "pulse").
uniform float seconds = 1.2;
// How faint at the middle of a breath.
uniform float least = 0.55;

void fragment() {
	float t = 0.5 - 0.5 * cos(TIME * 6.2831853 / seconds);
	COLOR.a *= mix(1.0, least, t);
}
