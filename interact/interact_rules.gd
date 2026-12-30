class_name InteractRules
extends RefCounted
## Uzanma, nişan ve yere bırakma hesapları. Durum tutmaz; istemcinin ipucu ile host'un kararı aynıdır.

## Oyuncunun bastığı zeminin yüksekliği; havadaysa NAN. Yalnızca şatonun kendisi zemindir:
## zıplayan, arkadaşının ya da bir eşyanın üstüne çıkan daha yükseğe uzanamaz, boy istemek zorundadır.
static func floor_under(body: PlayerBody) -> float:
	const LIFT := 0.1
	const THICK := 0.04
	var shape := CylinderShape3D.new()
	shape.radius = maxf(MovementRules.by_height(body.height, BodyTuning.RADIUS) - 0.03, 0.05)
	shape.height = THICK
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = BodyTuning.LAYER_WORLD
	query.transform.origin = body.global_position + Vector3.UP * (LIFT + THICK * 0.5)
	var drop := LIFT + InteractTuning.FLOOR_GAP
	query.motion = Vector3.DOWN * drop
	var safe := body.get_world_3d().direct_space_state.cast_motion(query)[0]
	if safe >= 1.0:
		return NAN
	return minf(body.global_position.y + LIFT - safe * drop, body.global_position.y)

## Boyu yetmiyorsa veya havadaysa öneriyi kapatır.
static func check_reach(o: InteractOffer, body: PlayerBody, grab: Vector3, slack := InteractTuning.REACH_SLACK) -> void:
	var ground := floor_under(body)
	if is_nan(ground):
		o.block(InteractOffer.JUMPING)
	elif grab.y > ground + body.reach() + slack:
		o.block(InteractOffer.TOO_HIGH, grab.y - ground - Tuning.REACH_ABOVE_HEAD - slack + InteractTuning.REACH_SLACK)

static func flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

static func forward(body: PlayerBody) -> Vector3:
	return Basis(Vector3.UP, body.rotation.y) * Vector3.FORWARD

static func radius_of(body: PlayerBody) -> float:
	return MovementRules.by_height(body.height, BodyTuning.RADIUS)

## Araya duvar, kapı ya da mobilya giriyor mu? Rafın kenarı gözün önünü kesse de el üstünden uzanır,
## bu yüzden göz ve hedefin yüksekliğindeki el ayrı ayrı denenir.
static func out_of_sight(body: PlayerBody, point: Vector3) -> bool:
	var space := body.get_world_3d().direct_space_state
	var at := body.global_position
	return TransferRules.wall_between(space, at + Vector3.UP * body.eye_height(), point) \
			and TransferRules.wall_between(space, Vector3(at.x, point.y, at.z), point)

## Bakış çizgisinin noktaya en yakın geçtiği mesafe. Arkadaki nokta için INF.
static func aim_miss(eye: Vector3, look: Vector3, point: Vector3) -> float:
	var to := point - eye
	var along := to.dot(look.normalized())
	if along <= 0.0:
		return INF
	return (to - look.normalized() * along).length()

## Nişanın ıskalayabileceği uzaklık. Yerdeki eşyaya tepeden bakan dev, aynı açıyla daha çok ıskalar.
static func aim_allowance(eye: Vector3, o: InteractOffer) -> float:
	return o.aim_radius + maxf(eye.distance_to(o.aim_at) - InteractTuning.AIM_FAR, 0.0) * InteractTuning.AIM_FAR_GROWTH

## Eşyanın bırakılacağı yer: gövdenin önü, araya duvar girerse duvarın berisi. Yükseklik `from_y`.
static func in_front(body: PlayerBody, from_y: float, half_width: float) -> Vector3:
	var start := Vector3(body.global_position.x, from_y, body.global_position.z)
	var ahead := forward(body)
	var wanted := radius_of(body) + half_width + 0.1
	var query := PhysicsRayQueryParameters3D.create(start, start + ahead * (wanted + half_width),
			BodyTuning.LAYER_WORLD | BodyTuning.LAYER_DOOR)
	var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit:
		wanted = maxf(minf(wanted, start.distance_to(hit.position) - half_width - 0.02), 0.0)
	return start + ahead * wanted

## Taşıma kayışıyla büyük eşyanın yavaşlatırken sayılan ağırlığı. En ağır eşya hızı bir sınıra kadar keser;
## kayış o kesintinin payını azaltır, sınırın ardındaki kiloyu değil.
static func felt_mass(mass: float, strap: int) -> float:
	const HEAVIEST := (1.0 - BodyTuning.CARRY_MULT_MIN) / BodyTuning.CARRY_SLOW_PER_KG
	return minf(mass, HEAVIEST) * HideoutCatalog.STRAP_SLOWDOWN[strap]

## Noktanın altındaki ilk yüzey; yoksa INF döner.
static func surface_below(world: World3D, from: Vector3, depth: float, mask: int, skip: Array[RID] = []) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * depth, mask, skip)
	var hit := world.direct_space_state.intersect_ray(query)
	return hit.position if hit and hit.normal.y > 0.7 else Vector3.INF

static func throw_velocity(look: Vector3, mass: float) -> Vector3:
	var speed := clampf(InteractTuning.THROW_SPEED / sqrt(maxf(mass, 1.0)), InteractTuning.THROW_SPEED_MIN, InteractTuning.THROW_SPEED)
	return look.normalized() * speed + Vector3.UP * InteractTuning.THROW_LIFT

## Kafaya gelen eşya kaç saniye sersemletir: ağır olan daha uzun.
static func stun_time(mass: float) -> float:
	return clampf(remap(mass, 1.0, InteractTuning.STUN_HEAVY, InteractTuning.STUN_TIME, InteractTuning.STUN_TIME_HEAVY),
			InteractTuning.STUN_TIME, InteractTuning.STUN_TIME_HEAVY)

## Atılan eşyanın sersemletmesi için gereken en az çarpma hızı.
static func stun_speed(mass: float) -> float:
	return clampf(remap(mass, 1.0, InteractTuning.STUN_HEAVY, InteractTuning.STUN_SPEED, InteractTuning.STUN_SPEED_HEAVY),
			InteractTuning.STUN_SPEED_HEAVY, InteractTuning.STUN_SPEED)

## İtilenin savrulma hızı. ratio: itenin boyu / itilenin boyu.
static func shove_velocity(ahead: Vector3, ratio: float) -> Vector3:
	var speed := clampf(InteractTuning.SHOVE_SPEED * ratio, InteractTuning.SHOVE_SPEED_MIN, InteractTuning.SHOVE_SPEED_MAX)
	return ahead * speed + Vector3.UP * minf(InteractTuning.SHOVE_LIFT * ratio, InteractTuning.SHOVE_LIFT_MAX)

## Dışarıdan tutulan kapağı içeridekinin zorlayıp açması kaç saniye sürer. ratio: tutanın boyu / içeridekinin boyu.
static func lid_time(ratio: float) -> float:
	return clampf(InteractTuning.LID_TIME * ratio, InteractTuning.LID_TIME_MIN, InteractTuning.LID_TIME_MAX)

## Sert çarpan kırılgan eşyanın yeni değeri.
static func value_after_impact(value: int, first_value: int, speed: float) -> int:
	if speed < InteractTuning.BREAK_SPEED:
		return value
	var least := ceili(first_value * InteractTuning.BREAK_FLOOR)
	return mini(value, maxi(roundi(value * InteractTuning.BREAK_KEEP), least))
