@echo off
rem Oyunu Steam'e yukler. Yanindaki "oyun" klasorunde Steam'li paketin ici durur.
rem Yazilar Turkce harfsizdir: eski Windows'larda bozuk cikmasin.
rem Sifreyi bu dosya gormez, onu Steam'in kendi programi (steamcmd) sorar.
setlocal
cd /d "%~dp0"

if not exist "oyun\CASTLECRIME.exe" (
	echo Yanda "oyun" klasoru yok ya da icinde CASTLECRIME.exe yok.
	goto kapat
)
if not exist "oyun\steam_api64.dll" (
	echo "oyun" klasorundeki paket Steam'li degil: steam_api64.dll yok.
	goto kapat
)

if not exist numara.txt (
	echo Oyunun Steam numarasi [App ID] Steamworks'te oyunun adinin yaninda yazar.
	set /p APP="Numara: "
)
if not exist numara.txt >numara.txt echo %APP%
set /p APP=<numara.txt
set DEPOT=0
set /a DEPOT=APP+1 2>nul
if %DEPOT% lss 11 (
	echo numara.txt icinde yalnizca sayi olmali. Sildim, yeniden dene.
	del numara.txt
	goto kapat
)

if not exist steamcmd\steamcmd.exe (
	echo Steam'in yukleme programi iniyor...
	mkdir steamcmd 2>nul
	curl -fsSL -o steamcmd\steamcmd.zip https://steamcdn-a.akamaihd.net/client/installer/steamcmd.zip
	tar -xf steamcmd\steamcmd.zip -C steamcmd
	rem Ilk acilista kendini gunceller ve 0'dan baska bir kodla kapanabilir; yukleme o kodu hata sanmasin.
	if exist steamcmd\steamcmd.exe steamcmd\steamcmd.exe +quit
)
if not exist steamcmd\steamcmd.exe (
	echo Inmedi. Internetine bakip yeniden dene.
	goto kapat
)

>yukleme.vdf (
	echo "AppBuild"
	echo {
	echo 	"AppID" "%APP%"
	echo 	"Desc" "CASTLECRIME %DATE%"
	echo 	"ContentRoot" "oyun"
	echo 	"BuildOutput" "gunluk"
	echo 	"Depots"
	echo 	{
	echo 		"%DEPOT%"
	echo 		{
	echo 			"FileMapping"
	echo 			{
	echo 				"LocalPath" "*"
	echo 				"DepotPath" "."
	echo 				"recursive" "1"
	echo 			}
	echo 		}
	echo 	}
	echo }
)

set /p HESAP="Steam kullanici adin: "
echo Sifreni simdi Steam'in programi soracak. Yazarken ekranda gorunmez.
steamcmd\steamcmd.exe +login %HESAP% +run_app_build "%CD%\yukleme.vdf" +quit
if errorlevel 1 (
	echo.
	echo Yuklenmedi. Yukaridaki son satirlarda nedeni yazar, ayrintisi "gunluk" klasorunde.
	goto kapat
)
echo.
echo Yuklendi. Simdi acilan sayfada yeni surumu "default" dalina ver.
start https://partner.steamgames.com/apps/builds/%APP%

:kapat
echo.
pause
