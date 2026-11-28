---
tool: check_reads
example: {"reads_as": "a small red house with a pitched roof", "features": [{"feature": "a pitched roof as tall as the walls", "reads": true, "seen": "a red slope roof over the walls"}, {"feature": "a chimney on one side", "reads": false, "seen": "nothing on the roof"}, {"feature": "a front door in the middle", "reads": true, "seen": "a brown door at the front"}], "fixes": ["a chimney of 1 x 2 bricks at the roof's left end, two bricks above the ridge"]}
---

<!-- the tool list's words: tools/docs_site.py --write copies them here from tools/mcp_tools.json; --check fails while they differ -->
```text
Answer the check a new design's first build asks for, from the two views it handed you alone: what the model reads as, whether each feature you said it is known by reads, and the fixes for those that do not. Only when a build asks.
```
