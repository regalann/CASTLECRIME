class_name OwnerKey
extends ItemHandle
## Kasanın anahtarı. Çalınana kadar sahibin belindedir: uyurken yanında, gezerken sol arkasında. E basılı tutularak
## çalınır; yatağın yanında yüksek sesle, sahip ayaktayken hafifçe şıngırdar. Hırsızın peşindeyken alınamaz. Bir kez alındıktan sonra öteki eşyalar gibidir.

const TAG := &"safe_key"
const TOAST := &"TOAST_SAFE_KEY"

func _ready() -> void:
	process_priority = 50   # sahibin görüntüsü yerini aldıktan sonra

func _lord() -> OwnerView:
	var lord := get_tree().get_first_node_in_group(&"castle_owner")
	return lord.get(&"view") as OwnerView if lord else null

func _process(_delta: float) -> void:
	if item.state != GameItem.State.RESTING:
		set_process(false)
		return
	var lord := _lord()
	if lord:
		# Yerde yatık duran model, halkası (+X ucu) kemerde kalacak biçimde dikilir.
		item.wear(lord.belt * Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(item.size.y, -item.size.x, 0.0) * 0.5))

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var o := super(body, slack)
	if o == null or item.state != GameItem.State.RESTING:
		return o
	var lord := _lord()
	if lord and lord.state == EventBus.OwnerState.CHASING and not lord.is_dazed():
		return null
	o.action = InteractOffer.STEAL
	o.hold_time = InteractTuning.STEAL_TIME
	return o

func perform(peer_id: int) -> void:
	if item.state == GameItem.State.RESTING:
		var lord := _lord()
		var asleep := lord == null or lord.state == EventBus.OwnerState.SLEEPING
		EventBus.noise_made.emit(item.grab_point(), InteractTuning.STEAL_NOISE if asleep else InteractTuning.STEAL_NOISE_AFOOT,
				EventBus.NoiseKind.ITEM, peer_id)
		EventBus.toast_requested.emit(TOAST)
	super(peer_id)
