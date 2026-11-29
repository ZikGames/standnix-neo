<?php
declare(strict_types=1);
require __DIR__ . '/events_helper.php';

const WEEKDAYS = [
    'Пн' => 1, 'Вт' => 2, 'Ср' => 3, 'Чт' => 4, 'Пт' => 5, 'Сб' => 6, 'Вс' => 7,
    'Mon' => 1, 'Tue' => 2, 'Wed' => 3, 'Thu' => 4, 'Fri' => 5, 'Sat' => 6, 'Sun' => 7,
];

function parseLine(string $line): ?array {
    $line = trim($line);
    if ($line === '' || $line[0] === ';' || $line[0] === '#') return null;

    $dow = implode('|', array_keys(WEEKDAYS));

    if (preg_match('/^(13Пт|Fri13)\s+(.+)$/u', $line, $m))
        return ['type' => 'friday13', 'title' => $m[2]];

    if (preg_match('/^(Луна|Moon)\s+(.+)$/u', $line, $m))
        return ['type' => 'moon', 'title' => $m[2]];

    if (preg_match('/^(Пасха|Easter)([+-]\d{1,3})?\s+(.+)$/u', $line, $m))
        return ['type' => 'easter_offset', 'offset' => isset($m[2]) ? (int) $m[2] : 0, 'title' => $m[3]];

    if (preg_match("/^($dow)(\d)\/(\d{2})\/(\d{4})\s+(.+)$/u", $line, $m)) {
        $dt = nthDayOfWeek((int) $m[4], (int) $m[3], WEEKDAYS[$m[1]], (int) $m[2]);
        if ($dt === null) return null; // например, 5-е воскресенье отсутствует
        return ['type' => 'once', 'full_date' => $dt->format('Y-m-d'), 'title' => $m[5]];
    }

    if (preg_match("/^($dow)(\d)\/(\d{2})\s+(.+)$/u", $line, $m))
        return ['type' => 'nth_dow', 'dow' => WEEKDAYS[$m[1]], 'n' => (int) $m[2],
                'month' => (int) $m[3], 'title' => $m[4]];

    if (preg_match('/^(\d{2})\/(\d{2})\/(\d{4})\s+(.+)$/u', $line, $m))
        return ['type' => 'once', 'full_date' => $m[3] . '-' . $m[1] . '-' . $m[2], 'title' => $m[4]];

    if (preg_match('/^(\d{2})\/(\d{2})\s+(.+)$/u', $line, $m))
        return ['type' => 'yearly', 'mm_dd' => $m[2] . '-' . $m[1], 'title' => $m[3]];

    return null;
}

$db = openDb(__DIR__ . '/data/calendar.db');
$db->beginTransaction();
foreach (['events', 'holidays', 'motd', 'motd_quotes'] as $table) {
    $db->exec("DELETE FROM $table");
}

$files = [
    'ru' => __DIR__ . '/dates.txt',
    'en' => __DIR__ . '/dates_en.txt',
];

$insert = $db->prepare('INSERT INTO events (lang, type, mm_dd, full_date, dow, n, month, offset, title)
    VALUES (:lang, :type, :mm_dd, :full_date, :dow, :n, :month, :offset, :title)');

$count = 0;
foreach ($files as $lang => $path) {
    if (!is_file($path)) { fwrite(STDERR, "Нет файла: $path\n"); continue; }
    $raw = file_get_contents($path);
    $text = ($lang === 'ru' && !mb_check_encoding($raw, 'UTF-8'))
        ? mb_convert_encoding($raw, 'UTF-8', 'Windows-1251')
        : $raw;
    foreach (explode("\n", $text) as $line) {
        $ev = parseLine($line);
        if (!$ev) continue;
        $ev += ['mm_dd' => null, 'full_date' => null, 'dow' => null, 'n' => null, 'month' => null, 'offset' => null];
        $ev['lang'] = $lang;
        $insert->execute($ev);
        $count++;
    }
}

$holidays = [
    ['ru', '01-01', 'Новый год', 'newyear'],
    ['ru', '12-31', 'Канун Нового года', 'newyear'],
    ['ru', '02-14', 'День святого Валентина', 'valentine'],
    ['ru', '03-08', '8 Марта', 'womansday'],
    ['ru', '05-09', 'День Победы', 'victory'],
    ['ru', '10-31', 'Хэллоуин', 'halloween'],
    ['en', '01-01', "New Year's Day", 'newyear'],
    ['en', '02-14', "Valentine's Day", 'valentine'],
    ['en', '10-31', 'Halloween', 'halloween'],
];
$ins = $db->prepare('INSERT INTO holidays (lang, month_day, name, theme) VALUES (?, ?, ?, ?)');
foreach ($holidays as $h) $ins->execute($h);

$quotes = [
    ['ru', 'Хорошо, когда дома есть интернет. Плохо, когда интернета нет дома.'],
    ['ru', 'Сегодня — хороший день, чтобы начать новый проект.'],
    ['en', 'Today is a good day to start something new.'],
    ['en', 'Any sufficiently advanced homepage is indistinguishable from magic.'],
];
$ins = $db->prepare('INSERT INTO motd_quotes (lang, text) VALUES (?, ?)');
foreach ($quotes as $q) $ins->execute($q);

$db->commit();
echo "Импортировано событий: $count\n";
