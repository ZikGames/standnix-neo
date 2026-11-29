<?php
/* Настройки, которые правят руками. Всё необязательное можно оставить пустым. */
return [
    /* Content Signals (contentsignals.org): что можно делать с содержимым сайта.
       search: показывать в поиске; ai-input: использовать как источник для ответов ИИ;
       ai-train: обучать модели. */
    'content_signals' => ['search' => 'yes', 'ai-input' => 'yes', 'ai-train' => 'no'],

    /* Краулеры, собирающие данные для обучения: им закрыт весь сайт.
       Поисковые и пользовательские боты (OAI-SearchBot, ChatGPT-User и т. п.) не затронуты. */
    'blocked_crawlers' => [
        'GPTBot', 'ClaudeBot', 'Google-Extended', 'CCBot',
        'Bytespider', 'Applebot-Extended', 'Meta-ExternalAgent',
    ],

    /* RFC 9116: куда писать о проблемах безопасности ('mailto:адрес' или 'https://...').
       Пусто — /.well-known/security.txt не отдаётся (404). */
    'security_contact' => '',
];
