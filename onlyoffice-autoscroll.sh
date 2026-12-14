#!/bin/bash
# Adds middle-click autoscroll to the ONLYOFFICE Desktop Editors Flatpak (Document editor).
# Unofficial; not made or endorsed by ONLYOFFICE. License: AGPL-3.0 (see LICENSE).
#   Install:  sudo bash onlyoffice-autoscroll.sh
#   Remove:   sudo bash onlyoffice-autoscroll.sh remove
set -euo pipefail
APP=org.onlyoffice.desktopeditors
JS=autoscroll.js
TAG="<script src=\"$JS\"></script>"
TAG_RE='<script src="autoscroll\.js"></script>'

ROOT="${ONLYOFFICE_DIR:-$(flatpak info --show-location "$APP")}"
mapfile -t PAGES < <(find "$ROOT" -type f -path '*/web-apps/apps/documenteditor/main/index.html')
[ "${#PAGES[@]}" -gt 0 ] || { echo "Could not find the Document editor inside $ROOT. Nothing was changed."; exit 1; }

# Write a new file and swap it in, so Flatpak's stored original is never edited in place.
replace_with() { cp -p "$1" "$1.new"; cat > "$1.new"; mv -f "$1.new" "$1"; }

if [ "${1:-}" = "remove" ]; then
  for page in "${PAGES[@]}"; do
    dir=$(dirname "$page")
    for f in "$dir"/index.html "$dir"/index_loader.html; do
      [ -f "$f" ] || continue
      grep -q "$TAG_RE" "$f" && sed "s#$TAG_RE##g" "$f" | replace_with "$f"
      rm -f "$f.orig"   # backup left by older versions of this script
    done
    rm -f "$dir/$JS"
  done
  echo "Removed. Restart ONLYOFFICE."
  exit 0
fi

