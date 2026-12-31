class_name CenterpieceMesh
extends RefCounted
## Tavana asılı büyük parçaların modelleri (assets/_build/museum.py): kirişin altı y = 0'dır, boyları X boyuncadır. En çok
## 1,05 m aşağı inerler.

const MODELS: Dictionary[RoomSets.Big, StringName] = {
	RoomSets.Big.WHALE: &"decor/big_whale", RoomSets.Big.AIRSHIP: &"decor/big_airship",
	RoomSets.Big.PLANETS: &"decor/big_planets", RoomSets.Big.DRAGON: &"decor/big_dragon",
}

static func build(kind: RoomSets.Big) -> Mesh:
	return LowPoly.model(MODELS[kind])

## Parçanın tuttuğu yer; gezegenler dönerken her yöne uzanır.
static func reach(kind: RoomSets.Big, mesh: Mesh) -> AABB:
	var box := mesh.get_aabb()
	if kind != RoomSets.Big.PLANETS:
		return box
	var far := maxf(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z))
	return AABB(Vector3(-far, box.position.y, -far), Vector3(far * 2.0, box.size.y, far * 2.0))
