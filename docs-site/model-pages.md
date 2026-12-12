---
panels: ShareView#viewer, BuildMode#build-it
ai: A shared model's page: its picture turning in 3D on its own, Make your own version (its one primary act: a copy in the studio, kept as it changes, shareable with no account), Build it (the steps played as a booklet, a step or a part at a time), moving its parts, pictures, likes, comments, builds, remixes, its Log of versions (work in progress marked) and its parts list to download; and With your Claude, beside Make your own version, a message for the person's own Claude that opens a copy (open_model link=) and changes it as asked, credited to the model when the copy is published.
rules:
  - Anyone can open a model's page with no account.
  - Its parts go on a BrickLink wanted list in one press (the list copied, BrickLink's upload page opened) or a Brick Owl wishlist; under More lists they download as a BrickLink XML, a Rebrickable CSV or a LEGO® Pick a Brick CSV; the model downloads as LDraw (.mpd).
title: A model's page
nav: A model's page
description: Look at a shared model in 3D, build it step by step or part by part, move it, and like, save, comment on or download it.
---

A shared model's page is where anyone, with no account, looks at it in 3D, builds it and takes its parts list to a shop. It is at `brickworks.diy/m/<id>`: press a card in [the gallery](/docs/gallery), or open a link someone sent you.

The page of a model in the gallery opens at once: a copy near you is kept for a few minutes, while its likes, builds, comments and what is yours on it are asked fresh at each visit. A model shared by link only, or out of the gallery, is never kept so. Unpublished, updated or deleted, the kept copies go at once.

<!-- covers
ui:shared model page and card
-->

![A model's page: the model's picture with View in 3D, its pictures and the tabs Overview, Comments, Parts, Builds and Remixes under it, and beside it its name and designer, Make your own version, Build it, the bar of Like, Save, Share and More, and its facts.](/docs/img/model-page.webp "A shared model's page.")

## Look at it in 3D {#viewer}

Once the page is in, its picture turns into the model in 3D by itself, once every part has come, turning slowly until you take hold of it; till then the page scrolls past it as ever, and its tools come up when you point at it or touch it. **View in 3D** on the picture does the same at once, and a press or a drag across it is yours: drag to turn it, zoom, or go full screen. With less motion asked for in your system's settings, saving data, a model of over 1,500 parts or a set, the picture stays until you press it. **Open in the studio** on the 3D view opens the studio's viewer (`/app?view=<id>`), with **Build it**, **Steps**, **Booklet** and **Parts list** on its bar; nothing there can change the model. The app's header stays over it, as over every part of the app: the Brickworks mark at the left, the way back to the home page, and **Menu** and **Account** at the right; Build it and the viewer's own bar sit under it.

Open in the studio, on the 3D view or beside it, and Build it each start the app with the whole model already on it. The app's loading screen stays up until it is: it says how many of the model's parts are still coming (*Fetching the model's parts: 25 of 38*), then *Opening the model…*, and lifts on the model framed, every part in place.

<!-- covers
ui:shared model viewer
-->

### In your room {#in-your-room}

On a phone or a tablet, **In your room** on the picture's foot puts the model in your room at its real size, through the camera (AR Quick Look on an iPhone or iPad, the browser's own AR on Android). **Place it in your room**, set it on the floor or a table, and pinch to change its size. A model over 32 MB as a 3D model is too big for a phone, and the page says so.

<!-- covers
ui:the model in your room
-->

### Build it {#build-it}

**Build it** plays the steps as a booklet does, the new parts shown going on.

1. Press **Build it** beside the picture; **Start** on the cover begins.
2. **Next** and **Back** turn the pages, as do the arrow keys, Space, or a swipe across the top or bottom bar; [[Home]] goes to the cover, [[End]] to the last page, a tap on the progress bar to that step.
3. **Whole step**, where you start, shows each step as the booklet does. **One part** shows the next part alone in its colours, the rest faded, with *3 of 8 in this step* under its picture: Next puts that part down, Back takes it off, and the last part's Next goes on to the next step. The choice is kept on that device.
4. **Finish** on the last page, or **Close**.

Your hands stay on the bricks. Each step is read aloud as it comes up, in the app's language: *Step 3 of 12. 3 parts. 2 Brick 2 by 4, Red. 1 Plate 1 by 2, Black.* A tap on a part's picture ticks it off as found, and the next one still to find has a blue ring on the card and a blue line round where it goes on the model. A tap anywhere on the model goes to the next step, and a drag only turns it. The speaker beside the comments turns the voice off and on, and that device remembers it. The voice is the browser's, or your computer's own on the desktop app. Where no voice is installed there is no speaker, and Build it is the same apart from that.

![Build along: a step of the sports car with its first part ticked off on the card with a green check, the next part ringed in blue on the card and outlined in blue on the model where it goes, and the speaker beside Comment.](/docs/img/build-along.webp "Build it, the first part found and the next lit.")

A step whose parts go on from below is shown turned over, as its booklet page is. A comment's step pill opens Build it at that step (`/app?view=<id>&step=<n>`).

![Build it a part at a time: the model built so far, faded, with the next part outlined in its colours, and under it the part's picture with 3 of 8 in this step, its name, One part chosen over Whole step, and Back and Next.](/docs/img/build-it.webp "Build it, One part.")

<!-- covers
ui:build it step player
ui:build along
ui:open a shared model at a step
-->

### Show your build {#show-your-build}

Built it in real bricks? Show it, right where the build ends.

1. On the last step, a card under the top bar says how many people have built the model, with **Show your build**. The viewer's timeline shows it too when you step onto its last step, and so does the viewer after **Finish**.
2. Press **Show your build**. On a phone the camera opens; on a computer, choose a photo. It comes back on the card the right way up.
3. Say something about it if you like, then **Post**. The card says **Posted: on the model's page**, a link to your photo there. It leads the model's **Builds** strip and the gallery's [Builds](/docs/gallery#builds) tab, and the model's designer is told in their [notifications](/docs/profiles#notifications).

Building needs no account; posting does. Not signed in, **Post** asks you to sign in there and then, over the step you are on, and brings you back to it with your photo still chosen, ready to post. **Not now** goes back without signing in. Photos are for accounts of people 13 and over, at most three of yours on a model. What the camera wrote into the photo (where and when it was taken, the phone) is taken out before anyone sees it, as for a photo added on the model's page. On your own model the card says **Add a photo of your build**: it goes with your own pictures of it.

![The last step of Build it: under the top bar, a card saying 14 people have built it, with Show your build beside it, the model at its last step below with that step's two red tiles outlined, its parts, and Back and Finish at the bottom.](/docs/img/show-your-build.webp "Show your build, on the last step.")

<!-- covers
ui:show your build
-->

### Where does this part go? {#where-does-this-go}

Holding a part and can't find its step? Press **Where does this go?** (the camera beside the step's words) and take a photo of it, or choose a picture on a computer.

1. The first time, Build it says where the photo goes: to Brickognize, a service that recognises parts. Only the photo is sent, never the model, and nothing goes until you choose one. Agreeing here or in the parts browser counts for both.
2. Build it goes to the first step you haven't built yet that uses that part, with the part's place outlined. Building **One part** at a time, it goes to that part itself.
3. A card under the top bar names the part and its colour. If the part goes in more than one step, it says how many and lists them, each a button. **Not it?** offers Brickognize's other guesses, and **Back to step N** takes you back to where you were.

If every step that uses the part is already built, it says so: the part may be a spare, since sets come with a few. An assistant can do the same with `edit_steps` and a photo (see [edit_steps](/docs/mcp-tools#edit_steps)).

<!-- covers
ui:where does this part go
-->

### Build together {#build-together}

**Build together** on the viewer's bar shares the model out among up to four people, each on their own phone: see [Build a shared model together](/docs/build-together#party).

### Play with it {#play}

A model with something that moves says so (*Moves: steering, boom*): drag a part that moves and it moves on its real joints; **Reset** puts it back. Its own motions are buttons to play.

<!-- covers
ui:play in a shared model
-->

A link the Share panel's **Opens** wrote (`?motion=lift-the-boom`, or `?motion=boom`) opens it playing that motion there and back until you press its button, or once with **Reduce motion** on.

<!-- covers
ui:a link that opens playing
-->

## Pictures and tabs {#tabs}

Under the picture is a strip: the published picture, its designer's photos (**Add a picture**, up to three) and photos of real builds people sent; choose one to see it large. Then the tabs: **Overview** (what its designer wrote, its tags, its licence and the public lists it is in), **Comments**, **Parts**, **Builds**, **Remixes**, and **Log** once it has [more than one version](/docs/sharing#versions) or is [work in progress](/docs/sharing#progress), each with its count. Only the tab you choose shows, and each has its own address, so a link to `/m/<id>#comments` opens on its comments and Back goes to the tab before. The arrow keys move between them. An empty tab says so in a line, with the way to be the first.

<!-- covers
ui:model page pictures and tabs
ui:an object's page and its tabs
-->

## The Log {#log}

The **Log** is every version its designer published, the newest first. Each has its picture, the day it was published, what changed from the one before (*8 parts added in step 21*) and what its designer wrote with it, and opens that version at its own address, `/m/<id>/v/<n>`. Above them is what changed in the version you are looking at, part by part.

A model still being built is marked **Work in progress** at the top of its page and in its Log, each version shared so marked too. Its designer sees **Mark it finished** there: the newest version becomes the finished one, marked **Finished**, said in its Talk thread and to their followers, and the model then ranks in the gallery as any other ([Share progress](/docs/sharing#progress)).

![A model's Log while it is being built: the Work in progress mark and what it means, what changed in version 3 and its note, then every version newest first, each with its picture, its date, what changed and its note, versions marked Work in progress.](/docs/img/model-log.webp "The Log of a model shared as work in progress.")

<!-- covers
ui:a model's log
-->

## The buttons {#actions}

- **Make your own version**, the page's yellow button: [a copy in your own models](#open), to change, keep and share as yours, with no account. Beside it, quieter, **Build it** and **Step by step in 3D** (its steps on a page of their own). With the assistant on, **More** also has **Change it with your Claude** ([below](#with-your-claude)).
- **Like**, and **Save** (into Saved at a tap, or by its arrow into any of [your lists](/docs/lists#save-card): the same control a card has). Each signs you in on the way if it must.
- **Share**: **Copy link**; **Post it to** Reddit, Bluesky, Pinterest, X, Facebook or Email, each in a new tab; and **Embed it in a page**, whose **Copy code** puts the model's picture and name, with View in 3D and Build it, in a page of your own (`/m/<id>/embed`). Pasted into a blog, Notion or a forum that reads oEmbed, the bare link becomes that embed by itself. Where the device has a share sheet of its own (a phone, a tablet, some computers), **More ways to share** opens it with the link, for messages and the apps you have.
- **Built** says you built it, with a photo if you like; what the camera wrote into it is taken out first. Building it with [Build it](#build-it), its last step offers the same photo where you finish ([Show your build](#show-your-build)).
- **More** has **Report it** and **Takedown requests**; on your own model, **Turn comments off** instead, and, for a model made with the assistant or Brickify, **Say it was made with the assistant** (or **with Brickify**): nothing on the site says how a model was made until you choose to, and **Stop saying it was made with the assistant** takes it back. Its page then says **With the assistant** among its facts, and the gallery's **Made: With the assistant** lists it.
- **I built it: add a photo**, on the **Builds** tab, says you built it, with a photo if you like; what the camera wrote into it is taken out first. Building it with [Build it](#build-it), its last step offers the same photo where you finish ([Show your build](#show-your-build)).
- **More** has **Download** (the model as LDraw, `/m/<id>.mpd`), **Report it** and **Takedown requests**; on your own model, **Turn comments off** instead.
- On your own model, **Enter this month's challenge** ([the challenge](/docs/challenges#enter)).

![The Share sheet of a model's page: its link with Copy link, Post it to Reddit, Bluesky, Pinterest, X, Facebook and Email, and Embed it in a page with Copy code.](/docs/img/model-share.webp "Share, on a model's page.")

<!-- covers
ui:model page action bar
ui:the embed in 3D
lib:real builds: finishes counted and photos of builds
lib:a build photo made safe
ui:enter this month's challenge
-->

## Change it with your Claude {#with-your-claude}

Your own Claude can open a copy of any model here and change it as you ask, through the [Brickworks connector](/docs/connector).

The assistant is off until you turn it on, and nothing of AI shows on a model's page while it is off. To turn it on, tick **Show the assistant** under **Assistant** in [your settings](/settings#claude-part); it is kept in this browser, for the site and the studio alike.

1. Open **More** (**…**) and press **Change it with your Claude**.
2. Under **What should it change?** say what you want, or leave it empty and Claude asks you: *make the roof dark blue*, *add a flag on top*, *put it on a stand with a nameplate*. It takes 500 characters.
3. Press **Copy for Claude** and paste the message into a new chat with your Claude. On a phone, **Share to Claude** hands it to the Claude app. The message names the model's link and the one call that opens it, `open_model link=<id>`.
4. Claude opens a copy in your models, changes it and shows you; the shared model stays as it was. Publish the copy (**File › Share…**) and its page says **Remixed from** this model, and which version it was copied from.

No connector yet? **Connect Claude** goes to [Connect your AI](/docs/connect#with-your-claude), and your message waits at the top of that page, to copy once Claude is connected.

![A model's page with the assistant turned on in Settings: Make your own version, Build it and Step by step in 3D, and under them Change it with your Claude, opened from More: What should it change? with Make the roof dark blue typed, Copy for Claude, and No connector yet? Connect Claude.](/docs/img/model-claude.webp "With your Claude, on a model's page.")

<!-- covers
ui:change a model with your Claude
-->

## Make your own version: a copy to change {#open}

**Make your own version** opens the studio with this model on the baseplate, never the example car, with no account needed. While the studio starts, its loading screen shows the model's picture and says *Making your own version of “My first house”…* (*Opening “My first house, my version”…* when it is your version again). The copy is saved in your models as yours, *My first house, my version* for a model called My first house (in your language: *meine Version*, *ma version*, *mi versión*), credited to this page (its page says *Remixed from* once you [share it](/docs/sharing#remix)), and framed whole. Change it and stop for a moment, and the change is kept in the copy, as Brickworks keeps a build of your own: no Save to press. Signed out, it is kept on this device; [sign in](/docs/sign-in) later and it goes to your account with the rest of your models, to open on any device from **File › Open**. **Share** then gives it a link of its own, with no account. The page you came from stays as it was.

The first time, three things to do with it are offered: **Recolour a part** takes the Paint tool, so a colour and then a part paints it; **Add a part** opens the parts with their search ready; **Build it** plays the timeline from the first step. On a computer they are a bar at the top of the model's view, under the tool bar, each with its tool's picture; on a phone, a line above the model. Your first change, [[Esc]] or **×** puts it away, and it is not offered again.

When the link was sent to you (a model shared by link, not one in the gallery), the same bar comes back once your first change is kept: *Your version of “My first house”*, with **Send it back**, the one yellow button while it shows (**Share** at the top steps back to plain until the bar goes). One press gives your version a link of its own, with no account, and sends it: on a phone your phone's own share sheet opens with the link, so the chat it came from is a tap away; on a computer the link is copied, to paste where you talk. The bar then shows the link, with **Send** (or **Copy link**) to send it again. **×** puts it away.

This browser remembers the copies it made. Back on the same page, a minute or a month later, its yellow button is **Open your version**, with *Your version* and your copy's name above it, and it opens the copy you changed, never another one. On the page of a model you shared from this browser, it says *Yours*, with **Open in the studio**, which opens your own model, and **Share it**, which opens the page's Share.

<!-- covers
ui:open in brickworks for a stranger
ui:a copy's first acts
-->

## Comments {#comments}

Comments are newest first, each with **Reply**. A comment can name a step, and its pill opens Build it there. People 13 and over can comment; a model's designer can turn comments off. The box works as [everywhere on Brickworks](/docs/gallery#composer): [[Ctrl]]+[[Enter]] or **Post** posts, [[Enter]] is a new line, [[Esc]] closes a reply's box, and signed out, **Post** signs you in and then posts what you wrote. With no profile yet, **Post** first asks for [a name](/docs/profiles#name-first). The designer can answer a comment from [Notifications](/docs/profiles#reply) too. A model's newest two comments also show under it in the [home page's feed](/docs/gallery#home), where you can comment without opening its page.

### Mention someone {#mentions}

Type **@** and the people on the page are offered, its designer first; keep typing to narrow it, and [[Enter]], [[Tab]] or a click puts one in. Any public `@handle` works typed in full. Each person named becomes a link and hears of it in their [notifications](/docs/profiles#notifications): up to three a comment, once each, however often it is edited.

### On a part {#on-a-part}

In the page's 3D view, or in the app's viewer of a shared model, right-click a part, or touch and hold it, and choose **Comment on this part**. With the keyboard, turn the model until the part is in the middle and press [[Shift+F10]] or the menu key. Your comment then starts "On the 2 × 4 brick" (choose **Cancel** to comment on the whole model instead) and keeps the part: its number, its colour, where it stands and its line in the file.

![The Comments of a model's page: Jon Reyes's comment on the whole model, then Ivy Hart's on the 2 × 4 brick, step 12, with its pin's number, and under them Resolved (1), its one resolved comment folded away.](/docs/img/comments-on-parts.webp "Comments on parts, on a model's page.")

Each one shows in 3D as a small numbered dot on its part, and its comment says where: "on the 2×4 brick, step 12". Press that line to turn the view to the part. On a newer version, the dot stays on the same part. A part that moved up to 20 LDU since is followed, marked *moved since*. A part that was taken off, recoloured or swapped gets no dot, and its comment names the version it was made on ("on version 1"), so a comment is never shown on a part it was not about.

When the model's designer opens it in the app, the bell's list says how many comments on parts are still open. **Show** on that line lists them in the tool column, and choosing one lights its part and frames it. **Resolve** marks one done: on the page it folds away under **Resolved**, and **Open it again** brings it back. A comment on a part notifies its designer like any comment, saying it is "on a part".

<!-- covers
ui:comment threads on a model page
ui:comments on a step
lib:comments on a shared model
lib:replies to a comment
lib:mentions in comments
ui:comment on a part in 3D
lib:comments pinned to parts
ui:comments on parts in the studio
-->

## Parts and download {#parts}

The **Parts** tab lists every part by **Colour** or by **Kind**, and buys them in one press, with no account. **Add to a BrickLink wanted list** copies the model's wanted list and opens BrickLink's upload page in a new tab: choose **Upload BrickLink XML format**, paste, and **Proceed**. **Brick Owl wishlist** downloads the same list and opens your Brick Owl wishlists: **Import**, and choose the file. The line under the buttons says what was done; where your browser keeps the new tab from opening it offers BrickLink's page as a link, and where it will not copy, it shows the list for you to copy. **More lists** has each shop's file: **BrickLink XML** (`/m/<id>/parts.xml`), **Rebrickable CSV** (`/m/<id>/parts.csv`) and **LEGO® Pick a Brick CSV**, with what the Pick a Brick list leaves off. A set's page buys its parts the same way.

### What you're missing {#missing}

Signed in with [your collection](/docs/collection), the page says under **Build it** how much of the model you own: *You have 87% of its parts (97% in any colour) · Missing 14 parts*, or *✓ You have every part*. *In any colour* counts a part you have in another colour too, for a model you would build in your own colours. The minifigures that came in your sets are not counted yet (Brickworks has no list of what each is made of), so a figure's parts can be among the missing. **Missing 14 parts** opens the Parts tab with **Missing** chosen, its shops' lists of just those parts.

The tab says how much of the model [your collection](/docs/collection) holds, counted as the gallery's cards count it: *You have 138 of its 187 parts (73%): 49 missing, in 19 lots.* Under it, **All**, **Missing** and **Have all** show every lot, only the lots you are short of (each with how many more you need and how many you have), or the lots you have every one of. With **Missing** chosen, **Add to a BrickLink wanted list**, **Brick Owl wishlist** and the files under **More lists** are of just the missing parts. When you have every part it says *Have all 187 of its parts.*

Parts nobody owns on their own (stickers, parts made for the model) are not counted, and the Pick a Brick list leaves off a part with no LEGO® element number known; the tab says how many of each. The element numbers come from Rebrickable's list of LEGO® elements; whether Pick a Brick has each one in stock today, its own upload tells you.

![A model's Parts tab, signed in with a collection: You have 138 of its 187 parts (73%): 49 missing, in 19 lots; All, Missing and Have all, Missing chosen; Add to a BrickLink wanted list, Brick Owl wishlist, and More lists open on the three shops' files of just those; and the lots short, each with how many more.](/docs/img/parts-missing.webp "What you're missing, on a model's Parts tab.")

![What you're missing on a phone: how much of the model you have, All, Missing and Have all, Add to a BrickLink wanted list and Brick Owl wishlist, More lists open on the three shops' lists of the missing parts, and the first lots short.](/docs/img/parts-missing-phone.webp "What you're missing, on a phone.")

<!-- covers
ui:a model's parts and its download
-->

## What it is based on {#based-on}

Under its name a page credits what the model came from: a **remix** names the model it was copied from. On your own model's page, **Say what it is based on** adds up to three: **An alternate build of a set** (by its number, such as `6080-1`), **Changed from** or **Inspired by** a set or work elsewhere (its `https://` address and title, and its author and licence if known). Each set's page lists the models based on it. **Change what it is based on** changes or removes them.

### Built from a set {#built-from-a-set}

When a model is published, Brickworks counts it against every set Rebrickable lists, by the rules [your collection](/docs/collection) is counted by: another mould of a part counts as the part, colours are matched as the shops name them, and stickers and parts made for one model are left out. Under its name its page then says what it found:

- one set holds every part: *An alternate build of 31009 Small Cottage: every part from the set*;
- no one set does, but a few together do (the fewest, up to five): *An alternate build of 42115 and 42054*;
- one set holds 80% or more of it: *97% from 31009*.

Each set's name opens its page, where the model is listed under **Built from this set**. A model of the set itself (LDraw's model of 6080 King's Castle, say, opened from the set's page with [Make your own version](/docs/ldraw-library#every-set)) is that set's own model, not another build of it: it says *A version of LEGO® set 6080 King's Castle*, and the set's page lists it under **Versions of this set**. When its designer said it is an alternate build of a set and the set lacks some of its parts, the designer's own page says so after it, *(uses 6 parts not in the set)*; nobody else is shown that.

![A model's page, its picture beside its name and designer, and under the picture: An alternate build of 910008 Modular Construction Site, 9764 Power Puzzle Challenge Kit and 11032 Creative Color Fun, each set a link to its page.](/docs/img/model-alt-build.webp "Built from three sets, as counted when it was published.")

<!-- covers
lib:what a model is based on
lib:alternate builds counted
-->

## What a remix changed {#remix-changes}

A remix's page says what it changed from the model it was copied from, under its credit: *What it changed from version 1: 42 parts added, 8 taken away, 3 recoloured, 5 moved*. It is counted once, when the remix is shared, against the version it was copied from, by the same rules as the app's [Compare](/docs/saving-and-files#compare): a part moved or turned counts as moved, one painted where it stands as recoloured, and one both moved and painted as one taken away and one added. The version is a link to that version's page.

![A remix's credit, Remixed from Sports car and its driver, and under it what it changed from version 1, with See what changed in 3D.](/docs/img/remix-line.webp "What a remix changed, under its credit.")

**See what changed in 3D** opens the 3D view with **What changed** on: the parts it added, moved or recoloured in their own colours, every other part faded, and the parts it took away drawn as faint red ghosts where they were; a line over the view counts them. **What changed** on the view's bar turns it off and on again; it is off when the view is opened by **View in 3D**. It works the same on a phone.

### The Remixes tab {#remix-tree}

A model's **Remixes** tab draws where it came from and what was made from it as a tree: up to the first model of the line, then the model itself (marked *This model*), then its remixes, their remixes and theirs, three levels down. Each card says what it is a remix of, and of what that was a remix, and what it changed: *A remix of Harbour by Ann, itself a remix of Lighthouse: 4 parts added, 2 recoloured*. A model shared only by its link is not named, and remixes not in the gallery are counted under the tree.

![A model's Remixes tab as a tree: the model, marked This model, and its remixes under it, each with its picture, name, maker and what it changed.](/docs/img/remix-tree.webp "The Remixes tab: the model and what was made from it.")

<!-- covers
lib:what a remix changed
ui:what a remix changed and the remix tree
-->

## More by and similar {#more}

At the foot: **More by** its designer, by Top builds, and **Similar models**, by kind and shared tags.

<!-- covers
lib:more by and similar models
-->

## Report it {#report}

**Report it** (under **More** on a model, a profile or a list) tells Brickworks something should not be there; a copyright or trademark claim goes to [takedown requests](/takedown).

<!-- covers
ui:report it
ui:takedown page
-->
