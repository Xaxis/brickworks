---
tools: move_part, pose_model, lay_flex, simulate_mechanism, search_gear_ratio, weakest_joints, list_motions, define_motion, play_motion, colour_hidden_parts
panels: SimulatePanel#simulate, PosePanel#motions, HiddenColoursPanel#hidden-colours
ai: Parts move on their real joints (hinges, clips, turntables, pins, axles, balls, gears, racks), hoses and chains are laid between connectors, stability is weighed, mechanisms are simulated, and a model keeps named motions. An assistant moves parts with move_part, lays hoses with lay_flex, and names motions with define_motion.
rules:
  - Gears mesh at their real ratios; a worm drives its gear and holds it.
  - simulate_mechanism reads the model and changes nothing.
  - Motions are saved in the model's file and play for anyone who opens it.
  - colour_hidden_parts shows a preview before it changes anything, and recolours a real set's own parts only when the person agreed.
title: Joints and mechanisms
nav: Joints and mechanisms
description: Move parts on their real joints, turn gear trains, lay hoses and chains, check a model stands, and give it motions of its own.
---

Brickworks knows how parts are joined: studs, Technic pins and axles, hinges, clips, ball joints, turntables and gears. So a model moves as the real one would, and the app can tell you whether it would stand. Joints are worked with the **Hinge** tool, a drag, the **Make** menu's hoses and chains, and **Tools › Check stability** and **Simulate mechanism…**.

## Swing on a hinge {#hinge}

