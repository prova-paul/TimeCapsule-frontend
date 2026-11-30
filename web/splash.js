// Removes the splash when Flutter paints its first frame (C-06). A separate file because the CSP
// allows scripts from 'self' only, never inline.
window.addEventListener('flutter-first-frame', function () {
  var splash = document.getElementById('splash');
  if (!splash) return;
  splash.classList.add('done');
  setTimeout(function () { splash.remove(); }, 300);
});
