---
tool: check_design
example: {"bricks": [{"part": "3001", "color": 4, "x": 0, "y": 0, "z": 0}, {"part": "3001", "color": 4, "x": 2, "y": 3, "z": 0}]}
---

<!-- the tool list's words: tools/docs_site.py --write copies them here from tools/mcp_tools.json; --check fails while they differ -->
```text
Check a list of parts for overlaps, floating parts and whether it is one connected model, and weigh it: whether it stands (its centre of mass against the edge of what it stands on, in every pose its hinges and turntables reach), the counterweight that would hold it, and its most loaded stud joints. Safe to call on a partial design while you work. With no bricks ({}), the model on the baseplate as it stands. Or edit= instead of bricks: the model as it stands with that change made to a copy, to ask what if.
```

`{}`, or `{"model": "Harbour crabber"}` naming the open model, checks the model as it stands, with the tiles a surface pass laid. Every answer says in how many pieces the model comes up when it is picked up: "One piece" only when every part is held to the rest, so a boat resting on a sea baseplate, joined to nothing, is said to be two.

Every line nothing bridges for six plates or more is named in the one answer, ten at most, each with the heights it runs between, so a wall with three such joints is cleared in one round. Sky seen through the model is called a crack only where the two sides stand beside each other and something of the model closes the slit above, as a lintel or a roof does; two towers standing apart, or a chimney or a silo beside a roof, are not cracks. Each slit called names the parts either side of it.
