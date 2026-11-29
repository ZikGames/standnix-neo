# Универсальная домашняя страница

MOTD + поиск + календарь (данные из BIRTHDAY! millennium) + международные даты

- темы оформления под праздники.

## Домены

| Домен          | Вёрстка                       |
| -------------- | ----------------------------- |
| example.ru     | modern (Grid, CSS-переменные) |
| example.su     | legacy (HTML 4.01, IE6-8)     |
| example.online | modern                        |

Язык: `?lang=ru|en` (ссылки «english» и «russian») переключает вручную и запоминается в cookie
`lang` на год. Без неё язык берётся из Accept-Language (ru или en, по умолчанию ru). От языка
зависят блог, галерея и поиск: ru ищет в Яндексе, en в Google.

## Установка на NixOS (standnix)

Деплой описан в `modules/servers/portal.nix`: папка попадает в /nix/store, php-fpm и
виртуальные хосты Caddy настраиваются там же. Caddyfile из этой папки при этом не
используется. `services.caddy.configFile` включать нельзя: он затрёт vhosts selfhost.

Копия из store только для чтения, поэтому рабочая база лежит в /var/lib/portal/calendar.db.
Её создаёт tmpfiles из data/calendar.db, но только если файла ещё нет. Чтобы подхватить
новые даты: `php import_dates.php` в репозитории, затем удалить /var/lib/portal/calendar.db
и пересобрать систему.

Файлы, которые не должны отдаваться по HTTP, перечислены в `hidden` в portal.nix.
Новый служебный файл или папку нужно добавить туда.

## Установка без Nix

Скопировать папку в /var/www/portal, выполнить `php import_dates.php` (создаёт
data/calendar.db) и подключить Caddyfile из этой папки. Нужен PHP-FPM с расширениями
pdo_sqlite, mbstring, calendar и dom (последнее для Markdown-версий записей).

## Как это работает

- index.php по HTTP_HOST выбирает вёрстку (.su — legacy, остальное — modern), язык берёт из
  Accept-Language или ?lang=. Шаблоны: templates/modern.php и templates/legacy.php,
  строки интерфейса: lang/ru.php и lang/en.php.
- events_helper.php: календарь событий — ежегодные даты, разовые события,
  N-й день недели месяца, смещения от православной (ru) и католической (en) Пасхи,
  пятница 13-е и полнолуние (формулы Ж. Меуса).
- Блок «Сегодня» дополняется событиями другого календаря: на русской странице «Тем временем
  в мире:» (английский календарь), на английской «Meanwhile in Russia:» (русский). Полнолуние
  и пятница 13-е есть в обоих, поэтому не повторяются. Нет событий — блока нет.
- В режиме галереи (?gallery=1) поиск не показывается.
- Тема: holidays.month_day -> css/themes/<theme>/modern.css или legacy.css.
- Поиск: GET ?q= -> редирект на Яндекс (ru) / Google (en).

## Старые IE (legacy-вёрстка)

- css/ie6.css, ie7.css, ie8.css подключаются условными комментариями. IE6 и IE7 получают
  `table-layout: fixed` для календаря (иначе колонки плывут по ширине цифр). IE6 ещё эмулирует
  `max-width` у картинок галереи через `expression()`. IE7 и IE8 включают сглаживание
  уменьшенных картинок (`-ms-interpolation-mode`).
- Блок «Лаборатория IE» виден только в IE (условный комментарий, остальные браузеры его не
  получают). В нём ActiveX-объект Windows Media Player и таблица его свойств (versionInfo,
  playState, URL, settings.volume), которая обновляется раз в секунду. Скрипт: js/ielab.js,
  только ES3.
- Ссылка «Добавить на Active Desktop» вызывает `window.external.AddDesktopComponent` и
  показывает свойства компонента (адрес, тип, позиция, размер, статус). Компонент — это
  `/?desktop=1`: компактная карточка с календарём и событиями дня (templates/desktop.php).
  Active Desktop есть только в Windows 98-XP.
- Всё это проверялось на моке окружения IE, но не в настоящем IE.

## MOTD (строка над страницей)

`getMotd` берёт текст в таком порядке:

1. строка из таблицы `motd` на сегодняшнюю дату (`date = YYYY-MM-DD`);
2. строка из `motd` с `date IS NULL`, то есть постоянная (если их несколько, берётся первая);
3. случайная цитата из `motd_quotes` (на каждой загрузке своя);
4. запасной текст из функции.

Язык задаётся колонкой `lang` (`ru` или `en`), текст выводится как обычный текст (HTML экранируется).

```bash
# на сервере база лежит в /var/lib/portal/calendar.db
sudo -u caddy nix run nixpkgs#sqlite -- /var/lib/portal/calendar.db \
  "INSERT INTO motd (lang, date, text) VALUES ('ru', NULL, 'Новый текст');"
# вернуть случайные цитаты:
sudo -u caddy nix run nixpkgs#sqlite -- /var/lib/portal/calendar.db "DELETE FROM motd WHERE lang = 'ru';"
```

`php import_dates.php` очищает `motd` и `motd_quotes` и заново создаёт четыре цитаты из самого
скрипта. Постоянные строки, добавленные вручную, при повторном импорте пропадут.

## Для роботов и агентов

Всё это отдаёт `index.php`, настройки лежат в `site.php`.

- `/robots.txt`: Content Signals (`search=yes, ai-input=yes, ai-train=no`), закрытый от краулеров
  обучения сайт (GPTBot, ClaudeBot, Google-Extended и др.), ссылка на карту сайта. Список и
  значения меняются в `site.php`, поисковые и пользовательские боты не затронуты.
- `/sitemap.xml`: главная, галерея и записи блога, с hreflang для ru и en.
- `/llms.txt`: список страниц с Markdown-версиями.
- Markdown вместо HTML: заголовок `Accept: text/markdown` или `?format=md` на любой странице.
  Записи блога (HTML) переводятся в Markdown автоматически.
- Заголовки `Link` (карта сайта, llms.txt, Markdown-версия), `Vary`, `Content-Language`.
- `/.well-known/security.txt` (RFC 9116) отдаётся только если в `site.php` задан
  `security_contact`. Срок действия в нём скользящий: год от момента запроса.
- Несуществующие пути отвечают 404 (раньше на любой адрес отдавалась главная с кодом 200).
- Защитные заголовки (HSTS, nosniff и др.) выставляет Caddy в `portal.nix`.
- Иконка сайта: `favicon.ico` (BMP-кадры, читается и в IE6-8 на XP). Замените файл на свой.

Проверить результат: https://isitagentready.com/ (после выкладки). Группы «Capabilities»
(API-каталог, OAuth, MCP) сайту не нужны, их нет.

## Формат файлов дат (одинаковый для ru/en)

    DD/MM Название          — ежегодно
    DD/MM/YYYY Название     — разовое событие
    ПнN/MM / MonN/MM ...    — N-й день недели месяца
    Пасха+-N / Easter+-N    — смещение от Пасхи (ru: православная, en: католическая)
    13Пт / Fri13            — пятница 13-е
    Луна / Moon             — полнолуние

Строки, начинающиеся с ; — комментарии.
