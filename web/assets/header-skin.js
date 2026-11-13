/**
 * Panel header helper — za-header-ready + hide WEB PANEL label.
 */
(function () {
  'use strict';
  var WEB_PANEL_RE = /web\s*panel/i;
  var timer = null;

  function hideWebPanelButtons(root) {
    if (!root) return;
    var nodes = root.querySelectorAll('button, a, span');
    for (var i = 0; i < nodes.length; i++) {
      var el = nodes[i];
      var text = (el.textContent || '').replace(/\s+/g, ' ').trim();
      if (!WEB_PANEL_RE.test(text)) continue;
      el.classList.add('za-hide-web-panel');
      el.setAttribute('hidden', 'hidden');
      el.style.display = 'none';
    }
  }

  function enhance() {
    var header = document.getElementById('zyra-panel-header');
    if (!header) return false;
    header.classList.add('za-header-ready');
    hideWebPanelButtons(header);
    return true;
  }

  function schedule() {
    if (timer) return;
    timer = setTimeout(function () { timer = null; enhance(); }, 150);
  }

  var tries = 0;
  function boot() {
    tries++;
    if (enhance()) return;
    if (tries < 40) setTimeout(boot, 250);
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
  else boot();

  window.addEventListener('message', function (ev) {
    var d = ev && ev.data;
    if (!d) return;
    if (d.action === 'openPanel' || d.action === 'open') {
      setTimeout(enhance, 40);
      setTimeout(enhance, 200);
    }
  });

  if (window.MutationObserver) {
    var app = document.getElementById('app');
    if (app) new MutationObserver(schedule).observe(app, { childList: true, subtree: false });
  }
})();