write_js() { cat > "$1" <<'JS'
(function () {
  'use strict';
  // Middle-click on the page to start autoscroll; move the mouse away from the anchor to scroll.
  // Click, Esc, a key press or the wheel stops it. Hold the button and drag for temporary autoscroll.
  // Scrolling is done by sending the editor the same wheel events a mouse wheel would.
  var DEAD = 12, GAIN = 10, MAX = 4000, EAT = 400;
  var active = false, held = false, moved = false, pressing = false, eatUntil = 0;
  var ax = 0, ay = 0, mx = 0, my = 0, accX = 0, accY = 0, last = 0, raf = 0;
  var icon = null, note = null, verified = false, misses = 0;

  function target() { return document.getElementById('id_main'); }
  function inPage(t) {
    return !!(t && t.closest && t.closest('#id_main_view') &&
      !t.closest('#id_vertical_scroll, #id_horizontal_scroll, #id_panel_right, #id_panel_bottom'));
  }
  function swallow(e) { e.preventDefault(); e.stopImmediatePropagation(); }
  function speed(d) { var a = Math.abs(d) - DEAD; return a <= 0 ? 0 : (d < 0 ? -1 : 1) * Math.min(MAX, a * GAIN); }
  function whole(v) { return v < 0 ? Math.ceil(v) : Math.floor(v); }

  function toast(x, y, text) {
    if (!note) {
      note = document.createElement('div');
      note.style.cssText = 'position:fixed;z-index:1000;padding:4px 8px;border-radius:4px;font:12px sans-serif;pointer-events:none;' +
        'border:1px solid var(--border-toolbar,#999);background:var(--background-toolbar,#fff);color:var(--text-normal,#333)';
      document.body.appendChild(note);
    }
    note.textContent = text;
    note.style.left = x + 'px';
    note.style.top = y + 'px';
    note.style.display = 'block';
    clearTimeout(note.timer);
    note.timer = setTimeout(function () { note.style.display = 'none'; }, 3000);
  }

  function showIcon() {
    if (!icon) {
      var st = document.createElement('style');
      st.textContent = 'html.oo-autoscroll,html.oo-autoscroll *{cursor:all-scroll !important}';
      document.head.appendChild(st);
      icon = document.createElement('div');
      icon.id = 'autoscroll-anchor';
      icon.style.cssText = 'position:fixed;z-index:1000;width:28px;height:28px;margin:-14px 0 0 -14px;border-radius:50%;' +
        'pointer-events:none;box-sizing:border-box;border:1px solid var(--border-toolbar,#999);' +
        'background:var(--background-toolbar,#fff);color:var(--text-normal,#333);opacity:.92;box-shadow:0 1px 4px rgba(0,0,0,.3)';
      icon.innerHTML = '<svg width="26" height="26" viewBox="0 0 28 28" fill="currentColor"><circle cx="14" cy="14" r="2.5"/>' +
        '<path d="M14 4l-4 5h8zM14 24l-4-5h8z"/></svg>';
      document.body.appendChild(icon);
    }
    icon.style.left = ax + 'px';
    icon.style.top = ay + 'px';
    icon.style.display = 'block';
  }

  // Send the editor a wheel event worth dx / dy pixels. Returns true if the editor handled it.
  function scrollBy(dx, dy) {
    var el = target();
    if (!el) return false;
    // The editor reads the old-style wheelDelta values: 120 units = 45 pixels, negative = down.
    var wx = dx ? -(dx + (dx > 0 ? 0.01 : -0.01)) * 120 / 45 : 0;
    var wy = dy ? -(dy + (dy > 0 ? 0.01 : -0.01)) * 120 / 45 : 0;
    var ev = new WheelEvent('mousewheel', { bubbles: true, cancelable: true, deltaMode: 0, deltaX: dx, deltaY: dy });
    Object.defineProperty(ev, 'wheelDelta', { value: dy ? wy : wx });
    Object.defineProperty(ev, 'wheelDeltaX', { value: wx });
    Object.defineProperty(ev, 'wheelDeltaY', { value: wy });
    return !el.dispatchEvent(ev);
  }
  function send(dx, dy) {
    if (scrollBy(dx, dy)) { verified = true; misses = 0; }
    else if (!verified && ++misses >= 10) {
      exit();
      toast(ax, ay, 'Autoscroll: the editor did not respond to scrolling');
    }
  }
  function frame(now) {
    if (!active) return;
    raf = requestAnimationFrame(frame);
    var dt = Math.min(now - last, 50) / 1000;
    last = now;
    accY += speed(my - ay) * dt;
    accX += speed(mx - ax) * dt;
    var dy = whole(accY), dx = whole(accX);
    accY -= dy;
    accX -= dx;
    if (dy) send(0, dy);
    if (active && dx) send(dx, 0);
  }
  function start(e) {
    ax = mx = e.clientX; ay = my = e.clientY;
    accX = accY = 0; moved = false; held = true; verified = false; misses = 0;
    showIcon();
    document.documentElement.classList.add('oo-autoscroll');
    active = true;
    last = performance.now();
    raf = requestAnimationFrame(frame);
  }
  function exit() {
    active = held = false;
    cancelAnimationFrame(raf);
    if (icon) icon.style.display = 'none';
    document.documentElement.classList.remove('oo-autoscroll');
  }

  function onDown(e) {
    if (e.type === 'mousedown' && pressing) return swallow(e);  // same press, already handled
    if (active) { exit(); pressing = true; swallow(e); return; }
    if (e.button === 1 && inPage(e.target)) {
      if (target()) { start(e); pressing = true; swallow(e); return; }
      toast(e.clientX, e.clientY, 'Autoscroll could not find the editor');
    }
    pressing = false;
    if (e.type === 'pointerdown') eatUntil = 0;
  }
  function onUp(e) {
    if (!pressing) return;
    swallow(e);
    pressing = false;
    eatUntil = Date.now() + EAT;
    if (held && e.button === 1) { held = false; if (moved) exit(); }
  }
  // Pointer events and plain mouse events are both handled, in case one kind does not arrive.
  ['pointerdown', 'mousedown'].forEach(function (t) { window.addEventListener(t, onDown, true); });
  ['pointerup', 'mouseup'].forEach(function (t) { window.addEventListener(t, onUp, true); });
  window.addEventListener('pointercancel', function () { pressing = held = false; }, true);
  // The rest of that press (mouse events, click, context menu) must not reach the editor either.
  ['mouseup', 'click', 'auxclick', 'dblclick', 'contextmenu'].forEach(function (t) {
    window.addEventListener(t, function (e) { if (pressing || Date.now() < eatUntil) swallow(e); }, true);
  });
  window.addEventListener('pointermove', function (e) {
    mx = e.clientX; my = e.clientY;
    if (held && Math.hypot(mx - ax, my - ay) > DEAD) moved = true;
  }, { capture: true, passive: true });
  window.addEventListener('keydown', function (e) {
    if (!active) return;
    if (e.key === 'Escape') swallow(e);
    exit();
  }, true);
  window.addEventListener('wheel', function () { if (active) exit(); }, { capture: true, passive: true });
  window.addEventListener('blur', function () { setTimeout(function () { if (!document.hasFocus()) exit(); }, 100); });
  document.addEventListener('visibilitychange', exit);
})();
JS
}

for page in "${PAGES[@]}"; do
  dir=$(dirname "$page")
  write_js "$dir/$JS"; chmod 644 "$dir/$JS"
  for f in "$dir"/index.html "$dir"/index_loader.html; do
    [ -f "$f" ] || continue
    grep -q '</body>' "$f" || { echo "Unexpected file layout: $f was not changed."; continue; }
    sed "s#$TAG_RE##g" "$f" | sed "s|</body>|$TAG</body>|" | replace_with "$f"
  done
done

for page in "${PAGES[@]}"; do
  grep -q "$TAG_RE" "$page" || { echo "Install failed: $page was not changed."; exit 1; }
done
echo "Installed in ${#PAGES[@]} editor. Close ONLYOFFICE completely, then open it again."
