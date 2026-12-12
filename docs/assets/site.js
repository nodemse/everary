// Everary : thème clair / sombre et téléchargement adapté au système.
(function () {
  var racine = document.documentElement;
  var bouton = document.querySelector('.theme-bouton');
  var sysSombre = window.matchMedia('(prefers-color-scheme: dark)');

  function choixEnregistre() {
    try { return localStorage.getItem('everary-theme'); } catch (e) { return null; }
  }

  function appliquer(theme) {
    racine.dataset.theme = theme;
    // Les captures (héros et galerie) suivent le thème du site, si la langue a ce thème
    document.querySelectorAll('[data-dossier]').forEach(function (bloc) {
      var dispo = (bloc.dataset.themes || 'light').split(' ');
      var dossier = dispo.indexOf(theme) !== -1 ? theme : dispo[0];
      bloc.querySelectorAll('img[data-nom]').forEach(function (img) {
        var src = bloc.dataset.dossier + '/' + dossier + '/' + img.dataset.nom + '.jpg';
        if (img.getAttribute('src') !== src) img.setAttribute('src', src);
      });
    });
    if (bouton) {
      // Le libellé décrit le thème vers lequel le bouton bascule
      var vers = theme === 'dark' ? bouton.dataset.labelLight : bouton.dataset.labelDark;
      bouton.setAttribute('aria-label', vers);
      bouton.setAttribute('title', vers);
    }
  }

  appliquer(racine.dataset.theme || (sysSombre.matches ? 'dark' : 'light'));

  if (bouton) {
    bouton.addEventListener('click', function () {
      var theme = racine.dataset.theme === 'dark' ? 'light' : 'dark';
      try { localStorage.setItem('everary-theme', theme); } catch (e) {}
      appliquer(theme);
    });
  }

  // Sans choix enregistré, on suit le thème du système quand il change
  sysSombre.addEventListener('change', function (e) {
    if (!choixEnregistre()) appliquer(e.matches ? 'dark' : 'light');
  });

  // Téléchargement : met en avant le système de la personne
  var ua = navigator.userAgent;
  var os = /Android/i.test(ua) ? 'android'
    : /Windows/i.test(ua) ? 'windows'
    : /Macintosh|Mac OS X/i.test(ua) ? 'macos'
    : /Linux/i.test(ua) ? 'linux' : null;
  if (os) {
    var carte = document.querySelector('.carte-os[data-os="' + os + '"]');
    if (carte) carte.classList.add('recommande');
  }

  // Bouton « haut de page »
  var haut = document.createElement('button');
  haut.type = 'button'; haut.className = 'haut-page'; haut.textContent = '\u2191';
  haut.setAttribute('aria-label', racine.lang === 'fr' ? 'Haut de la page' : 'Back to top');
  haut.addEventListener('click', function () { window.scrollTo({ top: 0, behavior: 'smooth' }); });
  document.body.appendChild(haut);
  window.addEventListener('scroll', function () {
    haut.classList.toggle('visible', window.scrollY > 700);
  }, { passive: true });
})();
