class_name Records
extends RefCounted
## What outlives a run: the letters he has read, how runs ended, and the closest call.

static var path := "user://records.cfg"      # tests and the bot set this to "" so nothing is saved
static var letters: Array = []               # ids of letters he has read, oldest first
static var mine: Array = []                  # ids of letters he has written to you
static var seen: Array = []                  # power-ups you have been dealt at least once
static var printed := {}                     # power-ups you have taken -> how many times
static var given := {}                       # things people have given him -> how many times
static var kept_with: Array = []             # power-ups you were holding when you kept him to the end
static var past: Array = []                  # one line for every finished run, oldest first
static var runs := 0
static var held := 0                         # runs that ended at 70
static var out := 0                          # runs that ended with a signature
static var most := 0                         # the most years one Bait has ever cost him
static var best_short := 0                   # the fewest coins he has ever fallen short by, 0 for never

static func read() -> void:
	var file := ConfigFile.new()
	if path == "" or file.load(path) != OK: return
	letters = file.get_value("him", "letters", [])
	mine = file.get_value("you", "mine", [])
	best_short = file.get_value("him", "best_short", 0)
	most = file.get_value("him", "most", 0)
	seen = file.get_value("you", "seen", [])
	printed = file.get_value("you", "printed", {})
	given = file.get_value("him", "given", {})
	kept_with = file.get_value("you", "kept_with", [])
	past = file.get_value("you", "past", [])
	runs = file.get_value("you", "runs", 0)
	held = file.get_value("you", "held", 0)
	out = file.get_value("you", "out", 0)

static func write() -> void:
	if path == "": return
	var file := ConfigFile.new()
	file.set_value("him", "letters", letters)
	file.set_value("him", "best_short", best_short)
	file.set_value("him", "most", most)
	file.set_value("you", "seen", seen)
	file.set_value("you", "mine", mine)
	file.set_value("you", "printed", printed)
	file.set_value("him", "given", given)
	file.set_value("you", "kept_with", kept_with)
	file.set_value("you", "past", past)
	file.set_value("you", "runs", runs)
	file.set_value("you", "held", held)
	file.set_value("you", "out", out)
	file.save(path)

static func clear() -> void:
	letters = []; mine = []; seen = []; past = []; printed = {}; given = {}; kept_with = []; runs = 0; held = 0; out = 0; best_short = 0; most = 0
	write()
