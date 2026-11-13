/**
 * Players list — detect connected-player cards and make the whole row clickable.
 * CEF often only hits the name text; we expand hit-testing to the full card.
 */
(function () {
  'use strict';

  function inRect(x, y, r) {
    return x >= r.left && x <= r.right && y >= r.top && y <= r.bottom;
  }

  function textOf(el) {
    return ((el && (el.innerText || el.textContent)) || '').replace(/\s+/g, ' ').trim();
  }

  function looksLikePlayerCard(btn) {
    if (!btn || !btn.tagName || btn.tagName.toLowerCase() !== 'button') return false;
    if (btn.closest('aside') || btn.closest('#zyra-panel-header')) return false;
    // Skip obvious action buttons in the detail pane
    if (btn.closest('[data-za-foot]')) return false;

    var t = textOf(btn);
    if (!t || t.length > 120) return false;

    var r = btn.getBoundingClientRect();
    if (!r.width || !r.height) return false;
    if (r.height < 24 || r.height > 110) return false;
    if (r.width < 90) return false;

    // Connected player rows usually look like: "12 Name" / "1 Name (TÚ)" / "3 Name (YOU)"
    if (/^\d{1,5}\b/.test(t)) return true;
    // Fallback: row with a small numeric badge child + a name
    var badge = btn.querySelector('span, div, p');
    if (badge) {
      var bt = textOf(badge);
      if (/^\d{1,5}$/.test(bt) && t.length > bt.length + 1) return true;
    }
    return false;
  }

  function findPlayerListRoot() {
    var main = document.querySelector('.panel-size main') || document.querySelector('main');
    if (!main) return null;
    // Prefer a narrow left column that contains several player-like buttons
    var candidates = main.querySelectorAll('.overflow-y-auto, .overflow-auto, [class*="overflow-y"]');
    var best = null;
    var bestCount = 0;
    for (var i = 0; i < candidates.length; i++) {
      var box = candidates[i];
      var br = box.getBoundingClientRect();
      if (br.width < 120 || br.width > 420) continue;
      var count = 0;
      var buttons = box.querySelectorAll('button');
      for (var j = 0; j < buttons.length; j++) {
        if (looksLikePlayerCard(buttons[j])) count++;
      }
      if (count > bestCount) {
        bestCount = count;
        best = box;
      }
    }
    return best || main;
  }

  function findCards() {
    var root = findPlayerListRoot();
    if (!root) return [];
    var nodes = root.querySelectorAll('button');
    var out = [];
    for (var i = 0; i < nodes.length; i++) {
      if (looksLikePlayerCard(nodes[i])) out.push(nodes[i]);
    }
    // If list root found nothing, scan whole main once
    if (!out.length) {
      var main = document.querySelector('.panel-size main') || document.querySelector('main');
      if (!main || main === root) return out;
      nodes = main.querySelectorAll('button');
      for (i = 0; i < nodes.length; i++) {
        if (looksLikePlayerCard(nodes[i])) out.push(nodes[i]);
      }
    }
    return out;
  }

  function tagCards() {
    var cards = findCards();
    for (var i = 0; i < cards.length; i++) {
      cards[i].classList.add('za-player-card');
      cards[i].setAttribute('data-za-player', '1');
      cards[i].style.cursor = 'pointer';
      // Ensure the painted row is fully clickable
      cards[i].style.width = '100%';
      cards[i].style.boxSizing = 'border-box';
      var kids = cards[i].querySelectorAll('*');
      for (var k = 0; k < kids.length; k++) {
        kids[k].style.pointerEvents = 'none';
      }
    }
    return cards;
  }

  function hitCard(x, y, cards) {
    var best = null;
    var bestArea = Infinity;
    for (var i = 0; i < cards.length; i++) {
      var btn = cards[i];
      var wrap = btn.parentElement;
      var targets = [btn];
      if (wrap && wrap !== document.body && !wrap.closest('aside')) {
        var wr = wrap.getBoundingClientRect();
        var br = btn.getBoundingClientRect();
        if (wr.width >= br.width - 2 && wr.height >= br.height - 2 &&
            wr.width <= br.width + 64 && wr.height <= br.height + 64) {
          targets.push(wrap);
        }
      }
      for (var t = 0; t < targets.length; t++) {
        var r = targets[t].getBoundingClientRect();
        // Slightly expand hit box so near-misses still count
        var pad = 2;
        var er = {
          left: r.left - pad,
          right: r.right + pad,
          top: r.top - pad,
          bottom: r.bottom + pad
        };
        if (!inRect(x, y, er)) continue;
        var area = r.width * r.height;
        if (area < bestArea) {
          bestArea = area;
          best = btn;
        }
      }
    }
    return best;
  }

  var swallowUntil = 0;

  function onDown(e) {
    if (e.button !== undefined && e.button !== 0) return;
    if (e.target && e.target.closest) {
      if (e.target.closest('aside') || e.target.closest('#zyra-panel-header')) return;
      if (e.target.closest('input, textarea, select, [contenteditable="true"]')) return;
    }

    var cards = tagCards();
    if (!cards.length) return;

    var hit = hitCard(e.clientX, e.clientY, cards);
    if (!hit) return;

    // Already on the button — native path is fine
    if (e.target === hit || (hit.contains && hit.contains(e.target))) return;

    try {
      hit.click();
    } catch (err) {}
    swallowUntil = Date.now() + 350;
    e.preventDefault();
    e.stopImmediatePropagation();
  }

  function onClick(e) {
    if (Date.now() > swallowUntil) return;
    if (e.target && e.target.closest) {
      if (e.target.closest('aside') || e.target.closest('#zyra-panel-header')) return;
      if (e.target.closest('input, textarea, select, [contenteditable="true"]')) return;
    }
    var cards = findCards();
    if (!hitCard(e.clientX, e.clientY, cards)) return;
    e.preventDefault();
    e.stopImmediatePropagation();
  }

  document.addEventListener('mousedown', onDown, true);
  document.addEventListener('click', onClick, true);

  setInterval(tagCards, 1000);
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', tagCards);
  else tagCards();
})();
