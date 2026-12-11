class_name LocaleText
extends RefCounted
## The game's text table and language setting.
##
## A static service like `QuestLog` (no autoload). Text lives here as stable
## keys so a future language only needs another dictionary — gameplay code asks
## for a key instead of carrying a literal. English is the source language and
## the fallback for every key that has not been extracted yet.
##
## This first pass covers the menus and HUD labels. Dialogue, quest and lore
## text is still written in its scripts and will be migrated branch by branch.

const LANGUAGE_ENGLISH := "English"
const DEFAULT_LANGUAGE := LANGUAGE_ENGLISH
const LANGUAGES: Array[String] = [LANGUAGE_ENGLISH]

const ENGLISH: Dictionary = {
	# main menu
	&"menu.title": "THE HOLLOW",
	&"menu.subtitle": "A STORY OF ROOTS, MEMORY & THINGS LEFT BEHIND",
	&"menu.new_game": "New Story",
	&"menu.continue": "Continue Story",
	&"menu.load_story": "Load Story",
	&"menu.almanac": "Almanac",
	&"menu.settings": "Settings",
	&"menu.credits": "Credits",
	&"menu.quit": "Leave the Hollow",
	&"menu.back": "Back",
	&"menu.tagline": "Some paths are easier to find than others.",
	&"credits.title": "Credits",
	&"menu.version": "Godot 4.7.2  |  Phase 1 - Walking Skeleton",
	&"settings.title": "Settings",
	&"settings.master": "Master volume",
	&"settings.fullscreen": "Fullscreen",
	&"settings.hint": "Changes are saved immediately.",
	&"settings.language": "Language",
	&"settings.only_english": "English is the only language available so far.",
	# pause menu
	&"pause.title": "PAUSED",
	&"pause.hint": "Press Esc to resume",
	&"pause.slot": "Save slot",
	&"pause.resume": "Resume",
	&"pause.save": "Save Game",
	&"pause.load": "Load Game",
	&"pause.autosave": "Load Autosave",
	&"pause.main_menu": "Return to Main Menu",
	&"pause.quit": "Quit to Desktop",
	&"pause.sound": "Sound",
	&"pause.music": "Music",
	&"pause.ambience": "Ambience",
	&"pause.effects": "Effects",
	&"pause.controller": "Controller",
	&"pause.deadzone": "Stick deadzone",
	&"pause.aim_assist": "Aim assist",
	&"pause.controls": "Controls",
	&"pause.character": "Character Creation",
	&"pause.select": "Select",
	# character creation
	&"create.title": "Before You Begin",
	&"create.intro": (
		"You are Rowan of Mycelgrove Hollow. Change the name or the face if you "
		+ "wish — the Hollow's story, your history and the people who know you "
		+ "stay exactly as they are."
	),
	&"create.name": "Name",
	&"create.look": "Look",
	&"create.hair_style": "Hair style",
	&"create.hair_color": "Hair color",
	&"create.eye_color": "Eye color",
	&"create.build": "Build",
	&"create.back": "Back",
	&"create.begin": "Begin",
	&"create.save": "Save",
	&"look.rowan": "Rowan",
	&"look.ash": "Ash",
	&"look.moss": "Moss",
	&"look.dusk": "Dusk",
	&"look.ember": "Ember",
	&"look.frost": "Frost",
	&"build.lean": "Lean",
	&"build.natural": "Natural",
	&"build.sturdy": "Sturdy",
	# controls screen
	&"controls.title": "Controls",
	&"controls.hint": (
		"Choose Rebind, then press a key, mouse button or controller button."
	),
	&"controls.gauge": (
		"Right stick and deadzone: the amber ring is the deadzone. "
		+ "Adjust it in the pause menu."
	),
	&"controls.rebind": "Rebind",
	&"controls.reset": "Reset defaults",
	&"controls.close": "Close",
	&"controls.press_key": "press a key...",
	&"controls.cancelled": "Cancelled.",
	&"controls.saved": "Saved. Choose Rebind to change another.",
	&"controls.defaults": "Defaults restored.",
	&"controls.waiting": "Press a key or controller button for %s. Esc cancels.",
	&"controls.conflict": "That input is already used by %s. Choose another.",
	# quick bar
	&"slot.weapon": "Weapon",
	&"slot.tool": "Tool",
	&"slot.armour": "Armour",
	&"slot.quick": "Quick",
	&"slot.unarmed": "Unarmed",
	&"slot.none": "None",
	&"slot.empty": "Empty",
}

static var _language: String = DEFAULT_LANGUAGE
## Source-English -> translated strings for each language. English is empty on
## purpose: the source text is already English, so lookup is the identity.
static var _source_tables: Dictionary = {LANGUAGE_ENGLISH: {}}
static var _source_table: Dictionary = {}


static func get_language() -> String:
	return _language


static func set_language(value: String) -> void:
	_language = value if LANGUAGES.has(value) else DEFAULT_LANGUAGE
	_source_table = _source_tables.get(_language, {})


static func get_languages() -> Array[String]:
	return LANGUAGES.duplicate()


static func has_key(key: StringName) -> bool:
	return ENGLISH.has(key)


static func get_keys() -> Array[StringName]:
	var result: Array[StringName] = []
	for key in ENGLISH:
		result.append(StringName(key))
	return result


## Installs (or replaces) the source-text translation table for a language.
## A future language is loaded by calling this with its dictionary; English
## stays identity unless a test installs a table for it.
static func install_source_table(language: String, table: Dictionary) -> void:
	_source_tables[language] = table.duplicate(true)
	if language == _language:
		_source_table = _source_tables[language]


## Runs a source string through the active language's table. Strings that have
## not been translated yet pass through unchanged, so the game is never left
## with blank dialogue during a gradual migration.
static func translate(source: String) -> String:
	return String(_source_table.get(source, source))


## Returns the text for `key` in the active language. `fallback` is only used
## by callers that still carry a literal during the migration; an unknown key
## with no fallback returns the key itself, which makes a missing entry loud
## in the UI instead of silently showing nothing.
static func get_text(key: StringName, fallback: String = "") -> String:
	var table: Dictionary = ENGLISH
	if table.has(key):
		return String(table[key])
	return fallback if not fallback.is_empty() else String(key)
