class_name NetAddress
extends RefCounted
## Oda kuranın arkadaşlarına okuyacağı adresler.

## Radmin VPN'in ve Hamachi'nin verdiği adresler böyle başlar; ev ağlarında bunlar kullanılmaz.
const VIRTUAL_LANS: Array[String] = ["26.", "25."]
## Ev ağlarının adresleri, modemlerde en sık görülenden başlayarak.
const HOME_LANS: Array[String] = ["192.168.", "10.", "172."]

## Bu bilgisayarın ağlardaki bütün adresleri.
static func all() -> Array[String]:
	var found: Array[String] = []
	for address in IP.get_local_addresses():
		if "." in address and not address.begins_with("127.") and not address.begins_with("169.254."):
			found.append(address)
	# Godot, işletim sisteminin listesini ters çevirir; onun başa koyduğu bağdaştırıcı önce gelsin.
	found.reverse()
	return found

## Aynı evdekilerin yazacağı adres, yoksa boş. Sonu .1 olan en son çaredir: evde o adres modemindir,
## bilgisayarda ise VirtualBox, WSL gibi programların kendi ağına verdiği ve kimsenin ulaşamadığı adrestir.
static func home(addresses := all()) -> String:
	var last_resort := ""
	for start in HOME_LANS:
		for address in addresses:
			if not address.begins_with(start):
				continue
			if not address.ends_with(".1"):
				return address
			if last_resort.is_empty():
				last_resort = address
	return last_resort

## Uzaktakilerin yazacağı adres: Radmin VPN ya da Hamachi açıksa onun verdiği, değilse boş.
static func away(addresses := all()) -> String:
	for start in VIRTUAL_LANS:
		for address in addresses:
			if address.begins_with(start):
				return address
	return ""
