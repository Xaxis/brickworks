---
panels: TogetherDialog
tools: point_at
ai: Build together puts several people on one model live, by a link, each in their own browser: each sees the others' parts, pointers and selections in their colours, can point a part out to everyone (Alt+W, for 5 seconds), can follow another's view, and can pin comments to parts. On a shared model's viewer, Build together deals the model out among up to four phones by a code, to build in real bricks.
rules:
  - Undo takes back only a person's own changes.
  - The chat, and comments in a session, are for people 13 and over.
  - Someone sent the link can join with a name alone, no account and no code. A guest builds, points and follows, and nothing else: they see no chat and no comments and send none, never publish, and are never shown anyone's email. Their name is shown only to the others in the session.
  - The person who started a session can take anyone out in one press (their parts stay, named as theirs, unless taken away) and can turn the link off so nobody new joins.
  - Comments pinned to parts are kept in the model's file.
  - Someone in a session can send the others only words and parts.
  - A session opened to watchers has a page of its own, /live/<watch>; a watcher sees each part land and chats, and never changes the model. Only the designer gives a watcher who asked to build a seat.
  - Starting or joining a session is the person's own: an assistant sends them to Share › Invite to build (or Tools › Build together…), where they start one and send its link; no tool opens one, and it never says one cannot be had.
title: Build together
nav: Build together
description: Design one model with other people, live, each in their own browser; or build a shared model in real bricks together, each on their own phone.
---

There are two ways to build with other people:

