/* Лаборатория IE: свойства ActiveX-объекта и компонента Active Desktop.
   Только ES3: скрипт работает в IE6-8, поэтому без forEach, indexOf, JSON и висящих запятых. */
(function () {
    var L = window.IE_LAB;
    var DESKTOP = { path: '/?desktop=1', type: 'website', left: 20, top: 20, width: 220, height: 280 };

    function setText(id, text) {
        var el = document.getElementById(id);
        if (el) {
            el.innerText = text;
        }
    }

    function desktopUrl() {
        return location.protocol + '//' + location.host + DESKTOP.path;
    }

    function showPlayer() {
        var player = document.getElementById('wmp');
        var version = null;
        try {
            version = player.versionInfo;
        } catch (e) {
            version = null;
        }
        if (!version) {
            setText('pa-version', L.not_installed);
            return;
        }
        setText('pa-version', version);
        setText('pa-state', player.playState + ' (' + L.states[player.playState] + ')');
        setText('pa-url', player.URL);
        setText('pa-volume', player.settings.volume);
    }

    function addToDesktop() {
        var status = L.requested;
        try {
            window.external.AddDesktopComponent(desktopUrl(), DESKTOP.type, DESKTOP.left, DESKTOP.top, DESKTOP.width, DESKTOP.height);
        } catch (e) {
            status = L.unavailable;
        }
        setText('pd-status', status);
        return false;
    }

    setText('pd-url', desktopUrl());
    setText('pd-type', DESKTOP.type);
    setText('pd-pos', DESKTOP.left + ', ' + DESKTOP.top);
    setText('pd-size', DESKTOP.width + ' x ' + DESKTOP.height);
    setText('pd-status', L.not_requested);
    document.getElementById('ad-add').onclick = addToDesktop;

    showPlayer();
    window.setInterval(showPlayer, 1000);
}());
