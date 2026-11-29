<?php
declare(strict_types=1);

const SCHEMA = [
    'CREATE TABLE IF NOT EXISTS events (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lang TEXT NOT NULL,
        type TEXT NOT NULL,
        mm_dd TEXT,
        full_date TEXT,
        dow INTEGER,
        n INTEGER,
        month INTEGER,
        offset INTEGER,
        title TEXT NOT NULL
    )',
    'CREATE TABLE IF NOT EXISTS holidays (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lang TEXT NOT NULL,
        month_day TEXT NOT NULL,
        name TEXT NOT NULL,
        theme TEXT NOT NULL
    )',
    'CREATE TABLE IF NOT EXISTS motd (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lang TEXT NOT NULL,
        date TEXT,
        text TEXT NOT NULL
    )',
    'CREATE TABLE IF NOT EXISTS motd_quotes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        lang TEXT NOT NULL,
        text TEXT NOT NULL
    )',
    'CREATE INDEX IF NOT EXISTS idx_events_lang ON events(lang, type)',
];

function openDb(string $path): PDO {
    $db = new PDO('sqlite:' . $path);
    $db->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
    foreach (SCHEMA as $sql) {
        $db->exec($sql);
    }
    return $db;
}

/* Православная Пасха (алгоритм Гаусса, юлианский календарь + 13 дней; верно для 1900-2099) */
function orthodoxEasterDate(int $year): DateTime {
    $a = $year % 4;
    $b = $year % 7;
    $c = $year % 19;
    $d = (19 * $c + 15) % 30;
    $e = (2 * $a + 4 * $b - $d + 34) % 7;
    $month = intdiv($d + $e + 114, 31);
    $day = (($d + $e + 114) % 31) + 1;
    $dt = new DateTime(sprintf('%04d-%02d-%02d', $year, $month, $day));
    $dt->modify('+13 days');
    return $dt;
}

/* Католическая Пасха (алгоритм Бутчера) */
function catholicEasterDate(int $year): DateTime {
    $a = $year % 19;
    $b = intdiv($year, 100);
    $c = $year % 100;
    $d = intdiv($b, 4);
    $e = $b % 4;
    $f = intdiv($b + 8, 25);
    $g = intdiv($b - $f + 1, 3);
    $h = (19 * $a + $b - $d - $g + 15) % 30;
    $i = intdiv($c, 4);
    $k = $c % 4;
    $l = (32 + 2 * $e + 2 * $i - $h - $k) % 7;
    $m = intdiv($a + 11 * $h + 22 * $l, 451);
    $month = intdiv($h + $l - 7 * $m + 114, 31);
    $day = (($h + $l - 7 * $m + 114) % 31) + 1;
    return new DateTime(sprintf('%04d-%02d-%02d', $year, $month, $day));
}

/* N-й день недели месяца (dow: 1=Пн..7=Вс, ISO-8601). null, если такого не существует */
function nthDayOfWeek(int $year, int $month, int $dow, int $n): ?DateTime {
    $first = new DateTime(sprintf('%04d-%02d-01', $year, $month));
    $firstDow = (int) $first->format('N');
    $day = 1 + (($dow - $firstDow + 7) % 7) + ($n - 1) * 7;
    if ($day > (int) $first->format('t')) {
        return null;
    }
    return new DateTime(sprintf('%04d-%02d-%02d', $year, $month, $day));
}

