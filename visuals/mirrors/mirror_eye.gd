class_name MirrorEye
extends SubViewport
## Aynanın gördüğü. Kamerası, bakanın gözünün camın arkasındaki eşidir ve odaya camın çerçevesinden bakar. Şatoda bir
## tanedir: oyuncunun ekranında en büyük duran camı çizer, yakınında görünen ayna yoksa hiçbir şey çizmez.

const LATE := 900           # kamera, gövdeler ve eldeki eşya yerini aldıktan sonra
const REACH := 9.0          # m, bundan uzaktaki ayna eski görüntüsünü gösterir
const NEAR := 7.0           # m, bundan yakındaki tümüyle canlıdır
const LEAST := 0.03         # m, camın dibindeki göz
const RIM := 0.06           # m, camın önündeki bu kadar yer görünmez: duvarın süpürgeliği
const FADE := 0.25          # sn
const STICKY := 1.3         # çizilen ayna yerini ötekine kolay bırakmaz
const WARM_UP := 12         # şato kurulduktan sonra eski görüntülerin çekilmesine kadar geçen kare
const MEMORY := 0.05e6      # nokta, eski görüntünün büyüklüğü
const CRISP := 1.6          # yansıma, camın ekranda tuttuğu yerin bu katı kadar noktayla çizilir; fazlası seçilmez
const COARSEST := 3         # en az, `PIXELS`in bu kadar kez yarısı
const SLACK := 1.4          # yürürken boyu gidip gelmesin diye geç küçülür
const ONLOOKER := 2.6       # m, eski görüntü camın bu kadar önündeki gözden çekilir
const OLD_CARD_SHADOWS := 1024
## Yansımanın en çok nokta sayısı.
const PIXELS: Dictionary[CastleAtmosphere.Quality, float] = {
	CastleAtmosphere.Quality.LOW: 0.2e6, CastleAtmosphere.Quality.MEDIUM: 0.6e6, CastleAtmosphere.Quality.HIGH: 1.1e6,
}
## Şatonun havasından her karede alınanlar: ağaran gün, telaş, elektrik kesintisi, suyun altı.
const SHARED: Array[StringName] = [&"ambient_light_color", &"ambient_light_energy", &"fog_light_color", &"fog_density"]

var glasses: Array[MirrorGlass] = []
## Şimdi çizilen; yoksa null.
var glass: MirrorGlass
var camera := Camera3D.new()

var _air: CastleAir
var _wait := WARM_UP
var _unseen: Array[MirrorGlass] = []  # eski görüntüsü daha çekilmemiş
var _halved := -1                     # nokta sayısı kaç kez yarıya indi; eksi: daha belli değil
var _viewer: ThiefView                # kendi gözünden bakan oyuncunun görüntüsü

func _init(air: CastleAir) -> void:
	_air = air
	process_priority = LATE
	use_hdr_2d = true
	use_occlusion_culling = true
	gui_disable_input = true
	# Yakındaki alevlerin gölgesi yansıma için bir daha çizilmez; ayın ne ışığı ne gölgesi. Eski kart, gölgeli ışığa yer
	# bulamayınca odayı hiç çizmiyor; orada gölgeler küçük çizilir.
	positional_shadow_atlas_size = OLD_CARD_SHADOWS if CastleAir.is_old_card() else 0
	CastleLights.share_shadow_room(self)
	camera.cull_mask = (camera.cull_mask | ThiefView.REFLECTED) & ~(ThiefView.OWN_EYES | MirrorGlass.LAYER | CastleAir.MOON_LAYER)
	render_target_update_mode = UPDATE_DISABLED
	var look := air.environment.duplicate() as Environment
	# Renk ve parlama oyuncunun kendi kamerasında bir kez işlenir.
	look.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	look.tonemap_exposure = 1.0
	look.adjustment_enabled = false
	look.glow_enabled = false
	look.ssao_enabled = false
	look.volumetric_fog_enabled = false
	camera.environment = look
	add_child(camera)

## Yansımanın bittiği yerde gök değil bu renk görünür: açık kapının ardındaki uzun koridor karanlıkta kalsın.
func darken(color: Color) -> void:
	camera.environment.background_mode = Environment.BG_COLOR
	camera.environment.background_color = color

func add(part: MeshInstance3D, depth: float, bend := Vector4(1.0, 1.0, 0.0, 0.0)) -> void:
	var one := MirrorGlass.fit(part, get_texture(), bend)
	one.depth = depth
	glasses.append(one)
	_unseen.append(one)

## Şato sahneden kalkıyor.
func close() -> void:
	glasses.clear()
	_unseen.clear()
	glass = null
	render_target_update_mode = UPDATE_DISABLED
	_tell(null)
	set_process(false)

