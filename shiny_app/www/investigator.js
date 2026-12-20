// Interactive demonstrations for the "Become an air pollution investigator" page.
// Both are ILLUSTRATIVE simulations: simplified physics chosen to show an idea, not the research model and not a forecast.
(function () {
  'use strict';
  var COL = { hite: '#b2182b', suncor: '#2166ac', p66: '#1a9850' };
  var NAME = { hite: 'Hite', suncor: 'Suncor', p66: 'Phillips 66' };
  function $(id) { return document.getElementById(id); }
  function visible(el) { return el && el.offsetParent !== null; }
  function gauss() { var u = 0, v = 0; while (u === 0) u = Math.random(); while (v === 0) v = Math.random(); return Math.sqrt(-2 * Math.log(u)) * Math.cos(2 * Math.PI * v); }

  // ------------------------------------------------------------------ day and night cross-section
  function mixDepth(h) {            // schematic mixing depth (m) through the day
    if (h < 6 || h >= 21) return 100;
    if (h < 15) return 100 + (1500 - 100) * Math.pow((h - 6) / 9, 1.5);
    return 1500 - (1500 - 100) * Math.pow((h - 15) / 6, 1.2);
  }
  function initDayNight() {
    var cv = $('dn_canvas'); if (!cv) return;
    var ctx = cv.getContext('2d'), W = cv.width, H = cv.height, ground = H - 60, playing = false, last = 0;
    var seeds = []; for (var i = 0; i < 700; i++) seeds.push([Math.random(), Math.random()]);
    function yOf(m) { return ground - Math.sqrt(m / 1800) * (ground - 30); }
    function hourLabel(h) { var hh = Math.floor(h) % 24, ap = hh < 12 ? 'am' : 'pm', h12 = hh % 12 === 0 ? 12 : hh % 12; return h12 + ' ' + ap; }
    function draw() {
      var h = parseFloat($('dn_hour').value), E = parseFloat($('dn_emis').value) / 100;
      var manual = $('dn_manual').checked, depth = manual ? parseFloat($('dn_mix').value) : mixDepth(h);
      if (!manual) $('dn_mix').value = Math.round(depth);
      var light = Math.max(0, Math.sin((h - 6) / 12 * Math.PI)); if (h < 6 || h > 18) light = 0;
      var r = Math.round(18 + 117 * light), g = Math.round(28 + 178 * light), b = Math.round(60 + 175 * light);
      ctx.fillStyle = 'rgb(' + r + ',' + g + ',' + b + ')'; ctx.fillRect(0, 0, W, ground);
      // sun or moon
      var sx = 80 + (W - 160) * (((h + 18) % 24) / 24), day = h >= 6 && h <= 18;
      ctx.beginPath(); ctx.arc(day ? 80 + (W - 160) * ((h - 6) / 12) : sx, day ? 70 - 40 * light : 50, 16, 0, 2 * Math.PI);
      ctx.fillStyle = day ? '#ffd24d' : '#e8e8f0'; ctx.fill();
      // mixing layer
      var yt = yOf(depth);
      ctx.fillStyle = 'rgba(255,255,255,0.10)'; ctx.fillRect(0, yt, W, ground - yt);
      ctx.setLineDash([8, 6]); ctx.strokeStyle = light > 0.4 ? '#333' : '#fff'; ctx.lineWidth = 1.5;
      ctx.beginPath(); ctx.moveTo(0, yt); ctx.lineTo(W, yt); ctx.stroke(); ctx.setLineDash([]);
      ctx.fillStyle = light > 0.4 ? '#222' : '#fff'; ctx.font = '13px sans-serif';
      ctx.fillText('Top of the mixing layer: about ' + Math.round(depth / 10) * 10 + ' m', 12, Math.max(16, yt - 6));
      // particles: number follows emissions, spread through the mixing layer
      var n = Math.min(seeds.length, Math.round(350 * E));
      ctx.fillStyle = 'rgba(140,70,20,0.75)';
      for (var i = 0; i < n; i++) { var x = 150 + seeds[i][0] * (W - 170), y = ground - seeds[i][1] * (ground - yt);
        ctx.beginPath(); ctx.arc(x, y - 2, 2.2, 0, 2 * Math.PI); ctx.fill(); }
      // ground, plant, homes, monitor
      ctx.fillStyle = '#6b8f4e'; ctx.fillRect(0, ground, W, H - ground);
      ctx.fillStyle = '#555'; ctx.fillRect(60, ground - 46, 70, 46); ctx.fillRect(140, ground - 70, 14, 70);
      ctx.fillStyle = '#fff'; ctx.font = '12px sans-serif'; ctx.fillText('Facility', 70, ground + 18);
      for (var k = 0; k < 4; k++) { var hx = W - 300 + k * 62; ctx.fillStyle = '#c9a27a'; ctx.fillRect(hx, ground - 26, 40, 26);
        ctx.beginPath(); ctx.moveTo(hx - 4, ground - 26); ctx.lineTo(hx + 20, ground - 46); ctx.lineTo(hx + 44, ground - 26); ctx.fillStyle = '#8a4b32'; ctx.fill(); }
      ctx.fillStyle = '#fff'; ctx.fillText('Homes and a neighborhood monitor', W - 300, ground + 18);
      ctx.fillStyle = '#111'; ctx.fillRect(W - 48, ground - 34, 5, 34); ctx.beginPath(); ctx.arc(W - 45.5, ground - 38, 7, 0, 2 * Math.PI); ctx.fillStyle = '#ffcc00'; ctx.fill();
      // the three quantities
      var conc = E * 1500 / depth;            // relative to a mid-afternoon value of 1 at 100% emissions
      $('dn_time').textContent = hourLabel(h);
      $('dn_q_emis').textContent = Math.round(E * 100) + '% of the usual rate';
      $('dn_q_air').textContent = 'about ' + Math.round(depth / 10) * 10 + ' m of air';
      $('dn_q_conc').textContent = (conc >= 10 ? Math.round(conc) : conc.toFixed(1)) + ' times the mid-afternoon level';
      $('dn_b_emis').style.width = Math.min(100, E * 50) + '%';
      $('dn_b_air').style.width = Math.min(100, depth / 15) + '%';
      $('dn_b_conc').style.width = Math.min(100, conc / 30 * 100) + '%';
    }
    function tick(t) {
      if (playing && visible(cv) && t - last > 120) { last = t; var s = $('dn_hour'); s.value = (parseFloat(s.value) + 0.25) % 24; draw(); }
      requestAnimationFrame(tick);
    }
    ['dn_hour', 'dn_emis', 'dn_mix', 'dn_manual'].forEach(function (id) { $(id).addEventListener('input', draw); $(id).addEventListener('change', draw); });
    $('dn_mix').addEventListener('input', function () { $('dn_manual').checked = true; draw(); });
    $('dn_play').addEventListener('click', function () { playing = !playing; this.textContent = playing ? 'Pause' : 'Play a full day'; });
    $('dn_reset').addEventListener('click', function () { $('dn_emis').value = 100; $('dn_manual').checked = false; draw(); });
    draw(); requestAnimationFrame(tick);
  }

  // ------------------------------------------------------------------ plume simulator
  function initPlume() {
    var cv = $('pl_canvas'), G = window.INV_GEO; if (!cv || !G) return;
    var ctx = cv.getContext('2d'), W = cv.width, H = cv.height;
    var lat0 = (G.box.latmin + G.box.latmax) / 2, kx = 111320 * Math.cos(lat0 * Math.PI / 180), ky = 110540;
    var Xm = (G.box.lonmax - G.box.lonmin) * kx, Ym = (G.box.latmax - G.box.latmin) * ky, sc = Math.min(W / Xm, H / Ym);
    function mx(lon) { return (lon - G.box.lonmin) * kx; } function my(lat) { return (lat - G.box.latmin) * ky; }
    function px(x) { return x * sc; } function py(y) { return H - y * sc; }
    var src = {}; ['hite', 'suncor', 'p66'].forEach(function (k) { src[k] = { x: mx(G.centers[k].lon), y: my(G.centers[k].lat), r: G.centers[k].r }; });
    var monitors = G.monitors.map(function (m) { return { name: m.site, x: mx(m.lon), y: my(m.lat), c: { hite: 0, suncor: 0, p66: 0 }, user: false }; });
    var parts = [], meander = 0, selected = null, nUser = 0;
    var BASE = { h2s: { hite: 1, suncor: 0.4, p66: 0 }, benzene: { hite: 0, suncor: 1, p66: 0.4 }, methane: { hite: 1, suncor: 0.5, p66: 0 } };
    function val(id) { return parseFloat($(id).value); }
    function state() {
      return { dir: val('pl_dir'), u: val('pl_speed'), night: $('pl_time').value === 'night', elevated: $('pl_height').value === 'stack',
        rate: { hite: val('pl_r_hite') / 100, suncor: val('pl_r_suncor') / 100, p66: val('pl_r_p66') / 100 }, base: BASE[$('pl_poll').value] };
    }
    function labels() {
      var s = state(), names = ['north', 'north-east', 'east', 'south-east', 'south', 'south-west', 'west', 'north-west'];
      $('pl_dir_l').textContent = 'from the ' + names[Math.round(s.dir / 45) % 8]; $('pl_speed_l').textContent = s.u.toFixed(1) + ' m/s' + (s.u < 0.8 ? ' (still air)' : '');
      ['hite', 'suncor', 'p66'].forEach(function (k) { $('pl_r_' + k + '_l').textContent = Math.round(s.rate[k] * 100) + '%'; });
    }
    function step() {
      var s = state(), dt = 20;                                 // seconds of simulated time per frame
      if (s.u < 0.8) meander += gauss() * 0.06; else meander *= 0.9;   // in still air the direction wanders
      var d = (s.dir * Math.PI / 180) + meander, vx = -s.u * Math.sin(d), vy = -s.u * Math.cos(d);
      var turb = s.night ? 0.25 + 0.08 * s.u : 0.45 + 0.22 * s.u;      // sideways spreading (m/s)
      ['hite', 'suncor', 'p66'].forEach(function (k) {
        var q = s.rate[k] * s.base[k] * 6, n = Math.floor(q) + (Math.random() < q - Math.floor(q) ? 1 : 0);
        for (var i = 0; i < n; i++) { var a = Math.random() * 2 * Math.PI, rr = Math.sqrt(Math.random()) * src[k].r;
          parts.push({ x: src[k].x + rr * Math.cos(a), y: src[k].y + rr * Math.sin(a), k: k, age: 0, ux: 0, uy: 0, aloft: k === 'suncor' && s.elevated }); }
      });
      var tau = s.night ? 4000 : 500, keep = [];                 // time for an elevated release to mix down to the ground (s)
      for (var i = 0; i < parts.length; i++) { var p = parts[i];
        p.ux = 0.9 * p.ux + 0.44 * turb * gauss(); p.uy = 0.9 * p.uy + 0.44 * turb * gauss();
        var lift = p.aloft ? 1.5 : 1;                             // wind is a little stronger aloft
        p.x += (vx * lift + p.ux) * dt; p.y += (vy * lift + p.uy) * dt; p.age += dt;
        if (p.aloft && Math.random() < dt / tau) p.aloft = false;
        if (p.x > -200 && p.x < Xm + 200 && p.y > -200 && p.y < Ym + 200 && p.age < 14400) keep.push(p); }
      parts = keep.length > 4500 ? keep.slice(keep.length - 4500) : keep;
      // what each monitor "reads": ground-level particles within 250 m, diluted more by day (deeper mixing) than by night
      var kz = s.night ? 1 / 6000 : 1 / 500;
      monitors.forEach(function (m) { var c = { hite: 0, suncor: 0, p66: 0 };
        for (var i = 0; i < parts.length; i++) { var p = parts[i]; if (p.aloft) continue; var dx = p.x - m.x, dy = p.y - m.y;
          if (dx * dx + dy * dy < 62500) c[p.k] += 1 / (1 + p.age * kz); }
        for (var k in c) m.c[k] = 0.93 * m.c[k] + 0.07 * c[k]; });
      return s;
    }
    function poly(pts, col) { if (!pts || !pts.length) return; ctx.beginPath(); pts.forEach(function (q, i) { var X = px(mx(q[0])), Y = py(my(q[1])); if (i) ctx.lineTo(X, Y); else ctx.moveTo(X, Y); });
      ctx.closePath(); ctx.fillStyle = col + '22'; ctx.fill(); ctx.strokeStyle = col; ctx.lineWidth = 1.5; ctx.stroke(); }
    function draw(s) {
      ctx.fillStyle = s.night ? '#1d2433' : '#f3f1ea'; ctx.fillRect(0, 0, W, H);
      poly(G.poly.hite, COL.hite); poly(G.poly.suncor, COL.suncor); poly(G.poly.p66, COL.p66);
      ctx.font = 'bold 12px sans-serif';
      ['hite', 'suncor', 'p66'].forEach(function (k) { ctx.fillStyle = COL[k]; ctx.fillText(NAME[k], px(src[k].x) - 20, py(src[k].y) - src[k].r * sc - 6); });
      for (var i = 0; i < parts.length; i++) { var p = parts[i]; ctx.globalAlpha = p.aloft ? 0.18 : Math.max(0.15, 0.75 - p.age / 9000);
        ctx.fillStyle = COL[p.k]; ctx.fillRect(px(p.x) - 1.5, py(p.y) - 1.5, p.aloft ? 2 : 3, p.aloft ? 2 : 3); }
      ctx.globalAlpha = 1;
      monitors.forEach(function (m) { var tot = m.c.hite + m.c.suncor + m.c.p66, X = px(m.x), Y = py(m.y), R = 6 + Math.min(16, Math.sqrt(tot) * 3.2);
        ctx.beginPath(); ctx.arc(X, Y, R, 0, 2 * Math.PI); ctx.fillStyle = tot > 0.4 ? 'rgba(255,170,0,0.55)' : 'rgba(120,120,120,0.35)'; ctx.fill();
        ctx.beginPath(); ctx.arc(X, Y, 5, 0, 2 * Math.PI); ctx.fillStyle = m === selected ? '#ff00aa' : (s.night ? '#fff' : '#111'); ctx.fill();
        ctx.fillStyle = s.night ? '#fff' : '#111'; ctx.font = '11px sans-serif'; ctx.fillText(m.name, X + 8, Y - 8); });
      // wind arrow
      var cx = W - 60, cy = 60, d = s.dir * Math.PI / 180 + meander, L = 12 + s.u * 5, ax = -Math.sin(d), ay = Math.cos(d);
      ctx.strokeStyle = s.night ? '#fff' : '#111'; ctx.fillStyle = ctx.strokeStyle; ctx.lineWidth = 3;
      ctx.beginPath(); ctx.moveTo(cx - ax * L, cy - ay * L); ctx.lineTo(cx + ax * L, cy + ay * L); ctx.stroke();
      ctx.beginPath(); ctx.moveTo(cx + ax * (L + 8), cy + ay * (L + 8)); ctx.lineTo(cx + ax * L - ay * 6, cy + ay * L + ax * 6); ctx.lineTo(cx + ax * L + ay * 6, cy + ay * L - ax * 6); ctx.fill();
      ctx.font = '12px sans-serif'; ctx.fillText('Wind', cx - 14, cy + 44); ctx.fillText('N', 14, 22); ctx.fillText('\u2191', 16, 36);
      ctx.fillText('1 km', 18 + 1000 * sc / 2 - 12, H - 22); ctx.beginPath(); ctx.lineWidth = 2; ctx.moveTo(18, H - 14); ctx.lineTo(18 + 1000 * sc, H - 14); ctx.stroke();
      ctx.font = '11px sans-serif'; ctx.fillText('Illustrative simulation. Not a forecast.', W - 220, H - 10);
    }
    function panel(s) {
      var html = '', list = monitors.slice().sort(function (a, b) { return (b.c.hite + b.c.suncor + b.c.p66) - (a.c.hite + a.c.suncor + a.c.p66); });
      var top = Math.max(1, list[0].c.hite + list[0].c.suncor + list[0].c.p66);
      list.slice(0, 8).forEach(function (m) { var tot = m.c.hite + m.c.suncor + m.c.p66;
        html += '<div class="d-flex align-items-center mb-1"><div style="width:52px" class="small">' + m.name + '</div><div style="flex:1;height:14px;background:#eee;display:flex">';
        ['hite', 'suncor', 'p66'].forEach(function (k) { html += '<div style="width:' + (100 * m.c[k] / top).toFixed(1) + '%;background:' + COL[k] + '"></div>'; });
        html += '</div><div style="width:70px;text-align:right" class="small">' + (tot < 0.15 ? 'nothing' : tot.toFixed(1)) + '</div></div>'; });
      $('pl_bars').innerHTML = html;
      var m = selected || list[0], tot = m.c.hite + m.c.suncor + m.c.p66, txt;
      if (tot < 0.15) txt = '<b>' + m.name + '</b> detects nothing under these conditions. A monitor outside the plume cannot say anything about the source.';
      else { var ks = ['hite', 'suncor', 'p66'].sort(function (a, b) { return m.c[b] - m.c[a]; }), sh = m.c[ks[0]] / tot;
        var parts2 = ks.filter(function (k) { return m.c[k] / tot > 0.03; }).map(function (k) { return NAME[k] + ' ' + Math.round(100 * m.c[k] / tot) + '%'; }).join(', ');
        var conf = s.u < 0.8 ? 'Low. In still air the plume wanders, so wind direction says little about where the pollution came from.'
          : sh > 0.85 ? 'High. One facility dominates and the wind points back to it.' : sh > 0.6 ? 'Moderate. A second facility contributes to the same reading.'
          : 'Low. The monitor sees a mixture, and concentration alone cannot separate the sources.';
        txt = '<b>At ' + m.name + ':</b> ' + parts2 + '.<br><b>Could the source be identified?</b> ' + conf; }
      $('pl_readout').innerHTML = txt;
    }
    var frame = 0;
    function loop() { if (visible(cv)) { var s = step(); draw(s); if (frame++ % 6 === 0) { panel(s); labels(); } } requestAnimationFrame(loop); }
    cv.addEventListener('click', function (e) { var r = cv.getBoundingClientRect(), X = (e.clientX - r.left) * W / r.width, Y = (e.clientY - r.top) * H / r.height, hit = null;
      monitors.forEach(function (m) { if (Math.hypot(px(m.x) - X, py(m.y) - Y) < 12) hit = m; });
      if (hit && hit.user && hit === selected) { monitors.splice(monitors.indexOf(hit), 1); selected = null; }
      else if (hit) selected = hit;
      else { selected = { name: 'New ' + (++nUser), x: X / sc, y: (H - Y) / sc, c: { hite: 0, suncor: 0, p66: 0 }, user: true }; monitors.push(selected); } });
    function set(o) { for (var id in o) { $(id).value = o[id]; } parts = []; meander = 0; monitors.forEach(function (m) { m.c = { hite: 0, suncor: 0, p66: 0 }; }); labels(); }
    // an example monitor placed downwind of a facility, so a preset has something to show where no real monitor stands
    function demo(k, dist, dirFrom) { monitors = monitors.filter(function (m) { return m.name !== 'Example'; });
      var d = dirFrom * Math.PI / 180; selected = { name: 'Example', x: src[k].x - dist * Math.sin(d), y: src[k].y - dist * Math.cos(d), c: { hite: 0, suncor: 0, p66: 0 }, user: true }; monitors.push(selected); }
    var lineup = (Math.atan2(src.hite.x - src.suncor.x, src.hite.y - src.suncor.y) * 180 / Math.PI + 360) % 360;   // wind from Hite toward Suncor
    var PRE = {
      windy: { pl_poll: 'h2s', pl_dir: 225, pl_speed: 6, pl_time: 'day', pl_height: 'ground', pl_r_hite: 100, pl_r_suncor: 100, pl_r_p66: 100 },
      still: { pl_poll: 'h2s', pl_dir: 225, pl_speed: 0.4, pl_time: 'night', pl_height: 'ground', pl_r_hite: 100, pl_r_suncor: 100, pl_r_p66: 100 },
      two: { pl_poll: 'h2s', pl_dir: Math.round(lineup), pl_speed: 2.5, pl_time: 'night', pl_height: 'ground', pl_r_hite: 100, pl_r_suncor: 200, pl_r_p66: 0 },
      stack: { pl_poll: 'h2s', pl_dir: 250, pl_speed: 3, pl_time: 'night', pl_height: 'stack', pl_r_hite: 0, pl_r_suncor: 200, pl_r_p66: 0 },
      tank: { pl_poll: 'benzene', pl_dir: 200, pl_speed: 1.5, pl_time: 'night', pl_height: 'ground', pl_r_hite: 0, pl_r_suncor: 0, pl_r_p66: 40 }
    };
    var NOTE = {
      windy: 'A windy afternoon: plumes are narrow, dilute quickly and point straight back to their sources.',
      still: 'A still night: the same emissions pool around the facilities and drift in changing directions. Readings are higher and harder to trace.',
      two: 'Two facilities upwind: with the wind blowing from Hite across Suncor, the example monitor beyond them reads a mixture of both.',
      stack: 'An elevated release: pollution from a tall stack (faint dots) can pass over nearby monitors before it mixes down to the ground farther away.',
      tank: 'A leaking tank: a small ground-level release still produces a high reading at the example monitor right next to it, and little anywhere else.'
    };
    Array.prototype.forEach.call(document.querySelectorAll('[data-pl-preset]'), function (b) {
      b.addEventListener('click', function () { var k = this.getAttribute('data-pl-preset'); set(PRE[k]); $('pl_note').textContent = NOTE[k];
        monitors = monitors.filter(function (m) { return m.name !== 'Example'; }); selected = null;
        if (k === 'two') demo('suncor', 1300, PRE.two.pl_dir); if (k === 'tank') demo('p66', 250, PRE.tank.pl_dir); }); });
    ['pl_poll', 'pl_time', 'pl_height'].forEach(function (id) { $(id).addEventListener('change', function () { parts = []; }); });
    labels(); requestAnimationFrame(loop);
  }

  function boot() { initDayNight(); initPlume(); }
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot); else boot();
})();
