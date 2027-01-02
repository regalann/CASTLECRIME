#!/usr/bin/env bash
# Paketteki CASTLECRIME.exe'yi oyuncunun gördüğü hâliyle dener; Windows gerekmez, Wine'da çalışır. Ada oda kurar, Bora
# katılır, üste arabanın şoför kapısına yürüyüp ekibi yola çıkarır. Şatoda sanal mikrofona konuşur, sonra kulaklığı
# çıkmış gibi olur. En son ikisi de odadan ayrılır, Ada menüden tek başına bir oyun açar, ikisi de oyundan çıkar.
# Birlikte oynamak Steam'den olur ve burada Steam yoktur; oda bu yüzden menüden değil, denemeler için duran --host ve
# --join ile kurulur.
#   tools/try_windows.sh                      build/windows/CASTLECRIME/CASTLECRIME.exe
#   tools/try_windows.sh Ada.exe Bora.exe     iki ayrı paket
#   DRIVER=opengl3 tools/try_windows.sh       Vulkan'sız bilgisayar gibi, daha hızlı
#   FIRST_RUN=1 tools/try_windows.sh          oyunu ilk kez açan bilgisayarlar gibi: ikisi de uzun uzun donar, beş dakika
# Ekran görüntüleri ve günlükler build/deneme/ klasörüne gider. Ubuntu 24.04'te root ister, eksik programları kurar.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
cache="${XDG_CACHE_HOME:-$HOME/.cache}/castlecrime/wine"
out="$root/build/deneme"
work=$(mktemp -d)
pids=()
declare -A game
failed=0
rm -rf "$out"
mkdir -p "$out" "$cache" "$work/run"
chmod 700 "$work/run"

finish() {
	for who in ada bora; do run "$who" wineserver -k 2>/dev/null || true; done
	kill "${pids[@]}" 2>/dev/null || true
	rm -rf "$work"
}
trap finish EXIT

# run <oyuncu> <komut...>: ortam temiz olmazsa Wine açılışta "free(): invalid pointer" deyip kapanabiliyor.
run() {
	local who=$1
	shift
	env -i HOME="$cache/$who" PATH=/usr/bin:/bin LANG=tr_TR.UTF-8 DISPLAY=":$(cat "$work/$who.screen" 2>/dev/null)" \
		WINEPREFIX="$cache/$who/prefix" WINEDEBUG=-all WINEDLLOVERRIDES="mscoree=;mshtml=;winedbg.exe=" \
		PULSE_SERVER="unix:$work/native" "$@"
}

setup() {
	if ! command -v wine xdotool ffmpeg Xvfb pulseaudio pactl locale-gen >/dev/null; then
		apt-get update -qq
		apt-get install -y -qq --no-install-recommends wine wine64 xdotool ffmpeg xvfb pulseaudio pulseaudio-utils \
			mesa-vulkan-drivers locales >/dev/null
	fi
	locale -a | grep -qi '^tr_TR' || locale-gen tr_TR.UTF-8 >/dev/null
	# Wine 9.0'da VirtualProtect, dördüncü değeri boş gelince boş adresi okuyup çöküyor; Godot açılışta böyle çağırıyor.
	# Gerçek Windows yalnızca hata döndürür. O okuma atlanır (iki bayt), dosyanın aslı .asil diye saklanır.
	python3 -I - /usr/lib/x86_64-linux-gnu/wine/x86_64-windows/kernelbase.dll <<-'E'
		import shutil, sys
		path, at = sys.argv[1], 0x40608
		data = bytearray(open(path, 'rb').read())
		if data[at:at + 11] == bytes.fromhex('833b087506c70304000000'):
		    shutil.copy(path, path + '.asil')
		    data[at:at + 2] = b'\xeb\x09'
		    open(path, 'wb').write(data)
		elif data[at:at + 2] != b'\xeb\x09':
		    print("Uyarı: bu Wine 9.0~repack-4build3 değil, oyun açılırken çökebilir.")
	E
	for who in ada bora; do
		[[ -d "$cache/$who/prefix" ]] && continue
		mkdir -p "$cache/$who"
		run "$who" wineboot -i >/dev/null 2>&1
		run "$who" wineserver -w
	done
}