![The moon rover's solar panel, hinge and all, selected and swung up beside the other lying flat, and the inspector beside it saying the 10 parts, in 3 colours, and their Hinge angle, -40°.](/docs/img/joints-hinge.webp "Swing on its hinge (J): the panel, swung 15° a press; the inspector's Hinge says its angle.")

1. Choose **Hinge** on the tool bar ([[Shift+I]], or **Tools › Tool › Hinge tool**).
2. Every part that swings is outlined while the tool is on. Click one: each click swings it 15°; [[Shift]]-click swings it back.

What swings is what is selected. To swing a lid and what is built on it, select them all (or make them a sub-assembly), then press [[J]] with any tool ([[Shift+J]] back), or right-click and choose **Swing on its hinge**. For an exact angle, type it in the inspector's **Hinge** ([Properties](/docs/panels-and-settings#properties)) and press [[Enter]]: one step to undo. A swing that would run into another part is not made: the status bar names the part in the way and lights it, so you can swing the other way or move it. A door swings in its frame; with the frame selected too, the status bar says to select the door alone.

## Meet on hinges {#meet}

Select a part and the part it should meet across a chain of hinges, clips or turntables, then press **Meet** in the inspector's Hinge row. Every joint between them swings, as little as it can, so a free end of one takes the other: a hinge's finger into its fork, a clip onto a bar. A click hinge stops on its clicks. It is one step to undo; when no swing makes them meet, nothing moves and the status bar says what is in the way.

<!-- covers
ui:meet on hinges
-->

## Grab and move on a joint {#grab}

With the **Select** tool, drag a part that hangs on a hinge, a clip, a turntable, a pin, an axle or a ball: it moves about its joint, and what is built on it comes too. [[Esc]] puts it back. To move a hand or a hook by its whole arm, hold the pointer still on it a moment, then drag. A part whose joint lets it go nowhere (a wall pinned at both ends, say) stays put, and the status bar says why and that [[X]] takes it into hand, free of its joint, to put down anywhere. A 1 × 1 tile, plate or round on one stud turns on that stud while the pointer stays over it; drag it off itself and it comes off the stud and is carried, square, as any part is. The balance marks drawn while you drag go when you let go; the status bar keeps what they said.

The rest of the model answers as the real one would. A steering arm drags its tie rod and the other wheel. Gears and racks turn at their real ratios, and a worm holds its gear. Actuators slide. A beam on a free pin swings and settles; a flung wheel coasts to a stop. A hose bends with what it is fitted to. With no floor, a model pushed past its edge tips over.

<!-- covers
ui:grab and move on a joint
lib:moving a body on its joint
lib:moving a chain of joints
lib:closed loops of joints
lib:racks and their pinions
lib:worms hold their gears
lib:linear actuators
lib:swinging on a free joint
lib:coasting when flung
lib:hoses follow a grab
lib:a model that tips falls
lib:rigid bodies and joints
lib:axles and gears on a line
-->

![A Technic boom raised by hand on its joints.](/img/grab-720.webp "Drag a part and it moves about its real joint.")

## Hoses, tubes and chains {#flex}

![The Cable, hose or chain panel, a tab of the right column beside Inspector: buttons for a pneumatic tube, a ribbed hose, a Flex-system hose, a flexible axle, a string, a Technic chain, a tread, a rubber band, a spring or shock, and a Power Functions, Powered Up or 9 V cable, with the length to use.](/docs/img/joints-flex.webp "Make › Cable, hose or chain… lays a flexible part between two connectors.")

1. **Build › Make › Cable, hose or chain…**, and choose what to lay and its length (or the shortest that fits).
2. Click the pin hole or connector it starts on, then the one it ends on. For a chain or a tread, click the sprockets it goes round.
3. Drag the bend points to shape it; **Add a bend** gives another, **Straighten** takes them out. **Done**.

It is laid at the real part's length and saved as parts any LDraw program reads. **Build › Make › Reshape the hose or chain** opens a laid one again. For track, see [Lay train track](/docs/placing-parts#tracks).

A chain on two sprockets or more turns them together, by their teeth, and runs round them in **Simulate mechanism…**: its links go round the loop as the sprockets turn, also when an arm carries the chain round, as a tellurion's keeps its Earth facing one way. Its links are held by the sprockets they sit on, so the stability and Tested checks do not call them loose.

A motor's cable is laid the same way: **Power Functions cable**, **Powered Up cable** or **9 V wire**, from the motor's outlet to the battery box, receiver, hub or plug it goes on, in the motor's own cable's length; or from contacts to contacts, an extension wire. **Turn the plug** turns its plug half round, so the motor runs the other way. Reshape opens a laid cable again, also after the model is saved and opened.

<!-- covers
ui:hoses and chains by hand
lib:flexible parts along a path
-->

## Rubber bands and springs {#bands}

For a band, choose **Rubber band** in the same panel (or a belt in the parts browser) and click the pulleys, wheels or axles it goes round, in order; it says how far it is stretched. For a spring, choose **Spring or shock** (or a shock absorber in the parts browser) and click the two pins it goes between. Move a part either is on and it follows, in the same undo step.

<!-- covers
ui:bands and springs by hand
-->

## Check stability {#stability}

**Tools › Check stability** ([[Alt+K]]) weighs the model: where its centre of mass is against its footprint, whether it stands, and which joints carry more than they hold. Those parts are selected, and so is a part, or a piece of them, that touches nothing and floats in the air; the status bar says so as you build: **71 parts · 1 part floats**. [View › Stress](/docs/the-view#stress) shows the same on every part as you build, and with the assistant on, a weak part's right-click menu has **Ask Claude to brace this…**.

### Fix it {#fix-it}

When something would give way, Check stability also offers the fix, in one line above the model: why it holds, then **Fix it**. "Ties the Plate 1 x 6 to the Brick 2 x 2: then it holds 4x the load." The parts it would add are drawn as a ghost where they go. It is the fewest parts a builder would reach for: a plate across the seam that ties the weak part to the one beside it, a brick or a short column under it from below, a second pin through the next two holes in line, or a foot under the side a model tips toward. Every part has room where it goes, joins on its studs, and comes in a colour that part was really made in. Press **Fix it** to put them down; one undo takes them off again. Press × and that place is not offered again until the model changes.

When nothing would give way, the same line says so and by how much: "Stands: its weakest joint holds 4x the load". It names what is drawn too: green on the floor is what the model stands on, and the ring its centre of weight (amber when that is near the edge, red past it), and parts tinted amber or red are on joints carrying half what they hold or more. Point at the line for the figures behind it. **Done** puts the line and the colours away; so does [[Esc]], or any change to the model.

In [Simple](/docs/simple), the same line comes by itself once you stop building, whenever something is past what it can hold. It never stops you with a question.

A posed arm on a Technic ball joint or a friction pin is weighed against what one of its kind was measured to hold, from builders' tests: 2.85 N·cm for a Technic ball, 1.04 for a friction pin. A joint past that droops. It is tinted red, and Check stability, **Build › Motions…** and Stress say how much it holds, as in "holds 74% of what hangs on it". Pose it nearer upright, or shorten or lighten what hangs on it, and the mark goes. Nobody has published what a small ball joint, a click hinge, a friction hinge, a turntable or a clip holds, so those are named and never given a number.

<!-- covers
lib:stability
lib:balance
ui:balance readout
ui:a pose that holds its own weight
ui:fix it: stability proposes the fix
-->

![An arm reaching far past a small base: its footprint drawn in red, the centre of mass marked beyond its edge.](/img/stability-720.webp "Check stability on a model that would tip.")

## Simulate a mechanism {#simulate}

![Simulate mechanism on a kart driven from its steering wheel: the Simulate tab down the right saying first, in a sentence, whether it turns freely, then what turns and how fast, and the kart with its footprint drawn on the floor.](/docs/img/joints-steering.webp "Simulate mechanism turns the train from the part you choose, and finds whether anything stops it.")

1. Select the part to drive (a crank, a steering wheel, a motor's axle), or none.
2. **Tools › Simulate mechanism…** ([[Alt+U]]). The train turns from it; click another axle or crank to drive that instead.
3. **Play**, or drag the slider through the cycle. While nothing in the model turns, the panel says so and what to build instead, and Play, the slider, Program and Record wait until something does. A model whose doors, flaps or booms swing but that nothing drives gets them named, and how to swing them: [[J]], the **Hinge** tool or a drag. Play waits while the mechanism is read.

Simulate opens as the **Simulate** tab of the right-hand column, beside the Inspector, so the model keeps its room and the parts stay open on the left; the **Inspector** tab shows what is selected while the mechanism keeps turning, and the tab's **×** closes it. On a phone it is a sheet under the model.

The panel says its answer first, in a sentence: *Turns freely*, or what jams it (*Jams: the wheel hits the 16 tooth gear*) with **Show me**, which turns it to where it stops. Under that it names the driver and holds **Play**, the speed and the slider. Then **What turns** is a table: each part that turns, its ratio (its turns for each of the driver's, or with a reference chosen, its period in that one's turns: Mars in Earth years), and for a part named after a planet the real period and how far off it is. Six rows show; **Show more** lists the rest. A key says what the colours on the model mean.

The rest is folded under its own heading, opened with a click: **Details** says how much of it turns, what a loop slides, and which parts spin freely or sit on nothing; **Range** says where the motion stops (the first two parts that meet, tinted red, a linkage's range, or where a motor stalls under its load) and **Go to the stop** shows it; **Balance** says whether the model stays standing over its whole cycle, with **Worst balance**; **Power** and **Program** are for motors; **Record** keeps a turn as an animation. The status line says whether it stands in a few words: *Stands all the way round*. Play stops where the motion stops. Nothing in the model changes. An assistant can find gears for a ratio you need (`search_gear_ratio`).

Motors run by their cables. Where the model has a battery box, an IR receiver or a hub, **Power** lists each one's switch and each motor with what its cable reaches; click a box, a receiver's lever or a hub in the view to work its switch, as a finger works it. **Play** on a motor switches on what its cable reaches if it is off, and runs the motor at its rated speed the way its plug faces. Pull a plug off and the motor stops, and the row says where the plug is. A motor with no cable drawn turns by hand, as it does in a model with nothing that gives power. Power Functions, Powered Up and 9 V are read.

A part on a hinge, a click joint or a single stud turns too, as dragging it in the view turns it. A piece that stands apart from the rest, such as a gear train built beside a bridge, turns on its own frame, held by its largest part. Knob wheels turn each other, a pinion on a slanted steering column drives its rack, and a sub-assembly named Chassis or Frame holds still only what no joint turns.

<!-- covers
ui:simulate mechanism
lib:mechanisms
lib:gear ratio search
lib:motors run by their cables
-->

## Motions {#motions}

![The Motions tab of the right-hand column for a kart: no motions yet, three suggested from what moves (Steer left and right, Turn the gears, Drive and turn left), each with Keep, and New motion.](/docs/img/joints-motions.webp "Build › Motions… suggests motions from what moves in the model.")

A model can keep named movements in its file: *Open the doors*, *Steer left and right*. **Build › Motions…** ([[Alt+O]]) lists them in the right-hand column's **Motions** tab, and suggests more from what moves. Each joint is named by its part: *Technic Gear 16 Tooth, turning*.

1. **Keep** a suggestion, or press **New motion** and name it.
2. Press **Record** and drag the parts in the view, or set a joint's slider to put a key.
3. **Play** or **Play backwards**. **Play all** runs them in turn.

Anyone who opens your shared model can play them.

A motion can move the camera too. Open **Details: the camera** (it opens by itself once the motion has a camera key), set the time and press **Key the camera**: the key holds where the view looks from, what it looks at and its lens. Turn the view, move the time and key again. **Play** then flies through the keys, eased like a joint's, and the model moves only as its own joints do; while it plays the view is the motion's, and **Stop** gives it back. **Turntable** puts two keys that take the camera once round the model over the motion, at the height and distance it stands at now. Click a key to pick it and see the view from there; [[Ctrl]]-click ([[Cmd]] on a Mac) picks several, in any track. [[Delete]] takes the picked keys out in one undo, and dragging one moves them all; a drag that would land on a key not picked moves nothing, and the bar says which key is in the way. Render's **Animation** films a motion through its camera keys.

A model on wheels can drive. Its suggestion *Drive and turn left* takes it 32 studs straight, then a quarter turn to the left. Under **Where it drives**, add a leg and pick **Straight**, **Left** or **Right**, with its length or its angle and radius in studs. As it drives, each wheel turns once for each round of its tyre, and the steering turns into the corners. **Play** leaves the model where the drive ends, as one undo step: the whole model moved, its wheels and steering at rest as they were, and a file from another program keeps every line but those that place its parts and sub-models. **Play backwards** drives it back the same way.

<!-- covers
ui:motions panel
lib:motions
lib:playing motions
lib:driving along a path
lib:posing joints
lib:keyframed animation
lib:camera keys in a motion
-->

## Hidden colours {#hidden-colours}

**Tools › Colour the hidden parts…** gives the parts nobody sees in the finished model a colour for each section or side, as big sets do, so a builder finds their place. It knows what shows through a gap or a window, and shows a preview first.

<!-- covers
ui:colour the hidden parts
lib:parts seen from outside
-->
