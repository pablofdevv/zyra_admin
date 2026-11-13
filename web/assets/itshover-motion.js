/**
 * Its Hover icon replacer for zyra_admin
 * Swaps Iconify SVGs for https://www.itshover.com/ icons + motion
 */
(function () {
  'use strict';

  var RULES = [
    { re: /\bspectate\b/i, icon: 'eye-icon', motion: 'blink', color: '#4ade80' },
    { re: /\bwarn\b/i, icon: 'triangle-alert-icon', motion: 'wiggle', color: '#fbbf24' },
    { re: /\bjail\b/i, icon: 'lock-icon', motion: 'snap', color: '#60a5fa' },
    { re: /\bkick\b/i, icon: 'boot-kick', motion: 'kick', color: '#fb923c' },
    { re: /\bban\b/i, icon: 'ban-circle', motion: 'shake', color: '#f87171' },
    { re: /\bkill\b/i, icon: 'skull-emoji', motion: 'slam', color: '#f87171' },
    { re: /\brevive\b/i, icon: 'heart-icon', motion: 'heartbeat', color: '#4ade80' },
    { re: /\bfood\b|\bwater\b/i, icon: 'burger', motion: 'bob', color: '#fb923c' },
    { re: /\bcontrol\b/i, icon: 'gamepad-icon', motion: 'wiggle', color: '#2dd4bf' },
    { re: /\bteleport\b/i, icon: 'expand-icon', motion: 'pop', color: '#c084fc' },
    { re: /\bhandcuff\b/i, icon: 'handcuffs', motion: 'snap', color: '#fb923c' },
    { re: /\bfreeze\b/i, icon: 'snowflake', motion: 'frost', color: '#7dd3fc' },
    { re: /\bslap\b/i, icon: 'hand-heart-icon', motion: 'kick', color: '#fb923c' },
    { re: /\bdelete character\b/i, icon: 'user-slash', motion: 'slam', color: '#f87171' },
    { re: /\btransaction\b/i, icon: 'currency-dollar-icon', motion: 'bob', color: '#4ade80' },
    { re: /\bvehicle keys?\b/i, icon: 'key', motion: 'nudge', color: '#facc15' },
    { re: /\bvehicle spawner\b/i, icon: 'car', motion: 'pop', color: '#c084fc' },
    { re: /\bflip vehicle\b/i, icon: 'car', motion: 'spin', color: '#fb923c' },
    { re: /\bdelete vehicle\b/i, icon: 'car', motion: 'slam', color: '#f87171' },
    { re: /\bvehicles?\b/i, icon: 'car', motion: 'drive', color: '#60a5fa' },
    { re: /\binventory\b/i, icon: 'travel-bag', motion: 'bob', color: '#f472b6' },
    { re: /\bclothing\b/i, icon: 'shirt', motion: 'nudge', color: '#4ade80' },
    { re: /\bexplode\b/i, icon: 'bomb', motion: 'pop', color: '#a3a3a3' },
    { re: /\bburn\b/i, icon: 'flame-icon', motion: 'flicker', color: '#f87171' },
    { re: /\bragdoll\b/i, icon: 'fall', motion: 'tumble', color: '#f87171' },
    { re: /\bupdate job\b|\bjob\b/i, icon: 'briefcase', motion: 'nudge', color: '#a78bfa' },
    { re: /\brouting bucket\b|\bbucket\b/i, icon: 'bucket', motion: 'spin', color: '#a3a3a3' },
    { re: /\bcopy coords\b|\bcoords\b/i, icon: 'map-pin-icon', motion: 'nudge', color: '#f87171' },
    { re: /\bsend message\b|\bmessage\b/i, icon: 'message-circle-icon', motion: 'float', color: '#60a5fa' },
    { re: /\bdiscord\b/i, icon: 'discord-icon', motion: 'float', color: '#5865F2' },
    { re: /\bped model\b|\bchange ped\b/i, icon: 'user-icon', motion: 'nudge', color: '#c084fc' }
  ];

  function icons() {
    return (window.__IH_PACK__ && window.__IH_PACK__.ICONS) || null;
  }

  function labelOf(el) {
    return (
      (el.innerText || el.textContent || '') +
      ' ' +
      (el.getAttribute('aria-label') || '') +
      ' ' +
      (el.getAttribute('title') || '')
    )
      .replace(/\s+/g, ' ')
      .trim();
  }

  function findRule(el) {
    var hay = labelOf(el);
    if (!hay) return null;
    for (var i = 0; i < RULES.length; i++) {
      if (RULES[i].re.test(hay)) return RULES[i];
    }
    return null;
  }

  function buildSvg(icon, color) {
    if (!icon || !icon.parts) return null;
    var parts = icon.parts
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
    var style = color ? ' style="color:' + color + '"' : '';
    return (
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="' +
      (icon.viewBox || '0 0 24 24') +
      '" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="ih-svg ih-target" aria-hidden="true"' +
      style +
      '>' +
      parts +
      '</svg>'
    );
  }

  function apply(el) {
    var pack = icons();
    if (!pack) return;

    var tag = el.tagName;
    var isBtn =
      tag === 'BUTTON' ||
      el.getAttribute('role') === 'button' ||
      (tag === 'A' && el.querySelector('svg'));
    if (!isBtn) return;

    if (el.querySelector('svg.ih-svg')) return;

    var old = el.querySelector('svg');
    if (!old) return;

    var rule = findRule(el);
    if (!rule) {
      old.classList.add('ih-target');
      return;
    }

    var icon = pack[rule.icon];
    var html = buildSvg(icon, rule.color);
    if (!html) return;

    var tmp = document.createElement('span');
    tmp.innerHTML = html;
    var neu = tmp.firstElementChild;
    if (!neu) return;

    old.parentNode.insertBefore(neu, old);
    old.remove();

    el.setAttribute('data-ih', rule.motion || 'pop');
    el.classList.add('ih-btn');
  }

  function scan(root) {
    var scope = root && root.querySelectorAll ? root : document;
    var nodes = scope.querySelectorAll
      ? scope.querySelectorAll('button, [role="button"], a')
      : [];
    for (var i = 0; i < nodes.length; i++) apply(nodes[i]);
    if (root && root.matches) {
      try {
        if (root.matches('button, [role="button"], a')) apply(root);
      } catch (e) {}
    }
  }

  function boot() {
    if (!icons()) {
      setTimeout(boot, 40);
      return;
    }
    scan(document);
    var app = document.getElementById('app') || document.body;
    if (!window.MutationObserver || !app) return;

    var timer = null;
    var obs = new MutationObserver(function (mutations) {
      if (timer) return;
      timer = setTimeout(function () {
        timer = null;
        for (var i = 0; i < mutations.length; i++) {
          var m = mutations[i];
          if (m.type !== 'childList') continue;
          for (var j = 0; j < m.addedNodes.length; j++) {
            var n = m.addedNodes[j];
            if (n.nodeType === 1) scan(n);
          }
        }
      }, 50);
    });
    obs.observe(app, { childList: true, subtree: true });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot);
  } else {
    boot();
  }
})();
