---
tools: save_model, open_model
panels: SavedModelsDialog#rename, VersionsDialog#versions, CompareView#compare, LibraryDialog#library
ai: Saving and opening models, their last 20 versions and what changed since each, the library of real sets, and the files Brickworks opens (LDraw, Studio, LDD, 3D models). An assistant saves with save_model and opens a saved model, a version, a gallery model or a library set with open_model; open_model versions=true version=N reads what changed since that save, opening nothing.
rules:
  - Saved names are unique: a save under a name another model has is refused.
  - Opening over unsaved changes asks first; open_model takes discard_changes.
  - An account keeps up to 500 models today; once plans are on, Free keeps 25 and Pro any number.
title: Saving, opening and files
nav: Saving and files
description: Save a model, find it again, get an earlier save back, and bring in files from other programs.
---

Every model you save is kept in this browser and, signed in, with your account, so it opens on any computer you sign in on, and the last 20 saves of each are kept too. It is all in the **File** menu. Building and saving need no account; models saved before you sign in go up to your account when you do. A model you delete and then save anew under its name does not lose out to a device that missed the delete: that device takes the new one, and anything changed there since is kept beside it in **File › Open** as **Name 2**. This holds for deletes from now on, not for one made before it came in. Several tabs of one browser keep your account in step together: a save in one tab is never kept as a second copy because another tab is open, a save whose answer was lost on the way is not sent as a copy either, a model you delete in one tab is not brought back by another, and one you put back with **Undo** stays, even if another tab had already sent the delete. A tab opened before an update and still open may bring back, once, a model deleted elsewhere; nothing is lost, and it stops when that tab is reloaded. Beside such a tab, a save that goes back to an earlier version, made while offline, may be replaced by the newer save; it stays in **File › Versions**.

## Save {#save}

