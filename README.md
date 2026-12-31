# The Company

A roguelite the wrong way round. You run the building. A courier walks in with a parcel and some coins, and you decide what the building charges for.

Buy traps, set them out, then make a call:

- **Hold.** You're betting he won't reach the gate. Get it right and the Company pays you.
- **Bait.** You pay the postage to pin a letter from home to the gate. He'll do anything to reach it. If he gets there and comes up a few coins short, it costs him years.

Then you watch. There's nothing to press while he's walking.

**One run is one life.** He starts at 22. Keep him until he's 70 and you win. If he pays his way through all five floors first, he gets out.

- **His coins are his health.** What you take off him is yours to spend.
- **The gate keeps what he puts in it,** so every try leaves him closer.
- **Everyone gets something.** After each attempt he takes one of the things people gave him, and you take one note off the press. Notes are worth 1, 5, 20 or 100. The 100s are the ones you'll tell people about.
- **A note can go through the press again.** It comes out better or it comes out ruined.
- **Letters he gets are kept,** from one run to the next.

## Play it

1. Open Godot 4.8 (it's built and tested on that version).
2. In the Project Manager, click **Import** and choose this folder's `project.godot`.
3. Press **F5** (**Cmd+B** on a Mac).

| Control | What it does |
| --- | --- |
| Drag a line of the price list into a room, or click it and then the room | Buy a trap |
| Drag a trap to another room | Move it for free |
| Right-click a trap | Sell it for what you'd pay now |
| Click a door | Lock it, if you have Out of Order |
| Hover anything you or he owns | Read what it does |
| Click while the press is running | Hurry it up |
| Space | Pause while he's walking, carry on from the report |
| 1, 2, 4 | Speed |
| M | Sound on or off |
| Esc | Pause menu |

A run is saved when you leave it from the shop, and the title page offers to carry on with it.

## Change it

Ages, floors, gates and prices are in `scripts/sim/defs.gd`. Every power-up, its words and the odds are in `scripts/sim/power_ups.gd`. Everything anybody says or writes is in `scripts/sim/story.gd`.

| Folder | What's inside |
| --- | --- |
| `scripts/sim` | The rules and the words. Nothing here draws or makes sound. `floor_sim.gd` plays one attempt, `run_state.gd` holds what lasts between attempts, `subject_brain.gd` decides what he does, and `records.gd` remembers things between runs. |
| `scripts/view` | Everything you see and hear. `main.gd` ties it together, `overhead_view.gd` is the building and the camera, `panels.gd` the shop and the report, `press.gd` the power-up screen, `front_note.gd` the title, menus and endings, and `letter_view.gd` his post. The rules of the look are at the top of `look.gd`. |
| `shaders` | How things are printed: pale for the building, dark for traps, solid paint for him. |
| `art` | Models exported from Blender by `tools/blender`. |
| `tests` | Checks for the rules and the controls, a bot that plays whole runs, and a script that takes screenshots. |
| `tools` | Python scripts that make the music, the sounds and the models. |

```
godot --headless --path . --fixed-fps 60 -s tests/run_tests.gd
godot --headless --path . -s tests/balance.gd -- 4 1
```

The checks come in three parts that can run at the same time: add `-- rules`, `-- powers` or `-- controls`.

To rebuild a model and see a picture of it, using Python with `bpy` installed:

```
python tools/blender/lyle.py art/lyle.glb lyle.png
python tools/blender/traps.py art/traps.glb traps.png
```

Typefaces, music and everything else are credited in `CREDITS.md`.
