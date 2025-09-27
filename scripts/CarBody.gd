extends RigidBody3D

@export var max_steer_deg: float = 35.0
@export var lateral_grip: float = 60.0
@export var drag: float = 0.02
@export var roll_damping: float = 0.15
@export var steer_torque_factor: float = 0.6
@export var max_turn_torque: float = 60.0
@export var min_turn_torque: float = 12.0
@export var upright_strength: float = 8.0
@export var yaw_damping: float = 4.0
@export var ray_length: float = 2.5
@export var wheel_radius: float = 0.45
@export var wheel_spin_paths: Array[NodePath] = []
@export var front_pivot_paths: Array[NodePath] = []
@export var trail_path: NodePath
@export var air_upright_scale: float = 0.5
@export var landing_pitch_damp: float = 0.2
@export var landing_roll_damp: float = 0.2
@export var ground_downforce: float = 900.0
@export var air_downforce: float = 300.0
@export var downforce_speed_reference: float = 40.0
@export var tilt_stabilizer: float = 8.0

signal handbrake_changed(active: bool)

@onready var ground_ray: RayCast3D = $GroundRay

@onready var _wheel_spinners: Array[Node3D] = _resolve_nodes(wheel_spin_paths)
@onready var _front_pivots: Array[Node3D] = _resolve_nodes(front_pivot_paths)
@onready var _speed_trail: MeshInstance3D = get_node_or_null(trail_path)
var _ground_rays: Array[RayCast3D] = []

var _steer_input: float = 0.0
var _start_transform: Transform3D
var _surface_normal: Vector3 = Vector3.UP
var _on_ground: bool = false
var _trail_material: StandardMaterial3D
var _trail_base_emission: Color = Color(0, 0, 0, 1)
var _handbrake_on: bool = true

func _ready() -> void:
	custom_integrator = false
	sleeping = false
	_start_transform = global_transform
	if ground_ray:
		ground_ray.target_position = Vector3.DOWN * ray_length
		ground_ray.enabled = true
	_ground_rays = _collect_ground_rays()
	for ray in _ground_rays:
		if not ray:
			continue
		ray.target_position = Vector3.DOWN * ray_length
		ray.enabled = true
	if _speed_trail and _speed_trail.material_override:
		var material := _speed_trail.material_override
		if material is StandardMaterial3D:
			if not material.resource_local_to_scene:
				material = material.duplicate() as StandardMaterial3D
				material.resource_local_to_scene = true
				_speed_trail.material_override = material
			_trail_material = material
			_trail_base_emission = material.emission
	handbrake_changed.emit(_handbrake_on)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset"):
		_reset_to_start()
	elif event.is_action_pressed("handbrake_toggle"):
		_set_handbrake(not _handbrake_on)

func _physics_process(_delta: float) -> void:
	_steer_input = Input.get_action_strength("ui_left") - Input.get_action_strength("ui_right")
	var was_on_ground: bool = _on_ground
	_update_ground_contact()
	if _on_ground and not was_on_ground:
		_dampen_landing()
	if _handbrake_on:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		if _on_ground:
			_apply_upright_torque(_surface_normal)
		else:
			_apply_upright_torque(Vector3.UP, air_upright_scale)
		_update_visuals(_delta)
		return

	_apply_steering()
	_apply_lateral_grip()
	_apply_damping()
	if _on_ground:
		_apply_downforce(_surface_normal)
		_apply_upright_torque(_surface_normal)
	else:
		_apply_upright_torque(Vector3.UP, air_upright_scale)
		_apply_downforce(Vector3.UP)
	_update_visuals(_delta)

func _update_ground_contact() -> void:
	_surface_normal = Vector3.ZERO
	_on_ground = false
	var hits: int = 0
	for ray in _ground_rays:
		if not ray:
			continue
		if ray.is_colliding():
			_surface_normal += ray.get_collision_normal()
			hits += 1
	if hits > 0:
		_surface_normal = (_surface_normal / hits).normalized()
		_on_ground = true
	else:
		_surface_normal = Vector3.UP

func _apply_steering() -> void:
	_update_front_wheels(_steer_input)
	if _steer_input == 0.0:
		return
	var speed: float = linear_velocity.length()
	var turn_power: float = clamp(speed * steer_torque_factor, 0.0, max_turn_torque)
	if _on_ground:
		if turn_power < min_turn_torque:
			turn_power = min_turn_torque
	elif turn_power == 0.0:
		turn_power = min_turn_torque * 0.5
	var desired_yaw: float = deg_to_rad(max_steer_deg) * _steer_input
	apply_torque(Vector3.UP * desired_yaw * turn_power)

