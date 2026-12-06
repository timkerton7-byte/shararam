# Godot 4 проект «Shararam Port»

Открой папку `godot_port` через **Project Manager → Import**.

## Структура

- `scenes/Login.tscn` — экран живого входа (запускается по умолчанию).
- `scripts/ui/Login.gd` — статус, лог, автовход в headless.
- `scenes/World.tscn` — мир: фон локации, объекты, аватар, HUD, лог.
- `scripts/ui/World.gd` — отрисовка `<location>`, вход в сцену (`_LS`, `_P`).
- `scripts/core/Location.gd` — разбор XML локации и `user_avatar`.
- `scripts/core/Avatar.gd` — сборка аватара из SVG-частей по `LayerID`.
- `scenes/Main.tscn` — просмотрщик извлечённых ассетов.
- `scripts/main.gd` — логика просмотрщика, читает `assets/manifest.json`.
- `scripts/net/Net.gd` — живой транспорт: ServerAction + AWMP/WSS (autoload `Net`).
- `scripts/net/Awmp.gd` — кодек кадров AWMP (varint/TLV/HELLO/вызовы).
- `scripts/net/Amf0.gd` — AMF0-кодек (`EcmaArray`, даты, XML).
- `scripts/core/ResMap.gd` — карта ресурсов, русские тексты, текстуры (autoload `ResMap`).
- `data/` — таблицы из карты ресурсов:
  - `resmap_mr.json` — `id → {Url, TId, V}` (58 521);
  - `resmap_tr.json` — `id → русский текст` (33 174);
  - `resmap_ro.json`, `resmap_pc.json` — комнаты/окна;
  - `items_wiki.json` — 8 506 предметов;
  - `location_sample.xml`, `location_18.xml`, `location_8.xml` — снимки локаций;
  - `profile_demo.xml` — демо-профиль «Игрок» для скриншотов;
  - `cookie.txt` — свой cookie живой сессии (в `.gitignore`).
- `assets/` — картинки/звуки и `manifest.json` (создаёт `swf2godot.py`);
  в репозиторий не входят из-за размера.
- `tools/` — служебные GDScript-пробы (`probe_loc.gd`, `probe_labels.gd`,
  `probe_svg.gd`, `probe_svg_expand.gd`).

## Быстрый старт

1. Из корня `shararam-assets`:
   ```powershell
   python swf2godot.py --all
   ```
2. Открой проект в Godot 4 и нажми **F5** — экран входа.
3. Кнопка **«Войти»** поднимает живое соединение с Шарарамом.
   После ответа `_LG` открывается `World.tscn` с реальной локацией.
   Галерея ассетов — сцена `scenes/Main.tscn`.

## Мир и ассеты локаций

Сервер отдаёт XML `<location>` с фоном (`MediaResourceID`) и объектами
(`x`, `y`, `MediaResourceID`, `<hint TextId=...>`, `<default MRId=...>`).
`World.gd` рисует их в системе координат 800×480.

Ассеты готовятся Python-скриптами из корня:

```powershell
# фон локации -> PNG; объекты и аватар -> прозрачный SVG
python render_location_assets.py --avatar godot_port/data/profile_demo.xml `
  godot_port/data/location_sample.xml

# то же по последней живой сессии (Godot сохраняет user://location.xml и profile.xml)
python render_live.py
```

В самом мире есть кнопка **«Отрендерить ассеты»**: она запускает
`render_live.py` для последней живой локации и сразу перерисовывает сцену.
Во время рендера окно подвисает (Python вызывается синхронно); статус
пишется в лог. Для авто-проверки без клика: `SHARARAM_RENDER_ASSETS=1`.

`render_location_assets.py`:

- фоны (`location MediaResourceID` и `LocationMRId`) экспортирует в PNG
  (`frame:png`) — они закрывают весь экран;
- объекты и части аватара — в SVG (`frame:svg`), при этом удаляется
  служебный прямоугольник фона FFDec, поэтому спрайты прозрачные;
- результат кладётся по пути `assets/textures/rfl/fs/<Url без .swf>`.

`ResMap.texture()` предпочитает `.svg`, затем `.png`, и умеет растрировать
SVG через `Image.load_svg_from_string` (импорт редактора не нужен).
Невидимые белые хотспоты (`ResMap.is_blank`) не рисуются.

Аватар собирается из `<user_avatar>`: части растеризуются в 4×, части тела
красятся в `Color` пользователя, слои складываются по `LayerID`, результат
обрезается по содержимому и ставится ногами в точку игрока. Кадр части —
50×50, но содержимое выходит за рамку, поэтому SVG рендерится с расширенным
`viewBox` (`-100 -100 250 250`), иначе аватар обрезается.

Мир (`_world`) — это `Control` с `clip_contents`: спрайты объектов с
отрицательными координатами не вылезают в HUD.

## Cookie

Источники по приоритету:

1. переменная окружения `SHARARAM_COOKIE` (готовая строка `a=b; c=d`);
2. `user://cookie.txt`;
3. `res://data/cookie.txt`.

