<?php
declare(strict_types=1);

function blogFiles(string $dir, string $lang): array {
    $files = glob($dir . '/' . $lang . '/*.txt') ?: [];
    rsort($files);
    return $files;
}

function blogParse(string $file): ?array {
    if (preg_match('/^(\d{4}-\d{2}-\d{2})-([a-z0-9-]+)\.txt$/', basename($file), $m) !== 1) {
        return null;
    }
    $raw = file_get_contents($file);
    if ($raw === false) {
        return null;
    }
    $parts = preg_split('/\R---\R/', $raw, 2);
    $title = trim($parts[0]);
    if ($title === '' || !isset($parts[1])) {
        return null;
    }
    return ['date' => $m[1], 'slug' => $m[2], 'title' => $title, 'body' => trim($parts[1])];
}

function blogList(string $dir, string $lang, int $limit): array {
    $posts = [];
    foreach (blogFiles($dir, $lang) as $file) {
        $p = blogParse($file);
        if ($p !== null) {
            $posts[] = $p;
        }
        if (count($posts) >= $limit) {
            break;
        }
    }
    return $posts;
}

function blogPost(string $dir, string $lang, string $slug): ?array {
    if (preg_match('/^[a-z0-9-]+$/', $slug) !== 1) {
        return null;
    }
    foreach (blogFiles($dir, $lang) as $file) {
        $p = blogParse($file);
        if ($p !== null && $p['slug'] === $slug) {
            return $p;
        }
    }
    return null;
}

function renderBlog(?array $post, array $posts, string $lang, bool $missing = false): string {
    $title = $lang === 'en' ? 'Blog' : 'Блог';
    $out = '<h2>' . $title . '</h2>';
    if ($post !== null) {
        $back = $lang === 'en' ? 'all posts' : 'все записи';
        return $out . '<div class="post"><h3>' . e($post['title']) . '</h3>'
            . '<div class="post-date">' . e($post['date']) . '</div>'
            . '<div class="post-body">' . $post['body'] . '</div>'
            . '<p><a href="/">' . $back . '</a></p></div>';
    }
    if ($missing) {
        return $out . '<p class="empty">' . ($lang === 'en' ? 'No such post.' : 'Такой записи нет.') . '</p>';
    }
    if (!$posts) {
        return $out . '<p class="empty">' . ($lang === 'en' ? 'No posts yet.' : 'Пока нет записей.') . '</p>';
    }
    foreach ($posts as $p) {
        $out .= '<div class="post"><h3><a href="/?post=' . e($p['slug']) . '">' . e($p['title']) . '</a></h3>'
            . '<div class="post-date">' . e($p['date']) . '</div></div>';
    }
    return $out;
}
