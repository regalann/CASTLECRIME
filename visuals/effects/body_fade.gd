class_name BodyFade
extends Node
## Oyuncular üst üste gelince kamera arkadaşının gövdesine girer ve kafasının içini görür: kaşların, ağzın ve şapkanın
## arkası ekranı kaplar. O gövde bu ekranda kısa sürede saydamlaşır, ayrılınca geri gelir. Gölgesi hep yerdedir.

## Kalçadan şapkanın içine giden çizgiye uzaklık, normal enli gövdede (m): saydamlaşmaya başladığı ve bittiği yer.
## Kafanın yarıçapı 0,2 m'dir, kamera önündeki 9 cm'yi keser; burun buruna duran, sarılan ya da itişen arkadaş
## saydamlaşmaz.
const EDGE := 0.31
const INSIDE := 0.23
const HEAD := 0.24       # m, şapkasız başta çizginin boyunun üstünde bittiği yer
const HAT := 0.37        # şapkalıda
const TALL_HAT := 0.53   # silindir şapkalıda
const TIME := 0.12   # sn

var _clear: Dictionary[HumanView, float] = {}

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for group: StringName in [&"players", &"castle_owner"]:
		for who: Node3D in get_tree().get_nodes_in_group(group):
			var view := WorldEffects.view_of(who)
			if view == null or view.rig == null:
				continue
			var goal := 0.0
			if not who.is_ancestor_of(camera):
				goal = smoothstep(EDGE, INSIDE, _gap(view, camera.global_position) / view.girth)
			var now: float = _clear.get(view, 0.0)
			if now != goal:
				_clear[view] = move_toward(now, goal, delta / TIME)
				paint(view, _clear[view])
				if _clear[view] == 0.0:
					_clear.erase(view)

func _gap(view: HumanView, eye: Vector3) -> float:
	var hips := view.global_transform * view.rig.at[HumanRig.HIPS]
	var up := HEAD
	if view is ThiefView:
		up = TALL_HAT if (view as ThiefView).hat == "hat_top" else HAT
	var head := view.global_transform * view.rig.head_top(up * view.girth)
	return Geometry3D.get_closest_point_to_segment(eye, hips, head).distance_to(eye)

static func paint(view: HumanView, clear: float) -> void:
	for part: GeometryInstance3D in view.find_children("*", "GeometryInstance3D", true, false):
		part.transparency = clear
