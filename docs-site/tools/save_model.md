---
tool: save_model
example: {"name": "red_house.ldr"}
---

<!-- the tool list's words: tools/docs_site.py --write copies them here from tools/mcp_tools.json; --check fails while they differ -->
```text
Write what is on the baseplate to an LDraw .ldr file in this app's models, where its Open finds it and other LDraw tools can read it. A name, not a path; it will not write over a model the person saved.
```

Named as the model is, in any letters and with `_` or `-` for its spaces (`red_house.ldr` for a model called "Red House"), it writes the model's own file, `Red House.ldr`, while that file is nobody's yet or this session's: the model is then that file, and the person's Save writes over what the session saved. A model still Untitled is bound to no file this way, and a file the person saved is never written.

After a submit_design was refused, while nothing of a design stands (the baseplate empty, or only figures on it), nothing is written and the name stays free: the answer says so, and the save goes ahead once a design stands or the model is built with edit_model.
