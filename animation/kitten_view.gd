class_name KittenView
extends CatView
## Yavru kedi: aynı kedinin küçüğü, kocaman başlı. Durumunu gövdesinin `state` alanından okur.

const SIZE := 0.42
const BIG_HEAD := 1.35
const STATES: Dictionary[KittenLitter.State, EventBus.CatState] = {
	KittenLitter.State.SLEEPING: EventBus.CatState.SLEEPING,
	KittenLitter.State.DRINKING: EventBus.CatState.DRINKING,
}

func _ready() -> void:
	cat_id = -1   # annesinin haberleri onu ilgilendirmez
	size = SIZE
	super()
	state = _wanted()
	_choose_clip(true)
	_clock = randf() * 5.0
	var skeleton := find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	skeleton.set_bone_pose_scale(skeleton.find_bone("Head"), Vector3.ONE * BIG_HEAD)

func animate(delta: float) -> void:
	set_state(_wanted())
	super(delta)

## Peşine takılırken kovalayan kedinin sıradan duruşu yeter.
func _wanted() -> EventBus.CatState:
	var now: Variant = _body.get(&"state")
	return STATES.get(now, EventBus.CatState.CHASING) if now is int else EventBus.CatState.SLEEPING
