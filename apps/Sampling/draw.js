// Drawing pad for "Draw your own" population (0 to 20).
// Click and drag on the pad to set the height of each bar. When you let go,
// the bar heights are sent to R as input$custom_shape (40 numbers, one per
// half-unit bar from 0 to 20).
(function () {
  var NB = 40, XMAX = 20;
  var M = { l: 14, r: 14, t: 12, b: 30 }; // margins inside the canvas, in CSS pixels
  var h = new Array(NB).fill(0);
  var canvas, ctx, down = false, last = null;

  function size() {
    var r = canvas.getBoundingClientRect();
    if (r.width < 10) return false;
    var dpr = window.devicePixelRatio || 1;
    canvas.width = Math.round(r.width * dpr);
    canvas.height = Math.round(r.height * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    return true;
  }
  function area() {
    var r = canvas.getBoundingClientRect();
    return { x: M.l, y: M.t, w: r.width - M.l - M.r, h: r.height - M.t - M.b };
  }
  function draw() {
    if (!ctx) return;
    var r = canvas.getBoundingClientRect(), a = area();
    ctx.clearRect(0, 0, r.width, r.height);
    var bw = a.w / NB, total = 0, sum = 0;
    ctx.fillStyle = "rgba(12,2,73,0.85)";
    for (var i = 0; i < NB; i++) {
      var bh = h[i] * a.h;
      if (bh > 0) ctx.fillRect(a.x + i * bw + 0.5, a.y + a.h - bh, bw - 1, bh);
      total += h[i];
      sum += h[i] * (i + 0.5) * XMAX / NB;
    }
    // axis and ticks
    ctx.strokeStyle = "#221f2b"; ctx.lineWidth = 1;
    ctx.beginPath(); ctx.moveTo(a.x, a.y + a.h + 0.5); ctx.lineTo(a.x + a.w, a.y + a.h + 0.5); ctx.stroke();
    ctx.fillStyle = "#221f2b"; ctx.font = "13px system-ui, sans-serif"; ctx.textAlign = "center";
    for (var t = 0; t <= XMAX; t += 5) {
      var tx = a.x + a.w * t / XMAX;
      ctx.beginPath(); ctx.moveTo(tx, a.y + a.h); ctx.lineTo(tx, a.y + a.h + 5); ctx.stroke();
      ctx.fillText(String(t), tx, a.y + a.h + 19);
    }
    if (total === 0) {
      ctx.fillStyle = "#5f5a6a"; ctx.font = "16px system-ui, sans-serif";
      ctx.fillText("Click and drag here to draw your population", a.x + a.w / 2, a.y + a.h / 2);
    } else {
      var mu = sum / total, mx = a.x + a.w * mu / XMAX;
      ctx.strokeStyle = "#e31838"; ctx.lineWidth = 2; ctx.setLineDash([6, 4]);
      ctx.beginPath(); ctx.moveTo(mx, a.y); ctx.lineTo(mx, a.y + a.h); ctx.stroke();
      ctx.setLineDash([]);
      ctx.fillStyle = "#e31838"; ctx.textAlign = mu > XMAX * 0.8 ? "right" : "left";
      ctx.fillText("μ = " + mu.toFixed(2), mx + (mu > XMAX * 0.8 ? -6 : 6), a.y + 14);
    }
  }
  function point(e) {
    var rect = canvas.getBoundingClientRect(), a = area();
    var x = (e.clientX - rect.left - a.x) / a.w, y = 1 - (e.clientY - rect.top - a.y) / a.h;
    return { i: Math.max(0, Math.min(NB - 1, Math.floor(x * NB))), v: Math.max(0, Math.min(1, y)) };
  }
  function paint(p) {
    // fill in every bar between the last point and this one, so fast drags leave no gaps
    if (last && last.i !== p.i) {
      var step = p.i > last.i ? 1 : -1;
      for (var i = last.i; i !== p.i; i += step)
        h[i] = last.v + (p.v - last.v) * (i - last.i) / (p.i - last.i);
    }
    h[p.i] = p.v < 0.02 ? 0 : p.v;
    last = p;
    draw();
  }
  function send() {
    if (window.Shiny && Shiny.setInputValue)
      Shiny.setInputValue("custom_shape", h.slice());
  }
  function init() {
    canvas = document.getElementById("draw_pad");
    if (!canvas || canvas.dataset.ready) return;
    canvas.dataset.ready = "1";
    ctx = canvas.getContext("2d");
    canvas.addEventListener("pointerdown", function (e) {
      down = true; last = null; canvas.setPointerCapture(e.pointerId); paint(point(e)); e.preventDefault();
    });
    canvas.addEventListener("pointermove", function (e) { if (down) paint(point(e)); });
    var up = function () { if (down) { down = false; last = null; send(); } };
    canvas.addEventListener("pointerup", up);
    canvas.addEventListener("pointercancel", up);
    document.getElementById("draw_clear").addEventListener("click", function () {
      h.fill(0); draw(); send();
    });
    document.getElementById("draw_smooth").addEventListener("click", function () {
      var s = h.map(function (v, i) {
        var a = h[i - 1] === undefined ? v : h[i - 1], b = h[i + 1] === undefined ? v : h[i + 1];
        return (a + 2 * v + b) / 4;
      });
      h = s; draw(); send();
    });
    // The pad starts hidden (until "Draw your own" is chosen), so size it whenever it appears or resizes.
    new ResizeObserver(function () { if (size()) draw(); }).observe(canvas);
  }
  if (document.readyState === "loading") document.addEventListener("DOMContentLoaded", init);
  else init();
})();
