---
ai: Using Brickworks with the keyboard alone, What's This? (Shift+F1), Search commands and parts (Ctrl+K), the keys sheet's search, a bigger interface (85 to 150%) and reduced motion; a screen reader in the desktop app ({{desktop none: coming soon ;; linux: out for Linux, and for macOS and Windows once signed}}); and how the website and these docs meet the same needs.
rules:
  - In a browser the app draws its own controls, which a screen reader cannot reach; its keys all work.
title: Accessibility
nav: Accessibility
description: Use Brickworks with the keyboard alone, a bigger interface and less motion; ask any control what it does; the website and these docs with a screen reader.
---

Brickworks can be used with the keyboard alone, at a bigger size and with less on the screen moving, and it can tell you what any control does. **Interface size** and **Reduce motion** are in **Tools › Settings…** ([[Ctrl+,]]); the rest is in the **Help** menu.

## The keyboard alone {#keyboard}

![The Parts tab with one part's tile marked at its four corners, outlined here as 1: where the keys are, moved there with the arrows.](/docs/img/accessibility-keyboard.webp "The arrows move the keyboard's focus through the part tiles; Enter takes the part.")

1. Press [[Tab]]: the keys go from the model into the window's controls, and a ring shows where they are.
2. [[Tab]] and [[Shift+Tab]] move through the window in the order it is drawn: the menus and buttons along the top, the tool bar, the left panel (its tabs, the parts and their colours), the model itself, the view cube's buttons, the inspector and the timeline. On the model the ring goes round the view and the keys are the model's: the arrows turn it, or move what is selected. The arrows move along the top bar and the tool bar, and through the parts. [[Enter]] or [[Space]] presses a button. [[Tab]] never folds a panel; [[Ctrl+\]] does.
3. On a part's tile, [[Enter]] takes the part into your hand, aimed at the middle of the view. Move the view with its keys ([The view](/docs/the-view#camera)), then [[Enter]] puts the part down; the status line says so.
4. [[F6]] goes from one part of the window to the next: the top bar, the tool bar, the left panel, the right panel, the timeline and the model; [[Shift+F6]] goes back. In a browser, which keeps [[F6]] for its address bar, it is [[Ctrl+F6]].

Every command has a place in the menus, and [[Ctrl+K]] (**Search commands and parts**) runs any of them by name: type *mirror* or *steps* and press [[Enter]]. The keys sheet ([[F1]]) lists every key, and its box finds one: type *hinge*. The **?** at the model's foot shows the key strip, the commonest keys along the model's foot, each until you have used it three times; **?** or **View › Panels › Key strip** hides it again, or brings them all back.

<!-- covers
ui:accessibility
-->

## What's This? {#whats-this}

![What's This? on the toolbar: a box under the Snap chooser naming Snap and saying what it does.](/docs/img/accessibility-whats-this.webp "Help › What's This? (Shift+F1): the next click says what a control does instead of doing it.")

Press [[Shift+F1]], or choose **Help › What's This?**, then click any button, field, chip or panel. Instead of doing what it does, it says so in a box beside it, with whether it is on now and why it is greyed when it is. Over the model, it says what the tool in use does there. [[Esc]], a right click or [[Shift+F1]] again stops asking.

<!-- covers
ui:what's this
-->

## Size and motion {#size}

![The Brickworks window at Interface size 150%: the top bar, the tool bar, the parts browser's tiles and colours and the words all half as big again, the inspector folded to its strip to give the model room.](/docs/img/accessibility-size.webp "Settings, Interface size 150%: every control and word bigger.")

- **Interface size**, 85 to 150%, makes every control and word bigger or smaller. A window 1400 × 900 or bigger gets all of it; a smaller one as much as still leaves the studio whole (on a laptop's 1280 × 800, 150% draws at about 142%).
- **Reduce motion** stops the build animation and the shimmer, and the view moves without gliding; dialogs, sheets and messages appear without fading or sliding in. When your computer or phone is set to reduce motion, Brickworks keeps still the same way, in a browser too.

## Screen readers {#screen-reader}

In a browser, the app draws its own controls, and a screen reader cannot reach them; the keys above all work. The desktop app ({{desktop none: coming soon ;; linux: out for Linux; macOS and Windows once signed}}) names every control for a screen reader, in your language.

## On the website {#website}

Every page of brickworks.diy, these docs included, works with a keyboard and a screen reader: a **Skip to content** link first, landmarks for the header, the pages list, the page and the footer, a visible focus ring on every control, and dialogs that keep the focus and give it back. Every text colour is at least 4.5:1 on its background in both themes, and the theme is yours: System, Light or Dark, at the foot of every page.

## These docs {#docs}

- [[Ctrl+K]] or [[/]] opens search; the arrows choose a result, [[Enter]] opens it, [[Esc]] closes.
- Every heading has a link of its own, so a section can be sent to someone.
- On a phone, **Browse the docs** opens the pages list.
