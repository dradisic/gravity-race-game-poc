extends CanvasLayer

@export var car_path: NodePath

var _car: RigidBody3D
@onready var _label: Label = $SpeedLabel
@onready var _hint_label: Label = $HintLabel
var _handbrake_status: String = "Handbrake: ON"

func _ready() -> void:
    _resolve_car()

func _physics_process(_delta: float) -> void:
    if not _car:
        _resolve_car()
        if not _car:
            return
    var speed: float = _car.linear_velocity.length()
    if _car and _car.has_method("is_handbrake_on"):
        _handbrake_status = "Handbrake: %s" % ("ON" if _car.is_handbrake_on() else "OFF")
    if _label:
        _label.text = "%0.1f m/s\n%s" % [speed, _handbrake_status]
    _update_hint()

func _resolve_car() -> void:
    if car_path.is_empty():
        return
    _car = get_node_or_null(car_path) as RigidBody3D
    if _car and _car.has_signal("handbrake_changed"):
        if not _car.handbrake_changed.is_connected(_on_handbrake_changed):
            _car.handbrake_changed.connect(_on_handbrake_changed)
        _on_handbrake_changed(_car.is_handbrake_on() if _car.has_method("is_handbrake_on") else false)

func _on_handbrake_changed(active: bool) -> void:
    _handbrake_status = "Handbrake: %s" % ("ON" if active else "OFF")
    _update_hint()

func _update_hint() -> void:
    if not _hint_label:
        return
    var base_text: String = "Press B to toggle handbrake"
    if _handbrake_status != "":
        _hint_label.text = "%s\n%s" % [_handbrake_status, base_text]
    else:
        _hint_label.text = base_text
