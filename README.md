# Shararam Godot Client

Неофициальный учебный порт клиента Шарарама на **Godot 4**. В репозитории —
только код клиента, карты ресурсов и документация. Игровые ассеты, cookie,
профили и сессии сюда не входят.

> Файлы игры принадлежат правообладателю. Проект предназначен для личного и
> учебного изучения, не для публикации или коммерческого использования.

## Что внутри

```
godot_port/                  проект Godot 4
  scenes/                    Login, World, просмотрщик ассетов
  scripts/net/               AWMP + AMF0 поверх WSS
  scripts/core/              ResMap, Location, Avatar
  scripts/ui/                вход и мир
  data/                      карты ресурсов, тексты, демо-локации
  tools/                     служебные GDScript-пробы
render_location_assets.py    SWF -> PNG/SVG для локации и аватара
render_live.py               рендер по последним user://location.xml/profile.xml
svg_frame.py                 экспорт кадра SWF в SVG без фона FFDec
swf2godot.py                 сборка медиа и manifest.json
PORTING.md                   план портирования и архитектура
PROTOCOL.md                  карта серверных методов и AWMP
stats_final.md               статистика архива
docs/screenshots/            демо-скриншоты (профиль «Игрок»)
```

## Быстрый старт

1. Установи **Godot 4.7+**.
2. Импортируй папку `godot_port` через Project Manager.
3. Запусти проект: откроется экран входа.
4. Для живой игры положи свой cookie в `godot_port/data/cookie.txt`
   (файл в `.gitignore`, чужие cookie использовать нельзя).

Без ассетов мир отрисует только HUD и подписи: текстуры генерируются из
локального архива игры (см. ниже).

## Ассеты

Репозиторий не содержит SWF/PNG/MP3: полный набор занимает несколько ГБ.
Положи рядом с репозиторием архив игры:

```
files_all/rfl/fs/...        сырые SWF и картинки
tools/jre/                  Liberica JRE 21 (java.exe)
tools/ffdec/ffdec.jar       JPEXS FFDec
```

Затем из корня репозитория:

```powershell
# фон локации + объекты + аватар по сохранённым XML
python render_location_assets.py --avatar godot_port/data/profile_demo.xml `
  godot_port/data/location_sample.xml

# медиа из SWF в godot_port/assets
python swf2godot.py --all

# по последней живой сессии (Godot пишет user://location.xml и profile.xml)
python render_live.py
```

В мире есть кнопка **«Отрендерить ассеты»** — она запускает `render_live.py`
для текущей локации.

## Живой вход

Транспорт: `ServerAction` (cookie) → AWMP/WSS (`awmp.v1`) → `HELLO` →
`Connect.Success` → `_I/_DUI` → `_LG/_UDF`. После `<location>` клиент
отправляет `_LS` и `_P`, рисует фон, объекты и аватар.

Подробности — в `PROTOCOL.md` и `godot_port/README.md`.

## Скриншоты

| Площадь | Дремучий лес | Пляж |
|---|---|---|
| ![](docs/screenshots/square.png) | ![](docs/screenshots/forest.png) | ![](docs/screenshots/beach.png) |

Скриншоты сделаны офлайн с демо-профилем «Игрок» (без реальных аккаунтов).

## Статус

- ✅ живой вход и вход в локацию;
- ✅ фон, объекты, подписи, аватар из SVG-частей;
- ✅ кнопка рендера ассетов;
- ⏳ ходьба, клики по объектам, магазины, квесты.

## Лицензия

Код порта — учебный. Игровые ресурсы и товарные знаки принадлежат их
правообладателям; репозиторий их не распространяет.
