/**
 * PdfView.js - Visualiseur PDF optimisé avec rendu virtualisé
 * Utilise PDF.js avec lazy loading pour des performances type Google Drive
 *
 * Note: pdf.min.js est chargé via <script> dans PdfView.html
 * et expose pdfjsLib sur globalThis/window
 */

// === DEBUG GESTES (mettre à false pour tout couper) ===
// Logs dans la console ([PDF]) ET dans un panneau en bas de l'écran (lisible sur téléphone, ne capte aucun toucher).
const PDF_DEBUG = false;
const pdfDbgLines = [];
let pdfDbgBox = null;
function plog(...args) {
  if (!PDF_DEBUG) return;
  const msg = args.map(a => typeof a === 'string' ? a : JSON.stringify(a)).join(' ');
  const t = (performance.now() / 1000).toFixed(2);
  console.log('[PDF] ' + t + ' ' + msg);
  pdfDbgLines.push(t + ' ' + msg);
  if (pdfDbgLines.length > 22) pdfDbgLines.shift();
  if (!pdfDbgBox && document.body) {
    pdfDbgBox = document.createElement('pre');
    pdfDbgBox.style.cssText = 'position:fixed;left:0;right:0;bottom:0;max-height:42vh;overflow:hidden;margin:0;' +
      'padding:4px 6px;background:rgba(0,0,0,.78);color:#7CFC00;font:10px/1.25 monospace;white-space:pre-wrap;' +
      'word-break:break-all;z-index:2147483647;pointer-events:none;';
    document.body.appendChild(pdfDbgBox);
  }
  if (pdfDbgBox) pdfDbgBox.textContent = pdfDbgLines.join('\n');
}
// Les touchers arrivent-ils jusqu'à la page ? (aucune ligne « DOC » = Flutter garde le geste)
if (PDF_DEBUG) {
  document.addEventListener('touchstart', (e) => {
    const c = document.getElementById('pdf-container');
    const cs = c ? getComputedStyle(c) : null;
    plog(`DOC touchstart n=${e.touches.length} tgt=${e.target?.tagName}.${e.target?.className || ''} ` +
      (cs ? `ov=${c.style.overflow || '-'}|${cs.overflowY} ta=${c.style.touchAction || '-'}|${cs.touchAction}` : ''));
  }, { capture: true, passive: true });
  document.addEventListener('touchcancel', (e) => plog(`DOC TCANCEL n=${e.touches.length}`), { capture: true, passive: true });
}

// === CONFIGURATION ===
const CONFIG = {
  // Nombre de pages à précharger au-dessus/en-dessous de la vue
  PRELOAD_PAGES: 2,
  // Nombre de pages à garder en mémoire au-delà de la vue (avant recyclage)
  KEEP_PAGES: 4,
  // Délai avant recyclage des pages hors-écran (ms)
  RECYCLE_DELAY: 2000,
  // Seuil IntersectionObserver (0 = dès qu'un pixel est visible)
  INTERSECTION_THRESHOLD: 0,
  // Marge IntersectionObserver pour précharger avant que la page soit visible
  INTERSECTION_MARGIN: '200px',
  // Délai anti-rebond pour le scroll (ms)
  SCROLL_DEBOUNCE: 50,
};

// === ÉTAT DU VIEWER ===
let pdfDoc = null;
let currentPage = 1;
let totalPages = 0;
let scale = 1.0;
let baseScale = 1.0;
let userZoom = 1.0;
let isInitialized = false;

// Pinch-to-zoom en cours (le re-rendu net attend la fin du geste)
let isPinching = false;

// Éléments DOM
let container = null;
let viewer = null;
let contextMenu = null;

// Rendu virtualisé
let pageObserver = null;
let visiblePages = new Set();
let renderedPages = new Set();
let renderQueue = [];
let isRendering = false;
let recycleTimer = null;

// Taille des pages à l'échelle 1 (index = numéro de page)
let pageSizes = [];

// Tokens pour annuler les rendus obsolètes
let drawToken = 0;
let resizeTimer = null;
let resetInteraction = () => {};

// Marge horizontale autour d'une page (voir .page dans PdfView.css)
const PAGE_MARGIN_X = 20;

/**
 * Initialise le viewer une fois le DOM prêt
 */
function initViewer() {
  if (isInitialized) return;

  container = document.getElementById('pdf-container');
  viewer = document.getElementById('viewer');
  contextMenu = document.getElementById('context-menu');

  if (!container || !viewer) {
    console.error('PdfView: Éléments DOM non trouvés');
    return;
  }

  if (!window.pdfjsLib) {
    console.error('PdfView: pdfjsLib non disponible');
    return;
  }

  // Configuration PDF.js - worker local
  window.pdfjsLib.GlobalWorkerOptions.workerSrc = './pdfjs/pdf.worker.min.js';

  setupEventListeners();
  setupIntersectionObserver();
  setupScrollBar();

  isInitialized = true;
}

/**
 * Configure l'IntersectionObserver pour le lazy loading
 */
function setupIntersectionObserver() {
  pageObserver = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        const pageNum = parseInt(entry.target.dataset.page, 10);
        if (entry.isIntersecting) {
          visiblePages.add(pageNum);
          queuePageRender(pageNum);
        } else {
          visiblePages.delete(pageNum);
        }
      }
      scheduleRecycle();
    },
    {
      root: container,
      rootMargin: CONFIG.INTERSECTION_MARGIN,
      threshold: CONFIG.INTERSECTION_THRESHOLD,
    }
  );
}

/**
 * Configure les écouteurs d'événements
 */
