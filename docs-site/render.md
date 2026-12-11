---
tools: render_model, render_queue, light_model, animate_model, render_motion
panels: RenderDialog#render, RenderQueue#render-queue
ai: Photo-real renders, line art and comic looks, turntables, motion animations and building videos, the model's own lights, and the render queue. An assistant renders with render_model or render_motion (both jobs: follow them with job), queues pictures with render_queue, and places the model's lights with light_model.
rules:
  - A render answers with a job number; follow it with job.
  - Best is path traced on a graphics card: in the desktop app where the card traces rays, and in a browser on the card's WebGL2; a browser without a graphics card averages frames.
  - A model keeps at most 8 lights of its own, no more than 4 of them suns.
title: Render
nav: Render
description: A picture of the model worth keeping, a turntable, an animation of its motions or a video of it being built, in its own light.
---

Render makes a picture of the model worth keeping, a turntable, an animation of one of its motions, or a video of it being built. It is **Tools › Render…** ([[F9]]), or **Render** at the model's foot.

## Render a picture {#render}

![The Render workspace: at its head the kinds Picture, Turntable, Animation and Building, and Queue beside them; a draft of the car, big, on the left; on the right only the choices that change what the kind and the look make; Render at the foot.](/docs/img/render-dialog.webp "Tools › Render… (F9): what to make at the head; the draft on the left is what Render draws.")

1. Press [[F9]]. The quick draft on the left is drawn again whenever a choice changes, so what comes out is what you see. On a big model the first draft takes a few seconds while Render sets the model up: until it lands, the picture is the model as the studio shows it, from where the draft will look, and the line under it says **Setting up the model**.
2. Choose what to make at the head: **Picture**, **Turntable**, **Animation** or **Building**. The choices on the right are that kind's: a turntable's frames, a motion, a building video's length, and what a moving render is kept as, only where they apply. A look shows only what it uses: **Line art** and **Comic** are drawn in one frame, so Quality and Plastic go; **Plastic** is the Product look's; **Depth of field** and **Best's frames** are Best's.
3. Press **Render** at the foot, which says what it makes (**Render picture**), or [[Enter]]. The draft stays on the left, and each frame takes its place as it is drawn, so you see the picture sharpen. **Cancel** or [[Esc]] stops it.
4. Look at it. **Save** (**Download** in a browser) keeps it; change a choice and **Render** again to draw it anew. In the desktop app it goes into your Downloads folder, and never over an earlier one: with `pods_render.png` there, the next is `pods_render_2.png`, and it says the first is kept. A turntable, an animation and a building video are kept the same way.

<!-- covers
ui:photo-real render
lib:studio renderer
-->

### The Hero picture {#hero}

