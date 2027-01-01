#!/usr/bin/env bash
# Beş oyunculu soygun: beş ayrı oyun aynı odada kendi başına oynar, sonunda gördükleri karşılaştırılır.
#   tests/trial.sh                 on şatonun hepsi, şato başına yaklaşık 75 saniye
#   tests/trial.sh 3 7             3. ve 7. gün
#   tests/trial.sh 3 --time=90     90 saniye oynarlar (yazılmazsa 60)
#   tests/trial.sh 3 --players=2   iki kişi oynar (yazılmazsa 5); 1 ise menünün "Tek başına"sı, ağa hiç çıkmaz
#   tests/trial.sh 3 --giant       önce dört cüce ve bir dev olurlar
#   tests/trial.sh 3 --safe        biri sahibin anahtarını çalar, dev olan duvar kasasını açar; --players=2 ile en kolay izlenir
#   tests/trial.sh 3 --pranks      hep birbirlerine sataşırlar: iterler, kafalarına eşya atarlar
#   tests/trial.sh 3 --talk        soygun boyunca konuşurlar; mikrofon yerine yapay ses
#   tests/trial.sh 3 --bad-net     kötü internet: 80-110 ms gecikme, %5 kayıp; --bad-net=200 daha uzak
#   tests/trial.sh 3 --homes       her oyun ayrı evdedir: ayrı ağ, Radmin'deki gibi 26'lı adres, 20-28 ms, %0,5 kayıp;
#                                  --homes=1 odayı kuranın yüklemesini 1 Mbit/sn yapar (yazılmazsa 5). Linux ve root ister
#   tests/trial.sh 3 --slow=20     hepsi oyunu ilk kez açan yavaş bilgisayarda: üssü ve her yeni şatoyu ilk kez çizerken 20 saniye donarlar; 75 de denenebilir
#   tests/trial.sh 3 --outage=8    ortasında bağlantı 8 saniye kesilir; --nights ile üsse dönerken ve yolda da
#   tests/trial.sh 3 --rejoin      ortasında birinin oyunu kapanır, yeniden açıp döner; --players=4 ile yeni biri de gelir,
#                                  --players=3 --nights=2 ile biri de tam gece biterken girer, --players=2 ile biri de
#                                  ekip sıradaki şatoya giderken
#   tests/trial.sh 3 --hideout     soygundan önce üste gezer, haritaya, tezgâha, rafa dokunur, kâğıt oynarlar
#   tests/trial.sh 3 --dawn        süre, herkes bir işin ortasındayken dolar; --nights ile sonraki geceye bakılır
#   tests/trial.sh --keys          iki oyun, menüden başlayıp üste ve şatoda yalnızca klavye ve fareyle oynanır; iki dakika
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
upload=
for arg in "$@"; do
	[[ "$arg" != --keys ]] || scene=key_trial
	[[ "$arg" != --homes ]] || upload=5
	[[ "$arg" != --homes=* ]] || upload=${arg#*=}
	if [[ "$arg" == --* ]]; then options+=("$arg"); else days+=("$arg"); fi
done
[[ ${#days[@]} -gt 0 || $scene == heist_trial ]] || days=(1)
[[ ${#days[@]} -gt 0 ]] || days=(1 2 3 4 5 6 7 8 9 10)

godot=$(find_godot)
mkdir -p "$root/.godot/tests"
logs=$(mktemp -d "$root/.godot/tests/$(date +%H%M%S)-deneme-XXXX")
"$godot" --headless --path "$root" --import >"$logs/import.log" 2>&1

first_home=
if [[ -n $upload ]]; then
	JOBS=1
	first_home="ip netns exec ev1"
	python3 "$root/tests/trial/homes.py" "$upload" >"$logs/homes.txt" 2>&1 &
	until grep -q hazır "$logs/homes.txt"; do
		kill -0 $! 2>/dev/null || { cat "$logs/homes.txt"; exit 1; }
		sleep 0.1
	done
	trap 'kill %1 2>/dev/null || true; wait' EXIT
	export HOST_ADDRESS
	HOST_ADDRESS=$(sed -n 's/^hazır //p' "$logs/homes.txt")
fi

run_one() {
	local day=$1 log="$logs/$1.log"
	shift
	export XDG_DATA_HOME="$logs/$day.data"  # user:// ayrı: oyuncunun kendi ayarı ve kaydı karışmaz
	mkdir -p "$XDG_DATA_HOME"
	if ! $first_home "$godot" --headless --max-fps 60 --path "$root" "res://tests/trial/$scene.tscn" -- "--day=$day" "$@" >"$log" 2>&1; then
		echo "BOZUK" >>"$log"
	fi
	rm -rf "$logs/$day.data"
	if ! grep '^DENEME\|^ÜS\|^HATA\|^  Kullan\|^  Odayı' "$log"; then
		echo "HATA: $day. gün sonuna kadar çalışmadı, kaydı: $log"
	fi
}
export -f run_one
export godot root logs scene first_home
printf '%s\0' "${days[@]}" | xargs -0 -n 1 -P "$JOBS" bash -c 'run_one "${@: -1}" "${@:1:$#-1}"' _ ${options[@]+"${options[@]}"}

if [[ -n $upload ]]; then
	kill %1; wait
	tail -1 "$logs/homes.txt"
fi
broken=$( (grep -l '^BOZUK' "$logs"/*.log || true) | wc -l | tr -d ' ')
echo
echo "TOPLAM: ${#days[@]} şato, $broken bozuk. Kayıtlar: $logs"
[[ $broken == 0 ]]