function setupEventListeners() {
  // Menu contextuel (clic droit / appui long)
  container.addEventListener('contextmenu', (e) => {
    e.preventDefault();
    showContextMenu(e.clientX, e.clientY);
  });

  // ═══ GESTES TACTILES — même comportement que les pages image de DocumentView.js ═══════════════════════
  //  • MODE SCROLL (zoom = 1) : défilement NATIF, aucun écouteur bloquant.
  //  • MODE ZOOM (zoom > 1, écran tactile) : défilement natif figé (overflow hidden + touch-action none) ;
  //    1 doigt = déplacement avec inertie, borné aux bords du contenu ; 2 doigts = zoom.
  //  • Double-tap : x2,5 sur le point tapé <-> retour à 1 (mode scroll).
  //  • Pinch relâché sous x1,15 : retour animé à 1 et au mode scroll.
  //  • Doigts « fantômes » (relâchement jamais transmis par la WebView) ignorés.
  let longPressTimer = null;
  const STALE_TOUCH_MS = 400;
  const touchLastSeen = new Map();   // identifier -> dernier événement reçu
  const ignoredTouches = new Set();  // doigts fantômes
  const liveTouches = (list) => Array.from(list || []).filter(t => !ignoredTouches.has(t.identifier));
  const pruneIgnored = (list) => {
    const present = new Set(Array.from(list || []).map(t => t.identifier));
    ignoredTouches.forEach(id => { if (!present.has(id)) ignoredTouches.delete(id); });
  };

  let pinch = null;                  // { ids, d0, z0, anchor, mx, my }
  let pinchFrame = 0;
  let pinchPending = null;
  let touchPan = null;                    // { id, x, y, t, px, py, vx, vy, moved }
  let lastTapTime = 0, lastTapX = 0, lastTapY = 0;
  let tapStartX = 0, tapStartY = 0, tapT0 = 0, tapMulti = false, tapMoved = false;

  // Défilement fait par le code quand le navigateur ne le fera pas pour CE geste :
  //  - geste commencé pendant que la page était encore figée (fin de dézoom) : touch-action est décidé au toucher ;
  //  - un doigt fantôme est encore « posé » : le navigateur voit un geste à plusieurs doigts et ne défile pas.
  let manualScroll = null;           // { id, x, y, left, top }
  const startManualScroll = (t, why) => {
    manualScroll = {
      id: t.identifier, x: t.clientX, y: t.clientY, left: container.scrollLeft, top: container.scrollTop,
      lx: t.clientX, ly: t.clientY, t: performance.now(), vx: 0, vy: 0, moved: false,
    };
    plog('manualScroll (' + why + ')');
  };

  // Chien de garde : pinch dézoomé au minimum dont la fin n'arrive jamais (touchend perdu par la WebView)
  let pinchWatchdog = 0;
  const armPinchWatchdog = () => {
    clearTimeout(pinchWatchdog);
    const dezoomed = userZoom < ZOOM_EXIT_THRESHOLD;
    pinchWatchdog = setTimeout(() => {
      if (!pinch) return;
      // Dézoomé au minimum : 0,6 s sans mouvement suffit. Zoomé : 1,5 s (fin du geste perdue par la WebView ;
      // sans ça le pinch restait « ouvert » : plus de déplacement au doigt ni de rendu net des pages).
      plog('WATCHDOG: pinch sans fin');
      endPinch();
      finishZoomAnimation();
    }, dezoomed ? 600 : 1500);
  };

  const pinchInfo = (a, b) => ({
    d: Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY) || 1,
    mx: (a.clientX + b.clientX) / 2,
    my: (a.clientY + b.clientY) / 2,
  });

  // Écouteur NON passif, attaché seulement pendant un pinch (bloque le défilement natif à 2 doigts) :
  // en mode scroll, aucun écouteur ne retarde le défilement.
  const onPinchMove = (e) => {
    if (!pinch) return;
    if (e.cancelable) e.preventDefault();
    const tl = liveTouches(e.touches);
    const a = tl.find(t => t.identifier === pinch.ids[0]);
    const b = tl.find(t => t.identifier === pinch.ids[1]);
    if (!a || !b) return;
    const p = pinchInfo(a, b);
    pinch.mx = p.mx; pinch.my = p.my;
    pinchPending = { zoom: pinch.z0 * (p.d / pinch.d0), mx: p.mx, my: p.my };
    if (!pinchFrame) {
      pinchFrame = requestAnimationFrame(() => {
        pinchFrame = 0;
        const q = pinchPending;
        pinchPending = null;
        if (q && pinch) setUserZoom(q.zoom, q.mx, q.my, pinch.anchor);
        armPinchWatchdog();
      });
    }
  };
  let pinchListening = false;
  const startPinchListening = () => {
    if (pinchListening) return;
    pinchListening = true;
    container.addEventListener('touchmove', onPinchMove, { passive: false });
  };
  const stopPinchListening = () => {
    if (!pinchListening) return;
    pinchListening = false;
    container.removeEventListener('touchmove', onPinchMove, { passive: false });
  };

  // Les 2 doigts du pinch = la paire la plus écartée. Un pointeur DUPLIQUÉ par la WebView (même position qu'un
  // vrai doigt, vu dans les logs : 3 « doigts » pour 2 posés) donnait une distance de départ ~0 : le zoom sautait
  // d'un coup au maximum au premier mouvement. Paire à moins de MIN_PINCH_DIST px : ce n'est pas un pinch.
  const MIN_PINCH_DIST = 24;
  const pickPinchPair = (tl) => {
    let best = null, bestD = 0;
    for (let i = 0; i < tl.length; i++) {
      for (let j = i + 1; j < tl.length; j++) {
        const d = Math.hypot(tl[i].clientX - tl[j].clientX, tl[i].clientY - tl[j].clientY);
        if (d > bestD) { bestD = d; best = [tl[i], tl[j]]; }
      }
    }
    return bestD >= MIN_PINCH_DIST ? best : null;
  };

  const startPinch = (a, b) => {
    stopPanInertia();
    cancelZoomAnimation();
    clearTimeout(longPressTimer);
    touchPan = null;
    const p = pinchInfo(a, b);
    pinch = { ids: [a.identifier, b.identifier], d0: p.d, z0: userZoom, anchor: captureAnchor(p.mx, p.my), mx: p.mx, my: p.my };
    isPinching = true;
    // Deux doigts = zoom uniquement : le défilement natif est coupé tout de suite
    container.style.overflow = 'hidden';
    startPinchListening();
    armPinchWatchdog();
  };

  /** Fin du pinch. Dézoomé (quasi) au maximum : retour animé à 1 puis mode scroll natif. */
  const endPinch = () => {
    clearTimeout(pinchWatchdog);
    if (!pinch) return;
    if (pinchFrame) { cancelAnimationFrame(pinchFrame); pinchFrame = 0; }
    const q = pinchPending;
    pinchPending = null;
    const { mx, my, anchor } = pinch;
    if (q) setUserZoom(q.zoom, q.mx, q.my, anchor);
    pinch = null;
    isPinching = false;
    stopPinchListening();
    plog('endPinch zoom=' + userZoom.toFixed(2));
    if (userZoom < ZOOM_EXIT_THRESHOLD) {
      animateZoomTo(MIN_ZOOM, mx, my, mx, my, 200);
    } else {
      syncZoomLock();
    }
  };

  const startPan = (t) => {
    stopPanInertia();
    touchPan = {
      id: t.identifier, x: t.clientX, y: t.clientY, t: performance.now(),
      px: container.scrollLeft, py: container.scrollTop, vx: 0, vy: 0, moved: false,
    };
  };

  // --- TOUCHSTART (passif) ---
  container.addEventListener('touchstart', (e) => {
    const now = performance.now();
    const fresh = new Set();
    for (const t of e.changedTouches) { touchLastSeen.set(t.identifier, now); fresh.add(t.identifier); }
    pruneIgnored(e.touches);
    for (const t of e.touches) {
      if (fresh.has(t.identifier) || ignoredTouches.has(t.identifier)) continue;
      if (now - (touchLastSeen.get(t.identifier) ?? -Infinity) > STALE_TOUCH_MS) ignoredTouches.add(t.identifier);
    }
    const tl = liveTouches(e.touches);
    const liveIds = new Set(tl.map(t => t.identifier));
    // Geste précédent jamais terminé (touchend perdu) : on le clôt
    if (pinch && !pinch.ids.every(id => liveIds.has(id))) endPinch();
    if (touchPan && !liveIds.has(touchPan.id)) touchPan = null;
    manualScroll = null;
    stopPanInertia();
    const healedLock = !pinch && tl.length === 1 && healScrollLock();
    plog(`TS touches=${e.touches.length} live=${tl.length} ghost=${ignoredTouches.size} zoom=${userZoom.toFixed(2)} locked=${zoomLocked} anim=${!!zoomAnimFrame} pinch=${!!pinch}`);
    if (tl.length === 0) return;

    clearTimeout(longPressTimer);

    // 2 doigts : PINCH (dans les deux modes)
    if (tl.length >= 2) {
      tapMulti = true;
      lastTapTime = 0;
      manualScroll = null;
      if (pinch) return;   // doigt supplémentaire : on garde les deux premiers
      const pair = pickPinchPair(tl);
      if (pair) { startPinch(pair[0], pair[1]); return; }
      // Doigts confondus (pointeur dupliqué) : traité comme UN seul doigt
      tl.length = 1;
    }

    // 1 doigt
    tapMulti = false;
    tapMoved = false;
    tapT0 = Date.now();
    tapStartX = tl[0].clientX;
    tapStartY = tl[0].clientY;

    // Appui long (menu contextuel du texte sélectionné)
    longPressTimer = setTimeout(() => {
      if (!tapMoved && !pinch) showContextMenu(tapStartX, tapStartY);
    }, 500);

    // Animation de zoom en cours : terminée tout de suite. Si elle ramenait au mode scroll, CE geste-ci ne sera
    // pas défilé par le navigateur (la page était encore figée au toucher) : on le fait défiler nous-mêmes.
    if (zoomAnimFrame) {
      const wasLocked = zoomLocked;
      finishZoomAnimation();
      if (wasLocked && !zoomLocked) { startManualScroll(tl[0], 'fin de dezoom'); return; }
    }
    // Verrou résiduel levé à l'instant : le navigateur ne défilera pas CE geste, le code s'en charge
    if (healedLock && !zoomLocked) { startManualScroll(tl[0], 'verrou résiduel'); return; }
    // MODE ZOOM : le doigt déplace la page
    if (zoomLocked) { startPan(tl[0]); return; }
    // MODE SCROLL avec un doigt fantôme encore posé : défilement fait par le code
    if (ignoredTouches.size > 0 || e.touches.length > tl.length) startManualScroll(tl[0], 'doigt fantome');
  }, { passive: true });

  // --- TOUCHMOVE (passif : en mode zoom, touch-action: none suffit à bloquer le défilement natif) ---
  container.addEventListener('touchmove', (e) => {
    const now = performance.now();
    for (const t of e.changedTouches) touchLastSeen.set(t.identifier, now);
    const tl = liveTouches(e.touches);
    const t0 = tl[0];
    if (t0 && Math.hypot(t0.clientX - tapStartX, t0.clientY - tapStartY) > 10) {
      tapMoved = true;
      clearTimeout(longPressTimer);
    }
    if (manualScroll && !pinch) {
      const m = tl.find(x => x.identifier === manualScroll.id);
      if (m) {
        const ms = manualScroll;
        container.scrollTop = ms.top - (m.clientY - ms.y);
        if (container.scrollWidth > container.clientWidth) container.scrollLeft = ms.left - (m.clientX - ms.x);
        const dt = Math.max(1, now - ms.t);
        ms.vx = 0.8 * ((m.clientX - ms.lx) / dt) + 0.2 * ms.vx;
        ms.vy = 0.8 * ((m.clientY - ms.ly) / dt) + 0.2 * ms.vy;
        ms.lx = m.clientX; ms.ly = m.clientY; ms.t = now;
        if (tapMoved) ms.moved = true;
      }
      return;
    }
    if (pinch || !touchPan) return;

    const t = tl.find(x => x.identifier === touchPan.id);
    if (!t) return;
    const dx = t.clientX - touchPan.x;
    const dy = t.clientY - touchPan.y;
    const dt = Math.max(1, now - touchPan.t);
    if (tapMoved) touchPan.moved = true;
    // Position flottante gardée à part (scrollLeft/Top sont arrondis) ; le navigateur borne aux bords du contenu
    touchPan.px -= dx;
    touchPan.py -= dy;
    container.scrollLeft = touchPan.px;
    container.scrollTop = touchPan.py;
    if (Math.abs(container.scrollLeft - touchPan.px) > 1) touchPan.px = container.scrollLeft;
    if (Math.abs(container.scrollTop - touchPan.py) > 1) touchPan.py = container.scrollTop;
    touchPan.vx = 0.8 * (dx / dt) + 0.2 * touchPan.vx;
    touchPan.vy = 0.8 * (dy / dt) + 0.2 * touchPan.vy;
    touchPan.x = t.clientX; touchPan.y = t.clientY; touchPan.t = now;
  }, { passive: true });

  // --- TOUCHEND / TOUCHCANCEL (passifs) ---
  const onTouchEnd = (e) => {
    if (e.touches.length === 0) {
      // Tous les doigts levés : le prochain geste doit pouvoir défiler (voir healScrollLock)
      setTimeout(healScrollLock, 90);
      setTimeout(healScrollLock, 400);
    }
    for (const t of e.changedTouches) touchLastSeen.delete(t.identifier);
    const ch = Array.from(e.changedTouches).filter(t => !ignoredTouches.has(t.identifier));
    for (const t of e.changedTouches) ignoredTouches.delete(t.identifier);
    pruneIgnored(e.touches);
    const tl = liveTouches(e.touches);
    clearTimeout(longPressTimer);
    plog(`${e.type === 'touchcancel' ? 'TCANCEL' : 'TE'} touches=${e.touches.length} live=${tl.length} pinch=${!!pinch} pan=${!!touchPan} zoom=${userZoom.toFixed(2)} locked=${zoomLocked} st=${Math.round(container.scrollTop)}`);
    if (manualScroll && (tl.length === 0 || e.type === 'touchcancel')) {
      const ms = manualScroll;
      manualScroll = null;
      // Même élan qu'un défilement natif quand le doigt est lâché en mouvement
      if (e.type !== 'touchcancel' && ms.moved && performance.now() - ms.t < 80) {
        startPanInertia(container.scrollWidth > container.clientWidth ? ms.vx : 0, ms.vy, true);
        lastTapTime = 0;
        return;
      }
    }

    if (e.type === 'touchcancel') {
      endPinch();
      touchPan = null;
      lastTapTime = 0;
      return;
    }
    if (ch.length === 0) return;

    // Fin (partielle) d'un pinch : jamais de double-tap
    if (pinch) {
      if (tl.length >= 2) {
        const a = tl.find(t => t.identifier === pinch.ids[0]);
        const b = tl.find(t => t.identifier === pinch.ids[1]);
        if (!a || !b) {
          endPinch();
          const pair = pickPinchPair(tl);
          if (pair) startPinch(pair[0], pair[1]);
        }
        return;
      }
      endPinch();
      lastTapTime = 0;
      // Un doigt reste posé en mode zoom : il continue de déplacer la page
      if (tl.length === 1 && zoomLocked && !zoomAnimFrame) startPan(tl[0]);
      return;
    }

    const now = Date.now();
    const c = ch[0];
    const wasTap = ch.length === 1 && !tapMulti && now - tapT0 < 500 &&
      Math.hypot(c.clientX - tapStartX, c.clientY - tapStartY) < 10;

    // DOUBLE-TAP : mode scroll <-> mode zoom
    if (wasTap && tl.length === 0 && lastTapTime && now - lastTapTime < 300 &&
        Math.hypot(c.clientX - lastTapX, c.clientY - lastTapY) < 40) {
      lastTapTime = 0;
      touchPan = null;
      if (userZoom > MIN_ZOOM + 0.001) {
        animateZoomTo(MIN_ZOOM, c.clientX, c.clientY, c.clientX, c.clientY);
      } else {
        const r = container.getBoundingClientRect();
        animateZoomTo(DOUBLE_TAP_ZOOM, c.clientX, c.clientY, r.left + r.width / 2, r.top + r.height / 2);
      }
      return;
    }
    if (tl.length === 0) {
      if (wasTap) { lastTapTime = now; lastTapX = c.clientX; lastTapY = c.clientY; }
      else lastTapTime = 0;
    }

    // Fin d'un déplacement en mode zoom : inertie (sauf si le doigt s'était arrêté)
    if (touchPan) {
      const p = touchPan;
      if (tl.length === 0) {
        touchPan = null;
        if (p.moved && performance.now() - p.t < 80) startPanInertia(p.vx, p.vy);
      } else {
        startPan(tl[0]);
      }
    }
  };
  container.addEventListener('touchend', onTouchEnd, { passive: true });
  container.addEventListener('touchcancel', onTouchEnd, { passive: true });

  // Fermer le menu au clic ailleurs
  document.addEventListener('click', (e) => {
    if (contextMenu && !contextMenu.contains(e.target)) {
      hideContextMenu();
    }
  });

  let wheelFactor = 1, wheelX = 0, wheelY = 0, wheelFrame = 0;
  // Zoom : Ctrl + molette (PC) / pincement du pavé tactile — centré sur le curseur
  container.addEventListener('wheel', (e) => {
    if (!(e.ctrlKey || e.metaKey)) return;
    e.preventDefault(); // pas de zoom de la WebView
    // deltaMode 1 = lignes (souris classique) : converti en pixels
    const delta = e.deltaMode === 1 ? e.deltaY * 16 : e.deltaY;
    // Plusieurs événements par image sont regroupés : un seul recalcul par frame
    wheelFactor *= Math.exp(-delta * 0.002);
    wheelX = e.clientX; wheelY = e.clientY;
    if (!wheelFrame) {
      wheelFrame = requestAnimationFrame(() => {
        wheelFrame = 0;
        const f = wheelFactor; wheelFactor = 1;
        setUserZoom(userZoom * f, wheelX, wheelY);
      });
    }
  }, { passive: false });

  // Raccourcis clavier : Ctrl + / Ctrl - / Ctrl 0
  window.addEventListener('keydown', (e) => {
    if (!(e.ctrlKey || e.metaKey)) return;
    if (e.key === '+' || e.key === '=') { e.preventDefault(); zoomIn(); }
    else if (e.key === '-') { e.preventDefault(); zoomOut(); }
    else if (e.key === '0') { e.preventDefault(); resetZoom(); }
  });

  // Déplacement dans la page zoomée : glisser avec le bouton du milieu, ou avec le bouton gauche
  // sur une zone sans texte (sur du texte, le glisser sélectionne comme d'habitude)
  let pan = null;
  container.addEventListener('mousedown', (e) => {
    const onText = e.target.closest?.('.textLayer span, a.linkAnnotation');
    const canPan = e.button === 1 || (e.button === 0 && !onText && userZoom > 1.001);
    if (!canPan) return;
    e.preventDefault();
    pan = { x: e.clientX, y: e.clientY, left: container.scrollLeft, top: container.scrollTop };
    container.classList.add('is-panning');
  });
  window.addEventListener('mousemove', (e) => {
    if (!pan) return;
    container.scrollLeft = pan.left - (e.clientX - pan.x);
    container.scrollTop = pan.top - (e.clientY - pan.y);
  });
  const endPan = () => {
    if (!pan) return;
    pan = null;
    container.classList.remove('is-panning');
  };
  window.addEventListener('mouseup', endPan);
  window.addEventListener('blur', endPan);

  // Remise à zéro de tout état de geste resté bloqué (ex. changement d'onglet en plein toucher) :
  // sinon `overflow: hidden` posé pendant un pincement empêche ensuite tout défilement.
  resetInteraction = () => {
    endPan();
    clearTimeout(longPressTimer);
    if (pinchFrame) { cancelAnimationFrame(pinchFrame); pinchFrame = 0; }
    pinchPending = null;
    pinch = null;
    touchPan = null;
    manualScroll = null;
    clearTimeout(pinchWatchdog);
    isPinching = false;
    stopPinchListening();
    stopPanInertia();
    ignoredTouches.clear();
    touchLastSeen.clear();
    // Le verrou du défilement correspond TOUJOURS au zoom courant (jamais d'overflow hidden resté bloqué)
    zoomLocked = false;
    container.style.overflow = '';
    container.style.touchAction = '';
    syncZoomLock();
  };
  document.addEventListener('visibilitychange', () => { if (!document.hidden) resetInteraction(); });
  window.addEventListener('focus', resetInteraction);
  window.addEventListener('pageshow', resetInteraction);

  // Actions du menu contextuel
  if (contextMenu) {
    contextMenu.addEventListener('click', (e) => {
      const action = e.target.dataset.action;
      hideContextMenu();

      switch (action) {
        case 'copy':
          copySelectedText();
          break;
        case 'share':
          shareSelectedText();
          break;
      }
    });
  }

  // Détecter la page actuelle lors du scroll (debounced)
  let scrollTimer = null;
  container.addEventListener('scroll', () => {
    clearTimeout(scrollTimer);
    scrollTimer = setTimeout(updateCurrentPage, CONFIG.SCROLL_DEBOUNCE);
  });
}

