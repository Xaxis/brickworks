# Brickworks

A CAD app for LEGO® bricks that runs in your browser, with every part at its
true size and joined where the real one joins. Build by hand or with the AI you
already use, check that the model stands, and print its instructions.

**[brickworks.diy](https://brickworks.diy)** · [open the app](https://brickworks.diy/app) ·
[documentation](https://brickworks.diy/docs) · [gallery](https://brickworks.diy/gallery)

![The Brickworks studio in a browser with a modular corner shop of 797 bricks open: menus and the tool row along the top, the parts browser on the left searching 28,548 parts, the model in the middle, and the inspector on the right saying it stands up and weighs 1059 g.](docs/readme/studio.webp)

## What makes it different

- **Exact geometry.** 28,548 placeable parts, each converted from the LDraw
  Parts Library at true size (the catalogue built 2026-11-29 from LDraw's
  2026-11 update). A stud is 8 mm from the next, a brick 9.6 mm tall, and parts
  sit on a 2 LDU integer lattice: a placement is exact, a collision is integer
  comparison with no tolerance, and a model saved today loads the same tomorrow.
- **Real connections.** Studs, tubes, pins and holes, axles, clips, bars, balls
  and sockets are recovered from how each part is drawn, not typed in by hand.
  Parts join where the real ones join, turned to any angle, and Stability says
  whether a model stands and which joints will give.
- **A designer whose models hold.** Whichever AI designs, it proposes real parts
  and Brickworks decides: each one where it fits, every one held, the model
  standing. A design that fails comes back part by part, with the reason.
- **Built for MCP.** One connector, `https://brickworks.diy/api/mcp`, lets
  Claude, Claude Code or another MCP client build in your open tab with the
  tools the app itself uses: search, place, check, look, render and export. The
  AI is yours and its maker bills you; Brickworks never does.

## Working on it

Godot 4.7, Python 3.11 or newer, and Node.js.

```sh
tools/fetch_data.sh                          # the LDraw library and Rebrickable's set data, into vendor/
python3 tools/build_meshes.py                # convert it into assets/generated/ (about 90 minutes on 20 cores)
godot --path .                               # run the app

python3 tools/minitest.py tests/test_*.py    # the Python suite (pytest runs it too)
tools/check.sh                               # everything: the suite, a parse check, the Godot probes

tools/export.sh web                          # the web build, into build/web/
python3 tools/web/serve.py build/web 8060 --parts assets/generated/parts
```

`serve.py` sends the headers a threaded web build needs, so open
<http://127.0.0.1:8060/index.html>, not a plain static server.

| Folder | What is in it |
| --- | --- |
| `src/` | The app, in GDScript: parts, the lattice, the model, rendering, the AI tools, the UI |
| `ui/` | The design system: theme, type and components |
| `tools/` | The LDraw pipeline, export and deploy, releases, the MCP bridge, browser checks |
| `tests/` | The Python suite; the Godot probes live in `src/dev/` |
| `api/` | The site's server: accounts, sign-in, the gallery, the MCP connector and its OAuth |
| `web/` | The website, and the page the web app loads in |
| `docs-site/` | The documentation at [brickworks.diy/docs](https://brickworks.diy/docs) |
| `supabase/` | The database: tables, row-level security and functions |
| `docs/` | Design notes and decisions; start with [ARCHITECTURE.md](docs/ARCHITECTURE.md) |
| `assets/`, `models/`, `locale/` | Fonts, icons, lighting, surfaces and the AI's reference notes; example models; translations |

## How it is put together

[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) records what was decided and why,
especially where the obvious choice was wrong. Three of them:

- **Winding composes by XOR.** A file's `BFC CW`, a `BFC INVERTNEXT` and a
  mirroring transform each reverse a face, and they cancel in pairs. Miss one
  and parts render inside out, but only once culling is on.
- **A tube is not a socket.** It sits between four studs and grips them from
  outside, and the smallest parts have no tube at all, so where a stud may go is
  found by projecting the underside and filling its enclosed voids.
- **The lattice is 2 LDU** because it must divide 20, 10, 24 and 8. At 4 LDU a
  1 × 1 brick straddles a cell at each end and measures 1.4 studs across.

## Security

Report a vulnerability privately, as [SECURITY.md](SECURITY.md) says.

## Licence and credits

The source is published to read; it is not open source. © 2026 Xaxis, all
rights reserved: see [LICENSE](LICENSE). What you build with Brickworks is
yours.

Part geometry is derived from **the LDraw™ Parts Library**, © the LDraw
community, under [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/) and
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). LDraw™ is a trademark
owned and licensed by the Estate of James Jessiman; this project is not
affiliated with or endorsed by LDraw.org. Every third-party component and its
terms are in [docs/ATTRIBUTION.md](docs/ATTRIBUTION.md).

LEGO® is a trademark of the LEGO Group of companies which does not sponsor,
authorize or endorse this app. LEGO® Art, Technic, the Minifigure and the Brick
and Knob configurations are also trademarks of the LEGO Group. How Brickworks
follows the LEGO Group's Fair Play policy is in
[docs/TRADEMARKS.md](docs/TRADEMARKS.md).
