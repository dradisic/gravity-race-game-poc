extends CanvasLayer

@export var car_path: NodePath
@export var finish_line_path: NodePath

var _car: RigidBody3D
@onready var _label: Label = $SpeedLabel
@onready var _hint_label: Label = $HintLabel
@onready var _lap_label: Label = $LapLabel
var _handbrake_status: String = "ON"
var _finish_line: Area3D
var _lap_time: float = 0.0
var _timer_running: bool = false

func _ready() -> void:
	_resolve_car()
	_resolve_finish_line()

func _physics_process(_delta: float) -> void:
	if not _car:
		_resolve_car()
		if not _car:
			return
	var speed: float = _car.linear_velocity.length()
	if _timer_running:
		_lap_time += _delta
	if _car and _car.has_method("is_handbrake_on"):
		_handbrake_status = "ON" if _car.is_handbrake_on() else "OFF"
	if _label:
		_label.text = "%0.1f m/s" % speed
	if _lap_label:
		_lap_label.text = "Lap: %s" % _format_time(_lap_time)
	_update_hint()

func _resolve_car() -> void:
	if car_path.is_empty():
		return
	_car = get_node_or_null(car_path) as RigidBody3D
	if _car and _car.has_signal("handbrake_changed"):
		if not _car.handbrake_changed.is_connected(_on_handbrake_changed):
			_car.handbrake_changed.connect(_on_handbrake_changed)
		var initial_active := _car.is_handbrake_on() if _car.has_method("is_handbrake_on") else false
		_on_handbrake_changed(initial_active)

func _on_handbrake_changed(active: bool) -> void:
	_handbrake_status = "ON" if active else "OFF"
	if not active:
		_start_timer()
	else:
		_stop_timer(true)
	_update_hint()

func _update_hint() -> void:
	if not _hint_label:
		return
	var base_text: String = "Press B to toggle handbrake"
	if _handbrake_status != "":
		_hint_label.text = "Handbrake: %s\n%s" % [_handbrake_status, base_text]
	else:
		_hint_label.text = base_text

func _resolve_finish_line() -> void:
	if finish_line_path.is_empty():
		return
	_finish_line = get_node_or_null(finish_line_path) as Area3D
	if _finish_line and not _finish_line.body_entered.is_connected(_on_finish_body_entered):
		_finish_line.body_entered.connect(_on_finish_body_entered)

func _on_finish_body_entered(body: Node) -> void:
	if body == _car:
		_stop_timer()

func _start_timer() -> void:
	_lap_time = 0.0
	_timer_running = true

func _stop_timer(pause_only: bool = false) -> void:
	_timer_running = false
	if pause_only:
		return

func _format_time(seconds: float) -> String:
	var total_millis: int = int(seconds * 1000.0)
	var mins: int = int(floor(float(total_millis) / 60000.0))
	var secs: int = int(floor(float(total_millis % 60000) / 1000.0))
	var millis: int = total_millis % 1000
	return "%02d:%02d.%03d" % [mins, secs, millis]