/**
 * Met à jour le numéro de page courante
 */
function updateCurrentPage() {
  if (zoomActive || visiblePages.size === 0) return;
  const containerRect = container.getBoundingClientRect();
  const containerCenter = containerRect.top + containerRect.height / 2;

  // Seules les pages visibles (IntersectionObserver) sont mesurées : pas de lecture de toute la liste
  for (const pageNum of [...visiblePages].sort((a, b) => a - b)) {
    const page = document.getElementById(`page-${pageNum}`);
    if (!page) continue;
    const rect = page.getBoundingClientRect();
    if (rect.top <= containerCenter && rect.bottom >= containerCenter) {
      if (currentPage !== pageNum) {
        currentPage = pageNum;
        if (window.webview_plus) {
          window.webview_plus.callHandler('onPageChanged', { page: currentPage, totalPages: totalPages });
        }
      }
      break;
    }
  }
}

/**
 * Ajoute une page à la file de rendu avec priorité
 */
function queuePageRender(pageNum) {
  if (zoomActive) return;   // pas de rendu en plein zoom : redrawVisiblePages s'en charge une fois stabilisé
  if (renderedPages.has(pageNum) || renderQueue.includes(pageNum)) return;

  // Insérer avec priorité : les pages proches de la page courante en premier
  const priority = Math.abs(pageNum - currentPage);
  let insertIndex = renderQueue.findIndex(p => Math.abs(p - currentPage) > priority);
  if (insertIndex === -1) {
    renderQueue.push(pageNum);
  } else {
    renderQueue.splice(insertIndex, 0, pageNum);
  }

  // Ajouter aussi les pages voisines pour le préchargement
  for (let offset = 1; offset <= CONFIG.PRELOAD_PAGES; offset++) {
    const before = pageNum - offset;
    const after = pageNum + offset;
    if (before >= 1 && !renderedPages.has(before) && !renderQueue.includes(before)) {
      renderQueue.push(before);
    }
    if (after <= totalPages && !renderedPages.has(after) && !renderQueue.includes(after)) {
      renderQueue.push(after);
    }
  }

  processRenderQueue();
}

