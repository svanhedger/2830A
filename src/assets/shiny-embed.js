// Fits a Shinylive app's frame to its content and dresses the app in the site's style.
// The exported app page holds a second frame with the running Shiny app; both are on
// this site, so the page can reach into them.
(function () {
  var themeLink = document.getElementById('shiny-theme');
  var theme = themeLink && themeLink.href;
  var styled = new WeakSet();
  // A page can hold several apps; each frame has its own "Loading..." note.
  document.querySelectorAll('.app-frame').forEach(function (outer) {
    var loading = outer.parentNode.querySelector('.app-loading');
    var tick = function () {
      try {
        var doc = outer.contentDocument;
        if (!doc) return;
        var frames = doc.querySelectorAll('iframe');
        for (var i = 0; i < frames.length; i++) {
          var app = frames[i].contentDocument;
          if (!app || !app.body || !app.querySelector('.container-fluid, .shiny-bound-input, .shiny-bound-output')) continue;
          if (!styled.has(app) && theme) {
            var link = app.createElement('link');
            link.rel = 'stylesheet';
            link.href = theme;
            app.head.appendChild(link);
            styled.add(app);
          }
          if (loading) { loading.remove(); loading = null; }
          // Measure the app's content, not the frame it fills.
          var root = app.querySelector('.container-fluid') || app.body;
          var h = Math.ceil(root.getBoundingClientRect().height) + 32;
          if (h > 120 && Math.abs(h - outer.offsetHeight) > 4) outer.style.height = h + 'px';
        }
      } catch (e) { /* frame not ready yet */ }
    };
    setInterval(tick, 400);
  });
  document.querySelectorAll('.reveal-btn').forEach(function (b) {
    b.addEventListener('click', function () {
      var body = document.getElementById(b.getAttribute('aria-controls'));
      var open = body.hasAttribute('hidden');
      if (open) body.removeAttribute('hidden'); else body.setAttribute('hidden', '');
      b.setAttribute('aria-expanded', open);
      if (open) body.scrollIntoView({ behavior: 'smooth', block: 'start' });
    });
  });
})();
