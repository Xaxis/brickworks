---
tools: edit_booklet, booklet_page, page_setup
panels: PageEditor#lay-out, PageSetupDialog#page-setup
ai: How each step of the booklet is printed (its view, size and page, its parts box and callout, pulled-out parts, colour and 1:1 guides), the booklet's paper, cover, header, footer and colours, and pages laid out by hand. An assistant sets a step's page with edit_booklet, the page setup and its styles with page_setup, and sees a page as Instructions draws it, and as its PDF prints it, with booklet_page.
rules:
  - Each line of the cover, the header and the footer holds 120 letters; longer is cut.
  - A style kept by name carries the look to another model, never its title or the line under it.
title: Booklet layout
nav: Booklet layout
description: Print a step from another side or on a page of its own, set the paper, the cover and the colours, and lay a page out by hand.
---

Brickworks lays the [booklet](/docs/instructions#booklet) out for you. Here is how to make it yours: a step from another side or on a page of its own, your own paper, cover and colours, or a page laid out by hand. All of it is saved with the model, each change one Undo.

## Change how a step is printed {#booklet-by-hand}

![The Booklet workspace at step 3: the sides folded to their rails, the page big in the middle with the timeline under it; beside it the Booklet's panel, This step and Page setup at its head, the step's View, Page, Show and Lay out this page…, and Save as PDF and Print at its foot.](/docs/img/booklet-panel.webp "Booklet on the tool bar: how each step prints.")

Press **Booklet** on the tool bar (**Build › Booklet page › Booklet tools**). The window becomes the booklet's workspace: the parts and the inspector fold to their rails, the page the timeline's step is on takes the model's place, big in the middle, as it prints, with the step's picture, its parts list and its callout, and the [timeline](/docs/instructions#timeline) is under it. Each step's box shows the step's picture from the Steps list as soon as the page is laid out, and the booklet's own picture takes its place a moment later. The Booklet's panel is beside it, with **This step** and **Page setup** at its head. It works on that step: go to a step with the timeline's **Back** and **Next** ([[Left]], [[Right]]) or a click on it, and the page follows; change how the step prints and the page shows it. Click the page to lay it out by hand ([below](#lay-out)). On **This step**, its tools, each a picture over its word, are in three groups:

- **View**: **Turn left**, **Turn right** (45°), **Higher**, **Lower** (15°), **Zoom in** and **Zoom out** change the step's picture; **This view** draws it from where the window looks now, and **Usual view** puts the booklet's angle back.
- **Page**: **Bigger** and **Smaller** draw the step larger or smaller on its page; **New page** starts a page with the step, and **Alone** gives it a page of its own. **Steps on a page** puts at most 1, 2 or 4 on a page.
- **Show**: **Parts list** shows or leaves off the step's box of parts. **Callout** builds the sub-assembly the step puts on in a box beside it, or on pages of its own. **Outline new** outlines every step's new parts in orange.

Under them, **Lay out this page…** lays the step's page out by hand ([below](#lay-out)).

At the top is the step's name, and **Name…** to give it one, with a line under it saying how the step is set. At the panel's foot, always in view, are **Print** and **Save as PDF** ([printing](/docs/instructions#booklet)), and **More** for its pages as pictures, a web page, or the booklet in a tab of its own. Press a tool again to put it back. Every one is also in **Build › Booklet page**, the view's under **Step's view**, and in **Search commands** ([[Ctrl+K]]). **Booklet** again, or the panel's ×, puts it away, brings the model back and opens the sides you had open; the timeline goes back to the step it was on, or shuts with the whole model showing if the Booklet opened it.

<!-- covers
ui:the booklet by hand
-->

## Guides and pulled-out parts {#booklet-extras}

On **Build › Booklet page**, for the step the timeline is on:

- **Pull out the selected parts** draws them 2 studs out along the way they go in, with a red arrow pointing back in; with nothing selected, all of the step's new parts.
- **Colour guide** lists the step's colours under its number.
- **1:1 guide** draws the selected parts at their real size, to lay a part on the page and check it; it prints true at 100% scale. The booklet gives one to each length of Technic axle or straight beam the first time it is used, and on such a step **1:1 guide** takes it away.
- **Sub-model preview** shows a sub-assembly built on pages of its own finished, on the first of them.

Press one again to put the step back as it was.

<!-- covers
ui:the booklet's Studio extras
ui:what is set in the booklet kept over an open
-->

## Paper, margins and colour {#page-setup}

![Page setup in the Booklet's panel, on its Page tab, beside the page it changes: the paper and which way up, the margins in mm, the page colour as a swatch, a picture behind every page, and a header and footer; under the tabs, a style to choose or save.](/docs/img/booklet-page-setup.webp "The Booklet's Page setup (Build › Booklet page › Page setup…, Ctrl+Shift+B).")

**Page setup** at the head of the Booklet's panel, or **Build › Booklet page › Page setup…** ([[Ctrl+Shift+B]]), shows the booklet's page setup beside the page, so each change is seen on the page as you make it, one Undo each. On a phone it is a sheet with **Cancel**, which takes back what you changed since it opened, and **Done**. It has three tabs. On **Page**:

- **Paper**: the booklet's own (269 x 199 mm), A4, US Letter or A5, and **Orientation**, landscape or portrait. The booklet is laid out again on it.
- **Margins**, 5 to 30 mm.
- **Page colour**, or a **Picture behind** every page.
- **Header** and **Footer**: a line of your own words at the head of every page but the cover, and at the foot of every page, such as a copyright line or your name.

<!-- covers
ui:the booklet's page setup
-->

## The cover and the steps' colours {#booklet-look}

On the **Cover** tab:

- **Title**, across the top: the model's name, unless you type another.
- **Under the title**, a smaller line.
- **Picture**: **Choose…** a picture of your own, shown whole, or **The model** to draw the finished model again.
- **Line**, your words over the count of pieces.

On the **Steps** tab: the **Step numbers**' height (4 to 20 mm) and **Number colour**, the size of **Parts pictures**, the parts box's **frame**, **fill** and **corners** (0 for square), and the **New parts outline** colour. **Usual colours** puts the booklet's own back.

Each line of words holds 120 letters; longer is cut, and Brickworks says so.

**Use it on another model:** type a name under the tabs and press **Save style**, then on the other model choose it under **Style**. A style never carries the title or the line under it.

**Use it on every booklet:** choose the style under **New booklets**. Every model whose page you have never set up is then laid out on it, its PDF and its seller's pack too, with nothing to choose for each one; change anything in its Page setup and the model keeps the style with your change, one Undo. The choice is kept on this computer or in this browser, not in a model, so it changes no model you share. Choose **The booklet's own page** to stop.

> [!NOTE]
> The desktop app up to 0.19.0 leaves the page setup out when it saves a model: save such a model on the web.

<!-- covers
ui:the booklet's own cover and colours
-->

## Lay a page out by hand {#lay-out}

![Lay out the page, on page 2 of the car's booklet: its two steps, each with its picture, parts box and number in a dashed box to drag; rulers along the top and left; and along the top Add words, Add a picture, Draw an arrow, Turn and Opacity, Put back, Apply to later pages and Done.](/docs/img/booklet-lay-out.webp "Lay out this page… in the Booklet's panel.")

**Lay out…** in the Booklet's panel (**Build › Booklet page › Lay out the page…**) puts the step's page in your hands:

1. Drag the step's picture, parts list, callout and number where they go, and a corner to size each.
2. **Add words**, **Add a picture…** or **Draw an arrow**. Drag the dot in the middle of an arrow's stretch to bend it there; double-click a bend to take it out.
3. Turn words or a picture by the knob above them (it settles on every 15°) or in **Turn**; **Opacity** fades them.
4. Drag a guide out of a ruler: what you drag near it lands on it. Guides are never printed.
5. **Done** goes back to the model. **Put back** returns the selected item to where the booklet had it, and **Previous page** and **Next page** turn a callout's own pages.

When one page is right, **Apply to later pages** gives every later page with as many steps the same layout, in one Undo. Set **Per page** first, so the pages have the same number of steps. The PDF and PNG pages print each turn, fade and bend as the page shows it.

<!-- covers
ui:the booklet page by hand
-->

Your AI can set all of this over the connector: `edit_booklet`, `page_setup` and `booklet_page` in [the tool reference](/docs/mcp-tools).