Нужны как минимум `SessionId`, `LoginCookieKey`, `_shtm` с `shararam.ru`.
При `NotAuthenticated` cookie протухли — обнови их из браузера
(`extract_ff_cookies.py` → `live_cookies.txt` → `godot_port/data/cookie.txt`).

## API в GDScript

```gdscript
ResMap.url(12345)              # "3h/abc.png"
ResMap.text(21821)             # "Я помог Лосяшу!"
ResMap.texture(12345)          # Texture2D или null (SVG/PNG)
ResMap.texture_path(12345)     # "res://assets/textures/..."
ResMap.is_blank(12345)         # невидимый хотспот?
ResMap.find_items("шапка")     # предметы с вики

Location.parse(xml)            # {attrs, objects[], default_mr}
Location.parse_avatar(xml)     # части аватара по LayerID
Avatar.compose(profile_xml)    # {texture, size, parts}

Net.login()                    # ServerAction -> WSS -> HELLO -> _I -> _LG
Net.fms("_I")                  # аналог FMSApi.$_
Net.call_method("_LG", [uid])  # прямой вызов
Net.request_init()             # _I (GetUserInitData)
Net.request_location()         # _LG (GetLocation)
Net.request_ping()             # _NSF (Ping)
Net.is_open()
```

Сигналы:

```gdscript
Net.login_state.connect(func(t): print(t))
Net.session_ready.connect(func(user, servers): print(user.UserId))
Net.connect_result.connect(func(code, info): print(code))
Net.event_received.connect(func(name, values): print(name, values))
Net.call_result.connect(func(id, values): print(id, values))
Net.closed.connect(func(code, reason): print(code, reason))
Net.failed.connect(func(text): print("ERR", text))
```

## Headless-проверка

```powershell
$env:SHARARAM_COOKIE = (Get-Content godot_port\data\cookie.txt -Raw)
.\tools\godot\Godot_v4.7.2-stable_win64_console.exe --headless --path godot_port
```

Успех в логе:

```
Connect: NetConnection.Connect.Success
_DUI: ключей 13, WeekId=..., Score=...
_UDF: LocationId=... X=... Y=...
=== УСПЕХ: connect + _DUI + _UDF ===
Локация: Площадь у Больнички (ID 19), объектов 10
Профиль: Игрок, уровень 1
```

`SHARARAM_HOLD=1` оставляет соединение открытым после входа (проверка ping
`_NSF` каждые 25 с). Кадры пишутся в `user://awmp_frames.jsonl`.
После ответов `_I` и `_LG` XML дублируется в `user://profile.xml` и
`user://location.xml` — их удобно забирать для `render_live.py`.

## Скриншоты

Офлайн, без сети (берёт сохранённые XML):

```powershell
$env:SHARARAM_LOCATION_FILE = 'res://data/location_sample.xml'
$env:SHARARAM_PROFILE_FILE  = 'res://data/profile_demo.xml'
$env:SHARARAM_SCREENSHOT = '1'
$env:SHARARAM_SCREENSHOT_QUIT = '1'
.\tools\godot\Godot_v4.7.2-stable_win64_console.exe --path godot_port `
  res://scenes/World.tscn --resolution 1280x720
```

(Путь к Godot подставь свой; в репозитории бинарников нет.)

Живой вход со скриншотом: те же `SHARARAM_SCREENSHOT*`, но без
`SHARARAM_LOCATION_FILE` — запускается `Login.tscn`, после `_LG`
откроется мир и сохранится `user://world.png`.

Готовые демо-скриншоты лежат в `../docs/screenshots/`:

- `square.png` — локация 19 «Площадь у Больнички»;
- `forest.png` — локация 18 «Дремучий лес»;
- `beach.png` — локация 8 «Пляж лазурный».

## Дальше

Смотри `../PORTING.md` (архитектура и дорожная карта) и `../PROTOCOL.md`
(карта серверных методов FMS + раздел AWMP).