/**
 * Traite la file de rendu page par page
 */
async function processRenderQueue() {
  if (isRendering || renderQueue.length === 0) return;
  isRendering = true;

  const token = drawToken;
  while (renderQueue.length > 0 && token === drawToken) {
    const pageNum = renderQueue.shift();
    if (!renderedPages.has(pageNum)) {
      await drawPage(pageNum, null, token);
      if (token !== drawToken) break;   // zoom entre-temps : rendu obsolète
      renderedPages.add(pageNum);
    }
  }

  isRendering = false;
  // Le zoom a invalidé le lot : on reprend s'il reste des pages (hors zoom en cours)
  if (token !== drawToken && !zoomActive && renderQueue.length > 0) processRenderQueue();
}

/**
 * Planifie le recyclage des pages hors-écran
 */
function scheduleRecycle() {
  clearTimeout(recycleTimer);
  recycleTimer = setTimeout(recyclePagesOutOfView, CONFIG.RECYCLE_DELAY);
}

/**
 * Libère la mémoire des pages loin de la vue
 */
function recyclePagesOutOfView() {
  if (renderedPages.size <= CONFIG.KEEP_PAGES * 2 + 1) return;

  const minKeep = Math.max(1, currentPage - CONFIG.KEEP_PAGES);
  const maxKeep = Math.min(totalPages, currentPage + CONFIG.KEEP_PAGES);

  for (const pageNum of renderedPages) {
    if (pageNum < minKeep || pageNum > maxKeep) {
      unrenderPage(pageNum);
      renderedPages.delete(pageNum);
    }
  }
}

/**
 * Supprime le rendu d'une page (garde le placeholder)
 */
function unrenderPage(pageNum) {
  const el = document.getElementById(`page-${pageNum}`);
  if (!el) return;

  const canvas = el.querySelector('canvas');
  const textLayer = el.querySelector('.textLayer');
  if (canvas) canvas.remove();
  if (textLayer) textLayer.remove();

  // Ajouter un indicateur de chargement léger
  if (!el.querySelector('.page-loading')) {
    const loader = document.createElement('div');
    loader.className = 'page-loading';
    el.appendChild(loader);
  }
}

/**
 * Charge un PDF depuis des données base64 (appelé par Flutter)
 */
async function loadPdfFromFlutter(initialPage = 1, darkMode = false) {
  let base64Data = null;
  try {
    base64Data = await window.webview_plus.callHandler('getPdfData');
  } catch (error) {
    console.error('PdfView: getPdfData a échoué:', error);
  }
  if (typeof base64Data !== 'string' || base64Data.length === 0) {
    showError('Impossible de lire le PDF');
    window.webview_plus?.callHandler('onPdfError', { error: 'getPdfData: aucune donnée' });
    return;
  }
  await loadPdfFromBase64(base64Data, initialPage, darkMode);
}

/**
 * Charge un PDF depuis base64
 */
async function loadPdfFromBase64(base64Data, initialPage = 1, darkMode = false) {

  const binaryString = atob(base64Data);
  const bytes = new Uint8Array(binaryString.length);
  for (let i = 0; i < binaryString.length; i++) {
    bytes[i] = binaryString.charCodeAt(i);
  }

  await loadPdfInternal({ data: bytes }, initialPage, darkMode);
}

/**
 * Charge un PDF depuis un chemin de fichier
 */
async function loadPdf(path, initialPage = 1, darkMode = false) {

  if (!window.pdfjsLib) {
    console.error('PdfView: pdfjsLib non disponible!');
    showError('PDF.js non chargé');
    if (window.webview_plus) {
      window.webview_plus.callHandler('onPdfError', { error: 'pdfjsLib non disponible' });
    }
    return;
  }

  await loadPdfInternal({ url: path }, initialPage, darkMode);
}

/**
 * Charge un PDF (implémentation interne avec rendu virtualisé)
 */
