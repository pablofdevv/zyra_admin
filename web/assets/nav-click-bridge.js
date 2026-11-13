/**
 * Sidebar clicks — rect hit-test (CEF breaks pointer events with CSS transform).
 * Works even when main intercepts the event target.
 */
(function () {
  'use strict';

  // After synthetic click on theme/dark/exit, swallow the real click
  // that would toggle dark mode twice (looks like it never sticks).
  var swallowUntil = 0;

  var ALLOWED = {
    home: 1,
    players: 1,
    monitoring: 1,
    moderation: 1,
    chats: 1,
    staff: 1,
    console: 1,
    events: 1,
    statistics: 1,
    logs: 1,
    items: 1,
    vehicles: 1,
    blips: 1,
    props: 1,
    developer: 1,
    help: 1,
    settings: 1
  };

  var LABEL_MAP = {
    inicio: 'home',
    jugadores: 'players',
    monitoreo: 'monitoring',
    moderacion: 'moderation',
    chats: 'chats',
    personal: 'staff',
    consola: 'console',
    eventos: 'events',
    estadisticas: 'statistics',
    registros: 'logs',
    items: 'items',
    vehiculos: 'vehicles',
    blips: 'blips',
    props: 'props',
    desarrollador: 'developer',
    ayuda: 'help',
    ajustes: 'settings'
  };

  function norm(text) {
    return (text || '')
      .replace(/\s+/g, ' ')
      .trim()
      .toLowerCase()
      .normalize('NFD')
      .replace(/[\u0300-\u036f]/g, '');
  }

  function navigate(key) {
    if (!key || !ALLOWED[key]) return false;
    try {
      if (typeof window.__ZYRA_NAV__ === 'function') {
        window.__ZYRA_NAV__(key);
        return true;
      }
      if (window.__ZYRA_QX__ && typeof window.__ZYRA_QX__.set === 'function') {
        window.__ZYRA_QX__.set(key);
        return true;
      }
    } catch (e) {}
    return false;
  }

  function getAside() {
    return document.querySelector('aside');
  }

  function inRect(x, y, r) {
    return x >= r.left && x <= r.right && y >= r.top && y <= r.bottom;
  }

  function findButtonAt(x, y, aside) {
    var nodes = aside.querySelectorAll('button, a[href], [role="button"]');
    var best = null;
    var bestArea = Infinity;
    for (var i = 0; i < nodes.length; i++) {
      var el = nodes[i];
      if (el.offsetParent === null && el !== document.body) continue;
      var style = window.getComputedStyle(el);
      if (style.display === 'none' || style.visibility === 'hidden' || style.pointerEvents === 'none') continue;
      var r = el.getBoundingClientRect();
      if (!r.width || !r.height) continue;
      if (!inRect(x, y, r)) continue;
      var area = r.width * r.height;
      if (area < bestArea) {
        bestArea = area;
        best = el;
      }
    }
    return best;
  }

  function resolveKey(el) {
    if (!el) return null;
    var nav = el.closest('[data-nav]');
    if (nav) return nav.getAttribute('data-nav');
    var row = el.closest('[data-nav-row]');
    if (row) return row.getAttribute('data-nav-row');
    var foot = el.closest('[data-za-foot]');
    if (foot) {
      var kind = foot.getAttribute('data-za-foot');
      if (kind === 'settings') return 'settings';
      if (kind === 'help') return 'help';
    }
    var label = norm(el.innerText || el.textContent || '');
    return LABEL_MAP[label] || null;
  }

  function isNativeOnly(el) {
    return !!(
      el &&
      el.closest &&
      el.closest('[data-za-foot="theme"], [data-za-foot="dark"], [data-za-foot="exit"], [name="theme-selector"]')
    );
  }

  function handle(e) {
    if (e.button !== undefined && e.button !== 0) return;
    var aside = getAside();
    if (!aside) return;

    var ar = aside.getBoundingClientRect();
    if (!inRect(e.clientX, e.clientY, ar)) return;

    var btn = findButtonAt(e.clientX, e.clientY, aside);
    if (!btn) return;

    if (isNativeOnly(btn)) {
      try {
        btn.click();
      } catch (err) {}
      swallowUntil = Date.now() + 400;
      e.preventDefault();
      e.stopImmediatePropagation();
      return;
    }

    var key = resolveKey(btn);
    if (key && navigate(key)) {
      e.preventDefault();
      e.stopImmediatePropagation();
      return;
    }

    try {
      btn.click();
    } catch (err2) {}
    e.preventDefault();
    e.stopImmediatePropagation();
  }

  function swallowRealClick(e) {
    if (Date.now() > swallowUntil) return;
    var aside = getAside();
    if (!aside) return;
    var ar = aside.getBoundingClientRect();
    if (!inRect(e.clientX, e.clientY, ar)) return;
    var btn = findButtonAt(e.clientX, e.clientY, aside);
    if (!isNativeOnly(btn)) return;
    e.preventDefault();
    e.stopImmediatePropagation();
  }

  document.addEventListener('mousedown', handle, true);
  document.addEventListener('click', swallowRealClick, true);
})();
