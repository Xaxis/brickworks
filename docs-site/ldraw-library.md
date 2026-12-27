---
ai: The LDraw community's 3D models of real sets, opened in the app (File › Library) or turned in 3D on a set's page (/library/set/<number>), browsed at /library with every other LEGO® set and its parts list, and the LDraw Parts Library every part comes from. An assistant searches them with gallery library=true and opens one with open_model library=.
rules:
  - One LDraw unit is 0.4 mm exactly; files go to and from LDCad, LeoCAD and Studio unchanged.
  - Each set says who modelled it and under which licence.
title: The LDraw library
nav: The LDraw library
description: Open LDraw's 3D models of real LEGO® sets, find any set's parts list on the website, and where Brickworks' parts come from.
---

"Library" means three things here: **LDraw's 3D models of real sets**, to open in the app, look at and build; **every LEGO® set and its parts**, on the website; and the **LDraw Parts Library**, which every part in Brickworks comes from.

## Open a real set {#sets}

**File › Library…** ([[Ctrl+Shift+O]]), or **File › Open…** then *From the library*, holds the LDraw community's models of real sets. Its other shelf, **Gallery**, has the models people shared in the gallery at brickworks.diy, the place a remix starts.

1. Type a set's number, or words of its name, theme or designer, in the search at the top. It asks as you type, and each word finds the words that begin with it: **car** finds Car, Cars and Cargo, not Scarecrow. [[Ctrl+F]] comes back to the search; [[Esc]] clears it.
2. Narrow it by theme, years and size, or choose another order.
3. Press **Open** under a cover, or [[Enter]] for the first set found (on a phone, Enter only searches).

