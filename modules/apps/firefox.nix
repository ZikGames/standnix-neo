{ inputs, ... }:
{
  flake-file.inputs.firefox-addons = {
    url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  den.aspects.firefox.homeManager =
    {
      config,
      ...
    }:
    {
      programs.firefox = {
        enable = true;
        configPath = "${config.xdg.configHome}/mozilla/firefox";
        policies = {
          DisableTelemetry = true;
          DisableFirefoxStudies = true;
          DisablePocket = true;
          UserMessaging = {
            ExtensionRecommendations = false;
            SkipOnboarding = true;
          };
        };

        profiles = {
          zik = {
            id = 0;
            isDefault = true;

            settings = {
              "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
              "toolkit.telemetry.enabled" = false;
              "datareporting.healthreport.uploadEnabled" = false;
              "browser.newtabpage.activity-stream.feeds.telemetry" = false;
              "browser.ping-centre.telemetry" = false;
              "app.shield.optoutstudies.enabled" = false;
              "browser.discovery.enabled" = false;
              "browser.newtabpage.activity-stream.showSponsored" = false;
              "browser.newtabpage.activity-stream.showSponsoredTopSites" = false;
              "extensions.pocket.enabled" = false;
              "browser.urlbar.suggest.quicksuggest.sponsored" = false;
              "browser.urlbar.suggest.quicksuggest.nonsponsored" = false;
              "browser.contentblocking.category" = "strict";
              "privacy.trackingprotection.enabled" = true;
              "privacy.resistFingerprinting" = false;
              "privacy.fingerprintingProtection" = true;
              "media.peerconnection.enabled" = false;
              "network.cookie.cookieBehavior" = 5;
              "privacy.partition.network_state" = true;
              "privacy.sanitize.sanitizeOnShutdown" = true;
              "privacy.clearOnShutdown_v2.cache" = true;
              "privacy.clearOnShutdown_v2.cookiesAndStorage" = false;
              "privacy.clearOnShutdown_v2.historyFormDataAndDownloads" = false;
              "privacy.clearOnShutdown_v2.siteSettings" = false;
            };

            userChrome = ''
              #firefox-view-button { display: none !important; }
              #PersonalToolbar {
                visibility: collapse;
              }
              #navigator-toolbox:hover #PersonalToolbar {
                visibility: visible;
              }
            '';

            extensions.packages = with inputs.firefox-addons.packages."x86_64-linux"; [
              stylus
              return-youtube-dislikes
              ublock-origin
              darkreader
              youtube-redux
              translate-web-pages
              steam-database
              protondb-for-steam
              control-panel-for-twitter
              keepassxc-browser

            ];
          };
          ru = {
            id = 1;

            settings = {
              "intl.accept_languages" = "ru-RU, ru, en-US, en";
              "browser.startup.homepage" = "https://ya.ru";
              "browser.search.region" = "RU";
              "browser.search.isUS" = false;
              "distribution.searchplugins.defaultLocale" = "ru-RU";
              "general.useragent.locale" = "ru-RU";
              "privacy.resistFingerprinting" = false;
              "media.peerconnection.enabled" = true;
              "browser.search.suggest.enabled" = true;
            };

            extensions.packages = with inputs.firefox-addons.packages."x86_64-linux"; [
              ublock-origin
              darkreader
              keepassxc-browser
              translate-web-pages
            ];
          };
        };

      };
    };
}
