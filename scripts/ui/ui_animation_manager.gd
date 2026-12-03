class_name UIAnimationManager
extends Node

const BASE_MODULATE_META := "ui_animation_base_modulate"
const BASE_SCALE_META := "ui_animation_base_scale"
const BASE_PIVOT_META := "ui_animation_base_pivot"
const TWEEN_META := "ui_animation_tween"
const BUTTON_REGISTERED_META := "ui_animation_button_registered"
const BUTTON_ENTERED_META := "ui_animation_button_entered"
const SCENE_ENTERED_META := "ui_animation_scene_entered"
const TRANSITION_STARTED_META := "ui_animation_transition_started"
const TRANSITION_DISABLED_META := "ui_animation_transition_disabled"
const TRANSITION_LAYER_NAME := "UISlideTransition"
const TRANSITION_SNAPSHOT_NAME := "OldSceneSnapshot"
const PENDING_ROOTS_META := "ui_transition_pending_roots"

static var _manager_refs: Array[WeakRef] = []
static var _activation_counter := 0
static var _active_manager_id := 0
static var _last_pointer_frame := -1
static var _last_pointer_position := Vector2.ZERO
static var _last_pointer_root_id := 0
static var _transition_in_progress := false

class RippleEffect extends Control:
	var tint := Color.WHITE
	var progress := 0.0:
		set(value):
			progress = value
			queue_redraw()

	func _draw() -> void:
		var color := tint
		color.a *= (1.0 - progress) * 0.42
		draw_arc(
			size * 0.5,
			lerpf(7.0, 29.0, progress),
			0.0,
			TAU,
			28,
			color,
			3.0,
			true
		)


var _root: Control
var _button_order := 0
var _activation_order := 0


static func apply_to_scene(root: Control) -> void:
	if not is_instance_valid(root):
		return
	var manager := _get_manager(root)
	manager._apply(root)


static func register_button(root: Control, button: Button) -> void:
	if not is_instance_valid(root) or not is_instance_valid(button):
		return
	var manager := _get_manager(root)
	manager._register_button(button)


static func transition(root: Control, action: Callable) -> bool:
	if not is_instance_valid(root) or not action.is_valid():
		return false
	var manager := _get_manager(root)
	return manager._begin_transition(root, action)


static func show_with_fade(root: Control) -> void:
	if not is_instance_valid(root):
		return
	var manager := _get_manager(root)
	manager._activate_input_manager()
	manager._fade_in(root)


static func animate_result_sequence(root: Control, groups: Array) -> void:
	if not is_instance_valid(root):
		return
	_get_manager(root)._animate_result_sequence(groups)


static func _get_manager(root: Control) -> UIAnimationManager:
	var manager := root.get_node_or_null(NodePath("UIAnimationManager")) as UIAnimationManager
	if manager == null:
		manager = UIAnimationManager.new()
		manager.name = "UIAnimationManager"
		manager._root = root
		root.add_child(manager)
		root.visibility_changed.connect(manager._on_root_visibility_changed)
		manager.set_process_input(true)
		_manager_refs.append(weakref(manager))
	return manager


func _apply(root: Control) -> void:
	_root = root
	if root.is_visible_in_tree():
		_activate_input_manager()
	if GameSettings.effective_animation_mode() == "off":
		_restore_animated_controls(root)
	elif not root.has_meta(SCENE_ENTERED_META) and root.is_visible_in_tree():
		root.set_meta(SCENE_ENTERED_META, true)
		_fade_in(root)
	for node in root.find_children("*", "Button", true, false):
		_register_button(node as Button)


func _register_button(button: Button) -> void:
	if not button.has_meta(BUTTON_REGISTERED_META):
		button.set_meta(BUTTON_REGISTERED_META, true)
		button.set_meta(BASE_MODULATE_META, button.modulate)
		button.set_meta(BASE_SCALE_META, button.scale)
		button.set_meta(BASE_PIVOT_META, button.pivot_offset)
		button.button_down.connect(_on_button_down.bind(button))
		button.button_up.connect(_on_button_up.bind(button))
	if (
		not button.has_meta(BUTTON_ENTERED_META)
		and button.is_visible_in_tree()
		and GameSettings.effective_animation_mode() != "off"
	):
		button.set_meta(BUTTON_ENTERED_META, true)
		var delay := minf(float(_button_order) * 0.012, 0.1)
		_button_order += 1
		_fade_in(button, delay)


