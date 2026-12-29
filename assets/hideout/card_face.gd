class_name CardFace
extends RefCounted
## card modelinin yüzünü seçer; HUD da aynı dokudan çizer. Doku 13 sütun (As, 2..10, Vale, Kız, Papaz),
## 4 satır (maça, kupa, karo, sinek) ve ilk gözü arka yüz olan 5. satırdır.

const SHEET: Texture2D = preload("res://assets/textures/cards.png")
const RANKS := 13
const SUITS := 4

## Aynı yüzü gösteren bütün kâğıtlar aynı malzemeyi kullanır.
static var _materials: Dictionary[int, StandardMaterial3D] = {}

## card: card.glb'nin kökü. rank: 2..10, 11 Vale, 12 Kız, 13 Papaz, As 1 ya da 14. suit: 0 maça, 1 kupa, 2 karo, 3 sinek.
static func apply(card: Node3D, rank: int, suit: int) -> void:
	var column := (rank - 1) % RANKS
	var key := suit * RANKS + column
	var paper: MeshInstance3D = card if card is MeshInstance3D else card.find_children("*", "MeshInstance3D", true, false)[0]
	for surface in paper.mesh.get_surface_count():
		if paper.mesh.surface_get_material(surface).resource_name != "card_face":
			continue
		if not _materials.has(key):
			# Modelin yüzü maça asının gözündedir; öteki gözlere kaydırılır.
			var face: StandardMaterial3D = paper.mesh.surface_get_material(surface).duplicate()
			face.uv1_offset = Vector3(column / float(RANKS), suit / (SUITS + 1.0), 0.0)
			_materials[key] = face
		paper.set_surface_override_material(surface, _materials[key])

## Kâğıdın dokudaki yeri (piksel): AtlasTexture.region ya da draw_texture_rect_region için.
static func region(rank: int, suit: int) -> Rect2:
	return _cell((rank - 1) % RANKS, suit)

static func back_region() -> Rect2:
	return _cell(0, SUITS)

static func _cell(column: int, row: int) -> Rect2:
	var size := SHEET.get_size() / Vector2(RANKS, SUITS + 1)
	return Rect2(Vector2(column, row) * size, size)
