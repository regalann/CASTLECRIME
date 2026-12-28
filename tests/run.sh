#!/usr/bin/env bash
# Bütün testleri çalıştırır:      tests/run.sh
# Adında "transfer" geçenleri:    tests/run.sh transfer
# Godot'yu sırayla $GODOT, PATH ve önbellekte arar; Linux'ta bulamazsa indirir.
set -euo pipefail

VERSION=4.8
SHA512=3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b
TIMEOUT=${TEST_TIMEOUT:-300}
root=$(cd "$(dirname "$0")/.." && pwd)
name="Godot_v$VERSION-stable_linux.x86_64"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/castlecrime"

find_godot() {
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

# timeout macOS'ta hazır gelmez.
limited() { if command -v timeout >/dev/null; then timeout "$TIMEOUT" "$@"; else "$@"; fi; }

godot=$(find_godot)
found=$("$godot" --version)
if [[ "$found" != "$VERSION.stable"* ]]; then
	echo "Godot $VERSION-stable gerekli, bulunan: $found" >&2
	exit 1
fi

# .godot/ depoya girmez; kayıt da orada kalır.
mkdir -p "$root/.godot"
log="$root/.godot/test.log"
if ! limited "$godot" --headless --path "$root" --import >"$log" 2>&1; then
	cat "$log"
	echo "HATA: proje içe aktarılamadı" >&2
	exit 1
fi

code=0
limited "$godot" --headless --path "$root" --script res://tests/run_tests.gd -- "$@" 2>&1 | tee "$log" || code=$?
if [[ $code == 124 ]]; then
	echo "HATA: testler $TIMEOUT saniyede bitmedi" >&2
elif ! grep -q '^SONUÇ:' "$log"; then
	echo "HATA: testler sonuna kadar çalışmadı" >&2
	code=1
fi
exit "$code"
