class_name Goose
extends ObstacleCreature
## Sürüdeki bir kaz. Kararı GooseFlock verir; ilk kaz miğferli elebaşıdır.

const VIEW := "res://animation/goose_view.tscn"
const MODEL := "res://assets/characters/goose.glb"
const CAPTAIN_MODEL := "res://assets/characters/goose_captain.glb"

var index := 0
## Sürgü kapanınca kümeste kaldı.
var locked := false
var honk_left := 0.0
## Kaçarken seçtiği yer; arada bir yeniden seçilir.
var refuge := Vector3.INF
var refuge_left := 0.0

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	small = true
	name = "Goose%d_%d" % [marker.id, index]
	_add_view(VIEW, CAPTAIN_MODEL if index == 0 else MODEL)
	view.set(&"captain", index == 0)
	view.set(&"obstacle_id", obstacle_id)
	add_child(view)
