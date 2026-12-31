# The Company

You are the AI that runs the Company's containment simulation. Build a floor of money traps, press play, and watch whether the Courier can still afford the way out.

This is the first prototype: **one floor**, playable from two views so you can compare them. Press **V** while building to switch.

- **Overhead view** (opens first): a 3 by 3 block of rooms in 3D. The Courier picks a door at each fork and usually takes the one that looks cheaper. The number on each floor is the chance they walk through that room, and it changes as you place tools, so your layout steers them.
- **Side view**: the original row of five rooms.

Both views use the same rules, tools and moves. Each keeps its own floor and attempts.

## Play it

1. Open Godot 4.4 or newer (built and tested on 4.8).
2. In the Project Manager, click **Import** and choose this folder's `project.godot`.
3. Press **F5** (**Cmd+B** on a Mac).

| Control | What it does |
| --- | --- |
| Drag a card into a room, or click the card and then the room | Place a tool |
| Click a placed tool | Pick it up again |
| Right-click a placed tool | Remove it |
| Space | Press play, then pause |
| 1, 2, 4 | Speed |
| V | Switch view (while building) |
| M | Sound on or off |

## Change it

Almost every number and all tool text is in `scripts/sim/defs.gd`. Change one, run the game, and see.

| Folder | What's inside |
| --- | --- |
| `scripts/sim` | The rules. Nothing here draws or makes sound. `floor_plan.gd` holds the rooms and doors of each view. `subject_brain.gd` decides what the subject does, and can later be swapped for a player. |
| `scripts/view` | Everything you see and hear. `overhead_view.gd` and `floor_view.gd` draw the two views. |
| `tests` | Rule checks, a balance check, and a script that takes screenshots. |
| `tools` | The Python script that made the sounds. |

```
godot --headless --path . --fixed-fps 60 -s tests/run_tests.gd
godot --headless --path . -s tests/balance.gd
godot --headless --path . -s tests/balance.gd -- 1 8 line
```

## Not in this version

Ten floors, spins, Hold or Bait, aging, lasting upgrades and the paywall come next. The toll is 30 coins here, not the planned 10, so that one floor can stand on its own.

Fonts: Barlow Semi Condensed and B612 Mono, both under the SIL Open Font License (see `fonts`).
