class_name Records
extends RefCounted
## What outlives a run: the letters he has read, how runs ended, and the closest call.

static var path := "user://records.cfg"      # tests and the bot set this to "" so nothing is saved
static var letters: Array = []               # ids of letters he has read, oldest first
static var mine: Array = []                  # ids of letters he has written to you
static var seen: Array = []                  # power-ups you have been dealt at least once
static var printed := {}                     # power-ups you have taken -> how many times
static var given := {}                       # things people have given him -> how many times
static var kept_with: Array = []             # power-ups you were holding when he got to 70
static var past: Array = []                  # one line for every finished run, oldest first
static var retired: Array = []               # which of the nine couriers you've retired, as Defs.courier() numbers
static var told: Array = []                  # things that have been explained, so they never are again
static var runs := 0
static var held := 0                         # runs that ended at 70
static var out := 0                          # runs where he made it to the top
static var most := 0                         # the most years one Bait has ever cost him
static var best_short := 0                   # the fewest coins he has ever fallen short by, 0 for never

static func read() -> void:
	var file := fetch(path) if path != "" else null
	if file == null: return
	letters = file.get_value("him", "letters", [])
	mine = file.get_value("you", "mine", [])
	best_short = file.get_value("him", "best_short", 0)
	most = file.get_value("him", "most", 0)
	seen = file.get_value("you", "seen", [])
	printed = file.get_value("you", "printed", {})
	given = file.get_value("him", "given", {})
	kept_with = file.get_value("you", "kept_with", [])
	past = file.get_value("you", "past", [])
	told = file.get_value("you", "told", [])
	retired = file.get_value("you", "retired", [0] if file.get_value("you", "held", 0) > 0 else [])      # before there were nine, there was only the first
	runs = file.get_value("you", "runs", 0)
	held = file.get_value("you", "held", 0)
	out = file.get_value("you", "out", 0)
	# Letters that have been rewritten are there to be read again. You haven't forgotten his name, though.
	var read_before := letters.size()
	letters = letters.filter(func(id): return Story.SINCE.has(id))
	mine = mine.filter(func(id): return Story.FOR_YOU.any(func(l): return l.id == id))
	if letters.size() < read_before and not told.has("name"): told.append("name")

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
	file.set_value("you", "told", told)
	file.set_value("you", "retired", retired)
	file.set_value("you", "runs", runs)
	file.set_value("you", "held", held)
	file.set_value("you", "out", out)
	put(file, path)

## Whether you can take this one on yet: the first, or any that's one step up from one you've retired.
static func is_open(wealth: int, ambition: int) -> bool:
	return wealth + ambition == 0 or wealth > 0 and retired.has(Defs.courier(wealth - 1, ambition)) or ambition > 0 and retired.has(Defs.courier(wealth, ambition - 1)) or retired.has(Defs.courier(wealth, ambition))

## Retiring the strongest courier there is finishes the job, and unlocks the next one.
static func job_done() -> bool: return retired.has(Defs.courier(2, 2))

## Written beside the old one and then swapped, so there's always one whole copy.
static func put(file: ConfigFile, to: String) -> void:
	file.set_value("end", "whole", true)
	if file.save(to + ".new") != OK: return
	var old := ConfigFile.new()
	if old.load(to) == OK and old.has_section_key("end", "whole"): DirAccess.rename_absolute(_full(to), _full(to + ".old"))
	DirAccess.rename_absolute(_full(to + ".new"), _full(to))

## The newest whole copy, or null.
static func fetch(from: String) -> ConfigFile:
	var part: ConfigFile = null
	for at in [from, from + ".old"]:
		var file := ConfigFile.new()
		if not FileAccess.file_exists(at) or file.load(at) != OK: continue
		if file.has_section_key("end", "whole"): return file
		if part == null: part = file      # written before copies were kept
	return part

static func scrap(at: String) -> void:
	for f in [at, at + ".old", at + ".new"]: if FileAccess.file_exists(f): DirAccess.remove_absolute(_full(f))

static func _full(at: String) -> String: return ProjectSettings.globalize_path(at)

static func clear() -> void:
	clear_memory()
	write()

static func clear_memory() -> void:
	letters = []; mine = []; told = []; seen = []; past = []; retired = []; printed = {}; given = {}; kept_with = []; runs = 0; held = 0; out = 0; best_short = 0; most = 0