1. Press [[Ctrl+S]] (**File › Save**).
2. The first time, say what to call the model and press **Save** (in the desktop app, where to keep it: [On the desktop](#desktop)). A name another saved model has is said under the name as you type it, in any letter case ("tower" is "Tower"'s), and **Save** waits for a name of its own; **Use “Tower 2”** under it takes the next free one.

You need not press Save to keep a new model. Once a model you have not named has eight parts or more and you pause, or turn to another window or tab, Brickworks saves it for you as **My build** (or **My build 2**, never over a model you saved), with no question: the name is in the bar and the tab, the status line says **Kept as “My build” on this device**, and the model is in **File › Open** and in the first screen's **Your models** next time. Each pause after a change keeps it again, until you give it a name or save it yourself; rename it in the bar whenever you like. That first keep brings, once on this device, the one offer a first save brings, as a line in the bell and never over your work: signed out, to keep it on every device with an account; signed in, to share it with a link. A phone has no bell, so there the offer is one line on the status line over the dock for a few seconds; tap it to act on it. Each build kept after that is a model of its own (My build 2, My build 3) and brings nothing more to the bell.

A model you did not name is kept the same way by its own name: a tool's result (Brickify's fox, called after its file), a model you dropped on the page, each once it has eight parts and you pause (“fox 2” where a saved model is called “fox” already, never over it). So is **My first house** from [Build your first model](/docs/first-model): its own **Save** keeps it, and from then on each pause after a change keeps it again with every part you add, as **My build** is kept.

Signed out, a build of yours that has become real work (15 parts, or ten minutes of building) is asked about once, at a pause, in a yellow-edged pill beside the model's name, after its tab at the top of the studio: **Only in this browser · Keep it on every device: free**. That is all it is: kept here, it is lost if this browser's site data is cleared, and it is on no other device. A free account keeps it on every device you sign in on, lets you share it with a link, and never loses it when the browser is cleared. Pressing the pill is the sign-in itself (a code by email, [Sign in](/docs/sign-in)), and the build you were working on goes up to your account with every part, where it was and in its colours, as everything you saved here does; once you are in, the status line says **“My build” is kept with your account: open it on any device at brickworks.diy/app**. Its **×** (**Not now**) puts it away for that build; another build of yours, once it is real work, is asked once in its turn. It never comes in a dialog or over the model, and never while you hold a part; in a narrow window it says **Keep it on every device: free** alone. On a phone it is a row of the top bar under the model's name, the model just below it, until you answer it: tap the pill, or **Not now** at the row's end. What the status line says, “Saved” included, never covers it.

**File › Save as…** ([[Ctrl+Shift+S]]) saves a copy under a new name, and you go on working in the copy. Every name Brickworks asks for (a saved model's, a step's, a sub-assembly's, a palette's, a render preset's, a saved view's) is asked the same way: the name chosen whole so typing replaces it, **Enter** to keep it, **Esc** to leave it as it was.

A model of a few hundred parts or more is saved in the background: the status bar says **Saving “its name”…** for the moment it takes, and you can go on building, turning the view and dragging parts meanwhile. What is saved is the model as it was when you pressed Save; **Cancel** on the status bar stops it and writes nothing.

Save writes without asking only into the saved model you opened or last saved this one as, whatever its name says (a model opened from `stall.ldr` and called “Market Stall” saves into `stall.ldr`), and a reload of the page keeps which one that is. A new name typed in the name field makes Save a save as: it writes a new model of that name and leaves the one you opened as it is, also after **Keep mine** or a restart. Renamed in **Rename or delete saved models…**, the model on the baseplate goes on saving into its file under the new name. If the model on the baseplate has the name of another of your saved models (a shared model you opened, a set's version, a file from your computer, or a name you typed), Save asks first: save it under the free name it offers, or **Replace it**, in red, as it cannot be undone. A file your Claude saved from this model under the name you typed is this model's, not another's: Save writes it, as long as it holds what was saved there.

Save never writes over a save it has not seen. If another tab or window, another program, or a sync tool changed that file since this one opened or saved it, even by one colour in the same second, Save writes nothing and asks: **Reload it** or **Keep mine**. Brickworks tells by the file's bytes, read at the moment it writes. On the desktop, a model you saved to a file on your computer with **Save as…** is written there again at each Save only while that file is as Brickworks last wrote it, also after a Clear you undid; changed by another program, it is left alone and the status bar says so (**Save as…** writes it again).

### On the desktop {#desktop}

In the desktop app a model is a file on your computer, as in any desktop program:

- **A model's first Save opens your system's Save dialog**, in a **Brickworks** folder in your Documents at first and then where you last saved a model, and the model is called as the file you choose. Each Save after that writes that file.
- **A model you open from a file** (a double-click, your file manager, a drop on the window, or **File › Open… › From a file**) is called as its file is, in the bar, its tab and the window's title, whatever the file's first line calls it: `Red car.ldr` is **Red car**. [[Ctrl+S]] writes that file, and the status line names it. Called by another name since (one you typed in the name field, or its copy in your account renamed on another computer), Save keeps the model under that name and leaves your file as it was, and the status line says so.
- **A Studio `.io` or an LDD `.lxf` is never written over.** Save says the file is left as it is and opens the Save dialog beside it on an LDraw file of the same name, which the model saves into from then on. **File › Export › BrickLink Studio** writes an `.io` when you want one.
- Each Save also keeps a copy in **File › Open** and **Versions**, unless another saved model there has its name. Brickworks reopens each tab bound to its file at the next start.
- **A link someone sent you** (`https://brickworks.diy/m/…`) opens your browser. To open it here, copy it and choose **File › Open a link…**: the link you copied is in the field already, and **Open** opens the model in a tab of its own. A `brickworks://` link works the same. In a browser the desktop app opened a page in, a model's page offers **Open in the desktop app** too.

<!-- covers
ui:a desktop file opened is the file saved
-->

<!-- covers
ui:name asked at the first save
ui:kept by name at a pause
ui:a guest asked once to keep a build with an account
lib:the one name question
lib:save and reopen
lib:browser keeps the models
lib:models kept with the account
lib:versions of a model kept with the account never start again
api:/api/models
-->

> [!NOTE]
> An account keeps up to 500 models today; once plans are on, Free keeps 25 and Pro any number ([Plans](/docs/plans)). Near the limit Brickworks says so, and **Delete old models…** makes room. A browser can clear what a site keeps when it runs short of space: if yours might, Brickworks says so once, and your account's copy keeps your models safe. On a phone or a tablet it is one short line, “Kept in this browser only: download a copy, or sign in”, on the line under the model the first time (a tap downloads your models), never over the model.

<!-- covers
ui:models may be cleared warning
ui:account full offer
-->

## Pick up where you left off {#start-up}

Each tab keeps its model a few seconds after every change, saved or not, and if you keep building without a pause, at least every quarter of a minute or so. Reload, close the tab or come back tomorrow, and the model is there as you left it. If the app or the tab stops in the seconds after a Save, before that keep has followed, what comes back is the save; and if the saved model changed since the model you get back was kept, or Brickworks cannot tell, it says “changed since this tab last saw it” and asks before the first Save writes over it: **Reload it** opens the saved model, **Keep mine** goes on with yours, and the next start does not ask again. A saved model just as your tab last saw it, byte for byte, is never asked about, whenever it was written; nor is one that is only older than yours, a save of your own that the stop kept from being stored: yours comes back and the next Save writes it. Brickworks tells that by the file's bytes and, where they cannot say, by when it was written, so a save of yours put back by another tab or window, or an older keep of yours after you saved, still asks. **Reload it** and **Keep mine** act on the model the question was about, and a Save in the meantime puts the question away. With nothing to come back to, Brickworks opens your last saved model. Only an account with no models yet starts on the example car, and the car as it ships is never kept as your model: change anything on it and it is.

If that model cannot be opened (none of its parts are in the catalogue), Brickworks says so above the model and keeps it in **File › Open** as it was, never lost. Whatever you build next, Save never writes over that kept copy.

<!-- covers
ui:working model that could not open
-->

### The studio's first screen {#first-screen}

Signed in, the studio opens on a screen of your own, over your model. It starts with one next thing, its yellow button the only one on the screen: **Next build** with the small car while you have built your first house and not yet the car (see [Your first model](/docs/first-model)); otherwise **This week's quick build**; otherwise **Continue “your newest model”**, the model you saved last. Then:

- **Your models**: under the heading, one quiet line of what you have made on this device, such as *First house · First car · 3 models · 214 parts · built on 2 days this week*. It counts the models saved here and their parts, and the days in the last seven you put a part down, from two. It is kept on this device only, and nothing in it can be lost by a day away: a count of nothing is left out, never shown as 0. Under the line, the models you saved last, on this device or any other you sign in on, each with its picture: its gallery picture if you shared it, otherwise one the studio draws from the file and keeps until the file changes. In the browser it is drawn once the parts it uses have come, so a model is never shown with pieces missing; until then its frame stays empty. One tap opens one. On a device you have not used before, they are listed at once and each opens as soon as it has come from your account. With nothing saved yet there is no Your models, only a line saying your saved models will be here.
- **This week's quick build**, beside What came back when the car leads, the two level at their tops: its brief, its day and its button at the card's foot. **Start from its template** puts your own copy of the template on the baseplate, ready to publish as your entry. A week with no template has **See it and its entries**, its page.
- **What came back on your models**: the newest comments, photos of builds and remixes, each beside the avatar of whoever sent it. A comment on a part opens your model with that part selected. A photo or a remix opens its page. Nothing is marked read: the count on your avatar stays until you open Notifications.
- **Find in the gallery**: the newest models, in whole rows, and a search. A model you press opens as a copy of your own, credited to its designer.

Not signed in, the same screen shows what this browser has: **Your models** lists the models saved here, **This week's quick build** is there to start, and **What came back on your models** lists the links you shared from this browser, then the links you made your own version of, each with how many have opened it and remixed it; it opens its page. With none yet, one line says that is where they will be. Comments come back here once you sign in.

Each model is named as you named it, punctuation and all: a version you made of a shared model is “My first house, my version” here, in **File › Open** and in **Open recent**, though the browser keeps its file without the comma.

Press **Esc**, click outside the screen or start building, and it goes. Untick **Open the studio on this screen** to start straight on your model. While the studio is open, comments on parts of a shared model are checked every 30 seconds, so a new one shows on its part within a minute.

<!-- covers
ui:the studio's first screen
-->

## Open a model {#open}

![File › Open…: From a file, From the library and Rename or delete at the top; then Your models, three saved models newest first, each with its picture, its count of bricks and when it was saved; then the examples.](/docs/img/saving-open.webp "File › Open… (Ctrl+O): your saved models, newest first, then the examples.")

**File › Open…** ([[Ctrl+O]]) opens a window of cards over the model: your saved models, newest first, each with its picture, its name, how many bricks it has and when it was saved, then the examples. A model saved with no parts in it says **Empty** where its picture would be. **From a file…**, **From the library…** and **Rename or delete…** are at its top. Click a card to open it, under the name the card shows, which is the name your account keeps it by; **Escape** or its **×** closes it. **File › Open recent** has your last eight. A file chosen with **From a file…** that is not a model says so at the top of the window, as "“name” is not a model Brickworks can open.", with **Choose another file**; the bell keeps it too.

If the model on the baseplate has changes you have not saved, Brickworks asks first: **Save**, **Don't save** or **Cancel**. After **Don't save**, **Edit › Undo** still brings them back.

<!-- covers
ui:open over unsaved work
-->

## Missing and moved parts {#moved}

Over the years LDraw has given some parts new numbers (3023 is now 3023b), kept others only as another part's alias, and some files name parts it has no file for at all. Moved and alias parts are drawn as the part they point to already, so such a file opens as it always did, and when it is a file of your own a bar over the model says how many, once for that file: **12 parts have new numbers in the LDraw library**. A set opened from the **Library**, the examples, and a Studio or LDD file open as they are, with no bar.

**Update all** writes the new numbers into the file, in the model and in every sub-model at once, as one change: **Edit › Undo** puts the file back just as it was, and what you did before it stays undoable below it. A part whose new number sits it differently keeps its place, its line's position and turn worked out for it, and one the library now gives a fixed colour is written in that colour. A sub-model or a part the file carries itself keeps its name, even when it has a moved part's number. **Keep as is** closes the bar and leaves the file alone.

**Review…** opens **Missing and moved parts**, the list of each number: what it moved to or is an alias of, and how many the model places in which sub-models. Uncheck any you want to keep as they are, then **Replace checked**. When a file names a part the library has no file for, this list opens by itself: such a part stays in the file and is not shown, and **Search** looks for its number among the parts.

Your Claude hears the same when it opens a model with `open_model`, and can replace them with `replace_moved=true`, as **Update all** does.

<!-- covers
ui:missing and moved parts on open
-->

### Rename or delete a model {#rename}

**Rename or delete saved models…**, at the top of **File › Open…**, lists them all with **Rename…** and **Delete…**. **Rename…** asks the new name as Save does, another saved model's name said as you type it. A name can have letters, numbers, spaces and - _ ' ’ & , ! ( ), so “Robin's tower” and “Bricks & more” are names. A model renamed while it is open in a tab, shown or not, takes the new name in that tab, and its next Save goes into the renamed model. A delete asks first, **Delete** in red, and the row it leaves has **Undo**. A model you delete while it is open keeps its tab, with the dot that says it is not saved: **Save** keeps it again. The same holds for a rename or a delete made on another computer or in another browser you are signed in on: every tab of that model here takes the new name, or keeps the model with the dot and a line in the bell, and a **Save** there says it made the model again. A tab holding an older version of a model renamed elsewhere has the dot and a line in the bell too, and its **Save** asks before it goes over the renamed one.

<!-- covers
ui:rename or delete saved models
-->

## Start another model {#new}

- **+** at the end of the tabs, or **File › Tabs › New tab** ([[Ctrl+T]]; [[Alt+Shift+N]] in a browser), opens a new tab beside the one you are in, on an empty baseplate. The model you were in stays as it is in its own tab, even one you have not touched yet. New tabs are numbered so you can tell them apart: **Untitled**, **Untitled 2**, and so on, until you name them.
- **File › New model** ([[Ctrl+N]]) starts a model on an empty baseplate in a tab of its own too, or in place of an empty Untitled one nobody has touched.
- **File › New browser tab** starts one in a browser tab of its own (**New window**, [[Ctrl+Shift+N]], in the desktop app).

## Several models at once {#tabs}

![The top bar with three models open in tabs: Car with its yellow dot for changes not saved and its ×, then Boat and House, each with its ×, then +.](/docs/img/saving-tabs.webp "Each open model is a tab: its name, its dot while it has changes not saved, and × to close it.")

Every model you open or start gets a tab of its own along the top bar, to the right of the one you are in, and the others stay as you left them, each with its own Undo. An empty Untitled tab nobody has touched is used for the next model instead. A file that cannot be opened leaves no tab behind: you stay in the tab you were in, and the status line says why. Two tabs whose models have one name are told apart by a number on the second tab, **House 2**, as new tabs are **Untitled 2**: the number is the tab's alone, and the model keeps its own name until you give it another (**File › Save as**).

- **Click a tab** to show its model, where you were looking at it from. **Next tab** and **Previous tab** go along them ([[Ctrl+Tab]] and [[Ctrl+Shift+Tab]]; in a browser, which keeps those for its own tabs, [[Alt+PageDown]] and [[Alt+PageUp]]). A tab clicked while a model is still opening is shown as soon as that model is in.
- **Drag a tab** along the bar to put it somewhere else.
- **The dot** on a tab says its model has changes not saved. On the tab you are in, the dot is Save: click it.
- **Close a tab** with its **×**, the middle mouse button, or **File › Close tab** ([[Ctrl+W]]; [[Alt+Shift+W]] in a browser). A model with changes not saved asks first: **Save**, **Don't save**, or **Cancel** to keep it open.
- **File › Tabs › Reopen closed tab** ([[Ctrl+Shift+T]]; [[Alt+Shift+T]] in a browser) brings back the tab you closed last, as it was, changes and all. Closed tabs are kept for a week.
- When there are more tabs than the bar has room for, the rest are in the list at the end of the tabs (**⌄** and how many); it lists every open model.
- Close the browser tab or the app and open it again: every tab comes back, in its order, the one you were in shown, each looked at from where you left it.
- On a phone there is no row of tabs: the **⌄** beside the model's name opens the list of open models, with **×** to close one and **New model**.
- **File › Clear the baseplate…** takes every brick off the model you are in. It asks first, and it cannot be undone.

## Get an earlier save back {#versions}

![The Versions dialog for Red car: a line on what Open and Compare do, a note that the model has changes not saved, Save it now, then its four saves, newest first, each with the day, the time and its count of parts, and how many more than the save before it, the newest marked the last save, and Compare and Open on each.](/docs/img/saving-versions.webp "File › Versions…: the model's saves (the last 20 are kept), to compare or open.")

Every save is also kept as a version: the last 20 of each model. A save that changes nothing keeps no copy.

1. Choose **File › Versions…**. The saves of the model on the baseplate are listed newest first, each with when it was saved (today's to the second, yesterday's as yesterday, last week's with how many days ago) and how many parts it has, more or fewer than the save before it.
2. Press **Compare** to see what changed since that save, or **Open** to put that save on the baseplate in place of what is there. Save it then, and it is the newest again.

If the model has changes you have not saved, Versions says so: **Save it now** keeps them as a version before you open another.

<!-- covers
ui:versions of a model
lib:model versions
-->

## Compare with a save {#compare}

**File › Compare › Compare with…**, or **Compare** on a row of **File › Versions…**, shows what changed since that save, on the model itself:

- added since: green;
- taken away: red ghosts where they stood;
- moved or turned: amber, with a faint ghost where they were;
- painted another colour: violet.

Everything else is faded. The panel over the model counts each kind, and **Next** and **Previous** frame the changes one by one. Comparing changes nothing; **Close** or [[Esc]] puts the view back. Inside a sub-assembly, only that sub-assembly is compared.

<!-- covers
ui:compare with a save
lib:model diff
-->

## Keep a copy of everything {#backup}

**File › Export › All my models (.zip)** downloads every model saved here as LDraw files in one .zip: a copy of your own to keep anywhere. Versions and unsaved work are not in it. To bring a model back, unzip it and open its .ldr with **File › Open… › From a file**.

## The library {#library}

**File › Library…** ([[Ctrl+Shift+O]]) has LDraw's models of real sets and models the community shared. Search as you type, filter, and open one: it opens in a new tab, and the model here stays as it is. See [The LDraw library](/docs/ldraw-library).

<!-- covers
ui:library
-->

## Put one model into another {#into}

**File › Import › Into this model…** lists your saved models and the examples, with **From a file…** and **From the library…** at the top. Choose one and it comes into your hand whole, as one sub-assembly; click where it goes. In the library, a card's **Put in this model** does the same with a real set or a model someone shared, when its licence lets it be built on.

Everything in it comes with it: its sub-assemblies, its build steps (its author's, or the ones Brickworks saved with it, which it opens in), parts Brickworks cannot draw (kept in the file, in their sub-assembly and step), its lights and saved views as its sub-assembly's own, and its maker, written in its sub-assembly's header. Its motions are kept in its sub-assembly as its file had them, and the bar says they play only where it is the model itself, not inside yours. A sub-assembly or file named like one of yours is given a name of its own ("Roof 2"), and the bar says so. One **Undo** takes all of it out. Your model keeps every line of its own file; when it is someone else's file with no build steps, its parts stay in its one step and the model you put in keeps its own steps inside its sub-assembly, and once you take the last model you put in back out, the file is just as it was.

A session does the same with `open_model into=true` (see [MCP tools](/docs/mcp-tools)).

<!-- covers
ui:put a model into this one
-->

## Bring in a file from another program {#formats}

**File › Import** reads these, and **File › Open… › From a file** reads the first three:

| File | Choose |
|---|---|
| LDraw `.ldr`, `.mpd` | **LDraw model**. Sub-models and steps come in as they are. |
| BrickLink Studio `.io` | **BrickLink Studio model**. Locked files too, with their prints, stickers and steps. |
| LEGO® Digital Designer `.lxf` | **LEGO® Digital Designer model**. |
| 3D models: OBJ, STL, PLY, 3MF, VOX, FBX, glTF, GLB | **3D model to brickify**, which builds it in bricks: see [Brickify](/docs/art-and-brickify#brickify). |

A model from Studio, LDCad or LeoCAD keeps its author's own build steps: see [Instructions](/docs/instructions#authors-steps). What Brickworks writes is in [Exports](/docs/exports).

From the site too, with nothing open yet: drop the file on [Open a Studio file](/open-io), [Open an LDD file](/open-lxf) or [Open an LDraw file](/open-ldraw), and the studio opens it in a tab of its own, with no account. On Linux, [Brickworks on Linux](/linux) says what runs there.

Saved back, an LDraw file keeps what it carried. Opened and saved unchanged, it is written byte for byte as it was. Changed (a part added, moved, swapped, recoloured, grouped, laid or pasted, or its steps planned), each sub-model stays in its own `0 FILE` section, in the place its file gave it, unless its parts are built a few at a time across the model's own steps: then they are written in those steps, so every LDraw program builds them in the same steps as Brickworks. A sub-model the file itself placed so (`0 !BRICKWORKS BUILT`) stays in its section as the file had it. Its comments and the lines Brickworks does not read stay beside the parts they were next to, a picture laid on parts (`TEXMAP`) stays round those parts, every picture the file carries (`0 !DATA`) stays in it, and LPub's multi-step blocks stay round their steps. A line that says what the next part is (a `TEXMAP NEXT`, `BFC INVERTNEXT` or LDCad group line) goes when that part is taken off.

<!-- covers
lib:ldr read and write
ui:open a studio model
ui:open an ldd model
ui:open your own file from a page of the site
ui:open a Studio file page
ui:open an LDD file page
ui:open an LDraw file page
ui:Brickworks on Linux page
-->
