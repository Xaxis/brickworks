---
ai: Signing in, with no password: an email code, Google, GitHub or orangecheck. Signing in any way but orangecheck also makes the person an unclaimed orangecheck account, which nobody can sign in to or pay into until they claim it from Settings › orangecheck (one press; a code first unless they signed in with one in the last five minutes; it opens ochk.app). A new account answers the age question once; accounts are for 13 and over.
rules:
  - Brickworks accounts are for people 13 and over; a younger builder builds on a parent's or guardian's account.
title: Signing in
nav: Signing in
description: Sign in with a code by email, Google, GitHub or orangecheck, the orangecheck account signing in makes and how to claim it, and the age question.
---

Signing in keeps your models, your collection and your profile with you, on the site and in the app: a browser signed in to one is signed in to the other. There is no password. Building in the studio needs no account, nor does sharing a model by link ([Share with no account](/docs/sharing#no-account)): the app asks only for what needs one (listing a model in the gallery or putting your name on it, Build together, asking the builders, connecting Claude), saying what it is for, and what you saved before signing in goes up to your account then, with the links this browser shared. On the site it is **Sign in** at the top right; in the app, **Account** at the top right.

## Sign in {#sign-in}

1. Type your email address and press **Email me a code**. Signing in makes your account if you have none.
2. Type the six-digit code from the email and press **Sign in**. It works once, for ten minutes; if it has not come, look in spam, or ask for a new one.

Or press one of the buttons under it:

- **Sign in with Google** or **Sign in with GitHub**: you sign in there and come back to the page you were on, signed in. Brickworks asks either for your email address alone, and only one it has verified, so it is the same account a code to that address signs you in to; a new address makes a new account. Google takes a Gmail address or your organisation's Google Workspace one; for any other address, use a code. The first time GitHub signs in to an account you already have, it asks once for a code to the address. Signed in this way many times in a few minutes, from one account or one network, you are asked to wait a few minutes; a code still signs you in.
- **Sign in with orangecheck**: it opens its own window and takes a Bitcoin wallet, email, Google or GitHub, and Brickworks gets an id for you, not your address.

In the desktop app each opens in your browser and comes back to the app.

![The site's Sign in to Brickworks dialog: the Email box with Email me a code, then Sign in with Google, Sign in with GitHub and Sign in with orangecheck, and the line You also get an orangecheck account, yours to claim, with What is that?](/docs/img/account-sign-in.webp "Signing in on the site: a code by email, Google, GitHub or orangecheck.")

You stay signed in on that device until you sign out. [Settings](/settings) › **How you sign in** lists each way that signs you in: a code to your address always does. **Unlink** takes Google or GitHub off, signs out wherever it signed you in, and disconnects any AI app you connected while signed in with it; **Link again** puts it back, after a code to your address unless you signed in with one in the last five minutes. Either one emails your address to say so. To sign in with orangecheck as well, [Settings](/settings) › **orangecheck** › **Link orangecheck**, after such a code too.

<!-- covers
ui:sign in with google
ui:sign in with github
api:GET /auth/google
api:GET /auth/github
api:POST /api/otp?op=way_take
api:POST /api/otp?op=way_bind
api:GET /api/otp?op=ways
ui:how you sign in
api:POST /api/otp
ui:sign in with orangecheck
api:POST /api/orangecheck
lib:site sign-in
-->

## Your orangecheck account {#orangecheck}

Signing in with a code, Google or GitHub also makes you an [orangecheck](https://ochk.io) account, as the line under the buttons says: at your first sign-in once you are 13 or over, and only once. There is nothing to tick, so it is an account for who you are and nothing more: nobody can sign in to it or pay anything into it until you claim it.

- orangecheck keeps an id for you made from your Brickworks id, your address only as a keyed hash, and no record of when you sign in. Brickworks gets back that account's id and nothing else about you.
- Your address goes with it: as one you showed is yours, when you signed in with a code in the last five minutes, and otherwise as one orangecheck checks itself. orangecheck keeps it for you until you claim it.
- If orangecheck is slow or down when you sign in, you are signed in all the same, and the account is made at a later sign-in.
- Deleting your Brickworks account deletes it too, unless you have claimed it ([what is sent, and kept](/privacy#signing-in-with-orangecheck)).
- If you sign in with orangecheck itself, Brickworks makes no account for you, and there is nothing to claim.

### Claim it {#claim}

1. Open [Settings](/settings) › **orangecheck** and press **Claim your orangecheck account**.
2. Unless you signed in with a code in the last five minutes, type the code we email you and press **Confirm**. That goes straight on, with no second press.
3. [ochk.app](https://ochk.app) opens in a new tab with a link made for you at that press. It works once, for 15 minutes; press Claim again for a new one. If your browser blocks the tab, press **Open orangecheck**, which appears beside the button instead.

Once claimed, it is yours: you sign in to it at ochk.app, use it on other sites, and keep it or delete it there.

![Settings, orangecheck: Link orangecheck, then Your orangecheck account: Brickworks made it for you when you signed in, and until you claim it nobody can sign in to it or pay anything into it; claiming it makes it yours, to sign in to at ochk.app and keep or delete there; and the button Claim your orangecheck account.](/docs/img/account-orangecheck-claim.webp "Settings › orangecheck, for an account signing in made one for.")

<!-- covers
api:GET /api/account
ui:claim your orangecheck account
api:POST /api/account?op=claim
-->

## The age question {#age}

A new account is asked its month and year of birth, once, and the date itself is not kept. In the app it comes right after the code, over whatever asked you to sign in, and that (publishing, Build together) carries on once it is answered. Brickworks accounts are for people 13 and over. An answer under 13 deletes the account just made, with its email address, and says to ask a parent or guardian to sign in with their own email and build with you. The browser or computer keeps only that it was told, so it says so at once the next time.

Beside the question is one box, **Tell me about challenges and new builds, once a week**. It is unticked until you tick it. Ticked, you get **This week on Brickworks** by email: the week's new builds, the challenge and how long is left to enter, and what Talk talked about, at most once a week. It is the same choice as **Email me Brickworks news** in [Settings](/docs/profiles#settings), where you can change it any time, and every one of those emails has an **Unsubscribe** link. Nothing is kept from the box unless the answer lets you in.

<!-- covers
ui:news asked at sign-up
ui:age question
api:POST /api/account?op=age
-->