async function loadPdfInternal(source, initialPage = 1, darkMode = false) {
  if (!isInitialized) {
    initViewer();
  }

  if (!window.pdfjsLib) {
    console.error('PdfView: pdfjsLib non disponible');
    showError('PDF.js non chargé');
    if (window.webview_plus) {
      window.webview_plus.callHandler('onPdfError', { error: 'pdfjsLib non disponible' });
    }
    return;
  }

  // Reset de l'état
  visiblePages.clear();
  renderedPages.clear();
  renderQueue = [];
  pageSizes = [];

  // Appliquer le mode sombre
  if (darkMode) {
    document.body.classList.add('dark-mode');
  } else {
    document.body.classList.remove('dark-mode');
  }

  showLoading();

  try {
    // Charger le document PDF
    const loadingTask = window.pdfjsLib.getDocument(source);
    pdfDoc = await loadingTask.promise;
    totalPages = pdfDoc.numPages;
    currentPage = Math.min(Math.max(1, initialPage), totalPages);

    // Calculer l'échelle optimale
    await calculateOptimalScale();

    // Créer les placeholders pour toutes les pages (très rapide)
    await createPagePlaceholders();

    // Naviguer vers la page initiale
    if (initialPage > 1 && initialPage <= totalPages) {
      scrollToPage(initialPage, false);
    }

    // Notifier Flutter que le PDF est prêt
    if (window.webview_plus) {
      window.webview_plus.callHandler('onPdfLoaded', {
        totalPages: totalPages,
      });
    }
  } catch (error) {
    console.error('PdfView: Erreur de chargement:', error);
    showError('Impossible de charger le PDF: ' + error.message);
    if (window.webview_plus) {
      window.webview_plus.callHandler('onPdfError', {
        error: error.message
      });
    }
  }

  hideLoading();
}

/**
 * Calcule l'échelle pour que la première page occupe la largeur du conteneur
 */
async function calculateOptimalScale() {
  if (!pdfDoc) return;

  const firstPage = await pdfDoc.getPage(1);
  const viewport = firstPage.getViewport({ scale: 1 });
  const containerWidth = (container?.clientWidth || window.innerWidth) - PAGE_MARGIN_X;
  baseScale = Math.max(containerWidth, 50) / viewport.width;
  scale = baseScale * userZoom;
}

/**
 * Crée des placeholders (divs vides) pour toutes les pages
 * C'est très rapide car on ne rend rien, juste les dimensions
 */
async function createPagePlaceholders() {
  if (!pdfDoc || !viewer) return;

  viewer.innerHTML = '';

  // Obtenir les dimensions de toutes les pages en batch
  const pagePromises = [];
  for (let i = 1; i <= totalPages; i++) {
    pagePromises.push(pdfDoc.getPage(i).then(page => {
      const viewport = page.getViewport({ scale: 1 });
      pageSizes[i] = { w: viewport.width, h: viewport.height };
      return { pageNum: i, width: viewport.width, height: viewport.height };
    }));
  }

  const pageInfos = await Promise.all(pagePromises);

  // Créer tous les placeholders dans un fragment (1 seul reflow)
  const fragment = document.createDocumentFragment();

  for (const info of pageInfos) {
    const pageContainer = document.createElement('div');
    pageContainer.className = 'page';
    pageContainer.id = `page-${info.pageNum}`;
    pageContainer.dataset.page = String(info.pageNum);
    // Taille pilotée par la variable CSS --s du viewer (voir applyScaleToDom) : un changement de zoom
    // = UNE écriture de style, au lieu d'une boucle sur toutes les pages.
    pageContainer.style.setProperty('--pw', String(info.width));
    pageContainer.style.setProperty('--ph', String(info.height));
    pageContainer.style.position = 'relative';

    // Indicateur de chargement
    const loader = document.createElement('div');
    loader.className = 'page-loading';
    pageContainer.appendChild(loader);

    fragment.appendChild(pageContainer);

    // Observer cette page pour le lazy loading
    pageObserver.observe(pageContainer);
  }

  viewer.appendChild(fragment);
  applyScaleToDom();
}

/** Applique l'échelle courante à toutes les pages via une seule variable CSS. */
function applyScaleToDom() {
  if (viewer) viewer.style.setProperty('--s', String(scale));
}

/**
 * Dessine une page à l'échelle courante
 */
async function drawPage(pageNum, page, token) {
  const el = document.getElementById(`page-${pageNum}`);
  if (!el || !pdfDoc) return;

  const stale = () => token !== undefined && token !== drawToken;

  page = page || await pdfDoc.getPage(pageNum);
  if (stale()) return;

  const viewport = page.getViewport({ scale: scale });

  // Canvas pour le rendu
  const canvas = document.createElement('canvas');
  const dpr = window.devicePixelRatio || 1;
  // Nombre de pixels borné : à fort zoom (x5 sur un écran haute densité) le canvas dépassait des dizaines de
  // millions de pixels => rendu très lent, mémoire saturée. Au-delà, le rendu est un peu moins fin mais fluide.
  const MAX_CANVAS_PIXELS = 12 * 1024 * 1024;
  const outScale = Math.min(dpr, Math.sqrt(MAX_CANVAS_PIXELS / Math.max(1, viewport.width * viewport.height)));
  canvas.width = Math.max(1, Math.floor(viewport.width * outScale));
  canvas.height = Math.max(1, Math.floor(viewport.height * outScale));
  // Taille CSS = 100% de la page (suit la variable --s sans JS pendant un zoom)
  canvas.style.width = '100%';
  canvas.style.height = '100%';
  canvas.style.position = 'absolute';
  canvas.style.top = '0';
  canvas.style.left = '0';

  // Premier rendu de la page (loader encore présent) : fondu ; re-rendu (zoom) : remplacement sans animation
  if (el.querySelector('.page-loading')) canvas.classList.add('page-fade-in');

  const ctx = canvas.getContext('2d');
  ctx.scale(outScale, outScale);

  await page.render({
    canvasContext: ctx,
    viewport: viewport
  }).promise;
  if (stale()) return;

  // Couche de texte pour la sélection (utilise l'API officielle PDF.js)
  const textLayer = document.createElement('div');
  textLayer.className = 'textLayer';
  // IMPORTANT: positionner EXACTEMENT sur le canvas
  textLayer.style.position = 'absolute';
  textLayer.style.left = '0';
  textLayer.style.top = '0';
  textLayer.style.width = `${viewport.width}px`;
  textLayer.style.height = `${viewport.height}px`;
  textLayer.style.overflow = 'hidden';

  try {
    const textContent = await page.getTextContent();
    if (stale()) return;

    let textLayerRendered = false;

    await renderTextLayerManual(textContent, textLayer, viewport);
  } catch (e) {
    console.warn('PdfView: Erreur rendu texte page', pageNum, e);
  }

  // Couche d'annotations pour les liens cliquables
  const annotationLayer = document.createElement('div');
  annotationLayer.className = 'annotationLayer';
  annotationLayer.style.position = 'absolute';
  annotationLayer.style.left = '0';
  annotationLayer.style.top = '0';
  annotationLayer.style.width = `${viewport.width}px`;
  annotationLayer.style.height = `${viewport.height}px`;

  try {
    const annotations = await page.getAnnotations();
    if (annotations && annotations.length > 0) {
      await renderAnnotations(annotations, annotationLayer, viewport, page);
    }
  } catch (e) {
    console.warn('PdfView: Erreur rendu annotations page', pageNum, e);
  }

  // Supprimer l'ancien contenu et l'indicateur de chargement
  el.querySelector('canvas')?.remove();
  el.querySelector('.textLayer')?.remove();
  el.querySelector('.annotationLayer')?.remove();
  el.querySelector('.page-loading')?.remove();

  el.append(canvas, textLayer, annotationLayer);
}

/**
 * Rendu manuel de la couche de texte
 * Positionne les spans de texte exactement sur le texte rendu du canvas
 */