func _fade_in(target: CanvasItem, delay: float = 0.0) -> void:
	if GameSettings.effective_animation_mode() == "off":
		_restore(target)
		return
	var base := _base_modulate(target)
	_cancel_tween(target)
	var start := base
	start.a = 0.0
	target.modulate = start
	var tween := target.create_tween()
	target.set_meta(TWEEN_META, tween)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(target, "modulate", base, _fade_duration())


func _begin_transition(root: Control, action: Callable) -> bool:
	if _transition_in_progress or root.has_meta(TRANSITION_STARTED_META):
		return false
	root.set_meta(TRANSITION_STARTED_META, true)
	if (
		GameSettings.effective_animation_mode() == "off"
		or not root.is_visible_in_tree()
		or DisplayServer.get_name() == "headless"
	):
		action.call()
		UIAnimationManager._release_transition(root)
		return true

	var viewport := root.get_viewport()
	if viewport == null:
		action.call()
		UIAnimationManager._release_transition(root)
		return true
	var image := viewport.get_texture().get_image()
	if image == null or image.get_width() <= 0 or image.get_height() <= 0:
		action.call()
		UIAnimationManager._release_transition(root)
		return true
	var snapshot_texture := ImageTexture.create_from_image(image)
	if snapshot_texture == null:
		action.call()
		UIAnimationManager._release_transition(root)
		return true

	var layer := _get_transition_layer(root.get_tree())
	_transition_in_progress = true
	_set_transition_buttons(root, true)
	_register_transition_root(layer, root)

	var snapshot := TextureRect.new()
	snapshot.name = TRANSITION_SNAPSHOT_NAME
	snapshot.texture = snapshot_texture
	snapshot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	snapshot.stretch_mode = TextureRect.STRETCH_SCALE
	snapshot.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	snapshot.position = Vector2.ZERO
	snapshot.size = viewport.get_visible_rect().size
	snapshot.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(snapshot)
	var tween := snapshot.create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(snapshot, "position:x", -snapshot.size.x, _transition_duration())
	tween.tween_callback(func() -> void:
		UIAnimationManager._finish_transition_layer(layer)
	)
	action.call()
	return true


static func _get_transition_layer(tree: SceneTree) -> CanvasLayer:
	var layer := tree.root.get_node_or_null(NodePath(TRANSITION_LAYER_NAME)) as CanvasLayer
	if layer == null:
		layer = CanvasLayer.new()
		layer.name = TRANSITION_LAYER_NAME
		layer.layer = 127
		layer.process_mode = Node.PROCESS_MODE_ALWAYS
		tree.root.add_child(layer)
	return layer


static func _register_transition_root(layer: CanvasLayer, root: Control) -> void:
	var roots: Array = []
	if layer.has_meta(PENDING_ROOTS_META):
		roots = layer.get_meta(PENDING_ROOTS_META)
	roots.append(weakref(root))
	layer.set_meta(PENDING_ROOTS_META, roots)


static func _finish_transition_layer(layer: CanvasLayer) -> void:
	if not is_instance_valid(layer):
		return
	if layer.has_meta(PENDING_ROOTS_META):
		for root_ref in layer.get_meta(PENDING_ROOTS_META):
			var root := root_ref.get_ref() as Control
			if is_instance_valid(root):
				_release_transition(root)
	layer.queue_free()
	_transition_in_progress = false


static func _release_transition(root: Control) -> void:
	if not is_instance_valid(root):
		return
	if root.has_meta(TRANSITION_STARTED_META):
		root.remove_meta(TRANSITION_STARTED_META)
	var manager := root.get_node_or_null(NodePath("UIAnimationManager")) as UIAnimationManager
	if manager != null:
		manager._set_transition_buttons(root, false)


