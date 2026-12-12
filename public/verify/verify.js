/* The /verify fallback page (ARCHITECTURE.md §8.3, 01-accounts §7.4).
 *
 * A verification or restore link is meant to open the app directly (an App
 * Link). This page is where it lands when Android hands it to a browser
 * instead: the app is not installed, the link was opened on a computer, or
 * Android's one check of the App Link failed for that install (an install
 * from Play before Play's signing key was in assetlinks.json, 2026-11-01).
 *
 * With a token, Open in Hazri is an intent:// address naming the app's
 * package, which Chrome hands straight to the app with the same link. The
 * host is the one the App Link filter declares, whichever host served this
 * page. It never calls the API.
 *
 * On an iPhone (iOS, 2026-12-12) there is no intent://, and a Universal
 * Link tapped on the page of its own host stays in Safari, so Open in Hazri
 * is the same link on the app's other host (hazri-dfcc1.web.app and
 * hazri-dfcc1.firebaseapp.com are both in apple-app-site-association and the
 * app's Associated Domains), which iOS hands to the app.
 *
 * The pure functions are also loaded by
 * functions/test/unit/verify-page.test.ts, which holds them to the link the
 * server mails (functions/src/tokens.ts linkFor).
 */
(function () {
  var HOST = 'hazri-dfcc1.web.app';
  var PACKAGE = 'app.hazri';
  // 32 random bytes, base64url, as functions/src/tokens.ts makes them.
  var TOKEN = /^[A-Za-z0-9_-]{43}$/;

  function tokenOf(href) {
    var url;
    try { url = new URL(href); } catch (e) { return null; }
    // A mail client can move the query into the fragment; take it from either.
    var token = url.searchParams.get('token') ||
      new URLSearchParams(url.hash.replace(/^#/, '')).get('token');
    return token && TOKEN.test(token) ? token : null;
  }

  function intentFor(token) {
    return 'intent://' + HOST + '/verify?token=' + token +
      '#Intent;scheme=https;package=' + PACKAGE + ';end';
  }

  var OTHER = { 'hazri-dfcc1.web.app': 'hazri-dfcc1.firebaseapp.com' };

  function appleLinkFor(token, servedFrom) {
    var host = OTHER[servedFrom] || HOST;
    return 'https://' + host + '/verify?token=' + token;
  }

  function isApple(userAgent) {
    return /iPhone|iPad|iPod/.test(userAgent || '');
  }

  if (typeof module === 'object' && module.exports) {
    module.exports = { tokenOf: tokenOf, intentFor: intentFor, appleLinkFor: appleLinkFor, isApple: isApple };
    return;
  }

  var token = tokenOf(location.href);
  document.getElementById('has-code').hidden = !token;
  document.getElementById('no-code').hidden = !!token;
  if (token) {
    document.getElementById('open').href = isApple(navigator.userAgent)
      ? appleLinkFor(token, location.hostname)
      : intentFor(token);
  }
})();
