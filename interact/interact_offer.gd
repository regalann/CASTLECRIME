class_name InteractOffer
extends RefCounted
## Bir oyuncunun bir şeyle o an ne yapabileceği. İpucu ve host kararı aynı hesaptan çıkar.

const TAKE := &"ACTION_TAKE"
const HIDE := &"ACTION_HIDE"
const LEAVE_HIDE := &"ACTION_LEAVE_HIDE"
const SLAM := &"ACTION_SLAM"                ## sahip açmak üzereyken kapağı yüzüne çarpmak
const LEAP := &"ACTION_LEAP"                ## kapağı olmayan yerden üstüne atlamak
const HOLD_SHUT := &"ACTION_HOLD_SHUT"      ## saklanan arkadaşın kapağını dışarıdan tutmak
const FORCE_OUT := &"ACTION_FORCE_OUT"      ## dışarıdan tutulan kapağı zorlayıp çıkmak
const OPEN := &"ACTION_OPEN"
const CLOSE := &"ACTION_CLOSE"
const FREE := &"ACTION_FREE"
const LOAD := &"ACTION_LOAD"
const END_DAY := &"ACTION_END_DAY"          ## şoför kapısından soygunu bitirmek
const DEPART := &"ACTION_DEPART"            ## üste şoför kapısından yola çıkmak
const CHOOSE_CASTLE := &"ACTION_CHOOSE_CASTLE"
const BUY := &"ACTION_BUY"                  ## kalıcı geliştirme
const PACK := &"ACTION_PACK"                ## raftan geceye alet almak
const PUT_BACK := &"ACTION_PUT_BACK"        ## alınan aleti geri koymak; değeri geri gelen para
const SIT := &"ACTION_SIT"
const STAND := &"ACTION_STAND"
const WEAR := &"ACTION_WEAR"                ## askıdaki şapkayı takmak
const THROW_DART := &"ACTION_THROW_DART"    ## sol tıkla; E bir şey yapmaz
const PULL := &"ACTION_PULL"
const RELEASE := &"ACTION_RELEASE"          ## çekilmiş kolu geri itmek
const HOLD := &"ACTION_HOLD"                ## basılı tutulduğu sürece
const COVER := &"ACTION_COVER"
const UNCOVER := &"ACTION_UNCOVER"
const MEASURE := &"ACTION_MEASURE"          ## boy ölçer kapı: önünde durmak yeter
const UNLOCK := &"ACTION_UNLOCK"
const PULL_FREE := &"ACTION_PULL_FREE"      ## tutulan arkadaşı çekmek
const STEAL := &"ACTION_STEAL"              ## sahibin belinden anahtarı çalmak

const TOO_HIGH := &"BLOCK_TOO_HIGH"        ## needed_height: gereken en az boy
const TOO_TALL := &"BLOCK_TOO_TALL"        ## needed_height: sığan en uzun boy
const JUMPING := &"BLOCK_JUMPING"
const POCKETS_FULL := &"BLOCK_POCKETS_FULL"
const HANDS_FULL := &"BLOCK_HANDS_FULL"
const OCCUPIED := &"BLOCK_OCCUPIED"
const DOORWAY := &"BLOCK_DOORWAY"          ## kapının ağzında biri veya bir şey var
const LOCKED_IN := &"BLOCK_LOCKED_IN"
const QUOTA_LEFT := &"BLOCK_QUOTA_LEFT"    ## günün hedefi dolmadı
const CASTLE_LOCKED := &"BLOCK_CASTLE_LOCKED"
const CASTLE_CHOSEN := &"BLOCK_CASTLE_CHOSEN"
const TOO_EXPENSIVE := &"BLOCK_TOO_EXPENSIVE"  ## değer dolu gelir: fiyatı
const MAXED := &"BLOCK_MAXED"
const TOOLS_FULL := &"BLOCK_TOOLS_FULL"
const SEAT_TAKEN := &"BLOCK_SEAT_TAKEN"
const DART_TURN := &"BLOCK_DART_TURN"      ## sıra arkadaşında
const BEHIND_LINE := &"BLOCK_BEHIND_LINE"
const NEEDS_CLOTH := &"BLOCK_NEEDS_CLOTH"
const NEEDS_SAFE_KEY := &"BLOCK_NEEDS_SAFE_KEY"
const NEEDS_DEEP_VOICE := &"BLOCK_NEEDS_DEEP_VOICE"  ## needed_height: en az
const NEEDS_THIN_VOICE := &"BLOCK_NEEDS_THIN_VOICE"  ## needed_height: en çok
const WRONG_HEIGHT := &"BLOCK_WRONG_HEIGHT"          ## needed_height: tam bu boy

var action: StringName
var subject: StringName
var value := 0
var blocker := &""
var needed_height := 0.0
## Basılı tutulması gereken süre (sn); 0 ise tek basış yeter.
var hold_time := 0.0
## Tuş basılı kaldıkça sürer, bırakınca biter (guguklu saatin kapağı).
var sustained := false
## Yalnızca bilgi verir; E bir şey yapmaz.
var passive := false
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
