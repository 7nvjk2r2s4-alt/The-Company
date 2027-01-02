# The Company

A roguelite the wrong way round. You're the machine that runs the Company's simulation of an economy, and the economy has one job: whoever starts at the bottom stays there.

![The Courier, 53, reading the label on a parcel of Anti-Ageing Cream while the Debt Collector waits on the phone](docs/parcel.png)

The Courier isn't a real person. He's the average of four million of them, and he's trying to get up in the world. Every floor is a rung, from Scraping By to Well Off, and every paywall is what the next one costs. You decide what everything else costs.

Before every attempt your random number generator comes up with four numbers, and each one is a trap you can buy. Set them out and press **Run simulation**. Then you watch, because there's nothing to press while he's walking.

![Late in a run: the Server Room, set up and ready to go](docs/late_in_a_run.png)

**The numbers are your luck.** They go from 000 to 999, and the higher the rarer: from 750 a trap is Rare and twice as strong, from 940 it's Epic and three times as strong, and from 990 it's Legendary, with a name and a trick of its own. Rare ones cost no more than common ones. If you don't like your numbers you can pay for new ones.

**At every door he has to choose.** The two rooms ahead put their lights on, and each has a sign with the odds he'll take it. He goes for the one that looks cheaper, and how a trap looks from the door isn't what it takes off him. When it makes a difference, a hand in a white glove points at the door you'd rather he took. The same hand is there while you're building, and so are his footprints, at the door he'd pick as things stand. The game is getting them to the same one.

![The Courier, 34, at the first fork. The Canteen is 25%, the Post Room is 75%, and the hand points at the Canteen](docs/fork.jpg)

**The clock on the wall is his life.** A year goes by every 15 seconds he's in the building, and it stops when he goes home. Slow him down and it runs longer. Running out of coins ages him too: five years if it happens in his first half a minute, then three, then one, and none after a minute. Whatever he has left when he reaches the paywall goes in, and stays in.

Ten little men under his coins stand where he could still end up: in one of the five rooms, part way through paying the paywall, or through it. They stand there while you build, too, so you can see what moving a trap does.

**One run is one life,** and about twenty minutes. He starts at 22. If he's 70 and still hasn't reached the top, you win. If he pays his way through all five paywalls first, he does.

- **His coins are his health.** What you take off him is yours to spend.
- **The paywall keeps what he puts in it,** and nobody else puts anything in. Keep him broke and he stays on that floor.
- **There's a cooling-off period.** Nothing can finish him off in his first two rooms.
- **They lock up after a minute and a half.** If he isn't at the paywall by then, he goes home.
- **Some days there's a parcel.** Never more than two in the building, from Alas, which is the Company's own shop. You can see where they are before he goes in. When he gets to one, time stops while he reads the label: what it is, what it does and what it costs. Then he buys it with the coins he's living on, or he leaves it. What he spends is yours, and what he bought is gone when he goes home.
- **Some days he finds a scratch card.**
- **Everyone gets something.** After each attempt he takes one of the things people gave him, and you take one note off the press. Notes are worth 1, 5, 20 or 100. Most runs won't show you a 100. Some pairs of notes merge into a 50.
- **Bea cleans floor 2, and she likes him.** If he takes her advice, he keeps out of any room with the trap that took most off him last time. Her yellow sign stands in every room she's warned him about, and it moves when your trap does, so you can steer him with it.
- **A note can go through the press again.** It comes out better or it comes out ruined.
- **What you've printed and what he's been sent are kept** from one run to the next, in the album and the post on the title page.

## Play it

