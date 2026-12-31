class_name SoloTransport
extends NetTransport
## Tek başına oyun: hiçbir ağ kapısı açılmaz, kimse giremez, kimseye katılınmaz.

func create_host() -> MultiplayerPeer:
	return OfflineMultiplayerPeer.new()
