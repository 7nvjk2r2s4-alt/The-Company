"""Makes every sound in the game: python3 tools/make_audio.py [names]
Needs numpy, scipy, numba and ffmpeg. The music goes to audio/music, everything else to audio.

  audio_kit.py      strings, reeds, brass, a whistle, coins, wood, iron, paper and two rooms
  audio_score.py    The Company Waltz, the letter and the two endings
  audio_effects.py  every one-off sound
  audio_parcels.py  the boxes, what's in them, and the chord that hangs while he decides
  audio_things.py   the one big thing in each room, and the Company's hand on the door
  audio_desks.py    a player from each department, who sits in while he's on their floor
  audio_rooms.py    the air on each floor
"""
import os, sys, zlib
import numpy as np
import audio_kit as kit
from audio_score import PARTS
from audio_effects import S
import audio_parcels
import audio_things
from audio_desks import DESKS
from audio_rooms import ROOMS

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
## How loud each music file is written. The balance between them in the game is in sound.gd.
GAIN = {"harmonium": .85, "pizzicato": 2.6, "press": .7, "winds": 1.45, "full": .75, "clock": .7, "roll": .8,
	"whistle_young": 1.1, "whistle_middle": 1.15, "whistle_old": 1.15, "letter": .66, "ending_held": .48, "ending_free": .55,
	"parcel_hold": .9, "archive": .9, "servers": .9, "showroom": .9, "suite": .9,
	"room_1": .9, "room_2": .7, "room_3": 3.0, "room_4": 1.4, "room_5": .9}

## How hard each file is squeezed, 0 to 10. A part inside the band can take a lot; the pieces that play alone can't.
QUALITY = {"parcel_hold": 1, "letter": 4, "ending_held": 4, "ending_free": 4, "harmonium": 2, "suite": 2,
	"room_1": 0, "room_2": 0, "room_3": 0, "room_4": 0, "room_5": 0}

def main(only):
	os.makedirs(os.path.join(OUT, "music"), exist_ok=True)
	for name, (fn, take, peak) in S.items():
		if only and name not in only: continue
		kit.rng = kit.rng.__class__(np.random.PCG64(zlib.crc32(name.encode())))
		for m in ("audio_score", "audio_desks", "audio_effects", "audio_parcels", "audio_things", "audio_rooms"): sys.modules[m].rng = kit.rng
		kit.save_effect(os.path.join(OUT, name), fn(take), peak)
	for name, fn in {**PARTS, **audio_parcels.MUSIC, **DESKS, **ROOMS}.items():
		if only and name not in only: continue
		kit.rng = kit.rng.__class__(np.random.PCG64(zlib.crc32(name.encode())))
		for m in ("audio_score", "audio_desks", "audio_effects", "audio_parcels", "audio_things", "audio_rooms"): sys.modules[m].rng = kit.rng
		kit.save_ogg(os.path.join(OUT, "music", name + ".ogg"), fn(), GAIN[name], QUALITY.get(name, 1))
	print("done")

if __name__ == "__main__": main(sys.argv[1:])
