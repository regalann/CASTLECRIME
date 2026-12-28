class_name Interactable
extends Node3D
## E ile kullanılan her şeyin temeli: eşya, saklanma yeri, kapı, araba. Yenisi için bunu genişlet ve
## Interaction.add_thing() ile kaydet.

## Her makinede aynı olan ad; ağdan bu gider.
var key: StringName
var hub: Interaction
## Host'un belirlediği durum; anlamı türe göre değişir. Hub her makineye taşır, sonradan gelene de anlatır.
var state := 0
## Şato kurulurken her makinede verilen durum.
var first_state := 0
## Yeri değişen veya bütün şatoyu kapsayan şey: uzaklığına kendisi bakar.
var everywhere := false

## Bu gövde şu an ne yapabilir? Yakında değilse null. slack: host'un uzaktaki oyuncuya tanıdığı mesafe payı.
func offer(_body: PlayerBody, _slack := 0.0) -> InteractOffer:
	return null

## Yalnızca host: engeli olmayan bir öneri kabul edildi.
func perform(_peer_id: int) -> void:
	pass

## Yalnızca host: basılı tutulan şeyi bıraktı.
func release(_peer_id: int) -> void:
	pass

## state değişti. sudden: canlandırmadan son hâline geç (sonradan katılan oyuncu).
func on_state_changed(_sudden: bool) -> void:
	pass
