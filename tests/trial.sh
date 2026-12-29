#!/usr/bin/env bash
# Beş oyunculu soygun: beş ayrı oyun aynı odada kendi başına oynar, sonunda gördükleri karşılaştırılır.
#   tests/trial.sh                 on şatonun hepsi, şato başına yaklaşık 75 saniye
#   tests/trial.sh 3 7             3. ve 7. gün
#   tests/trial.sh 3 --time=90     90 saniye oynarlar (yazılmazsa 60)
#   tests/trial.sh 3 --players=2   iki kişi oynar (yazılmazsa 5)
#   tests/trial.sh 3 --giant       önce dört cüce ve bir dev olurlar
#   tests/trial.sh 3 --pranks      hep birbirlerine sataşırlar: iterler, kafalarına eşya atarlar
#   tests/trial.sh 3 --bad-net     kötü internet: 80-110 ms gecikme, %5 kayıp; --bad-net=200 daha uzak
#   tests/trial.sh 3 --outage=8    ortasında bağlantı 8 saniye kesilir; --nights ile sıradaki şato kurulurken de
#   tests/trial.sh 3 --rejoin      ortasında birinin oyunu kapanır, yeniden açıp döner; --players=4 ile yeni biri de gelir,
#                                  --players=3 --nights=2 ile biri de tam güne geçilirken girer, --players=2 ile biri de
#                                  sıradaki şatonun varış sahnesi sürerken
#   tests/trial.sh 3 --dawn        süre, herkes bir işin ortasındayken dolar; --nights ile sonraki geceye bakılır
#   tests/trial.sh --keys          iki oyun, menüden başlayıp yalnızca klavye ve fareyle oynanır; yaklaşık bir dakika
#   tests/trial.sh 3 --nights=4    dört gece üst üste, oyunlar kapanmadan: bir gece kazanır, bir gece kaybederler
#   tests/trial.sh 1 --nights=12 --wins --time=15   bütün bir akşam: hep kazanırlar, on şato, zafer, yeniden 1. şato
set -euo pipefail

CORES=$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)
# Bir deneme beş oyun açar; makine yetişemezse oyuncular yavaşlar ve kare süresi yanıltır.
JOBS=${TEST_JOBS:-$((CORES > 7 ? CORES / 4 : 1))}
root=$(cd "$(dirname "$0")/.." && pwd)
source "$root/tests/godot.sh"
days=()
options=()
scene=heist_trial
for arg in "$@"; do
	[[ "$arg" != --keys ]] || scene=key_trial
	if [[ "$arg" == --* ]]; then options+=("$arg"); else days+=("$arg"); fi
done
[[ ${#days[@]} -gt 0 || $scene == heist_trial ]] || days=(1)
[[ ${#days[@]} -gt 0 ]] || days=(1 2 3 4 5 6 7 8 9 10)

godot=$(find_godot)
mkdir -p "$root/.godot/tests"
logs=$(mktemp -d "$root/.godot/tests/$(date +%H%M%S)-deneme-XXXX")
"$godot" --headless --path "$root" --import >"$logs/import.log" 2>&1

run_one() {
	local day=$1 log="$logs/$1.log"
	shift
	export XDG_DATA_HOME="$logs/$day.data"  # user:// ayrı: oyuncunun kendi ayarı ve kaydı karışmaz
	mkdir -p "$XDG_DATA_HOME"
	if ! "$godot" --headless --max-fps 60 --path "$root" "res://tests/trial/$scene.tscn" -- "--day=$day" "$@" >"$log" 2>&1; then
		echo "BOZUK" >>"$log"
	fi
	rm -rf "$logs/$day.data"
	if ! grep '^DENEME\|^HATA\|^  Kullan' "$log"; then
		echo "HATA: $day. gün sonuna kadar çalışmadı, kaydı: $log"
	fi
}
export -f run_one
export godot root logs scene
printf '%s\0' "${days[@]}" | xargs -0 -n 1 -P "$JOBS" bash -c 'run_one "${@: -1}" "${@:1:$#-1}"' _ ${options[@]+"${options[@]}"}

broken=$( (grep -l '^BOZUK' "$logs"/*.log || true) | wc -l | tr -d ' ')
echo
echo "TOPLAM: ${#days[@]} şato, $broken bozuk. Kayıtlar: $logs"
[[ $broken == 0 ]]
