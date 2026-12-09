---
ai: The gallery keeps a builder's collection, as Brickset does, in one tap. Every set card and every minifigure card has I have it (then − n + for how many) and Want; the gallery's Minifigures tab (/minifigures) lists every LEGO® minifigure (Rebrickable's catalogue, fig-000123 numbers), searched as typed by name, theme, year, number or "4 parts", 48 a page; each has a page at /library/fig/<number> with the sets it comes in. What is had is My collection itself (api/collection.js op own; a minifigure kept as {"set": "fig-000123", "fig": true, "name"}), so the app's File › My collection… lists it and the other way round; a minifigure wanted is on the person's wishlist. The profile's Collection tab adds it up (sets, parts, minifigures, themes, wanted), by theme, with I have / I want, a search and What can I build?.
rules:
  - I have it and Want need an account; signed out, they ask to sign in once and then do what was pressed.
  - A minifigure's picture is Rebrickable's, served from Brickworks; a visitor's browser never asks Rebrickable.
  - The Collection tab is its owner's alone unless they tick Show it on your profile.
title: Your sets and minifigures
nav: Sets and minifigures
description: Browse every LEGO® set and minifigure in the gallery, search them as you type, and keep the ones you have and want in a tap; your profile's Collection tab adds it up, the same collection as the app's.
---

The gallery is where you keep your collection. Every LEGO® set and minifigure has a card with **I have it** and **Want**, one tap each, and your profile's **Collection** tab adds it all up. It is the app's [My collection](/docs/collection), the same list: a set or minifigure you add on the site is in the app at once, and the other way round.


## Browse and search {#browse}

The gallery has a tab for **Sets** and one for **Minifigures** (`/library`, `/minifigures`). Type in the gallery's search and the cards narrow as you type:

- a name, or part of one, misspelt or run together (*luke*, *skywalkr*, *clonetrooper*);
- a theme (*star wars*, *ninjago*) or a year (*2019*);
- a number: a set's (*10497*, *10497-1*) or a minifigure's (*fig-000144*);
- a size: *4 parts* keeps the minifigures of four parts.

The themes under the search are pills: press one to keep to it. **Filters** has the order (best match, newest, oldest, in the most sets, by name) and the decade. The address keeps what you asked, to reload or send. The header's search, on every page, finds minifigures too, beside models, builders, sets, Talk and these docs.

A minifigure's page (`/library/fig/fig-000144`) has its picture, its full name, its theme and year, its parts, and every set it comes in, each a link to that set's page.

## I have it, Want {#have}

1. On any set's or minifigure's card, press **I have it**. It turns into **− 1 +** at once, and a note at the foot of the page says so, with **Undo**.
2. Press **+** for another copy, **−** for one fewer; at 1, **−** takes it out (with **Undo**).
3. Press **Want** to put it on your wishlist; press it again to take it off.

On a set's card, **⋯** is [your lists](/docs/lists#your-lists). On a phone the words go and the icons stay, each named for a screen reader (*I have Luke Skywalker*, *I want Luke Skywalker*).

Signed out, **I have it** and **Want** ask you to sign in (a code by email, no password) and then do what you pressed.


A minifigure you have is kept as one of your collection's minifigures, by its catalogue number and name: the app lists it under **File › My collection…**. One that came from a photo or a BrickLink file, by BrickLink's number, is listed too.

## Your Collection tab {#tab}

Your profile's **Collection** tab (`/profile?tab=sets`) is everything you have and want:

- what it adds up to: sets (every copy), parts, minifigures (those you have and those in your sets), themes, and how many you want;
- **What can I build?**: the [gallery by how much of it you own](/docs/gallery#shelves), every part yours first;
- **I have** and **I want**, and a search that narrows them as you type;
- your sets and minifigures by theme, the theme you have most of first, each card with the same **I have it** and **Want**; **Show all** opens a theme of more than eight.

It is yours alone until you tick **Show it on your profile**: then your profile's **Sets** tab shows your sets to anyone.


<!-- covers
ui:the gallery's minifigures
ui:i have it and want on a card
ui:a minifigure's page
ui:your collection tab
api:/api/share?op=figs
api:/api/people?op=my_collection
-->
