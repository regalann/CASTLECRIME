class_name InteractOffer
extends RefCounted
## Bir oyuncunun bir şeyle o an ne yapabileceği. İpucu ve host kararı aynı hesaptan çıkar.

const TAKE := &"ACTION_TAKE"
const HIDE := &"ACTION_HIDE"
const LEAVE_HIDE := &"ACTION_LEAVE_HIDE"
const OPEN := &"ACTION_OPEN"
const CLOSE := &"ACTION_CLOSE"
const FREE := &"ACTION_FREE"
const LOAD := &"ACTION_LOAD"

const TOO_HIGH := &"BLOCK_TOO_HIGH"        ## needed_height: gereken en az boy
const TOO_TALL := &"BLOCK_TOO_TALL"        ## needed_height: sığan en uzun boy
const JUMPING := &"BLOCK_JUMPING"
const POCKETS_FULL := &"BLOCK_POCKETS_FULL"
const HANDS_FULL := &"BLOCK_HANDS_FULL"
const OCCUPIED := &"BLOCK_OCCUPIED"
const DOORWAY := &"BLOCK_DOORWAY"          ## kapının ağzında biri veya bir şey var
const LOCKED_IN := &"BLOCK_LOCKED_IN"

var action: StringName
var subject: StringName
var value := 0
var blocker := &""
var needed_height := 0.0
## Basılı tutulması gereken süre (sn); 0 ise tek basış yeter.
var hold_time := 0.0
var aim_at := Vector3.ZERO
var aim_radius := 0.0
## Nişan gerekmez: başka bir şeye bakılmıyorsa önerilir (saklanma yerinden çıkmak, arabaya yüklemek).
var anywhere := false

func _init(p_action: StringName, p_subject: StringName) -> void:
	action = p_action
	subject = p_subject

func aimed(at: Vector3, radius: float) -> InteractOffer:
	aim_at = at
	aim_radius = radius
	return self

func block(reason: StringName, height := 0.0) -> InteractOffer:
	blocker = reason
	needed_height = height
	return self

func same_as(other: InteractOffer) -> bool:
	return other != null and action == other.action and subject == other.subject and value == other.value \
			and blocker == other.blocker and absf(needed_height - other.needed_height) < 0.005