async function renderTextLayerManual(textContent, container, viewport) {
  for (const item of textContent.items) {
    if (!item.str || item.str.length === 0) continue;

    // Combiner la transformation de l'item avec celle du viewport
    // item.transform = [scaleX, skewY, skewX, scaleY, x, y] en coordonnées PDF
    // viewport.transform convertit PDF -> écran
    const tx = window.pdfjsLib.Util.transform(viewport.transform, item.transform);


    // tx = [a, b, c, d, e, f] - matrice affine résultante
    // Taille de police = magnitude du vecteur de transformation
    const fontHeight = Math.sqrt(tx[0] * tx[0] + tx[1] * tx[1]);
    const angle = Math.atan2(tx[1], tx[0]);

    // Position en pixels (tx[4]=X, tx[5]=Y déjà transformés)
    const left = tx[4];
    const top = tx[5] - fontHeight * 0.85; // ajuster pour baseline->top

    const span = document.createElement('span');
    span.textContent = item.str;
    span.style.position = 'absolute';
    span.style.left = `${left}px`;
    span.style.top = `${top}px`;
    span.style.fontSize = `${fontHeight}px`;
    span.style.fontFamily = 'sans-serif';
    span.style.whiteSpace = 'pre';
    span.style.color = 'transparent';
    span.style.cursor = 'text';
    span.style.transformOrigin = '0 0';

    // scaleX pour correspondre à la largeur du texte PDF
    if (item.width && item.width > 0) {
      const targetWidth = item.width * viewport.scale;
      const avgCharWidth = fontHeight * 0.52;
      const naturalWidth = avgCharWidth * item.str.length;
      if (naturalWidth > 0) {
        let transform = `scaleX(${targetWidth / naturalWidth})`;
        if (Math.abs(angle) > 0.001) {
          transform = `rotate(${angle}rad) ${transform}`;
        }
        span.style.transform = transform;
      }
    } else if (Math.abs(angle) > 0.001) {
      span.style.transform = `rotate(${angle}rad)`;
    }

    container.appendChild(span);
  }
}

/**
 * Rendu des annotations (liens cliquables)
 */
async function renderAnnotations(annotations, container, viewport, page) {
  for (const annotation of annotations) {
    // On ne traite que les liens
    if (annotation.subtype !== 'Link') continue;
    if (!annotation.rect) continue;

    // Convertir le rectangle PDF en coordonnées écran
    const rect = viewport.convertToViewportRectangle(annotation.rect);
    const left = Math.min(rect[0], rect[2]);
    const top = Math.min(rect[1], rect[3]);
    const width = Math.abs(rect[2] - rect[0]);
    const height = Math.abs(rect[3] - rect[1]);

    const link = document.createElement('a');
    link.className = 'linkAnnotation';
    link.style.position = 'absolute';
    link.style.left = `${left}px`;
    link.style.top = `${top}px`;
    link.style.width = `${width}px`;
    link.style.height = `${height}px`;
    link.style.cursor = 'pointer';

    // Lien externe (URL)
    if (annotation.url) {
      link.href = annotation.url;
      link.target = '_blank';
      link.rel = 'noopener noreferrer';
      link.addEventListener('click', (e) => {
        e.preventDefault();
        // Notifier Flutter pour ouvrir le lien
        if (window.webview_plus) {
          window.webview_plus.callHandler('onLinkClicked', { url: annotation.url });
        } else {
          window.open(annotation.url, '_blank');
        }
      });
    }
    // Lien interne (vers une autre page du PDF)
    else if (annotation.dest) {
      link.href = '#';
      link.addEventListener('click', async (e) => {
        e.preventDefault();
        try {
          let destPage = 1;
          if (typeof annotation.dest === 'string') {
            // Destination nommée
            const dest = await pdfDoc.getDestination(annotation.dest);
            if (dest) {
              const ref = dest[0];
              destPage = await pdfDoc.getPageIndex(ref) + 1;
            }
          } else if (Array.isArray(annotation.dest)) {
            // Destination explicite [pageRef, ...]
            const ref = annotation.dest[0];
            destPage = await pdfDoc.getPageIndex(ref) + 1;
          }
          scrollToPage(destPage);
          if (window.webview_plus) {
            window.webview_plus.callHandler('onPageChanged', { page: destPage, totalPages: totalPages });
          }
        } catch (err) {
          console.warn('PdfView: Navigation lien interne échouée', err);
        }
      });
    }
    // Action GoTo
    else if (annotation.action && annotation.action.dest) {
      link.href = '#';
      link.addEventListener('click', async (e) => {
        e.preventDefault();
        try {
          const dest = annotation.action.dest;
          let destPage = 1;
          if (Array.isArray(dest)) {
            const ref = dest[0];
            destPage = await pdfDoc.getPageIndex(ref) + 1;
          }
          scrollToPage(destPage);
        } catch (err) {
          console.warn('PdfView: Navigation GoTo échouée', err);
        }
      });
    }

    container.appendChild(link);
  }
}

/**
 * Change le niveau de zoom utilisateur
 */
// 1.0 = page ajustée à la largeur (et centrée) : on ne peut pas dézoomer en dessous.
const MIN_ZOOM = 1.0;
const MAX_ZOOM = 5.0;
const DOUBLE_TAP_ZOOM = 2.5;
const ZOOM_EXIT_THRESHOLD = 1.15;   // pinch relâché en dessous : retour animé à 1 (mode scroll)

// Écran tactile : en mode zoom, le défilement natif est figé et le doigt déplace la page (voir setupEventListeners).
// Souris / pavé tactile : le défilement natif (barres, molette) reste actif quand on est zoomé.
const IS_TOUCH_DEVICE = (window.matchMedia && window.matchMedia('(pointer: coarse)').matches) ||
  (!window.matchMedia && 'ontouchstart' in window);

let zoomLocked = false;     // mode zoom tactile : overflow hidden + touch-action none sur le conteneur
let zoomAnimFrame = 0;      // animation de zoom (double-tap, retour à 1)
let zoomAnimFinish = null;  // termine l'animation en cours tout de suite
let panInertiaFrame = 0;

/** Met le verrou du défilement natif en accord avec le zoom courant. */
function syncZoomLock() {
  if (!container) return;
  const want = IS_TOUCH_DEVICE && userZoom > MIN_ZOOM + 0.001;
  if (want !== zoomLocked) plog(want ? 'LOCK (mode zoom)' : 'UNLOCK (mode scroll)');
  zoomLocked = want;
  container.style.overflow = want ? 'hidden' : '';
  container.style.touchAction = want ? 'none' : '';
  container.classList.toggle('is-zoom-locked', want);
  if (!want) stopPanInertia();
}

/**
 * Filet de sécurité : zoom minimum, aucun geste ni animation en cours -> jamais de verrou résiduel
 * (overflow hidden / touch-action none posés pendant un pincement dont la fin a été perdue). Sans lui le PDF
 * ne défilait plus du tout. Retourne true si un verrou résiduel vient d'être levé.
 */
function healScrollLock() {
  if (!container || isPinching || zoomAnimFrame) return false;
  if (userZoom > MIN_ZOOM + 0.001) return false;
  const stuck = zoomLocked || container.style.overflow === 'hidden' || container.style.touchAction === 'none' ||
    container.classList.contains('is-zoom-locked');
  if (!stuck) return false;
  plog('HEAL: verrou résiduel levé');
  syncZoomLock();
  return true;
}

function stopPanInertia() {
  if (panInertiaFrame) {
    cancelAnimationFrame(panInertiaFrame);
    panInertiaFrame = 0;
  }
}

/** Élan après un déplacement au doigt en mode zoom (vitesse en px/ms). Il s'arrête net contre un bord. */
function startPanInertia(vx, vy, anyMode = false) {
  stopPanInertia();
  if ((!zoomLocked && !anyMode) || Math.hypot(vx, vy) < 0.05) return;
  const decayPerMs = anyMode ? 0.997 : 0.995;   // élan un peu plus long en mode scroll (proche du fling natif)
  let px = container.scrollLeft, py = container.scrollTop;
  let last = performance.now();
  const step = (now) => {
    const dt = Math.min(32, now - last);
    last = now;
    px -= vx * dt;
    py -= vy * dt;
    container.scrollLeft = px;
    container.scrollTop = py;
    if (Math.abs(container.scrollLeft - px) > 1) { px = container.scrollLeft; vx = 0; }
    if (Math.abs(container.scrollTop - py) > 1) { py = container.scrollTop; vy = 0; }
    const decay = Math.pow(decayPerMs, dt);
    vx *= decay; vy *= decay;
    if ((!zoomLocked && !anyMode) || Math.hypot(vx, vy) < 0.02) { panInertiaFrame = 0; return; }
    panInertiaFrame = requestAnimationFrame(step);
  };
  panInertiaFrame = requestAnimationFrame(step);
}

