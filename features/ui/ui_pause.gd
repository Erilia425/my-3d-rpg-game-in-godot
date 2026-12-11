class_name UiPause
extends RefCounted
## A reference-counted "soft pause" for full-screen menus.
##
## The real pause menu uses `Game.pause_game()` and shows itself; these UI
## panels freeze the world without opening that menu. Every panel passes itself
## as the owner. A panel freed while still open (a scene change mid-dialogue,
## for example) releases its own pause automatically, so the world can never
## stay frozen with no visible panel.
##
## Every panel that pushes here must set its own UI root to PROCESS_MODE_ALWAYS,
## otherwise the pause would stop the very input that closes the panel.

static var _count := 0
## WeakRef per open panel. A freed owner is removed on the next push/pop/reset.
static var _owners: Array = []


static func push(owner: Object = null) -> void:
	_prune()
	_count += 1
	_owners.append(weakref(owner) if owner != null else null)
	_apply()


static func pop() -> void:
	_prune()
	_count = maxi(_count - 1, 0)
	if not _owners.is_empty():
		_owners.pop_back()
	_apply()


static func is_active() -> bool:
	_prune()
	return _count > 0


static func reset() -> void:
	_count = 0
	_owners.clear()
	_apply()


static func _prune() -> void:
	var living: Array = []
	for ref in _owners:
		if ref == null or (ref as WeakRef).get_ref() != null:
			living.append(ref)
		else:
			_count = maxi(_count - 1, 0)
	_owners = living


static func _apply() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	# Never undo the real pause menu. If the game itself is paused, stay paused
	# even when the last soft-paused panel closes.
	var game_paused := (
		is_instance_valid(Game) and Game.state == Game.State.PAUSED
	)
	tree.paused = _count > 0 or game_paused
	# A soft-paused panel releases the cursor while it is open. When the last
	# one closes during ordinary gameplay, put the cursor back under the
	# crosshair instead of leaving it free to drift off the window.
	if (
		_count == 0
		and not game_paused
		and is_instance_valid(Game)
		and Game.state == Game.State.PLAYING
	):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
