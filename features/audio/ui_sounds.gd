class_name UiSounds
extends RefCounted
## Short synthesised clicks for menus and panels.
##
## A static service like `UiStyle` (no autoload). `attach()` walks a menu's
## buttons once and gives each a click on press; `play()` is also public so a
## screen can play a confirm, back or error cue explicitly. Sounds ride the
## existing UI bus, and headless runs stay silent.

const BUS := "UI"
const CLICK: AudioStream = preload("res://assets/audio/sfx/ui_click.wav")
const CONFIRM: AudioStream = preload("res://assets/audio/sfx/ui_confirm.wav")
const BACK: AudioStream = preload("res://assets/audio/sfx/ui_back.wav")
const ERROR: AudioStream = preload("res://assets/audio/sfx/ui_error.wav")


static func play(kind: StringName = &"click") -> void:
	if DisplayServer.get_name() == "headless":
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var stream: AudioStream = CLICK
	match kind:
		&"confirm":
			stream = CONFIRM
		&"back":
			stream = BACK
		&"error":
			stream = ERROR
	var player := AudioStreamPlayer.new()
	player.name = "UiSound"
	player.stream = stream
	player.bus = BUS
	tree.root.add_child(player)
	player.finished.connect(_free_player.bind(player))
	player.play()


static func attach(root: Node) -> void:
	if root == null or root.has_meta("ui_sounds_attached"):
		return
	root.set_meta("ui_sounds_attached", true)
	_walk(root)


static func _walk(node: Node) -> void:
	for child in node.get_children():
		# A child menu may have attached itself already; skip the whole branch.
		if child.has_meta("ui_sounds_attached"):
			continue
		if child is Button:
			(child as Button).pressed.connect(_on_pressed)
		_walk(child)


static func _on_pressed() -> void:
	play(&"click")


static func _free_player(player: AudioStreamPlayer) -> void:
	if is_instance_valid(player):
		player.queue_free()
