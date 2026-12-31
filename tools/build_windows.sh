#!/usr/bin/env bash
# Windows paketini üretir ve açılıp açılmadığını dener. Linux'ta ve Windows'ta (Git Bash) çalışır.
#   tools/build_windows.sh                                 ana sahne
#   tools/build_windows.sh res://net/demo/net_demo.tscn    seçilen sahneyle deneme paketi
#   STEAM=eklenti.zip STEAM_APP_ID=123 tools/build_windows.sh   Steam'e yüklenen paket (tools/README.md)
# Sonuç build/ klasöründedir ve depoya girmez. Pakete yalnızca commit edilmiş dosyalar girer.
set -euo pipefail

VERSION=4.8
URL="https://github.com/godotengine/godot/releases/download/$VERSION-stable"

root=$(cd "$(dirname "$0")/.." && pwd)
cache="${XDG_CACHE_HOME:-$HOME/.cache}/castlecrime"
case "$(uname -s)" in
	Linux)
		editor="Godot_v$VERSION-stable_linux.x86_64"
		editor_zip="$editor.zip"
		editor_sha=3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bba1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b
		templates="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/$VERSION.stable"
		;;
	MINGW*|MSYS*)
		editor="Godot_v$VERSION-stable_win64_console.exe"
		editor_zip="Godot_v$VERSION-stable_win64.exe.zip"
		editor_sha=77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a
		templates="$(cygpath "$APPDATA")/Godot/export_templates/$VERSION.stable"
		;;
	*) echo "Bu betik Linux'ta veya Windows'ta çalışır." >&2; exit 1 ;;
esac
templates_sha=1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed497fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307
# GodotSteam GDExtension 4.24. Yayıncı özet vermiyor; bu, Godot Asset Library'den inen dosyanınki.
steam_sha=d21d7b7a85afedf3cc3294d27bdaf0748c1e70c50f443de4926dc5af04679d8c

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# download <dosya adı> <sha512>: $work altına indirir ve doğrular.
download() {
	echo "$1 indiriliyor..."
	curl -fsSL --retry 3 -o "$work/$1" "$URL/$1"
	echo "$2 *$work/$1" | sha512sum -c --quiet
}

# unpack <zip dosyası> <hedef klasör> [içindeki klasör/dosya]: Git Bash'te unzip yoktur, Windows'un kendi tar'ı zip açar.
unpack() {
	mkdir -p "$2"
	if command -v unzip >/dev/null; then
		unzip -qoj "$1" ${3:+"$3"} -d "$2"
	else
		"$SYSTEMROOT/System32/tar.exe" -xf "$(cygpath -w "$1")" -C "$(cygpath -w "$2")" ${3:+--strip-components 1 "$3"}
	fi
}

godot=${GODOT:-$cache/$editor}
if [[ ! -x "$godot" ]]; then
	download "$editor_zip" "$editor_sha"
	unpack "$work/$editor_zip" "$cache"
fi
# Şablon paketi 1,3 GB'tır; yalnızca gereken dosya saklanır.
if [[ ! -f "$templates/windows_release_x86_64.exe" ]]; then
	download "Godot_v$VERSION-stable_export_templates.tpz" "$templates_sha"
	unpack "$work/Godot_v$VERSION-stable_export_templates.tpz" "$templates" templates/windows_release_x86_64.exe
fi

# Godot'nun hataları çıkış kodunu her zaman değiştirmez, bu yüzden çıktıya da bakılır.
allowed='^$'
# checked <ne yapılıyor> <kayıt dosyası> <komut...>
checked() {
	local what=$1 log=$2 code=0
	shift 2
	"$@" >>"$log" 2>&1 || code=$?
	if [[ $code != 0 ]] || grep -E '^(SCRIPT |USER )?ERROR:' "$log" | grep -qvE "$allowed"; then
		cat "$log"
		echo "HATA: $what (çıkış kodu $code)" >&2
		exit 1
	fi
}

