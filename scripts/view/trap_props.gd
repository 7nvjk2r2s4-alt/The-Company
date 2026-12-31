class_name TrapProps
extends RefCounted
## The five traps. All intaglio: near-black, heavy, outlined, so you can count them from across the room.

## Builds one trap under `root` and returns the parts that move, plus the inks that light up when it bites.
static func build(root: Node3D, kind: String) -> Dictionary:
	var paper := Kit.print_heavy(Look.PAPER_LIGHT, Look.INK, Color("7a5cff"))
	var dark := Kit.print_heavy(Look.PAPER_DARK.darkened(0.35), Look.INK, Color("3a2a9a"))
	var p := {"inks": [paper, dark]}
	match kind:
		"subscription":      # a parking meter that charges you for standing in the room
			root.rotation.y = OverheadView.FACE_CAM
			Kit.cyl(root, 0.44, 0.14, Vector3(0, 0.07, 0), dark, 0.36)
			Kit.cyl(root, 0.09, 1.2, Vector3(0, 0.7, 0), dark)
			Kit.box(root, Vector3(0.62, 0.5, 0.36), Vector3(0, 1.45, 0), paper)
			var cap := Kit.cyl(root, 0.31, 0.36, Vector3(0, 1.7, 0), paper)
			cap.rotation.x = PI / 2
			Kit.cyl(root, 0.24, 0.05, Vector3(0, 1.7, 0.18), Kit.paint(Look.PAPER_LIGHT)).rotation.x = PI / 2
			p.needle = Kit.box(root, Vector3(0.04, 0.2, 0.03), Vector3(0, 1.78, 0.22), dark)
			Kit.box(root, Vector3(0.2, 0.05, 0.06), Vector3(0, 1.36, 0.19), dark)
			Kit.words(root, "MONTHLY", 0.13, Vector3(0, 1.46, 0.19), Look.INK)
		"loan":              # an easel with an offer on it
			root.rotation.y = OverheadView.FACE_CAM
			for s in [-1.0, 1.0]: Kit.cyl(root, 0.05, 1.1, Vector3(0.5 * s, 0.5, -0.05), dark).rotation.z = 0.1 * s
			Kit.box(root, Vector3(1.55, 1.05, 0.14), Vector3(0, 1.35, 0), dark)
			Kit.box(root, Vector3(1.38, 0.88, 0.16), Vector3(0, 1.35, 0.01), Kit.paint(Look.PAPER_LIGHT))
			Kit.words(root, "0%", 0.62, Vector3(0, 1.45, 0.1), Look.INK, Look.number)
			Kit.words(root, "for now", 0.2, Vector3(0, 1.05, 0.1), Look.INK, Look.hand)
		"paperwork":         # filing cabinets that no longer close
			root.rotation.y = OverheadView.FACE_CAM
			for i in 3:
				var h := 1.35 - i * 0.3
				var x := -0.52 + i * 0.52
				Kit.box(root, Vector3(0.5, h, 0.55), Vector3(x, h * 0.5, 0), paper)
				for d in int(h / 0.33):
					Kit.box(root, Vector3(0.42, 0.26, 0.06 + (0.3 if d == 2 - i else 0.0)), Vector3(x, 0.2 + d * 0.33, 0.29 + (0.14 if d == 2 - i else 0.0)), paper)
					Kit.box(root, Vector3(0.16, 0.05, 0.05), Vector3(x, 0.22 + d * 0.33, 0.34 + (0.28 if d == 2 - i else 0.0)), dark)
				for q in 4: Kit.box(root, Vector3(0.36, 0.035, 0.3), Vector3(x + q * 0.015, h + 0.02 + q * 0.04, 0), paper).rotation.y = q * 0.45
		"bill":              # the stamp
			p.head = Node3D.new()
			root.add_child(p.head)
			p.head.position.y = 2.1
			p.head.rotation.y = OverheadView.FACE_CAM
			Kit.box(p.head, Vector3(1.3, 0.36, 1.3), Vector3(0, 0.18, 0), paper)
			Kit.box(p.head, Vector3(1.2, 0.12, 1.2), Vector3(0, -0.05, 0), dark)
			Kit.cyl(p.head, 0.26, 0.14, Vector3(0, 0.43, 0), dark, 0.16)
			Kit.cyl(p.head, 0.13, 0.5, Vector3(0, 0.7, 0), dark, 0.17)
			Kit.ball(p.head, 0.27, Vector3(0, 1.1, 0), dark)
			Kit.words(p.head, "PAST DUE", 0.21, Vector3(0, 0.18, 0.68), Look.INK, Look.number)
		"collector":         # an eye in a bowler hat
			p.head = Node3D.new()
			root.add_child(p.head)
			p.head.position.y = 1.3
			Kit.cyl(root, 0.42, 0.1, Vector3(0, 0.05, 0), dark, 0.36)
			Kit.ball(p.head, 0.36, Vector3.ZERO, paper)
			Kit.cyl(p.head, 0.18, 0.06, Vector3(0, 0, 0.33), Kit.paint(Look.INK), 0.13).rotation.x = PI / 2
			Kit.ball(p.head, 0.05, Vector3(0.05, 0.06, 0.36), Kit.paint(Look.PAPER_LIGHT))
			Kit.cyl(p.head, 0.52, 0.05, Vector3(0, 0.24, 0), dark)
			var crown := Kit.ball(p.head, 0.34, Vector3(0, 0.3, 0), dark)
			crown.scale = Vector3(1, 0.95, 1)
			p.rotor = Kit.box(p.head, Vector3(1.1, 0.02, 0.1), Vector3(0, 0.76, 0), dark)
			Kit.cyl(p.head, 0.025, 0.2, Vector3(0, 0.68, 0), dark)
			Kit.box(p.head, Vector3(0.36, 0.26, 0.12), Vector3(0, -0.56, 0.05), dark)      # his briefcase
			Kit.cyl(p.head, 0.02, 0.18, Vector3(0, -0.38, 0.05), dark)
	return p