/**
 * Zoom animé vers [target] : le point du contenu sous (fromX, fromY) glisse vers (toX, toY) pendant que
 * l'échelle change. Les bornes du défilement empêchent de sortir du contenu.
 */
function animateZoomTo(target, fromX, fromY, toX, toY, duration = 240) {
  if (!pdfDoc || !container) return;
  cancelZoomAnimation();
  stopPanInertia();
  const z0 = userZoom;
  const anchor = captureAnchor(fromX, fromY);
  const t0 = performance.now();
  const apply = (k) => setUserZoom(z0 + (target - z0) * k, fromX + (toX - fromX) * k, fromY + (toY - fromY) * k, anchor);
  const finish = () => {
    if (zoomAnimFrame) cancelAnimationFrame(zoomAnimFrame);
    zoomAnimFrame = 0;
    zoomAnimFinish = null;
    apply(1);
    syncZoomLock();
  };
  const step = (now) => {
    const t = Math.min(1, (now - t0) / duration);
    if (t >= 1) { finish(); return; }
    apply(1 - Math.pow(1 - t, 3));   // décélération
    zoomAnimFrame = requestAnimationFrame(step);
  };
  zoomAnimFinish = finish;
  zoomAnimFrame = requestAnimationFrame(step);
}

function cancelZoomAnimation() {
  if (zoomAnimFrame) cancelAnimationFrame(zoomAnimFrame);
  zoomAnimFrame = 0;
  zoomAnimFinish = null;
}

/** Termine immédiatement l'animation de zoom en cours (un doigt vient d'être posé). */
function finishZoomAnimation() {
  if (zoomAnimFinish) zoomAnimFinish();
}
let zoomRedrawTimer = null;
let zoomActive = false;   // vrai entre le début d'un geste de zoom et le re-rendu net

/**
 * Mémorise le point du contenu situé sous (clientX, clientY) : la page concernée et la position RELATIVE
 * à cette page (0..1). Indépendant du centrage / des marges, donc valable avant ET après un changement d'échelle.
 */
function captureAnchor(clientX, clientY) {
  // Pages visibles uniquement (toute la liste si l'observateur n'a rien encore signalé)
  let pages = [];
  for (const n of visiblePages) { const el = document.getElementById(`page-${n}`); if (el) pages.push(el); }
  if (pages.length === 0) pages = viewer.querySelectorAll('.page');
  let best = null, bestDist = Infinity;
  for (const el of pages) {
    const r = el.getBoundingClientRect();
    const d = clientY < r.top ? r.top - clientY : clientY > r.bottom ? clientY - r.bottom : 0;
    if (d < bestDist) { bestDist = d; best = { el, r }; }
  }
  if (!best || !best.r.width || !best.r.height) return null;
  return {
    el: best.el,
    fx: (clientX - best.r.left) / best.r.width,
    fy: (clientY - best.r.top) / best.r.height,
  };
}

/** Fait défiler le conteneur pour que le point mémorisé se retrouve sous (clientX, clientY). */
function applyAnchor(anchor, clientX, clientY) {
  if (!anchor) return;
  const r = anchor.el.getBoundingClientRect();
  container.scrollLeft += (r.left + anchor.fx * r.width) - clientX;
  container.scrollTop += (r.top + anchor.fy * r.height) - clientY;
}

/**
 * Change le zoom en gardant le point d'ancrage sous (clientX, clientY) (centre du conteneur par défaut).
 * `anchor` (facultatif) : point du contenu à suivre pendant tout un pincement (il suit alors aussi le
 * déplacement des doigts). Les pages sont étirées tout de suite, puis re-rendues nettes après une pause.
 */
function setUserZoom(newZoom, clientX, clientY, anchor) {
  if (!pdfDoc || !container || !viewer) return;

  const clampedZoom = Math.max(MIN_ZOOM, Math.min(MAX_ZOOM, newZoom));
  if (Math.abs(clampedZoom - userZoom) < 0.001 && !anchor) return;

  const rect = container.getBoundingClientRect();
  const cx = clientX ?? rect.left + rect.width / 2;
  const cy = clientY ?? rect.top + rect.height / 2;
  const point = anchor ?? captureAnchor(cx, cy);

  userZoom = clampedZoom;
  scale = baseScale * userZoom;

  // Annule les rendus en cours et masque les couches de texte périmées (CSS : .zooming)
  zoomActive = true;
  drawToken++;
  renderQueue = [];
  viewer.classList.add('zooming');

  // Étirement instantané de toutes les pages : une seule variable CSS
  applyScaleToDom();

  // Le même point du contenu reste sous les doigts
  applyAnchor(point, cx, cy);

  // Re-rendu net des pages visibles une fois le zoom stabilisé
  clearTimeout(zoomRedrawTimer);
  zoomRedrawTimer = setTimeout(function again() {
    if (isPinching) { zoomRedrawTimer = setTimeout(again, 150); return; }   // jamais de rendu net en plein geste
    redrawVisiblePages();
  }, 200);

  // Mode zoom / mode scroll (pas pendant un pinch : le verrou est remis à la fin du geste)
  if (!isPinching) syncZoomLock();

  if (window.webview_plus) {
    window.webview_plus.callHandler('onZoomChanged', { zoom: userZoom });
  }
}

/**
 * Re-rend les pages visibles à l'échelle courante (après un zoom).
 */
async function redrawVisiblePages() {
  const token = ++drawToken;
  renderedPages.clear();
  renderQueue = [];

  // Couches de texte / annotations périmées des pages hors écran : supprimées une seule fois ici
  for (const el of viewer.querySelectorAll('.textLayer, .annotationLayer')) {
    if (!visiblePages.has(Number(el.parentElement?.dataset.page))) el.remove();
  }
  zoomActive = false;

  const order = [...visiblePages].sort((a, b) => Math.abs(a - currentPage) - Math.abs(b - currentPage));
  for (const pageNum of order) {
    if (token !== drawToken) return;
    await drawPage(pageNum, null, token);
    if (token !== drawToken) return;
    renderedPages.add(pageNum);
  }
  if (token === drawToken) viewer.classList.remove('zooming');
}

function zoomIn() {
  setUserZoom(userZoom * 1.25);
}

function zoomOut() {
  setUserZoom(userZoom / 1.25);
}

function resetZoom() {
  setUserZoom(1.0);
}

/**
 * Redimensionne toutes les pages et re-rend celles qui sont visibles
 */
async function rescaleToWidth() {
  if (!pdfDoc || !container || !viewer) return;

  const oldScale = scale;
  await calculateOptimalScale();
  if (Math.abs(scale - oldScale) < oldScale * 0.005) return;

  const token = ++drawToken;
  const pages = [...viewer.querySelectorAll('.page')];
  if (pages.length === 0) return;

  // Point d'ancrage pour garder la même position après redimensionnement
  const containerTop = container.getBoundingClientRect().top;
  let anchor = pages[0];
  for (const el of pages) {
    if (el.getBoundingClientRect().bottom > containerTop) {
      anchor = el;
      break;
    }
  }
  const anchorRect = anchor.getBoundingClientRect();
  const fractionInPage = (containerTop - anchorRect.top) / Math.max(anchorRect.height, 1);

  // Redimensionner tous les placeholders (variable CSS) et masquer les couches de texte périmées
  applyScaleToDom();
  for (const textLayer of viewer.querySelectorAll('.textLayer')) textLayer.style.display = 'none';

  // Restaurer la position de scroll
  const newAnchorRect = anchor.getBoundingClientRect();
  container.scrollTop += (newAnchorRect.top - containerTop) + fractionInPage * newAnchorRect.height;

  // Marquer toutes les pages comme non rendues (elles sont étirées)
  renderedPages.clear();

  // Re-rendre les pages visibles en priorité
  const anchorPage = Number(anchor.dataset.page);
  const visibleArray = [...visiblePages].sort(
    (a, b) => Math.abs(a - anchorPage) - Math.abs(b - anchorPage)
  );

  for (const pageNum of visibleArray) {
    if (token !== drawToken) return;
    await drawPage(pageNum, null, token);
    renderedPages.add(pageNum);
  }
}

window.addEventListener('resize', () => {
  clearTimeout(resizeTimer);
  resizeTimer = setTimeout(rescaleToWidth, 120);
});