1. Open Godot 4.8 (it's built and tested on that version).
2. In the Project Manager, click **Import** and choose this folder's `project.godot`.
3. Press **F5** (**Cmd+B** on a Mac).

| Control | What it does |
| --- | --- |
| Click while the numbers are coming up | Skip to the end |
| Drag a number into a room, or click it and then the room | Buy that trap |
| **New numbers** | Pay for four new numbers |
| Drag a trap to another room | Move it for free |
| Right-click a trap, or drop it on the generator | Sell it for what you paid |
| Click a door | Lock it, if you have Out of Order |
| Hover anything you or he owns | Read what it does |
| Click while the press is running | Hurry it up |
| Space | Pause while he's walking, carry on from the report |
| 1, 2, 4 | Speed |
| M | Sound on or off |
| Esc | Pause menu |

## Play as him

**Play as him** on the title page is a whole run from the other side, against a computer that plays the Company. **Walk it yourself** on the build screen lets you try your own floor, and doesn't count.

He walks on by himself. At a fork everything stops until you've picked a door, and at a parcel it stops until you've bought it or left it.

| Key | Controller | What it does |
| --- | --- | --- |
| Up or down arrow, W or S, or click a door | Stick or cross, up or down | Pick a door |
| Up, or click | A | Buy the parcel he's looking at |
| Down, or click | B | Leave it |
| Left arrow or A, held | Stick or cross, left, held | Hold him back |
| Space or Shift | A or B | Dash |
| Q, E | X, Y | Side Hustle, Strike, once he's got them |

## Play with a controller

Any ordinary one works, here and in a browser. The names are an Xbox one's; on screen they match yours.

| Button | What it does |
| --- | --- |
| Stick or cross | Move the ring, or turn a setting up and down |
| A | Press what it's round: pick up, put down, lock. With nothing to press, hurry things along |
| B | Back, or put back what you're carrying |
| X | Sell the trap in your hand or under the ring |
| Y | New numbers |
| LB, RB | Between the numbers, the floor and **Run simulation**; the next room with something in your hand; the speed while you watch; the pages of the album |
| Menu | Pause, and carry on |

The run is saved as you go. Close the window whenever you like, and the title page offers to carry on from the same place.

## Play it in a browser

https://7nvjk2r2s4-alt.github.io/The-Company/ always has the newest version, with nothing to install.

`tools/release/` holds the steps behind it: `setup.sh` gets Godot and the export templates on a fresh Linux machine, `test.sh` runs every check, `web.sh` builds the page (`web.sh publish` puts it online), `web_look.js` plays the start of an attempt in Chromium, and `notes.py` picks the bold notes out of the feedback doc.

## Change it

Ages, the clock, floors, paywalls and prices are in `scripts/sim/defs.gd`. Every power-up, its words and the odds are in `scripts/sim/power_ups.gd`. What comes in a parcel is in `scripts/sim/parcels.gd`, and how a trap looks from the door is at the top of `scripts/sim/floor_plan.gd`. Everything anybody says or writes is in `scripts/sim/story.gd`.

| Folder | What's inside |
| --- | --- |
| `scripts/sim` | The rules and the words. Nothing here draws or makes sound. `floor_sim.gd` plays one attempt, `run_state.gd` holds what lasts between attempts, `subject_brain.gd` decides what he does, `manager.gd` plays the Company, and `records.gd` remembers things between runs. |
| `scripts/view` | Everything you see and hear. `main.gd` ties it together, `overhead_view.gd` is the building and the camera, `generator.gd` the numbers you buy traps from, `panels.gd` the report and everything round the edge, `press.gd` the power-up screen, `front_note.gd` the title, menus and endings, `letter_view.gd` his post, and `specimen_book.gd` the album. The rules of the look are at the top of `look.gd`. |
| `shaders` | How things are printed: pale for the building, dark for traps, solid paint for him. |
| `art` | Models exported from Blender by `tools/blender`. |
| `tests` | Checks for the rules, the power-ups and the controls, a bot that plays whole runs, a script that takes screenshots, and `bench.tscn`: open it and press **F6** (**Cmd+R** on a Mac) to time a busy floor. |
| `tools` | Python scripts that make the music, the sounds and the models. |

```
godot --headless --path . --fixed-fps 60 -s tests/run_tests.gd
godot --headless --path . -s tests/balance.gd -- 4 1
W=2 A=2 godot --headless --path . -s tests/balance.gd -- 4 1      # the same for a Dreamer with a Trust Fund
```

The checks come in four parts that can run at the same time: add `-- rules`, `-- loot`, `-- powers` or `-- controls`.

To rebuild a model and see a picture of it, using Python with `bpy` installed:

```
python tools/blender/lyle.py art/lyle.glb lyle.png
python tools/blender/traps.py art/traps.glb traps.png
```

Typefaces, music and everything else are credited in `CREDITS.md`.
