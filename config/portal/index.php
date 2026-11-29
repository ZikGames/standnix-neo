<?php
declare(strict_types=1);

/* Front controller (в исходном архиве его не было).
   Вёрстка зависит от домена: .su — legacy (HTML 4.01, IE6-8), остальные — modern.
   Язык: ?lang= (запоминается в cookie), иначе cookie, иначе Accept-Language (ru или en, по умолчанию ru).
   Поиск (?q=) перенаправляет на Яндекс (ru) или Google (en).
   Для роботов: /robots.txt, /sitemap.xml, /llms.txt, /.well-known/security.txt;
   Markdown вместо HTML по заголовку Accept: text/markdown или ?format=md.
   Любой другой путь, которого нет на диске, получает 404. */

require __DIR__ . '/functions.php';
require __DIR__ . '/events_helper.php';
require __DIR__ . '/blog.php';
require __DIR__ . '/gallery.php';
require __DIR__ . '/agents.php';
require __DIR__ . '/markdown.php';

$site = require __DIR__ . '/site.php';
$path = parse_url($_SERVER['REQUEST_URI'] ?? '/', PHP_URL_PATH);
$path = is_string($path) && $path !== '' ? $path : '/';

/* Тексты для роботов не зависят ни от языка, ни от cookie */
$robotText = match ($path) {
    '/robots.txt' => ['text/plain; charset=utf-8', robotsTxt(siteBase(), $site)],
    '/sitemap.xml' => ['application/xml; charset=utf-8', sitemapXml(siteBase(), __DIR__ . '/posts')],
    '/llms.txt' => ['text/plain; charset=utf-8', llmsTxt(siteBase(), __DIR__ . '/posts')],
    '/.well-known/security.txt' => ['text/plain; charset=utf-8', securityTxt(siteBase(), $site)],
    default => null,
};
if ($robotText !== null && $robotText[1] !== '') {
    header('Content-Type: ' . $robotText[0]);
    echo $robotText[1];
    exit();
}

/* Приоритет: ?lang= (запоминается в cookie), затем cookie, затем Accept-Language.
   Без cookie выбор жил бы одну страницу: поиск, блог и галерея открывались бы на языке браузера. */
$lang = pickLanguage($_SERVER['HTTP_ACCEPT_LANGUAGE'] ?? '');
if (in_array($_GET['lang'] ?? '', ['ru', 'en'], true)) {
    $lang = $_GET['lang'];
    setcookie('lang', $lang, [
        'expires' => time() + 365 * 24 * 3600,
        'path' => '/',
        'httponly' => true,
        'samesite' => 'Lax',
    ]);
} elseif (in_array($_COOKIE['lang'] ?? '', ['ru', 'en'], true)) {
    $lang = $_COOKIE['lang'];
}
$t = require __DIR__ . "/lang/$lang.php";

$host = strtolower(explode(':', $_SERVER['HTTP_HOST'] ?? '')[0]);
$layout = str_ends_with($host, '.su') ? 'legacy' : 'modern';

/* Сюда доходят и несуществующие файлы (Caddy отдаёт их в index.php), поэтому путь проверяем сами */
if ($path !== '/' && $path !== '/index.php') {
    http_response_code(404);
    require __DIR__ . '/templates/notfound.php';
    exit();
}

$query = trim((string) ($_GET['q'] ?? ''));
if ($query !== '') {
    $searchUrl = $lang === 'en'
        ? 'https://www.google.com/search?q='
        : 'https://yandex.ru/search/?text=';
    header('Location: ' . $searchUrl . rawurlencode($query));
    exit();
}

/* Копия из store только для чтения; записываемая лежит в /var/lib/portal (tmpfiles). */
$dbPath = __DIR__ . '/data/calendar.db';
if (!is_writable($dbPath)) {
    $dbPath = '/var/lib/portal/calendar.db';
}
$db = openDb($dbPath);

$theme = getCurrentTheme($db, $lang);
$motd = getMotd($db, $lang);
$events = getEventsForDate($db, new DateTime(), $lang);

/* События другого календаря (ru <-> en); луна и пятница 13-е есть в обоих, их не повторяем */
$elsewhere = array_filter(
    getEventsForDate($db, new DateTime(), $t['other_lang']),
    fn(array $ev): bool => !in_array($ev['type'], ['moon', 'friday13'], true)
);

/* Компонент для Active Desktop (см. templates/desktop.php) */
if (isset($_GET['desktop'])) {
    require __DIR__ . '/templates/desktop.php';
    exit();
}

$galleryMode = isset($_GET['gallery']);
$galleryDir = __DIR__ . '/gallery';
$post = null;
$posts = [];
$postMissing = false;
if (isset($_GET['post']) && $_GET['post'] !== '') {
    $post = blogPost(__DIR__ . '/posts', $lang, (string) $_GET['post']);
    if ($post === null) {
        http_response_code(404);
        $postMissing = true;
    }
} else {
    $posts = blogList(__DIR__ . '/posts', $lang, 10);
}

header('Content-Language: ' . $lang);
header('Vary: Accept, Accept-Language, Cookie');

$format = is_string($_GET['format'] ?? null) ? $_GET['format'] : '';
if (wantsMarkdown($_SERVER['HTTP_ACCEPT'] ?? '', $format)) {
    header('Content-Type: text/markdown; charset=utf-8');
    echo renderMarkdownPage([
        'base' => siteBase(),
        'lang' => $lang,
        't' => $t,
        'motd' => $motd,
        'events' => $events,
        'elsewhere' => $elsewhere,
        'post' => $post,
        'posts' => $posts,
        'postMissing' => $postMissing,
        'galleryMode' => $galleryMode,
        'images' => $galleryMode ? galleryImages($galleryDir) : [],
    ]);
    exit();
}

/* Агентам: карта сайта, описание для LLM и та же страница в Markdown */
$markdownUrl = '/?' . http_build_query(array_merge($_GET, ['format' => 'md']), '', '&', PHP_QUERY_RFC3986);
header('Link: </sitemap.xml>; rel="sitemap"', false);
header('Link: </llms.txt>; rel="describedby"; type="text/plain"', false);
header('Link: <' . $markdownUrl . '>; rel="alternate"; type="text/markdown"', false);

require __DIR__ . "/templates/$layout.php";
