<?php
declare(strict_types=1);

/* Markdown для агентов: выбор формата по Accept и перевод HTML-записей в Markdown */

/* Markdown отдаётся, если text/markdown назван явно и предпочтительнее text/html, либо задан ?format=md */
function wantsMarkdown(string $accept, string $format = ''): bool {
    if ($format === 'md') {
        return true;
    }
    $weight = [];
    $position = [];
    $wildcard = 0.0;
    foreach (explode(',', $accept) as $i => $range) {
        $parts = array_map('trim', explode(';', $range));
        $type = strtolower((string) array_shift($parts));
        $q = 1.0;
        foreach ($parts as $param) {
            if (preg_match('/^q=([0-9.]+)$/i', $param, $m) === 1) {
                $q = (float) $m[1];
            }
        }
        if ($type === 'text/markdown' || $type === 'text/html') {
            $weight[$type] ??= $q;
            $position[$type] ??= $i;
        } elseif ($type === 'text/*' || $type === '*/*') {
            $wildcard = max($wildcard, $q);
        }
    }
    $md = $weight['text/markdown'] ?? 0.0;
    if ($md <= 0.0) {
        return false;
    }
    $html = $weight['text/html'] ?? $wildcard;
    if ($md !== $html) {
        return $md > $html;
    }
    return ($position['text/markdown'] ?? PHP_INT_MAX) < ($position['text/html'] ?? PHP_INT_MAX);
}

function htmlToMarkdown(string $html, string $base): string {
    $dom = new DOMDocument();
    libxml_use_internal_errors(true);
    $dom->loadHTML('<meta http-equiv="Content-Type" content="text/html; charset=utf-8"><div>' . $html . '</div>');
    libxml_clear_errors();
    $root = $dom->getElementsByTagName('div')->item(0);
    $md = $root === null ? '' : mdChildren($root, $base);
    return trim((string) preg_replace("/\n{3,}/", "\n\n", $md));
}

function mdChildren(DOMNode $node, string $base): string {
    $out = '';
    foreach ($node->childNodes as $child) {
        $out .= mdNode($child, $base);
    }
    return $out;
}

function mdAbsolute(string $url, string $base): string {
    return str_starts_with($url, '/') ? $base . $url : $url;
}

function mdNode(DOMNode $node, string $base): string {
    if ($node instanceof DOMText) {
        return (string) preg_replace('/\s+/', ' ', $node->nodeValue ?? '');
    }
    if (!$node instanceof DOMElement) {
        return '';
    }
    $tag = strtolower($node->nodeName);
    $inner = fn(): string => mdChildren($node, $base);
    switch ($tag) {
        case 'h1': case 'h2': case 'h3': case 'h4': case 'h5': case 'h6':
            return "\n\n" . str_repeat('#', min(6, (int) $tag[1] + 2)) . ' ' . trim($inner()) . "\n\n";
        case 'p': case 'div':
            return "\n\n" . trim($inner()) . "\n\n";
        case 'br':
            return "  \n";
        case 'strong': case 'b':
            return '**' . trim($inner()) . '**';
        case 'em': case 'i':
            return '*' . trim($inner()) . '*';
        case 'code':
            return '`' . $node->textContent . '`';
        case 'pre':
            return "\n\n```\n" . trim($node->textContent) . "\n```\n\n";
        case 'a':
            return '[' . trim($inner()) . '](' . mdAbsolute($node->getAttribute('href'), $base) . ')';
        case 'img':
            return '![' . $node->getAttribute('alt') . '](' . mdAbsolute($node->getAttribute('src'), $base) . ')';
        case 'ul': case 'ol':
            $items = [];
            $n = 1;
            foreach ($node->childNodes as $li) {
                if ($li instanceof DOMElement && strtolower($li->nodeName) === 'li') {
                    $items[] = ($tag === 'ol' ? ($n++) . '. ' : '- ') . trim(mdChildren($li, $base));
                }
            }
            return "\n\n" . implode("\n", $items) . "\n\n";
        case 'blockquote':
            return "\n\n" . preg_replace('/^/m', '> ', trim($inner())) . "\n\n";
        case 'hr':
            return "\n\n---\n\n";
        case 'script': case 'style':
            return '';
        default:
            return $inner();
    }
}

/* Страница в Markdown. $view: base, lang, t, motd, events, elsewhere, post, posts, postMissing, galleryMode, images */
function renderMarkdownPage(array $view): string {
    $base = $view['base'];
    $lang = $view['lang'];
    $t = $view['t'];
    $link = fn(array $params): string => pageUrl($base, $params + ['lang' => $lang, 'format' => 'md']);
    $items = fn(array $events): string => implode('', array_map(fn(array $ev): string => '- ' . $ev['title'] . "\n", $events));

    $out = '# ' . $t['title'] . "\n\n";

    if ($view['galleryMode']) {
        $out .= '## ' . ucfirstMb($t['gallery']) . "\n\n";
        foreach ($view['images'] as $name) {
            $out .= '![' . pathinfo($name, PATHINFO_FILENAME) . '](' . $base . '/gallery/' . rawurlencode($name) . ")\n\n";
        }
        return $out . '[' . $t['home'] . '](' . $link([]) . ")\n";
    }
    if ($view['post'] !== null) {
        $post = $view['post'];
        return $out . '## ' . $post['title'] . "\n\n" . $post['date'] . "\n\n"
            . htmlToMarkdown($post['body'], $base) . "\n\n"
            . '[' . $t['all_posts'] . '](' . $link([]) . ")\n";
    }
    if ($view['postMissing']) {
        return $out . $t['no_post'] . "\n";
    }

    $out .= '> ' . $view['motd'] . "\n\n## " . $t['today'] . "\n\n";
    $out .= $view['events'] ? $items($view['events']) : $t['ordinary_day'] . ".\n";
    if ($view['elsewhere']) {
        $out .= "\n### " . rtrim($t['elsewhere'], ':') . "\n\n" . $items($view['elsewhere']);
    }
    $out .= "\n## " . $t['blog'] . "\n\n";
    if (!$view['posts']) {
        $out .= $t['no_posts'] . "\n";
    }
    foreach ($view['posts'] as $post) {
        $out .= '- [' . $post['title'] . '](' . $link(['post' => $post['slug']]) . ') ' . $post['date'] . "\n";
    }
    return $out . "\n## " . $t['links'] . "\n\n"
        . '- [' . ucfirstMb($t['gallery']) . '](' . $link(['gallery' => 1]) . ")\n"
        . '- [' . $t['other_lang_name'] . '](' . pageUrl($base, ['lang' => $t['other_lang'], 'format' => 'md']) . ")\n";
}
