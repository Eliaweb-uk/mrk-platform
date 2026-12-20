/* MRK Platform (Eliaweb) 10.4.1.5 - show/hide button for DNN's Persona Bar (the dark admin bar, #personaBar-iframe), on every
 * site whatever its theme. Ported from the MRKeliawebModern Skin 2.37.6 button (same states, same storage, same look), which
 * steps aside when window.MRKPlatformPbt is true. Loaded only for signed-in users who can see the bar; visitors get nothing.
 * Server side: DotNetNuke.UI.MrkPersonaBarToggle writes window.MRKPbt and the CSS in <head>; "hidden always" is saved in
 * the user's DNN profile through /API/InternalServices/MrkPersonaBar/Mode.
 * States: ''        shown (default)
 *         'session' hidden for this sign-in: localStorage entry tied to the sign-in mark c.s (cookie ew-pbl, new at every
 *                   sign-in and removed at log out), so it ends at log out and the next sign-in shows the bar again
 *         'always'  hidden always: the user's DNN personalization profile; when the server cannot be reached the browser
 *                   keeps it per user (localStorage, key with the user id)
 * Click = shown <-> hidden for this sign-in (from 'always' a click shows the bar and clears 'always').
 * Long-press, right-click, Shift+Enter, Shift+F10 or the context-menu key = small menu with the three states.
 * Site setting MrkPersonaBarToggle=False or appSetting DisableMrkPersonaBarToggle=true turns it off. */