![The car as Render's Hero draws it: the Product look from three quarters, lit soft, on white paper, standing on a floor that faintly mirrors it.](/docs/img/render-hero.webp "Hero: one press to a picture worth posting.")

**Hero**, first among a picture's choices, is one press to a picture worth posting. It sets every choice below for it and draws it: **Best** in the **Product** look, from three quarters above as a box's front shows a set, through a 70 mm lens so a long model's near end is not drawn bigger than its far one, with room round the model (it fills about 70% of the picture), lit soft by the studio's key, fill and rim, standing on a floor that mirrors it and fades away. It is 4K in the desktop app and 1080p in a browser, where its frames are averaged and the finished picture is metered off itself, so its paper comes out as white as the desktop's. Beside it choose what is behind the model:

- **Light**: white paper, as a product photograph is taken on. Judged blind beside photographs of real sets, this is called a photograph more often than Best on white was.
- **Dark**: a dark backdrop with a pool of light under the model, the floor's reflection plain in it.
- **Clear**: nothing behind the model, its soft shadow kept, to put on a page of your own.

The choices it set stay yours to change before you press **Render picture** again. A Hero is the model's picture to share: Share uses it for the link's card until the model changes (see [Share](/docs/sharing)). On this computer's graphics card a Hero of the 797-part corner shop takes about 20 seconds at 1080p.

<!-- covers
ui:hero picture
-->

### The choices {#choices}

| Choice | What there is |
|---|---|
| Hero picture | **Hero**, one press that sets every choice for a picture worth posting and draws it, on **Light**, **Dark** or **Clear** ([above](#hero)) |
| Preset | Your choices kept by a name on this device: **Save…** names them, choosing the name puts them all back on any model, **Remove** forgets one |
| Quality | **Quick**, **Good**, or **Best** (below) |
| Look | **As in the window**, **Product**, **Line art** or **Comic** (below) |
| Size | 720p, 1080p, 4K, Square, or Custom |
| Background | White, Gradient, Grey, Dark, a Colour, or None (transparent); a contact shadow if you like; and what the model [stands on](#stage) |
| Lighting | Three lights, as in the window; a photographed studio, window light or daylight; **Dark**, only the [model's own lights](#lights); or [your own .hdr](#own-light). **Light from** turns it round. |
| Camera | Three-quarter like the box, the view you are looking at, front, side, back three-quarter, low looking up, from above, or a [view saved with the model](/docs/the-view#saved-views); and the **Lens**, 18 to 200 mm. The view you are looking at keeps its direction and fits the whole model to the picture's shape, so a tall phone's view still fills a wide picture; zoomed in on a detail, it keeps the detail. |
| Depth of field | Off, or f/16 to f/2, at Best |

### Best {#path-traced}

**Best** averages many frames for soft shadows, smooth edges, shading under every ledge and depth of field. **Best's frames** sets how many: **As this device does best** is 32 in a browser.

> [!NOTE]
> On a graphics card Best is path traced: light bounces off the floor and between the parts, and glass tints what is behind it, in 256 samples unless you set fewer. In a browser your own graphics card traces it: you see Best's frames averaged first, and the path traced picture takes their place only once it is cleaner, then keeps getting cleaner while you watch. The dialog says which one you are looking at. **Finish now** keeps whichever of the two is better at that moment. The first time, the browser readies the path tracer for your card, which can take a minute; the dialog says what it is waiting on. A browser without a graphics card, or one that would stop the page while it readied the tracer, averages frames, and the result says why.

<!-- covers
lib:path tracer
lib:path tracer in a browser
-->

### Product {#product-look}

**Product** draws the model as a set's box does: glossy plastic, rounded edges, clear parts you see through, a studio's light, every colour true. At Best it is finished as a camera finishes a photograph: white-balanced on the light where the model stands, with a camera's gentle tone curve. On white or paper it is exposed bright, as a product photograph on white is, so white parts are nearly as white as the paper, and a clear part's face mirrors the paper it faces where the picture shows it, as a photographed window does; on a table or a desk the light is kept as measured.

![The car rendered at Best in the Product look on white, path traced: glossy red and black plastic, clear windows, a soft shadow under it.](/docs/img/render-product.webp "Quality › Best, Look › Product: the car as a set's box shows it.")

> [!NOTE]
> Where Best is path traced, a tyre is drawn as the rubber it is: matte, with a broad, dim sheen where the plastic beside it shines. And no two parts are drawn quite alike, as in a real model: each part's colour is a hair off the next of its colour, each stud's logo is its own, and each part sits with the little play a real brick has. Each edge is rounded as a moulded part's is: never quite evenly along it, with a small nick here and there, so the thin line of light along it breaks as it does on a real brick. Only the picture changes, never the model, and the same model renders the same every time. Where Best averages frames, it raises the logo on every stud too, as the path tracer does.

<!-- covers
lib:product look
lib:no two parts alike
lib:moulded edges
lib:high-key exposure on white
-->

### New or played with {#plastic}

Under **Plastic**, **New** draws the parts straight from the box, and is what Render starts with. **Played with** draws a set that has been played with for years: whites and greys a little yellowed, each part its own amount, a little dust on the tops, finger marks where hands hold it, and each part seated its own way. It changes only the picture, at Best in the Product look, never the model. Where Best is not path traced, Best's own frames draw it too: the same yellowing, dust, finger marks, scuffs and seating, without the traced picture's reflections.

![The boat rendered at Best in the Product look with Plastic › Played with: its white hull a little yellowed, each part its own amount, dust on its tops, each part seated its own way.](/docs/img/render-played.webp "Plastic › Played with: the boat as a set played with for years.")

<!-- covers
ui:plastic new or played with
-->

### What it stands on {#stage}

![The Render dialog with On a wooden table chosen under Background: the draft shows the car on the table's colour; at Best in the Product look the wood's own grain is drawn and a light stands near the model.](/docs/img/render-stage.webp "Background › On a wooden table: at Best, in the Product look, the model stands on real wood.")

Under **Background**, the model can stand on something real rather than a studio's seamless paper: **Photographed on white**, **On paper**, **On a desk**, **On a wooden table**, **On a leather desk pad** or **On terrazzo**. Choosing one puts its colour on the backdrop, and you can change that colour after.

At Best, in the Product look, a staged picture is lit as a photograph is: by a soft light standing near the model rather than far away, so the side nearer it is lighter and the surface darkens away from it. The wood, the leather and the terrazzo show their own grain, the model's shadow falls on it, and past a table's far edge is the room, out of focus.

![The car rendered at Best in the Product look on a wooden table, path traced and lit by one small light behind it on the left: the light's sheen lies on the varnished wood behind the car, and its one shadow falls forward and to the right across the grain, sharp at the wheels and softer further out.](/docs/img/render-table.webp "On a wooden table at Best: one small light behind the model, as a photographer lights a set on a table, so it casts one shadow with a direction and an edge.")

On a desk, a table, a leather pad or terrazzo under the studio's light, the model is lit as a photographer lights a set on a table: by one small light standing behind it and to the left, whichever way you turn the camera. So it casts one shadow, forward into the picture and to the right, sharp where it meets the model and softer as it runs away. **Light from** turns that light round from there. With that light behind, the side you see is lit by the warm room and the table, so the white balance is taken from the light on the model itself, as a photographer balances on a grey card held where the set stands: white parts stay white rather than cream, and the table keeps its own colour. Under a photographed place's light, such as Daylight, the place's own light leads instead. On the seamless paper the studio's own lights are kept, and the paper is a product photograph's: white wherever nothing shades it, glossy enough to mirror the model faintly, and its shade under the model cool and tinted by the parts' colours.

Wherever Best is not path traced, a staged picture is drawn on the stage's colour alone.

<!-- covers
lib:staged product photographs
lib:a large source on a table
-->

### Your own light {#own-light}

Under **Lighting**, **Your own .hdr…** lights the model with a panorama of your own: a Radiance `.hdr`, as Poly Haven and most HDRI sites give them, twice as wide as it is tall. Or drop one on Render while it is open. It is listed under its name (**loft (yours)**) and lights the model as the photographed places do, its brightest light the key, until you close the app.

It is read on your device and never leaves it: nothing of it is sent anywhere, saved with the model or shared with it. Before anything reads it, it is checked: at most 32 MB and 4096 pixels across, a real Radiance header, and every row of its pictures whole. A file that is not one says why, and nothing changes.

<!-- covers
ui:your own hdr light
-->

### Line art and Comic {#line-art}

![The car drawn by the Line art look: black lines on white, thickest round the outline, the shading in halftone dots and its shadow on the floor in dots too.](/docs/img/render-line-art.webp "Look › Line art: the model inked, to print or colour in.")

**Line art** inks the model: black lines on white, thickest round the outline and thinnest round a stud or a print, with the shade in halftone dots. **Comic** puts the same lines and dots over each part's own colour. Both are sharp at any quality; with the background **None**, the drawing goes over anything.

<!-- covers
lib:line art and comic looks
-->

## Lights in the model {#lights}

![The Render dialog with Lighting set to Dark and one bulb added under Lights in the model: the draft shows the car lit by the bulb alone, and the bulb's strength, size, shadows and where it hangs are on the right.](/docs/img/render-lights.webp "Lights in the model, Add › Bulb, with Lighting on Dark.")

A model can keep up to eight lights of its own: a spot over a cockpit, a bulb in a lamp post, a low sun.

1. Select the parts to light, or nothing for the whole model.
2. Under **Lights in the model**, press **Add**: **Bulb**, **Spot**, **Sun** or **Light panel**. It is hung over them as a photographer first sets one.
3. Set its colour, **Strength**, a spot's **Cone**, its **Size** and **Shadows**. **From where I look** moves it to where the window's camera is, and **Over the selection** hangs it over other parts.

They are drawn in every render over the Lighting you chose, saved in the model's file, and shared with whoever builds it with you. With **Dark** they are all there is, with the plastics that glow: Trans Neon colours and Glow In Dark light the parts round them. Undo does not take back a light: **Remove** does.

<!-- covers
ui:lights in the model
-->

## Turntables and videos {#videos}

Further down are the choices for three more, made at the picture's quality, size, light and lens: choose one at the foot (or set one of its choices) and **Render** says it:

- **Turntable**: the model turning round once, in 24, 36, 48 or 72 frames. **Render turntable**.
- **Animation**: one of the model's [motions](/docs/joints-and-mechanisms#motions), or all of them in order, with the camera as you see it or framed on what moves; a motion with [camera keys](/docs/joints-and-mechanisms#motions) is filmed through them. **Render animation**.
- **Building**: the model going up step by step as the [timeline](/docs/instructions#timeline) shows it, the camera turning slowly round to end on your view; 10, 20, 30 or 60 seconds. **Render building**.

<!-- covers
ui:building video
-->

### Kept as WebP or GIF {#gif}

**Kept as** chooses the file: an animated **WebP**, small and in every colour, or a **GIF**, which plays anywhere, chats and mail included. A GIF has 256 colours, is at most 640 pixels across and is made to fit in 8 MB. The desktop app also keeps the frames, and an MP4 where ffmpeg is installed.

<!-- covers
ui:moving renders kept as a GIF
-->

## Render queue {#render-queue}

**Queue**, beside the kinds at Render's head, draws pictures one after another while you go on building, each with Render's choices; it shows how many are still to be drawn (**Queue · 2**). While it is the view, the foot's primary is **Add this view**, which queues the model as it is now, from where you look ([[Enter]] presses it). **Tools › Render queue…** ([[Shift+F9]]) opens Render on it.

- **Add each saved view** queues one from each [view saved with the model](/docs/the-view#saved-views), as **View › Viewpoint › Render each saved view** does. Under the queue, each view saved with the model has **Queue** and **Look from it** (which turns Render's camera to it); with none saved, it says where one is saved: **View › Viewpoint › Save this view…**.
- **Pause** and **Go on** hold the queue; **Stop** or **Remove** on a row takes it out, and **Clear finished** clears the done ones.

Each is saved as soon as it is drawn, as Render saves one. The status bar's **Cancel** stops the one being drawn and pauses the rest; closing Render, or [[Esc]], leaves the queue drawing.

<!-- covers
ui:render queue
-->
