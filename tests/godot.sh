# Doğru Godot'yu bulur; run.sh ve trial.sh kullanır. Kullanımı: godot=$(find_godot)
VERSION=4.8
SHA512=3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b

# $GODOT, PATH ve önbellek; Linux'ta bulamazsa indirir.
locate_godot() {
	local name="Godot_v$VERSION-stable_linux.x86_64" cache="${XDG_CACHE_HOME:-$HOME/.cache}/castlecrime"
	if [[ -n "${GODOT:-}" ]]; then echo "$GODOT"; return; fi
	if command -v godot >/dev/null; then command -v godot; return; fi
	if [[ ! -x "$cache/$name" ]]; then
		if [[ "$(uname -sm)" != "Linux x86_64" ]]; then
			echo "Godot $VERSION bulunamadı. Yolunu GODOT değişkenine yaz." >&2
			return 1
		fi
		echo "Godot $VERSION indiriliyor..." >&2
		mkdir -p "$cache"
		curl -fsSL -o "$cache/$name.zip" "https://github.com/godotengine/godot/releases/download/$VERSION-stable/$name.zip"
		echo "$SHA512  $cache/$name.zip" | sha512sum -c --quiet >&2 || return 1
		unzip -qo "$cache/$name.zip" -d "$cache"
	fi
	echo "$cache/$name"
}

find_godot() {
	local path found
	path=$(locate_godot) || return 1
	found=$("$path" --version)
	if [[ "$found" != "$VERSION.stable"* ]]; then
		echo "Godot $VERSION-stable gerekli, bulunan: $found" >&2
		return 1
	fi
	echo "$path"
}
