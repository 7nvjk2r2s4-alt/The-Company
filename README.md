# The Company

A roguelite the wrong way round. You run the building. A courier walks in with a parcel and some coins, and you decide what the building charges for.

![Late in a run: the Archive full of traps, and everything the Courier has picked up so far](docs/late_in_a_run.png)

Buy traps, set them out, then make a call:

- **Hold.** Stop him before the gate. It costs him a year, and he's paid by the room, so the later he drops the more goes in his pay packet. You keep the packet.
- **Bait.** Hang the packet on the gate. He borrows what he can and runs for it. Stop him anywhere and he loses the years on the slip. If he gets to the gate and comes up short he loses everything in the packet on top, and more the closer he came. If he fills the gate, he's upstairs with your money.

Get a Hold wrong, or let him through, and the packet's empty.

Then you watch. There's nothing to press while he's walking, but ten little men under his coins stand where he could still end up: in one of the five rooms, part way through paying the gate, or out. They stand there while you build, too, so you can see what moving a trap does.

**One run is one life,** and about twenty minutes. He starts at 22. Keep him until he's 70 and you win. If he gets through all five floors first, he's out.

- **His coins are his health.** What you take off him is yours to spend.
- **The gate keeps what he puts in it,** and nobody else puts anything in. Keep him broke and he stays on that floor.
- **There's a cooling-off period.** Nothing can finish him off in his first two rooms.
- **They lock up after a minute.** If he isn't at the gate by then, he goes home.
- **Some days he finds a scratch card.** It depends what you called, who you'll be cheering for.
- **Everyone gets something.** After each attempt he takes one of the things people gave him, and you take one note off the press. Notes are worth 1, 5, 20 or 100. Most runs won't show you a 100. Some pairs of notes merge into a 50.
- **A note can go through the press again.** It comes out better or it comes out ruined.
- **What you've printed and what he's been sent are kept** from one run to the next, in the album and the post on the title page.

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

The run is saved as you go. Close the window whenever you like, and the title page offers to carry on from the same place.

## Change it

Ages, floors, gates and prices are in `scripts/sim/defs.gd`. Every power-up, its words and the odds are in `scripts/sim/power_ups.gd`. Everything anybody says or writes is in `scripts/sim/story.gd`.

| Folder | What's inside |
| --- | --- |
| `scripts/sim` | The rules and the words. Nothing here draws or makes sound. `floor_sim.gd` plays one attempt, `run_state.gd` holds what lasts between attempts, `subject_brain.gd` decides what he does, and `records.gd` remembers things between runs. |
| `scripts/view` | Everything you see and hear. `main.gd` ties it together, `overhead_view.gd` is the building and the camera, `panels.gd` the shop and the report, `press.gd` the power-up screen, `front_note.gd` the title, menus and endings, `letter_view.gd` his post, and `specimen_book.gd` the album. The rules of the look are at the top of `look.gd`. |
| `shaders` | How things are printed: pale for the building, dark for traps, solid paint for him. |
| `art` | Models exported from Blender by `tools/blender`. |
| `tests` | Checks for the rules, the power-ups and the controls, a bot that plays whole runs, a script that takes screenshots, and `bench.tscn`: open it and press **F6** (**Cmd+R** on a Mac) to time a busy floor. |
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
