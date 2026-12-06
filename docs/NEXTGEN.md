# Brickworks, next generation: what building should feel like

The owner, 12-06: "Really really build what futuristic next generation software would be and feel like, we literally
will build the best." This page is the bar every rebuild unit works to. It is not a checklist of Studio's features.
Studio parity is the floor, never the goal.

## The feeling
1. **Instant.** Every press answers inside 100 ms and every frame is under 16 ms, on a 5,000-part set too. No
   spinners in the build loop. Opening the studio feels like opening a document, not loading a game.
2. **The model is the interface.** The 3D view fills the screen. Tools appear where the hand is: a compact bar
   beside the selection (turn, colour, copy, hinge, delete, more) and a radial menu at the pointer. Panels show only
   when they help, and get out of the way.
3. **Direct, physical, forgiving.**
   - Grab a part and it moves with the hand.
   - It snaps magnetically to the stud or pin you mean, previewed before you let go.
   - Undo is a timeline you can scrub, not only a key.
   - Nothing you do is ever lost.
3b. **Menus stay; the radial menu and the bar at the selection are shortcuts on top.**
   - The full menu bar is the complete, searchable index of every command. On the desktop app it is the platform's
     own: the macOS system menu bar, and an in-window bar on Windows and Linux. On a wide web window it is one compact
     row inside the slim top bar. On narrow windows and phones it folds into a menu button and the More sheet.
   - Every command is in the menus and the command search; the common ones also have a key. The radial menu, the bar
     at the selection and the tool rail show only the most used commands for what is under the hand.
   - All of them are generated from the one command list, so a command has one name and one key everywhere.
3c. **Adaptive to context, never by moving things.**
   - The interface adapts to what is selected (the inspector and the bar at the selection show what applies), to the
     screen and the input (touch gets bigger targets and sheets, a mouse gets hover and tight panels), and to Simple
     or Full.
   - It never reorders menus or hides items by usage. Self-rearranging menus break muscle memory and make commands
     hard to find; studies of adaptive menus show it. Recent parts, recent colours, favourites and pinned tools live in
     places the person controls.
4. **One system.**
   - One theme, one set of panels, sheets, popovers and fields.
   - One command list behind every menu, toolbar, context menu, phone bar and the command search.
   - The same name for the same thing everywhere.
   - The phone is the same system, scaled, not a second app.
5. **Documents like a pro tool.** Several models in tabs, submodels opening in their own tab with a breadcrumb, undo,
   selection and camera per document, and everything restored when you return.
6. **The builder's hands come first; AI is optional and quiet.** Much of the LEGO community pushes back against AI.
   Every core task is excellent with no AI at all. The person's own AI is an opt-in helper, off until they turn it on:
   no AI button in their face, no AI in the headline, no prompt boxes on first run, nothing that needs it. When they
   do turn it on, it stays subtle (a command they can call, suggestions they can ignore), and every brick it lays is
   checked, undoable and credited. Lead every page and every plan with the building, never with the AI.
7. **Alive.** Models stand, fall and move: physics, motors and mechanisms, played in the studio. A stability view
   shows weak joints as you build, not after.
8. **Together.** Build live with friends: presence, cursors and a shared undo that never steps on anyone. Ask the
   builders in the community about a step and get the answer on the part.
9. **Beautiful output, free.** Path-traced pictures at photograph quality, steps worked out for any model,
   instructions that print as a real booklet, and a share page that loads in a blink.
10. **Everywhere.** The same studio in the browser, on a phone and on Mac, Windows and Linux desktops, built from one
    release.

## How we build it
- Foundations first, in this order:
  1. the design system (themecore);
  2. the command registry (cmdregistry);
  3. the studio layout (studioshell);
  4. documents and tabs (doctabs);
  5. the performance budget (perfmap's causes).
  Features return only on top of them.
- Every unit is judged by a walk of whole tasks in every mode, by eye, beside today's studio and Studio. Passing checks
  is the floor.
- A flaw the owner names is a class: find every instance, and fix the system that makes them.
- Integration happens on branch nextgen, which merges to pre261 and ships when it is coherent and better in every
  mode.