# İki sanal hoparlör: birine oyun çalar, ötekinin dinleme ucu mikrofondur. Mikrofona yarım saniye arayla 200 Hz çalınır.
start_sound() {
	HOME=$work XDG_RUNTIME_DIR=$work/run pulseaudio -n --daemonize=no --exit-idle-time=-1 \
		-L "module-native-protocol-unix auth-anonymous=1 socket=$work/native" -L "module-cli-protocol-unix socket=$work/cli" \
		-L "module-null-sink sink_name=hoparlor rate=48000" -L "module-null-sink sink_name=mikrofon rate=48000" \
		>/dev/null 2>&1 &
	pids+=($!)
	export PULSE_SERVER=unix:$work/native
	for _ in {1..20}; do pactl info >/dev/null 2>&1 && break; sleep 0.5; done
	pactl set-default-sink hoparlor
	pactl set-default-source mikrofon.monitor
	python3 -I -c "
import math, struct, sys
second = b''.join(struct.pack('<h', int(6000 * math.sin(math.tau * 200 * i / 48000)) if i < 24000 else 0) for i in range(48000))
while True: sys.stdout.buffer.write(second)" 2>/dev/null |
		pacat --playback --device=mikrofon --format=s16le --rate=48000 --channels=1 --latency-msec=30 &
	pids+=($!)
}

# play <oyuncu> <exe> <ayarlar> <oyunun seçenekleri...>: oyunu açar, beklemez.
play() {
	local who=$1 exe=$2 data="$cache/$1/prefix/drive_c/users/$(id -un)/AppData/Roaming/Godot/app_userdata/CASTLECRIME"
	if [[ ! -s "$work/$who.screen" ]]; then
		Xvfb -displayfd 3 -screen 0 1280x720x24 3>"$work/$who.screen" 2>/dev/null &
		pids+=($!)
		for _ in {1..20}; do [[ -s "$work/$who.screen" ]] && break; sleep 0.5; done
	fi
	rm -rf "$data/logs" "$data/"*save*
	mkdir -p "$data"
	printf '[settings]\nplayer_name="%s"\n%s\n' "${who^}" "$3" >"$data/settings.cfg"
	shift 3
	# Kopyası oynanır: yeni paket üretilirken açık oyunun dosyası silinirse oyun çöker.
	mkdir -p "$work/$who"
	cp "$exe" "$work/$who/CASTLECRIME.exe"
	find "$(dirname "$exe")" -maxdepth 1 -name '*.dll' -exec cp {} "$work/$who/" \; # Steam'li pakette
	run "$who" wine "$work/$who/CASTLECRIME.exe" ${DRIVER:+--rendering-driver "$DRIVER"} -- "$@" >"$out/$who.log" 2>&1 &
	game[$who]=$!
}

# menu_up <oyuncu>: ana menü gelene kadar bekler. Açılış resminde de mum titrer ama ad levhası yoktur.
menu_up() {
	for _ in {1..90}; do
		kill -0 "${game[$1]}" 2>/dev/null || { echo "BOZUK   ${1^} oynarken oyun kapandı: $out/$1.log"; exit 1; }
		in_menu "$1" && break
		sleep 1
	done
	alive "$1"
}

in_menu() { (($(light "$1" 220:20:530:310) > 150)); }

# alive <oyuncu>: ekran akana kadar bekler. Menüde mum titrer, üste değirmen döner; gölgelendiriciler derlenirken
# görüntü donar, basılan tuşlar boşa gider.
alive() {
	local moved=0
	for _ in {1..90}; do
		snap "$1" once
		sleep 1
		snap "$1" sonra
		cmp -s "$out/once_$1.png" "$out/sonra_$1.png" && moved=0 || moved=$((moved + 1))
		rm "$out/once_$1.png" "$out/sonra_$1.png"
		[[ $moved == 4 ]] && return
	done
}

snap() {
	ffmpeg -loglevel error -y -f x11grab -video_size 1280x720 -i ":$(cat "$work/$1.screen")" -frames:v 1 "$out/$2_$1.png"
}

