---
ai: A person's profile and public page (/u/<handle>), following designers, the feed of what they make, notifications, the account menu and the site's settings (profile, appearance, notifications: what you hear of here, by push and by email, and muted models, orangecheck, privacy, assistants, reports).
rules:
  - Following is for people 13 and over.
title: Profiles, following and your feed
nav: Profiles and your feed
description: Make your profile, follow designers, read your feed and notifications, and find the account menu and your settings.
---

Your profile is your page on the site: your models, your builds and what you have earned, at `/u/<handle>` for everybody and at [brickworks.diy/profile](/profile) for you, signed in: **Your profile** in [the account menu](#account-menu) under your avatar.

## Your profile {#profile}

1. Open [brickworks.diy/profile](/profile). The first time, **Make your profile**: a name and a handle (3 to 24 lower-case letters, digits and dashes), then **Make my profile**. Your public page is then `/u/<handle>`. Until it shows something of yours (a model, a build, a list or a set), it asks search engines to leave it out; once it does, it is a page to find. While nothing of yours is in the gallery, the card under your name is **Put your first model where builders see it**: **Share a model** opens the studio's Share, **Build your house in the village** its two-minute guide, and while founding builder places are left it says the next one's number ([founding builders](/docs/village#founders)).
2. **Edit profile** sets your **Name**, **Handle**, **About you**, up to two links, **Across the top** (a model's picture for the banner) and up to three models **Pinned above the rest, in this order**, first in the **Models** tab. **Save** keeps them.

Under your name, **In your studio** are the models your account keeps from the studio ([saved with your account](/docs/saving-and-files)), newest first, each with its name and how many parts it has. Only you see them, and a model there need not be in the gallery. Press one and the studio opens on it, under that name, on any device you are signed in on: on one that has not got it yet, the studio takes it from your account first. With no model kept yet, the row is not there.

Its tabs are **Models**, **Builds**, **Likes** (only when you chose to show them, in [Settings › Privacy](#settings)), **Saved** (the models you saved and [your lists](/docs/lists)), **Collection** ([your sets and minifigures](/docs/my-sets-and-minifigures#tab)), **Insights** and **Achievements**. Saved, Collection and Achievements say *Only you see this tab.* A tab with nothing in it yet says what goes there and how to add it, such as **Find a model to build** under Builds. On somebody else's page a tab with nothing in it is not shown; a page with nothing in any shows Models alone, and where one section is left it is a heading with its count rather than a tab.

![Your profile, signed in: the banner, your avatar, name and handle with Edit profile, Settings and Share, your numbers and achievements, and the tabs Models, Builds, Saved, Collection, Insights and Achievements over your models' cards.](/docs/img/profile-page.webp "brickworks.diy/profile, signed in.")

<!-- covers
ui:your profile page
ui:profile and collection pages
api:GET/POST /api/people
-->

### Your picture {#avatar}

Everybody starts with a minifig made from their handle: a face, hair or a hat and a torso of real parts from the LDraw™ library, the same on every page. You can make your own, or put a picture of your own in its place. The app shows it too: on [Account](/docs/account#account-panel) at the right of its top bar, and beside whoever is in *What came back* when you open it.

**Edit profile › Make a minifig** opens the maker on your minifig, in 3D, built of real parts. Drag it to turn it (or focus it and use the arrow keys; Home turns it back), and press a part of it to open that part's tab. The tabs, in the order a figure is made:

- **Skin**: the LEGO® skin tones, yellow and eight more from light nougat to dark brown, then a few fantasy ones. The head, the hands and any bare skin a print shows (a sun top, shorts) take it.
- **Face**: 65 faces, smiling, laughing, scared, asleep, with glasses, sunglasses, beards and freckles. **Glasses**, **Beards**, **Freckles** and **Two faces** narrow the list; on a two-faced head, **Show the other face** turns it round.
- **Hair and hats**: 54 hair pieces (short, long, curly, tied up) in a hair colour or any colour, and 54 hats, helmets and headgear. Hair you shaped yourself in the studio comes first, under **Your own** ([Make a mould](/docs/figures-and-prints#mould), signed in): it sits on the head as the hair it was shaped from does, in the colour you choose. Until you have made one, a line there says how. Choose one of your own and **Remove** takes it off your account, to make room or tidy up; the studio keeps its copy, and a minifig wearing it wears the hair it was shaped from instead.
- **Torso**: plain or one of 49 prints, in any colour; each print keeps its own colours.
- **Arms and hands**: the arms' colour, or **Each arm its own colour**; the hands' colour, or your skin.
- **Legs**: plain, printed hips, shorts, short legs, dresses and skirts, the hips and **Each leg its own colour**.
- **Accessories**: at the **Neck and back** a cape, scarf, backpack, air tanks and more; in the **Right hand** and the **Left hand**, 53 things to hold: tools, a cup, food, a phone, a camera, a flag, a wand, a brick.
- **Pose**: Standing, Waving, Cheering, Thinking, Sitting, Walking or Pointing, then each joint: the head, each arm and each hand.
- **Background**: scenes, gradients, the site's colours or any colour, and whether your picture shows **Head and shoulders** or the **Whole figure**.

Every tab has a search, and each choice is a picture of the part in the colour you chose. **Undo** and **Redo** ([[Ctrl+Z]], [[Ctrl+Shift+Z]]) step through every change; **Surprise me** makes one at random, keeping each tab you locked with **Keep when surprised**; **Start from…** offers eight figures to begin with. Beside the figure, your picture at the sizes the site uses (beside a comment, on a card, on your profile) on a light page and a dark one. **Save** makes it your avatar; **Change your minifig** opens the maker on it again, as you made it. A minifig saved in the maker before it was in 3D opens as the same figure.

![Make your minifig: the figure in 3D on its background, Undo, Redo, Turn back, Surprise me and Start from…, the picture at its sizes on a light and a dark page, the tabs Skin to Background with the skin tones open, then Save and Cancel.](/docs/img/profile-minifig.webp "Edit profile › Make a minifig.")

**Edit profile › Choose a picture**: a JPEG, PNG or WebP up to 8 MB and at least 120 pixels a side. Drag it in the circle, and zoom with the buttons, the wheel, two fingers or [[+]] and [[-]]; **Use this picture** keeps it. Your minifig and a picture are alternatives: whichever you saved last is your avatar. **Remove the picture** (or **Remove your minifig**) goes back to the minifig made from your handle.

<!-- covers
ui:your own picture as your avatar
ui:a minifig of your own as your avatar
ui:hair of your own in the site's minifig maker
lib:your own moulds on your account
-->

### Achievements and insights {#achievements}

Under your numbers are your achievements, for everybody to see: each challenge your models won, then your level on each track, the highest first.

| Track | What counts | Its levels |
| --- | --- | --- |
| **Designer** | models you listed in the gallery | 1, 3, 10, 25, 50, 100 |
| **Built** | builds of your models finished to the last step | 1, 10, 50, 100, 500, 1,000 |
| **Builder** | photos you posted of your real builds | 1, 5, 10, 25, 50 |
| **Remixed** | remixes of your models | 1, 5, 25, 100 |
| **Tested** | your models marked [Tested](/docs/sharing#tested) | 1, 5, 10, 25 |
| **Challenger** | [challenges](/docs/challenges) you entered | 1, 3, 6, 12 |

The **Achievements** tab shows every track: your level, how many more reach the next and what gets you there. Reaching a level is a [notification](#notifications). **Insights** (*How your models are doing* on your own `/u/` page) says, for you alone, how each of your models is doing, each number set against the same number of days before it, in whole days up to yesterday.

<!-- covers
ui:achievements on a profile
lib:achievements with levels
ui:your achievements tab
ui:your models as a designer
lib:a designer's numbers against last month
-->

## First steps {#first-steps}

After a first sign-in and the age question, **First steps** helps you start: **Make your profile**, **What do you build?**, and **Designers and models to start with**. The kinds you choose come first in the last step: choose castles and its six models are the gallery's top castles, then anything else once the castles run out. Each can be skipped; **See your feed** or **Done** ends it.

If you signed in to do something, such as liking a model or following a builder, that is done first. **First steps** is then offered in a note at the foot of the screen; press **First steps** there to open it. The same happens when you sign in from the header on a page you came to use, such as a model's page or Share a model: only the age question comes first, and the page is yours again. From the header on the home page, your profile or your feed, **First steps** opens at once.

### A name before your first comment {#name-first}

Your comments, replies, posts in Talk, photos of your builds and shared models go out under your profile's name, so people know who said it and can follow you. If you have no profile yet, **Post** (or **Share it**, or sending a photo) first asks for a name and a handle, in the same **Make your profile** step. What you wrote stays in its box while you answer. **Make my profile** posts it under your new name, and your earlier comments show that name too. **Skip** posts it as *A builder*; the next time you post, you are asked again. Accounts under 13 have no public profile, so they are never asked.

![Make your profile over a model's comments, at 390 px: a name and a handle, Make my profile and Skip, and the model's page dimmed behind it.](/docs/img/name-first-phone.webp "Asked once, before a first comment.")

<!-- covers
ui:first steps after a first sign-in
-->

## Follow {#follow}

**Follow** on a designer's page or a model's page puts what they make in your feed; it then reads **Following**, and pressing it again stops. Your profile counts who you follow and who follows you.

**More like** on a designer's page (on yours, *Designers like you*) lists up to six designers whose models share the most with theirs: themes, tags and parts, never you or anyone you follow already. **Share** on a profile opens the sheet a model's page has.

<!-- covers
ui:follow a person and the count on Account
lib:follows and the feed
ui:more like on a profile
lib:more like a designer
-->

### Block someone {#block}

**Block** in the **More** menu on a person's profile, or beside one of their comments, blocks them after one question. Their models leave your gallery, feed and search, and you hear nothing more from them. Their comments on your models are hidden from everyone but them. Follows between you end both ways, and neither of you can follow, like, comment on, reply to, remix, put in a collection or `@`-name the other. Their remixes and public collections leave your model's page, for everyone. They are never told: if they try, they see only that it can't be done.

**Settings › Blocked people** lists everyone you blocked, with **Unblock**. Unblocking brings back their models and comments, but not the follows. The site's owner sees only how many people blocked an account, never who.

<!-- covers
ui:block a person
lib:blocking a person
-->

## Your feed {#feed}

[brickworks.diy/feed](/feed) is what the people you follow made, newest first: new models, new versions, photos of builds, and models added to lists you follow. Your own work is in it too, as soon as you post it: a model you list in the gallery, a new version of one, a photo of your build, a challenge entry, each said *You shared…* and never counted as new. With nothing new from anyone else it shows **Latest on Brickworks** and designers to follow under your own. The home page's **Following** tab is the same feed. In the app, the number on the bell (beside your picture at the right end of the top bar) says how many posts are new, and its list has a line for them with **Open**, which opens your feed.

<!-- covers
ui:your feed page
lib:latest on Brickworks and designers to follow
ui:the app's Account count
-->

## Notifications {#notifications}

[brickworks.diy/notifications](/notifications) says what happened to your models, grouped by model, newest first: comments, replies, [mentions](/docs/model-pages#mentions), photos of builds, remixes, and how many liked it that day. **Your achievements** are a group of their own, and so is each [challenge](/docs/challenges#told). News from Brickworks, such as a new feature or planned upkeep, is a group of its own too, marked *From Brickworks* (and *edited* if it was changed after it went). So is each [Talk](/docs/talk) thread you follow or that names you. When someone starts following you, *Juno Park started following you* is told in **New followers today**, a group of the day's follows, each line opening their page; only you are told, and nobody's list of followers is shown anywhere. This starts once you were asked about the day's email when you first listed a model (whatever you answered), or once you tick **People who start following you** in [Settings](#settings). Opening it clears the count on the bell beside your avatar; **Mark all read** clears them all.

### Reply where you read {#reply}

A comment, a reply, a mention or a post in Talk has **Reply** under it. It opens the box right there, the same box as [everywhere on Brickworks](/docs/gallery#composer): [[Ctrl]]+[[Enter]] or **Post** posts, and [[Esc]] closes it. A reply to a comment goes into that comment's thread on the model's page, and a reply to a post in Talk goes into its thread. Once it is posted, the line says **Replied**, your reply shows under it, and **See your reply** opens it on its page.

![Notifications at 1280 px: a fan's comment on the sports car with Replied beside it, the designer's reply under it with See your reply, and Reply.](/docs/img/notifications-replied.webp "Replied, from Notifications.")

Each group has **Done** (the tick) and **More**:

- **Done** takes the group out of your count and out of the inbox into **Done**, at the top of the page beside **Inbox**. Anything new about it brings it back, with only what is new. **Mark all done** does it to everything at once. Each says so at the foot of the window, with **Undo**.
- **More › Mute this model**: nothing about that model reaches you any more, here, by push or by email, until you unmute it in [Settings](#settings) (or from the model's own page: **More › Unmute notifications**). A model's page has **More › Mute notifications** too.

Which kinds come here at all, and which by push or by email, is yours to choose in [Settings › Notifications](#settings).

![Notifications: Inbox and Done, Mark all read and Mark all done, then a group a model with its picture, newest first: the sports car's comment, likes and a build's photo, a reply on the corner shop, a remix, a challenge's last days and a mention, each with Done, Reply under a comment, and the Show list beside them.](/docs/img/notifications-page.webp "brickworks.diy/notifications.")

![Notifications on a phone: the same groups, each with its picture, its name, Done and More, and its rows under it.](/docs/img/notifications-phone.webp "On a phone, at 390 px.")

<!-- covers
ui:notifications page
lib:notifications apart from the feed
ui:an announcement on a person's Notifications
ui:notifications done
ui:mute a model's notifications
lib:a response reaches the member
-->

## The account menu {#account-menu}

Signed in, your avatar at the top right of every page opens your name and handle (or your address, before you make a profile), **Your profile**, **Your models** (your profile's Models tab), **Settings**, **Beta hub** (for a [beta tester](/docs/beta)) and **Report a bug** while the beta is open, and **Sign out**: the same rows as the studio's account menu, under the same face. Your saved models and your lists are tabs of your profile; the theme, **Send feedback**, Plans and the desktop app are in every page's footer. On a phone the same avatar holds the site's menu too.

Your face is the same in the studio and on the site: the picture you choose on Edit profile, else the minifigure made from your handle, else, before you make a profile, the minifigure made from your address. Its first letter shows on its colour only while it loads.

The bell just left of your avatar (beside it on a phone too) carries what is new for you, as the studio's does: your avatar carries no count. It opens **Newest**, your five newest [notifications](#notifications), each with its picture, the first five of the page: one opens its place, the comment or the photo itself. Looking at them there does not count them as seen. Under them, **All notifications**, and **Your feed** while something is new in it.

![The account menu open under the avatar: your name and handle, Your profile, Your models, Settings and Sign out, the studio's rows.](/docs/img/profile-menu.webp "The account menu, the same as the studio's.")

<!-- covers
ui:the account menu
ui:the account menu's newest five
-->

## Settings {#settings}

[brickworks.diy/settings](/settings), from the account menu, is in sections a click apart: **Account**, **Appearance**, **Notifications**, **Privacy**, **Assistant**, **Beta** (while it is open) and **Your reports**, listed down the side (a row of tabs on a phone), one shown at a time, each setting a line of words beside its control. Something on or off is a switch. An address ending in a section's name (`/settings#notifications`) opens that section.

- **Account**: **Profile** (**Edit profile**), how you sign in, **Sign out** and **Delete account**.
- **Appearance**: **System**, **Light** or **Dark**, kept in this browser and with your account.
- **Notifications**: **On this device**, **Notify me on this device** shows what you choose to have pushed (below) as this device's own notification within the minute: at first replies to your comments and mentions of you. Your browser asks whether to allow it only once you tick it, and each device you use is chosen on its own; signing out there, from any page, stops it there, and so does that sign-in ending any other way. **Turn off on every device** stops it everywhere at once, a phone left somewhere included. Several notifications about one model, or one thread of Talk, within three minutes come as one, which says how many more. On an iPhone or iPad (iOS 16.4 or later), [add Brickworks to your Home Screen](/docs/web-and-desktop#install) first and turn it on there: it opens in the studio, so open its menu, **Back to brickworks.diy**, then **Menu › Settings**. **Install Brickworks** is here too while your browser offers it.
  **What you hear of, and where**: a row for each kind (comments on your models, replies to your comments, mentions of you, photos of builds of your models, remixes, likes, new posts in Talk threads you follow, challenges, who won one you entered or voted in, levels of achievements, news from Brickworks, people who start following you) and a box for each place: **Here** (the bell, and your [notifications](#notifications)), **Push** (each device you turned on) and **Email** (one email a day at most, from the address sign-in codes come from). Everything comes here until you untick it; push is replies and mentions until you tick more; email is off until you tick it, or until you said yes when you first listed a model in the gallery (*Email me once a day when someone comments, makes their own version or follows me*, under [List it in the gallery](/docs/sharing#share)), which ticks comments, remixes and new followers for you. Every one of those emails has **Unsubscribe**, which stops them all in one press, and your mail app's own unsubscribe button works too. Untick a kind everywhere and you do not hear of it at all. Each box says what it did under the grid.
  **Your feed by email**: in the same email, new models and versions from people you follow.
  News from Brickworks by email is **This week on Brickworks** (the week's new builds, the challenge and what Talk talked about) and now and then a new feature or planned upkeep, at most once a week as a rule. The box beside the [age question](/docs/sign-in#age) sets it too. Every one of those emails has an **Unsubscribe** link, and your mail app's own unsubscribe button works too.
  **Muted models**: the models you muted, each with **Unmute**.
- **Notifications**: **On this device**, **Notify me on this device** shows what your [notifications](#notifications) tell you, a comment or a reply, a mention, a photo of a build of your model, a remix, a challenge's result or a new post in [Talk](/docs/talk#thread), as this device's own notification within the minute. Your browser asks whether to allow it only once you tick it, and each device you use is chosen on its own; signing out there, from any page, stops it there, and so does that sign-in ending any other way. **Turn off on every device** stops it everywhere at once, a phone left somewhere included. Several notifications about one model, or one thread of Talk, within three minutes come as one, which says how many more. On an iPhone or iPad (iOS 16.4 or later), [add Brickworks to your Home Screen](/docs/web-and-desktop#install) first and turn it on there: it opens in the studio, so press the Brickworks mark at the top left for the home page, then **Menu › Settings**. **Install Brickworks** is here too while your browser offers it.
  **By email**: the daily email, every box off until you tick it. **Email me when somebody comments on a model I shared**, and in the same email what came into your feed: new models and versions from people you follow, photos of builds, remixes of yours. At most one email a day.
  **Email me Brickworks news** is off until you tick it (or ticked the box beside the [age question](/docs/sign-in#age)): **This week on Brickworks**, the week's new builds, the challenge and what Talk talked about, and now and then a new feature or planned upkeep. Every one of those emails has an **Unsubscribe** link, and your mail app's own unsubscribe button works too.
- **orangecheck**: **Link orangecheck** to sign in with it as well as your email; **Unlink** to stop. Each first sends a code to your email to confirm it is you, unless you signed in with one in the last five minutes, and your email is told. Where signing in made you an orangecheck account, **Claim your orangecheck account** is here too ([claim it](/docs/sign-in#claim)).
- **Privacy**: your age answer, **Show on my profile whom I follow**, and **Show on my profile the models I liked** (the Likes tab).
- **Assistants**: the AI apps that can work in your Brickworks tabs ([the connector](/docs/connector)).
- **Your reports**: **Send feedback**, and each report you sent with where it stands and our answer ([feedback](/docs/feedback#yours)).
- **Sign out** and **Delete account**, under Account ([your account](/docs/account#delete)).

While the [beta](/docs/beta) is open, **Beta** comes after Assistant.

![Settings: its sections down the side, Account, Appearance, Notifications, Privacy, Assistant and Your reports, and Account open: Profile with Edit profile, orangecheck with Link orangecheck, Sign out and Delete this account, a line each.](/docs/img/settings-page.webp "brickworks.diy/settings: one section at a time.")

![Settings › Notifications: Notify me on this device as a switch, then What you hear of, and where: a row for each of the eleven kinds, from comments on your models to news from Brickworks, each with a box for Here, Push and Email, then Your feed by email's switches and Muted models with the boat and its Unmute.](/docs/img/settings-kinds.webp "Settings › Notifications: each kind here, by push, by email, or not at all.")

![The same grid on a phone: each kind's words, and its three boxes, each a finger's size.](/docs/img/settings-kinds-phone.webp "On a phone, at 390 px.")

<!-- covers
ui:your settings page
ui:what you hear of in settings
lib:what you hear of and where
ui:likes on a profile
ui:theme choice
ui:this device's notifications
lib:push sent to devices
lib:push subscriptions
-->
