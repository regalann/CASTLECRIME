#!/usr/bin/env bash
# Bütün testleri çalıştırır:      tests/run.sh
# Adında "transfer" geçenleri:    tests/run.sh transfer
# Dosyalar aynı anda çalışır; sayısı: TEST_JOBS=1 tests/run.sh
# Üçe bölüp ikinci parçayı:       TEST_PART=2/3 tests/run.sh
# Yavaş ekranı taklit eder:       TEST_FPS=15 tests/run.sh ui
# Godot'yu sırayla $GODOT, PATH ve önbellekte arar; Linux'ta bulamazsa indirir.
set -euo pipefail

# Bir dosya en çok bu kadar sürer (sn). En uzunu, test_campaign_five.gd, GitHub'da 3 dakikaya yakın, dört çekirdekli
# yavaş bir makinede 7 dakika sürer.
TIMEOUT=${TEST_TIMEOUT:-600}
CORES=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)
# Ağ testleri kendi istemcilerini de açar; bütün çekirdekleri doldurmak zamanlamayı bozar.
JOBS=${TEST_JOBS:-$((CORES > 3 ? CORES / 2 : 1))}
root=$(cd "$(dirname "$0")/.." && pwd)
source "$root/tests/godot.sh"

# timeout macOS'ta hazır gelmez.
export TIMEOUT
limited() { if command -v timeout >/dev/null; then timeout "$TIMEOUT" "$@"; else "$@"; fi; }

godot=$(find_godot)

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
# Parçalar ayrı makinelerde aynı anda çalışır; dosyalar sırayla dağıtılır, her dosya tek bir parçadadır.
if [[ -n "${TEST_PART:-}" ]]; then
	files=$(echo "$files" | LC_ALL=C sort | awk -v part="${TEST_PART%/*}" -v parts="${TEST_PART#*/}" 'NR % parts == part % parts')
fi
if [[ -z "$files" ]]; then
	echo "HATA: '$filter' süzgecine uyan test yok" >&2
	exit 1
fi

# Süresi dolan testin açtığı öteki oyunlar geride kalıp sıradakileri yavaşlatmasın. Kendi user:// klasörlerinden tanınır.
stop_games() {
	local env
	for env in $(grep -lzsx "XDG_DATA_HOME=$XDG_DATA_HOME" /proc/[0-9]*/environ || true); do
		env=${env#/proc/}
		kill "${env%/environ}" 2>/dev/null || true
	done
}

# Bir dosyayı kendi sürecinde çalıştırır, bitince çıktısını tek parça yazar.
run_one() {
	local file=$1 log code=0
	log="$logs/${file//\//_}.log"
	: >"$log"
	# Linux'ta her dosyanın user:// klasörü ayrı: yan yana iki koşu birbirinin kaydını, testler de oyuncununkini bozmaz.
	export XDG_DATA_HOME="${log%.log}.data"
	mkdir -p "$XDG_DATA_HOME"
	if [[ "$file" == *.gd ]]; then
		limited "$godot" --headless ${TEST_FPS:+--fixed-fps "$TEST_FPS"} --path "$root" --script res://tests/run_tests.gd -- "--file=res://$file" "$filter" >>"$log" 2>&1 || code=$?
		if ! grep -q '^SONUÇ:' "$log"; then code=${code/#0/1}; echo "HATA: $file sonuna kadar çalışmadı" >>"$log"; fi
	else
		limited "$godot" --headless ${TEST_FPS:+--fixed-fps "$TEST_FPS"} --path "$root" "res://$file" >>"$log" 2>&1 || code=$?
		# GDScript hatası çıkış kodunu değiştirmez, bu yüzden çıktıya da bakılır.
		if grep -qE '^(SCRIPT )?ERROR:' "$log"; then code=${code/#0/1}; fi
	fi
	if [[ $code == 124 ]]; then stop_games; fi
	rm -rf "${log%.log}.data"
	if [[ $code == 124 ]]; then echo "HATA: $file $TIMEOUT saniyede bitmedi" >>"$log"; fi
	if [[ $code == 0 ]]; then echo "TAMAM $file" >>"$log"; else echo "BOZUK $file" >>"$log"; fi
	# Test sahnesinin çıktısı yalnızca bozuksa gerekir.
	if [[ $code == 0 && "$file" == *.tscn ]]; then echo "TAMAM $file"; else grep -v '^Godot Engine v\|^$' "$log"; fi
}
export -f limited run_one stop_games
export godot root logs filter

start=$SECONDS
run_files() {
	# GNU xargs boş girdide de bir kez çalışır.
	[[ -n "$2" ]] || return 0
	echo "$2" | tr '\n' '\0' | xargs -0 -n 1 -P "$1" bash -c 'run_one "$1"' _
}
# En uzun dosya önden başlar: sona kalırsa herkes onu bekler, öteki uzunla yan yana gelirse ikisi de yavaşlar.
longest=gameplay/tests/test_campaign_five.gd
files=$(echo "$files" | grep -xF "$longest" || true; echo "$files" | grep -vxF "$longest" || true)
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
