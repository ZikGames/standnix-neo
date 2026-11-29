<?php
declare(strict_types=1);

function galleryImages(string $dir): array {
    $files = glob($dir . '/*.{png,jpg,jpeg,gif,webp}', GLOB_BRACE) ?: [];
    $names = array_map('basename', $files);
    sort($names);
    return $names;
}

function renderGallery(string $dir, string $lang): string {
    $out = '<h2>' . ($lang === 'en' ? 'Gallery' : 'Галерея') . '</h2>';
    $images = galleryImages($dir);
    if (!$images) {
        return $out . '<p class="empty">' . ($lang === 'en' ? 'Nothing here yet.' : 'Пока пусто.') . '</p>';
    }
    $out .= '<div class="gallery">';
    foreach ($images as $name) {
        $url = '/gallery/' . rawurlencode($name);
        $alt = e(pathinfo($name, PATHINFO_FILENAME));
        $out .= '<a href="' . $url . '"><img src="' . $url . '" alt="' . $alt . '"></a>';
    }
    return $out . '</div><p><a href="/">' . ($lang === 'en' ? 'back' : 'назад') . '</a></p>';
}