// ═══ SCROLLBAR TACTILE — même barre que DocumentView.js (images/speedbar_thumb_regular.png) ═══════════════
// Écrans tactiles uniquement (sur PC la barre native reste). Elle apparaît pendant le défilement, se cache
// 500 ms après, et se saisit au doigt pour parcourir rapidement le document (aussi en mode zoom).
const SPEED_BAR_SRC = 'images/speedbar_thumb_regular.png';
let scrollBar = null;
let scrollBarTimeout = null;
let scrollBarDragging = false;
let scrollBarGrabOffset = 0;
let scrollBarFrame = 0;

function hideScrollBar() {
  if (!scrollBar) return;
  scrollBar.style.opacity = '0';
  scrollBar.addEventListener('transitionend', function handler() {
    if (scrollBar.style.opacity === '0') scrollBar.style.display = 'none';
    scrollBar.removeEventListener('transitionend', handler);
  });
}

/** Zone verticale où la barre se déplace (celle du conteneur du PDF). Mesurée une fois, puis à chaque resize :
 *  aucune lecture de mise en page pendant le défilement (fluidité). */
let scrollBarTrackCache = null;
let scrollBarHeightCache = 0;
function scrollBarTrack() {
  if (!scrollBarTrackCache) {
    const r = container.getBoundingClientRect();
    scrollBarTrackCache = { top: r.top, height: r.height };
  }
  return scrollBarTrackCache;
}

function updateScrollBar() {
  scrollBarFrame = 0;
  if (!scrollBar || !container) return;
  const scrollHeight = container.scrollHeight;
  const clientHeight = container.clientHeight;
  const scrollable = scrollHeight - clientHeight;
  if (scrollable <= 10) { hideScrollBar(); return; }

  clearTimeout(scrollBarTimeout);
  const wasHidden = scrollBar.style.display !== 'block';
  scrollBar.style.display = 'block';
  if (wasHidden) scrollBar.offsetHeight;   // relance la transition d'opacité
  scrollBar.style.opacity = '1';
  if (!scrollBarDragging) scrollBarTimeout = setTimeout(hideScrollBar, 500);

  const track = scrollBarTrack();
  if (!scrollBarHeightCache) scrollBarHeightCache = scrollBar.offsetHeight;
  const ratio = Math.min(1, Math.max(0, container.scrollTop / scrollable));
  const y = track.top + (track.height - scrollBarHeightCache) * ratio;
  scrollBar.style.transform = `translateY(${y}px)`;
}

function scheduleScrollBarUpdate() {
  if (!scrollBarFrame) scrollBarFrame = requestAnimationFrame(updateScrollBar);
}

function setupScrollBar() {
  if (!IS_TOUCH_DEVICE || scrollBar) return;
  document.body.classList.add('touch-scrollbar');   // masque la barre native (PdfView.css)

  scrollBar = document.createElement('img');
  scrollBar.className = 'scroll-bar';
  scrollBar.src = SPEED_BAR_SRC;
  scrollBar.draggable = false;
  scrollBar.style.opacity = '0';
  scrollBar.style.display = 'none';

  scrollBar.addEventListener('touchstart', (e) => {
    if (e.targetTouches.length !== 1) return;
    scrollBarDragging = true;
    clearTimeout(scrollBarTimeout);
    stopPanInertia();
    // Point d'accroche : écart entre le doigt et le haut de la barre au moment où on la saisit
    scrollBarGrabOffset = e.targetTouches[0].clientY - scrollBar.getBoundingClientRect().top;
    if (e.cancelable) e.preventDefault();   // pas de défilement natif ni de clic
  }, { passive: false });

  scrollBar.addEventListener('touchmove', (e) => {
    if (!scrollBarDragging) return;
    if (e.cancelable) e.preventDefault();
    const touch = e.targetTouches[0] || e.touches[0];
    if (!touch) return;
    const track = scrollBarTrack();
    const range = track.height - (scrollBarHeightCache || scrollBar.offsetHeight);
    if (range <= 0) return;
    const top = Math.max(0, Math.min(range, touch.clientY - scrollBarGrabOffset - track.top));
    container.scrollTop = (top / range) * (container.scrollHeight - container.clientHeight);
  }, { passive: false });

  const endDrag = () => {
    if (!scrollBarDragging) return;
    scrollBarDragging = false;
    scheduleScrollBarUpdate();   // relance le délai de disparition
  };
  scrollBar.addEventListener('touchend', endDrag, { passive: true });
  scrollBar.addEventListener('touchcancel', endDrag, { passive: true });

  document.body.appendChild(scrollBar);
  container.addEventListener('scroll', scheduleScrollBarUpdate, { passive: true });
  scrollBar.addEventListener('load', () => { scrollBarHeightCache = 0; });
  window.addEventListener('resize', () => {
    scrollBarTrackCache = null;
    scheduleScrollBarUpdate();
  });
}

/**
 * Fait défiler jusqu'à une page spécifique
 */
function scrollToPage(pageNum, smooth = true) {
  const pageElement = document.getElementById(`page-${pageNum}`);
  if (pageElement) {
    pageElement.scrollIntoView({
      behavior: smooth ? 'smooth' : 'instant',
      block: 'start'
    });
    currentPage = pageNum;
  }
}

/**
 * Obtient le texte sélectionné
 */
function getSelectedText() {
  const selection = window.getSelection();
  return selection ? selection.toString().trim() : '';
}

/**
 * Copie le texte sélectionné
 */
async function copySelectedText() {
  const text = getSelectedText();
  if (text) {
    try {
      await navigator.clipboard.writeText(text);
      if (window.webview_plus) {
        window.webview_plus.callHandler('onTextCopied', { text: text });
      }
    } catch (err) {
      console.error('PdfView: Erreur de copie:', err);
    }
  }
}

/**
 * Partage le texte sélectionné via Flutter
 */
function shareSelectedText() {
  const text = getSelectedText();
  if (text && window.webview_plus) {
    window.webview_plus.callHandler('shareText', { text: text });
  }
}

// === Menu contextuel ===

function showContextMenu(x, y) {
  if (!contextMenu) return;

  const text = getSelectedText();
  if (!text) return;

  const menuWidth = 150;
  const menuHeight = 100;

  if (x + menuWidth > window.innerWidth) {
    x = window.innerWidth - menuWidth - 10;
  }
  if (y + menuHeight > window.innerHeight) {
    y = window.innerHeight - menuHeight - 10;
  }

  contextMenu.style.left = `${x}px`;
  contextMenu.style.top = `${y}px`;
  contextMenu.classList.add('visible');
}

function hideContextMenu() {
  if (contextMenu) {
    contextMenu.classList.remove('visible');
  }
}

// === Helpers UI ===

function showLoading() {
  let loader = document.getElementById('loading');
  if (!loader) {
    loader = document.createElement('div');
    loader.id = 'loading';
    loader.className = 'loading-container';
    loader.innerHTML = '<div class="loading-spinner"></div><div class="loading-text">Chargement...</div>';
    document.body.appendChild(loader);
  }
  loader.style.display = 'flex';
}

function hideLoading() {
  const loader = document.getElementById('loading');
  if (loader) {
    loader.style.display = 'none';
  }
}

function showError(message) {
  hideLoading();
  if (viewer) {
    viewer.innerHTML = `<div style="padding: 20px; text-align: center; color: var(--text-color);">${message}</div>`;
  }
}

// === Initialisation ===

if (document.readyState === 'loading') {
  document.addEventListener('DOMContentLoaded', initViewer);
} else {
  initViewer();
}

// === API pour Flutter ===

window.PdfViewer = {
  loadPdf: loadPdf,
  loadPdfFromBase64: loadPdfFromBase64,
  loadPdfFromFlutter: loadPdfFromFlutter,
  scrollToPage: scrollToPage,
  getSelectedText: getSelectedText,
  copySelectedText: copySelectedText,
  shareSelectedText: shareSelectedText,
  getCurrentPage: () => currentPage,
  getTotalPages: () => totalPages,
  setScale: async (newScale) => {
    userZoom = newScale / baseScale;
    scale = newScale;
    await rescaleToWidth();
  },
  zoomIn: zoomIn,
  zoomOut: zoomOut,
  resetZoom: resetZoom,
  setZoom: setUserZoom,
  getZoom: () => userZoom,
  resetInteraction: () => resetInteraction(),
  isReady: () => isInitialized && !!window.pdfjsLib
};