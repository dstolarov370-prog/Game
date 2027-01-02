# Водитель и материалы «Тихих дорог»

Модель водителя собрана для Linefall. Две кисти, предплечья и плечи деформируются непрерывно. Для каждого пальца заданы три звена и собственная задержка разгибания. При перехвате усилие передаётся от одной кисти к другой. Запястье следует за ободом, положение локтя зависит от расстояния до плеча. За управление автомобилем по-прежнему отвечает физика Linefall.

## Материалы и авторы

- Анатомическая сетка, морфы, веса скелета, волосы short01, ресницы eyelashes01, глаза high-poly и кожа лица middleage_caucasian_male взяты из [MakeHuman](https://github.com/makehumancommunity/makehuman) и [набора системных ресурсов](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html). Лицензия на данные [CC0](https://creativecommons.org/publicdomain/zero/1.0/).
- Для кожи рук и карт рельефа использован Aksel от Mindfront из [Skins 02](https://static.makehumancommunity.org/assets/assetpacks/skins02.html), для бровей — [Mindfront 09](https://static.makehumancommunity.org/assets/assetpacks/eyebrows01.html). Для ногтевых пластин использована маска MPFB2. Данные распространяются на условиях CC0.
- Хлопок [Cotton Jersey](https://polyhaven.com/a/cotton_jersey) снял colormass, обработал Rico Cilliers. Деним [Denim Fabric](https://polyhaven.com/a/denim_fabric) и кожу [Brown Leather](https://polyhaven.com/a/brown_leather) подготовил Rob Tuytel. Источник — Poly Haven, [CC0](https://polyhaven.com/license).
- Цветовая карта рук в игре имеет разрешение 4096×4096. Она собрана по выделенным областям карты Aksel 2048×2048 с добавлением микрорельефа, волосков, прожилок и контуров ногтей. Карта рельефа и блеска имеет разрешение 2048×2048. Майка, джинсы и кожа обуви и ремня используют по две карты 2048×2048. В каналах RG второй карты хранится нормаль, в B — параметр отражения. Для материала рук он означает блеск, для тканей — шероховатость.

## Дорога и интерфейс

- Высоты колеи и текстура `clay_relief.png` генерируются для сети дорог Мещёры. Для щебня используются карты камня и глины. Вода и мокрая почва меняют отражение и шероховатость материалов. Эти карты не требуют внешних загрузок.
- Для кириллицы в меню используется [Roboto Condensed](https://github.com/google/fonts/tree/main/ofl/robotocondensed). Условия SIL Open Font License 1.1 находятся в `RobotoCondensed-OFL.txt`, в проекте файл лежит в `art/fonts`.
- Контурные SVG и два звука клавиш созданы для меню Linefall. Встроенный синтезатор эффектов и обе записи переключателей отделены от трёх музыкальных файлов радио.

## Пересборка

Готовые файлы в `art/geometry` и `art/finish` загружаются без Python и сети. Для изменения посадки используйте `driver.json` и `reach.json`. Контрольный ракурс задаётся переменной `ROAD_SHOTS` для `tools/checks/driver_views.gd`. В ней после имени кадра идут угол руля в радианах и семь чисел через запятую — положение камеры, цель относительно руля и поле зрения.

Для полной пересборки нужны Python с NumPy, SciPy и Pillow и отдельная папка материалов. В неё поместите `makehuman` из ревизии `a8bc2d54ff0ac92e78ff71431b1023eda42bf482` и `mpfb2` из ревизии `30c159e4632ce72a6c0c6ec9650987cf432608cc`. Сохраните структуру папок `hair`, `eyelashes`, `eyes` и `eyebrows` из наборов. Положите рядом три PNG Aksel_Skin, middleage_lightskinned_male_diffuse.png и JPG 2k Diffuse, nor_gl, Rough трёх тканей с именами вида `cotton_jersey_Diffuse_2k.jpg`.

```sh
python tools/world/garment_maps.py "$ASSETS"
python tools/world/portrait.py "$ASSETS"
python tools/world/motorist.py "$ASSETS/makehuman"
godot --headless --import
```
