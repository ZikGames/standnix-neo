<?php
declare(strict_types=1);

/* Служебные тексты для роботов и поисковиков: robots.txt, sitemap.xml, llms.txt, security.txt */

/* Имя хоста из заголовка Host: только допустимые символы, без порта */
function siteHost(): string {
    $host = strtolower(explode(':', $_SERVER['HTTP_HOST'] ?? '')[0]);
    return preg_match('/^[a-z0-9.-]+$/', $host) === 1 ? $host : 'localhost';
}

function siteBase(): string {
    return 'https://' . siteHost();
}

/* Адрес страницы с параметрами; пустые значения отбрасываются */
function pageUrl(string $base, array $params = []): string {
    $query = http_build_query(array_filter($params, fn($v) => $v !== null && $v !== ''), '', '&', PHP_QUERY_RFC3986);
    return $base . '/' . ($query !== '' ? '?' . $query : '');
}

function xmlText(string $s): string {
    return htmlspecialchars($s, ENT_XML1 | ENT_QUOTES, 'UTF-8');
}

function robotsTxt(string $base, array $site): string {
    $signals = [];
    foreach ($site['content_signals'] as $name => $value) {
        $signals[] = $name . '=' . $value;
    }
    $out = "User-agent: *\n";
    if ($signals) {
        $out .= 'Content-Signal: ' . implode(', ', $signals) . "\n";
    }
    $out .= "Disallow: /*?q=\nDisallow: /*?desktop=\n";
    foreach ($site['blocked_crawlers'] as $bot) {
        $out .= "\nUser-agent: $bot\nDisallow: /\n";
    }
    return $out . "\nSitemap: $base/sitemap.xml\n";
}

/* Записи блога по всем языкам: slug => [язык => запись] */
function allPosts(string $postsDir): array {
    $bySlug = [];
    foreach (['ru', 'en'] as $lang) {
        foreach (blogList($postsDir, $lang, PHP_INT_MAX) as $post) {
            $bySlug[$post['slug']][$lang] = $post;
        }
    }
    return $bySlug;
}

function sitemapXml(string $base, string $postsDir): string {
    $entry = function (string $loc, array $alternates, ?string $lastmod = null): string {
        $xml = "  <url>\n    <loc>" . xmlText($loc) . "</loc>\n";
        if ($lastmod !== null) {
            $xml .= "    <lastmod>$lastmod</lastmod>\n";
        }
        foreach ($alternates as $hreflang => $href) {
            $xml .= '    <xhtml:link rel="alternate" hreflang="' . $hreflang . '" href="' . xmlText($href) . "\"/>\n";
        }
        return $xml . "  </url>\n";
    };

    $out = '<?xml version="1.0" encoding="UTF-8"?>' . "\n"
        . '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">' . "\n";

    $out .= $entry(pageUrl($base), [
        'ru' => pageUrl($base, ['lang' => 'ru']),
        'en' => pageUrl($base, ['lang' => 'en']),
        'x-default' => pageUrl($base),
    ]);
    $out .= $entry(pageUrl($base, ['gallery' => 1]), []);
    foreach (allPosts($postsDir) as $slug => $versions) {
        $alternates = [];
        foreach ($versions as $lang => $post) {
            $alternates[$lang] = pageUrl($base, ['post' => $slug, 'lang' => $lang]);
        }
        $first = reset($versions);
        $out .= $entry(pageUrl($base, ['post' => $slug]), $alternates, $first['date']);
    }
    return $out . "</urlset>\n";
}

/* llms.txt (llmstxt.org): список страниц с Markdown-версиями для языковых моделей */
function llmsTxt(string $base, string $postsDir): string {
    $md = fn(array $params): string => pageUrl($base, $params + ['format' => 'md']);
    $out = '# ' . siteHost() . "\n\n"
        . "> Personal home page: message of the day, a calendar of dates (Russian and English), a blog and a gallery. Content is in Russian and English.\n\n"
        . "## Pages\n\n"
        . '- [Home, Russian](' . $md(['lang' => 'ru']) . "): message of the day, today's dates, latest posts\n"
        . '- [Home, English](' . $md(['lang' => 'en']) . "): the same in English\n"
        . '- [Gallery](' . $md(['gallery' => 1]) . "): images\n\n"
        . "## Blog\n\n";
    foreach (allPosts($postsDir) as $slug => $versions) {
        foreach ($versions as $lang => $post) {
            $out .= '- [' . $post['title'] . '](' . $md(['post' => $slug, 'lang' => $lang]) . '): ' . $post['date'] . ' (' . $lang . ")\n";
        }
    }
    return $out;
}

/* RFC 9116. Пустая строка, если контакт не задан */
function securityTxt(string $base, array $site): string {
    if ($site['security_contact'] === '') {
        return '';
    }
    return 'Contact: ' . $site['security_contact'] . "\n"
        . 'Expires: ' . gmdate('Y-m-d\TH:i:s\Z', time() + 365 * 24 * 3600) . "\n"
        . "Preferred-Languages: ru, en\n"
        . "Canonical: $base/.well-known/security.txt\n";
}
