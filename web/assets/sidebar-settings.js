/**
 * Sidebar settings footer — compact AJUSTES block
 * Temas / Modo Oscuro / Ajustes / Ayuda / Salir + perfil con ItsHover user-icon
 */
(function () {
  'use strict';

  var busy = false;

  function textOf(el) {
    return ((el && (el.innerText || el.textContent)) || '').replace(/\s+/g, ' ').trim().toLowerCase();
  }

  function findFooter() {
    var aside = document.querySelector('aside');
    if (!aside) return null;

    var grid = aside.querySelector('.grid.h-full');
    if (!grid) return null;

    var kids = grid.children;
    for (var i = kids.length - 1; i >= 0; i--) {
      var el = kids[i];
      if (!el || !el.classList) continue;
      if (el.classList.contains('za-brand-slot')) continue;
      if (el.classList.contains('flex-grow')) continue;
      if (el.classList.contains('mb-2') && el.classList.contains('mt-1')) return el;
      var t = textOf(el);
      if (/temas|theme|modo\s*oscuro|salir|exit|ajustes|settings/i.test(t)) return el;
    }

    return grid.lastElementChild;
  }

  function classifyRow(row) {
    var t = textOf(row);
    if (!t) return null;
    if (/zyra\s*store|branding/.test(t) && !/tema|theme|ajustes|settings|salir|exit/.test(t)) return 'store';
    if (/\btemas?\b|\btheme\b/.test(t)) return 'theme';
    if (/modo\s*oscuro|dark\s*mode/.test(t)) return 'dark';
    if (/^ayuda\b|\bhelp\b/.test(t)) return 'help';
    if (/ajustes|configuraci|settings/.test(t)) return 'settings';
    if (/^salir\b|\bexit\b/.test(t)) return 'exit';
    if (row.querySelector('[name="theme-selector"]')) return 'theme';
    return null;
  }

  function pickName() {
    var header = document.getElementById('zyra-panel-header') || document.querySelector('header') || document.body;
    var img =
      header.querySelector('img.size-10.rounded-full') ||
      header.querySelector('img[alt="Avatar"]') ||
      header.querySelector('img.rounded-full.object-cover') ||
      document.querySelector('#app img.size-10.rounded-full');

    if (img) {
      var wrap = img.closest('button, div, a') || img.parentElement;
      if (wrap) {
        var texts = wrap.querySelectorAll('p, span, div');
        for (var i = 0; i < texts.length; i++) {
          var tx = (texts[i].innerText || '').trim();
          if (!tx || tx.length < 2 || tx.length > 32) continue;
          if (/online|offline|en línea|duty|uptime|admin|staff|conectado/i.test(tx)) continue;
          if (/^\d/.test(tx)) continue;
          return tx;
        }
      }
    }
    return 'Admin';
  }

  function userIconSvg() {
    var pack = window.__IH_PACK__ && window.__IH_PACK__.ICONS;
    var icon = pack && pack['user-icon'];
    var partsHtml = '';
    if (icon && icon.parts) {
      partsHtml = icon.parts
        .map(function (p) {
          if (p.tag === 'circle') {
            return (
              '<circle class="' +
              (p.className || '') +
              '" cx="' +
              p.cx +
              '" cy="' +
              p.cy +
              '" r="' +
              p.r +
              '"></circle>'
            );
          }
          return '<path class="' + (p.className || '') + '" d="' + p.d + '"></path>';
        })
        .join('');
    } else {
      // Fallback paths matching ItsHover / Lucide user-icon
      partsHtml =
        '<path d="M8 7a4 4 0 1 0 8 0a4 4 0 0 0 -8 0"></path>' +
        '<path d="M6 21v-2a4 4 0 0 1 4 -4h4a4 4 0 0 1 4 4v2"></path>';
    }

    return (
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" ' +
      'stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" ' +
      'class="za-user-icon-svg" aria-hidden="true">' +
      '<g class="user-avatar">' +
      partsHtml +
      '</g></svg>'
    );
  }

  function ensureProfile(footer) {
    var existing = footer.querySelector('.za-user-card');
    var name = pickName();
    if (existing) {
      var n = existing.querySelector('.za-user-name');
      if (n) n.textContent = name;
      if (!existing.querySelector('.za-user-icon-svg')) {
        var slot = existing.querySelector('.za-user-avatar');
        if (slot) slot.innerHTML = userIconSvg();
      }
      return existing;
    }

    var card = document.createElement('div');
    card.className = 'za-user-card';
    card.innerHTML =
      '<span class="za-user-avatar" aria-hidden="true">' +
      userIconSvg() +
      '</span>' +
      '<div class="za-user-meta">' +
      '<div class="za-user-top"><span class="za-user-name"></span><span class="za-user-badge">ADMIN</span></div>' +
      '<div class="za-user-status"><span class="za-user-dot"></span><span>En línea</span></div>' +
      '</div>';

    card.querySelector('.za-user-name').textContent = name;
    footer.appendChild(card);
    return card;
  }

  function enhance() {
    if (busy) return false;
    var footer = findFooter();
    if (!footer) return false;

    busy = true;
    try {
      footer.classList.add('za-settings-footer');
      footer.setAttribute('data-za-settings', '1');

      // Remove old minimize control if present
      Array.prototype.slice.call(footer.querySelectorAll('.za-collapse-btn')).forEach(function (el) {
        el.remove();
      });
      document.documentElement.classList.remove('za-sidebar-collapsed');

      // Remove AJUSTES section label if it was added previously
      Array.prototype.slice
        .call(footer.querySelectorAll(':scope > .za-nav-cat[data-cat="settings"]'))
        .forEach(function (el) {
          el.remove();
        });

      var map = {};
      Array.prototype.slice.call(footer.children).forEach(function (row) {
        if (row.classList && row.classList.contains('za-nav-cat')) return;
        if (row.classList && row.classList.contains('za-user-card')) return;
        var kind = classifyRow(row);
        if (!kind) return;
        row.setAttribute('data-za-foot', kind);
        map[kind] = row;
      });

      if (map.store) map.store.style.display = 'none';

      var order = ['theme', 'dark', 'settings', 'help', 'exit'];
      order.forEach(function (key) {
        var row = map[key];
        if (row) footer.appendChild(row);
      });

      if (map.settings) map.settings.setAttribute('data-nav', 'settings');
      if (map.help) map.help.setAttribute('data-nav', 'help');

      footer.appendChild(ensureProfile(footer));
    } finally {
      busy = false;
    }
    return true;
  }

  var tries = 0;
  function boot() {
    tries++;
    if (enhance()) {
      setInterval(function () {
        var footer = document.querySelector('.za-settings-footer');
        if (footer) ensureProfile(footer);
      }, 4000);
      return;
    }
    if (tries < 60) setTimeout(boot, 250);
  }

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
  else boot();

  var t = null;
  if (window.MutationObserver) {
    new MutationObserver(function () {
      if (busy) return;
      if (document.querySelector('.za-settings-footer[data-za-settings="1"]')) return;
      if (t) return;
      t = setTimeout(function () {
        t = null;
        enhance();
      }, 500);
    }).observe(document.getElementById('app') || document.documentElement, { childList: true, subtree: true });
  }
})();