The set opens in a new tab, and the model you had stays as it was. It opens as it comes in the box: on the grid, with no baseplate added unless the set has one among its parts (**View › Floor** lays one under it). The parts browser becomes the set's parts and follows its booklet, the step you are on first ([building from a set's parts](/docs/collection#set-bin)). The **Inspector**, with nothing selected, names the LDraw member who modelled it and its licence on its **Credit** row, with **Its LDraw page**.

A file of LDraw's Official Model Repository opened from your computer (**File › Open…**, **From a file…**, or dropped on the window) is credited the same, once Brickworks has found it in the library: the same model inside, with at least half its parts. The status bar says so (*10283-1 NASA Space Shuttle Discovery — LDraw model by Orion Pobursky, CCAL 2.0*), and [Share](/docs/sharing#share) shares it as theirs. Nothing is written into your file for it, and a credit typed into a file is never taken.

When nothing is found it says so where the covers were, with **Clear the search**, the filters let go, and the other shelf to look in.

<!-- covers
ui:library search
-->

## Find any set on the website {#website}

[brickworks.diy/library](/library), the gallery's **Sets** tab and **Sets** in every page's footer, lists every LEGO® set in [Rebrickable](https://rebrickable.com/)'s catalogue, about 28,000, and marks **3D** the 1,260 or so that LDraw has modelled.

![The gallery's Sets tab searching fire, with Filters showing one on (only sets with a 3D model): the search box, the theme pills, 23 sets of 28,441, and the first eight cards, four to a row, of fire stations, trucks and a plane, each marked 3D, with its modeller, parts, number, theme, year, I have it and Want.](/docs/img/ldraw-library-sets.webp "brickworks.diy/library: the fire sets LDraw has modelled in 3D.")

1. Search by a set's number (`10497` finds 10497-1 first; `7519`, the sets whose number starts so), its name, its theme or who modelled it.
2. Press a theme's pill to keep to it. **Filters** sets the order, the size, the years and the year within them, the theme inside the one chosen, only the sets with a 3D model, and minifigures.
3. Open a card for the set's page.

![The Sets tab's Filters open: Order (Best match while words are typed), Size, Years, Inside the theme, Year in the decade, 3D model set to Only with a 3D model, Minifigures, and Clear the filters.](/docs/img/ldraw-library-filters.webp "Filters, on the Sets tab.")

The search reads words as people type them: a misspelling (`milenium falcon` says **Showing sets for millennium falcon**), words run together or apart (`deathstar`, `xwing`), plurals, a word without its accents (`pokemon`), a year (`castle 1978`) and builders' short names (`UCS`, `LOTR`). While words are typed the order is **Best match**: a set's number, then a set whose name you typed, then sets with every word in the name, then every word anywhere. A theme's name alone (`city`, `trains`) lists that theme first. Real sets come before books, gear and promotions unless you ask (`harry potter book`). When no set has every word, the list shows the nearest and says so. Browsing leaves out what has no parts, such as key rings; a search finds those too.

<!-- covers
ui:LDraw library page
-->

## A set's page {#every-set}

Each set has a page at `brickworks.diy/library/set/<number>`, such as [10497-1](/library/set/10497-1):

- its number, name, year, theme, part count, minifigures and any sets packed inside it;
- its whole parts list, by colour or by kind, each part drawn from LDraw's geometry, as a BrickLink XML or a Rebrickable CSV;
- signed in, with sets in [My collection](/docs/collection), **Parts you own: N of M**, and what you are missing as a BrickLink wanted list or a Rebrickable CSV;
- one way in first, as a model's page has it: **Build it** where LDraw has a model of it, with **Step by step in 3D** (its steps on a page of their own) under it, else **Open its parts in the studio**; then **I have it** and **I want it**, and **More** (**⋯**) beside them with **Add to a list**, **Make your own version** and **Open its parts in the studio**;
- **Building instructions**, on every set's page with parts, LDraw's model of it or not, the only thing on the page called instructions: **lego.com**, the LEGO Group's own instructions for its number, and **Rebrickable**, its list of them, each in a new tab (a set whose number is not one the LEGO Group files instructions under, such as a promotional one, has Rebrickable's alone);
- **Open its parts in the studio**: the app with the set's parts in the parts browser, the most used first (`/app?parts=<number>` does the same);
- **Design with these parts**: the app with the assistant on and a brief naming the set's parts, for your own AI to design from when you send it;
- where LDraw has a model of it, **Build it**: Brickworks opens that model at its first step, in the timeline (**B**), to build it step by step with [Back, Next and the step's parts](/docs/instructions#following); and that model's own page at `brickworks.diy/library/<id>`: who modelled it and under which licence, **Share**, and **Open in Brickworks**, which opens it as File › Library… does;
- where LDraw has a model of it, **Make your own version**: Brickworks opens a copy of that model, credited to whoever modelled it for LDraw. Change it as you like and [publish it](/docs/sharing); it keeps the credit, says it was changed, and is listed on the set's page under **Versions of this set**, within a minute;
- **Versions of this set**: the copies of LDraw's model of it that people published, theirs changed first, each card saying *Their own version: changed from LDraw's model* or *LDraw's model, as it is*. When there are none yet it says so, with **Make your own version**;
- where LDraw has a model of it, **Build it in 3D**, and that model's own page at `brickworks.diy/library/<id>`: who modelled it and under which licence, **Share**, and **Open in the studio**, which opens it as File › Library… does;
- **Versions of this set**: the copies of LDraw's model of it that people published, theirs changed first. A changed one is credited to whoever published it (their picture and name, linking their profile), with *Changed from LDraw's model by* whoever modelled it under it, on its card and on its own page; one as it is says *Modelled by* them and *LDraw's model, as it is*. When there are none yet it says so, with **Make your own version**;
- **Built from this set**: gallery models built from its parts, as Brickworks counted them when they were published (every part from this set; 80% or more of their parts from it; or from it and up to four other sets together), and models whose designers said they were built from it, changed from it or inspired by it ([based on](/docs/model-pages#based-on)). Each card says how much of it is from the set: *Every part from this set*, *92% of its parts from this set*, *73% from this set, the rest from 9764 and 11032*. When there are none yet it says so, and **Build something from it** opens Brickworks with the set's parts in the parts browser; publish what you build and it is listed here.

![Built from this set on a set's page: the little rocket's card, saying 73% from this set, the rest from 9764 and 11032.](/docs/img/set-built-from.webp "What people built from a set, on its page.")

![Built from this set on a phone, with nothing yet: Nobody has built anything else from this set yet, what to do about it, and Build something from it.](/docs/img/set-built-empty.webp "A set nobody has built anything else from yet, on a phone.")

Its picture is LDraw's model where there is one; otherwise the set's own picture, Rebrickable's and credited to them, kept on Brickworks' storage so your browser never asks them; for the few with none, a few of its most distinctive parts, drawn by Brickworks. Set and inventory data is Rebrickable's, copied at most once a day.

<!-- covers
ui:an LDraw set's page
ui:every set's page
api:a set's own picture
lib:a set's picture drawn from its parts
lib:a set's versions
-->

### Turn it in 3D on its page {#set-3d}

Where LDraw has a model of the set, about 1,300 of them, its picture says **View in 3D**. Press it, click the picture or drag across it, and the set turns right there in the picture's frame, as a [shared model's](/docs/model-pages#viewer) does, with nothing to install and nothing else on the page moving.

- Drag to turn it and right-drag to move it; once you have pressed it, the wheel zooms (before that the wheel scrolls the page).
- With it focused, the arrow keys turn it, **+** and **−** zoom, **0** goes back to where it started and **F** is full screen. The buttons under it do the same, and **Back to the picture** puts the picture back.
- On a phone, a finger across turns it and up or down scrolls the page, until you take hold of it with a tap; then one finger turns it and two pinch.
- **Open in the studio** beside it opens the model in the studio, to step through its build, take it apart or change it.
- A model larger than your device turns smoothly, over 3 million triangles on a phone, asks first. A browser that cannot draw in 3D says so and keeps the picture.

Nothing of the 3D view is loaded until you ask for it, so the page opens as quickly as one without it. A set LDraw has not modelled keeps its picture and says **No 3D model of this set yet** under it.

![The Boutique Hotel's page with LDraw's model of it turning in 3D where its picture was: its zoom, Full screen and × back to the picture over its foot, and beside it the set's name, I have it, I want it, Add to a list, Build it, Open its parts in the studio, Design with these parts and its facts.](/docs/img/set-3d.webp "A set LDraw has modelled, turned in 3D on its own page.")

![On a phone, the Boutique Hotel in 3D in its page's square picture frame, its tools under it and Open in the studio.](/docs/img/set-3d-phone.webp "The same on a phone: a finger across turns it, up or down scrolls the page.")

![Concorde's page, a set LDraw has no model of: a few of its parts drawn by Brickworks, and under them, No 3D model of this set yet.](/docs/img/set-no3d.webp "A set with no 3D model says so under its picture.")

<!-- covers
ui:a model in 3D on its page
-->

## The parts {#parts}

Every part is from the [LDraw Parts Library](https://library.ldraw.org), the community's model of every LEGO® element, licensed CC BY 2.0 and CC BY 4.0. One LDraw unit is 0.4 mm exactly, and every size was read off the parts themselves: studs 8 mm apart, a brick 9.6 mm tall, a plate 3.2 mm. Brickworks reads and writes LDraw files exactly, so a model goes to and from LDCad, LeoCAD and Studio.

The library is LDraw's release of November 2026, 29,740 parts, with each monthly release brought in as it comes out. Its newest parts are found by their number like any other: typed in the [parts browser](/docs/parts-bin#search), in **Search commands and parts** ([[Ctrl+K]]), or asked of an assistant (search_parts). When LDraw gives a part a new number, a model naming the old one opens as it did: the part is drawn as the one it moved to, and [Missing and moved parts](/docs/saving-and-files#moved) offers to write the new number in.

## Credits {#credits}

**About Brickworks** in the app's menu (**Help** in the studio in a browser, **Menu** at the right of the header in the viewer, the mark at the left in the desktop app) names every piece of other people's work Brickworks is built with, the LDraw library among them, with its terms. LDraw™ is a trademark owned and licensed by the Estate of James Jessiman; Brickworks is not affiliated with or endorsed by LDraw.org. Catalogue data is from [Rebrickable](https://rebrickable.com/downloads/).
