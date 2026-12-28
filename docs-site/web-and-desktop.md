---
ai: Brickworks runs in a browser tab at brickworks.diy/app, on a computer, a tablet or a phone; a desktop app comes to Linux first (brickworks.diy/download), macOS and Windows once signed, and a model is the same file in both, its saved copies following the account. Each browser tab or desktop window holds its own model, and the desktop window opens a local MCP port with --mcp.
rules:
  - Each browser tab is its own model, with its own id (/app?tab=<id>).
  - The desktop's MCP port is 127.0.0.1:8787 (--mcp=PORT for another window).
  - A tab told it has been updated saves nothing to saved models until it is reloaded.
title: The web app and the desktop app
nav: Web and desktop
description: Open Brickworks in a browser on a computer, a tablet or a phone, sign in, work in several tabs, and what the desktop app, on Linux first, adds.
---

Brickworks is a web app: open [brickworks.diy/app](/app) and build. Nothing is installed, and the same model opens on any computer, tablet or phone you sign in on.

## Open it in a browser {#web-app}
<!-- covers
ui:one header in every mode
-->

Open [brickworks.diy/app](/app) in a recent browser on a computer, a tablet or a phone: it needs WebGL 2 and WebAssembly threads, and nothing else.

While it loads, the cube with one corner cut away is built step by step from 189 real LEGO® bricks, plates and tiles, drawn by Brickworks' own Best render: each step's parts come down into place as its share of the app arrives, and the count under the name says how many are in. Through the longer moments of the app's start, the next step's parts come down onto the build again and again, fading each time, until the start has reached them; once the studio is up the last parts go in and the build turns once round. Under that, a tip about Brickworks changes every five seconds, a key on a computer or a gesture on a touch screen; point at a tip to keep it, and your next visit starts with the next one. A first visit on a phone also says about how long it has to go, and through its long start how long a first start on that phone takes. With reduced motion (your system's, or **Settings › Reduce motion**), or data saving on, the build stands finished and fades gently in and out while the app starts.

![The page Brickworks shows while it loads: a cube with one corner cut away, built of 189 bricks, plates and tiles with their studs, yellow on top, red and blue sides, drawn as a photograph would show it; under it Brickworks, 189 of 189 parts, then a card: Tip, Press F1 for every key and click Brickworks answers to.](/docs/img/web-and-desktop-loading.webp "While it loads: our mark's shape is built step by step in real parts as the app arrives, then turns once round, with a tip under it.")

<!-- covers
ui:the loading page
-->

![The Brickworks menu open under the mark at the far left of the menu bar: About Brickworks, Send feedback, Search commands and parts with its key Ctrl+K, Brickworks website, Documentation and Account.](/docs/img/web-and-desktop-menu.webp "The Brickworks menu, at the far left of the menu bar.")

Every part of the app has the same header as the site: the Brickworks mark at the left, the app's menu and **Account** at the right (on a phone, **Account…** is in **Menu**), whether you are in the studio, looking at a shared model, building one with **Build it** or laying out a booklet page. In a browser the mark takes you to the home page, as the site's does; in the studio the app's own rows are at the end of **Help**, the menus being on the bar, and in the viewer, **Build it** and on a narrow window **Menu** opens the app's own menu: **About Brickworks**, **Send feedback…**, **Search commands and parts** ([[Ctrl+K]]), **Brickworks website**, **Documentation**, **Account…** and **Back to brickworks.diy**; a beta tester's has **Beta hub** too. In the desktop app the mark opens that menu.

## Add it to your home screen {#install}

brickworks.diy can be installed from your browser, so it opens in a window of its own from your home screen, dock or Start menu, and can show your [notifications](/docs/profiles#settings) as the device's own. From your second visit a card at the foot of the page offers **Install**, which is your browser's own dialog; **No thanks** is kept in that browser, and **Settings › Notifications** still has **Install Brickworks** while the browser offers it. Chrome and Edge also have their own install button in the address bar.

On an iPhone or iPad, Safari has no install button a site can show: it installs only by **Share**, then **Add to Home Screen**, and the card says so. Opened from the Home Screen (iOS and iPadOS 16.4 or later), Brickworks can show notifications; in a Safari tab it cannot. It opens in the studio: to turn them on, press the Brickworks mark at the top left for the home page, then **Menu › Settings › Notifications**. Offline, it opens on a page that says so, and goes on by itself once you are back online.

Without a connection, a page of the site you open says **You're offline.**, and opens the page you asked for by itself once you are back. Nothing else is kept: every page, the app and your models come from the network, so you always get the newest Brickworks. The app needs a connection to open.

If the connection goes while the app is open, **Offline** shows in the bar at the top, before the bell. Your work is kept on the device; sharing, the gallery and the Library come back with the connection. Press **Offline**, or the bell, for **Retry**. When something you did could not be done (a link to a model that is not there, a file that is not a model), the app says so in one sentence on the status line and keeps it in the bell's list with the way on: **See the gallery**, **Choose another file** or **Retry**.

<!-- covers
ui:installing the site
ui:offline page
lib:the site's service worker
-->

## Sign in {#sign-in}

Building needs no account: the studio opens for anyone, and what you save is kept in that browser. Sharing a model by link needs none either ([Share with no account](/docs/sharing#no-account)). The app asks you to sign in only for what needs an account (listing a model in the gallery or putting your name on it, Build together, asking the builders, connecting Claude), saying what it is for, or when you press **Account** at the top right (on a tablet or a phone, **Sign in** at the top, or **More › Account**); your first save offers it once, in the bell, to keep your models on every device, with **Download a copy** where the browser would not agree to keep them. Signing in has no password: a code by email, Google, GitHub or orangecheck, as on the site ([Signing in](/docs/sign-in)). What you saved before signing in goes up to your account then. A new account is asked its month and year of birth once.

<!-- covers
ui:sign-in screen
lib:account session
ui:sign in with orangecheck on the desktop
-->

## Where your models are {#where-models-are}

Saved models are kept in your browser and privately with your account, so **File › Open** shows them wherever you sign in. Nobody sees a model until you share it. See [Saving, opening and files](/docs/saving-and-files).

## On a tablet or a phone {#phone}

On a touch screen, and in a browser window as small as a phone, the app is laid out for a finger: see [On a phone or a tablet](/docs/phone) for its tools, taps and sheets, and [Simple mode](/docs/simple) for bigger controls still.

### What a phone is told first {#phone-warnings}

A phone gives a browser tab far less memory than a computer does, and starts the app more slowly. So before you wait, Brickworks tells you plainly:

- **A first visit on a phone** says how long it will take as it loads, from how fast the files are coming. Through the long start after the files are in, which holds the page, it says once how long a first start on this phone takes, and that later starts are quicker where the files took a while to come. Later visits start sooner and say nothing.
- **A big model** opened from its page on a phone asks first: *About N parts: on a phone this may close the tab.* **Open it anyway** goes on; **Not now** stays on the page. Every model in the gallery today opens on a phone without asking. On a computer or a tablet nothing is asked.
- **A browser without WebGL 2** is told at once, before the download, with what to do: turn on hardware acceleration, update the browser, or open Brickworks in another browser or on a computer. A model's page still shows its picture and its parts.
- **A browser that will not give the app the memory it needs** is told so, with what to do: close other tabs and reload, or open Brickworks on a computer.
- **On an iPhone or iPad,** Brickworks can start a build of its engine made for Safari there, which starts sooner and asks for less memory. Every other browser starts the usual one.

<!-- covers
ui:a phone asked before a big model opens
ui:the loader's words for a phone and a browser without WebGL 2
ui:the engine an iPhone or iPad starts
-->

## Work on several models at once {#tabs}

Inside the app, **+** opens a model in a tab of its own on the top bar ([Several models at once](/docs/saving-and-files#tabs)). Each browser tab is its own window of the app too: **View › New browser tab** opens another, and each tab has a link of its own, `/app?tab=<id>`, that opens its model again in this browser. When the same model is open in two tabs and you save it in one, the other offers **Reload it**.

<!-- covers
ui:new tab or window
ui:open a tab by link
lib:a session per tab
ui:reload a model saved elsewhere
-->

## When Brickworks is updated {#newer-build}

When a new version comes out while a tab is open, the tab says *Brickworks has been updated* for a moment at its foot, with **Reload**, and keeps it in the bell's list at the top. Press **Reload** when it suits you: the model comes back as it was. Until then the tab saves nothing to your saved models, so it never writes over a newer tab's. The site keeps the last few versions for tabs still open on them; a tab older than those that needs something from its version asks you to reload, saying why.

<!-- covers
ui:newer build banner
lib:newer build
-->

## A notice at the foot of the page {#notice}

Now and then a short notice floats at the foot of every page of the site: a time Brickworks will be down for upkeep, or news. It is in your page's language when one was written for it, else in English, and nothing on the page moves for it. Press **×** to put it away: it stays away in that browser until there is a new one, and when you are signed in, on every device you sign in on. A notice with an end time is gone by itself once it is over.

<!-- covers
ui:the site notice
-->

## The desktop app {#desktop}

> [!NOTE]
> The desktop app comes to Linux first, from [the desktop app's page](/download); macOS and Windows follow once they are signed, so your computer opens them without a warning. Everything on these pages works in the browser today.

The desktop app is the same builder, free like the web app ([Plans](/docs/plans)). It carries every part on disk, so it builds with no network at all. What differs:

- [The desktop app's page](/download) puts the build for the computer you are on first: one button, with its version and size. Under it, each system's card says what it needs and gives its files, so another system's is one press away. A Mac's is one disk image for Apple silicon and Intel alike. On a phone, a tablet or a Chromebook, the page offers the studio in your browser instead.
- On Linux, [the desktop app's page](/download) offers the **AppImage**: allow it to run as a program in its **Properties**, then double-click it. On Debian or Ubuntu the **.deb** puts Brickworks in your menu (`sudo apt install ./Brickworks-…-linux-amd64.deb`, and `sudo apt remove brickworks` to take it away); without FUSE, unpack the **.tar.xz** and run `brickworks` in it. Every file's checksum is on the page.
- A model file double-clicked, or dropped on the window, opens in it: `.ldr`, `.mpd`, Studio's `.io` and LDD's `.lxf`. With Brickworks closed, it opens in a tab beside the models you left open, unsaved changes and all. With Brickworks open, a file or a `brickworks://` link opened from elsewhere opens in a tab of the window you used last, in a moment, and that window comes to the front: a shared model's link opens it there to build from, credited to its link. It is called as its file is, and **Save** writes that file; a new model's first Save asks where, in **Brickworks** in your Documents at first ([On the desktop](/docs/saving-and-files#desktop)).
- If Brickworks closed while opening your last model, the next start begins on a new model instead, and the bell names the one it kept, with **Try again**.
- **File › New window** ([[Ctrl+Shift+N]]) opens a second window with its own model.
- File choosers open where you last used one of their kind, and every export asks where to save.
- **Tools › Settings…**, **Graphics** chooses **Automatic**, **Full** or **Simpler**, from the next start: Simpler has no path tracing and no light bounced between the parts, for graphics that cannot run the full mode.
- **Brickworks › About Brickworks** names every piece of other people's work in it, with its terms, and opens each licence in full. While it loads, the mark shows on the app's dark face.
- On Linux, installed from the .deb, a folder of `.ldr`, `.mpd` and `.io` files shows a picture of each model in Files. The AppImage and the .tar.xz add the same picture-maker when you add them to your apps menu, for the file browsers of Xfce, MATE and LXQt. GNOME's Files runs picture-makers only from the system's own folders, so there the .deb is the one that shows them.
- On Linux, a `brickworks://` link opens in the app: `brickworks://brickworks.diy/m/…` shows that model, `…/m/…/steps` its build step by step, `…/library/…` a set of the library, and `…/app?copy=…` makes your copy, as the same address does in a browser. A page the app has nothing of its own for opens in the browser. Once the app has opened a page of the site in your browser, that browser's **Open in Brickworks**, **Build it** and other links into the studio open in the app, with **Open it here instead** for the browser's studio; a copy the links cannot reach yet leaves your browser as it is. The .deb registers the links. The AppImage offers in the bell, from its first start until you answer **Add it** or **Not now**, to **Add Brickworks to your apps menu**: its entry, icon, model files and links, in your own `~/.local/share`. **Settings › General › Add to apps menu** does the same whenever you like. Move the AppImage (from Downloads to `~/Applications`, say) and its menu entry follows it the next time you start it. From the unpacked .tar.xz, `./brickworks.x86_64 --headless --install-desktop` does the same, and `--remove-desktop` takes it out again. Its menu entry runs the `brickworks` launcher beside the program, so, as from the .deb and the AppImage, a model or link opened while Brickworks is up goes to its window in a moment. With only a link's model view open, a model you double-click opens in Brickworks beside the work you left, and the model view closes once Brickworks is up, as its **Open in Brickworks** does.
- In a model's viewer, **Open in Brickworks** makes your copy in the full app: in a tab of the window already open, or, when none is, in a tab beside the models you left open as Brickworks starts. **Ctrl+Q** closes the viewer.
- A window signed out picks up a sign-in made in another of its windows, with no restart.
- Answer *When were you born?* in one window and every other window signed in with you takes the answer: none asks it again.
- **Tools › Settings…**, **Updates**, **Send crash reports** (on unless you turn it off): when Brickworks crashes, the next start sends the error and the app's last lines to the people who make it. Never a model, a name or what you typed; your home folder and user name are taken out first. Off, nothing is sent. Either way the bell says *Brickworks closed unexpectedly last time*, and, when a report went, what it holds and **Settings**.

<!-- covers
ui:download page
ui:where a chooser opens
ui:save dialog on the desktop
ui:a second open goes to the window up
ui:the boot splash
ui:about and the licences
-->

### Updates {#updates}

The desktop app keeps itself up to date. **Tools › Settings…**, **Updates** chooses how: **Automatic** (the default) puts a new version in place when you quit, **Ask first** waits for you, **Off** asks nothing. The bell's list then says a new version is out, what it changes under it, and **Update and restart**. **Help › Check for updates…** asks at once and says *You're up to date* when you have the newest, **Help › Restart Brickworks** restarts, and **Help › Reinstall Brickworks…** repairs an install, keeping your models and settings. It installs only what its own release signed, never an older version, and puts the old copy back if the new one does not start.

<!-- covers
ui:update notice
ui:check for updates reinstall and restart
lib:the desktop app updates itself
lib:the signed update manifest
-->

### From the command line {#command-line}

The program is `./brickworks.x86_64` on Linux, `Brickworks.app/Contents/MacOS/Brickworks` on a Mac and `Brickworks.console.exe` on Windows; what it is asked comes after `--`:

```sh
./brickworks.x86_64 --headless -- --about                              # which build this is
./brickworks.x86_64 --headless -- --model=castle.ldr --out=copy.ldr    # open a model, write it out
./brickworks.x86_64 --headless -- --thumbnail castle.ldr castle.png 256  # a picture of a model
./brickworks.x86_64 -- --mcp                                            # open the local MCP port
```

With `--mcp` the window listens on `127.0.0.1:8787` for [Claude Code](/docs/claude-code#desktop). A model you save is a file where you choose: the first Save asks, in Documents/Brickworks at first, and the status line names the file it wrote (from your home folder, as `~/Documents/Brickworks/…`, on Linux and macOS), with **Show in folder**. Settings, and the models Brickworks keeps for you before you save them, are in the app's own folder (on Windows, `%APPDATA%\Godot\app_userdata\Brickworks\`).

<!-- covers
cli:a model file's picture
cli:export a model
cli:say which build this is
lib:command socket
-->