func _process(delta: float) -> void:
	if _wait > 0:
		_wait -= 1
		return
	if not _unseen.is_empty():
		_take_memory()
		return
	var main := get_parent().get_viewport()
	var viewer := null if main.disable_3d else main.get_camera_3d()
	var eye := viewer.get_camera_transform().origin if viewer else Vector3.INF
	var best := best_of(glasses.filter(func(one: MirrorGlass) -> bool: return one.is_on_screen()), eye, glass) if viewer else null
	if glass and best != glass and viewer and glass.is_on_screen() and glass.ahead(eye) > LEAST:
		glass.clear = move_toward(glass.clear, 0.0, delta / FADE)
		if glass.clear > 0.0:
			best = glass
	elif best and best == glass:
		glass.clear = move_toward(glass.clear, smoothstep(REACH, NEAR, glass.distance_to(eye)), delta / FADE)
	if best != glass:
		_turn_to(best, main)
	_tell(viewer)
	for one in glasses:
		one.lit = _air.power
	if glass:
		for what in SHARED:
			var now: Variant = _air.environment.get(what)
			if camera.environment.get(what) != now:
				camera.environment.set(what, now)
		aim(glass, eye)
		_fit(viewer, main)

## Ekranda en büyük duran ayna; hepsi uzaksa null. `held`: o anda çizilen.
static func best_of(among: Array[MirrorGlass], eye: Vector3, held: MirrorGlass) -> MirrorGlass:
	var best: MirrorGlass = null
	var most := 0.0
	for one in among:
		var share := one.share(eye) * (STICKY if one == held else 1.0)
		if share > most and one.ahead(eye) > LEAST and one.distance_to(eye) < REACH:
			most = share
			best = one
	return best

func _turn_to(one: MirrorGlass, main: Viewport) -> void:
	if glass:
		glass.clear = 0.0
	glass = one
	render_target_update_mode = UPDATE_ALWAYS if glass else UPDATE_DISABLED
	if glass:
		msaa_3d = main.msaa_3d
		mesh_lod_threshold = main.mesh_lod_threshold
		_halved = -1

## Ekranda az yer tutan cam az noktayla çizilir.
func _fit(viewer: Camera3D, main: Viewport) -> void:
	var atmosphere: CastleAtmosphere = get_tree().get_first_node_in_group(CastleAtmosphere.GROUP)
	var most := PIXELS[atmosphere.quality if atmosphere else CastleAtmosphere.Quality.MEDIUM]
	var tall := main.get_texture().get_height() * main.scaling_3d_scale
	var dense := tall / (2.0 * tan(deg_to_rad(viewer.fov) / 2.0)) / maxf(glass.distance_to(viewer.get_camera_transform().origin), LEAST)
	var spare := log(most / (glass.span.x * glass.span.y * dense * dense * CRISP)) / log(2.0)
	if _halved >= 0 and spare >= _halved and spare < _halved + SLACK:
		return
	var halved := clampi(floori(spare), 0, COARSEST)
	if halved != _halved:
		_halved = halved
		size = _pixels(most / (1 << halved), glass)

static func _pixels(count: float, one: MirrorGlass) -> Vector2i:
	var wide := one.span.x / one.span.y
	return Vector2i(roundi(sqrt(count * wide)), roundi(sqrt(count / wide)))

## Göz dünyada `eye` noktasındayken yansımanın kamerası camın arkasındaki eş noktadadır. Yakın düzlemi camın hemen
## önündedir: duvar ve arkasındakiler görünmez.
func aim(one: MirrorGlass, eye: Vector3) -> void:
	var place := one.plane()
	var away := maxf(one.ahead(eye), LEAST)
	var back := eye - place.basis.z * (one.ahead(eye) + away)
	camera.global_transform = Transform3D(Basis(-place.basis.x, place.basis.y, -place.basis.z), back)
	var middle := place * Vector3(0.0, one.rise, 0.0) - back
	var near := (away + RIM) / away
	camera.set_frustum(one.span.y * near, Vector2(-middle.dot(place.basis.x), middle.dot(place.basis.y)) * near, away + RIM, away + one.depth)

## Aynasına bakan oyuncunun görüntüsü bunu bilmek ister: el hareketini aynada göreceği gibi yapar.
func _tell(from: Camera3D) -> void:
	var view: ThiefView = null
	var body: Node = from
	while body and body is not PlayerBody:
		body = body.get_parent()
	if body:
		for part in body.get_children():
			if part is ThiefView:
				view = part
	if is_instance_valid(_viewer) and _viewer != view:
		_viewer.before_mirror = false
	_viewer = view
	if _viewer:
		_viewer.before_mirror = glass != null and glass.clear > 0.5 and glass.shows_face(from.get_camera_transform())

## Her karede bir aynanın eski görüntüsünü çeker.
func _take_memory() -> void:
	if DisplayServer.get_name() == "headless":
		_unseen.clear()
	elif render_target_update_mode == UPDATE_DISABLED:
		size = _pixels(MEMORY, _unseen[0])
		aim(_unseen[0], _unseen[0].plane() * Vector3(0.0, 0.0, ONLOOKER))
		render_target_update_mode = UPDATE_ONCE
		RenderingServer.frame_post_draw.connect(_keep, CONNECT_ONE_SHOT)

func _keep() -> void:
	render_target_update_mode = UPDATE_DISABLED
	if not _unseen.is_empty():
		(_unseen.pop_front() as MirrorGlass).remember(get_texture().get_image())
