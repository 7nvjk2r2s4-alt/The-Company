class_name Vignettes
extends RefCounted
## The picture on every card. Yours are engraved. His are painted.

static func small(ci: CanvasItem, id: String, c: Vector2, s: float, ink := Look.INK) -> void:
	Look.power_icon(ci, PowerUps.info(id).icon, c, s, ink)

static func big(ci: CanvasItem, id: String, c: Vector2, s: float, ink := Look.INK) -> void:
	Look.power_icon(ci, PowerUps.info(id).icon, c, s, ink)

static func his(ci: CanvasItem, id: String, c: Vector2, s: float) -> void:
	var icon: String = PowerUps.THEIRS[id].icon if PowerUps.THEIRS.has(id) else id
	Look.power_icon(ci, icon, c, s, Look.PAPER_LIGHT)
