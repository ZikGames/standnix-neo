<?php
declare(strict_types=1);

function e(string $s): string {
    return htmlspecialchars($s);
}

function ucfirstMb(string $s): string {
    return mb_strtoupper(mb_substr($s, 0, 1)) . mb_substr($s, 1);
}

/* Язык по Accept-Language: из ru/en берётся с наибольшим q, по умолчанию ru */
function pickLanguage(string $header): string {
    $lang = 'ru';
    $bestQ = -1.0;
    foreach (explode(',', $header) as $part) {
        if (!preg_match('/^\s*([a-z]{2})(?:-[a-z0-9]+)*\s*(?:;\s*q=([0-9.]+))?/i', $part, $m)) {
            continue;
        }
        $l = strtolower($m[1]);
        $q = ($m[2] ?? '') !== '' ? (float) $m[2] : 1.0;
        if (($l === 'en' || $l === 'ru') && $q > $bestQ) {
            $lang = $l;
            $bestQ = $q;
        }
    }
    return $lang;
}

function calendarTitle(string $lang): string {
    static $names = [
        'ru' => ['январь','февраль','март','апрель','май','июнь','июль','август','сентябрь','октябрь','ноябрь','декабрь'],
        'en' => ['January','February','March','April','May','June','July','August','September','October','November','December'],
    ];
    $ref = new DateTime();
    $name = $names[$lang][(int) $ref->format('n') - 1];
    $y = $ref->format('Y');
    return $lang === 'en' ? $name . ' ' . $y : ucfirstMb($name) . ' ' . $y;
}

function getMotd(PDO $db, string $lang): string {
    $today = date('Y-m-d');
    $st = $db->prepare("SELECT text FROM motd WHERE lang = ? AND (date = ? OR date IS NULL)
                        ORDER BY (date IS NULL) ASC LIMIT 1");
    $st->execute([$lang, $today]);
    if ($t = $st->fetchColumn()) return (string) $t;

    $st = $db->prepare("SELECT text FROM motd_quotes WHERE lang = ? ORDER BY RANDOM() LIMIT 1");
    $st->execute([$lang]);
    if ($t = $st->fetchColumn()) return (string) $t;

    return $lang === 'en' ? 'Welcome!' : 'Добро пожаловать!';
}

/* Календарь месяца: подсветка today и дней с событиями (title = список событий) */
function renderCalendar(PDO $db, string $lang, ?DateTime $ref = null): string {
    $ref = $ref ?: new DateTime();
    $year = (int) $ref->format('Y');
    $month = (int) $ref->format('n');
    $days = (int) $ref->format('t');
    $today = date('Y-m-d');

    $eventDays = [];
    for ($d = 1; $d <= $days; $d++) {
        $dt = new DateTime(sprintf('%04d-%02d-%02d', $year, $month, $d));
        $evs = getEventsForDate($db, $dt, $lang);
        if ($evs) $eventDays[$d] = implode('; ', array_column($evs, 'title'));
    }

    $wd = $lang === 'en' ? ['Mo','Tu','We','Th','Fr','Sa','Su'] : ['Пн','Вт','Ср','Чт','Пт','Сб','Вс'];
    $firstDow = (int) (new DateTime(sprintf('%04d-%02d-01', $year, $month)))->format('N');

    $html = '<table class="cal"><thead><tr>';
    foreach ($wd as $w) $html .= '<th>' . $w . '</th>';
    $html .= '</tr></thead><tbody><tr>';
    for ($i = 1; $i < $firstDow; $i++) $html .= '<td class="empty"></td>';
    for ($d = 1; $d <= $days; $d++) {
        $cls = ['day'];
        if (isset($eventDays[$d])) $cls[] = 'has-event';
        if ($today === sprintf('%04d-%02d-%02d', $year, $month, $d)) $cls[] = 'today';
        $t = isset($eventDays[$d]) ? ' title="' . e($eventDays[$d]) . '"' : '';
        $html .= '<td class="' . implode(' ', $cls) . '"' . $t . '>' . $d . '</td>';
        if ((($firstDow + $d - 1) % 7) === 0 && $d !== $days) $html .= '</tr><tr>';
    }
    $tail = ($firstDow + $days - 1) % 7;
    if ($tail !== 0) for ($i = $tail; $i < 7; $i++) $html .= '<td class="empty"></td>';
    $html .= '</tr></tbody></table>';
    return $html;
}
