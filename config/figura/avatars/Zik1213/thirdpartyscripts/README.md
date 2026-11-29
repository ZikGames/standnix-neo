# DreamWork → Figura

Порт части стандартной библиотеки [DreamWork](https://github.com/Pika-Software/dreamwork) (GPL-3.0)
для мода Figura (Lua 5.2, песочница). Модули в `thirdpartyscripts/dreamwork/std/` — **оригинальные файлы без правок**.
Файл `thirdpartyscripts/dreamwork.lua` — фасад, который воссоздаёт нужную им среду `dreamwork.std` на чистом Lua 5.2
(без FFI, `setfenv`, GMod API).

## Установка
Файлы лежат в `thirdpartyscripts/` (`dreamwork.lua` и папка `dreamwork/`). Подключение:

```lua
local dreamwork = require("thirdpartyscripts.dreamwork")
local std = dreamwork.std
```
Если кладёшь в другую папку, `require` по имени вида `"папка.dreamwork"` — пути модулей считаются от имени,
с которым подключён `dreamwork.lua`.

## Что входит
`std.class` (классы/наследование), `Queue`, `Stack`, `Node`, `Mixin`, `Event`, `Emitter`, `Hook`,
`Version` (semver), `json` (encode/decode), `color` (RGB/HSL/HSV/hex...), плюс `null`, `ascii`, `bit`, `utf8.encode`.

## Что не портировано / отличается
- `Future` и всё асинхронное: класс-заглушка, при создании бросает ошибку (`Event:await` и т.п. не работают).
- «Приватные» классы (`class.base(name, true)`): в GMod это userdata, здесь обычные таблицы.
- `Number`/`Boolean`/`String` — инертные маркеры: в Figura нельзя патчить метаданные примитивов.
- `exceptions` / `sandbox` — минимальные заглушки; ошибки обработчиков выводятся через `print`.
- Остальные ~55% DreamWork (загрузчик, пакеты, VFS, net, движок GMod) не переносятся.

## Проверено / не проверено
- **Проверено:** `tests/run.py` (нужен `pip install lupa`) гоняет 28 проверок на настоящем Lua 5.2 — все проходят.
- **Не проверено:** запуск внутри самого Figura. Не подтверждено, что там доступны `bit32`, `getmetatable`
  для таблиц и `require` с точками в пути (есть запасной вариант для `bit32`).

## dimension_gate.lua
Прячет модель вне ванильных измерений. В `script.lua` подключён к `models.model` (`model.bbmodel`):
показывается только в `minecraft:*`, в измерениях других модов (`soulbound:`, `turnbattle:` и т.д.) скрывается.
Итоговая видимость = переключатель в action wheel И допустимое измерение. `debug = true` печатает
реальные id измерений в чат (выключи, когда узнаешь их). Использует `world.getDimension()`.