(function () {
  'use strict';
  var w = window, d = document, h = d.documentElement, c = w.MRKPbt;
  if (!c || w.MRKPbtReady) return;
  w.MRKPbtReady = true;
  var KEY = 'ew-pbt:' + c.p + ':' + c.u;
  var lang = c.lang || 'en';
  var state = c.m0 || '';
  var side = 'left', barW = 80, frame = null, btn = null, menu = null, peek = false, pressTimer = 0, pressed = false, raf = 0;
  var reduce = w.matchMedia && w.matchMedia('(prefers-reduced-motion: reduce)');

  var TXT = {
    hide: ['Hide the admin bar', 'پنهان کردن نوار مدیریت', 'إخفاء شريط الإدارة'],
    show: ['Show the admin bar', 'نمایش نوار مدیریت', 'إظهار شريط الإدارة'],
    more: ['long-press or right-click: more choices', 'نگه‌داشتن یا راست‌کلیک: گزینه‌های بیشتر', 'الضغط المطوّل أو النقر الأيمن: خيارات أكثر'],
    title: ['Admin bar', 'نوار مدیریت', 'شريط الإدارة'],
    shown: ['Shown', 'نمایش', 'ظاهر'],
    shownSub: ['The default', 'حالت پیش‌فرض', 'الافتراضي'],
    session: ['Hidden for this sign-in', 'پنهان تا خروج از حساب', 'مخفي حتى تسجيل الخروج'],
    sessionSub: ['Back at the next sign-in', 'با ورود بعدی برمی‌گردد', 'يعود عند تسجيل الدخول التالي'],
    always: ['Hidden always', 'همیشه پنهان', 'مخفي دائمًا'],
    alwaysSub: ['Until you turn it back on', 'تا وقتی خودتان روشنش کنید', 'حتى تعيد تشغيله']
  };
  function t(k) { var a = TXT[k]; return lang === 'fa' ? a[1] : lang === 'ar' ? a[2] : a[0]; }
  // Tooltip in Persian and English (Arabic pages: Arabic and English).
  function tip(k) { var a = TXT[k], o = lang === 'ar' ? a[2] : a[1]; return a[0] + ' · ' + o; }

  function read() { try { return JSON.parse(w.localStorage.getItem(KEY) || 'null'); } catch (e) { return null; } }
  function write(v) { try { if (v) w.localStorage.setItem(KEY, JSON.stringify(v)); else w.localStorage.removeItem(KEY); } catch (e) { /* private mode: this page only */ } }
  function token() { var i = d.querySelector('input[name="__RequestVerificationToken"]'); return i ? i.value : ''; }
  // Saves "hidden always" on the server; false when the door is missing or refuses (then the browser keeps it).
  function save(mode, done) {
    if (!c.api || !w.fetch) { done(false); return; }
    w.fetch(c.api, {
      method: 'POST', credentials: 'same-origin',
      headers: { 'Content-Type': 'application/json', 'RequestVerificationToken': token(), 'X-Requested-With': 'XMLHttpRequest' },
      body: JSON.stringify({ mode: mode })
    }).then(function (r) { done(r.ok); }, function () { done(false); });
  }

  function set(next) {
    var before = state;
    state = next;
    if (next === 'session') write({ m: 'session', s: c.s });
    else if (next === 'always') {
      write({ m: 'always', f: 1 });              // kept at once (also for the fallback); cleared when the server has it
      save('always', function (ok) { if (ok && state === 'always') { c.m = 'always'; write(null); } });
    } else write(null);
    if (next !== 'always' && (c.m === 'always' || before === 'always')) save('shown', function (ok) { if (ok) c.m = ''; });
    apply(true);
  }

  // ---------------- the bar: where it is, how wide, which of its parts are free ----------------
  function frameDoc() { try { return frame && frame.contentDocument; } catch (e) { return null; } }
  function measure() {
    frame = d.getElementById('personaBar-iframe');
    if (!frame) return null;
    var fd = frameDoc(), pb = fd && fd.getElementById('personabar');
    var pr = pb ? pb.getBoundingClientRect() : null;
    if (pr && pr.width > 20) barW = Math.round(pr.width);
    // The side: DNN keeps the bar on the left; an RTL Persona Bar (fa/ar builds) sits on the right with margin-right on <body>.
    // (DNN's personaBarContainer.css: "iframe#personaBar-iframe.rtl / .rtl iframe#personaBar-iframe {right:0}".)
    var bs = d.body && d.body.style, mr = bs ? parseFloat(bs.marginRight) || 0 : 0, ml = bs ? parseFloat(bs.marginLeft) || 0 : 0;
    var fw = frame.offsetWidth, fl = frame.offsetLeft;
    if (fw > 20 && fw < w.innerWidth * 0.6) side = fl + fw / 2 > w.innerWidth / 2 ? 'right' : 'left';
    else if (pr && pr.width > 20) side = pr.left + pr.width / 2 > (fd.documentElement.clientWidth || fw || w.innerWidth) / 2 ? 'right' : 'left';
    else side = mr > ml || frame.classList.contains('rtl') || d.body.classList.contains('rtl') ? 'right' : 'left';
    h.setAttribute('data-mrk-pb-side', side);
    var top = 0, bottom = w.innerHeight, edit = null;
    if (fd) {
      edit = fd.querySelector('#Edit') || fd.querySelector('.personabarnav li.edit');
      var items = fd.querySelectorAll('#topLevelMenu .personabarnav > li, .personabarLogo');
      for (var i = 0; i < items.length; i++) { var r = items[i].getBoundingClientRect(); if (r.height > 0 && (!edit || items[i] !== edit) && r.bottom > top && r.top < w.innerHeight * 0.75) top = r.bottom; }
      var er = edit && edit.getBoundingClientRect();
      if (er && er.height > 0) bottom = er.top;
    }
    return { top: top, bottom: bottom, expanded: frame.offsetWidth > barW + 8 };
  }
  function edge() {
    var rtl = getComputedStyle(h).direction === 'rtl';
    return (side === 'left') !== rtl ? 'start' : 'end';
  }
  // Fixed parts of the theme and of the editing tools that the button must never cover.
  var AVOID = '.ew-header, #ew-directory, .ew-mbar, .ew-mbar-sheet:not([hidden]), .ew-widgets > *, .ew-dock, .cbl-dock, .cbx-shell, .ew-intro, #editBar-iframe, .ew-admin, .ew-tour, .ew-ck, .ew-dm, .dnnmrk-support-host, #ew-support, .ew-totop, .ew-mbar-totop';
  function blocked(y) {
    var x0 = side === 'left' ? 0 : w.innerWidth - 44, rect = { l: x0, r: x0 + 44, t: y - 4, b: y + 48 };
    var list = d.querySelectorAll(AVOID);
    for (var i = 0; i < list.length; i++) {
      var el = list[i], r = el.getBoundingClientRect();
      if (!r.width || !r.height) continue;
      var cs = getComputedStyle(el);
      if (cs.visibility === 'hidden' || cs.display === 'none' || +cs.opacity === 0) continue;
      if (cs.position !== 'fixed' && cs.position !== 'sticky') continue;
      if (r.left < rect.r && r.right > rect.l && r.top < rect.b && r.bottom > rect.t) return r;
    }
    return null;
  }
  function place() {
    raf = 0;
    if (!btn) return;
    var g = measure();
    if (!g) { btn.hidden = true; return; }
    btn.hidden = false;
    var vh = w.innerHeight, y;
    // In the bar's free part, just above its pencil (Edit) button; the same height when the bar is hidden, so the button
    // stays where the hand expects it.
    y = Math.round(g.bottom - 44 - 8);
    if (y < g.top + 4) y = Math.round(Math.max(g.top + 4, vh / 2 - 22));
    y = Math.max(8, Math.min(y, vh - 52));
    if (state) {
      // At the screen edge: move up past the theme's fixed parts (phone bar, side menu, dock, floating buttons).
      for (var n = 0; n < 24; n++) { var r = blocked(y); if (!r) break; y = Math.round(r.top - 52); if (y < 8) { y = Math.max(8, Math.round(vh / 2 - 22)); break; } }
    }
    btn.style.setProperty('--mrk-pbt-y', y + 'px');
    btn.style.setProperty('--mrk-pbt-bx', Math.max(0, Math.round((barW - 44) / 2)) + 'px');
    btn.setAttribute('data-side', side);
    btn.setAttribute('data-edge', edge());
    // While DNN's bar is open wide (a hover menu or a panel) the button steps aside, so it never covers the bar's own menus.
    btn.classList.toggle('is-away', !state && g.expanded);
    if (menu && !menu.hidden) placeMenu();
  }
  function later() { if (!raf) raf = w.requestAnimationFrame(place); }

  // ---------------- the button ----------------
  var ICON = '<svg viewBox="0 0 24 24" aria-hidden="true" focusable="false"><path d="M14 6l-6 6 6 6"/><path d="M19 6l-6 6 6 6" opacity=".55"/></svg>';
  function apply(fromUser) {
    var off = !!state;
    h.classList.toggle('mrk-pb-off', off);
    if (!off) h.classList.remove('mrk-pb-peek');
    if (btn) {
      btn.setAttribute('data-state', state);
      btn.classList.toggle('is-off', off);
      var label = off ? t('show') : t('hide');
      btn.setAttribute('aria-label', label + ' (' + t('more') + ')');
      btn.setAttribute('aria-expanded', menu && !menu.hidden ? 'true' : 'false');
      btn.title = (off ? tip('show') : tip('hide')) + (state === 'always' ? ' — ' + TXT.always[0] + ' · ' + (lang === 'ar' ? TXT.always[2] : TXT.always[1]) : '') + '\n' + TXT.more[0] + ' · ' + (lang === 'ar' ? TXT.more[2] : TXT.more[1]);
    }
    if (menu) syncMenu();
    later();
    if (fromUser) { try { w.dispatchEvent(new w.CustomEvent('mrk:personabar', { detail: { state: state } })); } catch (e) { } }
    // DNN and the theme (dock, side menu, sticky header) measure the page width on resize.
    if (fromUser) setTimeout(function () { try { w.dispatchEvent(new w.Event('resize')); } catch (e) { } }, reduce && reduce.matches ? 0 : 200);
  }
  function build() {
    if (btn) return;
    btn = d.createElement('button');
    btn.type = 'button'; btn.id = 'mrk-pbt'; btn.className = 'mrk-pbt'; btn.hidden = true;
    btn.setAttribute('aria-haspopup', 'menu'); btn.setAttribute('aria-controls', 'mrk-pbt-menu');
    btn.setAttribute('aria-keyshortcuts', 'Shift+Enter Shift+F10');
    btn.innerHTML = '<i>' + ICON + '</i>';
    btn.addEventListener('click', function (e) {
      if (pressed) { pressed = false; e.preventDefault(); return; }
      closeMenu(false);
      set(state ? '' : 'session');
    });
    btn.addEventListener('contextmenu', function (e) { e.preventDefault(); openMenu(false); });
    btn.addEventListener('keydown', function (e) {
      if ((e.key === 'Enter' && e.shiftKey) || (e.key === 'F10' && e.shiftKey) || e.key === 'ContextMenu' || e.key === 'ArrowUp' || e.key === 'ArrowDown') { e.preventDefault(); openMenu(true); }
    });
    // Long-press (touch and mouse): the menu opens after 500 ms; the click that ends the press does nothing more.
    btn.addEventListener('pointerdown', function (e) {
      if (e.button !== 0) return;
      clearTimeout(pressTimer); pressed = false;
      pressTimer = setTimeout(function () { pressed = true; openMenu(false); }, 500);
    });
    ['pointerup', 'pointerleave', 'pointercancel'].forEach(function (n) { btn.addEventListener(n, function () { clearTimeout(pressTimer); }); });
    d.body.appendChild(btn);
    apply(false);
  }

  // ---------------- the small menu (three states) ----------------
  function buildMenu() {
    if (menu) return;
    menu = d.createElement('div');
    menu.id = 'mrk-pbt-menu'; menu.className = 'mrk-pbt-menu'; menu.hidden = true;
    menu.setAttribute('role', 'menu'); menu.setAttribute('aria-label', t('title'));
    var html = '<b aria-hidden="true">' + esc(t('title')) + '</b>';
    [['', 'shown', 'shownSub'], ['session', 'session', 'sessionSub'], ['always', 'always', 'alwaysSub']].forEach(function (o) {
      html += '<button type="button" role="menuitemradio" data-v="' + o[0] + '" aria-checked="false"><span>' + esc(t(o[1])) + '<small>' + esc(t(o[2])) + '</small></span></button>';
    });
    menu.innerHTML = html;
    menu.addEventListener('click', function (e) {
      var b = e.target.closest ? e.target.closest('button[data-v]') : null;
      if (!b) return;
      closeMenu(true);
      set(b.getAttribute('data-v'));
    });
    menu.addEventListener('keydown', function (e) {
      var items = [].slice.call(menu.querySelectorAll('button')), i = items.indexOf(d.activeElement);
      if (e.key === 'Escape') { e.preventDefault(); closeMenu(true); }
      else if (e.key === 'ArrowDown') { e.preventDefault(); items[(i + 1) % items.length].focus(); }
      else if (e.key === 'ArrowUp') { e.preventDefault(); items[(i + items.length - 1) % items.length].focus(); }
      else if (e.key === 'Home') { e.preventDefault(); items[0].focus(); }
      else if (e.key === 'End') { e.preventDefault(); items[items.length - 1].focus(); }
      else if (e.key === 'Tab') closeMenu(false);
    });
    d.body.appendChild(menu);
  }
  function esc(s) { return String(s).replace(/[&<>"]/g, function (ch) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[ch]; }); }
  function syncMenu() {
    var items = menu.querySelectorAll('button[data-v]');
    for (var i = 0; i < items.length; i++) items[i].setAttribute('aria-checked', items[i].getAttribute('data-v') === state ? 'true' : 'false');
  }
  function placeMenu() {
    var r = btn.getBoundingClientRect(), vh = w.innerHeight;
    menu.setAttribute('data-edge', btn.getAttribute('data-edge'));
    var mh = menu.offsetHeight || 200;
    var y = Math.max(8, Math.min(r.top + r.height / 2 - mh / 2, vh - mh - 8));
    menu.style.setProperty('--mrk-pbt-my', Math.round(y) + 'px');
    // Beside the button, toward the page (never over the bar's own icons).
    var x = side === 'left' ? r.right + 6 : w.innerWidth - r.left + 6;
    if (!state) x = Math.max(x, barW + 8);   // bar shown: the menu starts outside the bar, never over its column
    menu.style.setProperty('--mrk-pbt-mx', Math.round(Math.min(x, Math.max(8, w.innerWidth - (menu.offsetWidth || 220) - 8))) + 'px');
  }
  function openMenu(focus) {
    buildMenu(); syncMenu();
    menu.hidden = false; placeMenu();
    btn.setAttribute('aria-expanded', 'true');
    var cur = menu.querySelector('button[aria-checked="true"]') || menu.querySelector('button');
    if (focus || cur) setTimeout(function () { cur.focus(); }, 0);
  }
  function closeMenu(refocus) {
    if (!menu || menu.hidden) return;
    menu.hidden = true;
    btn.setAttribute('aria-expanded', 'false');
    if (refocus) btn.focus();
  }
  d.addEventListener('pointerdown', function (e) { if (menu && !menu.hidden && !menu.contains(e.target) && e.target !== btn && !btn.contains(e.target)) closeMenu(false); }, true);

  // ---------------- DNN's bar: panels, log out, size ----------------
  // A Persona Bar panel that opens while the bar is hidden (from a saved panel, a link or a script) shows the bar for as long as
  // it is open; the choice itself stays.
  function panelOpen() {
    var fd = frameDoc(); if (!fd) return false;
    var ps = fd.querySelectorAll('#personabar-panels .socialpanel, .socialpanel');
    for (var i = 0; i < ps.length; i++) { var s = fd.defaultView.getComputedStyle(ps[i]); if (s.display !== 'none' && s.visibility !== 'hidden' && ps[i].offsetWidth > 0) return true; }
    return false;
  }
  function watchFrame() {
    if (!frame || frame.__mrkPbt) return;
    frame.__mrkPbt = true;
    var check = function () {
      var open = !!state && frame.offsetWidth > barW + 8 && panelOpen();
      if (open !== peek) { peek = open; h.classList.toggle('mrk-pb-peek', open); }
      later();
    };
    if (w.MutationObserver) new MutationObserver(check).observe(frame, { attributes: true, attributeFilter: ['style', 'class'] });
    frame.addEventListener('load', function () { hookFrame(); later(); setTimeout(later, 600); });
    hookFrame();
  }
  function hookFrame() {
    var fd = frameDoc(); if (!fd || fd.__mrkPbt) return;
    fd.__mrkPbt = true;
    fd.addEventListener('click', function (e) { if (e.target.closest && e.target.closest('#Logout, li#Logout, [id*="Logout"]')) signedOut(); }, true);
    // A panel can also open by keyboard or from DNN's own code after a click inside the bar.
    if (w.MutationObserver) new MutationObserver(function () { if (state) { var open = frame.offsetWidth > barW + 8 && panelOpen(); if (open !== peek) { peek = open; h.classList.toggle('mrk-pb-peek', open); } } }).observe(fd.body || fd.documentElement, { attributes: true, subtree: true, attributeFilter: ['style', 'class'] });
  }
  // Log out ends "hidden for this sign-in" (the server forgets the sign-in mark on the next signed-out page too).
  function signedOut() {
    var v = read();
    if (v && v.m === 'session') write(null);
    try { d.cookie = 'ew-pbl=; path=/; max-age=0; samesite=lax'; } catch (e) { }
  }
  d.addEventListener('click', function (e) {
    var a = e.target.closest ? e.target.closest('a[href]') : null;
    if (a && /(^|[\/?&=])(logoff|logout)(\.aspx)?([\/?&#]|$)/i.test(a.getAttribute('href') || '')) signedOut();
  }, true);

  function start() {
    if (!d.body) return;
    frame = d.getElementById('personaBar-iframe');
    if (!frame) {
      // DNN adds the frame early in <body>; it is missing when the user does not get the Persona Bar on this page.
      if ((start.n = (start.n || 0) + 1) < 40) setTimeout(start, 250);
      else h.classList.remove('mrk-pb-off', 'mrk-pbt-on');
      return;
    }
    build();
    watchFrame();
    place();
    // DNN builds the bar inside its frame after load; measure again until its buttons are there.
    var tries = 0, wait = setInterval(function () { tries++; place(); var fd = frameDoc(); if ((fd && fd.querySelector('#topLevelMenu .personabarnav > li')) || tries > 60) { clearInterval(wait); hookFrame(); } }, 300);
    w.addEventListener('resize', later);
    w.addEventListener('orientationchange', later);
    if (w.ResizeObserver) new ResizeObserver(later).observe(h);
  }
  if (d.readyState === 'loading') d.addEventListener('DOMContentLoaded', start); else start();
  w.MRKPbtApi = Object.freeze({ get: function () { return state; }, set: function (v) { if (v === '' || v === 'session' || v === 'always') set(v); } });
}());
