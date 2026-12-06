---
tool: save_model
example: {"name": "red_house.ldr"}
---

<!-- the tool list's words: tools/docs_site.py --write copies them here from tools/mcp_tools.json; --check fails while they differ -->
```text
Write what is on the baseplate to an LDraw .ldr file in this app's models, where its Open finds it and other LDraw tools can read it. A name, not a path; it writes over a saved model only when the model on the baseplate was opened from it or saved to it, and never over a save made elsewhere since.
```

The model's own file is the one it was opened from or last saved to, whatever its name (`stall.ldr` for a model called "Market Stall" that was opened from it): `save_model` with that name, or the model's name in any letters and with `_` or `-` for its spaces (`red_house.ldr` for "Red House"), writes it, as the person's Save does. A model with no file yet gets its name's file while that is nobody's yet or this session's: the model is then that file, and the person's Save writes over what the session saved. Any write is refused, and the person asked, when another window, tab or program saved that file since this one read it. A file of another name is the session's own: written again only while it holds what this session wrote there, and never once the person has opened another model. A model still Untitled is bound to no file this way, and another model the person saved is never written.
