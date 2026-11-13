/**
 * Quick Menu appearance enhancer — mouse focus + Zyra branding
 */
(function () {
  'use strict';

  function resourceName() {
    try {
      if (typeof window.GetParentResourceName === 'function') {
        return window.GetParentResourceName();
      }
    } catch (e) {}
    return 'zyra_admin';
  }

  function ensureMouse() {
    var menu = document.querySelector('.menu-size');
    if (!menu) return;
    var wrap = menu.parentElement;
    if (wrap && wrap.classList.contains('menu-hide')) return;

    try {
      fetch('https://' + resourceName() + '/zyraEnsureMouse', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: '{}'
      }).catch(function () {});
    } catch (e) {}
  }

  function enhance() {
    var menu = document.querySelector('.menu-size');
    if (!menu) return false;

    menu.classList.add('za-quickmenu');

    var h1 = menu.querySelector('header h1');
    if (h1) h1.classList.add('za-qm-title');

    var footer = menu.querySelector(':scope > div.border-t, :scope > .border-t');
    if (!footer) {
      var kids = menu.children;
      footer = kids[kids.length - 1];
    }
    if (footer && !footer.querySelector('.za-qm-brand')) {
      var brand = document.createElement('span');
      brand.className = 'za-qm-brand';
      brand.textContent = 'ZYRA STAFF';
      footer.appendChild(brand);
      var svg = footer.querySelector('svg');
      if (svg) svg.style.display = 'none';
    } else if (footer) {
      var existing = footer.querySelector('.za-qm-brand');
      if (existing) existing.textContent = 'ZYRA STAFF';
    }

    var tabs = menu.querySelector('.grid-cols-4');
    if (tabs) tabs.classList.add('za-qm-tabs');

    menu.querySelectorAll('[id^="zyra-quick-action-"]').forEach(function (el) {
      el.classList.add('za-qm-row');
    });

    ensureMouse();
    watchMenuRows(menu);
    return true;
  }

  var tries = 0;
  var menuObserver = null;
  var menuObsTimer = null;

  function disconnectMenuObserver() {
    if (menuObserver) {
      menuObserver.disconnect();
      menuObserver = null;
    }
    if (menuObsTimer) {
      clearTimeout(menuObsTimer);
      menuObsTimer = null;
    }
  }

  function syncMenuRows(menu) {
    if (!menu) return;
    var wrap = menu.parentElement;
    if (wrap && wrap.classList.contains('menu-hide')) return;

    if (!menu.classList.contains('za-quickmenu') || !menu.querySelector('.za-qm-brand')) {
      enhance();
      return;
    }

    menu.querySelectorAll('[id^="zyra-quick-action-"]:not(.za-qm-row)').forEach(function (el) {
      el.classList.add('za-qm-row');
    });
  }

  function watchMenuRows(menu) {
    if (!window.MutationObserver || !menu) return;
    disconnectMenuObserver();
    menuObserver = new MutationObserver(function () {
      if (menuObsTimer) return;
      menuObsTimer = setTimeout(function () {
        menuObsTimer = null;
        syncMenuRows(menu);
      }, 50);
    });
    menuObserver.observe(menu, { childList: true, subtree: true });
  }

  function boot() {
    tries++;
    if (enhance()) return;
    if (tries < 40) setTimeout(boot, 250);
  }

  window.addEventListener('message', function (ev) {
    var d = ev && ev.data;
    if (!d) return;
    if (d.action === 'openMenu') {
      setTimeout(enhance, 40);
      setTimeout(ensureMouse, 60);
      setTimeout(ensureMouse, 200);
    } else if (d.action === 'closeMenu') {
      disconnectMenuObserver();
    } else if (d.action === 'hasCursor' && d.data === true) {
      setTimeout(ensureMouse, 30);
    }
  });

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
  else boot();
})();