func _animate_result_sequence(groups: Array) -> void:
	var mode := GameSettings.effective_animation_mode()
	if mode == "off":
		return
	var delay := _fade_duration()
	var gap := 0.16 if mode == "full" else 0.07
	var duration := 0.2 if mode == "full" else 0.12
	for group in groups:
		for item in group:
			if item is CanvasItem and is_instance_valid(item):
				_fade_item(item as CanvasItem, delay, duration)
		delay += gap


func _fade_item(item: CanvasItem, delay: float, duration: float) -> void:
	var base := _base_modulate(item)
	_cancel_tween(item)
	var start := base
	start.a = 0.0
	item.modulate = start
	var tween := item.create_tween()
	item.set_meta(TWEEN_META, tween)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(delay)
	tween.tween_property(item, "modulate", base, duration)


func _on_button_down(button: Button) -> void:
	if not is_instance_valid(button):
		return
	var base := _base_modulate(button)
	_cancel_tween(button)
	button.pivot_offset = button.size * 0.5
	button.modulate = base.darkened(0.08)
	if GameSettings.effective_animation_mode() == "off":
		return
	var base_scale := _base_scale(button)
	var duration := 0.12 if GameSettings.effective_animation_mode() == "reduced" else 0.14
	var tween := button.create_tween()
	button.set_meta(TWEEN_META, tween)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", base_scale * 0.97, duration)
	tween.parallel().tween_property(button, "modulate", base.darkened(0.08), duration)


func _on_button_up(button: Button) -> void:
	if not is_instance_valid(button):
		return
	var base := _base_modulate(button)
	var base_scale := _base_scale(button)
	var base_pivot := _base_pivot(button)
	_cancel_tween(button)
	if GameSettings.effective_animation_mode() == "off":
		button.modulate = base
		button.scale = base_scale
		button.pivot_offset = base_pivot
		return
	var duration := 0.12 if GameSettings.effective_animation_mode() == "reduced" else 0.14
	var tween := button.create_tween()
	button.set_meta(TWEEN_META, tween)
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", base_scale, duration)
	tween.parallel().tween_property(button, "modulate", base, duration)
	tween.tween_callback(func() -> void:
		if is_instance_valid(button):
			button.pivot_offset = base_pivot
	)


func _input(event: InputEvent) -> void:
	if _active_manager_id != get_instance_id() or not is_instance_valid(_root):
		return
	if (
		not _root.is_visible_in_tree()
		or not GameSettings.touch_effects_enabled
		or _transition_in_progress
	):
		return
	if GameState.current_state == GameState.Flow.PLAYING:
		return
	var pointer_position: Vector2
	if event is InputEventMouseButton:
		if not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
			return
		pointer_position = event.position
	elif event is InputEventScreenTouch:
		if not event.pressed:
			return
		pointer_position = event.position
	else:
		return
	if not is_instance_valid(_root):
		return
	var local_position := _root.get_global_transform_with_canvas().affine_inverse() * pointer_position
	var frame := Engine.get_process_frames()
	var root_id := _root.get_instance_id()
	if (
		frame == _last_pointer_frame
		and root_id == _last_pointer_root_id
		and local_position.distance_squared_to(_last_pointer_position) < 1.0
	):
		return
	_last_pointer_frame = frame
	_last_pointer_root_id = root_id
	_last_pointer_position = local_position
	_spawn_ripple(local_position)


func _spawn_ripple(position: Vector2) -> void:
	var ripple := RippleEffect.new()
	ripple.name = "TouchRipple"
	ripple.size = Vector2(64.0, 64.0)
	ripple.position = position - ripple.size * 0.5
	ripple.tint = _accent_color()
	ripple.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ripple.z_index = 80
	_root.add_child(ripple)
	var mode := GameSettings.effective_animation_mode()
	var tween := ripple.create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(ripple, "progress", 1.0, 0.24 if mode == "reduced" else 0.4)
	tween.tween_callback(ripple.queue_free)