press() {
	DISPLAY=":$(cat "$work/$1.screen")" xdotool "${@:2}"
	sleep 1.5
}

# until_log <oyuncu> <yazı> <saniye>: oyun kapanırsa beklemez.
until_log() {
	for ((i = 0; i < $3 * 2; i++)); do
		grep -qsa "$2" "$out/$1.log" && return
		kill -0 "${game[$1]}" 2>/dev/null || return 1
		sleep 0.5
	done
	return 1
}

# light <oyuncu> [en:boy:x:y]: ekranın ya da o parçasının parlaklığı, 0-255.
light() {
	snap "$1" bak
	ffmpeg -loglevel error -i "$out/bak_$1.png" -vf "${2:+crop=$2,}scale=1:1" -f rawvideo -pix_fmt gray - | od -An -tu1
	rm "$out/bak_$1.png"
}

# Soygunun göstergesi ekranda mı? Sağ alttaki mumun gövdesi yalnızca orada parlaktır.
in_castle() { (($(light "$1" 10:40:1172:605) > 180)); }

check() {
	if [[ $2 == 0 ]]; then echo "tamam   $1"; else echo "BOZUK   $1"; failed=1; fi
}

# leave <oyuncu>: Esc menüsünden odadan ayrılır. İki menüde de son kelime en soldakinin solundadır.
leave() {
	press "$1" key Escape
	press "$1" key Left
	press "$1" key Return
}

# alone <oyuncu>: ana menüden arkadaşsız ve Steam'siz oyun açar. Soyguna çıktığı için kaydı vardır, ilk kelime "Devam et"tir.
# Steam'li paket ardından kiminle diye sorar; "Tek başına" orada ikinci kelimedir.
alone() {
	menu_up "$1"
	press "$1" key Return
	if [[ -e $work/$1/steam_api64.dll ]]; then
		press "$1" key Right
		press "$1" key Return
	fi
	for _ in {1..60}; do
		in_menu "$1" || { alive "$1"; return; }
		sleep 1
	done
	return 1
}

# quits <oyuncu>: ana menüden çıkar; oyun 20 saniye içinde hatasız kapanmalı.
quits() {
	menu_up "$1"
	snap "$1" son
	press "$1" key Left
	press "$1" key Return
	for _ in {1..40}; do
		kill -0 "${game[$1]}" 2>/dev/null || { wait "${game[$1]}"; return; }
		sleep 0.5
	done
	return 1
}

