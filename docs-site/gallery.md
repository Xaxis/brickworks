---
tools: gallery
ai: brickworks.diy/gallery holds the models people built and shared, searchable by words, kind, size, how it was made (by hand or with the assistant), instructions, Technic, Tested and the parts a person owns. An assistant searches it and reads a model as a reference with gallery, and opens a copy with open_model link=.
rules:
  - A gallery model carries its credit and licence; say them when it is used as a reference.
title: The gallery
nav: The gallery
description: Find a model to look at or build, by Top builds, what is new, who you follow, its kind, its size and the parts you own.
---

The gallery is where you find a model to look at or build: everything people built in Brickworks and shared, with its steps. It is at [brickworks.diy/gallery](/gallery), **Gallery** first at the top of every page of the site, beside **Challenges** and **Docs**. Anyone can browse it, with no account.

<!-- covers
ui:gallery page
api:GET/POST /api/share
lib:directory
-->

![The gallery's front on a computer: the heading, search and tabs, then the Week's pick across the page, its picture large beside its name, why it is picked, Build it and Open in the studio, and under it the cards four to a row, each with its picture, name, designer, part count, Like, comments and Remix.](/docs/img/gallery-top.webp "The gallery's front: Top, all time.")

## Search the whole site {#site-search}

Every page of the site has one search at its top, after the Brickworks mark: on a computer a box, on a phone a magnifier beside **Open the studio**, which opens the box across the top with **Cancel** at its end; until you press it (or [[Esc]]), the rest of the top steps aside. [[/]] puts the cursor in it from anywhere, except on a page with its own search, such as the gallery, where [[/]] goes to that one.

As you type, it shows what it finds in six groups, the one that matches best first: **Models** people shared, **Builders** whose names say what you typed, real **Sets**, **[Minifigures](/docs/my-sets-and-minifigures)**, threads in **Talk**, and pages of these **Docs**. It reads what you mean: `deathstar` and `milenium falcon` find the Death Star and the Millennium Falcon, a set's number finds that set, and a builder's name finds that builder first. The arrow keys move along the rows and [[Enter]] opens one; [[Enter]] with no row chosen opens every result at [/search](/search), with the groups as tabs and a way to the gallery's, the sets' or Talk's own search for more. With the box empty, it offers your last searches on this device, and **Clear all** forgets them.

## On the home page {#home}

The [home page](/) is a feed of what builders make and say. Signed out, a headline and a line over it say what Brickworks is, beside a short loop of the studio at work; **Start building, free** opens the app, and **See what people build** opens the gallery.

