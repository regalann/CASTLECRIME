class_name VanRider
extends ThiefView
## Son sahnenin hırsızı. `mount` verilirse onun üstünde bacaklarını sallandırarak oturur veya kollarını açıp ayakta
## durur: yerindeymiş gibi canlanır, taşındığı gövdeyle birlikte gösterilir. Verilmezse altındaki gövdeyi izleyip koşar.

const SEAT := 0.12         # m, oturanın kalçasının tepeden yüksekliği
const LOOSE := 0.10        # sallanan ayağın gidip gelmesi, bacak boyu cinsinden

var mount: Node3D
var standing := false
## "Şşş": sağ eli ağzında, 0-1.
var hush := 0.0
## Baktığı yer (dünya); INF ise önüne bakar.
var target := Vector3.INF
var tall := Tuning.HEIGHT_BASE

## Sahneye konmadan önce çağrılır.
func act_as(actor: FinaleStage.Actor) -> void:
	dress(actor.slot)
	hat = HATS[actor.hat % HATS.size()]
	tall = actor.tall

func _ready() -> void:
	super()
	_shown_height = tall
	_stretch.reset(Vector3.UP * tall)
	_apply_height(tall)

## Boy alıp verirken; gövde yaylanarak yetişir.
func resize(to: float) -> void:
	tall = to
	_shown_height = to

func _is_seated() -> bool:
	return mount != null and not standing

## Oturanın kökü, bacakları sallanabilsin diye oturduğu yerin bu kadar altındadır.
func _drop() -> float:
	return rig.leg_length + rig.ankle_height if _is_seated() else 0.0

func _place_root(root: Transform3D) -> Transform3D:
	return mount.global_transform * root.translated(Vector3.DOWN * _drop()) if mount else root

func _update_look(_delta: float) -> void:
	if target == Vector3.INF:
		look_ahead()
	else:
		look_at_point(target)

func _update_fidget(_delta: float) -> void:
	pass

func _shape_pose(delta: float) -> void:
	super(delta)
	if standing:
		# Sörf yapar gibi: dizler kırık, kollar dengede.
		var tip := sin(_clock * 2.3 + _seed)
		pose[HumanPose.HIPS] += Vector3(tip * 0.05, -0.10, 0.0)
		pose[HumanPose.SPINE].z -= tip * 9.0
		pose[HumanPose.CHEST].z -= tip * 6.0
		for side in 2:
			pose[HumanPose.L_HAND + side] = Vector3(0.85, 0.12 + tip * (0.30 - 0.60 * side), 0.10)
			pose[HumanPose.L_ELBOW + side] = Vector3(0.2, -1.0, -0.4)
	if not _is_seated():
		return
	# İki eliyle oturduğu yere tutunur.
	var down := (rig.shoulders().y - _drop() - 0.05 * girth) / rig.arm_length
	for side in 2:
		pose[HumanPose.L_HAND + side] = Vector3(0.30, -minf(down, 0.96), -0.05)
		pose[HumanPose.L_ELBOW + side] = Vector3(0.7, 0.0, -1.0)
		pose[HumanPose.L_WRIST + side] = Vector3(0.0, 0.0, -30.0)
	pose[HumanPose.SPINE].x = -4.0
	pose[HumanPose.CHEST].x = 6.0
	if hush > 0.0:
		HumanPose.blend(pose, HumanPose.R_HAND, Vector3(-0.16, 0.31, 0.46), hush)
		HumanPose.blend(pose, HumanPose.R_ELBOW, Vector3(0.8, -0.8, 0.0), hush)
		HumanPose.blend(pose, HumanPose.R_WRIST, Vector3(0.0, 0.0, -45.0), hush)
		HumanPose.blend(pose, HumanPose.CHEST, Vector3(16.0, 0.0, 0.0), hush)

func _after_clips() -> void:
	super()
	if not _is_seated():
		return
	pose[HumanPose.GROUND] = Vector3(1.0, _drop() / girth + SEAT, 0.0)
	pose[HumanPose.HIPS] = Vector3.ZERO
	pose[HumanPose.FREE].x = 1.0
	for side in 2:
		var kick := sin(_clock * 6.0 + side * 2.2 + _seed)
		pose[HumanPose.L_FOOT + side] = Vector3(0.10, -0.55, 0.42 + LOOSE * kick)
		pose[HumanPose.L_ANKLE + side] = Vector3(14.0 - 16.0 * kick, 0.0, 0.0)