func _apply_lateral_grip() -> void:
	var right_dir: Vector3 = global_transform.basis.x
	if _on_ground:
		var right_flat: Vector3 = right_dir - _surface_normal * right_dir.dot(_surface_normal)
		right_dir = right_flat.normalized() if right_flat.length_squared() > 0.0001 else right_dir.normalized()
	else:
		right_dir = right_dir.normalized()
	var side_speed: float = right_dir.dot(linear_velocity)
	if side_speed == 0.0:
		return
	apply_central_force(-right_dir * side_speed * lateral_grip)

func _apply_damping() -> void:
	if linear_velocity.length_squared() > 0.0:
		apply_central_force(-linear_velocity * drag)
	if angular_velocity.length_squared() > 0.0:
		apply_torque(-angular_velocity * roll_damping)
	if yaw_damping > 0.0:
		apply_torque(Vector3.UP * -angular_velocity.y * yaw_damping)
	if _on_ground and tilt_stabilizer > 0.0:
		var tilt: Vector3 = Vector3(angular_velocity.x, 0.0, angular_velocity.z)
		apply_torque(Vector3(-tilt.x, 0.0, -tilt.z) * tilt_stabilizer)

func _apply_downforce(up_dir: Vector3) -> void:
	var force_dir: Vector3 = -up_dir.normalized()
	if _on_ground:
		var speed_ratio: float = clamp(linear_velocity.length() / max(downforce_speed_reference, 0.001), 0.0, 1.0)
		apply_central_force(force_dir * ground_downforce * speed_ratio)
	else:
		apply_central_force(force_dir * air_downforce)

func _apply_upright_torque(desired_up: Vector3, strength_scale: float = 1.0) -> void:
	var current_up: Vector3 = global_transform.basis.y
	var axis: Vector3 = current_up.cross(desired_up)
	var sin_angle: float = axis.length()
	if sin_angle < 0.0001:
		return
	axis /= sin_angle
	var angle: float = asin(clamp(sin_angle, -1.0, 1.0))
	apply_torque(axis * angle * upright_strength * strength_scale)

func _reset_to_start() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = _start_transform
	if ground_ray:
		ground_ray.force_raycast_update()
	_set_handbrake(true, false)
	handbrake_changed.emit(_handbrake_on)

func _update_visuals(delta: float) -> void:
	var forward_dir: Vector3 = -global_transform.basis.z
	var forward_speed: float = linear_velocity.dot(forward_dir)
	if wheel_radius > 0.0:
		var rotation_amount: float = (forward_speed / wheel_radius) * delta
		for wheel in _wheel_spinners:
			if wheel:
				wheel.rotate_x(rotation_amount)
	var intensity: float = clamp(abs(forward_speed) / max(downforce_speed_reference, 0.001), 0.0, 1.0)
	if _speed_trail:
		_speed_trail.visible = intensity > 0.05
		if _trail_material:
			_trail_material.emission = _trail_base_emission * intensity

func _update_front_wheels(steer_amount: float) -> void:
	var yaw: float = deg_to_rad(max_steer_deg) * steer_amount
	for pivot in _front_pivots:
		if pivot:
			pivot.rotation.y = yaw

func _resolve_nodes(paths: Array[NodePath]) -> Array[Node3D]:
	var result: Array[Node3D] = []
	for path in paths:
		if path.is_empty():
			continue
		var node := get_node_or_null(path)
		if node:
			result.append(node as Node3D)
	return result

func _collect_ground_rays() -> Array[RayCast3D]:
	var rays: Array[RayCast3D] = []
	for child in get_children():
		if child is RayCast3D:
			rays.append(child)
	return rays

func _dampen_landing() -> void:
	var surface_dir: Vector3 = _surface_normal.normalized()
	if surface_dir == Vector3.ZERO:
		surface_dir = Vector3.UP
	var normal_speed: float = linear_velocity.dot(surface_dir)
	if normal_speed > 0.0:
		linear_velocity -= surface_dir * normal_speed
	angular_velocity.x *= landing_pitch_damp
	angular_velocity.z *= landing_roll_damp

func _set_handbrake(active: bool, should_emit: bool = true) -> void:
	if _handbrake_on == active:
		return
	_handbrake_on = active
	if _handbrake_on:
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		sleeping = true
	if should_emit:
		handbrake_changed.emit(_handbrake_on)
	if not _handbrake_on:
		sleeping = false

func is_handbrake_on() -> bool:
	return _handbrake_on
