# The Company

You are the AI that runs the Company's containment simulation. Buy money traps, press play, and watch whether the Courier can still afford the way out.

One run is one lifetime. The Courier starts at 22, and every attempt costs them three years. Hold them until 70 and you win. If they pay their way through all five floors first, they get out.

- **Coins are their health.** Every trap costs them money, and whatever you take becomes yours to spend.
- **The gate remembers.** Coins they put in the gate stay there for the next attempt, so you are slowing them down, not stopping them for good.
- **Floors change.** When a gate is full they climb to the next floor. Your traps sell back at full price and you start again somewhere new.
- **Both sides grow.** After each capture you and the Courier each choose one of three power-ups. They stack and last for the whole run. Legendary ones are 1.5% of cards.
- **They choose a door at each fork** and usually take the one that looks cheaper. The number on each floor is the chance they walk through that room.

## Play it

1. Open Godot 4.4 or newer (built and tested on 4.8).
2. In the Project Manager, click **Import** and choose this folder's `project.godot`.
3. Press **F5** (**Cmd+B** on a Mac).

| Control | What it does |
| --- | --- |
| Drag a shop line into a room, or click it and then the room | Buy a trap |
| Drag a trap to another room | Move it for free |
| Right-click a trap | Sell it |
| Click a door | Lock it, if you have the Out of Order power-up |
| Hover a power-up | Read what it does |
| Space | Press play, then pause |
| 1, 2, 4 | Speed |
| M | Sound on or off |
| N | New run |

## Change it

Ages, floors, gates, prices and trap text are in `scripts/sim/defs.gd`. Every power-up, its text and the rarity odds are in `scripts/sim/power_ups.gd`.

| Folder | What's inside |
| --- | --- |
| `scripts/sim` | The rules. Nothing here draws or makes sound. `floor_sim.gd` plays one attempt, `run_state.gd` holds everything that lasts between attempts, and `subject_brain.gd` decides what the Courier does (it can later be swapped for a player). |
| `scripts/view` | Everything you see and hear. `overhead_view.gd` draws the floors, `panels.gd` the shop and reports, and `draft.gd` the power-up screen. |
| `tests` | Rule and control checks, a bot that plays whole runs, and a script that takes screenshots. |
| `tools` | The Python script that made the sounds. |

```
godot --headless --path . --fixed-fps 60 -s tests/run_tests.gd
godot --headless --path . -s tests/balance.gd -- 4 1
```

The tests come in three parts that can run at the same time: add `-- rules`, `-- powers` or `-- controls`.

## Not in this version

Hold or Bait bets, other subjects, and playing as the subject. The first version's side view is in the history at commit `aea78f3`.

Fonts: Barlow Semi Condensed and B612 Mono, both under the SIL Open Font License (see `fonts`).