# heard <saniye>: Bora'nın sesi Ada'nın hoparlöründen kaçıncı saniyede çıktı? Çıkmadıysa boş.
heard() {
	timeout "$1" parec --device=hoparlor.monitor --format=s16le --rate=48000 --channels=1 >"$work/ses.raw" || true
	python3 -I - "$work/ses.raw" <<-'E'
		import array, math, sys
		data = open(sys.argv[1], 'rb').read()
		sound = array.array('h', data[:len(data) // 2 * 2])
		for start in range(0, len(sound) - 12000, 12000):
		    part = sound[start:start + 12000:8]
		    # Sesin perdesi boya göre değişir, bu yüzden geniş aranır.
		    if any(math.hypot(sum(s * math.cos(math.tau * hz * i / 6000) for i, s in enumerate(part)),
		                      sum(s * math.sin(math.tau * hz * i / 6000) for i, s in enumerate(part))) > 25000
		           for hz in range(140, 300, 8)):
		        print(start / 48000)
		        break
	E
}

setup
start_sound
ada_exe=${1:-$root/build/windows/CASTLECRIME/CASTLECRIME.exe}
bora_exe=${2:-$ada_exe}
# Ekran kartsız Vulkan gölgelendiricileri bu işlemciye göre derleyip saklar; başka bir makinede oyun onlarla çöker.
cpu=$(grep -m1 ^flags /proc/cpuinfo | sha256sum)
if [[ ${FIRST_RUN:-} || $cpu != "$(cat "$cache/cpu" 2>/dev/null)" ]]; then
	rm -rf "$cache"/*/.cache/mesa_shader_cache* "$cache"/*/prefix/drive_c/users/*/AppData/Roaming/Godot
	echo "$cpu" >"$cache/cpu"
fi
play ada "$ada_exe" $'mic=2\nvolumes={&"Music": 0.0, &"Effects": 0.0}' --host --name=Ada
until_log ada "Ada girdi" 180 && ok=0 || ok=1
check "Ada oda kurdu" $ok
# Ada üssü ilk kez çizerken donar; ilk açılış denemesinde Bora kapıyı tam o sırada çalar.
[[ ${FIRST_RUN:-} ]] || alive ada
play bora "$bora_exe" 'volumes={&"Master": 0.0}' --join=127.0.0.1 --name=Bora
until_log bora "Bora girdi" 240 && ok=0 || ok=1
check "Bora katıldı" $ok
if [[ $ok == 0 ]]; then
	alive bora
	alive ada
	snap ada oda
	snap bora oda
	# Bora arabanın sağında, değirmene bakarak doğar: şoför kapısı 70 derece solunda, 3,6 m ötede.
	# Fare bir seferde çok giderse pencereden çıkar.
	for _ in {1..4}; do press bora mousemove_relative -- -147 0; done
	# Oyun yavaş çizilirken yavaş da akar: kapıya varana kadar yürür. Ada yerinden kıpırdamaz; üste gün batımıdır,
	# yola çıkılınca ekranı kararır.
	dusk=$(light ada)
	for _ in {1..8}; do
		press bora keydown w sleep 3 keyup w
		snap bora kapi
		press bora keydown e sleep 5 keyup e
		(($(light ada) < dusk * 17 / 20)) && break
	done
	snap ada yol
	ok=1
	for _ in {1..30}; do
		for who in ada bora; do press "$who" key space; done # şatoya varış filmini geçer
		in_castle ada && in_castle bora && ok=0 && break
	done
	check "Bora arabanın kapısından ekibi yola çıkardı, şato açıldı" $ok
	alive bora
	snap ada sato
	snap bora sato
	[[ -n $(heard 6) ]] && ok=0 || ok=1
	check "Bora konuşunca Ada duyuyor" $ok
	for id in $(pactl list short source-outputs | cut -f1); do
		python3 -I -c "
import socket, time
s = socket.socket(socket.AF_UNIX); s.connect('$work/cli'); s.sendall(b'kill-source-output $id\n'); time.sleep(0.2)"
	done
	sleep 1.5 # yoldaki son hece bitsin
	# Oyun kopan mikrofonu kendi saatiyle üç saniye sonra yeniden açar; yavaş çizilirken o saat de yavaştır.
	for _ in {1..6}; do
		back=$(heard 10)
		[[ -n $back ]] && ok=0 && break || ok=1
	done
	check "Mikrofonu kopan Bora yeniden duyuluyor" $ok
	leave bora
	until_log ada "Bora çıktı" 20 && ok=0 || ok=1
	check "Bora odadan ayrıldı, Ada bunu gördü" $ok
	quits bora && ok=0 || ok=1
	check "Bora'nın oyunu kapandı" $ok
	leave ada
	alone ada && ok=0 || ok=1
	check "Ada odayı kapatıp menüden tek başına oyun açtı" $ok
	snap ada yalniz
	leave ada
	quits ada && ok=0 || ok=1
	check "Ada oyundan çıktı" $ok
fi
# Mikrofon kopunca Godot'nun ses sürücüsü, oyun onu yeniden açana kadar saniyede bin kez hata yazabiliyor; sayılmaz.
cat "$out"/*.log | grep -av '^$' | awk '
	held { if ($0 !~ /at: thread_func \(drivers\/wasapi\//) print held; held = "" }
	/^(SCRIPT |USER )?ERROR|page fault/ { held = $0 }
	END { if (held) print held }' | sort | uniq -c | grep . && ok=1 || ok=0
check "Günlüklerde hata yok" $ok
for who in ada bora; do
	echo "        ${who^} en çok $(grep -ao '[0-9.]* sn dondu' "$out/$who.log" | sort -rn | head -1)"
done
echo "Ekranlara bakmayı unutma: $out"
exit $failed
