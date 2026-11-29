<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01//EN" "http://www.w3.org/TR/html4/strict.dtd">
<html lang="<?= $lang ?>">
<head>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta http-equiv="refresh" content="3600">
<title><?= $t['title'] ?></title>
<link rel="stylesheet" href="/css/desktop.css">
</head>
<body>
<div class="item">
  <h2><?= calendarTitle($lang) ?></h2>
  <?= renderCalendar($db, $lang) ?>
  <h2><?= $t['today'] ?></h2>
  <?php foreach ($events as $ev): ?>
    <div class="event"><?= e($ev['title']) ?></div>
  <?php endforeach; ?>
  <?php if (!$events): ?><div class="empty"><?= $t['ordinary_day'] ?></div><?php endif; ?>
</div>
</body>
</html>
