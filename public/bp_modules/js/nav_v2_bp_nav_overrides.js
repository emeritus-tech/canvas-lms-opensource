/**
 * Fork baseline: optional Navigation 2 JS hooks (CDN path: nav_v2_bp_nav_overrides_js).
 * Proprietary Blueprint bundles may replace this; stub avoids 404 when using public/ assets.
 */
(function () {
  'use strict';
  // Example: wire mobile hamburger if present (safe no-op if elements missing)
  document.addEventListener('DOMContentLoaded', function () {
    var hamburger = document.getElementById('nav-v2-mobile-hamburger');
    var wrapper = document.querySelector('.nav-v2-wrapper');
    if (!hamburger || !wrapper) return;
    hamburger.addEventListener('click', function () {
      var visible = wrapper.style.display !== 'none';
      wrapper.style.display = visible ? 'none' : '';
    });
  });
})();
