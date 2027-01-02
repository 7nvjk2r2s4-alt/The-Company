class_name WetSign
extends Node3D
## Bea cleans floor 2. Where she's told him not to go there's one of her yellow signs, and it goes wherever the trap goes.
## If he ends up in there all the same, he knocks it flat.

const SPOT := Vector3(-0.15, 0, -1.85)     # from the middle of the room: clear of the traps, the box and the name over the door
const YELLOW := Color("f3c64b")

var _up := 0.0                    # 0 = flat on the floor, 1 = standing
var _rock := 0.0

func _init() -> void:
	rotation.y = OverheadView.FACE_CAM + 0.22
	for s: float in [-1.0, 1.0]:
		var leaf := Node3D.new()
		leaf.position.y = 1.16
		leaf.rotation.x = -0.26 * s
		add_child(leaf)
		Kit.box(leaf, Vector3(0.74, 1.18, 0.05), Vector3(0, -0.59, 0), Kit.paint(YELLOW if s > 0.0 else YELLOW.darkened(0.3)))
		if s < 0.0: continue
		Kit.box(leaf, Vector3(0.26, 0.07, 0.03), Vector3(0, -0.11, 0.025), Kit.paint(Look.INK))
		Kit.box(leaf, Vector3(0.13, 0.46, 0.03), Vector3(0, -0.50, 0.025), Kit.paint(Look.INK))
		Kit.box(leaf, Vector3(0.14, 0.14, 0.03), Vector3(0, -0.90, 0.025), Kit.paint(Look.INK))
	Kit.join(self, 1.8)

func advance(dt: float, wanted: bool) -> void:
	_up = move_toward(_up, float(wanted), dt * 4.0)
	_rock = maxf(0.0, _rock - dt)
	visible = _up > 0.0
	rotation.x = -PI * 0.5 * (1.0 - _up) + 0.16 * sin(_up * PI) * _up
	rotation.z = 0.22 * sin(_rock * 17.0) * _rock

## He's read it and gone the other way.
func rock() -> void: _rock = 1.1