- **Design together**: everyone works on the same model in the app at once, each in their own browser. **Share › Invite to build**, or **Tools › Build together…**.
- **Build a shared model together** in real bricks: each of you on your own phone gets a share of it to build, with no account. **Build together** on [its viewer](/docs/model-pages#viewer).

## Design together {#design}

**Share › Invite to build** (or **Tools › Build together…**) puts the model on your baseplate in front of others, live. Each of you sees the others' parts go down, move and change colour as it happens, and their pointer with their name and the parts they have selected, each person in their own colour.

The session never covers the model. It is a tab of the right column, **Together**, beside the **Inspector**: who is in it and the chat, while you keep building. While a session is live, the others' faces stand beside **Share** in the app bar, each in their colour, the ones away dimmed, and **+2** past three. Press them to bring the Together tab back; press **Inspector** to see what is selected again. The session goes on either way. On a phone, Build together is a sheet from **More**.

<!-- covers
ui:build together
lib:building together
api:POST /api/together
ui:a Build together link's page
ui:Build together asks a nameless builder's name
-->

### Start a session {#start}

1. **Share › Invite to build** starts a session and opens its tab. (Or **Tools › Build together…**, then **Start a session**.)
2. **Copy link**, and send it to whoever you are building with. It opens a page of its own (`/together/<secret>`): your model in 3D as the session began, its name and how many parts, who invites them, and **Join the build**. They join with just a name, or signed in, until you end the session.
3. The tab lists who is in, each with their face in their colour, *here* or *away*, and how many parts each has put down. Someone in with a name alone is marked *(guest)*, and when a guest's first part lands the status line says so. Beside each, the eye follows their view and × removes them.

**Take someone out** with their ×: one press, and the link no longer lets them in, nor a guest from the same device or address. What they put down stays, named as theirs; **Take their parts away**, under the link, takes it all off in one step your Undo puts back. **Turn off**, beside **Copy link**, stops anyone new joining by the link, with an account or without; whoever is in builds on, and **Turn on** opens it again. The tab and the link's page say when it is off.

<!-- covers
ui:a guest joins with just a name
ui:a guest signs in mid-session
-->

![A stranger's studio, opened from the link signed out: Build together's tab asks "What should the others call you?" over who invites them to build what, with Join the build and Sign in instead.](/docs/img/together-guest.webp "Joining with just a name")

![The right column's Together tab beside the Inspector, before a session: what building together does, Start a session, and a box to paste a link someone sent you with Join.](/docs/img/together-tab.webp "Build together, beside the Inspector")

### Join {#join}

Open the link someone sent you: its page shows the model, whose build it is and **Join the build**. Press it, and the studio opens on the build. Not signed in, you need no account: from the moment the studio opens, over an empty baseplate, never a model of the studio's own, the session's tab says whose build of what you are invited to and asks **What should the others call you?** Type a name and press **Join the build**, and you are in. Your name is checked as a profile's is (no web address or email, nothing the gallery does not show), is shown only to the others in the session, and goes with it. As a guest you build, point parts out and follow; the chat stays closed to you until you sign in and answer the one question Brickworks asks everyone. **Sign in to chat**, under the chat's note, signs you in without leaving: you stay in the build with the same model, what you put down as a guest stays named as yours, and from then on you are in it with your account, the chat open once you have answered that question. **Sign in instead** signs you in first ("Sign in to join Ann’s build of “Kingfisher Lock”"). Or, signed in, paste the link in **Tools › Build together…** under **Or paste a link someone sent you**, and press **Join**.

In a window too narrow for both side columns at once (a tablet, a small laptop), you land on **Parts**, ready to build: the others' faces are beside **Share**, the session's tab waits on the right-hand rail, and the status line says so.

Joining someone else's session with no profile name yet, the session's tab asks once, in one field, **What should the others call you?** (never in a session you started) What you type is saved as your profile's name (change it any time in your account), and the others see you by it at once. **Not now** leaves you as "Builder 2" and is not asked again on that device. Nothing of your email address is ever shown.

The page says so when a link opens nothing: one copied short, a build its designer has ended, or one you were taken out of. Its address holds the session's secret, so it is never kept, listed by search engines or passed on to sites it links to.

![A Build together link's own page: the lighthouse in 3D beside its name, who invites you, 84 parts, Live now, and Join the build.](/docs/img/together-invite.webp "A Build together link's page")

### While you build {#while}

- **Undo takes back only your own changes**, never someone else's.
- **Point a part out**: put the pointer on it and press [[Alt+W]], or right-click it and choose **Point it out to the others**. Everyone in the session sees it outlined in your colour with your name over it for 5 seconds, and their status bar says who points at what. [[Esc]] takes yours back from everyone; on someone else's screen, Esc puts theirs away. Your Claude can point one out too, named as yours ([point_at](/docs/mcp-tools)).
- **Follow** (the eye beside a name) puts your view where theirs is and keeps it there as they turn it; a bar over the view says *Following* with **Stop**. Moving the view yourself stops it too.
- The chat fills the Together tab under who is in it, for people 13 and over.
- Someone you build with can send you only their words and parts, never anything that runs.
- A part someone made comes to you as theirs. If an older version of Brickworks gave it the same name as one you made, it is kept under a name of its own, and yours stays yours.
- A reload goes back into the session by itself and sends what you had just changed. So does closing the tab: what you had just changed is sent as it closes, or, if it could not be, the next time you open Brickworks. Leaving ends nothing for the others, even if you started the session.

### Comments on parts {#comments}

**Tools › Comments…** (or right-click a part, **Comments…**) opens the Comments tab in the right-hand column, beside the Inspector, with the model still in reach. Click the part the comment is about, write in **Say something about this part**, and press **Post**. A numbered dot in your colour stands over the part and moves with it. Press it to read the comment, and **Resolve** when it is done with; [[Ctrl+Z]] brings it back. The Comments tab lists them all, each with **Show**; tick **Show resolved** for the resolved ones, each with **Open again**. Its **×** closes the tab; the comments stay on their parts. On a phone it is a sheet under the model.

Comments are kept in the model's file, so saving, opening and sharing by link keep them; a shared model's page does not show them. In a session everyone 13 and over sees them as they are pinned.

### Open it to watchers {#watch}

**Open to watchers**, at the end of the row with End the session, gives the session a page anyone can watch, at `/live/<name>`. **Copy watch link** to send it. While you build it is listed first on the home page, under *Building now*, and on your profile. The panel says how many are watching.

![A build being watched at /live/<name>: Building now over its title and its designer, how many watch with Ask to build and Copy link, the model in 3D as it stands, and the chat beside it with who is building.](/docs/img/live-watch.webp "Watching a build: each part lands as it is put down.")

![Building now, first in the home page's feed: a card for each build open to watchers, with Live on it, its title, who is building it and how many watch.](/docs/img/live-listing.webp "Building now, on the home page.")

- Watchers see each part land in 3D as you put it down, and the chat beside it. Signed in, anyone 13 or over can chat with you there; you read their lines in the panel's chat as you read your builders'.
- **Ask to build** on the watch page asks you for a seat. The panel shows *Wren asks to build* with **Give a seat**. Once you give one, their page offers **Build with them now**, which opens the session in their studio. **Remove** takes them out again.
- Nothing a watcher does changes the model. Their page has no way to, and the server refuses it.
- **Close to watchers** closes the page (it says so) and takes the build off the lists; the session goes on.

<!-- covers
ui:watching a build live
ui:building now listed
-->

### End it {#end}

**End the session** (you started it) or **Leave** (you joined). The model stays yours. If the session was open to watchers and the model is shared, ending it keeps where it got to as a version in the model's log, as **Share progress** does.

> [!NOTE]
> {{desktop none: The desktop app is coming soon. It will join ;; linux: The desktop app, out for Linux, joins}} a session by the same link, or with `--together=<secret>` at start-up.

## Build a shared model together {#party}

Up to four people can build one shared model in real bricks at once, each on their own phone, tablet or computer, with no account.

1. Everyone opens the model's viewer (`/app?view=<id>`: on its page, **View in 3D**, then **Open in the studio** on the 3D view) and presses **Build together** beside **Build it**. Each can give a name in **Your name (you can leave it out)**, or be *Builder 2*.
2. One of you presses **Start a build** and gets a code of four letters and numbers.
3. The others type it under **Code** and press **Join**.
4. When everyone is in, the one who started presses **Start building** (*Start building: 3 phones*).

![Build together on a shared model's viewer: what it does, a box for your name, Start a build, and a box for a code with Join.](/docs/img/build-party.webp "Build together, on a shared model's viewer.")

Brickworks deals the model out: each sub-assembly whole to one person, and the main build cut into runs of its steps when there are more people than parts. Each person's Build it then has only their own steps, and along its top everyone's progress (*Mia 4 of 9*). Done first, you wait on your last step, built. When everyone is done, everyone is shown the last step, which puts the parts together: the others' parts outlined where they go on.

**Close** mid-build puts the card back, with **Back to building** and **Leave the build**. Join again with the same code, kept on that device, and you are back on your own share where you left it. A build lasts a day.

<!-- covers
ui:build party
-->
