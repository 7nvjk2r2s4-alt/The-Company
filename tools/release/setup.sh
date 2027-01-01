#!/bin/bash
# A fresh Linux machine: gets Godot 4.8 and the three export templates, checks them, and imports the project.
# Everything lands in ~/godot. About 1.4 GB to download, and most of it is thrown away again.
set -e
cd "$(dirname "$0")/../.."; here=$PWD; at=$HOME/godot; from=https://github.com/godotengine/godot-builds/releases/download/4.8-stable
mkdir -p "$at" && cd "$at"
[ -x godot ] || { curl -fsSLO $from/SHA512-SUMS.txt
	curl -fsSLO $from/Godot_v4.8-stable_linux.x86_64.zip & curl -fsSLO $from/Godot_v4.8-stable_export_templates.tpz & wait
	sha512sum -c --ignore-missing SHA512-SUMS.txt
	unzip -qo Godot_v4.8-stable_linux.x86_64.zip && mv Godot_v4.8-stable_linux.x86_64 godot; }
to=$HOME/.local/share/godot/export_templates/4.8.stable
[ -f "$to/web_nothreads_release.zip" ] || { mkdir -p "$to"
	unzip -qoj Godot_v4.8-stable_export_templates.tpz templates/{version.txt,macos.zip,windows_release_x86_64.exe,web_nothreads_release.zip,web_nothreads_debug.zip} -d "$to"
	rm Godot_v4.8-stable_export_templates.tpz; }
cd "$here" && "$at/godot" --headless --path . --import > /dev/null 2>&1; echo "Ready: $at/godot"
