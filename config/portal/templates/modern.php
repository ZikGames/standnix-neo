<!doctype html>
<html lang="<?= $lang ?>">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<meta name="author" content="Zik1213">
<title><?= $t['title'] ?></title>
<link rel="icon" href="/favicon.ico" sizes="any">
<link rel="stylesheet" href="/css/themes/<?= e($theme) ?>/modern.css">
</head>
<body class="theme-<?= e($theme) ?>">
<header>
  <p class="motd"><?= e($motd) ?></p>
  <nav>
    <ul>
      <li><a href="http://zkdl.su"><?= $t['retro'] ?></a></li>
      <li><a>L</a></li>
      <li><a href="/"><?= $t['home'] ?></a></li>
      <li><a href="/?gallery=1"><?= $t['gallery'] ?></a></li>
      <li><a href="/?lang=<?= $t['other_lang'] ?>"><?= $t['other_lang_name'] ?></a></li>
      <li><a>⅃</a></li>
      <li><a href="http://zkdl.online"><?= $t['online'] ?></a></li>
    </ul>
  </nav>
</header>
<div class="layout">
  <aside>
    <section class="calendar">
      <h2><?= calendarTitle($lang) ?></h2>
      <?= renderCalendar($db, $lang) ?>
    </section>
    <section class="reminders">
      <h2><?= $t['today'] ?></h2>
      <?php if (!$events): ?>
        <p class="empty"><?= $t['ordinary_day'] ?>.</p>
      <?php else: foreach ($events as $ev): ?>
        <div class="event event-<?= e($ev['type']) ?>">
          <?= e($ev['title']) ?>
        </div>
      <?php endforeach; endif; ?>
      <?php if ($elsewhere): ?>
        <p class="elsewhere"><?= $t['elsewhere'] ?></p>
        <?php foreach ($elsewhere as $ev): ?>
          <div class="event event-<?= e($ev['type']) ?>">
            <?= e($ev['title']) ?>
          </div>
        <?php endforeach; ?>
      <?php endif; ?>
    </section>
  </aside>
  <main>
    <h1><?= $t['title'] ?></h1>
    <?php if (!$galleryMode): ?>
    <section>
      <form class="search-box" action="/" method="get" role="search">
        <input type="search" name="q" placeholder="<?= $t['search_placeholder'] ?>"
               value="<?= e($_GET['q'] ?? '') ?>" autofocus>
        <button type="submit"><?= $t['search_button'] ?></button>
      </form>
    </section>
    <?php endif; ?>
    <section class="blog">
      <?= $galleryMode ? renderGallery($galleryDir, $lang) : renderBlog($post, $posts, $lang, $postMissing) ?>
    </section>
    <?php if ($theme === 'maxpayne'): ?>
    <section>
      <button id="beep"><?= $t['beep'] ?></button>
      <br>
      <img src="/img/max-payne.png" alt="max payne">
    </section>
    <?php endif; ?>
  </main>
</div>
<footer>
  <p><?= $theme === 'maxpayne' ? $t['footer_maxpayne'] : $t['footer'] ?></p>
</footer>
<?php if ($theme === 'maxpayne'): ?>
<script>
  document.getElementById("beep").onclick = function () {
    if (Math.random() < 0.5) {
      window.open("https://www.youtube.com/watch?v=dQw4w9WgXcQ", "_blank");
    } else {
      new Audio("/snd/max-payne-theme.mp3").play();
    }
  };
</script>
<?php endif; ?>
</body>
</html>
