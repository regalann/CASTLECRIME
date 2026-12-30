class_name ItemCatalog
extends RefCounted
## Seviye planındaki etiketten eşyanın modeli ve ağırlığı.
## Modelin adı etiketle aynıysa (assets/loot/crown.glb) satır gerekmez; kendiliğinden bulunur.

const FOLDERS: Array[String] = ["res://assets/loot/", "res://assets/props/", "res://assets/hideout/"]
## Kendi adıyla modeli olmayan etiketler için en yakın model.
const STAND_INS: Dictionary[StringName, String] = {
	&"candlestick": "candelabra_silver",
	&"coin_pouch": "coin_stack_small",
	&"copper_pot": "cooking_pot",
	&"dagger": "sword_jeweled",
	&"figurine": "jewel_egg",
	&"first_edition": "book_set",
	&"gold_bar": "coin_stack_medium",
	&"golden_clock": "mantel_clock",
	&"golden_goblet": "goblet_gold",
	&"golden_ladle": "scepter",
	&"golden_mask": "statue_golden_cat",
	&"gramophone": "chest_gold",
	&"jewelry_box": "ring_box",
	&"landscape": "painting_landscape",
	&"large_vase": "vase_tall",
	&"marble_bust": "bust_marble",
	&"milk": "milk_bottle",
	&"cloth": "cloth_folded",
	&"wet_rag": "cloth_wet",
	&"old_book": "book_single",
	&"ornate_sword": "sword_jeweled",
	&"porcelain": "vase_porcelain",
	&"portrait": "painting_portrait",
	&"silver_cutlery": "tray_silver",
	&"silver_jug": "teapot_silver",
	&"silver_shield": "sword_shield_gold",
	&"small_vase": "vase_porcelain",
	&"spice_box": "ring_box",
	&"suit_of_armor": "helmet_knight",
	&"wine": "bottle_a_labeled_green",
}
## kg. Ağır eşya elde taşınırken yavaşlatır ve düşünce daha çok ses çıkarır.
const MASS: Dictionary[StringName, float] = {
	&"suit_of_armor": 22.0, &"gramophone": 14.0, &"gold_bar": 5.0, &"marble_bust": 6.0,
	&"gold_stack": 18.0, &"golden_clock": 5.0, &"globe": 2.5, &"portrait": 3.0, &"landscape": 4.0, &"silver_shield": 5.0,
}
const MASS_SMALL := 1.0
const MASS_LARGE := 15.0
## Yere konunca yerine geçen model: [dolu, boş]. Boş ad: bitince geriye bir şey kalmaz.
const BAIT_BOWLS: Dictionary[StringName, Array] = {
	&"milk": ["cat_bowl_milk", "cat_bowl_empty"],
	&"corn": ["corn_scattered", ""],
	&"biscuit": ["biscuit", ""],
	&"fish": ["fish", ""],
}

static func subject(tag: StringName) -> StringName:
	return StringName("ITEM_" + String(tag).to_upper())

static func is_bait(tag: StringName) -> bool:
	return BAIT_BOWLS.has(tag)

static func mass(tag: StringName, large: bool) -> float:
	return MASS.get(tag, MASS_LARGE if large else MASS_SMALL)

## Modeli taban ortası sıfırda duracak biçimde kurar. Modeli olmayan etiket sarı bir kutudur.
static func make_model(tag: StringName, large: bool) -> Node3D:
	return _load_model(String(tag), STAND_INS.get(tag, ""), 0.6 if large else 0.22)

static func make_bowl(tag: StringName, full: bool) -> Node3D:
	var model: String = BAIT_BOWLS[tag][0 if full else 1]
	return _load_model(model, "", 0.2) if model else Node3D.new()

static func _load_model(model: String, stand_in: String, box_size: float) -> Node3D:
	var holder := Node3D.new()
	for wanted: String in [model, stand_in]:
		for folder in FOLDERS:
			var path := folder + wanted + ".glb"
			if wanted and ResourceLoader.exists(path):
				var scene: Node3D = (load(path) as PackedScene).instantiate()
				holder.add_child(scene)
				var box := bounds(scene)
				scene.position -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
				return holder
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = Vector3.ONE * box_size
	mesh.position.y = box_size * 0.5
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.75, 0.2)
	mesh.material_override = gold
	holder.add_child(mesh)
	return holder

## Bütün ağların, `root`un ebeveynine göre kapladığı kutu.
static func bounds(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for node: Node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		if mesh == null:
			continue
		var to_root := Transform3D.IDENTITY
		var at: Node = mesh
		while at != root.get_parent() and at is Node3D:
			to_root = (at as Node3D).transform * to_root
			at = at.get_parent()
		var box := to_root * mesh.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return out