![The home page on a computer, signed out: Design LEGO® models in your browser, its line, Open the studio and See what people build, beside a window of the studio building a little house; then What builders are making, with the first posts and this month's challenge.](/docs/img/home-first-screen.webp "The home page signed out: what Brickworks is beside the studio at work, then the feed.")

Then comes **What builders are making**, a grid of posts of one size, so each row lines up: one post a row on a phone, two on a tablet, three on a laptop and four on a wide screen.

- **A build**: who made it; its picture; its name, on up to two lines, and one line of how it was made, where its builder chose to say (**Designed with the assistant**, **Made with Brickify**), what moves or else how many steps it has, each a link to that part of these docs, and how many parts. At its foot, one row: its likes and comments, each with its count once there is one, the way into the studio every model's card has, wherever it is (**Build it**, its steps one at a time, where it has steps, else **Open in the studio**, a copy of your own to change), and **More** (the three dots), which holds **Remix** (a copy of your own to change, its page saying whose it was), **Parts** (to list and buy), **Share**, and **Follow** its builder. The comment button opens what was said in the post: its newest two comments, a box to add yours and, when it has more, **n more**, which opens the rest. No count says 0.
- **A thread in [Talk](/docs/talk)**, with the picture of what it is about (the model a question from the studio asks about, its challenge's, its photo), its latest reply and **Reply**; its replies count opens the whole thread. A thread with no picture is as tall as its words.
- **This month's [challenge](/docs/challenges)**, its days left and its entries' pictures filling the post, with **Enter the challenge**.
- **Try the studio, right here**: **Try it here** puts the studio itself in the post, a model on it to turn, play with and build step by step. **Open the whole studio** opens a copy of it as yours, and the question mark beside it, how to start.
- **Builders to follow**, each with one model of theirs (never Brickworks' own account, whose models are copies of LEGO® sets from the [LDraw library](/docs/ldraw-library), each post of one saying so), and photos of models people [built for real](/docs/model-pages#actions).

Press **3D** on a picture, or rest the pointer on it, to turn the model in its place; [[Esc]] puts the picture back. With a mouse, **3D** shows while the pointer is on the post. The comment button, **Add a comment** and **Reply** open the box right in the post: what you post shows there at once, under the latest, and you never leave the feed. Like, a comment and Follow ask you to sign in there and then, and go on once you are in; what you typed is kept and posted from where you were. **Show more** at the end adds more posts.

![The home page on a phone, signed out: Design LEGO® models in your browser, its line beside the studio on a phone, Open the studio and See what people build, and under them What builders are making with the first post, the week's pick.](/docs/img/home-phone.webp "On a phone, the feed starts in the first screen.")

Signed in, the headline gives way to a search, which finds models, builders and real sets as you type, with **Share a build** beside it, which opens [the share panel](/docs/sharing) in the app for your last model, and **Upload a model file** ([made in another program](/docs/sharing#from-a-file)); the feed has three tabs: **For you**, everything, as you have it; **Following**, what the people you follow made; and **New**, the newest first. The arrow keys move along the tabs. In the search, the down arrow moves into what it found, [[Enter]] opens one, or the gallery's own search with what you typed; [[/]] puts the cursor in it. While it is on the screen it is the page's one search: the [search at the top](#site-search) comes back once you scroll past it.

<!-- covers
ui:the home page's feed
ui:the home page's search
-->

### Saying something {#composer}

The box is the same wherever you say something on Brickworks: in a post of the feed, in a row of [Talk](/docs/talk), under a model's [comments](/docs/model-pages#comments) and at the end of a thread.

- [[Enter]] starts a new line; it never posts. [[Ctrl]]+[[Enter]] (on a Mac [[Cmd]]+[[Enter]]) or **Post** posts it, once however often you press.
- [[Esc]] closes a box opened in a post or a row, and you are back on the button that opened it.
- Once it posts, your words show in the post or the row at once, and a box opened there folds away again.
- Under the box are the [community guidelines](/guidelines), and near the most a post takes, how many characters are left.
- Signed out, **Post** asks you to sign in with a code by email; once you are in it posts what you wrote, from the same place.
- If you cannot post there (under 13, comments turned off, a locked thread), the box says why instead.

<!-- covers
ui:saying something in place
-->

## Find a model {#find}

1. Choose a tab. **Top** puts first what people built most, remixed most and found Tested; views count for nothing. **New** is the newest first.
2. To narrow it, press a kind under the tabs: **Castles and fantasy**, **Space**, **Vehicles**, **Town and buildings** and so on to **Something else**.
3. Or type in **Search models, builders, tags**: a model's name, its designer, a tag or words from its description. The cards change as you type, and [[/]] jumps to the search from anywhere on the page. A misspelt word, and words run together or apart (`spaceship`, `space ship`), still find it.
4. Press a card to open [the model's page](/docs/model-pages).

On Top, **All time** beside the tabs changes to **This week** or **This month**: what was built and remixed in that time.

The address keeps the tab, the search and the filters (`/gallery?q=castle&kind=space&sort=newest`), so Back returns to them and a search can be sent to someone.

The gallery's list can also be asked for the models built from a set, as its page lists them: `/api/share?op=list&alt=31009-1` gives those with every part from 31009-1 or built from it with a few other sets, and `&from_one_set=1` only those with every part from a single set ([built from a set](/docs/model-pages#built-from-a-set)).

## Filters {#filters}

**Filters** opens a sheet. A number on the button says how many are on.

- **Order**: Top builds, Newest, Most liked, Most remixed, Most built, and, signed in with [your collection](/docs/collection), **Parts I own**, which puts first the models you own most of the parts for.
- **Size**: Any size; Small, under 200 parts; Medium, 200 to 999; Large, 1,000 parts or more.
- **Made**: **With the assistant** lists the models whose builders chose to say so; **Hand-built** every other. How a model was made is its builder's to say, and nothing on the site says it until they do: **Say it was made with the assistant** as they share it, or under **More** on its page ([Model pages](/docs/model-pages#actions)).
- **Has instructions** (steps laid out by whoever built it), **Technic or mechanism**, **Tested only**.
- **I can build now**, signed in with [your collection](/docs/collection): only the models you own nine in ten of the parts for or more, the most complete first. The rest are a few bricks to find or buy, which [the model's page](/docs/model-pages#missing) lists. Its address is `/gallery?can=1`.

Each filter that is on shows as a pill beside Filters; press its × to drop it, or **Clear all** when there are two or more. **Clear the filters** in the sheet drops them all. On a phone, Top's time is in the sheet too, as **Top over**.

![The gallery on a phone with Filters open: Order Top builds, Top over All time, Size Any size, Made By hand or with the assistant, the ticks Has instructions, Technic or mechanism and Tested only, and Clear the filters.](/docs/img/gallery-filters.webp "Filters, on a phone.")

<!-- covers
lib:model kinds
lib:Top builds and this week's pick
-->

## The tabs {#tabs}

The tabs are **Top**, **New**, **Following** (signed in: what the people you follow made), **Builds** ([photos of real builds](#builds)), **Lists** (the [directory of public lists](/docs/lists#directory)), **Sets** (every [real LEGO® set](/docs/ldraw-library#website)) and **Minifigures** (every LEGO® minifigure: [keep the ones you have and want](/docs/my-sets-and-minifigures)). **Builds** and **Lists** are tabs once somebody has put a photo or a public list there: an empty room is no way in, and their addresses work all the same. A tab keeps the search's words, and has an address of its own (`/builds`, `/gallery-lists`, `/library`, `/minifigures`) to reload or send. Each is a shelf of its own, its title and the line under it its own (**Sets**, **Minifigures**, **Lists**, **Builds**); **Upload a model file** is beside the search on the models' tabs (Top, New, Following).

## More than 24 {#pages}

Every list on the site pages the same way, from the gallery to a challenge's entries: 24 at a time, saying which (*Showing models 1–24*). **Show more** adds the next 24 under them; nothing loads by itself as you scroll. The address keeps the page (`?page=3`), and a link to page 3 opens page 3, with **Show earlier** above it. Back returns you to the same pages and the same card.

<!-- covers
ui:a list's pages
-->

## The front shelves {#shelves}

The gallery's front (Top, all time, nothing searched) has shelves among the cards:

- **Week's pick**, a row of its own across the top with its picture large, and beside it a line saying why, its builder's own words about it and what it is (its kind, steps and what moves), with **Build it** at its foot (**Open in the studio** for a model with no steps), as every model's card has it; rest the pointer on its picture to turn the model in 3D. It is chosen each Monday from the past seven days by builds, remixes and the Tested mark, never one picked in the past eight weeks. Its line says only what is true of it: *Built twice this week*; *New this week* for a model shared in the past seven days; and in a quiet week, when the pick was shared earlier, the day it was shared (*Shared 24 Oct, and Tested*). A pick the site's owner made says *Chosen by Brickworks*.
- **Today in the gallery**: one model a day, by its past 30 days' likes, builds, comments, remixes and the Tested mark, not again for four weeks; and one set from [the LDraw library](/docs/ldraw-library), never the same twice in 90 days.
- **You can build now**, signed in: models you own every part for, from [your collection](/docs/collection). With no collection yet it says how to add one (in the app, **Build › My collection…**).
- **Small builds**: under 200 parts, an evening's build, the most built and remixed first, with **See every small build**.

Everyone sees the same choice all day; nothing is drawn at random. Its builder is told: the day a model of yours is the day's or the week's pick, your bell on the site and in the studio says so under its name (*Featured on Brickworks today*, *This week's pick on Brickworks*), with the way to its page, once for each. Turn it off in **Settings › Notifications** with *Levels you reach, and your models featured*. With Order on Top builds, a line under the list says how it weighs: a build finished counts 3, a remix 2 and the Tested mark 5.

<!-- covers
ui:the gallery's front shelves
lib:build with what I own
lib:the gallery's daily choice
-->

## A card {#card}

Every model is a card, the same everywhere on the site: its picture, its name, its designer (press to open [their page](#designer)), its part count, and how many liked, built and commented on it once there are any, and one way into the studio, the same on every card: **Build it** where it has steps, else **Open in the studio**. A set from LDraw's library names who modelled it, and under that who shares it. In the gallery a card ends in **Like**, its comments and **Remix** (a copy of your own to change, in the studio), each with its count; a card lifts as the pointer comes over it. **✓ Tested** says it passed [Brickworks' four tests](/docs/sharing#tested). A card says *Moves: steering, boom* when something on it moves, which anybody can move on its page, and *Won* with a challenge's name when it won one.

<!-- covers
lib:the gallery's card as a photograph
-->

A card's picture is a photograph of the model standing on a desk: path traced in daylight where the computer's graphics card traces rays (the same stage as [Render's](/docs/render) Best), and under a studio's soft lights in a browser. It is drawn just after the model is shared, so sharing waits for nothing: for those seconds, and for a model shared from a phone, the card is the model on the page's own ground, and Brickworks draws the photograph of those on its own graphics card later.

Signed in with [your collection](/docs/collection), a card also says how much of the model you have, right over its **Build it**, the guided build from step 1 in the studio: **You have 87%** from half its parts up, **✓ You have every part** when you have them all, and nothing under half. Every card says it, wherever it is: the gallery, the posts of the home page's feed and of [your feed](/docs/profiles#feed), a profile's models, a set's versions, a list. Parts are matched by part, colour and how many, another moulding of a part standing in for it, each set counting as many times as you own it (**You own** on [its page](/docs/lists#own)): the same count as the app's **What can I build?**. A set's parts listed by their mould (a 3001a) count as the part. A set's minifigures are not counted yet, on the site or in the app: Brickworks has no list of what each one is made of, so a model's figures can say *missing* even when they came in your set. Only you see it, and the page asks for all its cards at once. It is counted again when your collection changes or the model gets a new version.

![Four gallery cards seen signed in with a collection: the corner shop says You have every part with a check, the fire station, under half, says nothing of it, the barn owl You have 64% and the three-core rocket You have 69%.](/docs/img/gallery-owned.webp "What you have of each model, on its card.")

![Two gallery cards on a phone, signed in with a collection: the corner shop says You have every part, and the fire station, under half, nothing.](/docs/img/gallery-owned-phone.webp "The same on a phone.")

<!-- covers
ui:model card
lib:what moves on a gallery card
lib:what you own of every model
-->

## Builds {#builds}

[brickworks.diy/builds](/builds), the **Builds** tab, is everybody's photos of gallery models built in real bricks, newest first: the photo, the model (press it to see the photo on the model's page), who built it and when, and what they said. To add yours, press **Show your build** on the last step of [Build it](/docs/model-pages#show-your-build), or open the model's page and press **Built**. A photo stays off the tab once the model's designer hides it, or while a report of it is looked at.

<!-- covers
ui:the gallery's builds tab
lib:builds in the gallery
-->

## A designer's page {#designer}

`/u/<handle>` is a designer's page: their models in Top builds order, **Start with their most built** with **Build it**, their numbers (builds finished, remixes, models, likes, followers) and what their models won, and the tabs **Models**, **Builds**, **Lists** and, if they chose to show them, **Likes**. **Follow** puts what they make in [your feed](/docs/profiles#feed). Brickworks' own page, [brickworks.diy/u/brickworks](/u/brickworks), shares the house's models.

<!-- covers
ui:a designer's page
lib:designers' numbers
lib:the house's profile
-->

An assistant can search the gallery too, and open a copy of a model for you to change: [its tools](/docs/mcp-tools).