# Temiz kopya: çalışma klasöründeki yarım işler pakete karışmaz.
project="$work/project"
mkdir "$project"
git -C "$root" archive HEAD | tar -x -C "$project"
main_scene=$(sed -n 's/^run\/main_scene="\(.*\)"/\1/p' "$project/project.godot")
scene=${1:-$main_scene}
version="$(git -C "$root" log -1 --format=%cd --date=format:%Y.%m.%d)-$(git -C "$root" rev-parse --short=7 HEAD)"
sed -i -e '/^run\/main_scene=/d' -e '/^config\/version=/d' \
	-e "s|^\[application\]|&\n\nrun/main_scene=\"$scene\"\nconfig/version=\"$version\"${STEAM_APP_ID:+\nconfig/steam_app_id=$STEAM_APP_ID}|" "$project/project.godot"
# Windows'un dosya özelliklerinde gösterdiği sürüm yalnızca sayı kabul eder.
printf 'application/%s_version="%s.0"\n' file "${version%-*}" product "${version%-*}" >>"$project/export_presets.cfg"
echo "Sürüm $version, sahne $scene${STEAM:+, Steam ile}${STEAM_APP_ID:+, uygulama $STEAM_APP_ID}"

out="$root/build/windows"
exe="$out/CASTLECRIME/CASTLECRIME.exe"
rm -rf "$out"
mkdir -p "$out/CASTLECRIME"

# Eklenti yalnızca bu geçici kopyaya girer: içindeki steam_api64.dll Valve'ındır, depoya konamaz.
if [[ ${STEAM:-} ]]; then
	echo "$steam_sha *$STEAM" | sha256sum -c --quiet
	unpack "$STEAM" "$work/steam"
	mkdir -p "$project/addons/godotsteam/win64"
	for file in godotsteam.gdextension win64/libgodotsteam.windows.template_{debug,release}.x86_64.dll win64/steam_api64.dll; do
		find "$work/steam" -name "${file##*/}" -exec cp {} "$project/addons/godotsteam/$file" \;
	done
	find "$work/steam" -name license.md -exec cp {} "$out/CASTLECRIME/GodotSteam-license.txt" \;
	# Linux'taki editör Windows'un kitaplığını açamaz ve bunu hata diye yazar; oyun eklentisiz de çalışır.
	allowed+='|^ERROR: .*(dynamic library|loading extension).*godotsteam'
fi
checked "proje içe aktarılamadı" "$work/import.log" "$godot" --headless --path "$project" --import
checked "paket üretilemedi" "$work/export.log" "$godot" --headless --path "$project" --export-release Windows "$exe"

# Paketi görüntüsüz açar, oda kurup şatoyu yükletir; hata yazarsa paket geçmez.
# Kayıt klasörü geçicidir, bu bilgisayardaki oyun kaydına dokunulmaz.
# Linux'ta .exe çalışmaz; içindeki oyun dosyaları editörle açılır.
if [[ "$(uname -s)" == Linux ]]; then
	run=(env XDG_DATA_HOME="$work/data" "$godot" --main-pack "$exe")
else
	run=(env APPDATA="$(cygpath -w "$work/data")" "$exe")
fi
mkdir "$work/data"
touch "$work/run.log"
# --quit-after oyunu birden kapatır; o an çalan sesler bırakılamadan kalır. Oyuncu böyle kapatmaz.
allowed+='|^ERROR: [0-9]+ resources still in use at exit'
checked "paket hatasız açılmadı" "$work/stdout.log" timeout 120 "${run[@]}" --headless --quit-after 600 --log-file "$work/run.log" -- --host
checked "paket hatasız açılmadı" "$work/run.log" true
if ! grep -q "^Godot Engine v$VERSION" "$work/run.log"; then
	echo "HATA: paket hiç çalışmadı" >&2
	exit 1
fi

# Oyuncunun okuyacağı not iki dilde.
cp "$root/tools/OKUBENI.txt" "$root/tools/README.txt" "$out/CASTLECRIME/"
zip="CASTLECRIME-windows${STEAM:+-steam}-$version.zip"
cd "$out"
if command -v zip >/dev/null; then
	zip -qr "$zip" CASTLECRIME
else
	"$SYSTEMROOT/System32/tar.exe" -a -cf "$zip" CASTLECRIME
fi
echo "Hazır: build/windows/$zip ($(du -m "$zip" | cut -f1) MB)"
