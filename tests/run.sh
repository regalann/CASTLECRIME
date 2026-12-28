#!/usr/bin/env bash
# Bütün testleri çalıştırır:      tests/run.sh
# Adında "transfer" geçenleri:    tests/run.sh transfer
# Dosyalar aynı anda çalışır; sayısı: TEST_JOBS=1 tests/run.sh
# Yavaş ekranı taklit eder:       TEST_FPS=15 tests/run.sh ui
# Godot'yu sırayla $GODOT, PATH ve önbellekte arar; Linux'ta bulamazsa indirir.
set -euo pipefail

VERSION=4.8
SHA512=3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b
TIMEOUT=${TEST_TIMEOUT:-300}
CORES=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)
# Ağ testleri kendi istemcilerini de açar; bütün çekirdekleri doldurmak zamanlamayı bozar.
JOBS=${TEST_JOBS:-$((CORES > 3 ? CORES / 2 : 1))}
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
export TIMEOUT
limited() { if command -v timeout >/dev/null; then timeout "$TIMEOUT" "$@"; else "$@"; fi; }

godot=$(find_godot)
found=$("$godot" --version)
if [[ "$found" != "$VERSION.stable"* ]]; then
	echo "Godot $VERSION-stable gerekli, bulunan: $found" >&2
	exit 1
fi

# .godot/ depoya girmez; kayıtlar da orada kalır.
# Her koşunun klasörü ayrı; aynı klasörde iki koşu birbirini bozmaz. Bir günden eskiler silinir.
mkdir -p "$root/.godot/tests"
find "$root/.godot/tests" -name '*.log' -mtime +0 -delete
logs=$(mktemp -d "$root/.godot/tests/$(date +%H%M%S)-XXXX")
if ! limited "$godot" --headless --path "$root" --import >"$logs/import.log" 2>&1; then
	cat "$logs/import.log"
	echo "HATA: proje içe aktarılamadı" >&2
	exit 1
fi

# Süzgece uyanlar: test_*.gd dosyaları ve kendini kapatan test sahneleri (*_tests.tscn).
filter=${1:-}
list() {
	cd "$root"
	find . \( -path './.*' -o -path ./addons -o -path ./build \) -prune -o -type f \
			\( -name 'test_*.gd' -o -name '*_tests.tscn' \) -print | sed 's|^\./||' | sort | while IFS= read -r file; do
		[[ "$file" != tests/test_case.gd ]] || continue
		# Etiketler run_tests.gd ile aynı: dosya:fonksiyon
		# grep -q olmaz: erken çıkınca sed SIGPIPE alır ve pipefail dosyayı listeden düşürür.
		if { echo "$file"; sed -n "s|^func \(test_[A-Za-z0-9_]*\).*|$file:\1|p" "$file"; } | grep -F -- "$filter" >/dev/null; then
			echo "$file"
		fi
	done
}
files=$(list)
if [[ -z "$files" ]]; then
	echo "HATA: '$filter' süzgecine uyan test yok" >&2
	exit 1
fi

# Bir dosyayı kendi sürecinde çalıştırır, bitince çıktısını tek parça yazar.
run_one() {
	local file=$1 log code=0
	log="$logs/${file//\//_}.log"
	if [[ "$file" == *.gd ]]; then
		limited "$godot" --headless ${TEST_FPS:+--fixed-fps "$TEST_FPS"} --path "$root" --script res://tests/run_tests.gd -- "--file=res://$file" "$filter" >"$log" 2>&1 || code=$?
		if ! grep -q '^SONUÇ:' "$log"; then code=${code/#0/1}; echo "HATA: $file sonuna kadar çalışmadı" >>"$log"; fi
	else
		limited "$godot" --headless ${TEST_FPS:+--fixed-fps "$TEST_FPS"} --path "$root" "res://$file" >"$log" 2>&1 || code=$?
		# GDScript hatası çıkış kodunu değiştirmez, bu yüzden çıktıya da bakılır.
		if grep -qE '^(SCRIPT )?ERROR:' "$log"; then code=${code/#0/1}; fi
	fi
	if [[ $code == 124 ]]; then echo "HATA: $file $TIMEOUT saniyede bitmedi" >>"$log"; fi
	if [[ $code == 0 ]]; then echo "TAMAM $file" >>"$log"; else echo "BOZUK $file" >>"$log"; fi
	# Test sahnesinin çıktısı yalnızca bozuksa gerekir.
	if [[ $code == 0 && "$file" == *.tscn ]]; then echo "TAMAM $file"; else grep -v '^Godot Engine v\|^$' "$log"; fi
}
export -f limited run_one
export godot root logs filter

start=$SECONDS
run_files() {
	# GNU xargs boş girdide de bir kez çalışır.
	[[ -n "$2" ]] || return 0
	echo "$2" | tr '\n' '\0' | xargs -0 -n 1 -P "$1" bash -c 'run_one "$1"' _
}
run_files "$JOBS" "$(echo "$files" | grep -vxFf "$root/tests/solo.txt" || true)"
# Gerçek zaman ölçen dosyalar makine boşken, sırayla.
run_files 1 "$(echo "$files" | grep -xFf "$root/tests/solo.txt" || true)"

broken=$(cat "$logs"/*.log | grep '^BOZUK' | sort || true)
if [[ -n "$broken" ]]; then
	echo
	echo "$broken"
fi
total=$(echo "$files" | wc -l | tr -d ' ')
finished=$(cat "$logs"/*.log | grep -c '^TAMAM\|^BOZUK' || true)
cat "$logs"/*.log | awk -v files="$total" -v secs=$((SECONDS - start)) '
	/^SONUÇ:/ { t += $2; c += $4; e += $6 }
	/^BOZUK/ { b++ }
	END { printf "\nTOPLAM: %d dosya, %d test, %d kontrol, %d bozuk dosya, %d sn\n", files, t, c, b, secs }'
[[ -z "$broken" && "$finished" == "$total" ]]
