<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01//EN" "http://www.w3.org/TR/html4/strict.dtd">
<html lang="<?= $lang ?>">
<head>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta name="author" content="Zik1213">
<title><?= $t['title'] ?></title>
<link rel="icon" href="/favicon.ico">
<link rel="stylesheet" href="/css/themes/<?= e($theme) ?>/legacy.css">
<!--[if IE]><link rel="stylesheet" href="/css/ielab.css"><![endif]-->
<!--[if IE 6]><link rel="stylesheet" href="/css/ie6.css"><![endif]-->
<!--[if IE 7]><link rel="stylesheet" href="/css/ie7.css"><![endif]-->
<!--[if IE 8]><link rel="stylesheet" href="/css/ie8.css"><![endif]-->
</head>
<body class="theme-<?= e($theme) ?>">
<div id="header"><?= e($motd) ?></div>
<div id="sidebar">
  <div class="block"><a href="/?lang=<?= $t['other_lang'] ?>"><?= $t['other_lang_name'] ?></a> <a href="/?gallery=1"><?= $t['gallery'] ?></a></div>
  <div class="block">
    <h2><?= calendarTitle($lang) ?></h2>
    <?= renderCalendar($db, $lang) ?>
  </div>
  <div class="block">
    <h2><?= $t['today'] ?></h2>
    <?php foreach ($events as $ev): ?>
      <div class="event"><?= e($ev['title']) ?></div>
    <?php endforeach; ?>
    <?php if (!$events): ?><div class="event"><?= $t['ordinary_day'] ?></div><?php endif; ?>
    <?php if ($elsewhere): ?>
      <p class="elsewhere"><?= $t['elsewhere'] ?></p>
      <?php foreach ($elsewhere as $ev): ?>
        <div class="event"><?= e($ev['title']) ?></div>
      <?php endforeach; ?>
    <?php endif; ?>
  </div>
</div>
<div id="main">
  <?php if (!$galleryMode): ?>
  <div class="block" id="search">
    <form action="/" method="get">
      <div>
        <input type="text" name="q" size="30" value="<?= e($_GET['q'] ?? '') ?>">
        <input class="btn" type="submit" value="<?= $t['search_button'] ?>">
      </div>
    </form>
  </div>
  <?php endif; ?>
  <div class="block">
    <?= $galleryMode ? renderGallery($galleryDir, $lang) : renderBlog($post, $posts, $lang, $postMissing) ?>
  </div>
<!--[if IE]>
  <div class="block" id="ielab">
    <h2><?= $t['ielab']['title'] ?></h2>
    <h3><?= $t['ielab']['activex'] ?></h3>
    <object id="wmp" classid="clsid:6BF52A52-394A-11D3-B153-00C04F79FAA6" width="200" height="45">
      <param name="URL" value="/snd/max-payne-theme.mp3">
      <param name="autoStart" value="false">
      <param name="uiMode" value="mini">
      <param name="volume" value="50">
    </object>
    <table class="props">
      <tr><th><?= $t['ielab']['property'] ?></th><th><?= $t['ielab']['value'] ?></th></tr>
      <tr><td>versionInfo</td><td id="pa-version"></td></tr>
      <tr><td>playState</td><td id="pa-state"></td></tr>
      <tr><td>URL</td><td id="pa-url"></td></tr>
      <tr><td>settings.volume</td><td id="pa-volume"></td></tr>
    </table>
    <h3><?= $t['ielab']['desktop'] ?></h3>
    <p><a href="#" id="ad-add"><?= $t['ielab']['add_desktop'] ?></a></p>
    <table class="props">
      <tr><th><?= $t['ielab']['property'] ?></th><th><?= $t['ielab']['value'] ?></th></tr>
      <tr><td><?= $t['ielab']['url'] ?></td><td id="pd-url"></td></tr>
      <tr><td><?= $t['ielab']['type'] ?></td><td id="pd-type"></td></tr>
      <tr><td><?= $t['ielab']['position'] ?></td><td id="pd-pos"></td></tr>
      <tr><td><?= $t['ielab']['size'] ?></td><td id="pd-size"></td></tr>
      <tr><td><?= $t['ielab']['status'] ?></td><td id="pd-status"></td></tr>
    </table>
  </div>
  <script type="text/javascript">var IE_LAB = <?= json_encode($t['ielab'], JSON_UNESCAPED_UNICODE | JSON_HEX_TAG) ?>;</script>
  <script type="text/javascript" src="/js/ielab.js"></script>
<![endif]-->
</div>
<div id="footer"><?= $t['footer'] ?></div>
</body>
</html>
