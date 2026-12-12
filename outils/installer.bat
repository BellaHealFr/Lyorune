@echo off
rem Copie Lyorune dans le dossier AddOns de WoW Forever. Tapez /reload en jeu ensuite (dossier neuf : relancez le jeu).
set "SRC=%~dp0.."
set "ADDONS=D:\Program Files\World of Warcraft\_forever_\Interface\AddOns"
set "DST=%ADDONS%\Lyorune"
if not exist "%DST%\Locales" mkdir "%DST%\Locales"
if not exist "%DST%\Media" mkdir "%DST%\Media"
del /q "%DST%\*.lua" "%DST%\*.xml" "%DST%\*.toc" "%DST%\Locales\*.lua" "%DST%\Media\*.tga" 2>nul
copy /y "%SRC%\*.lua" "%DST%\" >nul
copy /y "%SRC%\*.xml" "%DST%\" >nul
copy /y "%SRC%\Locales\*.lua" "%DST%\Locales\" >nul
copy /y "%SRC%\Media\*.tga" "%DST%\Media\" >nul
copy /y "%SRC%\Lyorune.toc" "%DST%\" >nul
rem Les options : un second dossier, charge par le jeu a la premiere ouverture
set "OPT=%ADDONS%\Lyorune_Options"
if not exist "%OPT%" mkdir "%OPT%"
del /q "%OPT%\*.lua" "%OPT%\*.toc" 2>nul
copy /y "%SRC%\Lyorune_Options\*.*" "%OPT%\" >nul
echo Lyorune installe dans %DST%
pause
