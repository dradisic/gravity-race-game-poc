extends Node3D

@export var target_path: NodePath
@export var height_offset: float = 5.5
@export var follow_distance: float = 14.0
@export var lateral_offset: float = 0.0
@export var follow_damping: float = 5.0
@export var vertical_damping: float = 6.0
@export var look_ahead_ratio: float = 0.5
@export var velocity_look_weight: float = 0.15
@export var look_height_offset: float = 1.6
@export var retract_distance: float = 12.0
@export var collision_radius: float = 0.8

var _target: RigidBody3D

func _ready() -> void:
	_resolve_target()

func _physics_process(delta: float) -> void:
	if not _target:
		_resolve_target()
		if not _target:
			return

	var target_transform: Transform3D = _target.global_transform
	var forward: Vector3 = -target_transform.basis.z.normalized()
	var forward_flat: Vector3 = Vector3(forward.x, 0.0, forward.z)
	if forward_flat.length_squared() < 0.0001:
		forward_flat = forward
	else:
		forward_flat = forward_flat.normalized()

	var right: Vector3 = target_transform.basis.x.normalized()
	var right_flat: Vector3 = Vector3(right.x, 0.0, right.z)
	if right_flat.length_squared() < 0.0001:
		right_flat = forward_flat.cross(Vector3.UP).normalized()
	else:
		right_flat = right_flat.normalized()
	var target_position: Vector3 = target_transform.origin

	var desired_position: Vector3 = target_position
	desired_position -= forward_flat * follow_distance
	desired_position += right_flat * lateral_offset
	desired_position.y = target_position.y + height_offset
	desired_position = _apply_obstruction_offset(target_position, desired_position)

	var horizontal_source: Vector3 = Vector3(global_position.x, desired_position.y, global_position.z)
	var horizontal_target: Vector3 = Vector3(desired_position.x, desired_position.y, desired_position.z)
	var lerp_factor: float = clamp(follow_damping * delta, 0.0, 1.0)
	var vertical_factor: float = clamp(vertical_damping * delta, 0.0, 1.0)

	var blended_horizontal: Vector3 = horizontal_source.lerp(horizontal_target, lerp_factor)
	var blended_height: float = lerp(global_position.y, desired_position.y, vertical_factor)
	global_position = Vector3(blended_horizontal.x, blended_height, blended_horizontal.z)

	var look_target: Vector3 = target_position + forward_flat * (follow_distance * look_ahead_ratio)
	look_target += Vector3.UP * look_height_offset
	look_target += _target.linear_velocity * velocity_look_weight
	look_at(look_target, Vector3.UP)

func _resolve_target() -> void:
	if target_path.is_empty():
		return
	_target = get_node_or_null(target_path) as RigidBody3D

func _apply_obstruction_offset(target_position: Vector3, desired_position: Vector3) -> Vector3:
	var direction: Vector3 = desired_position - target_position
	var distance: float = direction.length()
	if distance <= 0.001:
		return desired_position
	direction = direction.normalized()

	var space_state := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(target_position, desired_position)
	query.exclude = [ _target ]
	var result := space_state.intersect_ray(query)
	if result:
		var hit_position: Vector3 = result.position - direction * collision_radius
		var retracted: Vector3 = target_position + direction * clamp((hit_position - target_position).length(), retract_distance, distance)
		retracted.y = desired_position.y
		return retracted
	return desired_position