func _restore_animated_controls(root: Control) -> void:
	for node in root.find_children("*", "CanvasItem", true, false):
		if node is RippleEffect:
			node.queue_free()
		else:
			_restore(node as CanvasItem)
	_restore(root)


func _set_transition_buttons(root: Control, locked: bool) -> void:
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if locked:
			button.set_meta(TRANSITION_DISABLED_META, button.disabled)
			_reset_button_visual(button)
			button.disabled = true
		elif button.has_meta(TRANSITION_DISABLED_META):
			button.disabled = bool(button.get_meta(TRANSITION_DISABLED_META))
			button.remove_meta(TRANSITION_DISABLED_META)


func _on_root_visibility_changed() -> void:
	if not is_instance_valid(_root):
		return
	if _root.is_visible_in_tree():
		_activate_input_manager()
		return
	if _root.has_meta(TRANSITION_STARTED_META):
		_root.remove_meta(TRANSITION_STARTED_META)
		_set_transition_buttons(_root, false)
	if _active_manager_id == get_instance_id():
		_activate_latest_visible_manager()


func _activate_input_manager() -> void:
	if not is_instance_valid(_root) or not _root.is_visible_in_tree():
		return
	_activation_counter += 1
	_activation_order = _activation_counter
	_active_manager_id = get_instance_id()


static func _activate_latest_visible_manager() -> void:
	var active_order := -1
	_active_manager_id = 0
	var valid_refs: Array[WeakRef] = []
	for manager_ref in _manager_refs:
		var manager := manager_ref.get_ref() as UIAnimationManager
		if not is_instance_valid(manager):
			continue
		valid_refs.append(manager_ref)
		if (
			is_instance_valid(manager._root)
			and manager._root.is_visible_in_tree()
			and manager._activation_order > active_order
		):
			active_order = manager._activation_order
			_active_manager_id = manager.get_instance_id()
	_manager_refs = valid_refs


func _restore(target: CanvasItem) -> void:
	if target.has_meta(BASE_MODULATE_META):
		_cancel_tween(target)
		target.modulate = target.get_meta(BASE_MODULATE_META)
	if target is Control:
		_reset_button_visual(target as Control)


func _reset_button_visual(button: Control) -> void:
	if button.has_meta(BASE_SCALE_META):
		button.scale = _base_scale(button)
	if button.has_meta(BASE_PIVOT_META):
		button.pivot_offset = _base_pivot(button)


func _base_modulate(target: CanvasItem) -> Color:
	if not target.has_meta(BASE_MODULATE_META):
		target.set_meta(BASE_MODULATE_META, target.modulate)
	var base: Color = target.get_meta(BASE_MODULATE_META)
	return base


func _base_scale(button: Control) -> Vector2:
	if not button.has_meta(BASE_SCALE_META):
		button.set_meta(BASE_SCALE_META, button.scale)
	var base: Vector2 = button.get_meta(BASE_SCALE_META)
	return base


func _base_pivot(button: Control) -> Vector2:
	if not button.has_meta(BASE_PIVOT_META):
		button.set_meta(BASE_PIVOT_META, button.pivot_offset)
	var base: Vector2 = button.get_meta(BASE_PIVOT_META)
	return base


func _cancel_tween(target: CanvasItem) -> void:
	if not target.has_meta(TWEEN_META):
		return
	var current: Variant = target.get_meta(TWEEN_META)
	if current is Tween and current.is_running():
		current.kill()


func _fade_duration() -> float:
	return 0.16 if GameSettings.effective_animation_mode() == "reduced" else 0.28


func _transition_duration() -> float:
	return 0.14 if GameSettings.effective_animation_mode() == "reduced" else 0.25


func _accent_color() -> Color:
	match GameSettings.effective_color_theme():
		"high_contrast":
			return Color(1.0, 0.88, 0.15, 1.0)
		"warm":
			return Color(1.0, 0.76, 0.42, 1.0)
		_:
			return Color(0.45, 0.84, 0.83, 1.0)