/* Полнолуния года по формулам Ж. Меуса (Astronomical Algorithms, гл. 49), основные члены */
function fullMoonDates(int $year): array {
    $k0 = (int) round(($year - 2000) * 12.3685);
    $out = [];
    for ($k = $k0 - 1; $k <= $k0 + 14; $k++) {
        $T = $k / 1236.85;
        $jde = 2451534.596667
            + 29.530588861 * $k
            + 0.00015437 * $T ** 2
            - 0.00000015 * $T ** 3
            + 0.00000073 * $T ** 4;
        $E = 1 - 0.002516 * $T - 0.0000074 * $T ** 2;
        $M = deg2rad(2.5534 + 29.1053567 * $k);
        $Mp = deg2rad(201.5643 + 385.81693528 * $k);
        $F = deg2rad(160.7108 + 390.67050284 * $k);
        $jde += -0.40614 * sin($Mp)
            + 0.17302 * $E * sin($M)
            + 0.01614 * sin(2 * $Mp)
            + 0.01043 * sin(2 * $F)
            + 0.00734 * $E * sin($Mp - $M)
            - 0.00515 * $E * sin($Mp + $M)
            + 0.00209 * $E ** 2 * sin(2 * $M)
            - 0.00111 * sin($Mp - 2 * $F);
        $info = cal_from_jd((int) floor($jde + 0.5), CAL_GREGORIAN);
        $out[] = sprintf('%04d-%02d-%02d', $info['year'], $info['month'], $info['day']);
    }
    return array_values(array_unique($out));
}

/* Заголовки событий одного типа; $filter — дополнительное условие SQL, $args — его параметры */
function eventTitles(PDO $db, string $lang, string $type, string $filter = '', array $args = []): array {
    $st = $db->prepare('SELECT title FROM events WHERE lang = ? AND type = ?' . $filter);
    $st->execute([$lang, $type, ...$args]);
    return $st->fetchAll(PDO::FETCH_COLUMN);
}

function nthWeekdayTitles(PDO $db, DateTime $date, string $lang): array {
    $month = (int) $date->format('n');
    $st = $db->prepare('SELECT dow, n, title FROM events WHERE lang = ? AND type = ? AND month = ?');
    $st->execute([$lang, 'nth_dow', $month]);
    $titles = [];
    foreach ($st->fetchAll(PDO::FETCH_ASSOC) as $row) {
        $d = nthDayOfWeek((int) $date->format('Y'), $month, (int) $row['dow'], (int) $row['n']);
        if ($d?->format('Y-m-d') === $date->format('Y-m-d')) {
            $titles[] = $row['title'];
        }
    }
    return $titles;
}

function getEventsForDate(PDO $db, DateTime $date, string $lang = 'ru'): array {
    static $moonCache = [];
    $year = (int) $date->format('Y');
    $ymd = $date->format('Y-m-d');

    /* смещения от Пасхи: ru -> православная, en -> католическая */
    $easter = $lang === 'en' ? catholicEasterDate($year) : orthodoxEasterDate($year);
    $moonCache[$year] ??= fullMoonDates($year);

    $byType = [
        'yearly' => eventTitles($db, $lang, 'yearly', ' AND mm_dd = ?', [$date->format('m-d')]),
        'once' => eventTitles($db, $lang, 'once', ' AND full_date = ?', [$ymd]),
        'nth_dow' => nthWeekdayTitles($db, $date, $lang),
        'easter_offset' => eventTitles($db, $lang, 'easter_offset', ' AND offset = ?', [(int) $easter->diff($date)->format('%r%a')]),
        'friday13' => (int) $date->format('N') === 5 && (int) $date->format('j') === 13
            ? eventTitles($db, $lang, 'friday13')
            : [],
        'moon' => in_array($ymd, $moonCache[$year], true) ? eventTitles($db, $lang, 'moon') : [],
    ];

    $events = [];
    foreach ($byType as $type => $titles) {
        foreach ($titles as $title) {
            $events[] = ['type' => $type, 'title' => $title];
        }
    }
    return $events;
}

function getCurrentTheme(PDO $db, string $lang): string {
    if (date('m-d') === '07-23') {
        return 'maxpayne';
    }
    $st = $db->prepare('SELECT theme FROM holidays WHERE lang = ? AND month_day = ?');
    $st->execute([$lang, date('m-d')]);
    $theme = $st->fetchColumn();
    return $theme === false ? 'default' : (string) $theme;
}
