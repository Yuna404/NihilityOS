{ writers }:

writers.writePython3Bin "steam-theme-lite" { } (builtins.readFile ../scripts/steam-theme-lite.py)
