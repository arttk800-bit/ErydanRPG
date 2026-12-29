# Eirdan • Ворон 0.44.0

Исходники продолжают архив 0.43. Для сборки из Git нужны два исходных файла из Библиотеки проекта. В полном архиве 0.44 ресурсы уже лежат на месте.

```sh
python3 tools/restore_assets.py /path/Eirdan-Voron-Godot-0.43.zip /path/horse.glb
godot --headless --import
godot --headless --export-release Android ../unsigned.apk
```

Godot 4.8 stable, GL Compatibility, ARM64. Для установки выровнять APK через zipalign и подписать прежним ключом проекта через apksigner. Ключ не хранится в репозитории.

Управление, изменения и лицензия модели — Characters.txt. Авторы лесных ассетов — wood/Credits.txt.
