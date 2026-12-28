class_name NetIdentity
extends RefCounted
## Bu kurulumun gizli kimliği. Kişisel bilgi içermez, ilk açılışta rastgele üretilir.

const PATH := "user://net_identity"

static func load_or_create() -> String:
	var token := FileAccess.get_file_as_string(PATH) if FileAccess.file_exists(PATH) else ""
	if token.length() != 32 or not token.is_valid_hex_number():
		token = Crypto.new().generate_random_bytes(16).hex_encode()
		var file := FileAccess.open(PATH, FileAccess.WRITE)
		if file:
			file.store_string(token)
	return token
