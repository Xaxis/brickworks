// The pictures src/dev/avatar_probe.gd hands BwFace in place of the network:
// drawn here as api/people.js ?op=avatar draws them, so a probe's face is the
// site's to the pixel. Run again only when the minifigure's layers change:
//
//   node tests/fixtures/avatar/make.mjs
//
//   minifig_ada-builds.jpg  ?op=avatar&handle=ada-builds, the minifigure made
//                           from a handle (web/card.js minifigOf)
//   own_lia.jpg             ?op=avatar&id=..., a minifigure Lia made on Edit
//                           profile, kept as her own picture
//   tones.json              web/card.js avatarTone of each handle the probe
//                           names, to hold BwFace.tone_of to
import { writeFile } from "node:fs/promises";
import { minifigJpeg } from "../../../api/_minifig.js";
import { avatarTone, minifigOf } from "../../../web/card.js";

const here = new URL("./", import.meta.url);
await writeFile(new URL("minifig_ada-builds.jpg", here), await minifigJpeg(minifigOf("ada-builds")));
await writeFile(new URL("own_lia.jpg", here), await minifigJpeg({ v: 1, face: "3626cp8b", hair: "3833", hairColour: 0,
  print: "973p1a", torso: 1, legs: 72, background: 6 }));
const tones = {};
for (const handle of ["ada-builds", "lia", "sam-builds", "bo", "probe.builder@example.com", "Ada"]) tones[handle] = avatarTone(handle);
await writeFile(new URL("tones.json", here), JSON.stringify(tones, null, 1) + "\n");
console.log("made", Object.keys(tones).length, "tones and two pictures");
