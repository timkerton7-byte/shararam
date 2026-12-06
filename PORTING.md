# Перенос Шарарама на Godot 4 — рабочий план

Этот документ описывает, что уже сохранено, как устроен оригинальный клиент
и как мы поэтапно переносим его на Godot 4.

> Файлы принадлежат правообладателю (Шарарам / Смешарики). Используй их для
> личных/учебных целей и не публикуй как свои.

---

## 1. Что уже сохранено (архив)

| Путь | Что это |
|------|---------|
| `files_all/rfl/fs/` | сырые файлы игры (SWF + PNG/JPG), ~59 000 путей из карты ресурсов |
| `resmap.swf` | карта ресурсов (`rfl/fs/3p/897j5lf4e0j.swf`), 31 889 строк, ~59 000 путей |
| `decompiled/` | декомпилированный ActionScript (AS2) из SWF с байткодом |
| `extracted_all/` | битмапы и звуки, вытащенные из SWF напрямую |
| `godot_port/` | каркас проекта Godot 4 + просмотрщик ассетов |
| `items_wiki.csv/json/md` | база предметов с вики (8 506 предметов: название, тип, цена) |
| `swf_index.csv` | индекс всех SWF: размер, наличие DoAction/DoABC, число картинок/звуков |
| `server_data/` *(см. ниже)* | снятые с сервера XML (инициализация пользователя) |

## 2. Как устроен оригинальный клиент

- **Язык:** ActionScript 2 (Flash 8-эпоха). Признаки: `__Packages`, `_global`,
  `ASSetPropFlags`, `addProperty`, `MovieClip`, `prototype`.
- **Точка входа:** `rfl/base_ruffle.swf` (запускается через Ruffle).
- **Карта ресурсов:** `897j5lf4e0j.swf` хранит соответствие «ресурсный id → путь».
  В клиенте включён `useHashInName`, поэтому имена файлов хешированные
  (`files_all/rfl/fs/3h/lyh3acrc068.png`).
- **Модули:** `modules.*`, экраны каталога `/flash/Catalogs/Smeshmag`,
  `/flash/Catalogs/DomMod`, `/flash/Catalogs/House`, `/flash/Catalogs/Clubs`,
  `/flash/Catalogs/MagicShop` и т.д.
- **Сеть:** RTMP поверх WebSocket `wss://rtsx.shararam.ru:3087/`.
  - при старте сервер отдаёт большой XML (~73 КБ) с профилем, инвентарём,
    квестами, питомцами, `object_groups` и т.п.;
  - вызовы идут через `FMSApi` (AMF-подобный формат, 12-байтный заголовок кадра);
  - ключевые методы: `GetCatalogInfo` (`_GCI`), `BuyGood`, `_UUG`, `_GPI`,
    `_UFG`, `_GUG`, `GetUserUnlocks`, `GetUserPetInventory` и др.
  - **серверная часть в файлах отсутствует** — её нужно либо проксировать к
    живому RTMP, либо писать заново.
- **Полная карта вызовов:** `fms_api.json` и `PROTOCOL.md` — 210 методов,
  извлечённых из `server/FMSApi.as`. Формат вызова клиента:
  `nc.call("$", cb, code, calledUserId, calledRoomId, args, cbUID)`.
  Сервер пушит методы `_GCI`, `_C`, `_P`, `_S`, `_NN*` и т.д.
  Точка входа соединения — `server/RTMPConnectionHandler.as`:
  `nc.connect(fms_server, UserId, ServerId, ticketId, hwId)`.

## 3. Что извлекаем и как

1. `classify_swfs.py` — индекс SWF и признак кода.
2. `decompile_all.py` — FFDec экспортирует `script` (AS2) в `decompiled/`.
3. `extract_swf_assets.py` — битмапы/звуки/бинарники в `extracted_all/`.
4. Для векторной графики (её нет в битмапах) — FFDec `-export shape`/`sprite`
   в SVG/PNG (см. раздел 5).
5. `swf2godot.py` — складывает картинки/звуки в `godot_port/assets/` и строит
   `manifest.json`.

## 4. Целевая архитектура Godot 4

```
godot_port/
  project.godot
  scenes/
    Login.tscn             # живой вход (готов)
    Main.tscn              # просмотрщик ассетов (готов)
    Boot.tscn              # загрузка конфига/ресурсов (TODO)
    World.tscn             # локация + объекты + аватар (готов)
  scripts/
    main.gd                # UI просмотрщика (готов)
    ui/Login.gd            # экран входа + лог (готов)
    ui/World.gd            # отрисовка мира, HUD, скриншоты (готов)
    core/Location.gd       # разбор XML локации и user_avatar (готов)
    core/Avatar.gd         # сборка аватара из SVG-частей (готов)
    net/Net.gd             # ServerAction + AWMP/WSS (готов)
    net/Awmp.gd            # кодек кадров AWMP (готов)
    net/Amf0.gd            # AMF0-кодек (готов)
    core/ResMap.gd         # карта ресурсов id→путь, SVG/PNG (готов)
    core/Store.gd          # инвентарь/магазин (TODO)
  assets/
    textures/              # сгенерировано swf2godot.py
    audio/                 # сгенерировано swf2godot.py
    manifest.json          # сгенерировано swf2godot.py
```

Соответствие понятий:

| Flash/AS2 | Godot 4 |
|-----------|---------|
| `MovieClip` | `Node2D` / `AnimatedSprite2D` |
| `Sprite` / `BitmapData` | `Sprite2D` / `Texture2D` |
| `TextField` | `Label` / `RichTextLabel` |
| `Button` | `Button` / `TextureButton` |
| `SharedObject` | `ConfigFile` / JSON в `user://` |
| `NetConnection/NetStream` | `WebSocketPeer` (см. `Net.gd`) |
| `addEventListener` | сигналы Godot |

## 5. Векторная графика

Многие UI-элементы и персонажи — вектор (`DefineShape`), а не битмапы.
Их лучше вытащить через FFDec:

```powershell
# один SWF: скрипты + картинки + фигуры + звуки + шрифты
python -c "import json;print(json.load(open('tools/tools_paths.json'))['java'])"  # путь к java
# затем, например:
& "<java>" -jar tools\ffdec\ffdec.jar -export shape -onerror ignore out_shapes files_all\rfl\fs\3p\897j5lf4e0j.swf
```

Godot импортирует SVG «из коробки». Для сложных спрайтов можно
экспортировать `sprite` (FFDec отрендерит кадры в PNG).

Практический конвейер (используется в `World.tscn`):

- фон локации — `frame:png` (774×495, закрывает экран);
- объекты и части аватара — `frame:svg`, из которого удалён служебный
  прямоугольник фона FFDec. Прозрачность сохраняется, а `ResMap.texture()`
  растрирует SVG через `Image.load_svg_from_string` без импорта редактора;
- за один проход: `python render_location_assets.py --avatar profile.xml location.xml`
  или `python render_live.py` (берёт `user://location.xml`/`profile.xml`).

## 6. Дорожная карта

- **Фаза 0 — архив.** ✅ Скачаны все доступные SWF/PNG, карта ресурсов, XML сессии.
- **Фаза 1 — исходники и ассеты.** 🔄 Декомпиляция AS2 + экспорт битмапов/звуков.
- **Фаза 2 — Godot-каркас.** ✅ Проект, просмотрщик ассетов, манифест.
- **Фаза 3 — мир и аватар.** ✅ Локация из `<location>`: фон, объекты по X/Y,
  подписи из `<hint TextId>`, невидимые хотспоты пропускаются; аватар
  собирается из `user_avatar` по `LayerID`, SVG рендерится с расширенным
  `viewBox` и красится в цвет пользователя. Мир обрезается по 800×480.
  Дальше — ходьба и клики по объектам.
- **Фаза 4 — UI.** Верхняя панель, чат, инвентарь, магазин (данные из
  `items_wiki` и/или повторные `_GCI`).
- **Фаза 5 — сеть.** ✅ Живой вход: ServerAction (cookie) → AWMP/WSS
  (`awmp.v1`) → HELLO → `Connect.Success` → `_I/_DUI` → `_LG/_UDF`, ping `_NSF`.
  После `<location>` отправляются `_LS` (LOAD и `X$server$location$0`) и `_P`.
  Проверено windowed в Godot 4.7.2: Login → World со скриншотом живой локации.
  Дальше — события мира (`_KS` и др.).
- **Фаза 6 — контент.** Мини-игры, квесты, питомцы, клубы.

## 7. Ограничения и честные ожидания

- Полный автоматический «порт» Flash-игры невозможен: логика на AS2
  переписывается вручную на GDScript.
- Серверная логика не в клиенте; без живого сервера нужен свой бэкенд.
- Часть путей из карты ресурсов может не существовать (сервер отдаёт 404/HTML);
  мы сохраняем всё, что реально доступно.
- Векторные ассеты требуют отдельного экспорта через FFDec (`shape`/`sprite`).

## 8. Полезные команды

```powershell
python classify_swfs.py                 # индекс SWF
python decompile_all.py --formats script --workers 4   # AS2 -> decompiled/
python decompile_all.py --formats script,image,sound,shape,font --limit 50
python extract_swf_assets.py files_all extracted_all 12
python swf2godot.py                     # собрать assets/ + manifest.json
python redownload_remaining.py          # добрать битые SWF
```
