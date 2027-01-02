let currentIndex, maxIndex, isDebugMode, isDark;
let lightPrimaryColor, darkPrimaryColor;
// Navigation entre années (texte du jour) : permettre de continuer vers l'année suivante/précédente
let hasNextYear = false, hasPreviousYear = false, currentYear = null;
let isFullscreenMode, isReadingMode, isBlockingHorizontallyMode, hideHighlights = false;

// Volet d'étude : bouton flottant (ouverture automatique) ou losange de la barre du haut
let studyButtonFloating = false;

function setStudyButtonFloating(value) {
    studyButtonFloating = !!value;
    document.body.classList.toggle('study-in-appbar', !studyButtonFloating);
}

// Appelé par le losange de la barre du haut : même effet que le bouton flottant
function toggleStudyPane() {
    const open = dialogWindowsHistory.length > 0 && !allDialogWindowsClosedOrHidden;
    if (open) hideAllDialogs();
    else if (dialogWindowsHistory.length > 0) showBackAllDialogs(true);
    else {
        showBaseDialog();
        if (window.innerWidth > SIDEBAR_BREAKPOINT) setSidebarPanelVisibility(true);
    }
}
let audioPlayerVisible, noteWidgetVisible;
let startParagraphId, endParagraphId, startVerseId, endVerseId;
let bookNumber, chapterNumber, lastBookNumber, lastChapterNumber;
let textTag, wordsSelected, isRtl;
// Pages simples (paroles / sous-titres) : 'lyrics' | 'subtitles' | null
let simplePageKind = null;
// Marqueurs audio de la page simple : [{ mepsParagraphId, startTime, duration }]
let simpleAudioMarkers = [];

let platform = '';
let isDesktop = false;

let controlsVisible = true;
// Barres (app bar + bottom nav) qui suivent le doigt : 1 = visibles, 0 = masquées. Activé par Flutter (progressiveBars).
let progressiveBars = false;
let splitWindow = false; // écran fractionné : barres masquées d'un coup, sans suivre le doigt (saccades)
let keepSystemBars = false; // barres système conservées : leur place reste réservée quand app bar / bottom nav sont masquées
let barsProgress = 1;
let barsSettleTimer = null;
let _barsAckAt = 0;
let barsAnimRaf = null;   // calage animé des barres, piloté ici (barres Flutter, sidebar, bouton et feuille du bas bougent ensemble)
let barsSendPending = false;

let PUBLICATION_SHORT_TITLE, PUBLICATION_PATH;

// Valeurs fixes de hauteur des barres
let TOP_PADDING, BOTTOM_PADDING, APPBAR_FIXED_HEIGHT, BOTTOMNAVBAR_FIXED_HEIGHT, AUDIO_PLAYER_FIXED_HEIGHT, NOTE_WIDGET_FIXED_HEIGHT;

let currentStyleIndex;
let colorIndex;

let appBarHeight, bottomNavBarHeight;

let mainAppWrapper, sidebarPane, carouselViewport;
let sidebarContainerLayoutVisible = false;
let container, pageCenter, pageLeft, pageRight;
let magnifierWrapper, magnifierContent;

// Choix de présentation fait pendant cette session : 'image' | 'text' | null (null = on suit item.preferredPresentation,
// déjà calculé par Dart à partir du choix mémorisé par symbole de publication).
let presentationOverride = null;

// true pendant un changement de page par swipe : pas de fondu (la page vient déjà d'être vue en glissant)
let skipPageFade = false;

let presentationButton = null; // 2e floating button : retour à la présentation "de base" du document

// true si la page doit être affichée en image (SVG)
function shouldShowImage(item) {
    if (!item || !item.svgs || item.svgs.length === 0) return false;
    return (presentationOverride ?? item.preferredPresentation) === 'image';
}

// Mode vers lequel on peut revenir ('text' | 'image') si l'utilisateur a quitté la présentation de base
// du document (item.documentPresentation, envoyée par Dart), sinon null.
function getPresentationRevert(item) {
    if (!item || !item.svgs || item.svgs.length === 0 || !item.documentPresentation) return null;
    const current = shouldShowImage(item) ? 'image' : 'text';
    return current !== item.documentPresentation ? item.documentPresentation : null;
}

// Affiche / place / cache le 2e bouton, juste AU-DESSUS du floating button principal.
function syncPresentationButton() {
    const revertTo = getPresentationRevert(cachedPages[currentIndex]);
    const mainVisible = typeof floatingButton !== 'undefined' && floatingButton && floatingButton.style.display === 'flex';

    if (!revertTo || !mainVisible) {
        if (presentationButton) presentationButton.style.display = 'none';
        return;
    }

    if (!presentationButton) {
        presentationButton = document.createElement('div');
        presentationButton.classList.add('floating-button', 'jwf-jw-icons-all');
        presentationButton.style.position = 'fixed';
        presentationButton.style.top = 'auto';
        presentationButton.style.zIndex = '9999';
        presentationButton.onclick = () => {
            const mode = presentationButton.dataset.revertTo;
            if (!mode) return;
            window.webview_plus?.callHandler('setPresentation', mode); // Dart mémorise le choix (par publication)
            switchImageMode(mode);                                      // et on l'applique tout de suite
        };
        document.body.appendChild(presentationButton);
    }

    presentationButton.dataset.revertTo = revertTo;
    // texte = présentation de base -> logo "texte appareil" ; image = présentation de base -> logo "texte imprimé"
    presentationButton.classList.toggle('jwi-device-text', revertTo === 'text');
    presentationButton.classList.toggle('jwi-printed-text', revertTo === 'image');

    // Même côté / même décalage que le bouton principal, posé au-dessus
    presentationButton.style.right = floatingButton.style.right;
    presentationButton.style.left = floatingButton.style.left;
    const mainBottom = parseFloat(floatingButton.style.bottom) || 15;
    presentationButton.style.bottom = `${mainBottom + (floatingButton.offsetHeight || 56) + 12}px`;
    presentationButton.style.display = 'flex';
}

// true quand la page CENTRALE est affichée en image (SVG).
// Dans ce cas : AUCUN dialog / sidebar ouvert automatiquement (paysage, rotation...),
// mais le floating button reste visible pour les ouvrir à la demande.
let isCenterImagePage = false;

function enterImagePageUi() {
    const wasImage = isCenterImagePage;
    isCenterImagePage = true;

    if (!wasImage) {
        if (dialogWindowsHistory.length > 0 && !allDialogWindowsClosedOrHidden) {
            hideAllDialogs(); // cache dialogs + sidebar (le bouton propose de les rouvrir)
        } else {
            setSidebarPanelVisibility(false);
        }
    }

    showFloatingButton(); // visible dès le début (avant, il n'apparaissait qu'après un scroll)
}
let svgCenterReady = Promise.resolve();   // résolue quand les SVG de la page centrale sont décodés
let firstPageReadyNotified = false;

// Prévient Flutter que la 1re page est RÉELLEMENT affichée (retire le spinner).
// Idempotent, et sans erreur si le handler n'existe pas.
function notifyFirstPageReady() {
    if (firstPageReadyNotified) return;
    firstPageReadyNotified = true;

    // 2 frames : on s'assure que le contenu a bien été peint avant de retirer le spinner
    requestAnimationFrame(() => requestAnimationFrame(() => {
        try {
            const p = window.webview_plus.callHandler('onFirstPageReady');
            if (p && p.catch) p.catch(() => {});
        } catch (e) { /* handler absent : le filet de sécurité Dart prend le relais */ }
        // Le spinner Flutter part (avec un fondu) : à partir de là, les ouvertures de sidebar sont animées
        setTimeout(() => { firstPageRevealed = true; }, 350);
    }));
}

// Affichage INITIAL de la sidebar (au chargement) : elle doit être directement en place, sans animation.
// Les animations d'ouverture ne servent qu'aux ouvertures suivantes (bouton flottant, etc.).
let firstPageRevealed = false;

let cachedPages = {};
let scrollTopPages = {};

let isChangingParagraph = false;

// Couleurs des signets (10 slots), thème sombre / clair
const DARK_BOOKMARK_COLORS = ['#B32D61', '#7B57A7', '#6385BF', '#51BDC7', '#179E54', '#67DA9C', '#D2EB5C', '#D97E54', '#BD5856', '#B47119'];
const LIGHT_BOOKMARK_COLORS = ['#9B1A4B', '#664194', '#4A6DA7', '#37A5AF', '#1D8642', '#47C681', '#BBD72E', '#C3673C', '#A43D3B', '#9D5D07'];
const BOOKMARK_ICON_SIZE = 22; // px
let bookmarkColors = LIGHT_BOOKMARK_COLORS;

function getBookmarkColors(dark) {
    return dark ? DARK_BOOKMARK_COLORS : LIGHT_BOOKMARK_COLORS;
}

const handleLeft = `images/handle_left.png`;
const signLanguageVersePlaceholder = `images/sign_language_video_placeholder.svg`;

// Bible en langue des signes : placeholder affiché à la place du texte d'un verset (dialogue des versets)
// Verset / extrait signé : deux boutons côte à côte (texte / vidéo), le mode affiché est un peu plus foncé.
// `host` contient `textNode` ; le SVG « vidéo » et la barre de boutons sont insérés avant lui.
function addSignLanguageSwitch(host, textNode, onOpenVideo, options = {}) {
    if (!host || !textNode) return;
    // Pas de texte à proposer : on reste sur la vidéo seule
    if (!(textNode.textContent || '').trim()) return;

    const svgBox = document.createElement('div');
    svgBox.innerHTML = signLanguagePlaceholderHtml();
    svgBox.querySelector('.sign-language-verse-placeholder')?.addEventListener('click', onOpenVideo);

    // Un seul bouton, sous le contenu et aligné à droite.
    // Son icône montre l'ACTION à faire : image affichée -> icône « texte », texte affiché -> icône « vidéo ».
    const toggleBar = document.createElement('div');
    toggleBar.className = 'sign-language-toggle-bar';
    toggleBar.style.cssText = 'display:flex;justify-content:flex-end;padding:6px 0;';

    const toggleButton = document.createElement('div');
    toggleButton.className = 'jwf-jw-icons-all sign-language-toggle-btn';
    toggleButton.style.cssText = 'cursor:pointer;width:40px;height:40px;display:flex;align-items:center;justify-content:center;font-size:24px;border-radius:4px;background-color:rgba(128,128,128,0.25);';
    toggleBar.appendChild(toggleButton);

    // Mode de départ = mode enregistré pour la publication (« Voir le texte » / « Voir la vidéo »)
    let showingSvg = options.mode !== 'text';

    // Le choix est mémorisé : un clic sur le SVG ou sur l'en-tête ouvre ensuite la vidéo ou le texte en conséquence
    const remember = () => {
        if (!options.keySymbol) return;
        try {
            window.webview_plus.callHandler('setSignLanguagePresentation', {
                keySymbol: options.keySymbol,
                mode: showingSvg ? 'video' : 'text',
            });
        } catch (e) {}
    };

    const applyMode = () => {
        svgBox.style.display = showingSvg ? '' : 'none';
        textNode.style.display = showingSvg ? 'none' : '';
        toggleButton.classList.toggle('jwi-text-square', showingSvg);
        toggleButton.classList.toggle('jwi-video', !showingSvg);
        // Le texte était caché (display:none) quand les icônes de notes ont été placées : on les replace une fois visible
        if (!showingSvg) {
            const fix = () => { if (host.isConnected) { repositionAllNotes(host); host.querySelectorAll('.note-indicator').forEach(ind => updateNoteIndicatorSide(ind)); } };
            requestAnimationFrame(() => { fix(); requestAnimationFrame(fix); });
            setTimeout(fix, 120);
        }
    };

    toggleButton.addEventListener('click', event => {
        event.stopPropagation();
        showingSvg = !showingSvg;
        applyMode();
        remember();
    });

    host.insertBefore(svgBox, textNode);
    host.insertBefore(toggleBar, textNode.nextSibling);
    applyMode();
}

function signLanguagePlaceholderHtml() {
    // Même petit carré « play » que la couverture d'une vidéo (addVideoCover) ; l'image prend toute la largeur
    return `<div class="sign-language-verse-placeholder" style="cursor:pointer;width:100%;padding:4px 0;"><div style="position:relative;width:100%;"><img src="${signLanguageVersePlaceholder}" alt="" style="width:100%;height:auto;border-radius:4px;display:block;"/><div class="jwf-jw-icons-all jwi-play" style="position:absolute;bottom:10px;left:10px;width:40px;height:40px;background-color:rgba(0,0,0,0.7);display:flex;align-items:center;justify-content:center;font-size:24px;color:white;"></div></div></div>`;
}
const handleRight = `images/handle_right.png`;
const speedBarScroll = `images/speedbar_thumb_regular.png`;

let scrollBar = null;
let floatingButton = null;
let floatingHiddenByBars = false; // true : le bouton flottant a été rangé avec les barres (scroll vers le bas)

// Notes supprimées pendant la session : les données déjà reçues de Flutter par certains dialogues
// (guide de recherche, extraits...) peuvent encore les contenir. On les filtre à chaque rendu.
const removedNoteGuids = new Set();
// ─── Plusieurs doigts : chaque zone (page, sidebar, dialog) ne regarde que SES doigts ───
function touchesWithin(list, root) {
    return Array.from(list || []).filter(t => root && root.contains(t.target));
}
// Doigt « propriétaire » du geste : celui posé sur la même cible que l'événement (pas un doigt d'une autre zone)
function ownTouch(e) {
    return (e.targetTouches && e.targetTouches[0]) || (e.touches && e.touches[0]) || null;
}
const _activeTouchTargets = new Map();
document.addEventListener('touchstart', e => { for (const t of e.changedTouches) _activeTouchTargets.set(t.identifier, t.target); }, { capture: true, passive: true });
const _forgetTouch = e => { for (const t of e.changedTouches) _activeTouchTargets.delete(t.identifier); };
document.addEventListener('touchend', _forgetTouch, { capture: true, passive: true });
document.addEventListener('touchcancel', _forgetTouch, { capture: true, passive: true });
function isDialogTouched() {
    for (const el of _activeTouchTargets.values()) {
        if (el && el.closest && el.closest('.dialog-dynamic-content-container')) return true;
    }
    return false;
}
// Ne jamais redessiner un dialog / une sidebar sous le doigt de l'utilisateur (le scroll serait coupé)
async function waitDialogTouchEnd(maxMs = 3000) {
    const t0 = Date.now();
    while (isDialogTouched() && Date.now() - t0 < maxMs) await new Promise(r => setTimeout(r, 80));
}
// Place le haut de `el` en haut du scroller
function scrollDialogToTop(scroller, el, offset = 12) {
    if (!scroller || !el) return;
    const y = el.getBoundingClientRect().top - scroller.getBoundingClientRect().top + scroller.scrollTop - offset;
    scroller.scrollTop = Math.max(0, Math.round(y));
}

function liveNotes(list) {
    return (Array.isArray(list) ? list : []).filter(n => n && !removedNoteGuids.has(n.Guid));
}

// Horodatage de la dernière modification de note faite DEPUIS la webview (saisie, ajout, suppression) :
// permet d'ignorer l'écho renvoyé par le NotesController Flutter (voir updateAllNotesUI).
let _lastLocalNoteMutation = 0;
document.addEventListener('input', (e) => {
    if (e.target?.closest?.(`[${'note-guid'}]`)) _lastLocalNoteMutation = Date.now();
}, true);

const nextFrame = () => new Promise(r => {
    let done = false;
    const finish = () => { if (!done) { done = true; r(); } };
    requestAnimationFrame(finish);
    setTimeout(finish, 64); // une WebView masquée peut ne jamais appeler requestAnimationFrame
});
const nextFrames = async (n = 2) => { for (let i = 0; i < n; i++) await nextFrame(); };

function isRendered(el) {
    return !!el && el.isConnected && el.getClientRects().length > 0;
}

// ═══════════════════════════════════════════════════════════════════════════
// HAUTEUR DES TEXTAREAS (titre + contenu des notes)
// Avant : la hauteur était calculée une seule fois (setTimeout 0/100 ms) à partir de scrollHeight.
// Si le dialog était masqué (display:none), pas encore dimensionné, ou si la largeur changeait
// (rotation, sidebar, redimensionnement) la valeur était 0 ou périmée : notes « écrasées » / qui se chevauchent.
// Maintenant : chaque textarea est surveillée par un ResizeObserver et recalculée dès qu'elle a une
// largeur réelle ou que sa largeur change.
// ═══════════════════════════════════════════════════════════════════════════
const _taObserver = new ResizeObserver(entries => {
    entries.forEach(entry => {
        const ta = entry.target;
        if (!ta.isConnected) { _taObserver.unobserve(ta); return; }
        const w = Math.round(ta.offsetWidth);
        if (w > 0 && ta._fitWidth !== w) fitTextarea(ta);
    });
});

function fitTextarea(ta) {
    if (!ta || !ta.isConnected) return false;
    _taObserver.observe(ta); // idempotent ; sert aussi de déclencheur quand elle devient visible
    if (ta.offsetWidth === 0) return false; // masquée : sera recalculée dès qu'elle aura une taille

    const scroller = getScrollableAncestor(ta);
    const savedTop = scroller ? scroller.scrollTop : 0;

    ta.rows = 1;
    ta.style.height = 'auto';
    const border = ta.offsetHeight - ta.clientHeight;
    ta.style.height = `${ta.scrollHeight + border + 2}px`;
    ta._fitWidth = Math.round(ta.offsetWidth);

    if (scroller && scroller.scrollTop !== savedTop) scroller.scrollTop = savedTop;
    return true;
}

function fitAllTextareas(root) {
    if (!root) return;
    root.querySelectorAll('textarea').forEach(fitTextarea);
}

// Le chargement (asynchrone) des polices change le retour à la ligne SANS changer la largeur de la textarea :
// le ResizeObserver ne se déclenche pas et la hauteur mesurée avec la police de secours reste fausse
// (ligne en trop ou texte coupé selon les cas). On recalcule donc quand les polices sont prêtes.
if (document.fonts) {
    let _fontsFitRaf = 0;
    const refitOnFonts = () => {
        cancelAnimationFrame(_fontsFitRaf);
        _fontsFitRaf = requestAnimationFrame(() => fitAllTextareas(document));
    };
    document.fonts.addEventListener('loadingdone', refitOnFonts);
    document.fonts.ready.then(refitOnFonts);
}

// ═══════════════════════════════════════════════════════════════════════════
// ANCRAGE DU SCROLL DES DIALOGS
// Quand la mise en page d'un dialog change (plein écran <-> normal, portrait <-> paysage, sidebar <-> flottant),
// le contenu se re-flow et/ou l'élément est déplacé dans le DOM (scrollTop remis à 0) : le dialog « sautait ».
// On mémorise donc un ANCRE (l'élément du contenu qui est tout en haut de la zone visible + son décalage),
// et après le changement on remet cet élément exactement au même endroit.
// ═══════════════════════════════════════════════════════════════════════════
function captureScrollAnchor(container) {
    if (!container || !isRendered(container)) return null;
    if (container.scrollTop <= 0) return { top: true };

    const cRect = container.getBoundingClientRect();
    const skip = el => el.classList && (el.classList.contains('note-indicator') || el.classList.contains('bookmark-icon'));
    let el = container;
    let found = null;
    for (let depth = 0; depth < 6; depth++) {
        let next = null;
        for (const child of el.children) {
            if (skip(child)) continue;
            const r = child.getBoundingClientRect();
            if (r.height === 0 && r.width === 0) continue;
            if (r.bottom > cRect.top + 1) { next = child; break; }
        }
        if (!next) break;
        found = next;
        const r = next.getBoundingClientRect();
        // L'élément commence au-dessus du haut visible et a des enfants : on descend pour un ancrage plus fin
        if (r.top < cRect.top && next.children.length > 0) { el = next; continue; }
        break;
    }
    if (!found) return null;

    const r = found.getBoundingClientRect();
    return r.top >= cRect.top
        ? { el: found, offset: r.top - cRect.top, scrollTop: container.scrollTop }
        : { el: found, fraction: r.height > 0 ? (cRect.top - r.top) / r.height : 0, scrollTop: container.scrollTop };
}

function _applyScrollAnchor(container, anchor) {
    if (!container || !anchor || !isRendered(container)) return;
    if (anchor.top) { if (container.scrollTop !== 0) container.scrollTop = 0; return; }
    if (!anchor.el || !anchor.el.isConnected || !container.contains(anchor.el)) return;
    const cRect = container.getBoundingClientRect();
    const r = anchor.el.getBoundingClientRect();
    const wanted = anchor.offset !== undefined ? anchor.offset : -anchor.fraction * r.height;
    const delta = (r.top - cRect.top) - wanted;
    if (Math.abs(delta) > 0.5) container.scrollTop = container.scrollTop + delta;
}

// Remet l'ancre en place, puis une nouvelle fois quelques instants plus tard (textareas, polices, images, géométrie)
function restoreWithRetries(container, anchor) {
    if (!container || !anchor) return;
    trackScrollAnchor(container);
    const token = (container._restoreToken = (container._restoreToken || 0) + 1);
    container._anchorLockUntil = performance.now() + 900;

    const run = () => {
        if (container._restoreToken !== token) return; // l'utilisateur a repris la main, ou une autre restauration a commencé
        fitAllTextareas(container);
        _applyScrollAnchor(container, anchor);
    };
    run();
    requestAnimationFrame(() => { run(); requestAnimationFrame(run); });
    [100, 250, 500, 800].forEach(ms => setTimeout(run, ms));
}

// Exécute fn (qui change la mise en page / déplace le dialog) en gardant le contenu au même endroit
function runWithScrollAnchor(container, fn) {
    const anchor = captureScrollAnchor(container);
    if (container) container._anchorLockUntil = performance.now() + 900;
    try {
        return fn();
    } finally {
        if (anchor) restoreWithRetries(container, anchor);
    }
}

// Suit en continu l'ancre d'un conteneur de dialog (mise à jour quand le scroll est stable depuis 100 ms)
function trackScrollAnchor(container) {
    if (!container || container._anchorTracked) return;
    container._anchorTracked = true;
    container._lastW = undefined;

    let timer = null;
    container.addEventListener('scroll', () => {
        clearTimeout(timer);
        timer = setTimeout(() => {
            if (performance.now() < (container._anchorLockUntil || 0)) return;
            const a = captureScrollAnchor(container);
            if (a) container._anchor = a;
        }, 100);
    }, { passive: true });

    // Si l'utilisateur touche / défile pendant une restauration, on arrête de lui reprendre le scroll
    const cancel = () => { container._restoreToken = (container._restoreToken || 0) + 1; };
    ['touchstart', 'wheel', 'mousedown'].forEach(evt => container.addEventListener(evt, cancel, { passive: true }));
}

// Largeur d'un dialog suivi qui change (rotation, sidebar, redimensionnement) : on remet l'ancre mémorisée
function handleTrackedResize(entry) {
    const t = entry.target;
    if (!t._anchorTracked) return;
    const w = Math.round(entry.contentRect.width);
    if (w === 0) return; // masqué
    const prevW = t._lastW;
    t._lastW = w;
    if (prevW === undefined || prevW === w) return;
    if (performance.now() < (t._anchorLockUntil || 0)) return;
    if (t._anchor) restoreWithRetries(t, t._anchor);
}

// ─── Re-calcul global de la mise en page (rotation, resize, sidebar, barres) ───
let _relayoutScheduled = false;
let _relayoutRunning = false;
const _layoutRoots = new Set();

function observeLayoutRoot(el) {
    if (!el || _layoutRoots.has(el)) return;
    _layoutRoots.add(el);
    _layoutObserver.observe(el);
}

const _layoutObserver = new ResizeObserver(entries => {
    entries.forEach(entry => { try { handleTrackedResize(entry); } catch (e) { console.error('handleTrackedResize', e); } });
    scheduleRelayout();
});

// Le carousel (3 pages côte à côte) doit toujours montrer EXACTEMENT la page centrale quand aucun swipe n'est en
// cours : après un changement de largeur (sidebar, rotation) on remet la position attendue.
function realignCarousel() {
    try {
        if (typeof container === 'undefined' || !container || !carouselViewport) return;
        if (typeof isDragging !== 'undefined' && isDragging) return;
        if (container.getAnimations && container.getAnimations().length > 0) return; // swipe en cours d'animation

        if (carouselViewport.scrollLeft !== 0) carouselViewport.scrollLeft = 0;

        const expectedPx = (currentTranslate / 100) * container.offsetWidth;
        const actualPx = new DOMMatrix(getComputedStyle(container).transform).m41;
        if (Math.abs(actualPx - expectedPx) > 2) {
            const prev = container.style.transition;
            container.style.transition = 'none';
            container.style.transform = `translateX(${currentTranslate}%)`;
            void container.offsetWidth;
            container.style.transition = prev;
        }
    } catch (e) { /* ignoré */ }
}

function scheduleRelayout() {
    if (_relayoutScheduled) return;
    _relayoutScheduled = true;
    requestAnimationFrame(() => {
        _relayoutScheduled = false;
        relayoutAll();
    });
}

// Recalcule : hauteur des textareas des notes, position des icônes de notes / signets (page + dialogs),
// géométrie des fenêtres flottantes.
function relayoutAll() {
    if (_relayoutRunning) return;
    _relayoutRunning = true;
    try {
        realignCarousel();
        if (typeof pageCenter !== 'undefined' && pageCenter) {
            fitAllTextareas(pageCenter);
            repositionAllNotes(pageCenter);
            repositionAllBookmarks(pageCenter);
            // le côté (marge gauche / droite) dépend de la largeur : revu après l'ouverture du volet
            pageCenter.querySelectorAll('.note-indicator').forEach(ind => updateNoteIndicatorSide(ind));
        }
        dialogWindowsHistory.forEach(win => {
            if (!win || !win.dialogElement) return;
            try { win.relayoutAfterViewportChange(); } catch (e) { console.error('relayoutAfterViewportChange', e); }
            const container = win.dialogElement._zones?.contentContainer;
            if (!container || !isRendered(container)) return;
            fitAllTextareas(container);
            repositionAllNotes(container);
        });
    } finally {
        _relayoutRunning = false;
    }
}
  
// ============================================================================
// --- SYSTÈME DE VERROUILLAGE DU REDIMENSIONNEMENT HTML (CLAVIER MOBILE) ---
// ============================================================================

// Valeur de lastOrientation / currOrientation 	    Signification
// "portrait-primary"	                            Portrait normal
// "portrait-secondary"	                            Portrait inversé
// "landscape-primary"	                            Paysage normal
// "landscape-secondary"	                            Paysage inversé
// undefined	                                        API non supportée (certains desktop / vieux navigateurs)
let lastOrientation = screen.orientation?.type;
let isLastPortrait = lastOrientation?.startsWith('portrait');
let isLastLandscape = lastOrientation?.startsWith('landscape');
let lastWindowWidth = window.innerWidth;
let lastWindowHeight = window.innerHeight;
let lastOrientationChangeMobileRotation = false;

let currOrientation = screen.orientation?.type;
let isCurrPortrait = currOrientation?.startsWith('portrait');
let isCurrLandscape = currOrientation?.startsWith('landscape');
let currWindowWidth = window.innerWidth;
let currWindowHeight = window.innerHeight;

let isAppReady = false;

/**
 * Gère le changement d'écran (Redimensionnement légitime ou Rotation)
 */
function detectWindowChange() {
    if (!isAppReady) {
        // Optionnel : On met quand même à jour les dimensions de base sans déclencher les placements
        currWindowWidth = window.innerWidth;
        currWindowHeight = window.innerHeight;
        return; 
    }

    lastOrientation = currOrientation;
    isLastPortrait = isCurrPortrait;
    isLastLandscape = isCurrLandscape;
    lastWindowWidth = currWindowWidth;
    lastWindowHeight = currWindowHeight;

    currOrientation = screen.orientation?.type;
    currWindowWidth = window.innerWidth;
    currWindowHeight = window.innerHeight;

    // Si c'est une VRAIE rotation de l'appareil (l'écran change de sens),
    // on adapte les pixels figés de l'application à la nouvelle orientation
    if (mainAppWrapper) {
        mainAppWrapper.style.width = `${currWindowWidth}px`;
        mainAppWrapper.style.height = `${currWindowHeight}px`;
        //document.documentElement.style.height = `${currWindowHeight}px`;
        //document.documentElement.style.width = `${currWindowWidth}px`;
        document.body.style.height = `${currWindowHeight}px`;
        document.body.style.width = `${currWindowWidth}px`;
    }

    const orientationChanged = currOrientation && currOrientation !== lastOrientation;

    const sizeChanged =
        currWindowWidth !== lastWindowWidth ||
        currWindowHeight !== lastWindowHeight;

    if (orientationChanged && sizeChanged) {
        // 📱 Rotation écran (mobile)
        lastOrientationChangeMobileRotation = true;
        if (isDebugMode) {
            console.log('📱 Rotation écran (mobile)');
        }
    } 
    else {
        lastOrientationChangeMobileRotation = false;
        if (sizeChanged) {
            if (isDebugMode) {
                console.log('🖥️ Resize fenêtre (desktop)');
            }
        }
    }

    isCurrPortrait = currOrientation?.startsWith('portrait');
    isCurrLandscape = currOrientation?.startsWith('landscape');

    // Chaque étape est isolée : une exception dans l'une ne doit pas empêcher les suivantes
    // (c'est ce qui laissait la sidebar non recalée après une rotation).
    const safe = (name, fn) => {
        try { fn(); } catch (e) { console.error(`detectWindowChange/${name}:`, e); }
    };

    // Bascule la fenêtre 0 entre dialog flottant et sidebar dès que le seuil
    // de 600px est franchi (dans un sens comme dans l'autre).
    safe('syncSidebar', () => syncWindowZeroSidebarPlacement());

    // on met à jour le bouton floating
    safe('sidebarPosition', () => updateSidebarTopAndBottomPosition());
    safe('floatingButton', () => refreshFloatingButtonAfterLayout());
    safe('scrollBar', () => updateScrollBarAndArrows());

    // La largeur disponible de chaque dialog a pu changer (sidebar, fullscreen, rotation...)
    safe('titleFontSizes', () => updateAllDialogTitleFontSizes());

    safe('resize', () => resizeElements());
    dialogWindowsHistory.forEach(win => safe('resizeDialog', () => resizeElements(win.dialogElement)));

    // Article principal : on garde le même passage à l'écran pendant que la mise en page se stabilise
    if (sizeChanged && typeof pageCenter !== 'undefined' && pageCenter && pageCenter._anchor
        && performance.now() >= (pageCenter._anchorLockUntil || 0)) {
        safe('anchorPage', () => restoreWithRetries(pageCenter, pageCenter._anchor));
    }

    // (géométrie des fenêtres, hauteur des notes, icônes : recalculées par le ResizeObserver dès que la taille est finale)

    // Lors d'une rotation, la WebView n'a pas fini sa mise en page au moment de l'évènement :
    // on refait un passage une fois les nouvelles dimensions stabilisées.
    // Lors d'une rotation, la WebView n'a pas fini sa mise en page au moment de l'évènement :
    // on refait un passage une fois les nouvelles dimensions stabilisées.
    if (lastOrientationChangeMobileRotation) {
        clearTimeout(_rotationSettleTimer);
        _rotationSettleTimer = setTimeout(() => {
            currWindowWidth = window.innerWidth;
            currWindowHeight = window.innerHeight;
            if (mainAppWrapper) {
                mainAppWrapper.style.width = `${currWindowWidth}px`;
                mainAppWrapper.style.height = `${currWindowHeight}px`;
            }
            document.body.style.width = `${currWindowWidth}px`;
            document.body.style.height = `${currWindowHeight}px`;

            safe('syncSidebar#2', () => syncWindowZeroSidebarPlacement());
            safe('sidebarPosition#2', () => updateSidebarTopAndBottomPosition());
            safe('floatingButton#2', () => refreshFloatingButtonAfterLayout());
            safe('scrollBar#2', () => updateScrollBarAndArrows());
            safe('resize#2', () => resizeElements());
        }, 200);

        // Troisième passage : la WebView et la mise en page Flutter (app bar, bottom nav bar) sont stabilisées.
        clearTimeout(_rotationSettleTimer2);
        _rotationSettleTimer2 = setTimeout(() => {
            currWindowWidth = window.innerWidth;
            currWindowHeight = window.innerHeight;
            if (mainAppWrapper) {
                mainAppWrapper.style.width = `${currWindowWidth}px`;
                mainAppWrapper.style.height = `${currWindowHeight}px`;
            }
            document.body.style.width = `${currWindowWidth}px`;
            document.body.style.height = `${currWindowHeight}px`;
            safe('syncSidebar#3', () => syncWindowZeroSidebarPlacement());
            safe('sidebarPosition#3', () => updateSidebarTopAndBottomPosition());
            safe('floatingButton#3', () => refreshFloatingButtonAfterLayout());
            safe('scrollBar#3', () => updateScrollBarAndArrows());
            safe('titleFontSizes#3', () => updateAllDialogTitleFontSizes());
            safe('relayout#3', () => relayoutAll());
        }, 500);
    }
}

let _rotationSettleTimer = null;
let _rotationSettleTimer2 = null;

/**
 * À appeler depuis Flutter (rotation, changement d'insets) avec les nouvelles hauteurs :
 * controller.evaluateJavascript(source: "updateSystemInsets({topPadding:..,bottomPadding:..,appBarHeight:..,bottomNavBarHeight:..})")
 * Sans cela, TOP_PADDING / APPBAR_FIXED_HEIGHT / ... restent figés aux valeurs de l'init (portrait).
 */
let _pendingSystemInsets = null;

function updateSystemInsets(data) {
    if (!data) return;

    // Avant la fin de initFromFlutter les constantes ne sont pas encore initialisées. On retient l'état des
    // barres ET les marges : elles sont réappliquées dès que l'app est prête (voir le setTimeout d'init).
    // Avant, les marges reçues dans cette fenêtre étaient PERDUES (et Flutter ne les renvoie pas si elles n'ont
    // pas changé) : le bouton flottant restait positionné avec les valeurs initiales, parfois incomplètes,
    // jusqu'au prochain changement d'état des barres.
    if (!isAppReady) {
        _pendingSystemInsets = Object.assign(_pendingSystemInsets || {}, data);
        if (data.controlsVisible !== undefined) controlsVisible = !!data.controlsVisible;
        return;
    }
    const before = [TOP_PADDING, BOTTOM_PADDING, APPBAR_FIXED_HEIGHT, BOTTOMNAVBAR_FIXED_HEIGHT,
        AUDIO_PLAYER_FIXED_HEIGHT, NOTE_WIDGET_FIXED_HEIGHT, controlsVisible, keepSystemBars, splitWindow].join('|');
    if (data.splitWindow !== undefined)         splitWindow = !!data.splitWindow;
    if (data.keepSystemBars !== undefined)      keepSystemBars = !isDesktop && !!data.keepSystemBars;
    if (data.topPadding !== undefined)          TOP_PADDING = isDesktop ? 0 : data.topPadding;
    if (data.bottomPadding !== undefined)       BOTTOM_PADDING = isDesktop ? 0 : data.bottomPadding;
    if (data.appBarHeight !== undefined)        APPBAR_FIXED_HEIGHT = isDesktop ? 0 : data.appBarHeight;
    if (data.bottomNavBarHeight !== undefined)  BOTTOMNAVBAR_FIXED_HEIGHT = data.bottomNavBarHeight;
    if (data.audioPlayerHeight !== undefined)   AUDIO_PLAYER_FIXED_HEIGHT = data.audioPlayerHeight;
    if (data.noteWidgetHeight !== undefined)    NOTE_WIDGET_FIXED_HEIGHT = data.noteWidgetHeight;
    if (data.controlsVisible !== undefined)     controlsVisible = !!data.controlsVisible;
    if (data.controlsVisible !== undefined && !barsSettleTimer && barsAnimRaf === null) barsProgress = controlsVisible ? 1 : 0;

    appBarHeight = barsInsetTop(controlsVisible ? 1 : 0);
    bottomNavBarHeight = barsInsetBottom(controlsVisible ? 1 : 0);

    const after = [TOP_PADDING, BOTTOM_PADDING, APPBAR_FIXED_HEIGHT, BOTTOMNAVBAR_FIXED_HEIGHT,
        AUDIO_PLAYER_FIXED_HEIGHT, NOTE_WIDGET_FIXED_HEIGHT, controlsVisible, keepSystemBars, splitWindow].join('|');
    if (before === after) return; // rien n'a changé : pas de recalcul (évite les saccades après rotation)

    // La sidebar est calée sur l'app bar et la bottom nav bar : mise à jour IMMÉDIATE (étape légère)
    syncWindowZeroSidebarPlacement();
    updateSidebarTopAndBottomPosition();
    dialogWindowsHistory.forEach(win => win.followBarsProgress?.()); // feuilles du bas : recalées au-dessus du lecteur audio / de la note
    refreshFloatingButtonAfterLayout();
    updateScrollBarAndArrows();

    // Étapes lourdes (positions des notes, hauteurs...) : au frame suivant, une seule fois
    requestAnimationFrame(() => {
        resizeElements();
        dialogWindowsHistory.forEach(win => resizeElements(win.dialogElement));
        relayoutAll();
    });
}

// Écouteurs globaux (gardés si nécessaires pour le reste de ton app)
window.addEventListener('resize', detectWindowChange);
screen.orientation?.addEventListener('change', detectWindowChange);

// Tout contenu affiché dans un dialog (<article class="article-dialog">) reçoit le layout dialog-reading /
// dialog-sidebar (padding calé sur la largeur du DIALOG, voir DocumentStyle.css), qu'il vienne de Flutter
// (champ className) ou ait été construit côté JS (notes, notes de bas de page, dashboards...).
function ensureDialogLayoutClasses(root) {
    if (!root || root.nodeType !== 1) return;
    const targets = root.matches('.article-dialog') ? [root] : [];
    root.querySelectorAll('.article-dialog').forEach(a => targets.push(a));
    targets.forEach(a => {
        if (!a.classList.contains('dialog-reading')) a.classList.add('dialog-reading', 'dialog-sidebar');
    });
}

// Boutons primaires (dc-button--primary) : on mémorise leur couleur de repos pour qu'elle ne change jamais
// (pas de gris) au survol / clic / focus. Aucune couleur n'est choisie ici : on relève celle qui est affichée.
function pinPrimaryButtons(root) {
    if (!root || root.nodeType !== 1) return;
    const list = root.matches('.dc-button--primary') ? [root] : [];
    root.querySelectorAll('.dc-button--primary').forEach(b => list.push(b));
    list.forEach(b => {
        if (b.hasAttribute('data-pinned') || !b.isConnected) return;
        if (b.matches(':hover, :active, :focus')) return; // pas au repos : on ne relève pas une couleur d'état
        const cs = getComputedStyle(b);
        b.style.setProperty('--pin-bg', cs.backgroundColor);
        b.style.setProperty('--pin-fg', cs.color);
        b.style.setProperty('--pin-bd', cs.borderTopColor);
        b.setAttribute('data-pinned', '');
    });
}

function repinPrimaryButtons() {
    document.querySelectorAll('.dc-button--primary[data-pinned]').forEach(b => b.removeAttribute('data-pinned'));
    requestAnimationFrame(() => pinPrimaryButtons(document.body));
}

// En thème sombre, un encadré à fond clair peut garder le texte clair du thème : il devient illisible dans
// un extrait (les règles propres à sa publication n'y sont pas). Ces textes-là repassent en foncé.
function fixUnreadableText(root) {
    if (!root || !root.isConnected || !document.body.classList.contains('cc-theme--dark')) return;
    const parse = color => {
        const v = (color.match(/[\d.]+/g) || []).map(Number);
        return v.length < 3 ? null : { r: v[0], g: v[1], b: v[2], a: v.length > 3 ? v[3] : 1 };
    };
    const luminance = c => {
        const f = x => (x /= 255) <= 0.03928 ? x / 12.92 : Math.pow((x + 0.055) / 1.055, 2.4);
        return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b);
    };
    root.querySelectorAll('*').forEach(el => {
        if (!Array.from(el.childNodes).some(n => n.nodeType === 3 && n.textContent.trim())) return;
        // Fond réellement visible derrière le texte ; aucun fond opaque : le fond sombre du dialogue
        let background = null;
        for (let e = el; e && e !== root && !background; e = e.parentElement) {
            const c = parse(getComputedStyle(e).backgroundColor);
            if (c && c.a > 0.5) background = c;
        }
        const text = background && parse(getComputedStyle(el).color);
        if (!text) return;
        const [light, dark] = [luminance(background), luminance(text)].sort((a, b) => b - a);
        if ((light + 0.05) / (dark + 0.05) < 2) {
            el.style.setProperty('color', luminance(background) > 0.3 ? '#292929' : '#f0f0f0', 'important');
        }
    });
}

let contrastPending = new Set();
function scheduleContrastFix(node) {
    const element = node && (node.nodeType === 1 ? node : node.parentElement);
    if (!element) return;
    const dialogs = element.closest('.article-dialog') ? [element.closest('.article-dialog')] : element.querySelectorAll('.article-dialog');
    if (!dialogs.length) return;
    if (!contrastPending.size) {
        setTimeout(() => {
            const all = contrastPending;
            contrastPending = new Set();
            all.forEach(fixUnreadableText);
        }, 250);
    }
    dialogs.forEach(d => contrastPending.add(d));
}

new MutationObserver(mutations => {
    mutations.forEach(m => m.addedNodes.forEach(scheduleContrastFix));
    mutations.forEach(m => m.addedNodes.forEach(ensureDialogLayoutClasses));
    requestAnimationFrame(() => mutations.forEach(m => m.addedNodes.forEach(pinPrimaryButtons)));
}).observe(document.documentElement, { childList: true, subtree: true });

// Changement de thème clair / sombre : les couleurs de repos changent, on les relève à nouveau
new MutationObserver(() => repinPrimaryButtons())
    .observe(document.body || document.documentElement, { attributes: true, attributeFilter: ['class'] });

// On initialise et on met à jour la hauteur de référence pour le calcul du clavier
let initialHeight = window.visualViewport ? window.visualViewport.height : window.innerHeight;

window.addEventListener('resize', () => {
    // Si l'écran s'agrandit (ex: rotation), on met à jour la référence
    if (window.visualViewport && window.visualViewport.height > initialHeight) {
        initialHeight = window.visualViewport.height;
    }
});


// ═══════════════════════════════════════════════════════════════════════════
// CLAVIER : le texte que l'on saisit reste TOUJOURS visible
//
// Problèmes corrigés :
//  1. Page principale : chaque lettre tapée faisait défiler la page (défilement natif du curseur + fitTextarea),
//     ce que le gestionnaire de scroll prenait pour un geste de l'utilisateur => barres masquées / affichées =>
//     WebView redimensionnée => la page « sautait » entre deux positions.
//     -> pendant la saisie, le sens du scroll ne pilote plus les barres (_typingScrollLockUntil) et c'est
//        ensureCaretVisible() qui place le curseur dans la zone réellement visible (au-dessus du clavier).
//  2. Dialog de base ancré en bas (portrait) : le clavier se posait PAR-DESSUS la fenêtre (le viewport de mise en page
//     ne change pas, seul le visualViewport rétrécit). La fenêtre est maintenant relevée au-dessus du clavier
//     (applyKeyboardInset dans la classe de dialog), puis le curseur est ramené dans la zone visible.
// ═══════════════════════════════════════════════════════════════════════════
var _typingScrollLockUntil = 0;     // `var` : lu par processScroll quel que soit l'ordre d'initialisation
var _kbLastEditable = null;
var _kbLastEditableAt = 0;
var _kbPaddedScrollers = new Set();   // zones auxquelles ensureCaretVisible() a ajouté de la place en bas

function isTextEditable(el) {
    if (!el || el.nodeType !== 1) return false;
    if (el.tagName === 'TEXTAREA') return true;
    if (el.tagName === 'INPUT') {
        return !/^(checkbox|radio|button|submit|reset|file|image|range|color|hidden)$/i.test(el.type || 'text');
    }
    return !!el.isContentEditable;
}

// Bas de la zone réellement visible (coordonnées du viewport de mise en page) : le clavier est exclu
function visibleBottomY() {
    const vv = window.visualViewport;
    return vv ? Math.min(window.innerHeight, vv.offsetTop + vv.height) : window.innerHeight;
}

// Hauteur (px) recouverte par le clavier, 0 s'il est fermé.
// Si la WebView est redimensionnée par Flutter, innerHeight rétrécit lui aussi => 0 (la mise en page suit déjà).
// Hauteur du clavier donnée par Flutter (l'app est en `adjustNothing` : la WebView n'est pas redimensionnée et
// visualViewport ne bouge pas, donc seule Flutter connaît le clavier).
let flutterKeyboardInset = 0;
function setKeyboardInset(px) {
    const v = Math.max(0, Math.round(Number(px) || 0));
    // Un dialogue Flutter (choix de document / média / lien) est ouvert depuis la note : le clavier de SON champ de recherche
    // fait passer l'inset par 0 puis le rétablit. On garde la dernière valeur, la fenêtre ne monte / descend plus.
    if (window.__neHoldKeyboard && v <= 80) return;
    flutterKeyboardInset = v > 80 ? v : 0;
    updateDialogsForKeyboard();
    scheduleKeyboardFollow();
}
window.setKeyboardInset = setKeyboardInset;

function keyboardInset() {
    const vv = window.visualViewport;
    let inset = 0;
    if (vv) {
        const i = window.innerHeight - (vv.offsetTop + vv.height);
        inset = i > 80 ? Math.round(i) : 0;   // seuil : ignore arrondis / petites barres
    }
    return Math.max(inset, flutterKeyboardInset);
}

// Clavier à prendre en compte pour UNE fenêtre : seulement si l'on saisit dedans
// (un court délai évite qu'elle « plonge » quand le focus passe d'un champ à l'autre)
function keyboardInsetFor(dialogEl) {
    const kb = keyboardInset();
    if (!kb || !dialogEl) return 0;
    const a = document.activeElement;
    if (isTextEditable(a) && dialogEl.contains(a)) return kb;
    // Champ d'un popover de la barre d'outils (nom d'icône, lien...) ou du sélecteur de lien : il est hors de la fenêtre
    // (barre épinglée dans <body>), mais c'est la note de CETTE fenêtre qui est en cours de modification -> la fenêtre
    // reste au-dessus du clavier (sinon elle redescendait derrière lui).
    if (isTextEditable(a) && isNoteAuxField(a) && _kbLastEditable && dialogEl.contains(_kbLastEditable)) return kb;
    if (_kbLastEditable && dialogEl.contains(_kbLastEditable) && performance.now() - _kbLastEditableAt < 400) return kb;
    // Dialogue Flutter (choix de document / média / lien) ouvert depuis la note : le clavier est celui de SON champ de recherche
    if (window.__neHoldKeyboard && _kbLastEditable && dialogEl.contains(_kbLastEditable)) return kb;
    return 0;
}

// Champ annexe d'une note : popover de la barre d'outils, barre épinglée, sélecteur de lien
function isNoteAuxField(el) {
    return !!(el && el.closest && el.closest('.ne-popover, .ne-lp, .ne-toolbar-wrap'));
}

// Position (dans le viewport) de la ligne du curseur d'une <textarea> : copie invisible du champ jusqu'au curseur
const _CARET_MIRROR_PROPS = [
    'boxSizing', 'width', 'paddingTop', 'paddingRight', 'paddingBottom', 'paddingLeft',
    'borderTopWidth', 'borderRightWidth', 'borderBottomWidth', 'borderLeftWidth',
    'borderTopStyle', 'borderRightStyle', 'borderBottomStyle', 'borderLeftStyle',
    'fontFamily', 'fontSize', 'fontWeight', 'fontStyle', 'fontVariant', 'fontStretch',
    'letterSpacing', 'wordSpacing', 'lineHeight', 'textTransform', 'textIndent', 'textAlign', 'tabSize', 'direction'
];

function textareaCaretRect(ta) {
    const cs = getComputedStyle(ta);
    const rect = ta.getBoundingClientRect();
    const mirror = document.createElement('div');
    const ms = mirror.style;
    _CARET_MIRROR_PROPS.forEach(p => { ms[p] = cs[p]; });
    ms.position = 'absolute';
    ms.visibility = 'hidden';
    ms.top = '0';
    ms.left = '-99999px';
    ms.height = 'auto';
    ms.overflow = 'hidden';
    ms.whiteSpace = 'pre-wrap';
    ms.wordWrap = 'break-word';
    ms.overflowWrap = 'break-word';

    let pos = 0;
    try { pos = ta.selectionEnd; } catch (e) { pos = ta.value.length; }
    mirror.textContent = ta.value.substring(0, pos);
    const marker = document.createElement('span');
    marker.textContent = '​';
    mirror.appendChild(marker);
    document.body.appendChild(mirror);

    const lineH = parseFloat(cs.lineHeight) || marker.offsetHeight || parseFloat(cs.fontSize) * 1.3 || 20;
    const top = rect.top + (parseFloat(cs.borderTopWidth) || 0) + marker.offsetTop - ta.scrollTop;
    document.body.removeChild(mirror);
    return { top, bottom: top + lineH, height: lineH };
}

function getCaretRect(el) {
    if (el.tagName === 'TEXTAREA') return textareaCaretRect(el);
    if (el.tagName === 'INPUT') {
        const r = el.getBoundingClientRect();
        return { top: r.top, bottom: r.bottom, height: r.height };
    }
    // contenteditable (éditeur riche des notes)
    const sel = window.getSelection();
    if (sel && sel.rangeCount) {
        const range = sel.getRangeAt(0);
        if (el.contains(range.endContainer)) {
            const r = range.cloneRange();
            r.collapse(false);
            let rects = r.getClientRects();
            let box = rects.length ? rects[rects.length - 1] : null;
            if (!box || box.height === 0) {
                // Curseur sur une ligne vide : on prend le bloc qui le contient
                const n = range.endContainer;
                const host = n.nodeType === 1 ? n : n.parentElement;
                box = (host || el).getBoundingClientRect();
                if (box.height > 120) box = { top: box.bottom - 24, bottom: box.bottom, height: 24 };
            }
            return { top: box.top, bottom: box.bottom, height: box.height || 20 };
        }
    }
    const r = el.getBoundingClientRect();
    return { top: r.top, bottom: r.bottom, height: r.height };
}

// Zone qui défile réellement autour du champ : dialog (.dialog-dynamic-content-container) ou page
function findEditScroller(el) {
    let node = el.parentElement;
    let firstAuto = null;
    while (node && node !== document.body) {
        const oy = getComputedStyle(node).overflowY;
        if (oy === 'auto' || oy === 'scroll') {
            if (!firstAuto) firstAuto = node;
            if (node.scrollHeight > node.clientHeight + 1) return node;
        }
        node = node.parentElement;
    }
    return firstAuto;
}

// Remet la ligne du curseur dans la zone visible (au-dessus du clavier, sous l'app bar)
function ensureCaretVisible() {
    const el = document.activeElement;
    if (!isTextEditable(el) || !el.isConnected) return;
    // Champ d'un popover / du sélecteur de lien de la note : la note ne doit pas être tirée vers LUI
    // (NoteView.js : revealCaretFrom garde le curseur de la note visible hors de la zone recouverte)
    if (el.closest && el.closest('.ne-popover, .ne-lp')) return;
    const scroller = findEditScroller(el);
    if (!scroller) return;

    let caret;
    try { caret = getCaretRect(el); } catch (e) { return; }
    if (!caret) return;

    const sr = scroller.getBoundingClientRect();
    const kb = keyboardInset();
    const isPage = typeof pageCenter !== 'undefined' && scroller === pageCenter;
    const ratio = (typeof progressiveBars !== 'undefined' && progressiveBars)
        ? barsProgress : (controlsVisible ? 1 : 0);
    const margin = 8;

    const top = sr.top + (isPage ? barsInsetTop(ratio) : 0) + margin;
    let bottom = kb > 0
        ? Math.min(sr.bottom, visibleBottomY())
        : sr.bottom - (isPage ? barsInsetBottom(ratio) : 0);
    // petite avance : on voit aussi un peu de la ligne suivante
    const pad = Math.min(28, Math.max(8, caret.height * 0.6));
    bottom -= margin;

    let delta = 0;
    if (caret.bottom + pad > bottom) delta = caret.bottom + pad - bottom;
    else if (caret.top < top) delta = caret.top - top;
    if (Math.abs(delta) < 1) return;

    // Fin de contenu atteinte : on ajoute la place manquante (sinon le curseur resterait sous le clavier)
    if (delta > 0) {
        const maxScroll = scroller.scrollHeight - scroller.clientHeight;
        const shortfall = scroller.scrollTop + delta - maxScroll;
        if (shortfall > 0.5) {
            // Plafond cumulé (1 écran) : garde-fou contre une croissance sans fin si la mise en page ne se stabilise pas
            const added = scroller._kbExtraPad || 0;
            const add = Math.min(shortfall, Math.max(0, window.innerHeight - added));
            if (add > 0.5) {
                const cur = parseFloat(getComputedStyle(scroller).paddingBottom) || 0;
                scroller.style.paddingBottom = `${Math.ceil(cur + add)}px`;
                scroller._kbExtraPad = added + add;
                _kbPaddedScrollers.add(scroller);
            }
        }
    }

    _typingScrollLockUntil = Math.max(_typingScrollLockUntil, performance.now() + 400);
    if (isPage) scroller._anchorLockUntil = Math.max(scroller._anchorLockUntil || 0, performance.now() + 250);
    scroller.scrollTop += delta;
}

let _kbEnsureRaf = 0;
function requestEnsureCaretVisible() {
    if (_kbEnsureRaf) return;
    _kbEnsureRaf = requestAnimationFrame(() => {
        _kbEnsureRaf = 0;
        ensureCaretVisible();
    });
}

// Replace les fenêtres (bottom sheet / flottantes) au-dessus du clavier, ou à leur place s'il est fermé
function updateDialogsForKeyboard() {
    try {
        dialogWindowsHistory.forEach(win => {
            try { win.applyKeyboardInset?.(); } catch (e) { console.error('applyKeyboardInset:', e); }
        });
    } catch (e) { /* dialogWindowsHistory pas encore initialisé */ }
    // La liste des catégories d'une note est positionnée à partir du champ : elle doit suivre la fenêtre qui a bougé
    try { NoteUI.repositionTagSuggestions(); } catch (e) { /* NoteUI absent */ }
    try { updateNoteToolbarPins(); } catch (e) { /* barre d'outils absente */ }
    try {
        const kbNow = flutterKeyboardInset || keyboardInset();
        document.querySelectorAll('.ne-toolbar-wrap.ne-toolbar-pinned-bottom').forEach(w => w.style.setProperty('--tb-bottom', Math.round(kbNow) + 'px'));
    } catch (e) { /* ignore */ }
}

// Barre d'outils d'une note : clavier ouvert => la barre est DÉPLACÉE dans <body> (hors de la fenêtre, qui est translatée /
// découpée : un position:fixed y serait relatif à elle) et posée juste au-dessus du clavier, quelle que soit la position de la note.
// Clavier fermé => elle revient à sa place (en haut de la note, collée en haut au défilement).
function updateNoteToolbarPins() {
    const kb = flutterKeyboardInset || keyboardInset();
    const keyboardOpen = kb > 0;
    const active = document.activeElement;
    let editingCard = active && active.closest ? active.closest('.note-content-wrapper.ne-edit-mode') : null;
    // Le focus peut être passé dans un champ du popover de la barre (lien, nom d'icône...) : la note reste en cours
    // de modification, la barre doit rester épinglée (avant, elle repartait en haut de la note, donc « disparaissait »).
    if (!editingCard && active && active.closest) {
        const pw = active.closest('.ne-toolbar-wrap.ne-toolbar-pinned-bottom');
        if (pw && pw._kbSpacer && pw._kbSpacer.parentElement) editingCard = pw._kbSpacer.closest('.note-content-wrapper');
    }

    // 1. Barres actuellement épinglées : on les replace si le clavier est fermé ou si on édite une autre note
    document.querySelectorAll('.ne-toolbar-wrap.ne-toolbar-pinned-bottom').forEach(wrap => {
        const sp = wrap._kbSpacer;
        const stillEditing = keyboardOpen && editingCard && sp && sp.parentElement === editingCard;
        if (stillEditing) return;
        wrap.classList.remove('ne-toolbar-pinned-bottom');
        wrap.style.removeProperty('--tb-bottom');
        if (sp && sp.parentNode) { sp.parentNode.insertBefore(wrap, sp); sp.remove(); }
        else wrap.remove();
        wrap._kbSpacer = null;
        wrap._kbPinned = false;
        keepNoteToolbarScroll(wrap);   // le déplacement dans le DOM remet le défilement horizontal à 0
    });

    if (!keyboardOpen || !editingCard) return;
    const wrap = editingCard.querySelector(':scope > .ne-toolbar-wrap');
    if (!wrap) return;   // déjà épinglée (déplacée dans body) : mise à jour plus bas

    const sp = document.createElement('div');
    sp.style.height = wrap.offsetHeight + 'px';
    sp.className = 'ne-toolbar-spacer';
    wrap.parentNode.insertBefore(sp, wrap);
    wrap._kbSpacer = sp;
    wrap._kbPinned = true;
    wrap.classList.remove('ne-kb-wait');
    wrap.classList.add('ne-toolbar-pinned-bottom');
    const barEl = wrap.querySelector('.ne-toolbar');
    const keepSl = barEl ? barEl._sl : 0;   // lu AVANT le déplacement (qui le remet à 0)
    document.body.appendChild(wrap);
    wrap.style.setProperty('--tb-bottom', Math.round(kb) + 'px');
    try { applyNoteToolbarColors(wrap, editingCard); } catch (e) { /* couleurs par défaut */ }
    if (barEl && keepSl > 0) { barEl._sl = keepSl; keepNoteToolbarScroll(wrap); }
}

// Restaure le défilement horizontal mémorisé de la barre d'outils d'une note après un déplacement dans le DOM
function keepNoteToolbarScroll(wrap) {
    const bar = wrap && wrap.querySelector ? wrap.querySelector('.ne-toolbar') : null;
    if (!bar || !bar._restoreScroll) return;
    bar._restoreScroll();
    requestAnimationFrame(() => bar._restoreScroll());
    [60, 200, 500].forEach(ms => setTimeout(() => bar._restoreScroll(), ms));
}

// Le clavier s'ouvre avec une animation (et le viewport bouge en plusieurs étapes) : on suit pendant ~1,2 s
let _kbFollowTimers = [];
function scheduleKeyboardFollow() {
    _kbFollowTimers.forEach(clearTimeout);
    _kbFollowTimers = [0, 60, 150, 300, 500, 800, 1200].map(d => setTimeout(() => {
        updateDialogsForKeyboard();
        requestEnsureCaretVisible();
    }, d));
}

document.addEventListener('focusin', (e) => {
    if (!isTextEditable(e.target)) return;
    // Mobile : la barre d'outils de la note va être épinglée au-dessus du clavier dès qu'il est ouvert. En attendant, on la masque
    // (sinon elle s'affiche un instant en haut de la note, grisée, puis saute à sa vraie place).
    try {
        if (!isDesktop && !(flutterKeyboardInset || keyboardInset())) {
            const w = e.target.closest && e.target.closest('.note-content-wrapper.ne-edit-mode');
            const tbw = w && w.querySelector(':scope > .ne-toolbar-wrap');
            if (tbw) {
                tbw.classList.add('ne-kb-wait');
                setTimeout(() => tbw.classList.remove('ne-kb-wait'), 900);
            }
        }
    } catch (_) {}
    // Un champ annexe (popover d'icône, lien) ne remplace pas la note éditée : c'est elle qui rattache le clavier à sa fenêtre
    if (!(isNoteAuxField(e.target) && _kbLastEditable && _kbLastEditable.isConnected)) _kbLastEditable = e.target;
    _kbLastEditableAt = performance.now();
    _typingScrollLockUntil = performance.now() + 1500;
    scheduleKeyboardFollow();
}, true);

document.addEventListener('focusout', (e) => {
    if (!isTextEditable(e.target)) return;
    _kbLastEditableAt = performance.now();
    // Le clavier se referme : les fenêtres retrouvent leur place (sauf si le focus est repris entre-temps)
    setTimeout(updateDialogsForKeyboard, 450);
    setTimeout(() => {
        updateDialogsForKeyboard();
        // Plus de saisie : le compteur repart de zéro (le padding lui-même est rendu par les gestionnaires de focus existants)
        if (!isTextEditable(document.activeElement)) {
            _kbPaddedScrollers.forEach(sc => { sc._kbExtraPad = 0; });
            _kbPaddedScrollers.clear();
        }
    }, 1000);
}, true);

// Chaque lettre : le champ vient de changer de hauteur (fitTextarea) => on recale APRÈS son propre traitement
document.addEventListener('input', (e) => {
    if (!isTextEditable(e.target)) return;
    _typingScrollLockUntil = performance.now() + 700;
    requestEnsureCaretVisible();
    setTimeout(requestEnsureCaretVisible, 70);
}, true);

// Déplacement du curseur (flèches, toucher dans le texte, suggestions du clavier)
document.addEventListener('selectionchange', () => {
    if (isTextEditable(document.activeElement)) requestEnsureCaretVisible();
});

if (window.visualViewport) {
    const onVV = () => {
        updateDialogsForKeyboard();
        if (isTextEditable(document.activeElement)) {
            _typingScrollLockUntil = Math.max(_typingScrollLockUntil, performance.now() + 600);
            requestEnsureCaretVisible();
        }
    };
    window.visualViewport.addEventListener('resize', onVV);
    window.visualViewport.addEventListener('scroll', onVV);
}

let paragraphsData = new Map();
let paragraphsDataDialog = new Map();

/**************
 * CONTEXTE DE SURLIGNAGE : page principale (selCtx === null) OU dialog (extrait de publication, verset...)
 * Le pipeline de surlignage (appui long, loupe, poignées, barre d'outils) est le même ; seuls changent :
 *  - la table des paragraphes (selMap), - la localisation envoyée à Flutter (selLocation),
 *  - le conteneur qui défile (selScrollEl).
 * Les surlignages sont retrouvés par GUID dans tout le document (un GUID est unique).
 **************/
let selCtx = null;
let selActiveHost = null;      // élément qui porte les écouteurs du geste en cours
let selActiveMove = null;      // handler touchmove « non passif » du geste en cours
let selAttachedMove = null;    // { host, fn } actuellement attaché (pour le détacher proprement)
let selLockedEl = null;        // conteneur dont le scroll est bloqué

function selMap() { return selCtx ? selCtx.map : paragraphsData; }
// Les dialogs sont redessinés depuis leurs données d'origine : après une modification faite dans un dialog
// (surlignage, couleur, suppression, note) on les recharge depuis Flutter, sinon l'ancien contenu réapparaît.
const SEL_DEBUG = false; // passer à false une fois le bug de la barre d'outils trouvé
let selDialogDirty = false;
let selEndHandledAt = 0;
let selTouchActive = false;
let selGestureReleased = false; // le doigt du geste de surlignage est relevé : plus aucun déplacement ne doit modifier le surlignage
let selPendingSaves = 0;         // enregistrements de surlignage en cours côté Flutter
// Identité d'une note d'étude (commentaire) : la même note est affichée dans le dialog de base ET dans les
// dialogs d'infos / de commentaires. À calculer avant l'ajout des surlignages et des notes.
function studyNoteKeyOf(item, wrapper) {
    const text = (wrapper?.textContent || '').replace(/\s+/g, ' ').trim().slice(0, 160);
    return `${item?.startParagraphId ?? ''}|${item?.endParagraphId ?? ''}|${text}`;
}

// Surlignage / couleur / suppression fait dans un dialog (hors dialog de base) sur une note d'étude que le dialog
// de base affiche aussi : le dialog de base doit être redessiné maintenant, pas seulement à son prochain affichage.
let selBaseLiveRefresh = false;
function markBaseDialogStale() {
    if (!selCtx) return;
    baseDialogViewState.dirty = true; // pas de redessin visible : l'affichage est déjà à jour, le dialog de base se relira à son prochain affichage

    const key = selCtx.root?.dataset?.studyKey;
    if (!key) return;

    const win0 = dialogWindowsHistory[0];
    const baseContainer = win0?.hasBaseNote ? win0.dialogElement?._zones?.contentContainer : null;
    if (!baseContainer || baseContainer.contains(selCtx.root)) return; // modifié dans le dialog de base lui-même : déjà à jour

    const sameNote = Array.from(baseContainer.querySelectorAll('[data-study-key]')).some(el => el.dataset.studyKey === key);
    if (sameNote) selBaseLiveRefresh = true;
}

function selLocation() {
    markBaseDialogStale();
    return selCtx ? selCtx.location : null;
}
// Emplacement d'un verset précis : un dialog peut mêler plusieurs livres/chapitres (ex. Ps 66:3 puis Ps 94:19),
// l'emplacement du dialog (celui du 1er verset) serait faux pour les autres versets.
function selLocationFor(pInfo) {
    const loc = selLocation();
    if (loc && loc.bookNumber != null && pInfo?.isVerse && pInfo.bookId != null && pInfo.chapterId != null) {
        return { ...loc, bookNumber: pInfo.bookId, chapterNumber: pInfo.chapterId };
    }
    return loc;
}
// Retrouve le verset d'un dialog à partir de l'emplacement renvoyé par Flutter
function findVerseParagraph(allP, chapterNumber, bookNumber, identifier) {
    const num = v => (v === null || v === undefined || v === '') ? null : Number(v);
    const ch = num(chapterNumber), bk = num(bookNumber), id = num(identifier);
    const sameId = allP.filter(p => num(p.id) === id);
    const exact = sameId.find(p => num(p.chapterId) === ch && (bk == null || p.bookId == null || num(p.bookId) === bk));
    if (exact) return exact;
    // Repli uniquement si on ne sait pas de quel chapitre il s'agit : sinon une note du chapitre 2 se posait
    // sur le verset de même numéro du chapitre 1 (dialog qui cite deux chapitres).
    if (ch != null && sameId.some(p => p.chapterId != null)) return null;
    return sameId.length === 1 ? sameId[0] : null;
}
function flushDialogRefresh() {
    if (!selDialogDirty && !selBaseLiveRefresh) return;
    setTimeout(() => {
        if (!selDialogDirty && !selBaseLiveRefresh) return;
        // Jamais pendant un geste : redessiner le dialog retire l'élément touché du DOM, le navigateur n'envoie alors
        // plus touchend (la loupe restait affichée). On réessaie quand le doigt est relevé.
        if (selTouchActive || selPendingSaves > 0 || pressTimer || isLongPressing || isSelectingDrag || isSelecting
            || document.querySelector('.toolbar:not([data-status="closing"])')) {
            flushDialogRefresh();
            return;
        }
        if (selBaseLiveRefresh) {
            selBaseLiveRefresh = false;
            clearBaseDialogCaches(); // relit les surlignages de la note d'étude
            updateNotesInBaseDialog(false).catch(e => console.error('base dialog live refresh', e));
        }
        if (!selDialogDirty) return;
        selDialogDirty = false;
        if (SEL_DEBUG) console.log('[JWSEL] redessin des dialogs depuis Flutter');
        refreshDialogsUserdata();
    }, 400);
}
function selScrollEl() { return selCtx ? selCtx.scrollEl() : pageCenter; }

// Localisation (document ou chapitre biblique) d'un élément de dialog, au format attendu par Flutter (locationFromJs)
function buildSelectionLocation(item) {
    if (!item) return null;
    const num = v => (v === null || v === undefined || v === '' || isNaN(Number(v))) ? null : Number(v);
    const lang = num(item.mepsLanguageId);
    const book = num(item.bookNumber ?? item.firstBookNumber);
    const chapter = num(item.chapterNumber ?? item.firstChapterNumber);
    if (book !== null && chapter !== null) {
        return { keySymbol: item.keySymbol ?? null, mepsLanguageId: lang, bookNumber: book, chapterNumber: chapter };
    }
    const docId = num(item.mepsDocumentId);
    if (docId !== null && docId >= 0) {
        return { mepsDocumentId: docId, mepsLanguageId: lang, keySymbol: item.keySymbol ?? null, issueTagNumber: num(item.issueTagNumber) };
    }
    return null; // ex. note de bas de page : appartient au document ouvert
}

// À appeler après fetchAllParagraphsOfTheArticle() pour un dialog : active le surlignage dans `container`
// Les surlignages d'une note de bas de page sont enregistrés par Flutter comme ceux du paragraphe auquel la note est
// rattachée (même Identifier, document courant). Ils sont relus avec ce décalage de jeton (voir le dialog de note de
// bas de page) : on l'ajoute donc à l'enregistrement pour que ce qui est écrit soit relu au même endroit.
const FOOTNOTE_TOKEN_OFFSET = 1;

function registerSelectionRoot(container, map, item, opts = {}) {
    if (!container || !map) return;
    const location = buildSelectionLocation(item);
    if (container.__selCtx) {
        container.__selCtx.map = map;
        container.__selCtx.location = location;
        container.__selCtx.tokenOffset = opts.tokenOffset || 0;
        return;
    }
    const ctx = {
        root: container,
        map,
        location,
        tokenOffset: opts.tokenOffset || 0, // décalage ajouté aux jetons envoyés à Flutter (notes de bas de page)
        isDialog: true,
        scrollEl: () => container.closest('.dialog-dynamic-content-container') || container,
    };
    container.__selCtx = ctx;
    attachSelectionListeners(container, ctx);


}

// Retrouve le contexte (dialog ou page principale) qui contient `el`
function activateSelectionContextFor(el) {
    let n = el;
    while (n && n !== document.body) {
        if (n.__selCtx) { selCtx = n.__selCtx; return; }
        n = n.parentElement;
    }
    selCtx = null;
}

const isDialogAnimBool = true;
const dialogAnimTime = 120;

const colorsList = ['gray', 'yellow', 'green', 'blue', 'pink', 'orange', 'purple', 'red', 'brown'];

// Couleurs des indicateurs de notes (pour le dégradé multi-notes)
const indicatorColorsLight = {
    gray: '#bfbfbf', yellow: '#fff379', green: '#b7e492', blue: '#98d8fe',
    pink: '#f698bc', orange: '#feba89', purple: '#c0a7e1', red: '#ff9696', brown: '#c8af91'
};
const indicatorColorsDark = {
    gray: '#808080', yellow: '#eac600', green: '#67a332', blue: '#4ba1de',
    pink: '#c64677', orange: '#ea6d01', purple: '#7a57a7', red: '#ff5050', brown: '#916432'
};

let STYLE = {};

const blockRangeAttr = 'block-range-id';
const noteAttr = 'note-id';
const noteGuidAttr = 'note-guid';

const noteBlockRangeAttr = 'note-block-range-id';
const noteBlockIdAttr = 'note-block-id';
const notePubClassAttr = 'note-pub-class';
const noteMlClassAttr = 'note-ml-class';
const noteDocIdClassAttr = 'note-doc-id-class';

const alphabet = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm', 'n'];

const getFootnoteLetter = (index) => {
    // Assurez-vous que l'index est valide et décrémentez-le pour le 0-basé
    const zeroBasedIndex = index - 1;

    // Applique l'opérateur modulo pour cycler
    const letterIndex = zeroBasedIndex % alphabet.length;

    return alphabet[letterIndex];
};


let blockRanges;
let notes;
let tags;

// ─── Interface des notes : TOUT est dans NoteView.js (window.NoteUI) ───
// DocumentView.js ne fournit que le lien avec la page (traductions, tags, suppression, couleur, liens).
function openNoteLink(href, el) {
    if (/^jwpub:\/\/b\//i.test(href)) {
        const article = pageCenter;
        const r = el?.getBoundingClientRect();
        const linkRect = { left: (r?.left ?? 0) + window.scrollX, top: (r?.top ?? 0) + window.scrollY, width: r?.width, height: r?.height };
        // Lien de plusieurs plages (« Gn 3:15, 17-18 » : jwpub://b/NWTR/1:3:15-1:3:15-1:3:17-1:3:18) : une fenêtre pour tous.
        // Les plages sont enchaînées par des tirets (par paires début-fin) ; l'ancien format avec virgules reste lu.
        const hm = href.match(/^(jwpub:\/\/b\/[^/]+\/)(.+)$/);
        let parts = [href];
        if (hm) {
            const pts = hm[2].split(/[-,]/);
            parts = (pts.length > 2 && pts.length % 2 === 0)
                ? Array.from({ length: pts.length / 2 }, (_, i) => `${hm[1]}${pts[2 * i]}-${pts[2 * i + 1]}`)
                : [href];
        }
        const payload = { clicked: parts[0], others: parts.slice(1) };
        showDialogLoadingDeferred({
            type: 'verse', title: '…', article, href, linkRect,
            isNewWindow: false, sourceElement: el, replace: false,
            fetchData: () => fetchVersesData(payload),
            buildOptions: (data) => buildVerseDialogOptions(article, data, payload, false, linkRect, false)
        });
    } else if (/^jwpub:\/\/[dpm]\//i.test(href)) {
        window.webview_plus.callHandler('openJwLink', { href });   // document / publication / média : ouvert côté Flutter
    } else if (/^(https?:|mailto:|tel:)/i.test(href)) {
        window.webview_plus.callHandler('openLink', { url: href });
    }
}

NoteUI.configure({
    t: (key, fallback) => t(key, fallback),
    getTags: () => tags,
    isReadOnly: () => isReadingMode,
    createEmpty: (container) => createEmptyNotesContent(container),
    onSaved: (guid, title, content) => { (notes || []).forEach(n => { if (n.Guid === guid) { n.Title = title; n.Content = content; } }); },
    onTagsChanged: (guid, tagsId) => { (notes || []).forEach(n => { if (n.Guid === guid) n.TagsId = tagsId; }); },
    removeNote: (guid) => removeNote(guid),
    changeColor: (guid, colorIndex) => changeNoteColor(guid, colorIndex),
    openLink: openNoteLink,
    // Clic simple sur une note (hors édition) : scroll vers l'indicateur de note dans la page
    onCardClick: (guid) => scrollToNoteIndicator(guid),
    // Appui long sur une note d'un dialog : ouverture dans un nouveau dialog
    onCardLongPress: (guid) => showNoteDialog(pageCenter, guid, true)
});
let inputFields;
let bookmarks;

// ─── Textes et états venant de Flutter ──────────────────────────────────────
// Flutter envoie les textes (WebViewSettingsService.getWebViewStrings) à l'init,
// puis les renvoie via changeStrings() à chaque changement de langue.
// Les valeurs passées en 2e argument de t() ne servent que de secours.
let webviewStrings = {};
let hasBibles = true;

function t(key, fallback = '') {
    return webviewStrings[key] ?? fallback;
}

// Applique les textes courants aux éléments déjà affichés (marqués data-i18n / data-i18n-placeholder)
function refreshLocalizedTexts() {
    document.querySelectorAll('[data-i18n]').forEach(el => {
        const value = webviewStrings[el.dataset.i18n];
        if (value !== undefined) el.textContent = (el.dataset.i18nPrefix || '') + value;
    });
    document.querySelectorAll('[data-i18n-placeholder]').forEach(el => {
        const value = webviewStrings[el.dataset.i18nPlaceholder];
        if (value !== undefined) el.placeholder = value;
    });
    NoteUI.relocalize();   // placeholders / boutons de la note (titre, texte riche, catégorie)
}

// Met à jour le titre de tous les dialogues ouverts (ceux créés avec une titleKey)
function refreshDialogTitles() {
    const retitle = (tab) => {
        const key = tab?.options?.titleKey;
        if (!key) return;
        const title = t(key);
        if (!title) return;
        tab.options.title = title;
        tab.dialogTitle = title;
    };

    retitle(baseDialogTab);

    dialogWindowsHistory.forEach(win => {
        if (!win) return;
        win.tabs.forEach(retitle);

        const current = win.getCurrentTab?.();
        const titleEl = win.dialogElement?._zones?.title;
        if (titleEl && current?.options?.titleKey && !current.options.allTitles) {
            titleEl.textContent = current.dialogTitle;
        }

        const taskText = document.querySelector(`#taskbar-item-${win.numWin} .taskbar-text`);
        if (taskText && current?.dialogTitle) {
            taskText.textContent = current.dialogTitle;
        }
    });
}

function changeStrings(strings) {
    webviewStrings = { ...webviewStrings, ...(strings || {}) };
    baseDialogViewState.dirty = true;
    refreshLocalizedTexts();
    refreshDialogTitles();
}

// Texte « verset(s) absent(s) de cette traduction » (singulier / pluriel), fourni par Flutter
function getVerseNotPresentText(isPlural = false) {
    return t(isPlural ? 'noContentForVerses' : 'noContentForVerse');
}

// Recharge tous les dialogues qui dépendent des Bibles disponibles (versets, infos d'un verset)
// pour y ajouter / retirer les traductions. Chaque dialogue concerné fournit options.refreshOptions().
let _bibleDialogsRefreshing = false;
let _bibleDialogsRefreshPending = false;

// Empreinte des données affichées par un dialogue : tant qu'elle ne change pas, il n'est pas redessiné
// (un surlignage fait dans l'article ne recharge plus les versets ouverts).
function dialogSignature(data) {
    try { return JSON.stringify(data); } catch (e) { return undefined; }
}

async function refreshBibleDialogs(opts = {}) {
    const skipRoot = opts.skipRoot || null;
    if (_bibleDialogsRefreshing) {
        _bibleDialogsRefreshPending = true;
        return;
    }
    _bibleDialogsRefreshing = true;

    try {
        do {
            _bibleDialogsRefreshPending = false;

            for (const win of [...dialogWindowsHistory]) {
                if (!win) continue;

                for (const tab of [...win.tabs]) {
                    const oldOptions = tab.options;
                    if (tab.isDialogClosed || typeof oldOptions?.refreshOptions !== 'function') continue;

                    try {
                        const newOptions = await oldOptions.refreshOptions();
                        if (!newOptions) continue;
                        if (newOptions.signature !== undefined && newOptions.signature === oldOptions.signature) continue;

                        // On conserve l'état du dialogue (onglet actif, blocs dépliés...)
                        if (oldOptions.dialogState && newOptions.dialogState) {
                            Object.assign(newOptions.dialogState, oldOptions.dialogState);
                        }

                        tab.options = newOptions;
                        tab.dialogTitle = newOptions.title || tab.dialogTitle;
                        tab.contentRenderer = newOptions.contentRenderer;

                        // Onglet affiché : on le redessine tout de suite, les autres le seront à leur affichage
                        const container = win.dialogElement?._zones?.contentContainer;
                        if (win.getCurrentTab() === tab && container) {
                            // Dialog où le surlignage vient d'être fait : on garde l'affichage (barre d'outils, poignées),
                            // ses données sont à jour pour le prochain dessin (même lien recliqué, autre onglet...)
                            if (skipRoot && container.contains(skipRoot)) {
                                // Les onglets internes (tout / commentaire...) se redessinent depuis ces données : on les met à jour
                                oldOptions.syncLiveData?.(newOptions.verseInfoData);
                                oldOptions.signature = newOptions.signature;
                                continue;
                            }
                            await waitDialogTouchEnd();
                            const scrollTop = container.scrollTop;
                            await win.renderCurrentTabContent();
                            container.scrollTop = scrollTop;
                        }
                    }
                    catch (e) {
                        console.error('Erreur lors du rafraîchissement du dialogue', e);
                    }
                }
            }
        } while (_bibleDialogsRefreshPending);
    }
    finally {
        _bibleDialogsRefreshing = false;
    }
}

// Recharge les userdata (surlignages, notes) de TOUS les dialogues ouverts (versets, extraits,
// commentaires, notes de bas de page, références...) en relançant leur recherche côté Flutter
// (webview_utils.dart). Les dialogues affichent d'autres documents que la page principale :
// c'est donc eux qu'il faut actualiser, pas pageCenter.
// Un surlignage vient d'être ajouté / changé / supprimé (page OU dialog) : toutes les autres vues le reprennent
// tout de suite. Fait dans un dialog -> la page du centre est relue ; fait dans la page -> les dialogs sont relus.
let _hlSyncTimer = null, _hlSyncOrigin = null, _hlSyncRunning = false, _hlSyncAgain = false;
function scheduleHighlightSync(originRoot) {
    _hlSyncOrigin = originRoot || null;
    clearTimeout(_hlSyncTimer);
    _hlSyncTimer = setTimeout(runHighlightSync, 120);
}
async function runHighlightSync() {
    if (_hlSyncRunning) { _hlSyncAgain = true; return; }
    if (selPendingSaves > 0 || _undoInProgress) { _hlSyncTimer = setTimeout(runHighlightSync, 200); return; }
    _hlSyncRunning = true;
    const origin = _hlSyncOrigin;
    _hlSyncOrigin = null;
    try {
        clearBaseDialogCaches();
        if (origin) await refreshUserdataView(currentIndex, { dialogs: false });
        await refreshBibleDialogs({ skipRoot: origin });
        // Le dialog de base (tableau de bord des notes) n'est PAS redessiné ici : un surlignage ne change pas la
        // liste des notes. clearBaseDialogCaches() l'a marqué « périmé » : il se relira à son prochain affichage.
        // (Les notes d'étude affichées dans le dialog de base sont gérées par selBaseLiveRefresh.)
    } catch (e) {
        console.error('runHighlightSync', e);
    } finally {
        _hlSyncRunning = false;
        if (_hlSyncAgain) { _hlSyncAgain = false; scheduleHighlightSync(_hlSyncOrigin); }
    }
}

function refreshDialogsUserdata({ rerenderBase = false } = {}) {
    // Les surlignages / notes des extraits ont pu changer : le dialog de base les relit à son prochain affichage
    clearBaseDialogCaches();
    const tasks = [refreshBibleDialogs()];
    // Après une navigation (openMepsDocument...) le dialog de base est aussi redessiné, à la même position
    if (rerenderBase) tasks.push(updateNotesInBaseDialog(false));
    return Promise.all(tasks);
}

// Mémorise la position de défilement de tous les dialogues AVANT une navigation (appelé par Flutter)
function saveDialogsState() {
    dialogWindowsHistory.forEach(win => win?.saveScrollPosition?.());
    return true;
}

// ─── Synchronisation des notes depuis Flutter (NotesController) ──────────────────────────────
// Flutter appelait updateAllNotesUI() mais la fonction n'existait pas et l'écouteur n'était jamais branché :
// une note créée / modifiée / supprimée ailleurs n'était donc jamais répercutée ici.
// Applique la différence entre la liste reçue et `notes` : icônes de la page, dashboard, onglets, guide de recherche.
const noteSignature = n => `${n.Title ?? ''}\u0001${n.Content ?? ''}\u0001${n.ColorIndex ?? 0}\u0001${n.TagsId ?? ''}`;

function purgeNoteFromUI(noteGuid) {
    removedNoteGuids.add(noteGuid);
    document.querySelectorAll(`.note-indicator[${noteAttr}="${noteGuid}"]`).forEach(el => el.remove());
    removeDialogByNoteGuid(noteGuid);
    NoteUI.removeCards(noteGuid);
    removeNoteFromNotesListDialogs(noteGuid);
    // Rafraîchir les indicateurs empilés (une note supprimée peut laisser d'autres notes au même endroit)
    const articleElement = pageCenter?.querySelector('article');
    if (articleElement) refreshAllStackedIndicators(articleElement);
}

// Entrée de paragraphsData d'un bloc. En Bible, BlockType 1 = titre du chapitre (clé 't<id>'), BlockType 2 = verset.
function getParagraphInfoFor(blockType, id) {
    if (isBible() && blockType === 1) return paragraphsData.get(`t${id}`) ?? null;
    return paragraphsData.get(id) ?? null;
}

function addNoteIndicatorFromData(n) {
    if (pageCenter.querySelector(`.note-indicator[${noteAttr}="${n.Guid}"]`)) return;
    const first = Array.from(paragraphsData.values())[0];
    const noBlock = n.BlockIdentifier === null || n.BlockIdentifier === undefined;
    const info = noBlock ? first : getParagraphInfoFor(n.BlockType, n.BlockIdentifier);
    if (!info) return;
    const br = (blockRanges || []).find(b => b.UserMarkGuid === n.UserMarkGuid);
    addNoteWithGuid(pageCenter, info, br?.UserMarkGuid ?? null, n.Guid, n.ColorIndex ?? 0, isBible());
}

function applyNoteChangeToInstances(n) {
    NoteUI.applyData(n);   // titre / texte riche / tags / couleur de toutes les cartes affichées (jamais le champ en cours de saisie)
    const colorName = colorsList[n.ColorIndex ?? 0] || 'gray';
    const indCls = getNoteClass(n.ColorIndex ?? 0, true);
    let needsStackRefresh = false;
    document.querySelectorAll(`.note-indicator[${noteAttr}="${n.Guid}"]`).forEach(ind => {
        // Mettre à jour le data attribute de couleur
        ind.dataset.noteColor = colorName;
        if (indCls && !ind.classList.contains(indCls)) {
            removeNoteClasses(ind);
            ind.classList.add(indCls);
            needsStackRefresh = true;
        }
    });
    // Rafraîchir les indicateurs empilés si la couleur a changé
    if (needsStackRefresh) {
        const articleElement = pageCenter?.querySelector('article');
        if (articleElement) refreshAllStackedIndicators(articleElement);
    }

    // Surlignage lié à la note : même couleur (changement venu de l'extérieur, ex. NotePage plein écran).
    // Le style (surligné, souligné…) est conservé ; rien n'est renvoyé à Flutter (déjà à jour, évite une boucle).
    const userMarkGuid = n.UserMarkGuid
        || document.querySelector(`[${noteAttr}="${n.Guid}"][${noteBlockRangeAttr}]`)?.getAttribute(noteBlockRangeAttr);
    if (userMarkGuid) {
        const blockRangeElements = document.querySelectorAll(`[${blockRangeAttr}="${userMarkGuid}"]`);
        if (blockRangeElements.length > 0) {
            const styleClass = getStyleClass(getActiveStyleAndColorIndex(blockRangeElements[0]).styleIndex, n.ColorIndex ?? 0);
            blockRangeElements.forEach(el => {
                removeAllStylesClasses(el);
                el.classList.add(styleClass);
            });
        }
    }
}

async function updateAllNotesUI(list) {
    if (!Array.isArray(list)) return;

    const incoming = new Map(list.map(n => [n.Guid, n]));
    const current = new Map((Array.isArray(notes) ? notes : []).map(n => [n.Guid, n]));

    const removed = [...current.keys()].filter(g => !incoming.has(g));
    const added = [...incoming.keys()].filter(g => !current.has(g));
    const changed = [...incoming.keys()].filter(g => current.has(g) && noteSignature(current.get(g)) !== noteSignature(incoming.get(g)));

    if (removed.length === 0 && added.length === 0 && changed.length === 0) return;

    // Décidé AVANT les `await` ci-dessous (l'état de saisie / l'horodatage ont pu changer entre-temps).
    // Une note neuve et vide, qui n'a pas été créée depuis cette WebView, reçoit le focus.
    let focusNewGuid = null;
    if (added.length === 1 && removed.length === 0) {
        const fresh = incoming.get(added[0]);
        const createdLocally = Date.now() - _lastLocalNoteMutation < 1500;
        const editingOutsideNotes = isEditingText() && !document.activeElement?.closest?.(`[${noteGuidAttr}]`);
        if (!createdLocally && !editingOutsideNotes && (!fresh?.Content || String(fresh.Content).trim() === '')) {
            focusNewGuid = added[0];
        }
    }

    notes = list.slice();

    removed.forEach(purgeNoteFromUI);
    added.forEach(g => { removedNoteGuids.delete(g); addNoteIndicatorFromData(incoming.get(g)); });
    changed.forEach(g => applyNoteChangeToInstances(incoming.get(g)));

    // Simple saisie dans une note de cette webview (l'écho de Flutter arrive après chaque frappe) : rien d'autre à faire
    const onlyLocalEcho = removed.length === 0 && added.length === 0 && Date.now() - _lastLocalNoteMutation < 1500;
    if (onlyLocalEcho) return;

    // Le dashboard et les dialogues qui affichent ces notes (guide de recherche, extraits...) se mettent à jour
    // sans avoir besoin d'être rouverts. Jamais pendant une saisie : le redessin détruirait le champ actif.
    if (removed.length || added.length) {
        await updateNotesInBaseDialog(false);
        if (!(isEditingText() && changed.length === 0)) await refreshDialogsUserdata();
    }

    // Note créée depuis l'extérieur (bouton de l'app bar du document) : on la montre et on place le curseur dans « content »
    if (focusNewGuid) {
        // Le bouton de l'app bar est côté Flutter : la WebView n'a plus le focus natif, sans quoi focus() reste sans effet
        try { window.webview_plus?.callHandler('requestWebViewFocus'); } catch (e) { /* ignoré */ }
        await revealNoteInBaseDialog(focusNewGuid, { focus: true });
    }
}

// Indicateur visuel de la note ciblée (voir DocumentStyle.css : .note-highlight-flash)

function updateHasBibles(value) {
    hasBibles = value === true;
    refreshBibleDialogs();
}

// Bloc affiché à la place du bouton « Personnaliser » quand aucune Bible n'est téléchargée
function createNoBibleBlock() {
    const wrapper = document.createElement('div');
    wrapper.className = 'no-bible-block';

    const text = document.createElement('p');
    text.className = 'no-bible-text';
    text.dataset.i18n = 'downloadBibleHint';
    text.textContent = t('downloadBibleHint');

    const button = document.createElement('button');
    button.className = 'customize-btn';
    button.dataset.i18n = 'downloadBible';
    button.textContent = t('downloadBible');
    button.addEventListener('click', () => window.webview_plus?.callHandler('openBibleDownload'));

    wrapper.append(text, button);
    return wrapper;
}

// `initFromFlutter` FIGE toute la mise en page sur window.innerWidth/innerHeight
// (body, wrapper et pages en pixels fixes). Si elle s'exécute avant que la
// Webview ait sa taille FINALE (0x0 avec une page préchargée, 1x1 sous Linux
// avant le premier placement), tout est figé à une taille nulle et la page
// reste invisible. On attend donc un viewport réel et stable (2 lectures
// identiques à 1 frame d'écart) avant d'initialiser, avec un filet à ~3 s.
let __initWaitTries = 0;
let __initLastSize = '';
// Habillage du lecteur vidéo des pages web (réglages des sous-titres, barre de commandes) : sans son
// programme il s'affiche en clair dans l'article. Les vidéos s'ouvrent dans le lecteur de l'application.
function hideWebVideoControls() {
    if (document.getElementById('no-web-video-controls')) return;
    const style = document.createElement('style');
    style.id = 'no-web-video-controls';
    style.textContent = '.vjs-modal-dialog, .vjs-text-track-settings, .vjs-caption-settings, .vjs-control-bar, '
        + '.vjs-menu, .vjs-loading-spinner, .vjs-error-display, .vjs-control-text, .vjs-big-play-button { display: none !important; }';
    document.head.appendChild(style);
}

function initFromFlutter(data) {
    hideWebVideoControls();
    const w = window.innerWidth;
    const h = window.innerHeight;
    const sizeKey = w + 'x' + h;
    const looksReady = w >= 100 && h >= 100 && sizeKey === __initLastSize;
    if (!looksReady && __initWaitTries < 180) {
        __initWaitTries++;
        __initLastSize = sizeKey;
        setTimeout(() => initFromFlutter(data), 16);
        return;
    }
    __initWaitTries = 0;
    __initLastSize = '';
    _initFromFlutterNow(data);
}

function _initFromFlutterNow(data) {
    const staticWindowHeight = window.innerHeight;
    const staticWindowWidth = window.innerWidth;

    // 1. On fige l'enveloppe système globale
    document.body.style.height = `${staticWindowHeight}px`;
    document.body.style.width = `${staticWindowWidth}px`;
    document.body.style.position = 'fixed';

    // 2. Création du Wrapper principal
    mainAppWrapper = document.createElement('div');
    mainAppWrapper.id = 'main-app-wrapper';
    mainAppWrapper.style.display = 'flex';
    mainAppWrapper.style.flexDirection = 'row';
    mainAppWrapper.style.flexWrap = 'nowrap';
    
    mainAppWrapper.style.position = 'fixed';
    mainAppWrapper.style.top = '0';
    mainAppWrapper.style.left = '0';
    mainAppWrapper.style.width = `${staticWindowWidth}px`;
    mainAppWrapper.style.height = `${staticWindowHeight}px`;
    mainAppWrapper.style.overflow = 'hidden';
    
    document.body.appendChild(mainAppWrapper);

    // 3. Container interne
    container = document.createElement('div');
    container.id = 'container';
    container.style.display = 'flex'; // Aligne les pages horizontalement
    container.style.flexDirection = 'row';
    container.style.flexWrap = 'nowrap';
    container.style.width = '300%'; // Requis pour contenir 3 pages de 100% chacune
    container.style.position = 'relative';
    container.style.height = '100%';
    
    // Initialisation du placement au centre (PageCenter visible par défaut)
    currentTranslate = -33.3334; 
    container.style.transform = "translateX(-33.3334%)";
    
    // 3bis. Viewport dédié au carousel : c'est LUI qui absorbe le partage
    // d'espace avec la sidebar (flex:1 1 auto), jamais #container.
    // #container garde ainsi en permanence sa largeur de 300% (relative à ce
    // viewport), quelle que soit la largeur réellement disponible à l'écran.
    carouselViewport = document.createElement('div');
    carouselViewport.id = 'carousel-viewport';
    carouselViewport.style.position = 'relative';
    carouselViewport.style.height = '100%';
    carouselViewport.style.overflow = 'hidden';
    // `clip` interdit tout défilement, même programmatique (scrollIntoView, focus...) : sinon une page voisine
    // (page de droite) pouvait apparaître en partie quand la sidebar est affichée. Ignoré par les moteurs trop anciens.
    carouselViewport.style.overflow = 'clip';
    // Base 0 : la largeur vient UNIQUEMENT de l'espace libre à côté de la sidebar (une base `auto` dépendait du contenu
    // des 3 pages, ce qui rendait la largeur instable pendant les changements de mise en page).
    carouselViewport.style.flex = '1 1 0%';
    carouselViewport.style.minWidth = '0';
    carouselViewport.appendChild(container);
    mainAppWrapper.appendChild(carouselViewport);

    // Filet de sécurité (moteurs sans overflow:clip) : ces conteneurs ne doivent jamais être décalés
    [carouselViewport, mainAppWrapper].forEach(el => {
        el.addEventListener('scroll', () => {
            if (el.scrollLeft !== 0) el.scrollLeft = 0;
            if (el.scrollTop !== 0) el.scrollTop = 0;
        }, { passive: true });
    });

    // 3. Sidebar (Inchangé)
    sidebarPane = document.createElement('div');
    sidebarPane.id = 'sidebar-pane';
    sidebarPane.style.display = 'none';
    sidebarPane.style.flexDirection = 'column';
    sidebarPane.style.flex = '0 0 clamp(320px, 31vw, 480px)';
    sidebarPane.style.minWidth = 'clamp(320px, 31vw, 480px)';
    sidebarPane.style.height = '100%';
    sidebarPane.style.overflow = 'hidden';
    sidebarPane.style.position = 'relative';
    mainAppWrapper.appendChild(sidebarPane);

    // 5. Pages
    const pageIds = ['page-left', 'page-center', 'page-right'];

    [pageLeft, pageCenter, pageRight] = pageIds.map(id => {
        const page = document.createElement('div');
        page.id = id;
        page.className = 'page';
        // Force chaque page à occuper exactement 1/3 du conteneur (soit 100% de la largeur visible)
        page.style.flex = '0 0 33.3334%'; 
        page.style.width = '33.3334%';
        page.style.height = '100%';
        page.style.overflowY = 'auto'; // Permet le scroll vertical indépendant par page
        container.appendChild(page);
        return page;
    });

    // 4. Utilisation directe des données reçues de Flutter
    try {
        if (!data) {
            throw new Error("Aucune configuration reçue de Flutter");
        }

        // Extraction Magique (Synchronisée avec le Map Dart)
        isDesktop                  = data.isDesktop;
        platform                   = data.platform;
        currentIndex               = data.currentIndex;
        maxIndex                   = data.maxIndex;
        documentListVersion        = data.listVersion ?? 0;
        // Navigation entre années (texte du jour)
        hasNextYear                = data.hasNextYear ?? false;
        hasPreviousYear            = data.hasPreviousYear ?? false;
        currentYear                = data.currentYear ?? null;
        isDebugMode                = data.isDebugMode;
        isDark                     = data.isDark;
        lightPrimaryColor          = data.lightPrimaryColor;
        darkPrimaryColor           = data.darkPrimaryColor;
        isFullscreenMode           = data.isFullscreenMode;
        splitWindow                = !!data.splitWindow;
        isReadingMode              = data.isReadingMode;
        hideHighlights             = !!data.hideHighlights;
        setStudyButtonFloating(data.studyButtonFloating);
        if (data.bible) NoteUI.setBible(data.bible);
        isBlockingHorizontallyMode = data.isBlockingHorizontallyMode;
        audioPlayerVisible         = data.audioPlayerVisible;
        noteWidgetVisible          = data.noteWidgetVisible;
        startParagraphId           = data.startParagraphId;
        endParagraphId             = data.endParagraphId;
        startVerseId               = data.startVerseId;
        endVerseId                 = data.endVerseId;
        bookNumber                 = data.bookNumber;
        chapterNumber              = data.chapterNumber;
        lastBookNumber             = data.lastBookNumber;
        lastChapterNumber          = data.lastChapterNumber;
        textTag                    = data.textTag;
        wordsSelected              = data.wordsSelected;
        isRtl                      = data.isRtl;
        currentStyleIndex          = data.currentStyleIndex;
        colorIndex                 = data.colorIndex;
        fontSize                   = data.fontSize;
        webviewStrings             = data.strings || {};
        hasBibles                  = data.hasBibles !== false;

        // Assignations des constantes de hauteur
        TOP_PADDING                = isDesktop ? 0 : data.topPadding;
        BOTTOM_PADDING             = isDesktop ? 0 : data.bottomPadding;
        APPBAR_FIXED_HEIGHT        = isDesktop ? 0 : data.appBarHeight;
        BOTTOMNAVBAR_FIXED_HEIGHT  = data.bottomNavBarHeight;
        AUDIO_PLAYER_FIXED_HEIGHT  = data.audioPlayerHeight;
        NOTE_WIDGET_FIXED_HEIGHT   = data.noteWidgetHeight;
        PUBLICATION_PATH           = data.publicationPath;
        PUBLICATION_SHORT_TITLE    = data.shortTitle;

        appBarHeight = barsInsetTop(controlsVisible ? 1 : 0);
        bottomNavBarHeight = barsInsetBottom(controlsVisible ? 1 : 0);

        if (data.firstPageData) {
            cachedPages[currentIndex] = data.firstPageData;
        }

        document.body.style.fontSize = `${fontSize}px`;
        document.body.classList.add(isDark ? 'cc-theme--dark' : 'cc-theme--light');
        setThemeCss(data.themeCss);
        document.body.classList.add('jw-new-design'); // design des fenêtres : toujours le nouveau (plus d'option)
        firstDialogDocked = !!data.firstDialogDocked;
        progressiveBars = !isDesktop && !!data.progressiveBars;
        keepSystemBars = !isDesktop && !!data.keepSystemBars;
        document.body.classList.add(isRtl ? 'rtl' : 'ltr');
        applyRtlStyles();
        if (mainAppWrapper) mainAppWrapper.style.flexDirection = isRtl ? 'row-reverse' : 'row';
        changeReadingMode(isReadingMode);
        changeHideHighlights(hideHighlights);

        pageCenter.classList.add('visible');

        document.body.style.setProperty('--primary-color', isDark ? darkPrimaryColor : lightPrimaryColor);  

        // Assets
        bookmarkColors = getBookmarkColors(isDark);

        STYLE = {
            highlight: {
                styleName: 'highlight',
                icon: 'jwi-highlighter',
                classes: [
                    'highlight-gray', 'highlight-yellow', 'highlight-green',
                    'highlight-blue', 'highlight-pink', 'highlight-orange', 'highlight-purple', 'highlight-red', 'highlight-brown'
                ],
                options: colorsList,
                colorIndex: colorIndex
            },
            underline: {
                styleName: 'underline',
                icon: 'jwi-underline',
                classes: [
                    'underline-gray', 'underline-yellow', 'underline-green',
                    'underline-blue', 'underline-pink', 'underline-orange', 'underline-purple', 'underline-red', 'underline-brown'
                ],
                options: colorsList,
                colorIndex: colorIndex
            },
            text: {
                styleName: 'text',
                icon: 'jwi-text-paintbrush',
                classes: [
                    'text-gray', 'text-yellow', 'text-green',
                    'text-blue', 'text-pink', 'text-orange', 'text-purple', 'text-red', 'text-brown'
                ],
                options: colorsList,
                colorIndex: colorIndex
            }
        };

        setTimeout(() => {
            isAppReady = true;
            console.log("L'application est prête, le resize est désormais actif.");
            if (_pendingSystemInsets) {
                const pending = _pendingSystemInsets;
                _pendingSystemInsets = null;
                updateSystemInsets(pending);
            }
            // Position FINALE du bouton flottant (hauteur fixe, indépendante de l'état des barres)
            requestAnimationFrame(() => { try { refreshFloatingButtonAfterLayout(); } catch (e) {} });
        }, 100);

        initDocument();
    } 
    catch (e) {
        console.error("Erreur lors du traitement des configs Flutter:", e);
    }
}

// ─── RTL : surcharges CSS (barre de défilement) ───
// En RTL, `direction: rtl` sur un conteneur qui défile place sa scrollbar à GAUCHE (Windows / Linux).
// (La poignée de redimensionnement RTL est déjà gérée par DocumentStyle.css.)
function applyRtlStyles() {
    if (!document.body.classList.contains('rtl')) return;
    if (document.getElementById('rtl-overrides')) return;
    const style = document.createElement('style');
    style.id = 'rtl-overrides';
    style.textContent = `
        body.rtl #page-left,
        body.rtl #page-center,
        body.rtl #page-right,
        body.rtl #simple-page,
        body.rtl #sidebar-pane,
        body.rtl .universal-dialog-window .dialog-dynamic-content-container {
            direction: rtl;
        }
    `;
    document.head.appendChild(style);
}

function initFromFlutterSubtitles(data) {
    // 2. Création et assignation des pages (Correction de la déstructuration)
    const pageId = 'simple-page';
    pageCenter = document.createElement('div');
    pageCenter.id = pageId;

    document.body.appendChild(pageCenter);

    // 3. Utilisation directe des données reçues de Flutter
    try {
        if (!data) {
            throw new Error("Aucune configuration reçue de Flutter pour les sous-titres");
        }
        
        // Extraction Magique (Synchronisée avec le Map Dart)
        isDesktop                  = data.isDesktop;
        platform                   = data.platform;
        currentIndex               = data.currentIndex;
        maxIndex                   = data.maxIndex;
        documentListVersion        = data.listVersion ?? 0;
        // Navigation entre années (texte du jour)
        hasNextYear                = data.hasNextYear ?? false;
        hasPreviousYear            = data.hasPreviousYear ?? false;
        currentYear                = data.currentYear ?? null;
        isDebugMode                = data.isDebugMode;
        isDark                     = data.isDark;
        lightPrimaryColor          = data.lightPrimaryColor;
        darkPrimaryColor           = data.darkPrimaryColor;
        isFullscreenMode           = data.isFullscreenMode;
        splitWindow                = !!data.splitWindow;
        isReadingMode              = data.isReadingMode;
        hideHighlights             = !!data.hideHighlights;
        setStudyButtonFloating(data.studyButtonFloating);
        if (data.bible) NoteUI.setBible(data.bible);
        isBlockingHorizontallyMode = data.isBlockingHorizontallyMode;
        audioPlayerVisible         = data.audioPlayerVisible;
        noteWidgetVisible          = data.noteWidgetVisible;
        wordsSelected              = data.wordsSelected;
        isRtl                      = data.isRtl;
        currentStyleIndex          = data.currentStyleIndex;
        colorIndex                 = data.colorIndex;
        fontSize                   = data.fontSize;
        simplePageKind             = data.pageKind ?? null;
        simpleAudioMarkers         = data.audioMarkers ?? [];

        // Assignations des constantes de hauteur
        TOP_PADDING                = isDesktop ? 0 : data.topPadding;
        BOTTOM_PADDING             = isDesktop ? 0 : data.bottomPadding;
        APPBAR_FIXED_HEIGHT        = isDesktop ? 0 : data.appBarHeight;
        BOTTOMNAVBAR_FIXED_HEIGHT  = isDesktop ? 0 : data.bottomNavBarHeight;
        AUDIO_PLAYER_FIXED_HEIGHT  = data.audioPlayerHeight;
        NOTE_WIDGET_FIXED_HEIGHT   = data.noteWidgetHeight;

        appBarHeight = barsInsetTop(controlsVisible ? 1 : 0);
        bottomNavBarHeight = barsInsetBottom(controlsVisible ? 1 : 0);

        document.body.style.fontSize = `${fontSize}px`;
        document.body.classList.add(isDark ? 'cc-theme--dark' : 'cc-theme--light');
        setThemeCss(data.themeCss);
        document.body.classList.add('jw-new-design'); // design des fenêtres : toujours le nouveau (plus d'option)
        firstDialogDocked = !!data.firstDialogDocked;
        progressiveBars = !isDesktop && !!data.progressiveBars;
        keepSystemBars = !isDesktop && !!data.keepSystemBars;
        document.body.classList.add(isRtl ? 'rtl' : 'ltr');
        applyRtlStyles();
        changeReadingMode(isReadingMode);
        changeHideHighlights(hideHighlights);

        document.body.style.setProperty('--primary-color', isDark ? darkPrimaryColor : lightPrimaryColor);

        // Assets
        bookmarkColors = getBookmarkColors(isDark);

        STYLE = {
            highlight: {
                styleName: 'highlight',
                icon: 'jwi-highlighter',
                classes: [
                    'highlight-gray', 'highlight-yellow', 'highlight-green',
                    'highlight-blue', 'highlight-pink', 'highlight-orange', 'highlight-purple', 'highlight-red', 'highlight-brown'
                ],
                options: colorsList,
                colorIndex: colorIndex
            },
            underline: {
                styleName: 'underline',
                icon: 'jwi-underline-pencil',
                classes: [
                    'underline-gray', 'underline-yellow', 'underline-green',
                    'underline-blue', 'underline-pink', 'underline-orange', 'underline-purple', 'underline-red', 'underline-brown'
                ],
                options: colorsList,
                colorIndex: colorIndex
            },
            text: {
                styleName: 'text',
                icon: 'jwi-color-text',
                classes: [
                    'text-gray', 'text-yellow', 'text-green',
                    'text-blue', 'text-pink', 'text-orange', 'text-purple', 'text-red', 'text-brown'
                ],
                options: colorsList,
                colorIndex: colorIndex
            }
        };

        initSubtitles();
    } 
    catch (e) {
        console.error("Erreur lors de la récupération des configs de sous-titres Flutter:", e);
    }
}

function updateTags(tags) {
    this.tags = tags;
    baseDialogViewState.dirty = true;
    NoteUI.refreshTags();
}

function generateGuid() {
    return ([1e7]+-1e3+-4e3+-8e3+-1e11).replace(/[018]/g, c =>
        (c ^ crypto.getRandomValues(new Uint8Array(1))[0] & 15 >> c / 4).toString(16)
    );
}

function changeTheme(isDarkMode) {
    isDark = isDarkMode;
    document.body.classList.remove('cc-theme--dark', 'cc-theme--light');
    document.body.classList.add(isDarkMode ? 'cc-theme--dark' : 'cc-theme--light');
    document.body.style.setProperty('--primary-color', isDarkMode ? darkPrimaryColor : lightPrimaryColor);

    bookmarkColors = getBookmarkColors(isDarkMode);

    // Recolorier les signets déjà présents dans la page
    document.querySelectorAll('.bookmark-icon[slot]').forEach(el => {
        const color = bookmarkColors[parseInt(el.getAttribute('slot'), 10)];
        if (color) el.style.color = color;
    });

    // Rafraîchir les indicateurs de notes empilées (les couleurs changent selon le thème)
    const articleElement = pageCenter?.querySelector('article');
    if (articleElement) refreshAllStackedIndicators(articleElement);
}

// Fonds et surfaces du thème choisi dans l'application
function setThemeCss(css) {
    let style = document.getElementById('everary-theme');
    if (!style) {
        style = document.createElement('style');
        style.id = 'everary-theme';
        document.head.appendChild(style);
    }
    style.textContent = css || '';
}

// Lecture vocale : paragraphes (versets en Bible) de la page affichée, sans les appels de notes ni de renvois
function getReadingText() {
    if (!pageCenter?.querySelector('article')) return [];
    return Array.from(paragraphsData.entries())
        .filter(([id]) => /^\d+$/.test(String(id)))
        .map(([id, info]) => {
            const text = info.paragraphs.map(node => {
                const copy = node.cloneNode(true);
                copy.querySelectorAll('a.fn, a.b, a.m, sup, textarea, input, .note-indicator, .vl, .cl, .verseNum, .chapterNum')
                    .forEach(el => el.remove());
                return copy.textContent || '';
            }).join(' ').replace(/\s+/g, ' ').trim();
            return { pid: Number(id), text };
        })
        .filter(p => p.text);
}

// Paragraphe en cours de lecture : mis en avant exactement comme avec un audio (les autres sont atténués)
function highlightReading(pid) {
    if (pid < 0) {
        if (pageCenter?.querySelector('article')) restoreOpacity(pageCenter);
        return;
    }
    jumpToBlockId('page-center', pid, pid);
}

function changeStyleAndColorIndex(styleIndex, colorIndex) {
    currentStyleIndex = styleIndex;
    setColorIndex(styleIndex, colorIndex);
}

function changeFullScreenMode(isFullscreen) {
    isFullscreenMode = isFullscreen;
}

// Masque les surlignages / soulignements (CSS body.no-highlights) et empêche d'en créer.
function changeHideHighlights(hide) {
    hideHighlights = !!hide;
    document.body.classList.toggle('no-highlights', hideHighlights);
}

function changeReadingMode(isReading) {
    isReadingMode = isReading;
    if(isReadingMode) {
        document.body.classList.add('reading-mode');
        setAllInputsReadOnly(true);
    }
    else {
        document.body.classList.remove('reading-mode');
        setAllInputsReadOnly(false);
    }
}

function setAllInputsReadOnly(isReadOnly) {
    const inputs = document.querySelectorAll('input, textarea');
    inputs.forEach(input => input.readOnly = isReadOnly);
    NoteUI.setReadOnly(isReadOnly);   // éditeurs riches des notes (contenteditable)
}

function changePreparingMode(isPreparing) {
    isBlockingHorizontallyMode = isPreparing;
}

function updateAudios(audios, index) {
    cachedPages[index].audiosMarkers = audios;
}

function changePrimaryColor(lightColor, darkColor) {
    lightPrimaryColor = lightColor;
    darkPrimaryColor = darkColor;
    document.body.style.setProperty('--primary-color', isDark ? darkPrimaryColor : lightPrimaryColor);
}

// true si l'utilisateur est en train de saisir du texte (clavier ouvert)
function isEditingText() {
    const el = document.activeElement;
    return !!el && (el.tagName === 'INPUT' || el.tagName === 'TEXTAREA' || el.isContentEditable);
}

// Horodatages utilisés pour distinguer une perte de focus VOLONTAIRE (l'utilisateur touche ailleurs)
// d'une perte de focus PROVOQUÉE par le masquage/affichage des barres.
let _barToggleAt = 0;
let _lastUserTapAt = 0;
document.addEventListener('pointerdown', () => { _lastUserTapAt = Date.now(); }, true);

// Écouteur global pour les clics sur les <summary> (toggle des <details>)
// Met à jour la visibilité des notes quand un <details> s'ouvre ou se ferme
document.addEventListener('click', (e) => {
    const summary = e.target.closest('summary');
    if (!summary) return;

    const details = summary.closest('details');
    if (!details) return;

    console.log('[Details] Clic global sur summary détecté');

    // Petit délai pour laisser le temps au navigateur de mettre à jour l'état open
    setTimeout(() => {
        console.log('[Details] Details open:', details.hasAttribute('open'));
        // Mettre à jour les notes dans pageCenter
        if (typeof pageCenter !== 'undefined' && pageCenter) {
            updateNotesVisibilityForDetails(pageCenter);
            repositionAllNotes(pageCenter);
            pageCenter.querySelectorAll('.note-indicator').forEach(ind => updateNoteIndicatorSide(ind));
        }
    }, 100);
}, true);

/**
 * À appeler juste avant de prévenir Flutter que les barres changent d'état.
 * Retourne une fonction à appeler juste après : si le champ en cours de saisie a perdu le focus
 * sans que l'utilisateur ait touché l'écran, le focus et le curseur sont restaurés.
 */
function captureTextFocus() {
    _barToggleAt = Date.now();

    const el = document.activeElement;
    if (!el || (el.tagName !== 'INPUT' && el.tagName !== 'TEXTAREA')) return () => {};

    let start = null, end = null, dir = 'none';
    try { start = el.selectionStart; end = el.selectionEnd; dir = el.selectionDirection || 'none'; } catch (e) {}
    const toggleAt = _barToggleAt;

    return () => {
        [30, 120, 300, 600].forEach(delay => setTimeout(() => {
            if (!el.isConnected || document.activeElement === el) return;
            if (_lastUserTapAt > toggleAt) return; // l'utilisateur a touché ailleurs : on respecte son choix

            el.focus({ preventScroll: true });
            try { if (start !== null) el.setSelectionRange(start, end, dir); } catch (e) {}
        }, delay));
    };
}

// Padding bas d'un contentContainer : si on est en train de saisir dedans, on garde la marge du focus
// (hauteur des barres + espace clavier) au lieu de la remettre à la valeur normale.
function resolveContentPaddingBottom(container, normalPx) {
    if (container && isEditingText() && container.contains(document.activeElement)) {
        return getDynamicBottomPadding(350);
    }
    return normalPx;
}

// Barres système conservées (réglage « Conserver les barres système ») : même app bar / bottom nav masquées,
// la place des barres système (statut / navigation) reste réservée, la page ne passe jamais derrière.
// Espace réservé en haut pour une part `ratio` (0..1) des barres encore visible
function barsInsetTop(ratio) {
    const sys = keepSystemBars ? (TOP_PADDING || 0) : 0;
    return sys + (getDynamicTopPadding() - sys) * ratio;
}
function barsInsetBottom(ratio) {
    const sys = keepSystemBars ? (BOTTOM_PADDING || 0) : 0;
    return sys + (getDynamicBottomPadding() - sys) * ratio;
}

function getDynamicTopPadding(additionalPadding = 0) {
    return TOP_PADDING + APPBAR_FIXED_HEIGHT + additionalPadding;
}

function getDynamicBottomPadding(additionalPadding = 0) {
    const bottomNavBar = isDesktop && window.innerWidth > SIDEBAR_BREAKPOINT ? 0 : BOTTOMNAVBAR_FIXED_HEIGHT;
    return BOTTOM_PADDING + bottomNavBar + (audioPlayerVisible ? AUDIO_PLAYER_FIXED_HEIGHT : 0) + (noteWidgetVisible ? NOTE_WIDGET_FIXED_HEIGHT : 0) + additionalPadding;
}

// Les fenêtres ancrées en bas (dialogs, notes) et la barre latérale se recalent quand le lecteur audio ou le widget de
// note apparaît / disparaît : sinon elles restent à l'ancienne hauteur (trou ou chevauchement).
function refreshBottomDockedWindows() {
    try {
        updateSidebarTopAndBottomPosition();
        dialogWindowsHistory.forEach(win => win.followBarsProgress?.());
    } catch (e) { /* page pas encore prête */ }
}

function toggleAudioPlayer(visible) {
    audioPlayerVisible = visible;
    floatingButton.style.bottom = `${getDynamicBottomPadding(15)}px`;
    refreshBottomDockedWindows();

    const curr = cachedPages[currentIndex];
    const prev = cachedPages[currentIndex - 1];
    const next = cachedPages[currentIndex + 1];

    const articleCenter = pageCenter.querySelector('#article-center');
    const articleLeft = pageLeft.querySelector('#article-left');
    const articleRight = pageRight.querySelector('#article-right');

    adjustArticle(articleCenter, curr.link, curr.linkTitle);
    adjustArticle(articleLeft, prev.link, prev.linkTitle);
    adjustArticle(articleRight, next.link, next.linkTitle);
}

function hideKeyboard() {
    const activeEl = document.activeElement;

    // 1. Vérifie si le clavier est potentiellement ouvert (focus sur un champ)
    const isInput = activeEl && (
        activeEl.tagName === 'INPUT' || 
        activeEl.tagName === 'TEXTAREA' || 
        activeEl.isContentEditable
    );

    if (isInput) {
        // --- LOGIQUE FERMETURE CLAVIER ---
        activeEl.blur();

        // Astuce de l'input invisible pour forcer la fermeture sur mobile
        const tempField = document.createElement('input');
        tempField.setAttribute('type', 'text');
        tempField.setAttribute('style', 'position:fixed; top:' + window.scrollY + 'px; opacity:0;');
        
        document.body.appendChild(tempField);
        tempField.focus();

        setTimeout(function() {
            tempField.blur();
            document.body.removeChild(tempField);
        }, 10);
    }

    // 2. DANS TOUS LES CAS : On efface la sélection visuelle (le surlignage bleu)
    clearTextSelection();
}

function selectAll() {
    const activeEl = document.activeElement;

    // Si l'utilisateur est dans un champ de saisie, on utilise la méthode native
    if (activeEl && (activeEl.tagName === 'INPUT' || activeEl.tagName === 'TEXTAREA')) {
        activeEl.select();
        return;
    }

    const selection = window.getSelection();

    // Trouver le verset ou paragraphe contenant la sélection actuelle
    // Bible : .v[id], autres documents : [data-pid]
    let paragraph = null;
    if (selection.rangeCount > 0) {
        const range = selection.getRangeAt(0);
        const container = range.commonAncestorContainer;
        const el = container.nodeType === Node.TEXT_NODE ? container.parentElement : container;
        paragraph = el?.closest('.v[id]') || el?.closest('[data-pid]');
    }

    // Si on a un paragraphe, vérifier s'il est déjà entièrement sélectionné
    if (paragraph) {
        const paragraphText = paragraph.textContent || '';
        const selectedText = selection.toString();

        // Si le paragraphe n'est pas entièrement sélectionné, le sélectionner
        // On compare les textes normalisés (sans espaces multiples ni retours à la ligne)
        const normalizedParagraph = paragraphText.replace(/\s+/g, ' ').trim();
        const normalizedSelection = selectedText.replace(/\s+/g, ' ').trim();

        if (normalizedSelection !== normalizedParagraph) {
            // Sélectionner tout le paragraphe/verset
            const newRange = document.createRange();
            newRange.selectNodeContents(paragraph);
            selection.removeAllRanges();
            selection.addRange(newRange);
            return;
        }
    }

    // Sinon (pas de paragraphe ou déjà entièrement sélectionné), sélectionner tout le document
    const range = document.createRange();
    range.selectNodeContents(document.body);
    selection.removeAllRanges();
    selection.addRange(range);
}

function trimText() {
    const selection = window.getSelection();
    if (!selection.rangeCount) return;

    const range = selection.getRangeAt(0);
    const selectedText = selection.toString();
    
    // On nettoie le texte (enlève les espaces/retours à la ligne au début et à la fin)
    const trimmedText = selectedText.trim();

    // Si on est dans un champ éditable (input, textarea, contenteditable)
    const activeEl = document.activeElement;
    if (activeEl && (activeEl.tagName === 'INPUT' || activeEl.tagName === 'TEXTAREA')) {
        const start = activeEl.selectionStart;
        const end = activeEl.selectionEnd;
        const fullText = activeEl.value;
        
        // Remplace la sélection par le texte "trimmé"
        activeEl.value = fullText.substring(0, start) + trimmedText + fullText.substring(end);
        
        // Repositionne le curseur
        activeEl.setSelectionRange(start, start + trimmedText.length);
    } 
    // Si c'est du texte HTML classique (contentEditable="true")
    else if (range.commonAncestorContainer.parentElement.isContentEditable || document.designMode === 'on') {
        range.deleteContents();
        range.insertNode(document.createTextNode(trimmedText));
    }
    
    // Note : Si le texte n'est pas éditable, le trim ne fera rien visuellement 
    // sur la page, mais tu as déjà le texte propre dans ton Clipboard côté Flutter.
}

function clearTextSelection() {
    if (window.getSelection) {
        // Méthode moderne pour la plupart des navigateurs
        const selection = window.getSelection();
        if (selection) {
            selection.removeAllRanges();
        }
    } else if (document.selection) {
        // Compatibilité pour les versions très anciennes d'Internet Explorer
        document.selection.empty();
    }
}

function toggleNoteWidget(visible) {
    noteWidgetVisible = visible;
    floatingButton.style.bottom = `${getDynamicBottomPadding(15)}px`;
    refreshBottomDockedWindows();

    const curr = cachedPages[currentIndex];
    const prev = cachedPages[currentIndex - 1];
    const next = cachedPages[currentIndex + 1];

    const articleCenter = pageCenter.querySelector('#article-center');
    const articleLeft = pageLeft.querySelector('#article-left');
    const articleRight = pageRight.querySelector('#article-right');

    adjustArticle(articleCenter, curr.link, curr.linkTitle);
    adjustArticle(articleLeft, prev.link, prev.linkTitle);
    adjustArticle(articleRight, next.link, next.linkTitle);
}

function translateText(translatedHtml, className) {
    pageCenter.innerHTML = `<article id="article-center" class="${className}">${translatedHtml}</article>`;
    const article = pageCenter.querySelector("#article-center");
    adjustArticle(article, cachedPages[currentIndex].link, cachedPages[currentIndex].linkTitle);
    addVideoCover(article);
    wrapWordsWithSpan(article, isBible());
    setupDetailsToggleListeners(pageCenter);
    paragraphsData = fetchAllParagraphsOfTheArticle(article);
}

async function fetchPage(index, needHtml = false) {
    const cached = cachedPages[index];

    // Page SVG : Dart n'a pas encore envoyé le HTML (htmlPending). On ne le
    // demande que si on doit vraiment afficher le texte.
    if (cached && !(needHtml && cached.htmlPending)) return cached;

    const epoch = documentListEpoch;
    const page = await window.webview_plus.callHandler('getPage', index, needHtml, documentListVersion);

    // Si la publication a été supprimée, faire le cleanup et recalculer l'index
    if (page.needsCleanup) {
        console.log('[DailyText] Publication supprimée détectée, nettoyage...');
        const state = await window.webview_plus.callHandler('cleanupAndGetState');

        // Mettre à jour l'état global
        cachedPages = {};
        maxIndex = state.newMaxIndex;
        currentIndex = state.newCurrentIndex;
        hasNextYear = state.hasNextYear;
        hasPreviousYear = state.hasPreviousYear;

        // Recharger la page avec le nouvel index
        return await window.webview_plus.callHandler('getPage', currentIndex, needHtml);
    }

    if (cached && cached.audiosMarkers && !(page.audiosMarkers && page.audiosMarkers.length)) {
        page.audiosMarkers = cached.audiosMarkers;
    }
    // La liste des documents a été réordonnée pendant la requête : cette page est rangée sous une position
    // périmée, on ne la met PAS en cache (sinon « suivant puis retour » afficherait un autre document).
    if (documentListEpoch === epoch) cachedPages[index] = page;
    return page;
}

function buildSvgSrc(path) {
    if (path.startsWith('http') || path.startsWith('app-assets://')) {
        return encodeURI(path);
    }

    // 1. Normalisation du chemin : remplace tous les '\\' par des '/' pour Windows
    const normalizedPath = path.replace(/\\/g, '/');

    // 2. Protocole adapté (3 slashes pour macOS ET pour Windows/Linux avec lettre de lecteur)
    const protocol = platform === 'macos' ? 'app-assets:///' : 'file:///';

    // 3. Nettoyage du premier slash si présent pour éviter les conflits
    const cleanPath = normalizedPath.startsWith('/') ? normalizedPath.substring(1) : normalizedPath;

    return encodeURI(protocol + cleanPath);
}

/**
 * Affiche les SVG d'une page. Retourne une Promise résolue quand les images sont décodées.
 *  - highPriority = true  (page centrale) : chargement immédiat, décodage asynchrone, priorité haute.
 *  - highPriority = false (pages voisines): on attend que la page centrale soit prête, puis on charge
 *    pendant un moment d'inactivité => les voisins ne ralentissent plus la page visible.
 */
function whenImageReady(img) {
    const loaded = (img.complete && img.naturalWidth > 0)
        ? Promise.resolve()
        : new Promise(resolve => {
            img.addEventListener('load', resolve, { once: true });
            img.addEventListener('error', resolve, { once: true });
        });
    return loaded.then(() => (img.decode ? img.decode() : null)).catch(() => {});
}

function loadImageSvg(pageElement, svgPaths, options = {}) {
    const highPriority = options.highPriority !== false;

    const existingContainer = pageElement.querySelector('.svg-wrapper-container');
    if (existingContainer) {
        existingContainer.remove();
    }

    pageElement.innerHTML = '';

    const svgContainer = document.createElement('div');
    svgContainer.className = 'svg-wrapper-container';
    svgContainer.style.padding = `${getDynamicTopPadding(5)}px 5px ${getDynamicBottomPadding(5)}px 5px`;

    // Wrapper de contenu pour le zoom
    const innerBox = document.createElement('div');
    innerBox.className = 'zoomable-content';
    innerBox.dataset.scale = '1';
    innerBox.dataset.translateX = '0';
    innerBox.dataset.translateY = '0';
    if (!(skipPageFade && highPriority)) innerBox.classList.add('is-loading'); // masqué tant que les images ne sont pas décodées

    const pathsArray = typeof svgPaths === 'string' ? svgPaths.split(',') : svgPaths;
    const images = [];

    pathsArray.forEach(path => {
        if (path.trim() === "") return;

        const svgImage = document.createElement('img');
        svgImage.className = 'publication-extract-cover is-image';
        svgImage.decoding = 'async';

        if (highPriority) {
            svgImage.loading = 'eager';
            svgImage.fetchPriority = 'high';
            svgImage.src = buildSvgSrc(path);
        } else {
            svgImage.fetchPriority = 'low';
            svgImage.dataset.pendingSrc = buildSvgSrc(path);
        }

        innerBox.appendChild(svgImage);
        images.push(svgImage);
    });

    svgContainer.appendChild(innerBox);
    pageElement.appendChild(svgContainer);

    // Images prêtes (chargées + décodées) => on révèle la page. Pour les voisins (chargement différé),
    // l'attente ne démarre vraiment qu'une fois le src posé.
    const allReady = Promise.all(images.map(whenImageReady)).then(() => {
        requestAnimationFrame(() => innerBox.classList.remove('is-loading'));
    });

    if (highPriority) {
        return allReady;
    }

    return svgCenterReady.then(() => new Promise(resolve => {
        const start = () => {
            images.forEach(img => {
                if (img.dataset.pendingSrc) {
                    img.src = img.dataset.pendingSrc;
                    delete img.dataset.pendingSrc;
                }
            });
            resolve();
        };
        if (window.requestIdleCallback) {
            requestIdleCallback(start, { timeout: 800 });
        } else {
            setTimeout(start, 50);
        }
    }));
}

async function switchImageMode(mode) {
    presentationOverride = mode; // 'image' | 'text'
    const curr = cachedPages[currentIndex];
    const prev = cachedPages[currentIndex - 1];
    const next = cachedPages[currentIndex + 1];

    async function renderPage(page, item, position, index) {
        if (!item) return; // Sécurité si la page n'existe pas

        if (shouldShowImage(item)) {
            page.innerHTML = "";
            if (position === 'center') enterImagePageUi(); // (les pages voisines ne touchent plus à l'UI)
            const svgReady = loadImageSvg(page, item.svgs, { highPriority: position === 'center' }); // item.svgs peut être [path1, path2]
            if (position === 'center') svgCenterReady = svgReady;
        }
        else {
            // Le HTML d'une page SVG n'est calculé par Dart qu'à la demande
            if (item.htmlPending) {
                item = await fetchPage(index, true);
            }

            page.innerHTML = `<article id="article-${position}" class="${item.className}">${item.html}</article>`;
            const article = page.querySelector('#article-' + position);
            adjustArticle(article, item.link, item.linkTitle);
            if (position === 'center') article.classList.add('page-fade-in');
            addVideoCover(article);

            if(position === "center") {
                isCenterImagePage = false;
                if(window.innerWidth > SIDEBAR_BREAKPOINT) {
                    showBaseDialog();
                    setSidebarPanelVisibility(true);
                }

                showFloatingButton();
                wrapWordsWithSpan(article, isBible());
                paragraphsData = fetchAllParagraphsOfTheArticle(article);
                prefetchBaseDialogInfo(index);
                await loadUserdata(index);

                // Configurer les écouteurs <details> APRÈS l'ajout des notes
                setupDetailsToggleListeners(pageCenter);

                updateNotesInBaseDialog();
            }
        }
    }

    // On réinitialise l'affichage pour les 3 conteneurs
    await renderPage(pageCenter, curr, "center", currentIndex);
    renderPage(pageLeft, prev, "left", currentIndex - 1);
    renderPage(pageRight, next, "right", currentIndex + 1);

    // Reset visuel du container
    container.style.transition = "none";
    container.style.transform = `translateX(${currentTranslate}%)`;
    void container.offsetWidth;
    container.style.transition = "transform 0.15s ease-in-out";
    syncPresentationButton();
}

// Gestion de l'affichage des furigana (Prononciation)
function switchPronunciationGuideMode(mode) {
    const article = pageCenter.querySelector('#article-center');
    const articleLeft = pageLeft.querySelector('#article-left');
    const articleRight = pageRight.querySelector('#article-right');

    [article, articleLeft, articleRight].forEach(el => {
        if (!el) return; // ignore si l'élément n'existe pas
        if (mode) {
            el.classList.add("showRuby");
        } else {
            el.classList.remove("showRuby");
        }
    });

    for (let i = 0; i < cachedPages.length; i++) {
        let classes = cachedPages[i].className.split(' ').filter(c => c !== 'showRuby');
        if (mode) {
            // Ajoute showRuby uniquement si elle n'existe pas déjà
            classes.push('showRuby');
        }
        // Si mode === false, showRuby a déjà été retiré par filter
        cachedPages[i].className = classes.join(' ');
    }
}

function adjustArticle(article, link, linkTitle = null) {
    let isPageArticle = article.id === 'article-center' || article.id === 'article-left' || article.id === 'article-right';
    const appbarHeight = isPageArticle ? getDynamicTopPadding() : 0;
    const dynamicPadding = isPageArticle ? getDynamicBottomPadding(30) : 0;
    const header = article.querySelector('header');
    const firstImage = article.querySelector('div#f1.north_center');
    // Par défaut, on ajoute 20px de marge en plus de la hauteur de l'appbar
    let paddingTop = `${appbarHeight + 20}px`;

    const isHeroImage = (
        // Condition 1 : Classe spécifique ET présente dans le header
        (firstImage?.classList.contains('north_center') && header?.contains(firstImage)) ||

        // Condition 2 : Est le premier enfant de l'article
        (article?.firstElementChild === firstImage) ||

        // Condition 3 : Est physiquement placé avant le header dans le DOM
        (firstImage && header && firstImage.compareDocumentPosition(header) & Node.DOCUMENT_POSITION_FOLLOWING)
    );

    // Si la première image se trouve DANS le header, on enlève les 20px
    if (isHeroImage) {
        paddingTop = `${appbarHeight}px`;
    }

    const hasLink = article.querySelector('a.publication-link');
    // Les pages du document ont leur bas de page, qui nomme déjà la publication
    if (link !== '' && !hasLink && !isPageArticle) {
        // Création du lien
        const linkElement = document.createElement('a');
        linkElement.className = 'publication-link';
        linkElement.href = link;
        // Utiliser le titre spécifique s'il est fourni (ex: changement d'année dans le texte du jour)
        linkElement.textContent = linkTitle || PUBLICATION_SHORT_TITLE;

        // Style du lien en bleu
        linkElement.style.fontSize = '1.3em';
        linkElement.style.marginTop = '10px'; // un petit espace au dessus du lien

        // Insérer le lien juste après l'article
        article.insertAdjacentElement('beforeend', linkElement);
    }

    // Avec un lien de publication (texte du jour) la marge du haut est TOUJOURS `appbarHeight`, sans les +20px.
    // Avant, seul le 1er passage (lien créé) l'appliquait ; les passages suivants (lien déjà présent : redimensionnement,
    // apparition du widget de note…) remettaient +20px et le texte descendait de 20px. La page document n'a pas de lien :
    // elle garde son comportement (+20px).
    article.style.paddingTop = (link !== '' || hasLink) ? `${appbarHeight}px` : paddingTop;
    article.style.paddingBottom = `${dynamicPadding}px`;

    transformFlipbookHtml(article);
}

// ── Extraits de publications : même traitement que pageCenter pour l'image d'en-tête ─────────────────
// Image d'en-tête (div#f1.north_center) d'un extrait : le contenu est enveloppé dans .extract-publication,
// donc on la cherche dans tout l'article, tant qu'elle précède le premier paragraphe.
function hasHeroImageForDialog(root) {
    const hero = root.querySelector('div#f1.north_center, div.north_center');
    if (!hero || !hero.querySelector('img')) return null;
    const firstPara = root.querySelector('[data-pid], p');
    if (firstPara && !(hero.compareDocumentPosition(firstPara) & Node.DOCUMENT_POSITION_FOLLOWING)) return null;
    return hero;
}

// Marge du haut d'un extrait : collée à l'image d'en-tête, ou 20px de texte seul
function fitDialogArticleTop(root, hasHero) {
    root.style.paddingTop = hasHero ? '0px' : '20px';
}

function prepareExtractArticle(articleWrapper, publicationPath) {
    adjustArticle(articleWrapper, '');
    addVideoCover(articleWrapper, publicationPath);

    const hero = hasHeroImageForDialog(articleWrapper);
    fitDialogArticleTop(articleWrapper, !!hero);
    if (!hero) return;

    // Image indisponible : plus aucun espace vide, la marge du haut redevient celle d'un article sans image
    const dropHero = () => {
        if (!hero.isConnected) return;
        hero.remove();
        fitDialogArticleTop(articleWrapper, !!hasHeroImageForDialog(articleWrapper));
    };
    const imgs = Array.from(hero.querySelectorAll('img'));
    imgs.forEach(img => {
        if (img.complete && img.naturalWidth === 0 && img.getAttribute('src')) dropHero();
        else img.addEventListener('error', dropHero, { once: true });
    });
}

function transformFlipbookHtml(articleElement) {
    // Sélectionner tous les conteneurs flipbook dans l’article
    const flipbookDivs = articleElement.querySelectorAll('div.gen-flipbook.pm-flipbook-gallery');

    flipbookDivs.forEach(div => {
        const figure = div.querySelector('figure.gen-flipbook.pm-flipbook-gallery');
        if (!figure) return;

        // Ajouter les classes supplémentaires au figure
        figure.classList.add(
            'cc-flipbookGallery--initialized',
            'cc-flipbookGallery',
            'cc-flipbookGallery--js'
        );

        figure.setAttribute('data-has-client-components', 'true');

        // Récupérer toutes les images existantes
        const imgs = Array.from(figure.querySelectorAll('img.gen-flipbook'));
        if (imgs.length === 0) return;

        const figcaption = figure.querySelector('figcaption');

        // Construire le markup slick dynamique
        const slickSlides = imgs.map((img, index) => {
            const src = img.getAttribute('src');
            const alt = img.getAttribute('alt') || '';
            const width = img.getAttribute('width') || '';
            const height = img.getAttribute('height') || '';

            // *** MODIFICATION ICI : Suppression des styles de position et d'opacité dans le markup initial ***
            return `
            <div class="slick-slide cc-flipbookGallery-slide ${index === 0 ? 'slick-current slick-active' : ''}"
                 data-slick-index="${index}"
                 aria-hidden="${index === 0 ? 'false' : 'true'}"
                 role="tabpanel"
                 id="slick-slide0${index}"
                 aria-describedby="slick-slide-control0${index}"
                 style="display: ${index === 0 ? 'block' : 'none'}; transition: opacity 800ms;">
              <div>
                <img class="gen-flipbook" src="${src}" alt="${alt}" width="${width}" height="${height}" style="width: 100%; display: inline-block;">
              </div>
            </div>`;
        }).join('');

        // Structure complète slick
        const slickHTML = `
        <div class="slick-initialized slick-slider slick-dotted">
            <div class="cc-flipbookGallery-navigation-previous slick-arrow" style="cursor:pointer;">
            <svg class="svg-inline--fa jwf-jw-icons-all jwi-chevron-left" focusable="false" aria-hidden="true" data-prefix="" data-icon="chevron-left" role="img" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="currentColor" d="M15.5 19a.493.493 0 01-.315-.112l-8-6.5a.5.5 0 010-.776l8-6.5a.5.5 0 11.63.776L8.293 12l7.522 6.112A.5.5 0 0115.5 19z"></path></svg>
            </div>
            <div class="slick-list draggable">
            <div class="slick-track" style="opacity: 1; width: 100%;">
                ${slickSlides}
            </div>
            </div>
            <div class="cc-flipbookGallery-navigation-next slick-arrow" style="cursor:pointer;">
            <svg class="svg-inline--fa jwi-chevron-right fa-w-16" focusable="false" aria-hidden="true" data-prefix="jwf-jw-icons-all" data-icon="chevron-right" role="img" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><path fill="currentColor" d="M8.5 19a.5.5 0 01-.39-.18.52.52 0 01.07-.71L15.71 12 8.18 5.89a.5.5 0 01.64-.78l8 6.5a.51.51 0 010 .78l-8 6.5a.56.56 0 01-.32.11z"></path></svg>
            </div>
            <ul class="cc-flipbookGallery-navigation-dots" role="tablist">
            ${imgs.map((_, i) => `
                <li class="${i === 0 ? 'slick-active' : ''}" role="presentation">
                <button type="button" role="tab" id="slick-slide-control0${i}" aria-controls="slick-slide0${i}" aria-label="${i + 1} of ${imgs.length}" tabindex="${i === 0 ? 0 : -1}" ${i === 0 ? 'aria-selected="true"' : ''}>${i + 1}</button>
                </li>`).join('')}
            </ul>
        </div>
        ${figcaption ? figcaption.outerHTML : ''}
        `;

        // Remplacer le contenu du figure par la structure complète
        figure.innerHTML = slickHTML;

        // === AJOUT LOGIQUE DE NAVIGATION ===
        const slides = Array.from(figure.querySelectorAll('.slick-slide'));
        const dots = Array.from(figure.querySelectorAll('.cc-flipbookGallery-navigation-dots button'));
        const prevBtn = figure.querySelector('.cc-flipbookGallery-navigation-previous');
        const nextBtn = figure.querySelector('.cc-flipbookGallery-navigation-next');

        let currentIndex = 0;

        function updateSlides() {
            slides.forEach((slide, i) => {
                const isActive = i === currentIndex;

                slide.classList.toggle('slick-current', isActive);
                slide.classList.toggle('slick-active', isActive);

                // *** MODIFICATION CRUCIALE ICI : Gestion du display pour la superposition ***
                // L'image active est affichée ('block'), les autres sont cachées ('none').
                slide.style.display = isActive ? 'block' : 'none';

                // Mise à jour de l'accessibilité
                slide.setAttribute('aria-hidden', !isActive);
            });

            dots.forEach((btn, i) => {
                const li = btn.parentElement;
                li.classList.toggle('slick-active', i === currentIndex);
                btn.setAttribute('aria-selected', i === currentIndex);
                btn.tabIndex = i === currentIndex ? 0 : -1;
            });
        }

        prevBtn.addEventListener('click', () => {
            currentIndex = (currentIndex - 1 + slides.length) % slides.length;
            updateSlides();
        });

        nextBtn.addEventListener('click', () => {
            currentIndex = (currentIndex + 1) % slides.length;
            updateSlides();
        });

        dots.forEach((btn, i) => {
            btn.addEventListener('click', () => {
                currentIndex = i;
                updateSlides();
            });
        });

        // Initialiser la première vue (au cas où le style initial ait été ignoré)
        updateSlides();
    });
}

function addVideoCover(article, publicationPath) {
    publicationPath = publicationPath == null ? PUBLICATION_PATH : publicationPath;
    // Gestion des vidéos <video data-video>
    const videoElements = article.querySelectorAll("video[data-video]");
    videoElements.forEach(videoElement => {  
        const imageName = videoElement.getAttribute("data-image");
        if (imageName) {
            const imagePath = `${publicationPath}/${imageName}`;
            const imgElement = document.createElement("img");
            imgElement.src = imagePath;
            imgElement.style.width = "100%";
            imgElement.style.height = "auto";
            imgElement.classList.add("video-cover");

            const container = document.createElement("div");
            container.style.position = "relative";
            container.style.width = "100%";
            container.style.height = "auto";
            container.appendChild(imgElement);

            const playButton = document.createElement("div");
            playButton.classList.add("jwf-jw-icons-all", "jwi-play");
            playButton.style = `
                position: absolute;
                bottom: 10px;
                left: 10px;
                width: 40px;
                height: 40px;
                background-color: rgba(0, 0, 0, 0.7);
                display: flex;
                align-items: center;
                justify-content: center;
                font-size: 24px;
                color: white;
            `;
            container.appendChild(playButton);

            // Nécessaire à l'appui long (menu « Télécharger la vidéo »)
            container.setAttribute("data-video", videoElement.getAttribute("data-video"));

            container.addEventListener("click", event => {
                openVideoReference(article, videoElement.getAttribute("data-video"), imgElement.src, container, event.target === playButton);
            });

            videoElement.parentNode.replaceChild(container, videoElement);
        }
    });

    // Gestion des liens <a data-video>
    const videoLinks = article.querySelectorAll("a[data-video]");
    videoLinks.forEach(link => {
        // 1. On cherche l'image à l'intérieur du lien
        const img = link.querySelector("img");
        if (img) {
            // 2. On ajoute la classe "video-cover" à l'image
            img.classList.add("video-cover");
            // Vignette d'une page jw.org : bouton lecture, comme sur les couvertures de WOL
            if (link.parentElement?.classList.contains('jwVideoCovers')) {
                const play = document.createElement("div");
                play.classList.add("jwf-jw-icons-all", "jwi-play");
                play.style = "position:absolute;bottom:10px;left:10px;width:40px;height:40px;display:flex;align-items:center;justify-content:center;font-size:24px;color:white;background-color:rgba(0,0,0,0.7)";
                link.style.cssText = "display:block;position:relative;margin-bottom:16px";
                link.appendChild(play);
            }
        }

        // Le reste du code pour le clic reste identique
        link.addEventListener("click", event => {
            event.preventDefault();
            // Le ▶ est dessiné en bas à gauche de la vignette : le toucher lance la lecture
            const r = img?.getBoundingClientRect();
            const onPlayBadge = !!r && event.clientX >= r.left && event.clientX - r.left <= 56
                && event.clientY <= r.bottom && r.bottom - event.clientY <= 56;
            openVideoReference(article, link.getAttribute("data-video"), img?.src, link,
                onPlayBadge || !!event.target.classList?.contains('jwi-play'));
        });
    });

    // Gestion des vidéos WOL <video data-json-src="/wol/vidlink/...">
    // Ces vidéos n'ont pas d'image locale, on récupère l'image de couverture depuis l'API
    const wolVideoElements = article.querySelectorAll("video[data-json-src]");
    wolVideoElements.forEach(async videoElement => {
        const jsonSrc = videoElement.getAttribute("data-json-src");
        if (!jsonSrc || !jsonSrc.includes('/vidlink/')) return;

        try {
            // Appel au handler Dart pour récupérer l'image de couverture
            const metadata = await window.webview_plus.callHandler('fetchVideoCover', jsonSrc);
            if (!metadata || !metadata.dataVideo) return;

            const container = document.createElement("div");
            container.style.position = "relative";
            container.style.width = "100%";
            container.style.height = "auto";
            container.setAttribute("data-video", metadata.dataVideo);

            // Image de couverture (si disponible)
            if (metadata.imageUrl) {
                const imgElement = document.createElement("img");
                imgElement.src = metadata.imageUrl;
                imgElement.style.width = "100%";
                imgElement.style.height = "auto";
                imgElement.classList.add("video-cover");
                container.appendChild(imgElement);
            }

            // Bouton play
            const playButton = document.createElement("div");
            playButton.classList.add("jwf-jw-icons-all", "jwi-play");
            playButton.style = `
                position: absolute;
                bottom: 10px;
                left: 10px;
                width: 40px;
                height: 40px;
                background-color: rgba(0, 0, 0, 0.7);
                display: flex;
                align-items: center;
                justify-content: center;
                font-size: 24px;
                color: white;
            `;
            container.appendChild(playButton);

            container.addEventListener("click", event => {
                openVideoReference(article, metadata.dataVideo, metadata.imageUrl, container, event.target === playButton);
            });

            videoElement.parentNode.replaceChild(container, videoElement);
        } catch (e) {
            console.warn('Erreur lors de la récupération de la couverture vidéo WOL:', e);
        }
    });
}

// ─── Vidéo dans le volet « Référence », comme JW Library ────────────────────
// La vignette ouvre l'aperçu dans le volet ; le bouton ▶ lance la lecture tout de suite.
function openVideoReference(article, link, poster, sourceElement, autoplay) {
    // Lien texte : on reprend l'image de la vignette de la même vidéo dans la page
    poster = poster || article.querySelector(`[data-video="${CSS.escape(link)}"] img`)?.src;
    let promise = null;
    const fetchData = () => promise || (promise = window.webview_plus.callHandler('fetchVideoReference', link)
        .then(data => {
            // Pas de source lisible ici : le lecteur de l'application prend le relais
            if (!data) window.webview_plus.callHandler('onVideoClick', link);
            return data;
        }));

    showDialogLoadingDeferred({
        title: t('reference', 'Référence'),
        type: 'publication',
        article: article,
        href: link,
        linkRect: sourceElement.getBoundingClientRect(),
        fetchData: fetchData,
        buildOptions: data => ({
            title: t('reference', 'Référence'),
            type: 'publication',
            article: article,
            href: link,
            linkRect: sourceElement.getBoundingClientRect(),
            contentRenderer: container => {
                const media = createReferenceVideo(link, data, poster);
                container.appendChild(media);
                // Le volet se redessine en s'ouvrant : on attend qu'il soit posé avant de lancer la lecture
                if (autoplay) setTimeout(() => {
                    if (autoplay && media.isConnected && media.offsetParent) {
                        autoplay = false;
                        media.querySelector('video').play().catch(e => console.warn('Lecture automatique refusée', e));
                    }
                }, 700);
            }
        })
    });
}

function formatVideoTime(seconds) {
    const s = Math.max(0, Math.floor(seconds || 0));
    return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, '0')}`;
}

function createReferenceVideo(link, data, poster) {
    const el = (tag, className) => {
        const node = document.createElement(tag);
        if (className) node.className = className;
        return node;
    };
    const root = el('div', 'ref-media');

    const header = el('div', 'ref-media-header');
    if (poster) {
        const thumb = el('img');
        thumb.src = poster;
        header.appendChild(thumb);
    }
    const title = el('span');
    title.textContent = data.title || '';
    header.appendChild(title);
    header.addEventListener('click', () => {
        video.pause();
        window.webview_plus.callHandler('onVideoClick', link);
    });

    const stage = el('div', 'ref-media-stage');
    const video = el('video', 'ref-video');
    video.src = data.url;
    video.preload = 'metadata';
    video.playsInline = true;
    if (poster) video.poster = poster;

    const bigPlay = el('div', 'ref-media-bigplay jwf-jw-icons-all jwi-play');
    const pip = el('button', 'ref-media-pip jwf-jw-icons-all jwi-screen-square-bottom-right');
    const controls = el('div', 'ref-media-controls');
    const range = el('input', 'ref-media-range');
    range.type = 'range';
    range.min = 0;
    range.max = 1000;
    range.value = 0;
    const time = el('div', 'ref-media-time');
    const row = el('div', 'ref-media-row');

    const button = (icon, action) => {
        const b = el('button', icon ? `jwf-jw-icons-all ${icon}` : '');
        b.type = 'button';
        b.addEventListener('click', event => {
            event.stopPropagation();
            action(b);
        });
        row.appendChild(b);
        return b;
    };
    const toggle = () => video.paused ? video.play() : video.pause();
    const playButton = button('jwi-play', toggle);
    button('jwi-arrow-circular-left-5', () => video.currentTime = Math.max(0, video.currentTime - 5));
    button('jwi-arrow-circular-right-15', () => video.currentTime = Math.min(video.duration || 0, video.currentTime + 15));
    const speaker = muted => '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5">' +
        '<path d="M4 9h4l5-4v14l-5-4H4z"/>' +
        (muted ? '<path d="M17 9l5 6M22 9l-5 6"/>' : '<path d="M16.5 9a4.5 4.5 0 010 6M19 6.5a8 8 0 010 11"/>') + '</svg>';
    button('', b => {
        video.muted = !video.muted;
        b.innerHTML = speaker(video.muted);
    }).innerHTML = speaker(false);
    row.appendChild(el('span', 'ref-media-spacer'));
    // Plein écran : lecteur de l'application (sous-titres, résolutions, reprise)
    button('jwi-arrows-outward', () => {
        video.pause();
        window.webview_plus.callHandler('onVideoClick', link);
    });
    // Réglages : vitesse de lecture
    const speeds = [1, 1.25, 1.5, 2, 0.75];
    button('jwi-gear', b => {
        video.playbackRate = speeds[(speeds.indexOf(video.playbackRate) + 1) % speeds.length];
        b.title = `${video.playbackRate}×`;
        time.dataset.speed = video.playbackRate === 1 ? '' : ` · ${video.playbackRate}×`;
        refresh();
    });

    function refresh() {
        time.textContent = `${formatVideoTime(video.currentTime)} / ${formatVideoTime(video.duration)}${time.dataset.speed || ''}`;
        if (video.duration) range.value = Math.round(video.currentTime / video.duration * 1000);
        range.style.setProperty('--played', `${range.value / 10}%`);
    }

    video.addEventListener('play', () => {
        stage.classList.add('is-started');
        playButton.className = 'jwf-jw-icons-all jwi-pause';
    });
    video.addEventListener('pause', () => playButton.className = 'jwf-jw-icons-all jwi-play');
    video.addEventListener('timeupdate', refresh);
    video.addEventListener('loadedmetadata', refresh);
    video.addEventListener('click', toggle);
    bigPlay.addEventListener('click', toggle);
    range.addEventListener('input', () => {
        if (video.duration) video.currentTime = range.value / 1000 * video.duration;
    });
    pip.addEventListener('click', () => video.requestPictureInPicture?.().catch(() => {}));
    if (!document.pictureInPictureEnabled) pip.style.display = 'none';

    // Volet fermé ou masqué : la vidéo s'arrête
    let seen = false;
    new IntersectionObserver(entries => {
        const visible = entries[entries.length - 1].isIntersecting;
        if (visible) seen = true;
        else if (seen && document.pictureInPictureElement !== video) video.pause();
    }).observe(stage);

    controls.append(range, time, row);
    stage.append(video, bigPlay, pip, controls);
    root.append(header, stage);
    return root;
}

// ============= OPTIMISATIONS PRINCIPALES =============

// parNum n'est volontairement pas ici : il n'est ignoré que lorsqu'il est dans une balise <sup> (voir processTextNodes)
// ─── Découpage en mots, numéroté comme dans JW Library ─────────────────────
// Les surlignages sont enregistrés par numéro de mot et de signe : les deux applications doivent compter pareil.
// On coupe aux espaces, on détache la ponctuation aux deux bouts du groupe, puis quelques signes partout ; tout le reste
// (voyelles arabes ou hindi, « jw.org », « 1,5 », « 3€ ») reste collé. Le « : » ne coupe pas dans un renvoi.
const TOKEN_SPACES = /((?:(?!\uFEFF)[\s\u200B])+)/u;
const ALWAYS_SPLIT = '\\u2012-\\u2018\\u201A-\\u205E\\u3000-\\u3020\\uFF01-\\uFF0F\\uFF1A-\\uFF20' +
    '\\uFF3B-\\uFF40\\uFF5B-\\uFF65\\uFFE0-\\uFFEE!();?\\[\\]{}';
const SPLIT_SIGNS = new RegExp(`([${ALWAYS_SPLIT}:])`, 'u');
const SPLIT_SIGNS_IN_REF = new RegExp(`([${ALWAYS_SPLIT}])`, 'u');
const EDGE_PUNCTUATION = /^(\p{P}*)(.*?)(\p{P}*)$/su;

const HTML_SIGNS = /([&<>])/u;

function splitTokens(text, inRef) {
    const tokens = [];
    const add = (value, type) => { if (value) tokens.push({ value, type }); };
    text.split(TOKEN_SPACES).forEach((chunk, i) => {
        if (i % 2) return add(chunk, 'escape');
        // « & », « < » et « > » (écrits &amp; &lt; &gt; dans la publication) comptent toujours à part
        chunk.split(HTML_SIGNS).forEach((piece, k) => k % 2 ? add(piece, 'punctuation') : splitPiece(piece));
    });
    return tokens;

    function splitPiece(piece) {
        const [, before, middle, after] = piece.match(EDGE_PUNCTUATION);
        for (const sign of before) add(sign, 'punctuation');
        middle.split(inRef ? SPLIT_SIGNS_IN_REF : SPLIT_SIGNS)
            .forEach((part, j) => add(part, j % 2 ? 'punctuation' : 'word'));
        for (const sign of after) add(sign, 'punctuation');
    }
}

const skipClasses = new Set(["fn", "en", "fcc", "dc-button--secondary", "dc-button--tertiary", "m", "cl", "vl", "dc-button--primary", "gen-field", "word", "escape", "punctuation", "xrefLink"]);

function wrapWordsWithSpan(article, isBible) {
    // Bible : les versets, et le titre du chapitre (<header><h1 data-pid>) qui est un paragraphe sélectionnable
    const selector = isBible ? '.v, header [data-pid]' : '[data-pid]';
    const paragraphs = article.querySelectorAll(selector);
    for (let i = 0; i < paragraphs.length; i++) {
        processTextNodes(paragraphs[i], isBible);
    }
    stackInterlinear(article);
}

// Interlinéaire : le moteur recalcule mal les lignes à annotations <rt> après un toucher ou un surlignage, et
// elles se chevauchent. Chaque groupe devient un bloc ordinaire : l'annotation, puis le texte (espaces conservés).
function stackInterlinear(article) {
    for (const ruby of article.querySelectorAll('ruby:not(.il)')) {
        const rts = ruby.querySelectorAll(':scope > rt');
        // Le chinois et le japonais gardent leur mise en page d'origine
        if (rts.length !== 1 || ruby.closest('.ms-CHINESE, .ms-JAPANESE')) continue;
        const base = document.createElement('span');
        base.className = 'rb';
        base.append(...[...ruby.childNodes].filter(n => n.nodeName !== 'RT' && n.nodeName !== 'RP'));
        ruby.append(base);
        ruby.classList.add('il');
        // Les espaces étant conservés, un retour à la ligne du source ne doit pas couper le bloc
        const texts = document.createTreeWalker(base, NodeFilter.SHOW_TEXT);
        while (texts.nextNode()) texts.currentNode.nodeValue = texts.currentNode.nodeValue.replace(/[\t\r\n]+/g, ' ');
    }
}

// Les renvois Bible ne sont pas surlignables dans un chapitre ni dans un dialog de verset.
const isBibleRefLink = el => !!el && el.tagName === 'A' && el.classList.contains('b');

// Perf (chargement des gros documents) : ce découpage mot par mot est le coût dominant à l'ouverture d'une page
// (proportionnel au nombre de mots). Même DOM produit qu'avant, mais :
//  - les spans d'un nœud texte sont construits en UNE chaîne HTML parsée en une fois (au lieu de
//    createElement + className + textContent + appendChild par mot : 3-4 appels DOM par mot) ;
//  - le verdict « ce parent est-il à ignorer ? » est mémorisé par élément (au lieu de remonter tout l'arbre
//    pour chaque nœud texte) ;
//  - le type du token est donné par splitTokens.
const SKIP_CLASSES_SELECTOR = [...skipClasses].map(c => `.${c}`).join(',');
const HTML_ESCAPES = { '&': '&amp;', '<': '&lt;', '>': '&gt;' };
const escapeTokenHtml = s => s.replace(/[&<>]/g, ch => HTML_ESCAPES[ch]);
const _wrapTemplate = document.createElement('template');

function processTextNodes(element, protectBibleRefLinks = false) {
    if (!element || element.closest(SKIP_CLASSES_SELECTOR) ||
        (protectBibleRefLinks && element.closest('a.b'))) return;

    // Verdict mémorisé par élément parent : « lui ou l'un de ses ancêtres (jusqu'à `element` exclu) est ignoré »
    const rejected = new Map();
    const isRejected = (p) => {
        if (!p || p === element) return false;
        const known = rejected.get(p);
        if (known !== undefined) return known;
        const tag = p.tagName.toLowerCase();
        let verdict = tag === 'sup' || tag === 'rt' || (protectBibleRefLinks && isBibleRefLink(p));
        if (!verdict) {
            const cl = p.classList;
            for (let i = 0; i < cl.length; i++) {
                if (skipClasses.has(cl[i])) { verdict = true; break; }
            }
        }
        if (!verdict) verdict = isRejected(p.parentElement);
        rejected.set(p, verdict);
        return verdict;
    };

    const walker = document.createTreeWalker(element, NodeFilter.SHOW_TEXT, {
        acceptNode: (node) => isRejected(node.parentElement) ? NodeFilter.FILTER_REJECT : NodeFilter.FILTER_ACCEPT
    });

    const nodes = [];
    while (walker.nextNode()) nodes.push(walker.currentNode);

    for (const node of nodes) {
        const inRef = !!node.parentElement.closest('a.b, a.xt');
        const html = splitTokens(node.textContent, inRef)
            .map(t => `<span class="${t.type}">${escapeTokenHtml(t.value)}</span>`)
            .join('');

        if (!html) continue;

        _wrapTemplate.innerHTML = html;
        node.parentNode.replaceChild(_wrapTemplate.content, node);
    }
}

// ─── Espaces entre deux mots ────────────────────────────────────────────────
// Les espaces sont wrappés dans <span class="escape"> dès le parsing (wrapWordsWithSpan).
// Cela permet d'ajouter la classe .selected pour une sélection visuelle continue.
// ensureGap() reste utile pour les cas où un espace n'aurait pas été wrappé (HTML existant).
const isBlankText = n => !!n && n.nodeType === Node.TEXT_NODE && n.nodeValue.length > 0 && !/\S/.test(n.nodeValue);

function tokenParagraphKey(el) {
    const v = el.closest('.v[id]');
    if (v) return 'v:' + v.id.split('-').slice(0, 3).join('-');
    const p = el.closest('[data-pid]');
    return p ? 'p:' + p.getAttribute('data-pid') : null;
}

// Renvoie le span .escape de l'espace situé entre a et b (le crée si besoin), sinon null
function ensureGap(a, b) {
    if (!a || !b) return null;
    const keyA = tokenParagraphKey(a);
    if (keyA === null || keyA !== tokenParagraphKey(b)) return null;   // jamais d'un paragraphe à l'autre

    let gap = null;
    for (const n of [a.nextSibling, b.previousSibling]) {
        if (!n) continue;
        if (n.nodeType === Node.ELEMENT_NODE && n.classList.contains('escape')) { gap = n; break; }
        if (isBlankText(n)) {
            gap = document.createElement('span');
            gap.className = 'escape';
            gap.textContent = n.nodeValue;
            n.replaceWith(gap);
            break;
        }
    }
    if (!gap) return null;

    // Loupe : l'espace doit aussi être coloré dans la bulle (jumeau créé / retrouvé de la même façon)
    if (!magnifierElementMap.has(gap)) {
        const ta = magnifierElementMap.get(a), tb = magnifierElementMap.get(b);
        if (ta && tb) {
            const twinGap = ensureGap(ta, tb);
            if (twinGap) magnifierElementMap.set(gap, twinGap);
        }
    }
    return gap;
}

// tokens (mots / ponctuation, ordre du DOM) -> mêmes tokens + espaces intercalés
function withGaps(tokens) {
    const out = [];
    tokens.forEach((t, i) => {
        out.push(t);
        const next = tokens[i + 1];
        if (!next || t.classList.contains('escape') || next.classList.contains('escape')) return;
        const g = ensureGap(t, next);
        if (g) out.push(g);
    });
    return out;
}

// Texte d'une suite de tokens (mots / ponctuation) avec les espaces d'origine entre eux
function tokensText(tokens) {
    let text = '';
    tokens.forEach((t, i) => {
        if (i > 0) {
            const n = tokens[i - 1].nextSibling;
            if (isBlankText(n) || (n && n.nodeType === Node.ELEMENT_NODE && n.classList.contains('escape'))) text += n.textContent;
        }
        text += t.textContent;
    });
    return text.trim();
}

// Incrémenté à chaque remplacement de la liste des documents en ligne (updateDocumentList) :
// les index mémorisés avant ce changement ne désignent plus le même document.
let documentListEpoch = 0;
// Version de la liste des documents connue du JS (envoyée à Dart avec chaque requête d'index : getPage, getUserdata, changePageAt)
let documentListVersion = 0;

/**
 * Bas de document, comme JW Library : un filet avec le nom de la publication, puis les cartes
 * « Précédent » et « Suivant ». Placé hors de <article> : ni surlignable, ni compté dans les paragraphes.
 */
function appendDocumentFooter(page, footer) {
    if (!page || !footer) return;
    const el = (tag, className, text) => {
        const node = document.createElement(tag);
        node.className = className;
        if (text) node.textContent = text;
        return node;
    };
    const tap = (node, action) => node.addEventListener('click', (e) => {
        e.preventDefault();
        e.stopPropagation();
        action();
    });

    const root = el('nav', 'doc-footer');
    const head = el('div', 'doc-footer-head');
    const title = el('button', 'doc-footer-publication', footer.publication);
    tap(title, () => window.webview_plus.callHandler('openFooterPublication'));
    head.appendChild(title);
    root.appendChild(head);

    const cards = el('div', 'doc-footer-cards');
    const card = (name, label, step) => {
        if (!name) return cards.appendChild(el('div', 'doc-footer-empty'));
        const button = el('button', 'doc-footer-card ' + (step < 0 ? 'previous' : 'next'));
        const chevron = el('span', 'jwf-jw-icons-all ' + (step < 0 ? 'jwi-chevron-left' : 'jwi-chevron-right'));
        const text = el('span', 'doc-footer-text');
        text.appendChild(el('span', 'doc-footer-label', label));
        text.appendChild(el('span', 'doc-footer-title', name));
        button.append(...(step < 0 ? [chevron, text] : [text, chevron]));
        tap(button, () => {
            // La page d'arrivée s'ouvre en haut
            scrollTopPages[currentIndex + step] = 0;
            jumpToPage(currentIndex + step);
        });
        cards.appendChild(button);
    };
    card(footer.previous, 'Précédent', -1);
    card(footer.next, 'Suivant', 1);
    root.appendChild(cards);
    page.appendChild(root);
}

async function loadIndexPage(index, isFirstLoad) {
    const epoch = documentListEpoch;
    // Lecture en ligne : pendant les chargements ci-dessous (réseau), la liste des documents peut être réordonnée.
    // La page chargée est celle affichée : on reprend alors son nouvel index, sinon Dart (changePageAt)
    // et le dialog (notes, infos) travailleraient sur un AUTRE document (mauvais titre / historique).
    const resync = (page) => {
        if (documentListEpoch === epoch) return;
        if (index !== currentIndex) {
            const stale = index;
            index = currentIndex;
            if (page && !cachedPages[index]) cachedPages[index] = page;
            if (cachedPages[stale] === page) delete cachedPages[stale];
        }
    };

    let curr = await fetchPage(index);
    resync(curr);
    if (shouldShowImage(curr)) {
        // L'image démarre son chargement TOUT DE SUITE ; on n'attend plus Dart (changePageAt)
        // avant de continuer l'initialisation.
        const svgReady = loadImageSvg(pageCenter, curr.svgs, { highPriority: true });
        svgCenterReady = svgReady;

        const p = window.webview_plus.callHandler('changePageAt', index, isFirstLoad, documentListVersion);
        if (p && p.catch) p.catch(() => {});

        enterImagePageUi();

        // Page SVG : le spinner disparaît dès que l'image est décodée
        if (isFirstLoad) svgReady.then(notifyFirstPageReady);
    } 
    else {
        svgCenterReady = Promise.resolve();

        // On quitte (éventuellement) une page image : le dialog/sidebar automatique est de nouveau permis
        const wasImagePage = isCenterImagePage;
        isCenterImagePage = false;

        // Page SVG affichée en mode texte : on récupère maintenant le HTML
        if (curr.htmlPending) {
            curr = await fetchPage(index, true);
            resync(curr);
        }

        if(isFirstLoad || wasImagePage) {
            // si on a un écran plus grand que 600px, on affiche le bouton de fermeture ET la sidebar
            if(window.innerWidth > SIDEBAR_BREAKPOINT && !curr.link) {
                showBaseDialog();
                setSidebarPanelVisibility(true);
            }
        }

        pageCenter.innerHTML = `<article id="article-center" class="${curr.className}">${curr.html}</article>`;

        const article = pageCenter.querySelector("#article-center");
        adjustArticle(article, curr.link, curr.linkTitle);
        appendDocumentFooter(pageCenter, curr.footer);
        if (!skipPageFade) article.classList.add('page-fade-in');
        addVideoCover(article);
        wrapWordsWithSpan(article, curr.isBibleChapter ?? false);
        paragraphsData = fetchAllParagraphsOfTheArticle(article);
        resync(curr);
        prefetchBaseDialogInfo(index);
        await loadUserdata(index);
        resync(curr); // la liste a pu être réordonnée pendant le chargement des notes (loadUserdata redemande déjà les bonnes)

        // Configurer les écouteurs <details> APRÈS l'ajout des notes
        setupDetailsToggleListeners(pageCenter);

        updateNotesInBaseDialog();
        showFloatingButton(true);

        setAllInputsReadOnly(isReadingMode);

        window.webview_plus.callHandler('changePageAt', index, isFirstLoad, documentListVersion);
    }

    syncPresentationButton(); // bouton "retour au mode de base" selon la page affichée

    // en isDesktop, les mots et les punctuations sont mis en selectable
    if (isDesktop) {
        // mettre le document en selectable
        document.body.classList.add('selectable');
    }

    container.style.transition = "none";
    container.style.transform = `translateX(${currentTranslate}%)`;
    void container.offsetWidth;
    container.style.transition = "transform 0.15s ease-in-out";
}

/**
 * Lecture en ligne : Flutter a remplacé la liste des documents par l'ordre de lecture complet de la
 * publication (onglets chargés en arrière-plan). La page affichée ne change pas : elle prend son
 * nouvel index, les autres pages (qui ont changé de position) sont redemandées.
 */
async function updateDocumentList(newIndex, newMaxIndex, newVersion) {
    if (typeof newIndex !== 'number' || typeof newMaxIndex !== 'number' || newIndex < 0) return;
    if (typeof newVersion === 'number') documentListVersion = newVersion;

    documentListEpoch++; // les chargements en cours (loadIndexPage) reprendront le nouvel index
    const current = cachedPages[currentIndex];
    const currentScroll = pageCenter ? pageCenter.scrollTop : scrollTopPages[currentIndex];

    // Les caches sont indexés par position : seule la page affichée reste valable
    cachedPages = {};
    scrollTopPages = {};
    if (current) cachedPages[newIndex] = current;
    if (currentScroll !== undefined) scrollTopPages[newIndex] = currentScroll;

    currentIndex = newIndex;
    maxIndex = newMaxIndex;

    try {
        await loadPrevAndNextPages(currentIndex);
    } catch (e) {
        console.error('updateDocumentList : pages voisines', e);
    }
    try { updateScrollBarAndArrows(); } catch (e) { /* flèches absentes */ }
}

async function loadPrevAndNextPages(index) {
    // Liste réordonnée pendant le chargement : ces voisines sont celles de l'ANCIENNE numérotation.
    // updateDocumentList recharge de toute façon les bonnes : on n'écrase pas le DOM avec des pages périmées.
    const epoch = documentListEpoch;
    let [prev, next] = await Promise.all([
        fetchPage(index - 1),
        fetchPage(index + 1)
    ]);
    if (documentListEpoch !== epoch) return;

    // Remplissage Page Gauche (pageLeft)
    if (shouldShowImage(prev)) {
        loadImageSvg(pageLeft, prev.svgs, { highPriority: false });
    } 
    else {
        if (prev.htmlPending) prev = await fetchPage(index - 1, true);
        if (documentListEpoch !== epoch) return;
        pageLeft.innerHTML = `<article id="article-left" class="${prev.className}">${prev.html}</article>`;
        const article = pageLeft.querySelector("#article-left");
        adjustArticle(article, prev.link, prev.linkTitle);
        appendDocumentFooter(pageLeft, prev.footer);
        addVideoCover(article);
        resizeAllTextAreaHeight(pageLeft);
    }

    // Remplissage Page Droite (pageRight)
    if (shouldShowImage(next)) {
        loadImageSvg(pageRight, next.svgs, { highPriority: false });
    }
    else {
        if (next.htmlPending) next = await fetchPage(index + 1, true);
        if (documentListEpoch !== epoch) return;
        pageRight.innerHTML = `<article id="article-right" class="${next.className}">${next.html}</article>`;
        const article = pageRight.querySelector("#article-right");
        adjustArticle(article, next.link, next.linkTitle);
        appendDocumentFooter(pageRight, next.footer);
        addVideoCover(article);
        resizeAllTextAreaHeight(pageRight);
    }
}

function restoreScrollPosition(page, index) {
    if (!page) return;

    // Récupération de la position sauvegardée pour cet index précis
    const scroll = scrollTopPages[index] ?? 0;
    
    // Application immédiate pour éviter les sauts visuels
    page.scrollTop = scroll;

    // Sécurité : Force la position au prochain cycle de rendu au cas où le contenu 
    // HTML vient juste d'être injecté et n'a pas encore sa hauteur finale.
    requestAnimationFrame(() => {
        if (page && page.scrollTop !== scroll) {
            page.scrollTop = scroll;
        }
    });

    // Réinitialisation des états de direction (évite que l'AppBar ne s'affole)
    //
    // lastScrollTop DOIT être mis à `scroll` (la position qu'on vient de
    // restaurer), pas 0 : `page.scrollTop = scroll` déclenche un vrai
    // évènement `scroll` du navigateur, mais de façon asynchrone (~1 frame
    // plus tard). Si processScroll() finit par le traiter avant que
    // lastScrollTop ne soit mis à jour "normalement", un lastScrollTop à 0
    // ferait calculer un delta énorme (scroll - 0) et détecterait à tort un
    // grand scroll vers le bas — masquant le bouton flottant/l'AppBar juste
    // après une restauration de position, sans aucune action de
    // l'utilisateur. Avec lastScrollTop = scroll, ce même évènement calcule
    // un delta ~0 : aucun changement de direction n'est détecté, comme il
    // se doit.
    lastScrollTop = scroll;
    lastDirection = null;
    directionChangePending = false;
    directionChangeStartTime = 0;
    directionChangeStartScroll = 0;
    directionChangeTargetDirection = null;

    if (scroll === 0) {
        appBarHeight = getDynamicTopPadding();
        bottomNavBarHeight = getDynamicBottomPadding();
    }
}

async function loadPages(currentIndex) {
    // Verrouillage pour empêcher le listener de scroll d'écrire n'importe où
    isNavigating = true;

    // 1. Charger la page centrale
    await loadIndexPage(currentIndex, false);

    // 2. Reset des états d'interaction
    pageCenter.scrollLeft = 0;
    currentGuid = '';
    isLongPressing = false;
    isVerticalScroll = false;
    currentTranslate = -33.3334;
    controlsVisible = true;

    // 3. Restaurer le scroll du centre (uniquement si déjà connu)
    restoreScrollPosition(pageCenter, currentIndex);

    // 4. Charger les voisins
    await loadPrevAndNextPages(currentIndex);

    // 5. Restaurer les scrolls des voisins seulement s'ils ont été enregistrés
    if (scrollTopPages[currentIndex - 1] !== undefined) {
        restoreScrollPosition(pageLeft, currentIndex - 1);
    } else {
        pageLeft.scrollTop = 0; // Force le haut de page si inconnu
    }

    if (scrollTopPages[currentIndex + 1] !== undefined) {
        restoreScrollPosition(pageRight, currentIndex + 1);
    } else {
        pageRight.scrollTop = 0; // Force le haut de page si inconnu
    }

    // 6. Déverrouillage après stabilisation du DOM
    setTimeout(() => {
        isNavigating = false;
    }, 150);

    updateSidebarTopAndBottomPosition();
}

async function initDocument() {
    setupNavArrows();
    setupMagnifier();
    setupScrollBar();

    // 1. On attend la fin de loadIndexPage
    await loadIndexPage(currentIndex, true);

    setupContainerListeners();
    setupPageCenterListeners();

    setupPageCenterKeyboardMarge();

    if (wordsSelected != null && wordsSelected.length > 0) {
        window.webview_plus.callHandler('selectWords');
    }

    // 2. On AWAIT le saut vers le bloc
    if (startParagraphId != null && endParagraphId != null) {
        await jumpToBlockId(pageCenter.id, startParagraphId, endParagraphId);
    } 
    else if (startVerseId != null && endVerseId != null) {
        const hasSameChapter = (bookNumber === lastBookNumber && chapterNumber === lastChapterNumber) || lastBookNumber === null || lastChapterNumber === null;
        const endIdForJump = hasSameChapter ? endVerseId : null;
        await jumpToBlockId(pageCenter.id, startVerseId, endIdForJump);
    } 
    else if (textTag != null) {
        await jumpToTextTag(textTag);
    }

    // La page est en place (texte injecté + saut au bon paragraphe) : on retire le spinner
    // AVANT de charger les pages voisines. (Pour une page SVG, déjà notifié au décodage.)
    notifyFirstPageReady();

    await loadPrevAndNextPages(currentIndex);
}

async function initSubtitles() {
    // Le listener "scroll" sur pageCenter est déjà attaché par
    pageCenter.addEventListener("scroll", () => { handleScroll(pageCenter) }, { passive: true });

    // Paroles / sous-titres : chaque paragraphe a sa toolbar, comme dans un article
    // (paroles : copier / partager / audio ; sous-titres : copier / partager / vidéo).
    if (simplePageKind) setupLinksListeners(pageCenter);

    await window.webview_plus.callHandler('fetchSubtitles');

    setupScrollBar();

    if (wordsSelected != null && wordsSelected.length > 0) {
        window.webview_plus.callHandler('selectWords');
    }
}

async function jumpToPage(index, startBlockId, endBlockId, articleId) {
    closeToolbar();
    if (index < 0 || index > maxIndex) return;

    // Position du dialog de base pour la page quittée (retrouvée si on y revient)
    if (currentIndex !== index) saveBaseScrollNow();

    // Position exacte de la page quittée, sauvegardée AVANT la navigation (restaurée au retour par restoreScrollPosition)
    if (pageCenter && currentIndex !== index && currentIndex >= 0) {
        scrollTopPages[currentIndex] = pageCenter.scrollTop;
    }

    currentIndex = index;
    await loadPages(index);

    // Attendre quelques millisecondes pour que le DOM soit prêt
    await new Promise(resolve => setTimeout(resolve, 100));

    // `!= null` couvre aussi `undefined` : au retour arrière (jumpToPage(index) sans bloc) on ne doit PAS lancer
    // jumpToBlockId, sinon la position mémorisée (scrollTopPages, restaurée par loadPages) est écrasée.
    if (startBlockId != null && endBlockId != null) {
        jumpToBlockId(articleId ?? 'page-center', startBlockId, endBlockId);
    }
}

const sleep = (ms) => new Promise(r => setTimeout(r, ms));

async function waitForLayoutReady(root, timeout = 400) {
    const tasks = [...root.querySelectorAll('img')]
        .filter(img => !img.complete)
        .map(img => new Promise(res => {
            img.addEventListener('load', res, { once: true });
            img.addEventListener('error', res, { once: true });
        }));
    if (document.fonts?.ready) tasks.push(document.fonts.ready);
    if (tasks.length) await Promise.race([Promise.all(tasks), sleep(timeout)]);
}

// Scrolle vers computeY() puis recale pendant ~600 ms tant que le layout bouge.
// Abandonne si l'utilisateur touche l'écran.
async function scrollToWhenStable(scroller, computeY) {
    isChangingParagraph = true;
    let interrupted = false;
    const stop = () => { interrupted = true; };
    ['touchstart', 'wheel', 'mousedown'].forEach(ev =>
        scroller.addEventListener(ev, stop, { passive: true, once: true }));

    const apply = () => {
        if (interrupted) return;
        const y = Math.max(0, Math.round(computeY()));
        if (Math.abs(scroller.scrollTop - y) > 1) scroller.scrollTop = y;
    };

    try {
        await new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r)));
        apply();
        await waitForLayoutReady(scroller, 400);
        apply();
    } catch (err) {
        isChangingParagraph = false;   // jamais bloqué si le calage échoue (le scroll des barres en dépend)
        throw err;
    }

    // Phase de stabilisation en arrière-plan (ne bloque pas l'appelant)
    (async () => {
        const ro = new ResizeObserver(apply);
        if (scroller.firstElementChild) ro.observe(scroller.firstElementChild);
        for (const d of [0, 100, 200, 300]) { await sleep(d); apply(); }
        ro.disconnect();
        ['touchstart', 'wheel', 'mousedown'].forEach(ev => scroller.removeEventListener(ev, stop));
        if (scroller === pageCenter && currentIndex >= 0) scrollTopPages[currentIndex] = scroller.scrollTop;
        isChangingParagraph = false;
    })();
}

async function jumpToBlockId(articleId, begin, end) {
    closeToolbar();

    await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));

    const selector = isBible() ? '.v' : '[data-pid]';
    const idAttr = isBible() ? 'id' : 'data-pid';

    const paragraphsDataTemp = articleId === 'page-center' ? paragraphsData : paragraphsDataDialog;

    const paragraphs = Array.from(paragraphsDataTemp.values()).flatMap(item => item.paragraphs);
    if (paragraphs.length === 0) {
        console.error(`No paragraphs found for selector: ${selector}`);
        return;
    }

    // --- Modification: Determine the maximum paragraph ID ---
    let maxParagraphId = null;
    paragraphs.forEach(p => {
        let id = getParagraphId(p, selector, idAttr);
        if (id !== null) {
            if (maxParagraphId === null || id > maxParagraphId) {
                maxParagraphId = id;
            }
        }
    });

    // Helper function to extract ID (moved logic out for cleanliness)
    function getParagraphId(p, selector, idAttr) {
        let id;
        if (selector === '[data-pid]') {
            id = parseInt(p.getAttribute(idAttr), 10);
            if (isNaN(id)) return null;
        } else {
            const attrValue = p.getAttribute(idAttr)?.trim();
            if (!attrValue) return null;
            const idParts = attrValue.split('-');
            if (idParts.length < 4) return null;
            id = parseInt(idParts[2], 10);
            if (isNaN(id)) return null;
        }
        return id;
    }

    // --- Modification: Handle 'end' being null/undefined or -1 (if -1 is intended as a special value) ---
    let effectiveEnd = end;
    if (end === null || end === undefined || (end === -1 && begin !== -1)) {
        effectiveEnd = maxParagraphId;
    }

    // Original check for full document visibility (begin === -1 && end === -1)
    if (begin === -1 && end === -1) {
        paragraphs.forEach(p => {
            p.style.opacity = '1';
        });
        return;
    }

    let targetParagraph = null;
    let firstParagraphId = null;

    // Stockage des IDs pour Flutter
    const selectedIds = [];

    paragraphs.forEach(p => {
        const id = getParagraphId(p, selector, idAttr);
        if (id === null) return;

        if (firstParagraphId === null) {
            firstParagraphId = id;
        }

        // Use effectiveEnd for the comparison
        if (id >= begin && id <= effectiveEnd && !targetParagraph) {
            targetParagraph = p;
        }

        p.style.opacity = (id >= begin && id <= effectiveEnd) ? '1' : '0.5';
    });

    // --- Récupérer les id correspondant à begin → effectiveEnd ---
    paragraphsDataTemp.forEach(data => {
        const hasElement = data.paragraphs.some(p => {
            const id = getParagraphId(p, selector, idAttr);
            return id !== null && id >= begin && id <= effectiveEnd;
        });

        // Le titre du chapitre n'est pas un verset : son numéro n'est pas envoyé à Flutter
        if (hasElement && !data.isTitle) {
            selectedIds.push(data.id);
        }
    });

    // --- ENVOI À FLUTTER ---
    if(isBible()) {
        window.window.webview_plus.callHandler('verseClickNumber', selectedIds);
    }

    // --- Scroll & centrage ---
    if (targetParagraph) {
        const visibleParagraphs = paragraphs.filter(p => p.style.opacity === '1');
        if (visibleParagraphs.length === 0) return;
    
        const scroller = articleId === 'page-center'
            ? pageCenter
            : currentDialogWindow?.dialogElement?._zones?.contentContainer;
        if (!scroller) return;
    
        const first = visibleParagraphs[0];
        const last = visibleParagraphs[visibleParagraphs.length - 1];
        const isPage = scroller === pageCenter;
    
        const computeY = () => {
            const sRect = scroller.getBoundingClientRect();
            const top = first.getBoundingClientRect().top - sRect.top + scroller.scrollTop;
            const bottom = last.getBoundingClientRect().bottom - sRect.top + scroller.scrollTop;
            const totalHeight = bottom - top;
    
            const topBar = isPage ? appBarHeight : 0;
            const botBar = isPage ? bottomNavBarHeight : 0;
            const visibleHeight = scroller.clientHeight - topBar - botBar - 40;
    
            if (begin === firstParagraphId) return 0;
            if (totalHeight < visibleHeight) return top - topBar - 20 - (visibleHeight - totalHeight) / 2;
            return top - topBar - 20;
        };
    
        await scrollToWhenStable(scroller, computeY);
    }
}

async function jumpToTextTag(textTag) {
    closeToolbar();
    if (!textTag) return;

    const textArea = pageCenter.querySelector(`[id="${textTag}"]`);
    if (!textArea) return;

    const computeY = () => {
        const pRect = pageCenter.getBoundingClientRect();
        const offsetTop = pageCenter.scrollTop + (textArea.getBoundingClientRect().top - pRect.top);
        const visibleHeight = pageCenter.clientHeight - appBarHeight - bottomNavBarHeight - 40;
        return offsetTop - appBarHeight - 20 - (visibleHeight / 2) + (textArea.offsetHeight / 2);
    };

    await scrollToWhenStable(pageCenter, computeY);

    // Met le champ en focus (le champ lui-même ou le premier élément éditable qu'il contient)
    const editable = textArea.matches('textarea, input, [contenteditable="true"]')
        ? textArea
        : textArea.querySelector('textarea, input, [contenteditable="true"]');
    if (editable) {
        editable.focus({ preventScroll: true });
        // Curseur placé à la fin du contenu existant
        if (typeof editable.setSelectionRange === 'function' && typeof editable.value === 'string') {
            const end = editable.value.length;
            editable.setSelectionRange(end, end);
        }
    }
}

// Fonction utilitaire pour gérer le scroll sécurisé
function scrollAndLock(element) {
    isChangingParagraph = true;

    // 1. Vérification : est-ce que le scroll est vraiment nécessaire ?
    // Si l'élément est déjà visible, on débloque immédiatement
    const rect = element.getBoundingClientRect();
    const containerRect = pageCenter.getBoundingClientRect();
    const isVisible = (rect.top >= containerRect.top && rect.bottom <= containerRect.bottom);

    if (isVisible) {
        isChangingParagraph = false;
        return;
    }

    // 2. Préparation du timeout de sécurité (Fail-safe)
    // Si après 800ms rien ne s'est passé, on force le déblocage
    const safetyTimeout = setTimeout(() => {
        if (isChangingParagraph) {
            isChangingParagraph = false;
            pageCenter.removeEventListener('scrollend', handleScrollEnd);
        }
    }, 800);

    // 3. Définition de l'action de fin
    const handleScrollEnd = () => {
        clearTimeout(safetyTimeout); // On annule la sécurité
        isChangingParagraph = false;
        pageCenter._anchorLockUntil = performance.now() + 150; // dernier évènement scroll tardif
        pageCenter.removeEventListener('scrollend', handleScrollEnd);
    };

    // 4. On écoute sur pageCenter, PAS sur window
    pageCenter.addEventListener('scrollend', handleScrollEnd, { once: true });

    // 5. Ce scroll est PROGRAMMATIQUE (navigation de mot en mot) : le gestionnaire de scroll ne doit pas
    // le prendre pour un geste de l'utilisateur, sinon en enchaînant vite les mots l'AppBar / la barre
    // du bas sont masquées. On verrouille la détection de direction pendant tout le défilement
    // (le verrou est prolongé à chaque nouvel appel et à la fin du scroll).
    pageCenter._anchorLockUntil = performance.now() + 1200;

    // 6. Exécution du scroll
    element.scrollIntoView({ behavior: 'smooth', block: 'center' });
}

// Le lien biblique [link] cite-t-il le verset [verse] = [livre, chapitre, verset] ? Sans coordonnées dans
// le lien, on compare son libellé à ce qui a été tapé.
function linkCitesVerse(link, verse, typed) {
    const position = (b, c, v) => b * 1000000 + c * 1000 + v;
    const wanted = position(verse[0], verse[1], verse[2]);
    const href = link.getAttribute('href') || '';
    const covers = (first, last) => wanted >= first && wanted <= (last || first);
    // Publications : « 43:3:16-43:3:18 » ; articles en ligne : « 43003016-43003018,45005008 »
    const ranges = href.match(/\d+:\d+:\d+(?:-\d+:\d+:\d+)?/g);
    if (ranges) {
        return ranges.some(range => covers(...range.split('-').map(part => position(...part.split(':').map(Number)))));
    }
    if (href.startsWith('jwpub://b/jworg/')) {
        const targets = href.match(/\d{7,8}(?:-\d{7,8})?/g) || [];
        return targets.some(range => covers(...range.split('-').map(Number)));
    }
    const plain = text => text.toLowerCase().replace(/[\s\u00a0.]+/g, '');
    return plain(link.textContent) === plain(typed);
}

function selectWords(words, jumpToWord, verse) {
    pageCenter.querySelectorAll('.searched').forEach(el => el.classList.remove('searched', 'active'));
    // Un verset cherché : seuls les liens qui le citent, colorés en entier
    if (verse) {
        pageCenter.querySelectorAll('a').forEach(link => {
            const href = link.getAttribute('href') || '';
            const bible = href.startsWith('jwpub://b/') || link.classList.contains('b') || link.classList.contains('jsBibleLink');
            if (bible && linkCitesVerse(link, verse, words.join(' '))) link.classList.add('searched');
        });
        const found = pageCenter.querySelectorAll('a.searched');
        if (jumpToWord && found.length > 0) {
            found[0].classList.add('active');
            scrollAndLock(found[0]);
        }
        return found.length;
    }

    const wordElements = getAllWords();
    const normalizedSearchWords = words.map(w => w.toLowerCase());
    
    wordElements.forEach(element => {
        let wordText = element.textContent.trim().toLowerCase();
        if (wordText.includes("'")) wordText = wordText.split("'")[1];
        if (wordText.includes("’")) wordText = wordText.split("’")[1];

        if (normalizedSearchWords.some(searchWord => wordText === searchWord.toLowerCase())) {
            element.classList.add('searched');
        }
    });

    const allSearched = pageCenter.querySelectorAll('.searched');
    
    if (jumpToWord && allSearched.length > 0) {
        allSearched[0].classList.add('active');
        scrollAndLock(allSearched[0]); // Utilisation de l'utilitaire
    }

    return allSearched.length;
}

function navigateWord(direction) {
    const allSearched = Array.from(pageCenter.querySelectorAll('.searched'));
    if (allSearched.length === 0) return 0;

    const currentActive = pageCenter.querySelector('.active');
    let currentIndex = allSearched.indexOf(currentActive);

    let nextIndex = (direction === 'next') 
        ? (currentIndex + 1) % allSearched.length 
        : (currentIndex === -1 ? 0 : (currentIndex - 1 + allSearched.length) % allSearched.length);

    if (currentActive) currentActive.classList.remove('active');
    
    const nextElement = allSearched[nextIndex];
    nextElement.classList.add('active');
    scrollAndLock(nextElement); // Utilisation de l'utilitaire

    return nextIndex + 1;
}

function nextWord() { return navigateWord('next'); }
function previousWord() { return navigateWord('previous'); }

// Détecte si la page actuelle (pageCenter) est un chapitre biblique ou un document
function isBible() {
    // `cachedPages[currentIndex]` peut être temporairement absent si
    // `currentIndex` a été modifié par une navigation qui s'est enchaînée
    // pendant qu'un chargement précédent était encore en cours (fetchPage
    // pas encore résolu pour ce nouvel index) — d'où le `?.` plutôt qu'un
    // accès direct qui plantait avec "Cannot read properties of undefined
    // (reading 'isBibleChapter')".
    return cachedPages[currentIndex]?.isBibleChapter ?? false;
}

function restoreOpacity(article) {
    const elements = article == pageCenter ? Array.from(paragraphsData.values()).flatMap(item => item.paragraphs) : Array.from(paragraphsDataDialog.values()).flatMap(item => item.paragraphs);

    if(isBible()) {
        window.window.webview_plus.callHandler('verseClickNumber', null);
    }

    // Déconnecter temporairement (optionnel)
    requestAnimationFrame(() => {
        elements.forEach(e => {
            e.style.opacity = '1';
        });
    });
}

function dimOthers(article, paragraphs) {
    const paragraphsDataTemp = article === pageCenter ? paragraphsData : paragraphsDataDialog;
    // Convertir currents en tableau, si ce n'est pas déjà un tableau
    const paragraphsArray = Array.isArray(paragraphs) ? paragraphs : Array.from(paragraphs);

    const allParagraphElements = Array.from(paragraphsDataTemp.values()).flatMap(item => item.paragraphs);
    // Diminuer l'opacité des autres paragraphes
    allParagraphElements.forEach(element => {
        element.style.opacity = paragraphsArray.includes(element) ? '1' : '0.5';
    });

    // === Récupérer les ID correspondants ===
    const selectedIds = [];

    // On parcourt paragraphsData et non allParagraphElements
    paragraphsDataTemp.forEach((data) => {
        const hasElement = data.paragraphs.some(p => paragraphsArray.includes(p));
        // Le titre du chapitre n'est pas un verset : son numéro n'est pas envoyé à Flutter
        if (hasElement && !data.isTitle) {
            selectedIds.push(data.id);
        }
    });

    // Envoyer à Flutter
    if(isBible()) {
        window.window.webview_plus.callHandler('verseClickNumber', selectedIds);
    }
}

function createToolbarButton(icon, onClick) {
    const button = document.createElement('button');
    button.classList.add('jwf-jw-icons-all', icon, 'toolbar-button');
    // Un « clic fantôme » (doigt posé avant l'apparition de la barre, relevé dessus) ne doit jamais déclencher un
    // bouton : seul un toucher qui a commencé SUR le bouton compte (sinon la corbeille supprimait le surlignage).
    let armedAt = 0;
    const arm = () => { armedAt = Date.now(); };
    button.addEventListener('touchstart', arm, { passive: true });
    button.addEventListener('pointerdown', arm, { passive: true });
    button.addEventListener('mousedown', arm, { passive: true });
    button.addEventListener('click', (e) => {
        if (e.detail !== 0 && Date.now() - armedAt > 1500) {
            if (SEL_DEBUG) console.log('[JWSEL] clic fantôme ignoré sur', icon);
            e.preventDefault();
            e.stopPropagation();
            return;
        }
        armedAt = 0;
        onClick(e);
    });
    return button;
}

function createToolbarButtonColor(styleIndex, targets, target, styleToolbar, isSelected) {
    const style = getStyleConfig(styleIndex);
    const button = document.createElement('button');
    button.classList.add('jwf-jw-icons-all', style.icon, 'toolbar-button');

    // --- Fonction interne : Création de la barre de couleurs ---
    function createColorToolbar() {
        const colorToolbar = document.createElement('div');
        colorToolbar.classList.add('toolbar');

        colorToolbar.style.top = styleToolbar.style.top;

        positionElementOverTargets(colorToolbar, targets);

        // Fonction utilitaire pour obtenir la valeur RGB d'une variable CSS
        const getRgbValue = (colorName) => {
            const rawRgb = getComputedStyle(document.documentElement)
                .getPropertyValue(`--color-${colorName}-rgb`)
                .trim();
        
            if (!rawRgb) return { main: '128,128,128', border: '100,100,100' };
        
            let [r, g, b] = rawRgb.split(',').map(num => parseInt(num));
            const max = Math.max(r, g, b);
        
            if (isDark) {
                // Mode Dark : On sature pour le fond, et on assombrit pour la bordure
                const mainRgb = [r, g, b].map(v => (v === max ? v : Math.round(v * 0.87))).join(', ');
                const borderRgb = [r, g, b].map(v => Math.round(v * 0.65)).join(', ');
                return { main: mainRgb, border: borderRgb };
            } else {
                // Mode Light : On garde la couleur originale, bordure nettement plus foncée
                const mainRgb = [r, g, b].join(', ');
                const borderRgb = [r, g, b].map(v => Math.round(v * 0.8)).join(', ');
                return { main: mainRgb, border: borderRgb };
            }
        };

        // Bouton retour
        const backButton = document.createElement('button');
        backButton.classList.add('jwf-jw-icons-all', 'jwi-chevron-left', 'toolbar-button');

        backButton.addEventListener('click', (e) => {
            e.stopPropagation();
            colorToolbar.remove();
            // Enlever le fade
            styleToolbar.style.transition = 'opacity 0.0s ease-out';
            styleToolbar.style.opacity = 1; // Rendre l'ancienne toolbar visible instantanément
        });
        colorToolbar.appendChild(backButton);

        // Détermination de l'index de couleur actif
        const {
            styleIndex: targetStyleIndex,
            colorIndex: targetColorIndex
        } = getActiveStyleAndColorIndex(target, currentStyleIndex, getColorIndex);

        // Créer un bouton pour chaque couleur
        colorsList.forEach((colorName, index) => {
            if (index == 0) return;
            const colorButton = document.createElement('button');
            colorButton.classList.add('toolbar-button');
            const colorIndex = index; // Les index de couleur commencent à 1
            const colors = getRgbValue(colorName);

            // 🎨 CRÉATION DU CERCLE DE COULEUR 🎨
            const colorCircle = document.createElement('div');
            colorCircle.style.cssText = `
                width: 25px;
                height: 25px;
                border-radius: 50%;
                background-color: rgb(${colors.main});
                border: 1px solid rgb(${colors.border});
                box-sizing: border-box;
                display: flex;
                justify-content: center;
                align-items: center;
            `;

            // --- Logique d'icône sélectionnée ---
            // Si la couleur actuelle est la couleur de l'élément sélectionné ET nous sommes en mode "highlight existant"
            if (colorIndex === targetColorIndex && styleIndex === targetStyleIndex && !isSelected) {
                const selectedIcon = document.createElement('span');
                selectedIcon.classList.add('jwf-jw-icons-all', 'jwi-check--bold');
                selectedIcon.style.cssText = `
                    font-size: 16px;
                    color: rgba(100, 100, 100, 0.5);
                `;
                colorCircle.appendChild(selectedIcon);
            }

            colorButton.appendChild(colorCircle);

            

            // Ajouter l'événement de clic pour chaque couleur
            colorButton.addEventListener('click', async (e) => {
                e.stopPropagation();

                // 1. Mettre à jour l'index de couleur global pour le style actuel
                setColorIndex(styleIndex, colorIndex);

                if (isSelected) {
                    const blockRangesToSend = [];
                    const newClass = getStyleClass(styleIndex, colorIndex);

                    // Un mot n'a qu'un seul style : surligner par-dessus un soulignage (ou l'inverse) le REMPLACE.
                    // Comme pour l'appui long, l'ancien surlignage recouvert est fusionné dans le nouveau.
                    const replacedGuids = new Set();
                    targets.forEach(el => {
                        const g = el.getAttribute(blockRangeAttr);
                        if (g && g !== currentGuid) replacedGuids.add(g);
                    });
                    const mergedTargets = new Set(targets);
                    let replacedSnapshots = [];
                    if (replacedGuids.size > 0) {
                        const toolbarLocation = selLocation();
                        replacedSnapshots = await captureBlockRangeSnapshots([...replacedGuids]);
                        replacedGuids.forEach(g => {
                            document.querySelectorAll(`[${blockRangeAttr}="${g}"]`).forEach(el => {
                                removeAllStylesClasses(el);
                                mergedTargets.add(el);
                            });
                            window.webview_plus.callHandler('removeBlockRange', {
                                UserMarkGuid: g,
                                NewUserMarkGuid: currentGuid,
                                ShowAlertDialog: false,
                                Location: toolbarLocation
                            });
                        });
                    }
                    targets = Array.from(mergedTargets).sort((a, b) =>
                        a === b ? 0 : (a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING ? -1 : 1));
                    targets.forEach(el => removeAllStylesClasses(el));

                    let currentParagraphId = null;
                    let firstTarget = null;
                    let lastTarget = null;
                    let currentParagraphInfo = null;

                    // **********************************************
                    // ✅ FIX : Déplacer la définition de la fonction ici pour qu'elle soit dans la bonne portée
                    // **********************************************
                    function addBlockRangeForParagraph(firstEl, lastEl, paragraphInfo, blockRangesArray) {
                        const pid = paragraphInfo.id;
                        const isVerse = paragraphInfo.isVerse; // Supposée propriété dans paragraphInfo

                        // NOTE: 'paragraphsData' doit être accessible (variable globale ou passée en argument)
                        const paragraphData = selMap().get(paragraphInfo.key ?? pid);
                        if (!paragraphData) return;

                        const { wordAndPunctTokens } = paragraphData;

                        const idxFirst = wordAndPunctTokens.indexOf(firstEl);
                        const idxLast = wordAndPunctTokens.indexOf(lastEl);

                        // 🔒 Si un token n'est pas trouvé → sécurité
                        if (idxFirst === -1 || idxLast === -1) {
                            console.error(`❌ Token(s) not found in paragraph ${pid}`, {
                                firstEl,
                                lastEl
                            });
                            return;
                        }

                        // ✅ Toujours ordonner
                        const startIdx = Math.min(idxFirst, idxLast);
                        const endIdx = Math.max(idxFirst, idxLast);

                        blockRangesArray.push({
                            BlockType: isVerse ? 2 : 1, // Assurez-vous que isVerse est bien géré
                            Identifier: pid,
                            StartToken: startIdx,
                            EndToken: endIdx,
                        });
                    }
                    targets.forEach(element => {
                        // NOTE: 'getTheFirstTargetParagraph' doit retourner { id, isVerse, ... }
                        const info = getTheFirstTargetParagraph(element);
                        if (!info) return;

                        // Appliquer le style au token immédiatement
                        element.classList.add(newClass);
                        // NOTE: 'blockRangeAttr' et 'currentGuid' doivent être accessibles
                        element.setAttribute(blockRangeAttr, currentGuid);

                        // Les espaces (.escape) sont colorés mais ne sont jamais le début / la fin d'un range
                        if (element.classList.contains('escape')) return;

                        // Logique de regroupement
                        if ((info.key ?? info.id) !== currentParagraphId) {
                            // S'il y avait un paragraphe précédent, on sauvegarde le blockRange
                            if (firstTarget && lastTarget) {
                                // Appel : utilisation de la fonction déplacée
                                addBlockRangeForParagraph(firstTarget, lastTarget, currentParagraphInfo, blockRangesToSend);
                            }

                            // On commence un nouveau paragraphe
                            currentParagraphId = info.key ?? info.id;
                            currentParagraphInfo = info;
                            firstTarget = element;
                            lastTarget = element;
                        } 
                        else {
                            // Même paragraphe, on met à jour la fin
                            lastTarget = element;
                        }
                    });

                    // Enregistrer le dernier paragraphe
                    if (firstTarget && lastTarget) {
                        // Appel : utilisation de la fonction déplacée
                        addBlockRangeForParagraph(firstTarget, lastTarget, currentParagraphInfo, blockRangesToSend);
                    }


                    // Appel unique à Flutter pour tous les blockRanges
                    const finalColorIndex = getColorIndex(styleIndex);
                    // NOTE: 'window.webview_plus' doit être accessible
                    window.webview_plus.callHandler('addBlockRanges', currentGuid, styleIndex, finalColorIndex, blockRangesToSend, selLocationFor(getTheFirstTargetParagraph(targets[0])));
                    recordHighlightAdded(currentGuid, replacedSnapshots);
                    removeAllSelected();
                } 
                else {
                    // --- LOGIQUE DE CHANGEMENT DE COULEUR POUR LE BLOCKRANGE EXISTANT ---
                    // NOTE: 'changeBlockRangeStyle' et 'blockRangeAttr' doivent être accessibles
                    changeBlockRangeStyle(target.getAttribute(blockRangeAttr), styleIndex, colorIndex);
                }

                currentStyleIndex = styleIndex;
                closeToolbar(); // Supposée fonction pour fermer la toolbar principale
            });

            colorToolbar.appendChild(colorButton);
        });

        return colorToolbar;
    }

    // --- Événement de clic sur le bouton principal (immédiat) ---
    button.addEventListener('click', (e) => {
        e.stopPropagation();

        const colorToolbar = createColorToolbar();
    
        // 1. D'abord on l'ajoute (invisible ou hors écran si tu veux, mais présent)
        document.body.appendChild(colorToolbar); 
        
        // 2. Maintenant offsetWidth fonctionnera et la barre sera bien placée
        positionElementOverTargets(colorToolbar, targets);
        
        colorToolbar.style.opacity = '1';
        styleToolbar.style.opacity = '0';
    });

    return button;
}

function positionElementOverTargets(element, targets) {
    // 1. Calcul de la zone occupée par les cibles (le texte sélectionné)
    let minLeft = Infinity;
    let maxRight = -Infinity;
    let minTop = Infinity;
    let maxBottom = -Infinity;

    targets.forEach(el => {
        const rect = el.getBoundingClientRect();
        minLeft = Math.min(minLeft, rect.left);
        maxRight = Math.max(maxRight, rect.right);
        minTop = Math.min(minTop, rect.top);
        maxBottom = Math.max(maxBottom, rect.bottom);
    });

    const scrollX = window.scrollX;
    const scrollY = window.scrollY;
    const viewportWidth = window.innerWidth;
    const viewportHeight = window.innerHeight;
    const margin = 10; // Marge de sécurité par rapport aux bords de l'écran

    // Une seule ligne : si les boutons ne tiennent pas, la barre se fait défiler. La marge intérieure évite que
    // le premier et le dernier soient coupés au bord.
    element.style.position = 'absolute';
    element.style.left = '0px';
    element.style.width = 'max-content';
    element.style.maxWidth = `${viewportWidth - 2 * margin}px`;
    element.style.boxSizing = 'border-box';
    element.style.flexWrap = 'nowrap';
    element.style.overflowX = 'auto';
    element.style.padding = '0';
    element.style.touchAction = 'pan-x';
    element.style.height = 'auto';
    // Marge seulement si la barre défile (dernier bouton non coupé) ; sinon elle épouse ses boutons
    if (element.scrollWidth > element.clientWidth) element.style.padding = '0 6px';

    // 2. Dimensions de la barre (on s'assure qu'elle est mesurable)
    const elementWidth = element.offsetWidth || 280; 
    const toolbarHeight = element.offsetHeight || 45;
    const safetyMargin = 10;

    // 3. Calcul du centre idéal horizontal
    let idealCenter = minLeft + (maxRight - minLeft) / 2 + scrollX;

    // Limites gauche et droite autorisées
    const minAllowedLeft = scrollX + margin;
    const maxAllowedLeft = scrollX + viewportWidth - elementWidth - margin;

    // Calcul du "left" final (en tenant compte du futur translateX(-50%))
    let finalLeft = idealCenter;
    const halfWidth = elementWidth / 2;

    if (finalLeft - halfWidth < minAllowedLeft) {
        finalLeft = minAllowedLeft + halfWidth;
    } else if (finalLeft + halfWidth > scrollX + viewportWidth - margin) {
        finalLeft = (scrollX + viewportWidth - margin) - halfWidth;
    }

    // --- Logique verticale anti-débordement intelligente ---
    const topBarHeight = appBarHeight || 0;
    const bottomBarHeight = bottomNavBarHeight || 0;

    // Zones limites de visibilité à l'écran (coordonnées relatives au viewport)
    const minVisibleY = topBarHeight + safetyMargin;
    const maxVisibleY = viewportHeight - bottomBarHeight - safetyMargin;

    let finalTop;

    // Option A : Essayer au-dessus du paragraphe
    const topOfSelection = minTop - toolbarHeight - safetyMargin;
    // Option B : Essayer en dessous du paragraphe
    const bottomOfSelection = maxBottom + safetyMargin;

    if (topOfSelection >= minVisibleY) {
        // Il y a de la place au-dessus
        finalTop = topOfSelection + scrollY;
    } else if (bottomOfSelection + toolbarHeight <= maxVisibleY) {
        // Pas de place au-dessus, mais il y en a en-dessous
        finalTop = bottomOfSelection + scrollY;
    } else {
        // CAS CRITIQUE : Le paragraphe dépasse en haut ET en bas de l'écran.
        // On affiche la toolbar directement sur la partie visible de l'écran (collée en haut de la zone visible).
        finalTop = minVisibleY + scrollY;
    }

    // Appliquer les styles de positionnement
    element.style.position = 'absolute';
    element.style.left = `${finalLeft}px`;
    element.style.top = `${finalTop}px`;
    element.style.transform = 'translateX(-50%)'; 
    element.style.zIndex = '2000';
}

function closeToolbar(article = pageCenter) {
    const toolbars = document.querySelectorAll('.toolbar');

    if (toolbars.length === 0) return false;

    let actionPrise = false;

    toolbars.forEach(toolbar => {
        // Si elle est déjà en train de fermer, on ignore
        if (toolbar.dataset.status === 'closing') return;

        // On marque la toolbar comme "en cours de fermeture"
        toolbar.dataset.status = 'closing';
        actionPrise = true;
        if (SEL_DEBUG) console.log('[JWSEL] toolbar fermée après ' + (Date.now() - (toolbar.__createdAt || 0)) + ' ms\n' + new Error().stack);

        restoreOpacity(article);

        toolbar.style.transition = "opacity 0.15s ease-out";
        toolbar.style.opacity = '0';
        toolbar.style.pointerEvents = 'none';

        setTimeout(() => {
            toolbar.remove();
        }, 150);
    });
    flushDialogRefresh();

    return actionPrise;
}

function removeAllSelected() {
    // 2. Reset des variables d'état
    firstLongPressTarget = null;
    lastLongPressTarget = null;
    toggleSelection(false);
    isSelecting = false;
    currentGuid = '';
    pressTimer = null;
    setLongPressing(false);

    if(isDesktop) {
        const selection = window.getSelection();
        if (!selection || selection.isCollapsed) {
            return false;
        }

        // 3. Supprimer les sélections
        window.getSelection().removeAllRanges();
    }
    else {
        // 1. Récupérer tous les éléments sélectionnés
        const selectedElements = Array.from((selCtx ? selCtx.root : pageCenter).querySelectorAll('.selected'));
        
        // Si rien n'est sélectionné, on s'arrête là
        if (selectedElements.length === 0) return false;
    
        selectedElements.forEach(el => {
            // Retirer la classe de sélection
            el.classList.remove('selected');

            // Chercher et supprimer les handles (.handle-left, .handle-right)
            // On utilise querySelectorAll au cas où plusieurs handles traînent
            const handles = el.querySelectorAll('.handle');
            handles.forEach(handle => handle.remove()); // ← fonctionne à nouveau
        });
    }

    return true;
}

// Sélectionne tout l'article (page ou dialog) où se trouve la sélection en cours.
// Dans un verset biblique, la sélection reste limitée au verset (comme pour les poignées).
function selectWholeArticle(anchor) {
    anchor = anchor || selectionStartTarget || selectionEndTarget;
    if (!anchor) return;

    let tokens;
    if (verseKeyOf(anchor)) {
        tokens = versesElementsOf(anchor).flatMap(v => Array.from(v.querySelectorAll('.word, .punctuation')));
    } else {
        const root = selCtx ? selCtx.root : (anchor.closest('article') || pageCenter);
        tokens = Array.from(root.querySelectorAll('.word, .punctuation'));
    }
    if (tokens.length === 0) return;
    const first = tokens[0];
    const last = tokens[tokens.length - 1];

    closeToolbar();

    if (isDesktop) {
        const range = document.createRange();
        range.setStartBefore(first);
        range.setEndAfter(last);
        const sel = window.getSelection();
        sel.removeAllRanges();
        sel.addRange(range);
        showSelectedToolbar();
        return;
    }

    selectionStartTarget = first;
    selectionEndTarget = last;
    isSelecting = true;
    updateCurrentSelectionStyle();
    repositionHandles();
    showSelectedToolbar();
}

function createToolbarBase({targets, blockRangeId, isSelected, target, whenCreateBlockRanges}) {
    if (!targets || targets.length === 0) return;

    // 1. Créer l'élément de la toolbar
    const toolbar = document.createElement('div');
    toolbar.classList.add('toolbar');
    
    if (isSelected) {
        toolbar.classList.add('selected');
    } 
    else {
        toolbar.setAttribute(blockRangeAttr, blockRangeId);
    }

    // 2. L'ajouter au DOM immédiatement (nécessaire pour mesurer sa taille)
    document.body.appendChild(toolbar);
    toolbar.__createdAt = Date.now();
    try { toolbar.__scrollAnchor = (typeof pageCenter !== 'undefined' && pageCenter) ? pageCenter.scrollTop : undefined; } catch (_) {}
    if (SEL_DEBUG) console.log('[JWSEL] toolbar créée', { dialog: !!selCtx, isSelected, targets: targets.length });

    // 3. Construire le contenu de la toolbar (boutons, etc.)
    toolbar.appendChild(createToolbarButtonColor(0, targets, target, toolbar, isSelected));
    toolbar.appendChild(createToolbarButtonColor(1, targets, target, toolbar, isSelected));
    toolbar.appendChild(createToolbarButtonColor(2, targets, target, toolbar, isSelected));

    const paragraphInfo = getTheFirstTargetParagraph(target);
    if (!paragraphInfo) {
        if (SEL_DEBUG) console.log('[JWSEL] paragraphe introuvable pour la cible', { dialog: !!selCtx, text: target?.textContent, parent: target?.parentElement?.outerHTML?.slice(0, 200) });
        closeToolbar();
        return;
    }
    const id = paragraphInfo.id;
    const isVerse = paragraphInfo.isVerse;
    const paragraphsMap = new Map();

    Array.from(targets).forEach(elem => {
        // --- MODIFICATION ICI ---
        // Si l'élément a la classe 'escape', on force un espace.
        // Sinon, on prend son texte normal.
        const text = elem.classList.contains('escape') ? ' ' : elem.textContent.trim();
        
        // On ignore les éléments vides (sauf si c'est notre espace forcé qui fait une longueur de 1)
        if (text.length === 0) return; 

        // On récupère les infos du paragraphe pour CHAQUE élément
        const paragraphInfo = getTheFirstTargetParagraph(elem);
        if (!paragraphInfo) return;
        const id = paragraphInfo.id;

        // On regroupele texte par l'identifiant unique du paragraphe
        if (!paragraphsMap.has(id)) {
            paragraphsMap.set(id, []);
        }
        paragraphsMap.get(id).push(text);
    });

    // On joint les mots de chaque paragraphe, puis on joint les paragraphes
    // Note : .join(' ') va naturellement fusionner les espaces consécutifs sans créer de bugs
    const finalResult = Array.from(paragraphsMap.values())
    .map(target => target.join('')) 
    .join('\n\n');

    const finalResultSearch = Array.from(paragraphsMap.values())
    .map(target => target.join('')) 
    .join('  ');

    const buttons = [
        ['jwi-note-plus', () => isSelected ? addNote(paragraphInfo, id, isVerse, finalResult) : addNoteWithBlockRange(finalResult, target, blockRangeId)],
        ...(!isSelected && blockRangeId ? [['jwi-trash', () => removeBlockRange(blockRangeId)]] : []),
        ['jwi-document-stack', () => callHandler('copyText', { text: finalResult })],
        ['jwi-magnifying-glass', () => callHandler('search', { query: finalResultSearch })],
        ...(isSelected ? [['jwi-square-stack-border-dashed', () => selectWholeArticle(target)]] : [])
    ];

    buttons.forEach(([icon, handler]) => toolbar.appendChild(createToolbarButton(icon, handler)));

    // 4. POSITIONNEMENT MAGIQUE (utilise la fonction partagée)
    // Cette fonction gère maintenant l'anti-débordement à gauche et à droite
    positionElementOverTargets(toolbar, targets);

    // 5. Apparition fluide
    toolbar.style.opacity = '1';

    // --- Logique de suppression automatique (inchangée) ---
    if (whenCreateBlockRanges && !isDesktop) {
        let autoRemoveTimer = setTimeout(() => {
            if (toolbar.parentNode) {
                toolbar.style.transition = "opacity 0.3s ease-out";
                toolbar.style.opacity = '0';
                toolbar.style.pointerEvents = 'none';
                setTimeout(() => toolbar.remove(), 300);
            }
        }, 3000);
    
        toolbar.addEventListener('mouseenter', () => clearTimeout(autoRemoveTimer));
    }
}

function showToolbarBlockRange(target, blockRangeId, whenCreateBlockRanges) {
    // Uniquement dans le conteneur actif (page centrale ou dialog) : le même GUID peut exister ailleurs
    // (pages voisines, autre dialog) où il n'y a pas de table de paragraphes correspondante.
    const targets = (selCtx ? selCtx.root : pageCenter).querySelectorAll(`[${blockRangeAttr}="${blockRangeId}"]`);
    if (targets.length === 0) {
        if (SEL_DEBUG) console.log('[JWSEL] showToolbarBlockRange : aucun élément', { blockRangeId, dialog: !!selCtx, inDocument: document.querySelectorAll(`[${blockRangeAttr}="${blockRangeId}"]`).length });
        return;
    }

    createToolbarBase({
        targets,
        blockRangeId,
        isSelected: false,
        target,
        whenCreateBlockRanges
    });
}

function showSelectedToolbar() {
    const targets = getAllSelectedTargets('.word, .punctuation, .escape');
    if (targets.length === 0) return;

    createToolbarBase({
        targets,
        blockRangeId: null,
        isSelected: true,
        target: targets[0],
        whenCreateBlockRanges: false
    });
}

function showToolbar(article, paragraphInfo, pid, hasAudio, type) {
    if (article !== pageCenter) return;

    // Bible : le dialog de base défile jusqu'au verset touché
    if (type === 'verse') scrollBaseDialogToVerse(pid);

    const paragraphs = paragraphInfo.paragraphs;
    
    // 1. Gestion du focus visuel
    dimOthers(article, paragraphs);

    // 2. Création de la toolbar
    const toolbar = document.createElement('div');
    toolbar.classList.add('toolbar');
    toolbar.setAttribute('data-pid', pid);
    // On réinitialise le transform car positionElementOverTargets utilise translateX
    //toolbar.style.transform = 'none'; 

    // 3. Construction du texte pour les handlers
    let allParagraphsText = paragraphs.map(p => tokensText(Array.from(p.querySelectorAll('.word, .punctuation')))).join(' ');

    // 4. Définition des boutons selon le type
    let buttons = [];
    if (type === 'verse') {
        buttons = [
            pid !== 0 ? ['jwi-gem', () => fetchVerseInfo(paragraphs[0], pid)] : [null, null],
            ['jwi-note-plus', () => addNote(paragraphInfo, pid, true, '')],
            // Lecture personnelle : « j'ai fini à ce verset », la prochaine lecture reprend ensuite
            pid !== 0 ? ['jwi-bible-checkbox', () => callHandler('finishReading', {
                id: pid,
                bookNumber: paragraphInfo?.bookId ?? null,
                chapterNumber: paragraphInfo?.chapterId ?? null,
            })] : [null, null],
            ['jwi-bookmark', () => callHandler('bookmark', { snippet: allParagraphsText, id: pid })],
            pid !== 0 ? ['jwi-folder', () => callHandler('collect', {
                id: pid,
                isBible: true,
                snippet: allParagraphsText,
                bookNumber: paragraphInfo?.bookId ?? null,
                chapterNumber: paragraphInfo?.chapterId ?? null,
            })] : [null, null],
            ['jwi-document-stack', () => callHandler('copyText', { text: allParagraphsText })],
            ['jwi-bible-gem', () => callHandler('searchVerse', { query: pid })],
            ['jwi-persons-doorstep', () => callHandler('visit', { id: pid, isBible: true })],
            ['jwi-share', () => callHandler('share', { id: pid })],
        ];
    } 
    else if (type === 'title') {
        // Titre du chapitre (Bible) : un paragraphe. Pas de signet / partage / visite : ils ne gèrent que les versets.
        const paragraphLinksInfo = collectParagraphInfo(paragraphs);
        const hasParagraphInfo = paragraphLinksInfo.total > 0 || getParagraphNotes(pid, 1).length > 0;
        buttons = [
            hasParagraphInfo ? ['jwi-gem', () => fetchParagraphInfo(paragraphs, pid, paragraphLinksInfo, 1)] : [null, null],
            ['jwi-note-plus', () => addNote(paragraphInfo, pid, false, '')],
            ['jwi-document-stack', () => callHandler('copyText', { text: paragraphs[0].innerText })],
            ['jwi-magnifying-glass', () => callHandler('search', { query: paragraphs[0].innerText.trim() })],
        ];
    }
    else if (simplePageKind) {
        // Paroles / sous-titres : copier, partager
        const paragraphText = paragraphs[0].innerText.trim();
        buttons = [
            ['jwi-document-stack', () => callHandler('copyText', { text: paragraphText })],
            ['jwi-share', () => callHandler('shareParagraph', { id: pid, text: paragraphText })],
        ];
        // Sous-titres : ouvre la vidéo (fenêtre flottante) à l'instant de ce paragraphe.
        // Paroles : le bouton audio (jwi-headphones) est ajouté plus bas si le paragraphe a un marqueur.
        if (simplePageKind === 'subtitles') {
            buttons.push(['jwi-video', () => callHandler('playVideo', { id: pid })]);
        }
    }
    else {
        const paragraphLinksInfo = collectParagraphInfo(paragraphs);
        const hasQuestion = !isBible() && questionsTargeting(baseInfoReady.get(currentIndex), pid).length > 0; // une question vise ce paragraphe
        const hasParagraphInfo = paragraphLinksInfo.total > 0 || getParagraphNotes(pid).length > 0 || hasQuestion;
        buttons = [
            hasParagraphInfo ? ['jwi-gem', () => fetchParagraphInfo(paragraphs, pid, paragraphLinksInfo)] : [null, null],
            ['jwi-note-plus', () => addNote(paragraphInfo, pid, false, '')],
            ['jwi-bookmark', () => callHandler('bookmark', { snippet: paragraphs[0].innerText, id: pid })],
            ['jwi-folder', () => callHandler('collect', { id: pid, isBible: false, snippet: paragraphs[0].innerText })],
            ['jwi-persons-doorstep', () => callHandler('visit', { id: pid, isBible: false })],
            ['jwi-persons-bible-study', () => callHandler('bibleStudy', { id: pid, isBible: false })],
            ['jwi-share', () => callHandler('share', { id: pid })],
            ['jwi-document-stack', () => callHandler('copyText', { text: paragraphs[0].innerText })],
        ];
    }

    if (hasAudio) {
        buttons.push(['jwi-headphones', () => callHandler('playAudio', { id: pid, isBible: type === 'verse' })]);
    }

    // Document / chapitre en langue des signes (affiché en texte) : ouvre la vidéo en fenêtre flottante
    // au marqueur de ce paragraphe, comme pour les sous-titres.
    if (article === pageCenter && !simplePageKind && type !== 'title' && cachedPages[currentIndex]?.hasVideo) {
        buttons.push(['jwi-video', () => callHandler('playVideo', { id: pid, isBible: type === 'verse' })]);
    }

    // Ajout des boutons à la toolbar
    buttons.forEach(([icon, handler]) => {
        if (handler === null) return;
        toolbar.appendChild(createToolbarButton(icon, handler));
    });

    // 5. AJOUT AU DOM & POSITIONNEMENT MAGIQUE
    document.body.appendChild(toolbar);

    // On passe paragraphs (qui est un array d'éléments DOM) comme cibles
    positionElementOverTargets(toolbar, paragraphs);

    // 6. Affichage fluide
    requestAnimationFrame(() => {
        toolbar.style.opacity = '1';
    });
}

async function fetchVerseInfo(paragraph, pid, replace = false) {
    closeToolbar();
    const paragraphInfo = [...selMap().values()].find(info => info.paragraphs?.includes(paragraph));
    const location = selCtx?.location ?? {};
    const verseRequest = {
        id: pid,
        bookNumber: paragraphInfo?.bookId ?? location.bookNumber ?? null,
        chapterNumber: paragraphInfo?.chapterId ?? location.chapterNumber ?? null,
        keySymbol: location.keySymbol ?? cachedPages[currentIndex]?.keySymbol ?? null,
        mepsLanguageId: location.mepsLanguageId ?? null
    };
    const config = {
        type: 'verse-info',
        title: '…',
        article: pageCenter,
        href: `verse-info-${pid}`,
        replace,
        fetchData: () => window.webview_plus.callHandler('fetchVerseInfo', verseRequest),
        buildOptions: (data) => buildVerseInfoDialogOptions(pageCenter, data, `verse-info-${pid}`, pid, false),
        buildErrorOptions: (error) => ({
            title: 'Erreur lors du chargement des informations',
            type: 'verse-info',
            article: pageCenter,
            href: `verse-info-${pid}`,
            contentRenderer: (contentContainer) => {
                const message = document.createElement('div');
                message.style.cssText = 'padding: 16px; white-space: pre-wrap;';
                message.textContent = `Impossible de charger les informations du verset.\n${error?.message || String(error)}`;
                contentContainer.appendChild(message);

                const retryButton = document.createElement('button');
                retryButton.type = 'button';
                retryButton.textContent = 'Réessayer';
                retryButton.addEventListener('click', () => fetchVerseInfo(paragraph, pid, true));
                contentContainer.appendChild(retryButton);
            }
        })
    };
    showDialogLoading(config);
}

function animateDialogFromTo(dialog, leftFrom, topFrom, widthFrom, heightFrom, leftTo, topTo, widthTo, heightTo, animBool) {
    const rect = dialog.getBoundingClientRect();
    
    // 1. Résolution des valeurs -1 (Current)
    const fL = (leftFrom < 0) ? rect.left : leftFrom;
    const fT = (topFrom < 0) ? rect.top : topFrom;
    const fW = (widthFrom < 0) ? rect.width : widthFrom;
    const fH = (heightFrom < 0) ? rect.height : heightFrom;

    // 2. Résolution des cibles null/-1
    const tL = (leftTo == null || leftTo < 0) ? fL : leftTo;
    const tT = (topTo == null || topTo < 0) ? fT : topTo;
    const tW = (widthTo == null || widthTo < 0) ? fW : widthTo;
    const tH = (heightTo == null || heightTo < 0) ? fH : heightTo;

    // 3. Comparaison numérique (plus rapide que string "px")
    if (fL === tL && fT === tT && fW === tW && fH === tH) {
        animBool = false;
    }

    if (!isDialogAnimBool) animBool = false;

    const duration = animBool ? dialogAnimTime : 0;

    // 4. Force le reflow SEULEMENT si on va animer
    if (duration > 0) dialog.offsetHeight;

    dialog.animate(
        [
            { left: fL + "px", top: fT + "px", width: fW + "px", height: fH + "px" },
            { left: tL + "px", top: tT + "px", width: tW + "px", height: tH + "px" }
        ],
        {
            duration: duration,
            easing: "cubic-bezier(0.25, 0.8, 0.25, 1)",
            fill: "forwards"
        }
    );
}

// ─── CONSTANTS ───────────────────────────────────────────────────────────────
const SIDEBAR_BREAKPOINT = 600;

// Option « Première fenêtre bloquée » : en portrait, la fenêtre 0 est ancrée en bas (bottom sheet)
// au lieu d'être une fenêtre flottante.
let firstDialogDocked = false;

// Swipe gestures
const MIN_SWIPE_DISTANCE = 50;
const MAX_SWIPE_TIME = 300;
const MAX_SWIPE_PERPENDICULAR = 100;

// ─── STATE ───────────────────────────────────────────────────────────────────
let globalFullscreenPreference = false;
let dialogIdCounter = 0;
let baseDialog = null;

let lastDialogWindow = null;
let currentDialogWindow = null;
let currentDialogWindowNum = null;
const dialogWindowZIndexBase = 1000;
let dialogWindowZIndexToUse = dialogWindowZIndexBase;

let baseDialogTab = null;
let lastDialogTab = null;
let currentDialogTab = null;
let currentDialogTabNum = null;

let allDialogWindowsClosedOrHidden = true;
let sidebarWasVisibleBeforeHide = false;
let dialogWindowsHistory = [];

// Mode hors ligne : tant qu'un dialogue est ouvert (extrait, verset, note…), Flutter autorise
// les requêtes qu'il fait (traduction, versets WOL, images…). Notifié à l'ouverture / fermeture.
function notifyDialogSession() {
    window.webview_plus?.callHandler('dialogSession', dialogWindowsHistory.length > 0);
}
let dialogWindowsIconifiedHistory = [];
let globalSidebarModeEnabled = false;

// ─── TAILLE DE TITRE ADAPTATIVE ───────────────────────────────────────────────
// Ajuste le contenu du titre d'un dialog en fonction de la place
// réellement disponible (fenêtre flottante, sidebar ou plein écran),
// en choisissant la plus grande variante de allTitles qui rentre sur 1 ligne
// sans être coupée (cohérent avec -webkit-line-clamp: 1 sur .dialog-title-text).

// Élément invisible réutilisé pour mesurer le rendu réel d'un texte
// (même police que le titre) sans toucher au DOM visible.
let titleMeasureEl = null;
function getTitleMeasureElement() {
    if (!titleMeasureEl) {
        titleMeasureEl = document.createElement('div');
        titleMeasureEl.style.position = 'absolute';
        titleMeasureEl.style.visibility = 'hidden';
        titleMeasureEl.style.pointerEvents = 'none';
        titleMeasureEl.style.top = '-9999px';
        titleMeasureEl.style.left = '-9999px';
        // Une seule ligne, largeur naturelle (non contrainte) : on mesure la
        // largeur que le texte prendrait réellement s'il n'était pas coupé.
        titleMeasureEl.style.whiteSpace = 'nowrap';
        titleMeasureEl.style.width = 'auto';
        titleMeasureEl.style.boxSizing = 'border-box';
        document.body.appendChild(titleMeasureEl);
    }
    return titleMeasureEl;
}

// Renvoie true si "text", rendu sur une seule ligne avec la police de referenceEl,
// tient dans la largeur actuellement disponible de referenceEl.
function doesTitleFitOnOneLine(text, referenceEl) {
    if (!text || !referenceEl) return false;

    // 1. On récupère le wrapper parent (.dialog-title-nav-wrapper)
    const wrapper = referenceEl.parentElement;
    if (!wrapper) return false;

    const wrapperWidth = wrapper.clientWidth;
    if (!wrapperWidth) return false;

    // 2. On calcule l'espace consommé par les autres éléments fixes (chevrons, bouton close)
    let occupiedWidth = 0;
    
    // Récupérer le gap défini dans le flex (ex: 8px)
    const computedWrapper = window.getComputedStyle(wrapper);
    const gap = parseFloat(computedWrapper.gap) || 0;
    let visibleChildrenCount = 0;

    Array.from(wrapper.children).forEach(child => {
        // On ne mesure pas le titre lui-même, seulement ses frères visibles
        if (child !== referenceEl && window.getComputedStyle(child).display !== 'none') {
            occupiedWidth += child.getBoundingClientRect().width;
            visibleChildrenCount++;
        }
    });

    // On ajoute les gaps entre chaque élément visible
    if (visibleChildrenCount > 0) {
        occupiedWidth += (visibleChildrenCount * gap);
    }

    // Largeur physique réellement disponible pour le titre dans le DOM
    const availableWidth = wrapperWidth - occupiedWidth;

    // 3. Mesure du texte candidat à l'aide de l'élément invisible
    const computed = window.getComputedStyle(referenceEl);
    const measureEl = getTitleMeasureElement();
    measureEl.style.fontFamily = computed.fontFamily;
    measureEl.style.fontSize = computed.fontSize;
    measureEl.style.fontWeight = computed.fontWeight;
    measureEl.style.fontStyle = computed.fontStyle;
    measureEl.style.letterSpacing = computed.letterSpacing;
    measureEl.style.textTransform = computed.textTransform;
    measureEl.textContent = text;

    // +1px de marge de sécurité pour les arrondis de sous-pixels
    return measureEl.scrollWidth <= availableWidth + 1;
}

function updateDialogTitleContent(dialogElement, tab) {
    if (!dialogElement) return;
    const titleEl = dialogElement._zones?.title;
    if (!titleEl) return;

    // Sécurisation : on récupère allTitles
    const allTitles = tab?.options?.allTitles;

    // Si allTitles n'existe pas du tout, on s'arrête ici
    if (!allTitles) return;

    // Variantes disponibles, classées de la plus grande à la plus petite.
    // On ignore directement celles qui ne sont pas fournies.
    const candidates = [allTitles.large, allTitles.medium, allTitles.small].filter(Boolean);
    if (candidates.length === 0) return;

    // On essaie chaque variante en partant de la plus grande : la première qui
    // tient sur 1 ligne dans l'espace disponible est retenue.
    // Si aucune ne rentre (texte vraiment trop long pour la place dispo), on garde
    // la plus petite par défaut — le CSS (ellipsis) prendra le relais visuellement.
    let chosenTitle = candidates[candidates.length - 1];
    for (const candidate of candidates) {
        if (doesTitleFitOnOneLine(candidate, titleEl)) {
            chosenTitle = candidate;
            break;
        }
    }

    // Met à jour le texte du titre si une variante a été trouvée
    if (chosenTitle && titleEl.textContent !== chosenTitle) {
        titleEl.textContent = chosenTitle;
    }
}

function updateAllDialogTitleFontSizes() {
    dialogWindowsHistory.forEach(win => {
        if (win && win.dialogElement) {
            win.tabs.forEach(tab => {
                updateDialogTitleContent(win.dialogElement, tab);
            });
        }
    });
}

// Une seule fenêtre visible : aucune n'est mise « active » visuellement (classe sur <body>, lue par le CSS)
function refreshSingleDialogState() {
    const visibleCount = dialogWindowsHistory.filter(w => w && w.isVisible).length;
    document.body.classList.toggle('jw-single-dialog', visibleCount <= 1);
}

// ─── DialogWindows CLASS (LOGIQUE UNIQUE ET FOCUS ROBUSTE) ───────────────────
class DialogWindows {
    constructor(num) {
        this.numWin = num;
        this.isVisible = false;
        this.hasBaseNote = false;
        this.isActiveWindow = true;
        this.zIndex = dialogWindowZIndexToUse++;
        
        // États de la fenêtre
        this.currState = 1; // 1=Normal, 2=Personal, 3=Iconified, 4=Fullscreen
        this.requestedState = 0;
        this.lastState = 0;
        this.lastPNState = 1;

        // Tailles et Positions géométriques par défaut
        this.winLeft = 100 + (num * 25);
        this.winTop = 100 + (num * 25);
        this.winWidth = 450;
        this.winHeight = 500;
        
        this.lastPortLeft = null; this.lastPortTop = null; this.lastPortWidth = null; this.lastPortHeight = null;
        this.lastLandLeft = null; this.lastLandTop = null; this.lastLandWidth = null; this.lastLandHeight = null;
        
        this.numIconifiedWin = -1;
        this.currentNumTab = null;
        this.tabs = [];

        // ÉLÉMENT DOM UNIQUE ASSOCIÉ À LA FENÊTRE
        this.dialogElement = null; 
        this._dragResizeInitialized = false;
        this.needsResizeTextAreas = false;
    }

    isFullscreen() { return this.currState === 4; }
    isIconified() { return this.currState === 3; }
    isPersonnalWindow() { return this.currState === 2; }
    isNormalWindow() { return this.currState === 1; }

    setFullscreen() { this.lastState = this.currState; this.currState = 4; }
    setIconified() { this.lastState = this.currState; this.currState = 3; }
    setPersonnalWindow() { this.lastState = this.currState; this.currState = 2; }
    setNormalWindow() { this.lastState = this.currState; this.currState = 1; }

    setFullscreenRequested() { this.requestedState = 4; }
    setIconifiedRequested() { this.requestedState = 3; }
    setPersonnalWindowRequested() { this.requestedState = 2; }
    setNormalWindowRequested() { this.requestedState = 1; }
    setLastPNStateRequested() { this.requestedState = this.lastPNState || 1; }

    isSidebarMode() { 
        return this.numWin === 0 && window.innerWidth >= SIDEBAR_BREAKPOINT; 
    }

    // Première fenêtre « bloquée » : ancrée en bas de l'écran (portrait), redimensionnable par la poignée
    // `dockedUser` (null = suit l'option) : choix fait par double-clic sur le titre, valable pour cette fenêtre.
    isDockedMode() {
        const wanted = this.dockedUser ?? firstDialogDocked;
        return wanted && this.numWin === 0 && window.innerWidth < SIDEBAR_BREAKPOINT
            && !this.isFullscreen() && !this.isIconified();
    }

    // Double-clic sur le titre (mobile, portrait, première fenêtre) : bascule fenêtre flottante <-> bloquée en bas.
    // Ne concerne PAS la barre latérale classique (écran large).
    canToggleDocked() {
        return this.numWin === 0 && window.innerWidth < SIDEBAR_BREAKPOINT && !this.isFullscreen() && !this.isIconified();
    }

    toggleDocked() {
        const el = this.dialogElement;
        if (!el || !this.canToggleDocked()) return;
        this.dockedUser = !this.isDockedMode();

        if (this.dockedUser) {
            this._applyDockedStyles();
        } else {
            this._clearDockedStyles();
            // Géométrie de fenêtre flottante : celle mémorisée, sinon centrée dans l'espace visible
            const { top, bottom } = this._dockedInsets();
            const available = Math.max(150, window.innerHeight - top - bottom);
            const defaultPos = 100 + (this.numWin * 25);
            if (this.winLeft === defaultPos && this.winTop === defaultPos) {
                this.winWidth = Math.min(window.innerWidth * 0.8, 450);
                this.winHeight = Math.min(available * 0.8, 500);
                this.winLeft = Math.max(0, (window.innerWidth - this.winWidth) / 2);
                this.winTop = top + (available - this.winHeight) / 2;
            }
            const rect = this.getRect();
            el.style.position = 'fixed';
            el.style.display = 'flex';
            el.style.width = `${rect.width}px`;
            el.style.height = `${rect.height}px`;
            el.style.left = `${rect.left}px`;
            el.style.top = `${rect.top}px`;
        }
        resizeElements(el);
        fitAllTextareas(el._zones.contentContainer);
        updateDialogTitleContent(el, this.getCurrentTab());
    }

    // Marges haute/basse du bottom sheet : sans barres (app bar / bottom nav masquées), il va tout en haut / tout en bas
    // `ignoreKeyboard` : pour mémoriser une hauteur « normale » (dockedHeight) qui ne doit pas rétrécir à cause du clavier
    _dockedInsets(ignoreKeyboard = false) {
        // Part des barres encore visible (progressive : suit le scroll en continu)
        const r = progressiveBars ? barsProgress : (controlsVisible ? 1 : 0);
        const kb = ignoreKeyboard ? 0 : keyboardInsetFor(this.dialogElement);
        return {
            top: barsInsetTop(r),
            // Clavier ouvert (saisie dans la feuille) : elle se pose juste au-dessus de lui
            bottom: Math.max(barsInsetBottom(r), kb),
        };
    }

    // Replace la fenêtre au-dessus du clavier tant que l'on y saisit du texte ; la remet à sa place ensuite.
    applyKeyboardInset() {
        const el = this.dialogElement;
        if (!el || !this.isVisible || this.isIconified()) return;

        // Bottom sheet : _dockedInsets() intègre déjà le clavier (bas, hauteur max)
        if (this.isDockedMode() && el.classList.contains('is-docked')) {
            this._resetKeyboardShift();
            this.followBarsProgress();
            // Saisie dans la feuille : on (ré)impose la grande marge basse (barres + clavier). Les changements de
            // géométrie de la feuille (clavier, barres) la remettaient à la valeur normale et le texte de la note
            // se retrouvait sous la zone visible.
            const cc = el._zones?.contentContainer;
            if (cc && isEditingText() && cc.contains(document.activeElement)) {
                const pad = `${getDynamicBottomPadding(350)}px`;
                if (cc.style.paddingBottom !== pad) cc.style.paddingBottom = pad;
                requestEnsureCaretVisible();
            }
            return;
        }
        // Barre latérale / plein écran : leur contenu défile, ensureCaretVisible() amène le curseur au-dessus du clavier
        if (this.isSidebarMode() || this.isFullscreen()) { this._resetKeyboardShift(); return; }

        // Fenêtre flottante : on la remonte (et on la raccourcit si besoin) pour qu'elle reste au-dessus du clavier
        const kb = keyboardInsetFor(el);
        if (!kb) { this._resetKeyboardShift(); return; }

        const r = progressiveBars ? barsProgress : (controlsVisible ? 1 : 0);
        const topLimit = barsInsetTop(r);
        const visibleBottom = visibleBottomY() - 8;
        const shiftNow = el._kbShift || 0;
        const baseTop = el.getBoundingClientRect().top + shiftNow;
        const h = el.offsetHeight;
        const availH = Math.max(150, visibleBottom - topLimit);

        let shift;
        if (h > availH) {
            el.style.maxHeight = `${availH}px`;
            shift = baseTop - topLimit;
        } else {
            el.style.maxHeight = '';
            shift = Math.min(Math.max(0, baseTop + h - visibleBottom), Math.max(0, baseTop - topLimit));
        }
        shift = Math.max(0, Math.round(shift));
        el._kbShift = shift;
        el.style.translate = shift ? `0px ${-shift}px` : '';
        el._kbShiftActive = true;
    }

    _resetKeyboardShift() {
        const el = this.dialogElement;
        if (!el || !el._kbShiftActive) return;
        el._kbShiftActive = false;
        el._kbShift = 0;
        el.style.translate = '';
        if (!el.classList.contains('is-docked')) el.style.maxHeight = '';
    }

    // Suit les barres pendant le scroll : la feuille monte / descend avec la bottom nav (comme la sidebar)
    followBarsProgress() {
        const el = this.dialogElement;
        if (!el || !this.isVisible || !this.isDockedMode() || !el.classList.contains('is-docked')) return;
        const { top, bottom } = this._dockedInsets();
        const available = Math.max(120, window.innerHeight - top - bottom);
        el.style.bottom = `${bottom}px`;
        el.style.maxHeight = `${available}px`;
        // Saisie (clavier ouvert) : la feuille s'agrandit jusqu'au clavier, même si elle était petite, pour que la
        // note en cours d'écriture ne soit jamais sous le clavier. Sa hauteur « normale » (dockedHeight) est conservée
        // et revient à la fermeture du clavier.
        const typing = keyboardInsetFor(el) > 0;
        if (!typing) this._kbUserSized = false;
        // Si l'utilisateur a lui-même redimensionné la feuille PENDANT la saisie (poignée), on respecte sa hauteur :
        // avant, la feuille était remise à la hauteur maximale à chaque événement du clavier / des barres.
        const wanted = (typing && !this._kbUserSized) ? available : this.dockedHeight;
        if (wanted > available) el.style.height = `${available}px`;
        else if (el.style.height !== `${wanted}px`) el.style.height = `${wanted}px`;
    }

    // Hauteur minimale du bottom sheet : la poignée + l'en-tête de la fenêtre (le contenu peut être entièrement replié)
    _dockedMinHeight() {
        const el = this.dialogElement;
        const header = el?._zones?.header;
        const handle = el?.querySelector('.dialog-dock-handle');
        // Poignée + en-tête exactement (+ 1px de bordure haute) : plus aucun morceau de contenu visible dessous
        const h = (header?.offsetHeight || 45) + (handle?.offsetHeight || 22) + 1;
        return Math.max(60, h);
    }

    // Applique la géométrie « bottom sheet » : pleine largeur, collée au-dessus de la barre de navigation
    _applyDockedStyles() {
        const el = this.dialogElement;
        if (!el) return;
        const { top, bottom } = this._dockedInsets(true);   // hauteur « normale » : sans le clavier
        const available = Math.max(150, window.innerHeight - top - bottom);
        if (!this.dockedHeight) this.dockedHeight = Math.round(available * 0.5);
        const h = Math.min(Math.max(this.dockedHeight, this._dockedMinHeight()), available);
        this.dockedHeight = h;

        el.classList.add('is-docked');
        el.style.display = 'flex';
        el.style.position = 'fixed';
        // left/right à 0 (et non width:100vw) : bords exacts de l'écran, sans dépassement ni décalage
        el.style.left = '0px';
        el.style.right = '0px';
        el.style.top = 'auto';
        el.style.bottom = `${bottom}px`;
        el.style.width = 'auto';
        el.style.maxWidth = 'none';
        el.style.backgroundColor = 'var(--dialog-bg)';
        el.style.height = `${h}px`;
        el.style.maxHeight = `${available}px`;
        el.style.margin = '0px';
        el.style.transform = 'none';
        el.style.visibility = 'visible';

        if (!this._openAnimated) {
            this._openAnimated = true;
            playDialogOpenAnimation(el, 'dock');
        }

        // Saisie en cours dans la feuille : on la garde au-dessus du clavier
        if (keyboardInsetFor(el)) this.followBarsProgress();
    }

    // Ajuste la hauteur de la feuille au contenu (verset...), avec un maximum de 1/2 de l'espace disponible.
    // Systématique à chaque nouveau contenu, même si l'utilisateur avait agrandi la feuille avant : elle ne garde pas
    // une grande taille de « fenêtre » pour un petit verset. Le geste de la poignée vaut jusqu'au contenu suivant.
    _autoFitDocked(force) {
        const el = this.dialogElement;
        if (!el || !this.isDockedMode()) return;
        const min = this._dockedMinHeight();

        const { top, bottom } = this._dockedInsets(true);
        const available = Math.max(150, window.innerHeight - top - bottom);
        const zones = el._zones;
        const handleH = el.querySelector('.dialog-dock-handle')?.offsetHeight || 0;
        const natural = handleH + zones.header.offsetHeight + zones.contentContainer.scrollHeight + 1;
        const h = Math.round(Math.min(Math.max(natural, min), available / 2));

        this.dockedHeight = h;
        this.dockedUserSized = false;
        el.style.height = `${h}px`;
    }

    // Retour à la géométrie d'une fenêtre flottante normale
    _clearDockedStyles() {
        const el = this.dialogElement;
        if (!el || !el.classList.contains('is-docked')) return;
        el.classList.remove('is-docked');
        el.style.bottom = 'auto';
        el.style.right = '';
        el.style.backgroundColor = '';
        el.style.maxWidth = '';
        el.style.maxHeight = '';
    }

    // Poignée / en-tête : glisser vers le haut agrandit la fenêtre jusqu'en haut, comme un bottom sheet
    _initDockDrag() {
        const el = this.dialogElement;
        if (!el || el._dockDragInit) return;
        el._dockDragInit = true;
        const handle = el.querySelector('.dialog-dock-handle');
        const header = el._zones.header;
        let startY = 0, startH = 0, active = false, closing = false;
        const CLOSE_DRAG_PX = 80; // distance de glissement sous la hauteur minimale qui déclenche la fermeture

        const onDown = (e) => {
            if (!this.isDockedMode()) return;
            if (e.target.closest('.dialog-controls') || e.target.closest('.dialog-title-nav-wrapper button')) return;
            active = true;
            startY = e.clientY;
            startH = el.offsetHeight;
            e.currentTarget.setPointerCapture?.(e.pointerId);
            e.preventDefault();
        };
        const onMove = (e) => {
            if (!active) return;
            const { top, bottom } = this._dockedInsets();
            const available = Math.max(150, window.innerHeight - top - bottom);
            const min = this._dockedMinHeight();
            const raw = startH + (startY - e.clientY);
            const h = Math.min(Math.max(raw, min), available);
            this.dockedHeight = h;
            if (keyboardInsetFor(el) > 0) this._kbUserSized = true;   // redimensionnement pendant la saisie : à respecter
            el.style.height = `${h}px`;
            // En tirant plus bas que la hauteur minimale, la feuille suit le doigt vers le bas ;
            // au-delà de CLOSE_DRAG_PX elle se fermera au relâchement.
            const pulled = Math.max(0, min - raw);
            el.style.transform = pulled > 0 ? `translateY(${pulled}px)` : 'none';
            closing = pulled > CLOSE_DRAG_PX;
            el.style.opacity = closing ? '0.6' : '';
        };
        const onUp = (e) => {
            if (!active) return;
            active = false;
            e.currentTarget.releasePointerCapture?.(e.pointerId);
            el.style.transform = 'none';
            el.style.opacity = '';
            // Baissé très fort : on ferme la fenêtre (comme la croix)
            if (closing) {
                closing = false;
                this.iconifyDialogWindow();
                return;
            }
            const { top, bottom } = this._dockedInsets();
            const available = Math.max(150, window.innerHeight - top - bottom);
            // Hauteur choisie par l'utilisateur : plus d'auto-ajustement, sauf s'il replie la feuille tout en bas
            this.dockedUserSized = this.dockedHeight > this._dockedMinHeight() + 4;
            this._collapsedLinkTaps = 0;
            // Aimantation : presque en haut → tout en haut
            if (this.dockedHeight > available * 0.85) {
                this.dockedHeight = available;
                el.style.height = `${available}px`;
            }
            resizeElements(el);
            fitAllTextareas(el._zones.contentContainer);
            updateDialogTitleContent(el, this.getCurrentTab());
        };

        for (const target of [handle, header]) {
            if (!target) continue;
            target.addEventListener('pointerdown', onDown);
            target.addEventListener('pointermove', onMove);
            target.addEventListener('pointerup', onUp);
            target.addEventListener('pointercancel', onUp);
        }
    }

    ensureDialogElementCreated() {
        if (this.dialogElement) return this.dialogElement;

        // S'assurer de la présence du conteneur de barre des tâches en bas de l'écran
        if (!document.getElementById('dialog-taskbar-container')) {
            const taskbar = document.createElement('div');
            taskbar.id = 'dialog-taskbar-container';
            document.body.appendChild(taskbar);
        }

        const dialogElement = document.createElement('div');
        dialogElement.className = 'universal-dialog-window';
        dialogElement.style.position = 'fixed';
        dialogElement.style.display = 'none';
        dialogElement.style.zIndex = this.zIndex;

        // =====================================================================

        dialogElement.innerHTML = `
            <div class="dialog-dock-handle"></div>
            <div class="dialog-header-zone">
                <div class="dialog-title-nav-wrapper" style="display: flex; align-items: center; gap: 8px; flex: 1; overflow: hidden;">
                    <button class="jwf-jw-icons-all jwi-gem dialog-btn-home" style="display:none; flex-shrink:0; cursor:pointer; background:none; border:none; padding:0; font-family: jw-icons-all !important; font-size: 20px; color: var(--title-color);"></button>
                    <button class="jwf-jw-icons-all jwi-chevron-left dialog-chevron-btn dialog-prev-tab" style="font-family: jw-icons-all !important; background: none; border: none; cursor: pointer; color: var(--title-color); font-size: 18px;"></button>
                    <span class="dialog-title-text" style="font-size: 16px; overflow: hidden; text-overflow: ellipsis; white-space: nowrap;"></span>
                    <button class="jwf-jw-icons-all jwi-x dialog-tab-close-btn" style="font-size: 18px;"></button>
                    <button class="jwf-jw-icons-all jwi-chevron-right dialog-chevron-btn dialog-next-tab" style="font-family: jw-icons-all !important; background: none; border: none; cursor: pointer; color: var(--title-color); font-size: 18px;"></button>
                </div>
                <div class="dialog-controls" style="display: flex; gap: 8px; align-items: center;">
                <button class="dialog-btn-fullscreen" style="cursor:pointer; background:none; border:none; font-family: inherit; font-size: 16px; color: var(--title-color);">⛶</button>
                <button class="jwf-jw-icons-all jwi-x dialog-btn-close" style="cursor:pointer; background:none; border:none; font-family: jw-icons-all; font-size: 20px; color: var(--title-color);"></button>
                </div>
            </div>
            <div class="dialog-dynamic-content-container" style="flex: 1; overflow-y: auto; position: relative; background: var(--dialog-bg, #f7f7f5);"></div>
            <div class="dialog-resize-handle"></div>
        `;

        dialogElement._zones = {
            header: dialogElement.querySelector('.dialog-header-zone'),
            title: dialogElement.querySelector('.dialog-title-text'),
            btnPrev: dialogElement.querySelector('.dialog-prev-tab'),
            btnNext: dialogElement.querySelector('.dialog-next-tab'),
            btnTabClose: dialogElement.querySelector('.dialog-tab-close-btn'),
            contentContainer: dialogElement.querySelector('.dialog-dynamic-content-container'),
            resizeHandle: dialogElement.querySelector('.dialog-resize-handle'),
            btnClose: dialogElement.querySelector('.dialog-btn-close'),
            btnHome: dialogElement.querySelector('.dialog-btn-home'),
            btnFullscreen: dialogElement.querySelector('.dialog-btn-fullscreen')
        };

        dialogElement.addEventListener('pointerdown', () => { setDialogWindow(this.numWin); }, { passive: true });

        // Position de défilement de CHAQUE onglet (guide de recherche, verset, note...) : enregistrée en continu, au fil du défilement,
        // et pas seulement au moment de changer d'onglet (un changement par un lien, une fermeture ou un redessin la perdait).
        // Pendant le (re)dessin le contenu est remplacé et le défilement remis à 0 : ces événements-là sont ignorés.
        {
            const cc = dialogElement._zones.contentContainer;
            cc.addEventListener('scroll', () => {
                if (performance.now() < (this._scrollQuietUntil || 0)) return;
                const t = this._renderedTab;
                if (!t || t !== this.getCurrentTab() || !isRendered(cc)) return;
                t.savedScrollTop = cc.scrollTop;
                t.savedScrollIndex = currentIndex;
            }, { passive: true });
        }

        // Toute variation de taille du contenu (rotation, sidebar, plein écran...) recalcule les hauteurs de notes
        observeLayoutRoot(dialogElement._zones.contentContainer);
        trackScrollAnchor(dialogElement._zones.contentContainer);

        // MODIFICATION : Le bouton de fermeture globale iconifie desormais la fenetre en bas
        dialogElement._zones.btnClose.addEventListener('click', (e) => { 
            e.stopPropagation(); 
            this.iconifyDialogWindow(); 
        });

        let closePressTimer = null;
        let isLongPressOnClose = false;

        // Gestion du début de l'appui (Souris et Tactile)
        const startClosePress = (e) => {
            e.stopPropagation();
            isLongPressOnClose = false;
            closePressTimer = setTimeout(() => {
                isLongPressOnClose = true;
                if(this.numWin === 0) {
                    this.iconifyDialogWindow();
                    return;
                }
                this.closeDialogWindow();
                if (isDebugMode) console.log("Fenêtre fermée définitivement via appui long.");
            }, 800); // 800 millisecondes pour valider l'appui long
        };

        // Gestion de la fin de l'appui
        const endClosePress = (e) => {
            e.stopPropagation();
            clearTimeout(closePressTimer);
            
            // Si ce n'était pas un appui long, on effectue le comportement normal (Iconifier)
            if (!isLongPressOnClose && e.type === 'touchend' || e.type === 'click') {
                if (e.type === 'click' || !('ontouchstart' in window)) { 
                    this.iconifyDialogWindow();
                }
            }
        };

        // Application des écouteurs sur le bouton de fermeture
        dialogElement._zones.btnClose.addEventListener('mousedown', startClosePress);
        dialogElement._zones.btnClose.addEventListener('mouseup', endClosePress);
        dialogElement._zones.btnClose.addEventListener('touchstart', startClosePress, { passive: true });
        dialogElement._zones.btnClose.addEventListener('touchend', endClosePress, { passive: true });
        // Sécurité si la souris quitte le bouton pendant le clic
        dialogElement._zones.btnClose.addEventListener('mouseleave', () => clearTimeout(closePressTimer));
        
        dialogElement._zones.btnFullscreen.addEventListener('click', (e) => { 
            e.stopPropagation(); 
            this.fullscreenDialogWindow();
        });

        // Diamant (fenêtre du dialog de base uniquement) : retour direct au premier onglet (les notes)
        dialogElement._zones.btnHome.addEventListener('click', (e) => {
            e.stopPropagation();
            if (this.currentNumTab !== 0) this.setCurrentTab(0);
        });

        dialogElement._zones.btnTabClose.addEventListener('click', (e) => {
            e.stopPropagation();
            if (this.currentNumTab !== null) {
                this.closeTab(this.currentNumTab);
            }
        });

        dialogElement._zones.btnPrev.addEventListener('click', (e) => {
            e.stopPropagation();
            if (this.currentNumTab > 0) this.setCurrentTab(this.currentNumTab - 1);
        });
        dialogElement._zones.btnNext.addEventListener('click', (e) => {
            e.stopPropagation();
            if (this.currentNumTab < this.tabs.length - 1) this.setCurrentTab(this.currentNumTab + 1);
        });

        this.dialogElement = dialogElement;
        this._initDockDrag(); // poignée du mode « première fenêtre bloquée »
        this.setupPermanentDragAndResize();
        // Swipe à deux doigts (changement d'onglet / de fenêtre) désactivé : trop de conflits avec le pinch-to-zoom,
        // le scroll et les PDF affichés dans les dialogs.
        // this.setupTwoFingerSwipeNavigation();
        this.setupTextareaFocusMarge();
        this.setupSuggestionListScrollFollow();
        return dialogElement;
    }

    setupPermanentDragAndResize() {
        if (this._dragResizeInitialized) return;
        const dialogElement = this.dialogElement;
        const header = dialogElement._zones.header;
        const handle = dialogElement._zones.resizeHandle;
        
        let isDragging = false, startX = 0, startY = 0, startLeft = 0, startTop = 0;
        let currentDialogRect = null;
        let headerRect = null;
        
        // Seuil en pixels pour distinguer un vrai glissement d'un clic/double-clic
        const DRAG_THRESHOLD = 4; 
    
        // --- DRAG PERMANENT (ÉCOUTEURS GLOBAUX VIA CAPTURE) ---
        header.addEventListener('pointerdown', (e) => {
            if (e.target.closest('.dialog-controls') || e.target.closest('.dialog-title-nav-wrapper button')) return;
            if (this.isDockedMode()) return; // fenêtre bloquée : l'en-tête sert à la redimensionner
            
            isDragging = true;
            startX = e.clientX;
            startY = e.clientY;
            const rect = dialogElement.getBoundingClientRect();
            startLeft = rect.left;
            startTop = rect.top;
            
            currentDialogRect = rect;
            headerRect = header.getBoundingClientRect();
            
            // Active la capture globale du pointeur sur le header
            header.setPointerCapture(e.pointerId);
            setDialogWindow(this.numWin);
            
            e.preventDefault();
        });
    
        header.addEventListener('pointermove', (e) => {
            if (!isDragging) return;
            e.preventDefault();
    
            const dx = e.clientX - startX;
            const dy = e.clientY - startY;
    
            // TANT QU'ON A PAS DÉPASSÉ LE SEUIL, ON NE FAIT RIEN
            // Cela évite de polluer le double-clic avec des micro-déplacements
            if (Math.sqrt(dx * dx + dy * dy) < DRAG_THRESHOLD) {
                return;
            }
    
            const newLeft = startLeft + dx;
            const newTop = startTop + dy;
    
            if (!this.isSidebarMode() && !this.isFullscreen()) {
                const isControlsVisible = typeof controlsVisible !== 'undefined' ? controlsVisible : (this.controlsVisible || false);
                const getTopPadding = typeof getDynamicTopPadding === 'function' ? getDynamicTopPadding : (typeof this.getDynamicTopPadding === 'function' ? this.getDynamicTopPadding.bind(this) : () => 0);
                const getBottomPadding = typeof getDynamicBottomPadding === 'function' ? getDynamicBottomPadding : (typeof this.getDynamicBottomPadding === 'function' ? this.getDynamicBottomPadding.bind(this) : () => 0);
                
                const minTop = isControlsVisible ? getTopPadding() : 0;
                const maxLeft = window.innerWidth - (currentDialogRect ? currentDialogRect.width : dialogElement.offsetWidth);
                let maxDialogTop = window.innerHeight - (headerRect ? headerRect.height : header.offsetHeight);
                
                if (isControlsVisible) {
                    maxDialogTop -= getBottomPadding();
                }
    
                const boundedLeft = Math.max(0, Math.min(newLeft, maxLeft));
                const boundedTop = Math.max(minTop, Math.min(newTop, maxDialogTop));
    
                dialogElement.style.left = `${boundedLeft}px`;
                dialogElement.style.top = `${boundedTop}px`;
    
                // Un drag, tout comme un resize, doit faire basculer la fenêtre en mode Personal
                this.setPosChanged(boundedLeft, boundedTop, dialogElement.offsetWidth, dialogElement.offsetHeight, true);
            } 
            else {
                this.setPosChanged(newLeft, newTop, dialogElement.offsetWidth, dialogElement.offsetHeight, false);
            }
        });
    
        const stopDrag = (e) => {
            if (isDragging) {
                isDragging = false;
                try {
                    header.releasePointerCapture(e.pointerId);
                } catch(err) {}
            }
        };
        header.addEventListener('pointerup', stopDrag);
        header.addEventListener('pointercancel', stopDrag);
        header.addEventListener('lostpointercapture', () => {
            isDragging = false;
        });
        handle.addEventListener('lostpointercapture', () => {
            isResizing = false;
        });
    
        // Double clic header : bascule entre Normal (auto) et Personnel (taille fixe)
        header.addEventListener('dblclick', (e) => {
            if (e.target.closest('.dialog-controls') || e.target.closest('.dialog-title-nav-wrapper button')) return;
            // Mobile portrait, première fenêtre : fenêtre flottante <-> bloquée en bas
            if (this.canToggleDocked()) { this.toggleDocked(); return; }
    
            if (this.isPersonnalWindow()) {
                this.setNormalWindow();
                const rect = this.getRect();
                this.dialogElement.style.width = `${rect.width}px`;
                this.fitContentHeight();
                updateDialogTitleContent(this.dialogElement, this.getCurrentTab());
                resizeElements(this.dialogElement);
            } 
            else if (this.isNormalWindow()) {
                this.setPersonnalWindow();
                const rect = this.getRect();
                this.dialogElement.style.width  = `${rect.width}px`;
                this.dialogElement.style.height = `${rect.height}px`;
                this.dialogElement.style.left   = `${rect.left}px`;
                this.dialogElement.style.top    = `${rect.top}px`;
                updateDialogTitleContent(this.dialogElement, this.getCurrentTab());
                resizeElements(this.dialogElement);
            }
        });
    
        // --- RESIZE PERMANENT ---
        let isResizing = false, startW = 0, startH = 0, startRight = 0;
        
        handle.addEventListener('pointerdown', (e) => {
            e.preventDefault();
            e.stopPropagation();
            
            isResizing = true;
            startX = e.clientX;
            startY = e.clientY;
            startW = dialogElement.offsetWidth;
            startH = dialogElement.offsetHeight;
            // RTL : le bord DROIT reste fixe, c'est le bord gauche qui bouge
            startRight = dialogElement.getBoundingClientRect().right;
            
            handle.setPointerCapture(e.pointerId);
            setDialogWindow(this.numWin);
        });
    
        handle.addEventListener('pointermove', (e) => {
            if (!isResizing) return;
            e.preventDefault();
            
            const rtl = document.body.classList.contains('rtl');
            const dx = e.clientX - startX;
            let newWidth = Math.max(225, rtl ? startW - dx : startW + dx);
            if (rtl) newWidth = Math.min(newWidth, startRight); // ne sort pas de l'écran à gauche
            const newHeight = Math.max(150, startH + (e.clientY - startY));
            const newLeft = rtl ? startRight - newWidth : dialogElement.offsetLeft;
    
            if (!this.isSidebarMode() && !this.isFullscreen()) {
                dialogElement.style.width = `${newWidth}px`;
                dialogElement.style.height = `${newHeight}px`;
                if (rtl) dialogElement.style.left = `${newLeft}px`;
                updateDialogTitleContent(dialogElement, this.getCurrentTab());
    
                resizeElements(dialogElement);
            }
            this.setPosChanged(newLeft, dialogElement.offsetTop, newWidth, newHeight, true);
        });
    
        const stopResize = (e) => {
            if (isResizing) {
                isResizing = false;
                try {
                    handle.releasePointerCapture(e.pointerId);
                } catch(err) {}
            }
        };
        handle.addEventListener('pointerup', stopResize);
        handle.addEventListener('pointercancel', stopResize);
    
        this._dragResizeInitialized = true;
    }

    setupTwoFingerSwipeNavigation() {
        // S'assurer que l'élément HTML de la fenêtre existe
        const targetElement = this.dialogElement;
        if (!targetElement) {
            console.warn("setupTwoFingerSwipeNavigation : dialogElement introuvable.");
            return;
        }
    
        let twoFingerStartX = 0;
        let twoFingerStartY = 0;
        let twoFingerStartTime = 0;
        let isTwoFingerSwiping = false;
    
        // Écouteur attaché EXCLUSIVEMENT sur l'élément de la fenêtre
        targetElement.addEventListener('touchstart', (e) => {
            // On vérifie qu'il y a exactement 2 doigts sur CETTE fenêtre
            const own = touchesWithin(e.touches, targetElement);
            if (own.length === 2) {
                isTwoFingerSwiping = true;
                
                // Point central entre les deux doigts
                twoFingerStartX = (own[0].clientX + own[1].clientX) / 2;
                twoFingerStartY = (own[0].clientY + own[1].clientY) / 2;
                twoFingerStartTime = Date.now();
            }
        }, { passive: true });
    
        targetElement.addEventListener('touchmove', (e) => {
            if (!isTwoFingerSwiping) return;
        }, { passive: true });
    
        targetElement.addEventListener('touchend', (e) => {
            if (!isTwoFingerSwiping) return;
            isTwoFingerSwiping = false;
    
            if (touchesWithin(e.changedTouches, targetElement).length > 0) {
                const duration = Date.now() - twoFingerStartTime;
                
                // Validation du temps max du geste
                if (duration > MAX_SWIPE_TIME) return;
    
                // Coordonnées de fin basées sur le premier doigt relâché
                const twoFingerEndX = touchesWithin(e.changedTouches, targetElement)[0].clientX;
                const twoFingerEndY = touchesWithin(e.changedTouches, targetElement)[0].clientY;
    
                const deltaX = twoFingerEndX - twoFingerStartX;
                const deltaY = twoFingerEndY - twoFingerStartY;
    
                const absDeltaX = Math.abs(deltaX);
                const absDeltaY = Math.abs(deltaY);
    
                // 1️⃣ GESTE HORIZONTAL : Navigation de Tab en Tab (Gauche / Droite)
                if (absDeltaX > MIN_SWIPE_DISTANCE && absDeltaY < MAX_SWIPE_PERPENDICULAR && absDeltaX > absDeltaY) {
                    if (deltaX > 0) {
                        // Swipe vers la Droite -> Onglet précédent
                        if (isDebugMode) console.log("👉 Swipe deux doigts (Fenêtre) : Onglet précédent");
                        if (this.currentNumTab > 0) {
                            this.setCurrentTab(this.currentNumTab - 1);
                        } 
                    } 
                    else {
                        // Swipe vers la Gauche -> Onglet suivant
                        if (isDebugMode) console.log("👈 Swipe deux doigts (Fenêtre) : Onglet suivant");
                        if (this.tabs && this.currentNumTab < this.tabs.length - 1) {
                            this.setCurrentTab(this.currentNumTab + 1);
                        } 
                    }
                }
                
                // 2️⃣ GESTE VERTICAL : Basculer d'une fenêtre active à une autre (Haut / Bas)
                else if (absDeltaY > MIN_SWIPE_DISTANCE && absDeltaX < MAX_SWIPE_PERPENDICULAR && absDeltaY > absDeltaX) {
                    
                    // Utilisation du tableau global défini à la racine de DocumentView.js
                    if (dialogWindowsHistory.length > 1) {
                        
                        // Trouver l'index de la fenêtre actuelle (this) dans l'historique global
                        const currentIndex = dialogWindowsHistory.findIndex(w => w && w.numWin === this.numWin);
                        
                        if (currentIndex !== -1) {
                            let targetWin = null;
    
                            if (deltaY > 0) {
                                // Swipe vers le Bas -> Fenêtre précédente dans la liste
                                if (isDebugMode) console.log("👇 Swipe deux doigts : Fenêtre précédente");
                                if (currentIndex > 0) {
                                    targetWin = dialogWindowsHistory[currentIndex - 1];
                                }
                            } 
                            else {
                                // Swipe vers le Haut -> Fenêtre suivante dans la liste
                                if (isDebugMode) console.log("👆 Swipe deux doigts : Fenêtre suivante");
                                if (currentIndex < dialogWindowsHistory.length - 1) {
                                    targetWin = dialogWindowsHistory[currentIndex + 1];
                                }
                            }
    
                            // Si on a identifié une fenêtre cible valide
                            if (targetWin) {
                                // Si elle est réduite (iconified), on réinitialise son état visuel et logique
                                if (targetWin.isIconified?.()) {
                                    targetWin.restoreDialogWindow();
                                }

                                setDialogWindow(targetWin.numWin);
                            }
                        }
                    }
                }
            }
        }, { passive: true });
    }

    setupTextareaFocusMarge() {
        const contentContainer = this.dialogElement._zones.contentContainer;
    
        // Padding d'origine, mémorisé à la 1re prise de focus pour être restauré à la fin
        let paddingBeforeFocus = null;

        contentContainer.addEventListener('focusin', (event) => {
            // Détecte si l'élément qui prend le focus est un champ modifiable
            if (event.target && (event.target.tagName === 'TEXTAREA' || event.target.tagName === 'INPUT')) {
                if (paddingBeforeFocus === null) {
                    paddingBeforeFocus = contentContainer.style.paddingBottom;
                }

                // Marge = hauteur réelle des barres (bottom nav, lecteur audio, widget note...) + espace pour le clavier
                contentContainer.style.paddingBottom = `${getDynamicBottomPadding(350)}px`;
            }
        });
    
        contentContainer.addEventListener('focusout', (event) => {
            // Permet de vérifier l'élément suivant sans détruire instantanément la mise en page
            setTimeout(() => {
                const activeEl = document.activeElement;
                
                // Si le focus est passé à un autre input du MÊME dialogue, on ne retire pas l'espace
                if (activeEl && (activeEl.tagName === 'TEXTAREA' || activeEl.tagName === 'INPUT') && contentContainer.contains(activeEl)) {
                    return; 
                }
    
                // Remet la marge d'origine une fois le clavier refermé
                contentContainer.style.paddingBottom = paddingBeforeFocus !== null
                    ? paddingBeforeFocus
                    : `${getDynamicBottomPadding(60)}px`;
                paddingBeforeFocus = null;
            }, (Date.now() - _barToggleAt < 700) ? 700 : 50); // laisse le temps à captureTextFocus() de rendre le focus
        });
    }

    setupSuggestionListScrollFollow() {
        const contentContainer = this.dialogElement._zones.contentContainer;
        if (!contentContainer) return;
    
        const repositionList = () => NoteUI.repositionTagSuggestions();
    
        contentContainer.addEventListener('scroll', repositionList, { passive: true });
        this.dialogElement._zones.header.addEventListener('pointermove', repositionList, { passive: true });
        this.dialogElement._zones.resizeHandle.addEventListener('pointerdown', repositionList, { passive: true });
    }

    // Mémorise la position de défilement de l'onglet affiché (uniquement si le dialog est réellement visible :
    // un élément en display:none lit scrollTop = 0 et écraserait la bonne valeur).
    saveScrollPosition() {
        const container = this.dialogElement?._zones?.contentContainer;
        const tab = this.getCurrentTab();
        if (!tab || !container || !isRendered(container)) return;
        // Contenu de cet onglet en cours de redessin : le conteneur est vidé (scrollTop = 0), la position déjà
        // enregistrée est la bonne. Sans cette garde, ouvrir un lien depuis un onglet défilé l'écrasait par 0.
        if (this._redrawingTab === tab) return;

        tab.savedScrollTop = container.scrollTop;
        // Dialog de base : la position vaut pour UNE page du document (on ne la réapplique pas sur une autre)
        tab.savedScrollIndex = currentIndex;

        if ((tab.type === 'base' || tab.options?.type === 'base') && this.numWin === 0 && !baseDialogViewState.restoring) {
            saveBaseScrollNow();
        }
    }

    resetContentInteraction() {
        const cc = this.dialogElement?._zones?.contentContainer;
        if (!cc) return;
        cc.style.overflowY = 'auto';
        cc.style.touchAction = '';
        if (selLockedEl === cc) selLockedEl = null;
        // Aucun doigt posé : un appui long / une sélection « fantôme » ne doit plus bloquer les gestes
        if (!selTouchActive && !isDialogTouched()) {
            if (isLongPressing) setLongPressing(false);
        }
    }

    async renderCurrentTabContent() {
        const tab = this.getCurrentTab();
        if (!tab) return;
    
        this.ensureDialogElementCreated();
        const zones = this.dialogElement._zones;
        const renderId = this._renderSeq = (this._renderSeq || 0) + 1;
        this._scrollQuietUntil = performance.now() + 900;   // le redessin remet le défilement à 0 : on ne l'enregistre pas

        // Position à retrouver après le redessin (même onglet redessiné, ou retour sur un onglet déjà visité).
        // Le dialog de base gère lui-même sa position (baseDialogViewState).
        const isBaseTab = tab.type === 'base' || tab.options?.type === 'base';
        let keepScroll = tab.savedScrollTop || 0;
        if (this._renderedTab === tab && isRendered(zones.contentContainer) && zones.contentContainer.scrollTop > 0) {
            keepScroll = zones.contentContainer.scrollTop;
        }
    
        zones.title.textContent = tab.dialogTitle || 'Dialogue';
        setStudyPaneSubtitle(zones.title, tab.options ?? tab);
    
        // Mode « première fenêtre bloquée » (bottom sheet) : géométrie + classe CSS.
        // Uniquement si la fenêtre est AFFICHÉE : _applyDockedStyles() fait display:flex. Un redessin d'une fenêtre
        // masquée (ex. rafraîchissement des dialogs après un surlignage) la rouvrait donc toute seule.
        // Une fenêtre qu'on est en train d'ouvrir reçoit sa géométrie dans showDialogWindow().
        if (this.isDockedMode()) { if (this.isVisible) this._applyDockedStyles(); }
        else this._clearDockedStyles();

        // Adapter dynamiquement les classes CSS suivant le mode (Sidebar ou non)
        if (this.isSidebarMode()) {
            this.dialogElement.classList.add('is-sidebar');
            if (this.isVisible && !this._openAnimated) {
                this._openAnimated = true;
                // Si le panneau est masqué ou déjà en train de glisser, c'est LUI qui s'anime (setSidebarPanelVisibility) :
                // animer aussi la fenêtre dedans cumulait deux translations (saccade / animation incohérente).
                const paneAnimating = !sidebarPane || sidebarPane.style.display === 'none' || sidebarPane._closing
                    || sidebarPane.getAnimations().length > 0;
                if (!paneAnimating && firstPageRevealed) playDialogOpenAnimation(this.dialogElement, 'sidebar');
            }
        } else {
            this.dialogElement.classList.remove('is-sidebar');
        }
    
        // Gestion du Plein Écran visuel
        if (this.isFullscreen()) {
            this.dialogElement.classList.add('is-fullscreen');
        } else {
            this.dialogElement.classList.remove('is-fullscreen');
        }
    
        // Diamant : seulement sur la fenêtre 0, et seulement quand on n'est pas déjà sur le premier onglet
        if (zones.btnHome) {
            // Nouveau design : le diamant reste affiché en permanence à gauche de l'en-tête (fenêtre 0)
            const alwaysShowHome = document.body.classList.contains('jw-new-design');
            zones.btnHome.style.display = (this.numWin === 0 && this.hasBaseNote && (alwaysShowHome || this.currentNumTab > 0)) ? 'inline-block' : 'none';
            // Le vide réservé à gauche du titre (pour le diamant) n'existe que si le diamant est affiché
            zones.header.classList.toggle('has-home', zones.btnHome.style.display === 'inline-block');
        }

        // On est sur la première fenêtre sur le premier onglet
        if (this.numWin === 0 && this.currentNumTab === 0) {
            zones.btnTabClose.style.display = 'none';
        } else {
            zones.btnTabClose.style.display = 'inline-block';
        }
    
        if (this.tabs.length > 1) {
            // Gestion de la flèche Précédent (masquée au premier onglet)
            if (this.currentNumTab === 0) {
                zones.btnPrev.style.display = 'none';
            } else {
                zones.btnPrev.style.display = 'inline-block';
            }
        
            // Gestion de la flèche Suivant (masquée au dernier onglet)
            if (this.currentNumTab === this.tabs.length - 1) {
                zones.btnNext.style.display = 'none';
            } else {
                zones.btnNext.style.display = 'inline-block';
            }
        } else {
            // S'il n'y a qu'un seul onglet, on masque tout
            zones.btnPrev.style.display = 'none';
            zones.btnNext.style.display = 'none';
        }
    
        // Dialog de base déjà dessiné pour cette page et toujours à jour : on le réaffiche tel quel (pas de
        // redessin complet à chaque ouverture, c'était la cause des à-coups, surtout en portrait / pour la Bible).
        const bs = baseDialogViewState;
        const reuseBase = isBaseTab && this.numWin === 0 && this._renderedTab === tab && !bs.dirty && !bs.restoring
            && bs.renderedIndex === currentIndex && zones.contentContainer.childElementCount > 0;

        // 1. Vider et injecter le nouveau contenu (en attendant la fin si c'est asynchrone)
        this._redrawingTab = null;
        if (!reuseBase) {
            if (!isBaseTab) { tab.savedScrollTop = keepScroll; this._redrawingTab = tab; }
            zones.contentContainer.innerHTML = '';
            // Nouvel onglet (jamais affiché) : on part toujours tout en haut, sans hériter du défilement de l'onglet précédent
            // (pas pour le dialog de base : son défilement par page est géré par baseDialogViewState, et un scroll
            // forcé à 0 ici écraserait la position mémorisée de l'onglet)
            if (!isBaseTab) zones.contentContainer.scrollTop = 0;
        }
        if (!reuseBase && typeof tab.options?.contentRenderer === 'function') {            
            if (tab.options.type === 'note') {                
                await tab.options.contentRenderer(zones.contentContainer, tab.options);            
            } else {                
                await tab.options.contentRenderer(zones.contentContainer);            
            }        
        }        

        // Un rendu plus récent (autre onglet, autre ouverture) a pris le relais : c'est lui qui finalise
        if (renderId !== this._renderSeq) return;
        this._renderedTab = tab;

        if (reuseBase) {
            const saved = bs.scrollByIndex.get(currentIndex);
            if (saved !== undefined) zones.contentContainer.scrollTop = saved;
            reapplyFootnoteHighlight(this.dialogElement, currentIndex);
        }
    
        // 2. Hauteur des textareas (titre + content des notes) maintenant que le contenu est injecté.
        // Les champs encore masqués seront recalculés automatiquement dès qu'ils auront une taille (fitTextarea).
        fitAllTextareas(zones.contentContainer);
        this.needsResizeTextAreas = false;

        // 3. Position de défilement : restaurée APRÈS le rendu (avant, elle était appliquée sur un conteneur encore
        // vide donc ramenée à 0 : c'est ce qui faisait perdre la position au retour d'un lien / d'un onglet).
        if (!isBaseTab && keepScroll <= 0 && !reuseBase) {
            // Onglet sans position enregistrée : tout en haut (le contenu injecté peut avoir gardé l'ancien défilement)
            zones.contentContainer.scrollTop = 0;
            requestAnimationFrame(() => {
                if (renderId === this._renderSeq && !tab.savedScrollTop && zones.contentContainer.scrollTop !== 0) zones.contentContainer.scrollTop = 0;
            });
        }
        if (!isBaseTab && keepScroll > 0) {
            // Plusieurs tentatives : le contenu (images, listes chargées après coup) peut encore grandir, et un scrollTop
            // posé trop tôt est ramené à la hauteur du moment (la position de l'onglet était alors perdue).
            restoreScrollWithRetry(zones.contentContainer, keepScroll, () => renderId !== this._renderSeq);
        }
        this._redrawingTab = null;
        // Dialog de base : sa position est normalement rétablie par baseDialogViewState (par page). Filet de sécurité :
        // si, une fois le dessin terminé, on est encore tout en haut alors que cet onglet avait une position enregistrée
        // pour CETTE page (retour d'un onglet ouvert depuis le guide de recherche...), on la rétablit.
        if (isBaseTab && this.numWin === 0 && !reuseBase && keepScroll > 0 && tab.savedScrollIndex === currentIndex
            && !baseDialogViewState.pendingVerse && !baseDialogViewState.pendingFootnote) {
            const idx = currentIndex;
            const stale = () => renderId !== this._renderSeq || currentIndex !== idx;
            (async () => {
                try { await waitBaseDialogRendered(); } catch (e) { /* rendu annulé */ }
                if (stale()) return;
                if (zones.contentContainer.scrollTop < 1) restoreScrollWithRetry(zones.contentContainer, keepScroll, stale);
            })();
        }
    
        // Rétablit le défilement et les gestes du conteneur : un verrou de surlignage / d'appui long (overflow
        // masqué, touch-action: none) resté sur le conteneur d'un onglet précédent rendait le PDF (ou tout autre
        // contenu) impossible à faire défiler après un changement d'onglet.
        this.resetContentInteraction();

        // 4. Attendre le prochain tick d'affichage (le layout du navigateur) pour le positionnement
        requestAnimationFrame(() => {
            if (renderId === this._renderSeq) this.resetContentInteraction();
            // Placement géométrique (Sauf si Sidebar, Fullscreen ou fenêtre bloquée en bas :
            // celle-ci a déjà sa géométrie via _applyDockedStyles, sinon elle clignotait en fenêtre flottante)
            if (!this.isSidebarMode() && !this.isFullscreen() && !this.isDockedMode()) {
                const rect = this.getRect();
                this.dialogElement.style.left   = `${rect.left}px`;
                this.dialogElement.style.top    = `${rect.top}px`;
                this.dialogElement.style.width  = `${rect.width}px`;
                this.dialogElement.style.height = `${rect.height}px`;
    
                if (this.isNormalWindow()) {
                    // Les hauteurs de notes dépendent de la largeur définitive : on les recalcule AVANT de mesurer le contenu
                    // (sinon la hauteur du dialog était fixée sur des textareas encore « écrasées »).
                    fitAllTextareas(zones.contentContainer);

                    // Synchrone si le dialog est encore invisible (premier affichage),
                    // différé sinon (changement d'onglet alors qu'il est déjà visible)
                    if (this.dialogElement.style.visibility === 'hidden') {
                        this.fitContentHeight();
                        this.dialogElement.style.visibility = '';
                    }
                    // Changement d'onglet alors que la fenêtre est déjà visible : on garde la taille de l'onglet
                    // précédent (tous les onglets d'une fenêtre ont la même taille) -> pas de réajustement au contenu.
                }
            }
            else if (this.isDockedMode() && this.isVisible) {   // fenêtre masquée : _applyDockedStyles() la rouvrirait
                // Feuille bloquée : à l'ouverture d'un contenu (verset...), elle prend la taille du contenu, max 1/2 de l'écran
                // Retour après un scroll : on garde la hauteur qu'avait la feuille avant de se ranger
                // Nouvel onglet dans une feuille déjà dimensionnée : même hauteur que l'onglet précédent
                const fromLink = !!this._linkOpenPending;      // un lien / un nouvel onglet vient d'être ouvert (et non un simple rafraîchissement)
                this._linkOpenPending = false;
                const collapsed = fromLink && !this._keepDockedHeightOnNextShow
                    && this.dockedHeight <= this._dockedMinHeight() + 8;
                if (!collapsed) this._collapsedLinkTaps = 0;
                if (collapsed && this._dockedSizedOnce) {
                    // Feuille repliée tout en bas (seule la poignée + l'en-tête sont visibles) : 1er lien = elle s'ouvre comme à la
                    // toute première ouverture (taille du contenu) ; si elle reste repliée au lien suivant = taille par défaut (moitié).
                    this._collapsedLinkTaps = (this._collapsedLinkTaps || 0) + 1;
                    if (this._collapsedLinkTaps === 1) {
                        this._lastAutoFitRender = renderId;
                        this._autoFitDocked(false);
                        setTimeout(() => {
                            if (renderId === this._renderSeq && this._lastAutoFitRender === renderId) this._autoFitDocked(true);
                        }, 250);
                    } else {
                        const ins = this._dockedInsets(true);
                        const avail = Math.max(150, window.innerHeight - ins.top - ins.bottom);
                        this.dockedHeight = Math.round(avail * 0.5);
                        this.dockedUserSized = false;
                        this._collapsedLinkTaps = 0;
                        this._applyDockedStyles();
                    }
                } else if (this._keepDockedHeightOnNextShow || this._dockedSizedOnce) {
                    this._keepDockedHeightOnNextShow = false;
                    this._applyDockedStyles();
                } else {
                    this._dockedSizedOnce = true;
                    this._lastAutoFitRender = renderId;
                    this._autoFitDocked(false);
                    // 2e passage : images / polices qui arrivent un peu après le premier rendu
                    setTimeout(() => {
                        if (renderId === this._renderSeq && this._lastAutoFitRender === renderId) this._autoFitDocked(true);
                    }, 250);
                }
            }

            updateDialogTitleContent(this.dialogElement, this.getCurrentTab());
        });
    }

    // Recalage de la géométrie d'une fenêtre flottante quand la zone visible change (rotation, resize, barres) :
    // la fenêtre est ramenée dans l'espace réellement visible entre l'app bar et la bottom nav bar.
    relayoutAfterViewportChange() {
        if (!this.dialogElement) return;

        // Plein écran : suit l'état des barres (app bar / bottom nav bar / lecteur audio...)
        const sig = [window.innerWidth, window.innerHeight, TOP_PADDING, BOTTOM_PADDING, APPBAR_FIXED_HEIGHT,
            BOTTOMNAVBAR_FIXED_HEIGHT, controlsVisible, audioPlayerVisible, noteWidgetVisible].join('|');
        const sigChanged = this._lastViewportSig !== sig;
        this._lastViewportSig = sig;

        // Fenêtre flottante : on ne la recale QUE si la taille réelle de l'écran change (rotation, resize).
        // Avant, l'affichage/masquage des barres au scroll (controlsVisible...) changeait la signature : les fenêtres
        // dont une partie sortait de l'écran (paysage) étaient ramenées de force pendant que l'on scrollait l'article.
        const geomSig = window.innerWidth + 'x' + window.innerHeight;
        const geomChanged = this._lastGeomSig !== geomSig;
        this._lastGeomSig = geomSig;

        if (this.isSidebarMode() || this.isIconified() || !this.isVisible) return;

        if (this.isDockedMode()) { this._applyDockedStyles(); return; }
        this._clearDockedStyles();

        if (this.isFullscreen()) {
            if (sigChanged) this._applyFullscreenStyles();
            return;
        }

        if (!geomChanged) return;

        const minTop = barsInsetTop(controlsVisible ? 1 : 0);
        const bottomReserve = barsInsetBottom(controlsVisible ? 1 : 0);
        const rect = this.getRect();

        const maxW = window.innerWidth;
        const maxH = Math.max(150, window.innerHeight - minTop - bottomReserve);
        const width = Math.min(Math.max(rect.width || this.winWidth, Math.min(225, maxW)), maxW);
        const height = Math.min(Math.max(rect.height || this.winHeight, 150), maxH);
        const left = Math.max(0, Math.min(rect.left ?? 0, window.innerWidth - width));
        const top = Math.max(minTop, Math.min(rect.top ?? minTop, window.innerHeight - bottomReserve - height));

        const el = this.dialogElement;
        el.style.left = `${left}px`;
        el.style.top = `${top}px`;
        el.style.width = `${width}px`;
        el.style.height = `${height}px`;
        this.setPosChanged(left, top, width, height, false);

        fitAllTextareas(el._zones.contentContainer);
        if (this.isNormalWindow()) this.fitContentHeight();
        updateDialogTitleContent(el, this.getCurrentTab());
    }

    fitContentHeight() {
        if (!this.dialogElement) return;
        if (this.isDockedMode()) return; // hauteur gérée par la poignée (bottom sheet)
        const zones = this.dialogElement._zones;
    
        // Même min que le resize
        const minHeight = 150;
        // Même max que le resize : hauteur dispo moins la position top
        const maxHeight = window.innerHeight - this.dialogElement.offsetTop - getDynamicBottomPadding();
    
        // Hauteur naturelle du contenu + header
        const headerH = zones.header.offsetHeight;
        const contentH = zones.contentContainer.scrollHeight;
        const naturalH = headerH + contentH;
    
        const clampedH = Math.min(Math.max(naturalH, minHeight), maxHeight * 0.8);
        this.dialogElement.style.height = `${clampedH}px`;
        // On met à jour winHeight pour que getRect() soit cohérent
        this.winHeight = clampedH;
    }

    setPosChanged(x, y, w, h, isResize) {
        if (isResize) this.setPersonnalWindow();
        if (this.isIconified() || this.isFullscreen()) return;

        if (this.isNormalWindow()) {
            this.winLeft = x; this.winTop = y; this.winWidth = w; this.winHeight = h;
        } 
        else if (this.isPersonnalWindow()) {
            if (isCurrPortrait) {
                this.lastPortLeft = x; this.lastPortTop = y; this.lastPortWidth = w; this.lastPortHeight = h;
            } else {
                this.lastLandLeft = x; this.lastLandTop = y; this.lastLandWidth = w; this.lastLandHeight = h;
            }
        }
    }

    getRect() {
        const normal = { left: this.winLeft, top: this.winTop, width: this.winWidth, height: this.winHeight };
        if (this.isNormalWindow() || (this.lastPNState === 1 && !this.isPersonnalWindow())) {
            return normal;
        }
        const r = isCurrPortrait ? 
            { left: this.lastPortLeft, top: this.lastPortTop, width: this.lastPortWidth, height: this.lastPortHeight } : 
            { left: this.lastLandLeft, top: this.lastLandTop, width: this.lastLandWidth, height: this.lastLandHeight };
        // Fenêtre redimensionnée dans une seule orientation : après rotation l'autre géométrie est vide
        // (left: nullpx -> fenêtre mal placée / écrasée). On retombe alors sur la géométrie normale.
        const incomplete = [r.left, r.top, r.width, r.height].some(v => v === null || v === undefined || Number.isNaN(v));
        return incomplete ? normal : r;
    }

    // Gestionnaires d'alignements pour compatibilité avec le reste du code de l'app
    getLeft() { return this.getRect().left; }
    getTop() { return this.getRect().top; }
    getWidth() { return this.getRect().width; }
    getHeight() { return this.getRect().height; }

    setActive() {
        allDialogWindowsClosedOrHidden = false;
        
        // 1. Si la fenêtre actuelle est en mode Sidebar, elle reste tout en dessous
        if (this.isSidebarMode()) {
            this.zIndex = dialogWindowZIndexBase; // Z-index le plus bas possible
            this.isActiveWindow = true;
            if (this.dialogElement) {
                this.dialogElement.style.zIndex = this.zIndex;
                this.dialogElement._zones.header.classList.add('active');
            }
            
            // On réorganise les AUTRES fenêtres pour qu'elles commencent juste au-dessus
            const sorted = [...dialogWindowsHistory]
                .filter(win => win !== this)
                .sort((a, b) => a.zIndex - b.zIndex);
                
            let zTracker = dialogWindowZIndexBase + 1;
            sorted.forEach((win) => {
                win.zIndex = zTracker++;
                win.isActiveWindow = false;
                if (win.dialogElement) {
                    win.dialogElement.style.zIndex = win.zIndex;
                    win.dialogElement._zones.header.classList.remove('active');
                }
            });
            
            dialogWindowZIndexToUse = zTracker;
            return; // On arrête la méthode ici pour le mode sidebar
        }

        // 2. Logique normale pour les fenêtres flottantes / plein écran
        const sorted = [...dialogWindowsHistory].sort((a, b) => a.zIndex - b.zIndex);
        let zTracker = dialogWindowZIndexBase;
        
        sorted.forEach((win) => {
            if (win === this) return;
            
            // Si une AUTRE fenêtre de l'historique est la sidebar, elle doit rester au niveau de base
            if (win.isSidebarMode()) {
                win.zIndex = dialogWindowZIndexBase;
            } else {
                win.zIndex = zTracker++;
            }
            
            win.isActiveWindow = false;
            if (win.dialogElement) {
                win.dialogElement.style.zIndex = win.zIndex;
                win.dialogElement._zones.header.classList.remove('active');
            }
        });

        // La fenêtre active prend le dessus sur toutes les fenêtres normales
        this.zIndex = zTracker;
        this.isActiveWindow = true;
        if (this.dialogElement) {
            this.dialogElement.style.zIndex = this.zIndex;
            this.dialogElement._zones.header.classList.add('active');
        }
        dialogWindowZIndexToUse = zTracker + 1;
    }

    // Onglets affiché aussi du contenu (désactivé)
    renderTabsBarInterface() {
        const zones = this.dialogElement._zones;
        zones.tabsBar.innerHTML = '';
        this.tabs.forEach((tab, index) => {
            const tabBtn = document.createElement('div');
            tabBtn.className = `dialog-tab-item ${index === this.currentNumTab ? 'active' : ''}`;
            tabBtn.textContent = tab.dialogTitle || `Onglet ${index + 1}`;
            tabBtn.style.cssText = `padding: 6px 12px; cursor: pointer; border-bottom: 2px solid ${index === this.currentNumTab ? '#007bff' : 'transparent'};`;
            tabBtn.addEventListener('click', (e) => {
                e.stopPropagation();
                this.setCurrentTab(index);
            });
            zones.tabsBar.appendChild(tabBtn);
        });
    }

    setCurrentTab(numTab) {
        // On sauvegarde le scroll de l'onglet qu'on quitte, pour pouvoir le restaurer plus tard.
        // Sauf si la liste des onglets vient d'être modifiée (insertion / fermeture) : currentNumTab désigne alors un
        // AUTRE onglet, et on lui écrirait le défilement de l'ancien (nouvel onglet qui n'ouvre pas en haut, ancien qui perd sa position).
        if (this._skipSaveOnce) this._skipSaveOnce = false;
        else this.saveScrollPosition();

        this.currentNumTab = numTab;
        currentDialogTabNum = numTab;
        currentDialogTab = this.getCurrentTab();

        // Le rendu peut être asynchrone (chargement) : la position propre à l'onglet (0 si jamais visité) est
        // restaurée par renderCurrentTabContent() une fois le contenu en place. Retourne la promesse du rendu.
        const rendering = this.renderCurrentTabContent();

        // Chaque onglet peut avoir son propre allTitles (titre différent) :
        // on recalcule donc la variante affichée à chaque changement d'onglet.
        updateDialogTitleContent(this.dialogElement, this.getCurrentTab());
        return rendering.then(() => true);
    }

    getCurrentTab() {
        return this.tabs[this.currentNumTab] || null;
    }

    closeDialogWindow() {
        // Fermeture animée (croix) : l'élément réel est retiré tout de suite, une copie visuelle repart dans le même
        // mouvement que l'ouverture (feuille du bas ou barre latérale) puis disparaît.
        try {
            const el = this.dialogElement;
            const kind = this.isSidebarMode() ? 'sidebar' : (this.isDockedMode() ? 'dock' : (this.isIconified() ? null : 'float'));
            const reduce = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
            if (el && kind && this.isVisible && el.style.display !== 'none' && el.parentNode && typeof el.animate === 'function' && !reduce) {
                const ghost = el.cloneNode(true);
                ghost.style.pointerEvents = 'none';
                ghost.removeAttribute('id');
                el.parentNode.appendChild(ghost);
                const rtl = document.body.classList.contains('rtl');
                const to = kind === 'sidebar' ? `translateX(${rtl ? '-' : ''}100%)` : (kind === 'float' ? 'scale(0.92)' : 'translateY(100%)');
                const anim = ghost.animate(
                    [{ transform: 'translate(0, 0)', opacity: 1 }, { transform: to, opacity: kind === 'float' ? 0 : 0.4 }],
                    { duration: 200, easing: 'cubic-bezier(0.4, 0, 1, 1)', fill: 'forwards' }
                );
                const done = () => { try { ghost.remove(); } catch (e) { /* déjà retirée */ } };
                anim.onfinish = done;
                setTimeout(done, 320);
            }
        } catch (e) { /* animation décorative : jamais bloquante */ }

        // 1. Fermer/Détruire la vraie fenêtre de dialogue proprement
        this.tabs = [];
        this.nbTabs = 0;
        queueMicrotask(syncOpenedLinkMarks);
        if (this.dialogElement) {
            const closingContainer = this.dialogElement._zones?.contentContainer;
            if (closingContainer) { _layoutObserver.unobserve(closingContainer); _layoutRoots.delete(closingContainer); }
            if (this.dialogElement.parentNode) {
                this.dialogElement.parentNode.removeChild(this.dialogElement);
            }
            this.dialogElement = null;
            this._openAnimated = false;
            this._dragResizeInitialized = false;
        }
        
        // 2. Supprimer l'item de la barre des tâches
        const item = document.getElementById(`taskbar-item-${this.numWin}`);
        if (item) item.remove();

        // 3. Retirer cette fenêtre de l'historique global
        const idx = dialogWindowsHistory.indexOf(this);
        if (idx !== -1) dialogWindowsHistory.splice(idx, 1);
        const idxI = dialogWindowsIconifiedHistory.indexOf(this);
        if (idxI !== -1) dialogWindowsIconifiedHistory.splice(idxI, 1);
        this.isVisible = false;
        refreshSingleDialogState();

        // 4. Mettre à jour la fenêtre courante
        if (currentDialogWindow === this) {
            currentDialogWindow = dialogWindowsHistory.length > 0
                ? dialogWindowsHistory[dialogWindowsHistory.length - 1]
                : null;
            currentDialogWindowNum = currentDialogWindow ? currentDialogWindow.numWin : null;
        }

        // changer la fenetre active par celle d'avant !
        if (currentDialogWindowNum === this.numWin) {
            currentDialogWindow = dialogWindowsHistory[dialogWindowsHistory.length - 1];
            currentDialogWindowNum = currentDialogWindow ? currentDialogWindow.numWin : null;
        }

        // 5. Mettre à jour le floating button
        if (dialogWindowsHistory.length === 0) {
            allDialogWindowsClosedOrHidden = true;
            hideFloatingButton();
        } 
        else {
            showFloatingButton();
        }

        notifyDialogSession();
    }

    hideDialogWindow() {
        if (!this.dialogElement) return;
        this.saveScrollPosition();
        const el = this.dialogElement;
        const wasShown = el.style.display !== 'none' && this.isVisible;
        const kind = this.isSidebarMode() ? 'sidebar' : (this.isDockedMode() ? 'dock' : null);
        this.isVisible = false;
        this._openAnimated = false;
        // Fermeture animée (feuille du bas / barre latérale) : même mouvement qu'à l'ouverture, en sens inverse
        const animatedByPane = kind === 'sidebar' && sidebarPane && (sidebarPane._closeWithPane || sidebarPane._closing);
        if (kind && wasShown && !animatedByPane && typeof el.animate === 'function'
            && !(window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches)) {
            try {
                const rtl = document.body.classList.contains('rtl');
                const to = kind === 'sidebar' ? `translateX(${rtl ? '-' : ''}100%)` : 'translateY(100%)';
                const tok = el._hideTok = (el._hideTok || 0) + 1;
                const anim = el.animate(
                    [{ transform: 'translate(0, 0)', opacity: 1 }, { transform: to, opacity: 0.4 }],
                    { duration: 200, easing: 'cubic-bezier(0.4, 0, 1, 1)', fill: 'forwards' }
                );
                anim.id = 'dlg-close';   // repérée pour pouvoir l'annuler à la réouverture (sans toucher à une animation d'ouverture)
                const finish = () => {
                    // Rouverte entre-temps : on ne cache rien
                    if (el._hideTok === tok && !this.isVisible) el.style.display = 'none';
                    try { anim.cancel(); } catch (e) { /* déjà terminée */ }
                };
                anim.onfinish = finish;
                setTimeout(finish, 320);   // garde-fou si l'événement de fin n'arrive pas
            } catch (e) { el.style.display = 'none'; }
        } else if (animatedByPane && wasShown) {
            // Le panneau glisse : on garde le contenu affiché jusqu'à la fin de son animation, puis on le masque
            const tok = el._hideTok = (el._hideTok || 0) + 1;
            setTimeout(() => { if (el._hideTok === tok && !this.isVisible) el.style.display = 'none'; }, 260);
        } else {
            el._hideTok = (el._hideTok || 0) + 1;
            el.style.display = 'none';
        }
        refreshSingleDialogState();
    }

    showDialogWindow(restoreDialogFromIconified = false) {
        this.isVisible = true;
        if (this.dialogElement) {
            this.dialogElement._hideTok = (this.dialogElement._hideTok || 0) + 1;
            // Seules les animations de FERMETURE sont annulées : à l'ouverture d'un lien / d'un nouvel onglet, le rendu
            // (addTabEnd -> renderCurrentTabContent) lance déjà l'animation d'ouverture AVANT cet appel ; l'annuler
            // ici la supprimait aussitôt (et le drapeau _openAnimated empêchait de la rejouer).
            try { this.dialogElement.getAnimations().filter(a => a.id === 'dlg-close').forEach(a => a.cancel()); } catch (e) { /* pas d'animation */ }
        }
        refreshSingleDialogState();

        // On s'assure d'abord que le conteneur de la barre des tâches est réaffiché
        const container = document.getElementById('dialog-taskbar-container');
        if (container) {
            container.style.display = 'flex';
        }

        if (this.isSidebarMode()) {
            this.dialogElement.style.display = 'flex';
            this.dialogElement.style.position = 'relative';
            this.dialogElement.style.width = '100%';
            this.dialogElement.style.height = '100%';
            this.dialogElement.style.left = '0px';
            this.dialogElement.style.top = '0px';
        } 
        else if (this.isIconified()) {
            if(restoreDialogFromIconified) {
                this.restoreDialogWindow();
            }
            else {
                this.dialogElement.style.display = 'none';
            }
        }
        else if (this.isFullscreen()) {
            this._applyFullscreenStyles();
        }
        else if (this.isDockedMode()) {
            this._applyDockedStyles();
        }
        else {
            this._clearDockedStyles();
            this.dialogElement.style.position = 'fixed';
            
            if (window.innerWidth <= SIDEBAR_BREAKPOINT) {
                const defaultLeft = 100 + (this.numWin * 25);
                const defaultTop = 100 + (this.numWin * 25);
                
                if (this.winLeft === defaultLeft && this.winTop === defaultTop) {
                    // Le centrage doit se faire dans l'espace réellement visible
                    // (entre l'app bar en haut et la bottom nav bar en bas),
                    // pas sur toute la hauteur brute de la fenêtre.
                    const topPadding = getDynamicTopPadding();
                    const bottomPadding = getDynamicBottomPadding();
                    const availableHeight = window.innerHeight - topPadding - bottomPadding;

                    const initialWidth = Math.min(window.innerWidth * 0.8, 450);
                    const initialHeight = Math.min(availableHeight * 0.8, 500);

                    // Léger décalage en cascade (comme en mode paysage) pour que les
                    // fenêtres ouvertes en mode portrait ne s'empilent pas exactement
                    // les unes sur les autres. On boucle le décalage (modulo) pour que
                    // les fenêtres restent visibles même s'il y en a beaucoup d'ouvertes.
                    const cascadeOffset = (this.numWin % 6) * 18;

                    this.winWidth = initialWidth;
                    this.winHeight = initialHeight;
                    this.winLeft = Math.max(0, Math.min((window.innerWidth - initialWidth) / 2 + cascadeOffset, window.innerWidth - initialWidth));
                    this.winTop = Math.max(topPadding, Math.min(topPadding + (availableHeight - initialHeight) / 2 + cascadeOffset, topPadding + availableHeight - initialHeight));
                }
            }
            
            this.dialogElement.style.width  = `${this.winWidth}px`;
            this.dialogElement.style.height = `${this.winHeight}px`;
            this.dialogElement.style.left   = `${this.winLeft}px`;
            this.dialogElement.style.top    = `${this.winTop}px`;
        
            // ✅ Mesure invisible pour adapter la hauteur AVANT l'affichage
            if (this.isNormalWindow()) {
                this.dialogElement.style.visibility = 'hidden';
                this.dialogElement.style.display = 'flex';
            } else {
                this.dialogElement.style.display = 'flex';
            }
        }

        this.renderCurrentTabContent();

        // Fenêtre flottante (ni bloquée en bas, ni barre latérale, ni iconifiée) : même logique d'ouverture animée
        if (this.dialogElement && !this._openAnimated && !this.isSidebarMode() && !this.isDockedMode()
            && !this.isIconified() && this.dialogElement.style.display !== 'none') {
            this._openAnimated = true;
            playDialogOpenAnimation(this.dialogElement, 'float');
        }

        allDialogWindowsClosedOrHidden = false;
        return true;
    }

    // Gestion du cycle de vie des Onglets internes
    closeTab(numTab) {
        const t = Math.max(0, Math.min(numTab, this.tabs.length - 1));
        this.tabs.splice(t, 1);
        this._skipSaveOnce = true;   // les index ont bougé : currentNumTab ne désigne plus l'onglet qu'on quitte
        queueMicrotask(syncOpenedLinkMarks);

        if (this.tabs.length === 0 && this.numWin !== 0) {
            this.closeDialogWindow();
            return true;
        }

        this.tabs.forEach((tab, i) => { tab.numTab = i; });
        this.setCurrentTab(Math.max(0, t - 1));
        return true;
    }

    insertTab(newTab, numTab, isNewCurrent) {
        const t = Math.max(0, Math.min(numTab, this.tabs.length));
        // Position de l'onglet affiché, enregistrée AVANT de décaler les index
        if (isNewCurrent) { this.saveScrollPosition(); this._skipSaveOnce = true; this._linkOpenPending = true; }
        this.tabs.splice(t, 0, newTab);
        
        this.tabs.forEach((tab, i) => { tab.numTab = i; tab.numWin = this.numWin; });

        if (isNewCurrent) {
            this.setCurrentTab(t);
        }
    }

    addTabFirst(newTab, isNewCurrent) { this.insertTab(newTab, 0, isNewCurrent); }
    addTabEnd(newTab, isNewCurrent) { this.insertTab(newTab, this.tabs.length, isNewCurrent); }

    // ─── Style fullscreen centralisé ─────────────────────────────────────────
    // Applique (ou met à jour) les styles plein-écran sur dialogElement.
    // Appelé depuis showDialogWindow() ET depuis fullscreenDialogWindow().
    _applyFullscreenStyles() {
        const topPadding    = getDynamicTopPadding();
        const bottomPadding = getDynamicBottomPadding();

        // Détection de la sidebar (à droite)
        let sidebarWidth = 0;
        if (sidebarPane && sidebarPane.offsetWidth > 0) {
            sidebarWidth = sidebarPane.offsetWidth;
        }

        this.dialogElement.style.display   = 'flex';
        this.dialogElement.style.position  = 'fixed';
        this.dialogElement.style.left      = '0px';
        this.dialogElement.style.top       = `${topPadding}px`;
        this.dialogElement.style.width     = sidebarWidth > 0 ? `calc(100vw - ${sidebarWidth}px)` : '100vw';
        this.dialogElement.style.bottom    = '0px';
        this.dialogElement.style.height    = 'auto';
        this.dialogElement.style.maxWidth  = sidebarWidth > 0 ? `calc(100vw - ${sidebarWidth}px)` : '100vw';
        this.dialogElement.style.maxHeight = `calc(100vh - ${topPadding}px)`;
        this.dialogElement.style.transform = 'none';
        this.dialogElement.style.margin    = '0px';

        this.dialogElement._zones.contentContainer.style.paddingBottom =
            `${resolveContentPaddingBottom(this.dialogElement._zones.contentContainer, bottomPadding)}px`;

        updateDialogTitleContent(this.dialogElement, this.getCurrentTab());
        updateFloatingButtonForClose(true);
        updateSidebarTopAndBottomPosition(true);

        window.webview_plus?.callHandler('showFullscreenDialog', true);
        globalFullscreenPreference = true;
    }

    fullscreenDialogWindow() {
        if (!this.dialogElement) return;
        // Plein écran <-> normal : le contenu garde la même position de lecture
        runWithScrollAnchor(this.dialogElement._zones?.contentContainer, () => this._toggleFullscreenInner());
    }

    _toggleFullscreenInner() {
        if (!this.dialogElement) return;

        const btnFullscreen = this.dialogElement._zones?.btnFullscreen;
    
        if (this.isFullscreen()) {
            // Quitter le fullscreen → retour à l'état précédent
            this.currState = this.lastState || 1;
            this.dialogElement.classList.remove('is-fullscreen');

            if (btnFullscreen) {
                btnFullscreen.textContent = '⛶';
                // Si vous utilisez une font-family spécifique qui bloque les caractères unicode,
                // vous pouvez forcer le style le temps du rendu :
                btnFullscreen.style.fontFamily = 'inherit'; 
            }
    
            // --- NETTOYAGE RETOUR À L'ÉTAT NORMAL ---
            // On nettoie d'abord les styles appliqués par le fullscreen
            this.dialogElement.style.right     = ''; 
            this.dialogElement.style.bottom    = ''; 
            this.dialogElement.style.maxWidth  = '';
            this.dialogElement.style.maxHeight = '';
            this.dialogElement.style.transform = ''; // Restaure si le drag utilisait transform
            this.dialogElement.style.margin    = '';
    
            // Restaurer la géométrie sauvegardée
            const rect = this.getRect();
            this.dialogElement.style.position = 'fixed';
            this.dialogElement.style.left   = `${rect.left}px`;
            this.dialogElement.style.top    = `${rect.top}px`;
            this.dialogElement.style.width  = `${rect.width}px`;
            this.dialogElement.style.height = `${rect.height}px`;
            updateDialogTitleContent(this.dialogElement, this.getCurrentTab());

            updateFloatingButtonForClose();
            updateSidebarTopAndBottomPosition();

            resizeElements(this.dialogElement);
    
            // Notifier Flutter
            window.webview_plus?.callHandler('showFullscreenDialog', false);
            globalFullscreenPreference = false;
        } 
        else {
            // Sauvegarder l'état avant fullscreen
            const rect = this.dialogElement.getBoundingClientRect();
            this.setPosChanged(rect.left, rect.top, rect.width, rect.height, false);
    
            this.setFullscreen();
            this.dialogElement.classList.add('is-fullscreen');

            if (btnFullscreen) {
                btnFullscreen.textContent = '⿻';
                btnFullscreen.style.fontFamily = 'inherit';
            }

            this._applyFullscreenStyles();
            resizeElements(this.dialogElement);
        }
    }

    iconifyDialogWindow() {
        if (!this.dialogElement) return;

        // Fenêtre en barre latérale : la fermer referme vraiment la barre (elle libère sa place) et le bouton
        // flottant revient contre le bord de l'écran pour la rouvrir, au lieu de laisser une barre vide.
        if (this.isSidebarMode() && !this.isDockedMode()) {
            this.saveScrollPosition();
            hideAllDialogs();
            return;
        }

        // Dernière fenêtre visible (hors barre latérale) : on la masque directement, EN ANIMATION. Il ne faut ni
        // la cacher ni l'iconifier avant : l'élément serait déjà invisible et plus « bloqué en bas » (isDockedMode
        // exige une fenêtre non iconifiée), donc hideDialogWindow() ne jouerait aucune animation.
        if (dialogWindowsHistory.length === 1 && !this.isSidebarMode()) {
            this.saveScrollPosition();
            hideAllDialogs();
            return;
        }

        this.saveScrollPosition();
        this.setIconified();
        
        // Cacher la fenêtre principale
        this.dialogElement.style.display = 'none';
        
        // Créer l'item dans la barre des tâches en bas s'il n'existe pas déjà
        const taskId = `taskbar-item-${this.numWin}`;
        if (!document.getElementById(taskId)) {
            const container = document.getElementById('dialog-taskbar-container');
            if (container) { // Déplacé ici pour éviter un crash si container n'existe pas
                container.style.bottom = getDynamicBottomPadding(10) + 'px';

                // Calcul dynamique de la largeur max par rapport au bouton flottant
                if (floatingButton) {
                    const btnRect = floatingButton.getBoundingClientRect();
                    const maxRightLocation = window.innerWidth - btnRect.left + 16;
                    container.style.right = `${maxRightLocation}px`;
                } 
                else {
                    container.style.right = '80px'; 
                }

                container.style.display = 'flex';
                container.style.flexDirection = 'row';        // Horizontal
                container.style.flexWrap = 'wrap-reverse';    // Wrap vers le haut
                container.style.gap = '8px';

                const item = document.createElement('div');
                item.id = taskId;
                item.className = 'dialog-taskbar-item';
                
                const tab = this.getCurrentTab();
                const title = tab ? (tab.dialogTitle || 'Dialogue') : 'Dialogue';

                const isFirstWindow = this.numWin === 0;
                
                // Intégration du titre ET de ton bouton de fermeture
                item.innerHTML = isFirstWindow ? `
                <span class="taskbar-text">${title}</span>` : `
                    <span class="taskbar-text">${title}</span>
                    <button class="jwf-jw-icons-all jwi-x dialog-btn-close" style="cursor:pointer; background:none; border:none; font-family: jw-icons-all; font-size: 16px; color: var(--title-color); margin-inline-start: 8px;"></button>
                `;
                
                // Clic sur tout l'item pour restaurer, SAUF si on clique sur le bouton fermer
                item.addEventListener('click', (e) => {
                    // Si on a cliqué sur le bouton fermer, on ne restaure pas
                    if (e.target.classList.contains('dialog-btn-close')) {
                        return;
                    }
                    this.restoreDialogWindow();
                });
    
                // Écouteur d'événement pour le bouton de fermeture
                const closeBtn = item.querySelector('.dialog-btn-close');
                if(closeBtn) {
                    closeBtn.addEventListener('click', (e) => {
                        e.stopPropagation(); // Évite de déclencher le clic de l'item parent
                        this.closeDialogWindow();
                    });
                }
    
                container.appendChild(item);
            }
        }

        // Si c'est la dernière fenêtre visible et qu'on n'est pas en mode Sidebar on ne met pas la fenetre en iconified
        if(dialogWindowsHistory.length === 1 && !this.isSidebarMode()) {
            hideAllDialogs();
            return;
        }
    }

    restoreDialogWindow() {
        if (!this.dialogElement) return;
        
        // ✅ Restaurer l'état d'avant l'iconification (Normal=1 ou Personnalisé=2)
        // au lieu de forcer setNormalWindow() qui perdait la taille redimensionnée
        const stateBeforeIconify = this.lastState || 1;
        if (stateBeforeIconify === 2) {
            this.setPersonnalWindow();

            const rect = this.getRect();
            this.dialogElement.style.left   = `${rect.left}px`;
            this.dialogElement.style.top    = `${rect.top}px`;
            this.dialogElement.style.width  = `${rect.width}px`;
            this.dialogElement.style.height = `${rect.height}px`;
        } else {
            this.setNormalWindow();
        }
        
        // Réafficher la fenêtre
        this.dialogElement.style.display = 'flex';
        setDialogWindow(this.numWin);
    
        // La fenêtre redevient visible avec sa taille finale : on recalcule le titre.
        updateDialogTitleContent(this.dialogElement, this.getCurrentTab());
    
        // Supprimer la vignette de la barre des tâches
        const item = document.getElementById(`taskbar-item-${this.numWin}`);
        if (item) item.remove();
    }
}

// ─── DialogTab CLASS ──────────────────────────────────────────────────────────
class DialogTab {
    constructor() {
        this.numTab = null;
        this.numWin = null;
        this.type = null;
        this.uniqueDialogKey = null;
        this.options = null;
        this.dialogTitle = '';
        this.contentRenderer = null;
    }
    getWin() { return dialogWindowsHistory[this.numWin]; }
}

// ─── SIDEBAR HELPERS ──────────────────────────────────────────────────────────
function setSidebarPanelVisibility(visible) {
    if (!sidebarPane || !mainAppWrapper) return;

    const stateChanged = sidebarContainerLayoutVisible !== visible;
    sidebarContainerLayoutVisible = visible;

    if (visible) {
        // ✅ Sidebar visible dans le flux FLEX
        // « Cachée » = retirée, OU en cours d'animation de fermeture (elle est encore affichée pendant ces 200 ms :
        // sans ce test, rouvrir pendant la fermeture annulait l'animation sans en rejouer d'ouverture -> apparition sèche)
        const wasHidden = sidebarPane._closing || sidebarPane.style.display === 'none' || getComputedStyle(sidebarPane).display === 'none';
        sidebarPane._closing = false;
        sidebarPane._hideTok = (sidebarPane._hideTok || 0) + 1;
        // On n'annule que l'animation de FERMETURE : un 2e appel « visible » (ex. setDialogWindow juste après
        // showBackAllDialogs) coupait l'animation d'ouverture qui venait de démarrer -> ouverture sans animation.
        try { sidebarPane.getAnimations().filter(a => a.id === 'sidebar-close').forEach(a => a.cancel()); } catch (e) { /* pas d'animation */ }
        sidebarPane.style.display = 'flex';
        if (wasHidden && firstPageRevealed) {
            // Ouverture animée de la barre latérale. Le dialog de base se dessine de façon asynchrone : si on glisse
            // pendant ce dessin, le contenu arrive en plein mouvement (décalage). On met donc l'animation en pause
            // (sidebar hors écran) le temps que le dialog soit RÉELLEMENT dessiné, puis on la lance.
            const openAnim = playDialogOpenAnimation(sidebarPane, 'sidebar');
            if (openAnim) {
                try { openAnim.pause(); } catch (e) { /* ignore */ }
                // Microtâche : laisse showDialogWindow() (appelé juste après) lancer le dessin avant d'attendre sa promesse
                Promise.resolve().then(() => Promise.race([
                    waitBaseDialogRendered().catch(() => {}),
                    new Promise(r => setTimeout(r, 700))   // garde-fou : jamais d'ouverture bloquée
                ])).then(() => requestAnimationFrame(() => {
                    // Annulée entre-temps (fermeture / réouverture) : on ne relance rien
                    try { if (openAnim.playState === 'paused') openAnim.play(); } catch (e) { /* ignore */ }
                }));
            }
        }
        // Marges des barres recalculées une fois la sidebar en place (rotation portrait -> paysage)
        requestAnimationFrame(() => updateSidebarTopAndBottomPosition());

        // ❌ SUPPRIMER absolute
        sidebarPane.style.position = '';
        sidebarPane.style.right = '';
        sidebarPane.style.top = '';

        if (stateChanged) {
            // ✅ Le carousel-viewport (flex:1 1 auto) absorbe automatiquement
            // la réduction d'espace causée par l'apparition de la sidebar.
            // #container n'a plus besoin d'être touché : il garde sa largeur
            // fixe de 300% relative à carousel-viewport.
        }

        // Gestion du contenu
        const sidebarWin = getActiveSidebarWindow();
        const currentTab = sidebarWin?.getCurrentTab();

        if (currentTab?.dialogElement && currentTab.dialogElement.parentNode !== sidebarPane) {
            if (currentTab.dialogElement instanceof Node) {
                sidebarPane.appendChild(currentTab.dialogElement);
            } else if (isDebugMode) {
                console.warn('Sidebar dialogElement is not a DOM node:', currentTab.dialogElement);
            }
        }

    } 
    else {
        // ✅ Sidebar complètement retirée (animation de fermeture, puis retrait réel)
        const reduceMotion = window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
        if (sidebarPane._closing) {
            // Fermeture déjà en cours : on la laisse finir (un 2e appel la coupait net et faisait disparaître la sidebar sans animation)
        } else if (typeof sidebarPane.animate === 'function' && !reduceMotion
            && getComputedStyle(sidebarPane).display !== 'none') {
            const rtl = document.body.classList.contains('rtl');
            const tok = sidebarPane._hideTok = (sidebarPane._hideTok || 0) + 1;
            sidebarPane._closing = true;
            const anim = sidebarPane.animate(
                [{ transform: 'translate(0, 0)', opacity: 1 }, { transform: `translateX(${rtl ? '-' : ''}100%)`, opacity: 0.4 }],
                { duration: 200, easing: 'cubic-bezier(0.4, 0, 1, 1)', fill: 'forwards' }
            );
            anim.id = 'sidebar-close';   // repérée pour être annulée à la réouverture sans toucher à l'animation d'ouverture
            const finish = () => {
                if (sidebarPane._hideTok !== tok || sidebarContainerLayoutVisible) return;   // rouverte entre-temps
                sidebarPane._closing = false;
                sidebarPane.style.display = 'none';
                try { anim.cancel(); } catch (e) { /* déjà terminée */ }
                try { updateSidebarTopAndBottomPosition(); updateScrollBarAndArrows(); resizeElements(); } catch (e) { /* ignore */ }
                // La barre latérale occupait encore sa place pendant l'animation : le bouton flottant s'était calé sur
                // sa largeur. Une fois retirée, il doit reprendre sa vraie position (sans avoir à actualiser).
                try { refreshFloatingButtonAfterLayout(); } catch (e) { /* ignore */ }
            };
            anim.onfinish = finish;
            setTimeout(finish, 320);
        } else {
            sidebarPane._closing = false;
            sidebarPane.style.display = 'none';
        }

        if (stateChanged) {
            // ✅ Le carousel-viewport reprend automatiquement tout l'espace
            // disponible ; #container n'a rien à faire ici non plus.
        }
    }

    if (!stateChanged) {
        // Rien d'autre n'a changé : pas besoin de recalculer notes/bookmarks/scrollbar
        return;
    }

    updateSidebarTopAndBottomPosition();
    updateFloatingButtonForClose();
    updateScrollBarAndArrows();
    if (visible && sidebarPane.getAnimations().length > 0) {
        // Ouverture animée : le recalcul des notes / zones de texte (lectures de layout en rafale) bloquait le thread
        // principal pile quand l'animation démarre -> départ en retard puis saccade. On le fait une fois la 1re image
        // de l'animation affichée.
        requestAnimationFrame(() => setTimeout(() => {
            if (sidebarContainerLayoutVisible) resizeElements();
        }, 60));
    } else {
        resizeElements();
    }
}

function getActiveSidebarWindow() {
    return dialogWindowsHistory.find(win => win && win.isSidebarMode());
}

function closeAllWindowsAndCheck() {
    let hadOpenWindows = false;

    if(currWindowWidth < SIDEBAR_BREAKPOINT) {
        hadOpenWindows = !allDialogWindowsClosedOrHidden;
        // On ferme tous les dialogs
        hideAllDialogs();
    }
    else {
        dialogWindowsHistory.forEach(win => { 
            if (!win.isSidebarMode()) { // Accolade ajoutée
                if (!win.isIconified()) {
                    win.iconifyDialogWindow();
                    hadOpenWindows = true;
                }
            } // Accolade ajoutée
        });
    }

    return hadOpenWindows; // Retourne true si on a dû fermer quelque chose
}

function updateSidebarTopAndBottomPosition(force) {
    if (!mainAppWrapper || !sidebarPane) return;

    // Wrapper stable
    mainAppWrapper.style.position = 'relative';
    mainAppWrapper.style.height = `${window.innerHeight}px`;

    // Si la sidebar est visible
    if (sidebarPane.style.display !== 'none') {

        // ❌ On enlève toute logique de position absolue
        sidebarPane.style.top = '';
        
        // ✅ Gestion simple via flex
        // `force` est volontairement ignoré : après un scroll qui masque les barres, un appel « forcé »
        // (rotation, insets...) remettait le padding des barres alors qu'elles n'existent plus -> la sidebar
        // ne prenait plus toute la hauteur. Le padding suit uniquement l'état réel `controlsVisible`.
        // Conteneur de contenu de la fenêtre réellement affichée en sidebar (pas forcément la fenêtre 0 du
        // tableau : après une rotation, c'est la fenêtre en mode sidebar qui compte).
        const sidebarWin = getActiveSidebarWindow() || dialogWindowsHistory[0];
        const contentContainer = sidebarWin?.dialogElement?._zones?.contentContainer
            || sidebarPane.querySelector('.dialog-content-container, [data-zone="content"]');

        // Part des barres encore visible : 1 / 0 en général, une valeur intermédiaire pendant qu'elles suivent le scroll
        const barsRatio = progressiveBars ? barsProgress : (controlsVisible ? 1 : 0);
        if (barsRatio > 0) {
            const topPadding = barsInsetTop(barsRatio);
            const bottomPadding = barsInsetBottom(barsRatio);
            // Laisse la place à l'app bar (haut) et à la barre de navigation / lecteur audio (bas)
            sidebarPane.style.paddingTop = `${topPadding}px`;
            sidebarPane.style.paddingBottom = '';
            if (contentContainer) {
                contentContainer.style.paddingBottom = `${resolveContentPaddingBottom(contentContainer, bottomPadding)}px`;
            }
        }
        else {
            sidebarPane.style.paddingTop = `${barsInsetTop(0)}px`;
            sidebarPane.style.paddingBottom = `${barsInsetBottom(0)}px`;
            if (contentContainer) {
                contentContainer.style.paddingBottom = `${resolveContentPaddingBottom(contentContainer, barsInsetBottom(0))}px`;
            }
        }

        // Toujours pleine hauteur du parent
        sidebarPane.style.height = '100%';
    }
}

function appendDialogToSidebarPane(dialog, dialogWin) {
    if (!sidebarPane) return;
    if (dialog.parentNode !== sidebarPane) sidebarPane.appendChild(dialog);
    dialog.style.display = 'flex';
    setSidebarPanelVisibility(true);

    // La sidebar vient d'être (ré)affichée : on recale son padding sur les barres actuelles,
    // sinon elle garde les valeurs d'avant (ex: après portrait -> paysage).
    updateSidebarTopAndBottomPosition();
}

// ─── SYNCHRONISATION FENÊTRE 0 AU FRANCHISSEMENT DU SEUIL SIDEBAR (600px) ─────
// Quand l'écran passe de < 600px à >= 600px (ou inversement), la fenêtre 0
// doit changer de conteneur DOM : dialog flottant (document.body) <-> panneau
// sidebar (sidebarPane). isSidebarMode() est déjà recalculé en live à partir de
// window.innerWidth, mais rien ne déplaçait réellement l'élément DOM lors d'un
// simple resize (seule l'ouverture du dialog le faisait) : c'est ce que cette
// fonction corrige.
function syncWindowZeroSidebarPlacement() {
    const winZero = dialogWindowsHistory[0];

    if (!winZero || !winZero.dialogElement) {
        // showBaseDialog() crée/ouvre la fenêtre 0 : la suite de cette
        // fonction (placement sidebar) ne concerne qu'une fenêtre déjà
        // existante, donc rien à faire de plus ici. Sans ce `return`,
        // l'exécution continuait avec `winZero` toujours `undefined`
        // (dialogWindowsHistory pouvant encore être vide en tout début de
        // chargement) et `winZero.dialogElement` plantait — une exception
        // non catchée qui interrompait le reste du handler de resize
        // appelant, y compris updateFloatingButtonForClose() juste après.
        // Dialog de base créé automatiquement SEULEMENT si on a la place pour la sidebar (>= 600px)
        // et que la page n'est pas une image : plus de dialog flottant en portrait, ni sur une page SVG.
        if (!isCenterImagePage && window.innerWidth >= SIDEBAR_BREAKPOINT) {
            showBaseDialog();
        }
        return;
    }
    else if (winZero.isFullscreen() || winZero.isIconified()) return;

    const dialogElement = winZero.dialogElement;
    const wantSidebar = winZero.isSidebarMode();
    const isCurrentlyInSidebar = sidebarPane && dialogElement.parentNode === sidebarPane;

    if (wantSidebar === isCurrentlyInSidebar) return; // déjà dans le bon conteneur, rien à faire

    // Le déplacement dans le DOM remet scrollTop à 0 : on garde la position de lecture
    runWithScrollAnchor(dialogElement._zones?.contentContainer, () => {
    if (wantSidebar) {
        // L'écran vient de dépasser 600px → on bascule la fenêtre 0 dans la sidebar.
        // Sortie du mode « bottom sheet » : sinon is-docked (coins arrondis 16px, ombre, bottom/right inline)
        // reste appliqué sur la sidebar (la règle .is-docked, déclarée après .is-sidebar, l'emporte).
        if (typeof winZero._clearDockedStyles === 'function') winZero._clearDockedStyles();
        if (isCenterImagePage && allDialogWindowsClosedOrHidden) {
            // Page image + dialog masqué : on le range dans la sidebar SANS l'afficher
            // (il se rouvrira via le floating button).
            if (sidebarPane && dialogElement.parentNode !== sidebarPane) sidebarPane.appendChild(dialogElement);
            dialogElement.style.display = 'none';
            dialogElement.classList.add('is-sidebar');
        } else {
            appendDialogToSidebarPane(dialogElement, winZero);
            dialogElement.classList.add('is-sidebar');
            globalSidebarModeEnabled = true;
            allDialogWindowsClosedOrHidden = false;
        }
    } 
    else {
        // L'écran vient de redescendre sous 600px → on ressort la fenêtre 0 en dialog flottant
        document.body.appendChild(dialogElement);
        dialogElement.classList.remove('is-sidebar');

        // On lui redonne sa géométrie flottante (sinon elle garderait les styles
        // 100%/0/0 imposés par .is-sidebar dans le CSS)
        const rect = winZero.getRect();
        dialogElement.style.left   = `${rect.left}px`;
        dialogElement.style.top    = `${rect.top}px`;
        dialogElement.style.width  = `${rect.width}px`;
        dialogElement.style.height = `${rect.height}px`;

        globalSidebarModeEnabled = false;
        hideAllDialogs();
    }
    });

    updateFloatingButtonForClose();

    updateDialogTitleContent(dialogElement, winZero.getCurrentTab());
}

let floatingButtonPressedAt = -1e9;
function guardedFloatingClick(fn) {
    return (e) => {
        if (performance.now() - floatingButtonPressedAt > 1200) return;   // pas d'appui sur le bouton : clic fantôme
        floatingButtonPressedAt = -1e9;
        return fn(e);
    };
}

function createOrGetFloatingButton() {
    if (floatingButton !== null) return floatingButton;
    floatingButton = document.createElement('div');

    floatingButton.classList.add('floating-button', 'study-fab', 'jwf-jw-icons-all');

    // Le bouton ne réagit qu'à un appui qui a COMMENCÉ sur lui. Un « click » fantôme (fin d'un surlignage,
    // bouton qui apparaît / se déplace sous le doigt avec les barres) ouvrait le dialog de base sans appui.
    floatingButton.addEventListener('pointerdown', () => { floatingButtonPressedAt = performance.now(); }, true);

    updateButtonIcon(floatingButton, DIALOG_ICONS['default']);

    // On l'ajoute au DOM d'abord pour pouvoir calculer sa largeur réelle
    document.body.appendChild(floatingButton);

    // Application des styles
    const btnWidth = floatingButton.offsetWidth || 56; // 56 est souvent la taille par défaut des FAB
    
    floatingButton.style.zIndex = '9999';
    floatingButton.style.position = 'fixed';
    floatingButton.style.top = 'auto';

    if (document.body.classList.contains('rtl')) {
        floatingButton.style.left = `${getFloatingButtonRightOffset(btnWidth)}px`;
        floatingButton.style.right = 'auto';
    } else {
        floatingButton.style.right = `${getFloatingButtonRightOffset(btnWidth)}px`;
        floatingButton.style.left = 'auto';
    }

    return floatingButton;
}

function getFloatingButtonRightOffset(btnWidth) {
    if (sidebarPane && sidebarPane.style.display !== 'none') {
        const rect = sidebarPane.getBoundingClientRect();
        const sidebarWidth = rect.width || sidebarPane.offsetWidth || 0;
        
        // sidebarWidth + (la moitié de la largeur du bouton)
        return sidebarWidth - (btnWidth / 2);
    }
    return 15; // Marge par défaut si pas de sidebar
}

function updateFloatingButtonIconAndAction(btn) {
    if (allDialogWindowsClosedOrHidden) {
        if (dialogWindowsHistory.length > 0) {
            const tab = currentDialogWindow?.getCurrentTab();
            updateButtonIcon(btn, DIALOG_ICONS[tab?.type] || DIALOG_ICONS['default']);
            btn.onclick = guardedFloatingClick(() => showBackAllDialogs(true));
        } else {
            updateButtonIcon(btn, DIALOG_ICONS['default']);
            btn.onclick = guardedFloatingClick(() => showBaseDialog());
        }
    } else {
        updateButtonIcon(btn, ARROW_BACK);
        btn.onclick = guardedFloatingClick(() => hideAllDialogs());
    }
}

function showFloatingButton(force) {
    const btn = createOrGetFloatingButton();
    btn.style.right = `${getFloatingButtonRightOffset(btn.offsetWidth || 56)}px`;

    updateFloatingButtonIconAndAction(btn);
    if (!allDialogWindowsClosedOrHidden) {
        updateFloatingButtonForClose(force);
    }

    if (controlsVisible || force) {
        requestAnimationFrame(() => {
            btn.style.top = 'auto';
            btn.style.bottom = `${getDynamicBottomPadding(15)}px`;
            btn.style.display = 'flex';
            syncPresentationButton();
        });
        updateWindowsPositionAndOpacityOnScroll(true);
    } else {
        // Masqué parce que les barres sont rangées (scroll vers le bas) : il doit pouvoir revenir progressivement
        floatingHiddenByBars = progressiveBars && (floatingHiddenByBars || btn.style.display !== 'none');
        btn.style.display = 'none';
        syncPresentationButton();
        updateWindowsPositionAndOpacityOnScroll(false);
    }
}

// Après un changement de mise en page (rotation, insets) : recale le bouton flottant SANS changer sa visibilité
// quand aucun dialogue n'existe. Avant, updateFloatingButtonForClose() le cachait dans ce cas : sur petit écran en
// portrait le bouton (qui ouvre le dialog de base) apparaissait 1 seconde puis disparaissait.
function refreshFloatingButtonAfterLayout() {
    if (dialogWindowsHistory.length > 0 || isCenterImagePage) {
        updateFloatingButtonForClose();
    }
    else if (floatingButton && floatingButton.style.display !== 'none') {
        floatingButton.style.bottom = `${getDynamicBottomPadding(15)}px`;
        const w = floatingButton.offsetWidth || 56;
        if (document.body.classList.contains('rtl')) floatingButton.style.left = `${getFloatingButtonRightOffset(w)}px`;
        else floatingButton.style.right = `${getFloatingButtonRightOffset(w)}px`;
    }
}

function updateFloatingButtonForClose(force) {
    const btn = createOrGetFloatingButton();
    if (dialogWindowsHistory.length === 0 && !isCenterImagePage) {
        hideFloatingButton();
        return;
    }

    updateFloatingButtonIconAndAction(btn); // ← respecte l'état réel (plus de "retour" forcé)

    const btnWidth = btn.offsetWidth || 56;
    if (document.body.classList.contains('rtl')) {
        btn.style.left = `${getFloatingButtonRightOffset(btnWidth)}px`;
        btn.style.right = 'auto';
    } else {
        btn.style.right = `${getFloatingButtonRightOffset(btnWidth)}px`;
        btn.style.left = 'auto';
    }
    btn.style.display = controlsVisible || force ? 'flex' : 'none';
    syncPresentationButton();
}

function updateScrollBarAndArrows() {
    // Même précaution que les fonctions voisines (ex. appendDialogToSidebarPane) :
    // cette fonction peut être appelée par le handler de resize avant que
    // sidebarPane n'ait été créée (tout event resize/orientation précoce,
    // avant la mise en place initiale du DOM plus haut dans le fichier).
    if (!sidebarPane) return;

    const rect = sidebarPane.getBoundingClientRect();
    const sidebarWidth = rect.width || sidebarPane.offsetWidth || 0;

    // En RTL la sidebar est à gauche (row-reverse) : scrollbar et flèche gauche se calent contre elle
    const rtl = document.body.classList.contains('rtl');

    if(scrollBar) {
        if (rtl) { scrollBar.style.left = `${sidebarWidth}px`; scrollBar.style.right = 'auto'; }
        else     { scrollBar.style.right = `${sidebarWidth}px`; scrollBar.style.left = 'auto'; }
    }

    const arrowRight = document.getElementById('arrow-right');
    const arrowLeft = document.getElementById('arrow-left');
    if (arrowRight) { arrowRight.style.right = rtl ? '0px' : `${sidebarWidth}px`; }
    if (arrowLeft)  { arrowLeft.style.left  = rtl ? `${sidebarWidth}px` : '0px'; }
}

// Le bouton flottant descend / monte avec la bottom nav pendant le scroll (même progression que les barres)
// Hauteur d'un élément, relue au plus toutes les 300 ms. `offsetHeight` force un recalcul synchrone de la mise en
// page quand des styles ont été écrits juste avant ; or, pendant le suivi des barres (une fois par frame), la barre
// latérale et la feuille du bas viennent d'être modifiées : sans cache, chaque frame de scroll payait un layout forcé.
// Une valeur à 0 (élément masqué) n'est jamais mémorisée.
const _heightCache = new WeakMap();
function cachedHeightOf(el) {
    if (!el) return 0;
    const now = performance.now();
    const hit = _heightCache.get(el);
    if (hit && now - hit.t < 300) return hit.h;
    const h = el.offsetHeight;
    if (h > 0) _heightCache.set(el, { h, t: now });
    return h;
}

function updateFloatingButtonFollowBars() {
    if (!floatingButton) return;
    const r = progressiveBars ? barsProgress : 1;
    const travel = (parseFloat(floatingButton.style.bottom) || 15) + (cachedHeightOf(floatingButton) || 56) + 12;
    const shift = (1 - r) * travel;
    floatingButton.style.transform = shift > 0.5 ? `translateY(${shift}px)` : '';
    if (presentationButton) presentationButton.style.transform = floatingButton.style.transform;
    // Pendant le suivi, le bouton reste affiché (il est masqué seulement une fois les barres complètement rangées)
    // Au scroll vers le haut, il doit remonter AVEC les barres dès qu'elles commencent à réapparaître
    // (floatingHiddenByBars) : avant, il fallait attendre controlsVisible (barres entièrement revenues) => apparition d'un coup.
    if (progressiveBars && r > 0 && floatingButton.style.display === 'none' &&
        (dialogWindowsHistory.length > 0 || !allDialogWindowsClosedOrHidden || controlsVisible || floatingHiddenByBars)) {
        floatingButton.style.display = 'flex';
        syncPresentationButton();
    }
    if (r >= 1) floatingHiddenByBars = false;
}

function hideFloatingButton() {
    if (floatingButton) floatingButton.style.display = 'none';
    syncPresentationButton();
    updateWindowsPositionAndOpacityOnScroll(false);
}

// ─── SHOW / HIDE ALL ──────────────────────────────────────────────────────────
// Option « Première fenêtre bloquée » : au défilement de la page vers le bas, la fenêtre ancrée disparaît
// (comme les barres). Le bouton flottant la ramène via showBackAllDialogs().
let dockedHiddenByScroll = false; // true : la fenêtre était ouverte et a été rangée par le scroll → on la remet ensuite

function hideDockedDialogOnScroll() {
    if (progressiveBars) return; // la feuille suit les barres (followBarsProgress) au lieu de disparaître
    if (!firstDialogDocked || allDialogWindowsClosedOrHidden) return;
    const win0 = dialogWindowsHistory[0];
    if (win0 && win0.isVisible && win0.isDockedMode()) {
        win0._keepDockedHeightOnNextShow = true; // au retour, même hauteur (pas de recalage sur le contenu)
        hideAllDialogs();
        dockedHiddenByScroll = true;
    }
}

// Retour du scroll vers le haut : la fenêtre rangée par le scroll revient telle qu'elle était
function restoreDockedDialogAfterScroll() {
    if (!dockedHiddenByScroll) return;
    dockedHiddenByScroll = false;
    if (allDialogWindowsClosedOrHidden) showBackAllDialogs(true);
}

function hideAllDialogs() {
    sidebarWasVisibleBeforeHide = sidebarPane && sidebarPane.style.display !== 'none';
    // Le panneau de la sidebar glisse lui-même (setSidebarPanelVisibility(false)) : les fenêtres dedans ne s'animent pas en plus
    if (sidebarPane) sidebarPane._closeWithPane = true;
    try { dialogWindowsHistory.forEach(win => win.hideDialogWindow()); }
    finally { if (sidebarPane) sidebarPane._closeWithPane = false; }

    const container = document.getElementById('dialog-taskbar-container');
    if (container) {
        // close taskbar container
        console.log('close taskbar container');
        container.style.display = 'none';
    }

    setSidebarPanelVisibility(false);
    allDialogWindowsClosedOrHidden = true;
    showFloatingButton();

    window.webview_plus?.callHandler('showFullscreenDialog', false);
}

function showBackAllDialogs(fromFloatinButton) {
    dockedHiddenByScroll = false; // réaffichage (bouton flottant ou scroll) : plus rien à restaurer
    if (sidebarWasVisibleBeforeHide) {
        const activeSidebarWindow = getActiveSidebarWindow();
        if (activeSidebarWindow) {
            setSidebarPanelVisibility(true);
        }
    }
    dialogWindowsHistory.forEach(win => {
        if (dialogWindowsHistory.length === 1 && !win.isSidebarMode() && fromFloatinButton) {
            win.showDialogWindow(true);
        } 
        else {
            win.showDialogWindow();
        }
    });

    allDialogWindowsClosedOrHidden = false;
    if (currentDialogWindowNum != null) {
        setDialogWindow(currentDialogWindowNum);
    }
    updateFloatingButtonForClose();

    window.webview_plus?.callHandler('showFullscreenDialog', globalFullscreenPreference);
}

// ─── setDialogWindow ──────────────────────────────────────────────────────────
function setDialogWindow(numWin) {
    console.log('setDialogWindow called with numWin:', numWin);
    if (numWin < 0 || numWin >= dialogWindowsHistory.length) return;

    lastDialogWindow = currentDialogWindow;
    currentDialogWindowNum = numWin;
    currentDialogWindow = dialogWindowsHistory[numWin];
    currentDialogWindow.setActive();

    const activeSidebarWindow = getActiveSidebarWindow();
    const shouldSidebar = currentDialogWindow.isSidebarMode() || (activeSidebarWindow && sidebarPane && sidebarPane.style.display !== 'none');
    setSidebarPanelVisibility(shouldSidebar);
    globalSidebarModeEnabled = shouldSidebar;
}

let dialogOpenQueue = Promise.resolve();
function enqueueDialogOpen(task) {
    const next = dialogOpenQueue.then(() => task()).catch(err => {
        console.error('Dialog open queue error:', err);
    });
    dialogOpenQueue = next;
    return next;
}

// ─── showDialog REVISITÉ ──────────────────────────────────────────────────────
function showDialog(options) {
    return enqueueDialogOpen(() => _showDialog(options));
}

// ─── Ouverture IMMÉDIATE d'un dialogue avec rond de chargement ───────────────
// Le dialogue s'ouvre tout de suite avec un spinner (couleur --primary-color) ; les données sont
// demandées à Flutter en arrière-plan, puis le contenu réel remplace le spinner.
//   cfg.fetchData()      -> Promise<données | null>   (appel callHandler('fetchXxx', ...))
//   cfg.buildOptions(d)  -> options complètes du dialogue (les buildXxxDialogOptions existants)
//   null / erreur        -> l'onglet est refermé (ex. lien qui navigue directement vers un document)
function createDialogLoader(compact = false) {
    const wrap = document.createElement('div');
    wrap.className = 'dialog-loader' + (compact ? ' is-compact' : '');
    const spinner = document.createElement('div');
    spinner.className = 'dialog-loader-spinner';
    wrap.appendChild(spinner);
    return wrap;
}

function showDialogLoading(cfg) {
    let dataPromise = null;
    let finishAttached = false;

    // Une seule requête, même si l'onglet est redessiné pendant le chargement
    const load = () => dataPromise || (dataPromise = Promise.resolve()
        .then(() => cfg.fetchData())
        .catch(err => {
            console.error('Dialog fetch error:', err);
            return cfg.buildErrorOptions ? { __everaryDialogLoadError: err } : null;
        }));

    const loadingOptions = {
        title: cfg.title ?? '…',
        titleKey: cfg.titleKey,
        type: cfg.type,
        article: cfg.article,
        replace: cfg.replace,
        isNewWindow: cfg.isNewWindow,
        href: cfg.href,
        linkRect: cfg.linkRect,
        refreshOptions: async () => {
            const data = await cfg.fetchData();
            return data ? cfg.buildOptions(data) : null;
        },
        // Volontairement NON bloquant : le dialogue est positionné/affiché tout de suite
        contentRenderer: (contentContainer) => {
            contentContainer.appendChild(createDialogLoader());
            if (!finishAttached) {
                finishAttached = true;
                load().then(data => finishDialogLoading(loadingOptions, data, cfg));
            }
        }
    };

    const shownDialog = showDialog(loadingOptions);
    if (cfg.sourceElement) markLinkOpened(cfg.sourceElement, createUniqueDialogKey(cfg.href, cfg.type, undefined));
    return shownDialog;
}

// Comme showDialogLoading, mais sans ouvrir de fenêtre tant qu'on ignore si la cible EST un dialogue : les handlers
// Dart peuvent naviguer directement (renvoi vers un paragraphe, publication-link...) et répondre null.
// La requête part tout de suite ; si elle répond null vite, rien ne s'ouvre. Sinon le loader apparaît après un court délai.
function showDialogLoadingDeferred(cfg, delay = 180) {
    let promise = null;
    const sharedFetch = () => promise || (promise = Promise.resolve()
        .then(() => cfg.fetchData())
        .catch(err => { console.error('Dialog fetch error:', err); return null; }));
    const sharedCfg = { ...cfg, fetchData: sharedFetch };

    let settled = false;
    let opened = false;
    const open = () => {
        if (opened) return;
        opened = true;
        showDialogLoading(sharedCfg);
    };

    const timer = setTimeout(() => { if (!settled) open(); }, delay);
    sharedFetch().then(data => {
        settled = true;
        clearTimeout(timer);
        if (data) open();   // vraie donnée : le dialogue s'ouvre (rendu immédiat, la requête est déjà faite)
        // null : la navigation a été faite côté Dart, aucune fenêtre
    });
}

async function finishDialogLoading(loadingOptions, data, cfg) {
    let win = null;
    let tab = null;
    for (const w of dialogWindowsHistory) {
        const found = w?.tabs?.find(tb => tb.options === loadingOptions);
        if (found) { win = w; tab = found; break; }
    }
    // Dialogue refermé entre-temps
    if (!tab || tab.isDialogClosed) return;

    const showError = async (error) => {
        const errorOptions = cfg.buildErrorOptions?.(error);
        if (!errorOptions) {
            win.closeTab(win.tabs.indexOf(tab));
            return;
        }

        tab.options = errorOptions;
        tab.dialogTitle = errorOptions.title || tab.dialogTitle;
        tab.contentRenderer = errorOptions.contentRenderer;

        if (win.getCurrentTab() === tab) {
            try {
                await win.renderCurrentTabContent();
            } catch (renderError) {
                console.error('Dialog error message render error:', renderError);
            }
        }
    };

    if (data?.__everaryDialogLoadError) {
        await showError(data.__everaryDialogLoadError);
        return;
    }

    if (!data) {
        await showError(new Error('Aucune donnée reçue.'));
        return;
    }

    try {
        const real = cfg.buildOptions(data);

        tab.options = real;
        tab.dialogTitle = real.title || tab.dialogTitle;
        tab.contentRenderer = real.contentRenderer;

        if (win.getCurrentTab() === tab) {
            await win.renderCurrentTabContent();

            const titleEl = win.dialogElement?._zones?.title;
            if (titleEl && !real.allTitles) titleEl.textContent = tab.dialogTitle;
            updateDialogTitleContent(win.dialogElement, tab);

            const taskText = document.querySelector(`#taskbar-item-${win.numWin} .taskbar-text`);
            if (taskText && tab.dialogTitle) taskText.textContent = tab.dialogTitle;
        }
        // Onglet non affiché : il se dessinera avec le vrai contenu à son affichage
    }
    catch (err) {
        console.error('Dialog render error:', err);
        await showError(err);
    }
}

function _showDialog(options) {
    const key = createUniqueDialogKey(options.href, options.type, options.noteData);

    showBackAllDialogs();

    // 1. Une cible déjà ouverte est réaffichée, même à l'appui long (« nouvelle fenêtre ») : le navigateur envoie
    // alors à la fois un « contextmenu » et un « click », qui ouvraient la même publication deux fois.
    if (!options.isNewWindow || key) {
        // On parcourt toutes les fenêtres ouvertes à la recherche de la clé unique
        for (const win of dialogWindowsHistory) {
            const existingTabNum = win.tabs.findIndex(tab => tab.uniqueDialogKey === key);
            
            if (existingTabNum !== -1) {
                // S'il existe déjà, on focus la fenêtre et on active l'onglet correspondant
                setDialogWindow(win.numWin);
                win.setCurrentTab(existingTabNum);

                if (options.replace) {
                    const existingTab = win.tabs[existingTabNum];
                    if (existingTab?.options?.dialogState && options.dialogState) {
                        options.dialogState = {
                            ...existingTab.options.dialogState,
                            ...options.dialogState
                        };
                    }
                    win.getCurrentTab().options = options;
                }

                win.showDialogWindow(true);
                
                if (win.isSidebarMode()) {
                    appendDialogToSidebarPane(win.dialogElement, win);
                }

                if(!win.isFullscreen()) {
                    showFloatingButton();
                }

                return win.dialogElement; // On s'arrête ici
            }
        }
    }

    // 2. LOGIQUE EXISTANTE (Si non trouvé ou si isNewWindow est true)
    let dialogWin = null;
    if (options.isNewWindow || dialogWindowsHistory.length === 0) {
        dialogWin = new DialogWindows(dialogWindowsHistory.length);
        dialogWindowsHistory.push(dialogWin);
        notifyDialogSession();
        currentDialogWindow = dialogWin;
    } 
    else {
        dialogWin = dialogWindowsHistory.find(w => w.isActiveWindow) || currentDialogWindow || dialogWindowsHistory[dialogWindowsHistory.length - 1];
    }

    if (dialogWin.numWin === 0 && !dialogWin.hasBaseNote) {
        initializeBaseDialog();
        dialogWin.hasBaseNote = true;
        if(options.type !== 'base') {
            dialogWin.addTabFirst(baseDialogTab, false);
        }
    }
    
    const dialogElement = dialogWin.ensureDialogElementCreated();

    let newTab = null;
    let isPageCenter = options.noteData?.article === pageCenter;
    let isNoteInDashboard = isPageCenter && !options.isNewWindow ? scrollToNoteInDashboard(options.noteData?.noteGuid) : false;
    if (options.isNewWindow || !isNoteInDashboard) {
        newTab = new DialogTab();
        newTab.options = options;
        newTab.type = options.type;
        newTab.uniqueDialogKey = key; // Assignation de la clé
        newTab.dialogTitle = options.title || 'Dialogue';
        newTab.contentRenderer = options.contentRenderer;
        
        dialogWin.addTabEnd(newTab, true);
    }

    dialogWin.showDialogWindow(true);

    setDialogWindow(dialogWin.numWin);

    if (dialogWin.isSidebarMode()) {
        appendDialogToSidebarPane(dialogElement, dialogWin);
    } 
    else {
        if (!dialogElement.parentNode || dialogElement.parentNode !== document.body) {
            document.body.appendChild(dialogElement);
        }
    }

    updateDialogTitleContent(dialogElement, newTab);

    if(!dialogWin.isFullscreen()) {
        showFloatingButton();
    }
    return dialogElement;
}

// ─── showDialogFromHistory REVISITÉ ───────────────────────────────────────────
function showDialogFromHistory(dialogTab) {
    const dialogWin = dialogTab.getWin();
    dialogWin.setCurrentTab(dialogTab.numTab);
    dialogWin.showDialogWindow(true);

    const dialogElement = dialogWin.dialogElement;

    if (dialogWin.isSidebarMode()) {
        appendDialogToSidebarPane(dialogElement, dialogWin);
    }

    const activeSidebarWindow = getActiveSidebarWindow();
    const shouldSidebar = dialogWin.isSidebarMode() || (activeSidebarWindow && sidebarPane && sidebarPane.style.display !== 'none');
    setSidebarPanelVisibility(shouldSidebar);
    globalSidebarModeEnabled = shouldSidebar;

    updateFloatingButtonForClose();
    return dialogElement;
}

// --- Constantes d'Icônes ---
const ARROW_BACK = 'jwi-arrow-to-bar-right';

// Icônes pour les différents types de dialogue
const DIALOG_ICONS = {
    'verse': 'jwi-bible',
    'verse-references': 'jwi-bible-comparison',
    'verse-info': 'jwi-bible-gem',
    'publication': 'jwi-book-stack',
    'footnote': 'jwi-quote-circle',
    'note': 'jwi-note',
    'paragraph-info': 'jwi-gem',
    'outline': 'jwi-bible',
    'marginal-chapter': 'jwi-cross-reference',
    'default': 'jwi-gem'
};

const ALL_ICON_CLASSES = [ARROW_BACK, ...Object.values(DIALOG_ICONS)];

function updateButtonIcon(btn, newIconClass) {
    // 1. On supprime toutes les anciennes classes d'icônes pour éviter les doublons
    btn.classList.remove(...ALL_ICON_CLASSES);
    
    // 2. On ajoute la nouvelle classe
    btn.classList.add(newIconClass);
}

function getCurrentDialogContainer() {
    if (currentDialogTab === null || dialogWindowsHistory.length === 0) {
        return null;
    }
    const dialogElement = currentDialogTab.dialogElement;

    if (dialogElement && !currentDialogTab.isDialogClosed) {
        //return dialogElement.querySelector('#contentContainer');
        return dialogElement._dialogData._zones.contentContainer;
    }

    return null;
}

function createEmptyNotesContent(container) {
    container.style.display = 'flex';
    container.style.justifyContent = 'center';
    container.style.height = '100%';
    const empty = document.createElement('p');
    empty.dataset.i18n = 'noContent';
    empty.textContent = t('noContent');
    container.replaceChildren(empty);
}

function sortNotesByHighlightOrder(notesArray, blockRangesArray) {
    // 1. Créer une map correcte : [clé, valeur] -> [UserMarkGuid, blockRange]
    const blockRangesMap = new Map(blockRangesArray.map(br => [br.UserMarkGuid, br]));

    return [...notesArray].sort((noteA, noteB) => {
        const highlightA = blockRangesMap.get(noteA.UserMarkGuid);
        const highlightB = blockRangesMap.get(noteB.UserMarkGuid);

        // Gestion des cas où une note n'a pas de surlignage associé (placées à la fin)
        if (!highlightA && !highlightB) return 0;
        if (!highlightA) return 1;
        if (!highlightB) return -1;

        // 2. Si les surlignages sont dans des paragraphes différents, tri par paragraphe
        if (highlightA.Identifier !== highlightB.Identifier) {
            // Optionnel : localeCompare si Identifier est une chaîne (ex: "p1", "p2")
            // ou soustraction directe si c'est un ID numérique
            return String(highlightA.Identifier).localeCompare(String(highlightB.Identifier), undefined, {numeric: true});
        }

        // 3. Même paragraphe : tri par StartToken croissant
        return highlightA.StartToken - highlightB.StartToken;
    });
}

// ═══════════════════════════════════════════════════════════════════════════
// DIALOG DE BASE : aperçu du chapitre + informations des versets (Bible)
// ou notes de bas de page (articles), en plus du dashboard des notes.
//
// Disposition : [ aperçu du chapitre ] [ notes ] [ versets / notes de bas de page ]
// Tout est affiché déplié, sans onglets.
// ═══════════════════════════════════════════════════════════════════════════

const baseDialogViewState = {
    pendingVerse: null,     // verset touché dans la Bible : le dialog de base doit y défiler
    pendingIndex: null,
    pendingFootnote: null,  // note de bas de page touchée dans la Bible : {fnid, index, fallback}
    scrollByIndex: new Map(), // position du dialog de base, PAR page (retrouvée au retour d'un lien, même après être passé par une autre page)
    renderedIndex: null,    // page actuellement dessinée dans le dialog de base (garde-fou : on n'enregistre le scroll que pour elle)
    targetScroll: 0,
    restoring: false,
    renderToken: 0,
    renderPromise: Promise.resolve(), // dernier dessin du dialog de base (voir waitBaseDialogRendered)
    highlightedFn: null,    // note de bas de page / renvoi sélectionné {fnid, index, kind} : reste en évidence jusqu'à la suivante
    dirty: true             // le contenu dessiné est périmé (notes, textes, tags, caches) : à redessiner à l'affichage
};

// Enregistre tout de suite la position du dialog de base pour la page courante
// (appelé avant de quitter la page : le scroll event peut arriver trop tard).
function saveBaseScrollNow() {
    const state = baseDialogViewState;
    if (state.restoring || state.renderedIndex !== currentIndex) return;
    const win0 = dialogWindowsHistory[0];
    const c = win0?.dialogElement?._zones?.contentContainer;
    if (!win0 || !win0.hasBaseNote || win0.currentNumTab !== 0 || !c || !isRendered(c)) return;
    state.scrollByIndex.set(currentIndex, c.scrollTop);
}

// Données du chapitre / de l'article, par index de page.
//  - *Cache : la requête (promesse), partagée entre le préchargement et l'affichage
//  - *Ready : le résultat une fois arrivé -> réaffichage immédiat, sans aucun chargement
const baseInfoCache = new Map();
const baseInfoReady = new Map();
const baseGuideCache = new Map();
const baseGuideReady = new Map();

function loadBaseDialogInfo(index) {
    if (!baseInfoCache.has(index)) {
        const isChapter = cachedPages[index]?.isBibleChapter ?? false;

        const request = isChapter
            ? window.webview_plus.callHandler('fetchChapterInfo', index).then(res => ({
                kind: 'chapter',
                className: res?.className ?? '',
                outline: res?.outline ?? [],                      // racines de l'aperçu (avec leur arbre HTML)
                outlineTitle: res?.outlineTitle ?? null,           // Document.Title du document d'aperçu
                outlineClassName: res?.outlineClassName ?? null,
                outlineDocument: res?.outlineDocument ?? null,     // emplacement + surlignages du document d'aperçu
                verses: res?.verses ?? [],
                chapterTitle: res?.chapterTitle ?? null,          // BibleBook.ChapterDisplayTitle
                titleCommentary: res?.titleCommentary ?? [],      // ParagraphCommentary du paragraphe du titre
                titleFootnotes: res?.titleFootnotes ?? [],        // notes de bas de page du titre
                marginalGroups: res?.marginalGroups ?? []         // renvois classés (récits parallèles, citations, compléments)
            }))
            : window.webview_plus.callHandler('fetchDocumentFootnotes', index).then(res => ({
                kind: 'document',
                className: res?.className ?? '',
                footnotes: res?.footnotes ?? [],
                endnotes: res?.endnotes ?? [],
                paragraphLabels: res?.paragraphLabels ?? {},   // ordinal du paragraphe -> numéro affiché
                questions: res?.questions ?? {}                // ordinal d'une question -> {targetOrdinal, targetLabel}
            }));

        baseInfoCache.set(index, request.then(data => {
            baseInfoReady.set(index, data);
            return data;
        }).catch(err => {
            console.error('Base dialog info error:', err);
            baseInfoCache.delete(index);
            return null;
        }));
    }
    return baseInfoCache.get(index);
}

// Versets qui ont un guide de recherche (+ vidéos du guide « Bonne nouvelle selon Jésus »).
// Seul le lien est préparé : le contenu du guide n'est cherché qu'au clic.
function loadBaseGuideInfo(index) {
    if (!baseGuideCache.has(index)) {
        baseGuideCache.set(index, window.webview_plus.callHandler('fetchChapterGuideInfo', index)
            .then(res => {
                const list = Array.isArray(res) ? res : [];
                baseGuideReady.set(index, list);
                return list;
            })
            .catch(err => {
                console.error('Base guide info error:', err);
                baseGuideCache.delete(index);
                return [];
            }));
    }
    return baseGuideCache.get(index);
}

// ── Guide de recherche (rsg) ────────────────────────────────────────────────
// Même Bible => même réponse : undefined = inconnu, true = à télécharger, false = rien à proposer
let researchGuideStatusPromise = null;
let researchGuideStatusReady;

function loadResearchGuideStatus() {
    if (!researchGuideStatusPromise) {
        researchGuideStatusPromise = Promise.resolve(window.webview_plus.callHandler('fetchResearchGuideStatus'))
            .then(res => {
                researchGuideStatusReady = res?.needsDownload === true;
                return researchGuideStatusReady;
            })
            .catch(err => {
                console.error('Research guide status error:', err);
                researchGuideStatusPromise = null;
                researchGuideStatusReady = false;
                return false;
            });
    }
    return researchGuideStatusPromise;
}

function resetResearchGuideStatus() {
    researchGuideStatusPromise = null;
    researchGuideStatusReady = undefined;
}

function createResearchGuideBanner() {
    const banner = document.createElement('div');
    banner.className = 'base-research-guide';

    const header = document.createElement('div');
    header.className = 'base-research-guide-header';

    const icon = document.createElement('span');
    icon.className = 'jwf-jw-icons-all jwi-publications-pile base-guide-icon';
    header.appendChild(icon);

    const title = document.createElement('span');
    title.className = 'base-research-guide-title';
    title.setAttribute('data-i18n', 'label_guide');
    title.textContent = t('label_guide', 'Guide de recherche');
    header.appendChild(title);
    banner.appendChild(header);

    const text = document.createElement('p');
    text.className = 'base-research-guide-text';
    text.setAttribute('data-i18n', 'researchGuideHint');
    text.textContent = t('researchGuideHint', '');
    banner.appendChild(text);

    const btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'base-research-guide-btn';
    btn.setAttribute('data-i18n', 'researchGuideDownload');
    btn.textContent = t('researchGuideDownload', 'Télécharger');
    btn.addEventListener('click', async () => {
        if (btn.disabled) return;
        btn.disabled = true;
        const loader = createDialogLoader(true);
        btn.style.display = 'none';
        banner.appendChild(loader);

        let ok = false;
        try {
            ok = await window.webview_plus.callHandler('downloadResearchGuide') === true;
        }
        catch (e) {
            console.error('downloadResearchGuide error:', e);
        }

        if (ok) {
            clearBaseDialogCaches(); // relit aussi le statut du guide (désormais téléchargé)
            try { await updateNotesInBaseDialog(false); } catch (e) { console.error(e); }
        }
        else {
            loader.remove();
            btn.style.display = '';
            btn.disabled = false;
        }
    });
    banner.appendChild(btn);

    return banner;
}

// Tout ce qu'il faut pour afficher le dialog de base d'une page, demandé en même temps
function loadBaseDialogData(index) {
    const isChapter = cachedPages[index]?.isBibleChapter ?? false;
    return Promise.all([
        loadBaseDialogInfo(index),
        isChapter ? loadBaseGuideInfo(index) : Promise.resolve([]),
        isChapter ? loadResearchGuideStatus() : Promise.resolve(false)
    ]).then(([info, guide]) => ({ info, guide }));
}

// Données déjà arrivées (null si pas encore) : le dialog peut alors s'afficher complet, tout de suite
function getReadyBaseData(index) {
    const info = baseInfoReady.get(index);
    if (!info) return null;
    if (info.kind !== 'chapter') return { info, guide: [] };

    const guide = baseGuideReady.get(index);
    return guide && researchGuideStatusReady !== undefined ? { info, guide } : null;
}

// Lancé dès que la page est affichée si le dialog de base existe : à son ouverture tout est prêt
function prefetchBaseDialogInfo(index) {
    if (!cachedPages[index]) return;
    // Sans dialog ouvert on ne précharge que si la page a des notes : à leur ouverture (ajout de note, clic sur une
    // note de bas de page) le dialog de base s'affiche alors d'un coup, sans chargement qui fait ramer.
    if (dialogWindowsHistory.length === 0 && !(Array.isArray(notes) && notes.length > 0)) return;
    try { loadBaseDialogData(index); } catch (e) { console.error('prefetchBaseDialogInfo error:', e); }
}

function clearBaseDialogCaches() {
    baseDialogViewState.dirty = true;
    baseInfoCache.clear();
    baseInfoReady.clear();
    baseGuideCache.clear();
    baseGuideReady.clear();
    resetResearchGuideStatus();
}

// ── Position du dialog de base ──────────────────────────────────────────────
// Le dialog est redessiné au retour d'un lien, quand une note change... : on retrouve la position
// où on était (même page) au lieu de revenir en haut.
function bindBaseScrollTracking(container) {
    if (!container || typeof container.addEventListener !== 'function' || container.__baseScrollBound) return;
    container.__baseScrollBound = true;

    container.addEventListener('scroll', () => {
        const state = baseDialogViewState;
        if (state.restoring) return; // pendant le (re)chargement la hauteur change : on n'enregistre pas

        const win0 = dialogWindowsHistory[0];
        if (!win0 || !win0.hasBaseNote || win0.currentNumTab !== 0 || win0.dialogElement?._zones?.contentContainer !== container) return;

        if (state.renderedIndex !== currentIndex) return; // le contenu affiché n'est pas (encore) celui de la page courante
        state.scrollByIndex.set(currentIndex, container.scrollTop);
    }, { passive: true });
}

// Dessine d'un seul coup tout le dialog de base : mes notes, aperçu, versets (ou notes de bas de page), guide
function fillBaseDialog(ctx, info, guide) {
    const { rootContainer, outlineContainer, contentContainer, infoContainer, hasNotes, isBibleMode, index } = ctx;

    try {
        if (info?.kind === 'chapter') {
            // Guide de recherche existant dans la langue de la Bible mais pas téléchargé
            if (researchGuideStatusReady === true) {
                rootContainer.insertBefore(createResearchGuideBanner(), rootContainer.firstChild);
            }

            // Renvois du chapitre (récits parallèles, citations, compléments) : tout en haut du dialog, au-dessus
            // même de la bannière du guide de recherche. Insérés EN DERNIER (après la bannière) pour rester premiers.
            // marginalGroups ne contient que des renvois réellement rattachés à un verset : vide = pas de ligne.
            if (info.marginalGroups && info.marginalGroups.length > 0) {
                rootContainer.insertBefore(createChapterMarginalRow(info, index), rootContainer.firstChild);
            }


            // Bible : tout est rangé par verset (mes notes, commentaires, médias, notes de bas de page, guide)
            if (hasNotes) renderBibleNotes(infoContainer, info.chapterTitle);

            if (info.outline.length > 0) {
                renderChapterOutline(outlineContainer, info, index);
            }
            if (info.verses.length > 0 || (info.titleCommentary?.length ?? 0) > 0 || (info.titleFootnotes?.length ?? 0) > 0) { // (le titre est filtré dans renderChapterVersesInfo)
                renderChapterVersesInfo(infoContainer, info, index);
            }
            if (guide && guide.length > 0) {
                applyGuideInfo(infoContainer, guide, index);
            }
        }
        else if (info?.kind === 'document') {
            // Article : mes notes et les notes de bas de page, rangées par paragraphe
            renderDocumentBlocks(infoContainer, info, hasNotes ? sortNotesByHighlightOrder(notes, blockRanges) : []);
        }
        else if (hasNotes) {
            // Infos indisponibles : au moins mes notes, en liste simple
            if (isBibleMode) {
                renderBibleNotes(infoContainer);
            }
            else {
                const sortedNotes = sortNotesByHighlightOrder(notes, blockRanges);
                sortedNotes.forEach((note, i) => {
                    const noteElement = NoteUI.createCard(contentContainer, {
                        noteData: {
                            noteGuid: note.Guid,
                            title: note.Title,
                            content: note.Content,
                            tagsId: note.TagsId,
                            lastModified: note.LastModified,
                            colorIndex: note.ColorIndex
                        }
                    });
                    if (noteElement) noteElement.style.marginBottom = i === sortedNotes.length - 1 ? '0px' : '16px';
                });
            }
        }
    }
    catch (e) {
        console.error('fillBaseDialog error:', e);
    }

    // Les liens recréés retrouvent leur fond gris tant que leur fenêtre est ouverte, et la note choisie reste en évidence
    reapplyOpenedLinkMarks(rootContainer);
    reapplyFootnoteHighlight(rootContainer, index);

    const hasResearchBanner = !!rootContainer.querySelector(':scope > .base-research-guide');
    const hasMarginalRow = !!rootContainer.querySelector(':scope > .base-marginal-row');
    const isEmpty = !hasResearchBanner && !hasMarginalRow && outlineContainer.childElementCount === 0 && contentContainer.childElementCount === 0 && infoContainer.childElementCount === 0;
    if (isEmpty) {
        createEmptyNotesContent(rootContainer);
    }
    else {
        rootContainer.style.paddingBottom = '60px';
    }
}

// Après le dessin : verset / note touchés, sinon position précédente
function finishBaseRender(ctx) {
    const { dialogContainer, rootContainer, token, index } = ctx;
    const state = baseDialogViewState;
    if (token !== state.renderToken) return;

    const verseDone = applyPendingBaseVerse();
    const footnoteDone = applyPendingBaseFootnote();

    // Le contenu a pu être remplacé (autre onglet affiché pendant le chargement) : on ne touche alors pas au scroll
    if (rootContainer.isConnected && !verseDone && !footnoteDone && state.targetScroll > 0) {
        dialogContainer.scrollTop = state.targetScroll;
    }

    // Note de bas de page touchée mais introuvable ici : on ouvre la note comme avant
    resolvePendingBaseFootnoteFallback(index);

    state.restoring = false;
    if (rootContainer.isConnected) {
        state.renderedIndex = index;
        state.scrollByIndex.set(index, dialogContainer.scrollTop);
    }
}

// Liens de l'aperçu (jwpub://c/F:.../10:1 ou .../10:1-24:34) : le verset est dans le chapitre affiché juste à côté,
// on le met en évidence dans le chapitre au lieu d'ouvrir une fenêtre.
function interceptOutlineVerseLinks(articleEl) {
    articleEl.addEventListener('click', (event) => {
        const a = event.target?.closest?.('a[href]');
        if (!a || !articleEl.contains(a)) return;

        const m = /\/(\d+):(\d+)(?:-(\d+):(\d+))?\s*$/.exec(a.getAttribute('href') || '');
        if (!m) return;

        const cur = chapterNumber == null ? null : Number(chapterNumber);
        const beginCh = parseInt(m[1], 10), beginV = parseInt(m[2], 10);
        const endCh = m[3] != null ? parseInt(m[3], 10) : beginCh;
        const endV = m[4] != null ? parseInt(m[4], 10) : beginV;

        // Partie du lien qui tombe dans CE chapitre (une plage peut commencer avant ou finir après)
        if (cur == null || beginCh > cur || endCh < cur) return;
        const jumpBegin = beginCh < cur ? 1 : beginV;
        const jumpEnd = endCh > cur ? 999 : Math.max(endV, jumpBegin);

        event.preventDefault();
        event.stopImmediatePropagation();
        closeDialogsIfPortrait();
        jumpToBlockId('page-center', jumpBegin, jumpEnd);
    }, true);
}

// Surlignage des paragraphes de l'aperçu : ils appartiennent au Document d'aperçu (même emplacement que dans
// l'aperçu du livre). `doc` = info.outlineDocument : { mepsDocumentId, mepsLanguageId, keySymbol, issueTagNumber, blockRanges }
function enableOutlineHighlight(articleEl, doc) {
    if (!doc || doc.mepsDocumentId == null) return;

    wrapWordsWithSpan(articleEl, false);
    const map = fetchAllParagraphsOfTheArticle(articleEl);
    // Plusieurs racines peuvent partager le même conteneur : on garde les paragraphes déjà enregistrés
    const previousMap = (articleEl.parentElement ?? articleEl).__selCtx?.map;
    if (previousMap) previousMap.forEach((v, k) => { if (!map.has(k)) map.set(k, v); });
    // Racine = le CONTENEUR de l'article (comme pour un extrait ou une question) : addNoteWithGuid y cherche l'<article>
    registerSelectionRoot(articleEl.parentElement ?? articleEl, map, doc);

    (doc.blockRanges ?? []).forEach(b => {
        const paragraphInfo = map.get(b.Identifier);
        if (paragraphInfo) addBlockRange(paragraphInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
    });

    // Notes de l'aperçu : icône dans la marge, comme pour un extrait (le conteneur est le parent de l'article)
    const noteRoot = articleEl.parentElement;
    if (noteRoot) {
        const outlineNotes = liveNotes(doc.notes);
        outlineNotes.forEach(note => {
            const paragraphInfo = map.get(note.BlockIdentifier);
            if (!paragraphInfo) return;
            const matching = (doc.blockRanges ?? []).find(b => b.UserMarkGuid === note.UserMarkGuid);
            addNoteWithGuid(noteRoot, paragraphInfo, matching?.UserMarkGuid ?? null, note.Guid, note.ColorIndex ?? 0, false);
        });
        if (outlineNotes.length > 0) repositionAllNotes(noteRoot);
    }
}

// ── Aperçu du chapitre (BibleOutlineEntry) ──────────────────────────────────
// Le titre est celui du document d'aperçu (Document.Title) : « Vue d'ensemble de Matthieu », « Genèse - Aperçu »...
// Chaque racine (entrée sans parent) du chapitre :
//  - Class 115 : son arbre HTML est affiché tel quel dans le dialog de base
//  - autre (114) : seul le niveau 1 est affiché, en lien bleu ; ses enfants s'ouvrent dans une fenêtre
// Plusieurs racines possibles : plusieurs liens, chacun avec sa fenêtre.
function renderChapterOutline(container, info, index) {
    const roots = info.outline;
    const outlineClass = info.outlineClassName || info.className;
    const bookName = (cachedPages[index]?.title ?? '').replace(/\s*\d+\s*$/, '').trim();
    const hasInline = roots.some(root => root.class === 115);

    const title = document.createElement('div');
    title.className = 'base-section-title';
    if (info.outlineTitle) {
        title.textContent = info.outlineTitle;
    }
    else {
        // Titre du document introuvable : texte par défaut
        title.textContent = hasInline
            ? `${bookName} - ${t('chapterOutline')}`
            : t('bookOverview', 'Vue d’ensemble de {book}').replace('{book}', bookName);
    }
    container.appendChild(title);

    const wrapper = document.createElement('div');
    wrapper.className = 'base-outline';
    container.appendChild(wrapper);

    roots.forEach(root => {
        if (root.class === 115) {
            // Arbre HTML tel quel
            const articleEl = document.createElement('article');
            articleEl.className = `article-dialog base-outline-html ${outlineClass || ''}`;
            articleEl.innerHTML = root.tree;
            wrapper.appendChild(articleEl);
            enableOutlineHighlight(articleEl, info.outlineDocument);
            interceptOutlineVerseLinks(articleEl);
            setupLinksListeners(articleEl, null);
            return;
        }

        // Niveau 1 seul, en lien : les liens (<a>) du texte sont retirés pour que tout le texte soit le lien
        const link = document.createElement('div');
        link.className = 'base-link base-outline-link';
        link.innerHTML = root.text;
        link.querySelectorAll('a').forEach(a => a.replaceWith(...a.childNodes));

        link.addEventListener('click', (e) => {
            e.preventDefault();
            if (root.hasChildren) {
                openOutlineDialog(root, info.outlineTitle || link.textContent.trim(), outlineClass, info.outlineDocument);
            }
            else {
                // Rien à ouvrir : on va au verset où commence cette partie du plan
                closeDialogsIfPortrait();
                jumpToBlockId('page-center', root.jumpBegin, root.jumpEnd);
            }
        });

        wrapper.appendChild(link);
    });
}

// ── Renvois du chapitre ─────────────────────────────────────────────────────
// Ligne « Renvois » du dialog de base ; au clic, une fenêtre classe les renvois du chapitre
function createChapterMarginalRow(info, index) {
    const row = document.createElement('div');
    row.className = 'base-guide-row base-marginal-row';

    const icon = document.createElement('span');
    icon.classList.add('jwf-jw-icons-all', 'jwi-cross-reference', 'base-guide-icon');

    const text = document.createElement('span');
    text.className = 'base-link';
    text.setAttribute('data-i18n', 'marginalReferences');
    text.textContent = t('marginalReferences', 'Renvois');

    row.append(icon, text);
    row.addEventListener('click', () => openChapterMarginalDialog(info, index));
    return row;
}

const MARGINAL_CLASSIFICATIONS = {
    2: { icon: 'jwi-parallel-bars-circle', key: 'marginalParallel', fallback: 'Récits parallèles' },
    3: { icon: 'jwi-quote-circle', key: 'marginalQuotation', fallback: 'Citations' },
    1: { icon: 'jwi-information-circle', key: 'marginalGeneral', fallback: 'Compléments d’information' }
};

function openChapterMarginalDialog(info, index) {
    showDialog({
        title: t('marginalReferences', 'Renvois'),
        titleKey: 'marginalReferences',
        type: 'marginal-chapter',
        article: pageCenter,
        replace: false,
        href: `chapter-marginal-${index}`,
        contentRenderer: (contentContainer) => {
            const root = document.createElement('div');
            root.className = 'base-marginal-dialog';

            (info.marginalGroups || []).forEach(group => {
                const def = MARGINAL_CLASSIFICATIONS[group.classification];
                if (!def) return;

                const heading = document.createElement('div');
                heading.className = 'base-section-title base-marginal-heading';

                const icon = document.createElement('span');
                icon.classList.add('jwf-jw-icons-all', def.icon, 'base-marginal-heading-icon');

                const label = document.createElement('span');
                label.setAttribute('data-i18n', def.key);
                label.textContent = t(def.key, def.fallback);

                heading.append(icon, label);
                root.appendChild(heading);

                group.items.forEach(item => {
                    const wrapper = document.createElement('div');
                    wrapper.className = 'article-container-wrapper base-marginal-item';

                    const articleEl = document.createElement('article');
                    articleEl.className = `article-dialog ${info.className || ''}`;

                    const symbol = document.createElement('div');
                    symbol.className = 'base-marginal-symbol';
                    symbol.textContent = item.marginalSymbol || '';
                    articleEl.appendChild(symbol);

                    const line = document.createElement('p');
                    line.className = 'base-note-line';
                    (item.refs || []).forEach((ref, i) => {
                        if (i > 0) line.appendChild(document.createTextNode('; '));
                        const link = document.createElement('a');
                        link.className = 'b base-link';
                        link.setAttribute('href', ref.href);
                        link.textContent = ref.text;
                        line.appendChild(link);
                    });
                    articleEl.appendChild(line);

                    wrapper.appendChild(articleEl);
                    root.appendChild(wrapper);
                });
            });

            contentContainer.appendChild(root);
            setupLinksListeners(root, null);
        }
    });
}

// Fenêtre d'une racine de l'aperçu : ses enfants, avec la même construction HTML
function openOutlineDialog(root, title, className, outlineDocument = null) {
    showDialog({
        title,
        type: 'outline',
        article: pageCenter,
        replace: false,
        href: `outline-${root.id}`,
        contentRenderer: (contentContainer) => {
            const wrapper = document.createElement('div');
            wrapper.className = 'article-container-wrapper';

            const articleEl = document.createElement('article');
            articleEl.className = `article-dialog base-outline-html ${className || ''}`;
            articleEl.innerHTML = root.text + root.tree;

            wrapper.appendChild(articleEl);
            contentContainer.appendChild(wrapper);
            enableOutlineHighlight(articleEl, outlineDocument);
            interceptOutlineVerseLinks(articleEl);
            setupLinksListeners(wrapper, null);
        }
    });
}

// ── Versets du chapitre qui ont du contenu (tout déplié) ────────────────────
function createVerseBlock(number, label) {
    const block = document.createElement('div');
    block.className = 'base-verse-block';
    block.dataset.verse = number;

    // Un paragraphe sans numéro n'a pas de titre
    if (label) {
        const heading = document.createElement('div');
        heading.className = 'base-section-title base-verse-heading';
        heading.textContent = label;
        block.appendChild(heading);
    }

    // Ordre fixe : commentaires, médias, notes de bas de page / renvois, mes notes, guide de recherche
    ['commentary', 'medias', 'footnotes', 'mynotes', 'guide'].forEach(name => {
        const zone = document.createElement('div');
        zone.className = `bv-${name}`;
        block.appendChild(zone);
    });

    // Les liens des renvois (versets) s'ouvrent comme dans la page
    setupLinksListeners(block.querySelector('.bv-footnotes'), null);
    return block;
}

function ensureVerseBlock(container, number, label) {
    const blocks = Array.from(container.children).filter(el => el.classList.contains('base-verse-block'));
    const existing = blocks.find(el => Number(el.dataset.verse) === number);
    if (existing) return existing;

    const block = createVerseBlock(number, label);
    const next = blocks.find(el => Number(el.dataset.verse) > number);
    container.insertBefore(block, next || null);
    return block;
}

// Réutilise le rendu (extraits, médias) du dialogue d'infos d'un verset, mais sans onglets : une seule clé à la fois
function renderVerseInfoKey(container, key, items, title, verse) {
    if (!items || items.length === 0) return;

    const info = { title, commentary: [], medias: [], guide: [], footnotes: [], notes: [], versions: [] };
    info[key] = items;

    buildVerseInfoDialogOptions(pageCenter, info, `base-${key}-${verse}`, verse, false, {
        dialogState: { currentTab: null, expandedStates: {} }
    }).contentRenderer(container);
}

function renderChapterVersesInfo(container, data, index) {
    // Bloc du titre du chapitre (au-dessus du verset 1) : BibleBook.ChapterDisplayTitle + commentaires du paragraphe du titre
    // Seulement si la page affichée a vraiment un titre (paragraphe 1 du <header>) : jamais sur les autres chapitres du livre
    const hasTitleParagraph = index !== currentIndex || !!pageCenter.querySelector('header [data-pid]');
    const titleCommentary = hasTitleParagraph ? (data.titleCommentary ?? []) : [];
    const titleFootnotes = hasTitleParagraph ? (data.titleFootnotes ?? []) : [];
    if (titleCommentary.length > 0 || titleFootnotes.length > 0) {
        const titleLabel = data.chapterTitle || (cachedPages[index]?.title ?? '');
        const titleBlock = ensureVerseBlock(container, 0, titleLabel);
        renderVerseInfoKey(titleBlock.querySelector('.bv-commentary'), 'commentary', titleCommentary, titleLabel, 0);
        renderBaseNotes(titleBlock.querySelector('.bv-footnotes'), titleFootnotes, data.className);
    }

    data.verses.forEach(v => {
        const block = ensureVerseBlock(container, v.number, v.label);

        renderVerseInfoKey(block.querySelector('.bv-commentary'), 'commentary', v.commentary, v.label, v.number);
        renderVerseInfoKey(block.querySelector('.bv-medias'), 'medias', v.medias, v.label, v.number);
        renderBaseNotes(block.querySelector('.bv-footnotes'), v.footnotes, data.className);
    });

    repositionAllNotes(container);
}

// Une note de bas de page du dialog de base AFFICHE ses surlignages déjà enregistrés (relus par fetchFootnote, comme
// dans le dialog d'une seule note) mais n'est PAS une zone de surlignage : on ne peut pas y surligner.
// `wrapTarget` : élément dont on découpe le texte en mots (sans le symbole de la note, qui ne doit pas être un jeton).
function showBaseFootnoteHighlights(wrapper, fnid, wrapTarget) {
    if (!wrapper || fnid === undefined || fnid === null) return;

    if (wrapTarget) wrapWordsWithSpan(wrapTarget, false);
    const map = fetchAllParagraphsOfTheArticle(wrapper, false);
    if (map.size === 0) return; // note sans paragraphe identifié (data-pid) : rien à rattacher

    const pageIndex = currentIndex;
    Promise.resolve(window.webview_plus.callHandler('fetchFootnote', String(fnid)))
        .then(fn => {
            if (!fn || !wrapper.isConnected || pageIndex !== currentIndex) return;
            const paragraphs = [...map.values()];
            (fn.blockRanges || []).forEach(b => {
                const paragraphInfo = paragraphs.find(pInfo => pInfo.id === b.Identifier);
                if (!paragraphInfo || !paragraphInfo.paragraphs?.length) return;
                addBlockRange(paragraphInfo, b.StartToken - FOOTNOTE_TOKEN_OFFSET, b.EndToken - FOOTNOTE_TOKEN_OFFSET, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
            });
        })
        .catch(e => console.error('showBaseFootnoteHighlights error:', e));
}

// Un geste de surlignage en cours (ou sa barre d'outils) ne doit pas compter comme un « toucher » sur la note
// Texte sélectionné avec la sélection native (pour le copier) dans `el` : un toucher ne doit pas le défaire
function hasNativeSelectionIn(el) {
    const sel = window.getSelection && window.getSelection();
    if (!sel || sel.isCollapsed || sel.rangeCount === 0) return false;
    return el.contains(sel.anchorNode) || el.contains(sel.focusNode);
}

function isHighlightGestureActive() {
    return isSelecting || isLongPressing || !!document.querySelector('.toolbar:not([data-status="closing"])');
}

// Notes de bas de page (symbole + texte) et renvois (symbole + liens vers les versets), comme dans la page
function renderBaseNotes(zone, items, className) {
    if (!items || items.length === 0) return;

    let footnoteCount = 0;

    items.forEach(item => {
        const wrapper = document.createElement('div');
        wrapper.className = 'article-container-wrapper base-footnote';

        const articleEl = document.createElement('article');
        articleEl.className = `article-dialog ${className || ''}`;

        const line = document.createElement('p');
        line.className = 'base-note-line';

        if (item.type === 'footnote') {
            footnoteCount++;
            wrapper.dataset.fnid = item.footnoteIndex;

            // Même symbole que l'appel de note dans la page
            const marker = pageCenter.querySelector(`.fn[data-fnid="${item.footnoteIndex}"]`);
            const symbol = document.createElement('span');
            symbol.className = 'fn-symbol';
            symbol.textContent = (marker?.textContent || '').trim() || getFootnoteLetter(footnoteCount);
            line.appendChild(symbol);
            line.appendChild(document.createTextNode(' '));
            if (item.html) {
                const htmlSpan = document.createElement('span');
                htmlSpan.className = 'base-note-html';
                htmlSpan.innerHTML = item.html;
                line.appendChild(htmlSpan);
            }
            else {
                line.appendChild(document.createTextNode(item.content ?? ''));
            }

            // Toucher la note met son appel en évidence dans la page (un lien garde son propre comportement)
            wrapper.style.cursor = 'pointer';
            wrapper.addEventListener('click', (e) => {
                if (e.target.closest && e.target.closest('a[href]')) return;
                if (isHighlightGestureActive() || hasNativeSelectionIn(wrapper)) return;
                highlightFootnoteInPage(item.footnoteIndex);
            });
        }
        else {
            const symbol = document.createElement('span');
            symbol.className = 'base-marginal-symbol';
            symbol.textContent = item.marginalSymbol || '';
            line.appendChild(symbol);
            line.appendChild(document.createTextNode(' '));

            // Toucher le renvoi (hors lien) le sélectionne : gris ici et sur l'appel dans la page
            if (item.blockNumber !== undefined && item.blockNumber !== null) {
                wrapper.dataset.mid = item.blockNumber;
                wrapper.classList.add('base-marginal');
                wrapper.style.cursor = 'pointer';
                wrapper.addEventListener('click', (e) => {
                    if (e.target.closest && e.target.closest('a[href]')) return;
                    highlightMarginalInPage(item.blockNumber);
                });
            }

            (item.refs || []).forEach((ref, i) => {
                if (i > 0) line.appendChild(document.createTextNode('; '));
                const link = document.createElement('a');
                link.className = 'b base-link';
                link.setAttribute('href', ref.href);
                link.textContent = ref.text;
                line.appendChild(link);
            });
        }

        articleEl.appendChild(line);
        wrapper.appendChild(articleEl);
        zone.appendChild(wrapper);

        if (item.type === 'footnote') {
            const htmlSpan = wrapper.querySelector('.base-note-html');
            if (htmlSpan) showBaseFootnoteHighlights(wrapper, item.footnoteIndex, htmlSpan);
        }
    });
}

// Mes notes : dans le bloc de leur verset, avec les commentaires, médias, notes de bas de page...
function getPageNotesZone(container) {
    let zone = container.querySelector(':scope > .base-page-notes');
    if (!zone) {
        zone = document.createElement('div');
        zone.className = 'base-page-notes';
        container.insertBefore(zone, container.firstChild);
    }
    return zone;
}

function renderBibleNotes(container, titleLabel = '') {
    if (!Array.isArray(notes) || notes.length === 0) return;

    const chapterNumber = (cachedPages[currentIndex]?.title ?? '').match(/(\d+)\s*$/)?.[1] ?? '';

    sortNotesByHighlightOrder(notes, blockRanges).forEach(note => {
        let zone;

        if (note.BlockIdentifier && note.BlockType === 1) {
            // Note du titre du chapitre (paragraphe) : bloc de titre, avant le verset 1
            const block = ensureVerseBlock(container, 0, titleLabel || (cachedPages[currentIndex]?.title ?? ''));
            zone = block.querySelector('.bv-mynotes');
        }
        else if (note.BlockIdentifier) {
            const verse = Number(note.BlockIdentifier);
            const block = ensureVerseBlock(container, verse, `${chapterNumber}:${verse}`);
            zone = block.querySelector('.bv-mynotes');
        }
        else {
            zone = getPageNotesZone(container); // note de page, sans verset
        }

        const noteElement = NoteUI.createCard(zone, {
            noteData: {
                noteGuid: note.Guid,
                title: note.Title,
                content: note.Content,
                tagsId: note.TagsId,
                lastModified: note.LastModified,
                colorIndex: note.ColorIndex
            }
        });

        if (noteElement) noteElement.style.marginBottom = '12px';
    });
}

// Un verset (ou la page) n'a plus rien à afficher : on retire son titre
function isVerseBlockEmpty(block) {
    return Array.from(block.querySelectorAll('[class^="bv-"]')).every(zone => zone.childElementCount === 0);
}

// ── Notes de bas de page de la Bible ────────────────────────────────────────
// Dans la page : toucher une note (appui court) la met en évidence dans le dialog de base
// Appui court sur un appel de note : on réaffiche (ou on construit) le dialog de base existant, on attend son
// rendu COMPLET, on défile jusqu'à la note de bas de page et on la met en évidence.
// Ne crée JAMAIS de nouvel onglet ni de nouvelle fenêtre (l'appui long s'en charge, voir onClickOnLink).
async function focusFootnoteInBaseDialog(fnid) {
    const id = String(fnid);
    closeToolbar();

    baseDialogViewState.pendingVerse = null;
    baseDialogViewState.pendingFootnote = { fnid: id, index: currentIndex };

    const win0 = await ensureBaseDialogReady();
    if (!win0) {
        baseDialogViewState.pendingFootnote = null;
        return false;
    }

    const scroller = win0.dialogElement._zones.contentContainer;
    await settleDialogLayout(scroller);

    // finishBaseRender() l'a peut-être déjà appliquée ; sinon on le fait maintenant que tout est dessiné
    let found = baseDialogViewState.pendingFootnote === null && baseDialogViewState.highlightedFn?.fnid === id && baseDialogViewState.highlightedFn?.kind !== 'm';
    if (!found) found = applyPendingBaseFootnote();

    if (found) {
        // Les hauteurs ont pu changer pendant settleDialogLayout : on recentre la note
        const target = win0.dialogElement.querySelector(`.base-footnote[data-fnid="${id}"]`);
        if (target) scrollDialogToTop(scroller, target);
    }
    else {
        // Note absente du dialog (infos indisponibles) : on la signale seulement dans la page, sans rien ouvrir
        baseDialogViewState.pendingFootnote = null;
        setFootnoteHighlight(id, win0.dialogElement);
    }
    return found;
}

function applyPendingBaseFootnote() {
    const pending = baseDialogViewState.pendingFootnote;
    if (!pending || pending.index !== currentIndex) return false;

    const win0 = dialogWindowsHistory[0];
    if (!win0 || !win0.hasBaseNote || !win0.dialogElement || !win0.isVisible || win0.currentNumTab !== 0) return false;

    const target = win0.dialogElement.querySelector(`.base-footnote[data-fnid="${pending.fnid}"]`);
    if (!target) return false;

    baseDialogViewState.pendingFootnote = null;
    scrollDialogToTop(win0.dialogElement._zones.contentContainer, target);
    setFootnoteHighlight(pending.fnid, win0.dialogElement);
    return true;
}

function resolvePendingBaseFootnoteFallback(index, force = false) {
    const pending = baseDialogViewState.pendingFootnote;
    if (!pending || pending.index !== index) return;

    // Sans `force`, on attend que le dialog soit affiché avant de conclure que la note n'y est pas
    const win0 = dialogWindowsHistory[0];
    if (!force && (!win0 || !win0.isVisible || win0.currentNumTab !== 0)) return;

    // Plus de « note ouverte comme avant » dans un nouvel onglet : on abandonne simplement l'attente
    baseDialogViewState.pendingFootnote = null;
}

// Une note de bas de page choisie (son appel dans la page ET sa note dans le dialog de base) prend le même fond gris
// qu'un lien touché, et le garde jusqu'à ce qu'une autre soit choisie : rien ne disparaît tout seul.
function setFootnoteHighlight(fnid, baseRoot, kind = 'fn') {
    const id = String(fnid);
    baseDialogViewState.highlightedFn = { fnid: id, index: currentIndex, kind };

    pageCenter.querySelectorAll('.fn-highlight').forEach(el => el.classList.remove('fn-highlight'));
    const pageSel = kind === 'm' ? `.m[data-mid="${id}"]` : `.fn[data-fnid="${id}"]`;
    pageCenter.querySelectorAll(pageSel).forEach(el => el.classList.add('fn-highlight'));

    const root = baseRoot || dialogWindowsHistory[0]?.dialogElement;
    if (root) {
        root.querySelectorAll('.base-highlight').forEach(el => el.classList.remove('base-highlight'));
        const baseSel = kind === 'm' ? `.base-marginal[data-mid="${id}"]` : `.base-footnote[data-fnid="${id}"]`;
        root.querySelectorAll(baseSel).forEach(el => el.classList.add('base-highlight'));
    }
}

// Le dialog de base redessiné : la note choisie (même page) reste en évidence
function reapplyFootnoteHighlight(root, index) {
    const selected = baseDialogViewState.highlightedFn;
    if (!selected || selected.index !== index) return;
    const sel = selected.kind === 'm' ? `.base-marginal[data-mid="${selected.fnid}"]` : `.base-footnote[data-fnid="${selected.fnid}"]`;
    root.querySelectorAll(sel).forEach(el => el.classList.add('base-highlight'));
}

// Dans le dialog de base : toucher un renvoi met son appel en évidence dans l'article du centre
function highlightMarginalInPage(mid) {
    const marker = pageCenter.querySelector(`.m[data-mid="${mid}"]`);
    if (!marker) return;

    closeDialogsIfPortrait();
    marker.scrollIntoView({ behavior: 'instant', block: 'center' });
    setFootnoteHighlight(mid, undefined, 'm');
}

// Dans le dialog de base : toucher une note met son appel en évidence dans l'article du centre
function highlightFootnoteInPage(fnid) {
    const marker = pageCenter.querySelector(`.fn[data-fnid="${fnid}"]`);
    if (!marker) return;

    closeDialogsIfPortrait();
    marker.scrollIntoView({ behavior: 'instant', block: 'center' });
    setFootnoteHighlight(fnid);
}

// Clic sur une note dans le dashboard : scroll vers l'indicateur de note correspondant dans la page
function scrollToNoteIndicator(noteGuid) {
    let indicator = pageCenter.querySelector(`.note-indicator[${noteAttr}="${noteGuid}"]`);
    if (!indicator) return;

    // Si la note fait partie d'un groupe empilé, on prend l'indicateur principal (visible)
    if (indicator.classList.contains('note-stacked-secondary')) {
        // Chercher l'indicateur principal qui contient ce guid dans data-stacked-guids
        const primary = pageCenter.querySelector(`.note-indicator.note-stacked[data-stacked-guids*="${noteGuid}"]`);
        if (primary) indicator = primary;
    }

    // Le dialog reste ouvert : on amène juste la note dans la partie visible (au-dessus du dialog du bas en portrait).
    const bottomDialogOpen = window.innerHeight > window.innerWidth && dialogWindowsHistory.some(w => w && w.isVisible && !w.isIconified());
    if (bottomDialogOpen) {
        indicator.style.scrollMarginTop = '110px';
        indicator.scrollIntoView({ behavior: 'smooth', block: 'start' });
        setTimeout(() => { indicator.style.scrollMarginTop = ''; }, 1500);
    } else {
        indicator.scrollIntoView({ behavior: 'smooth', block: 'center' });
    }

    // Animation de mise en évidence (flash)
    indicator.classList.add('note-highlight-flash');
    setTimeout(() => indicator.classList.remove('note-highlight-flash'), 1200);
}

// ── Liens ouverts dans une fenêtre ──────────────────────────────────────────
// Un lien dont la fenêtre est ouverte reste grisé (même fond que lorsqu'on le touche) tant que cette fenêtre
// existe, puis retrouve son aspect normal. Clé = adresse du lien = clé de la fenêtre.
const openedLinkMarks = new Map(); // clé -> { els: Set<Element>, seen: boolean, at: number }

function isDialogKeyOpen(key) {
    return dialogWindowsHistory.some(win => win?.tabs?.some(tab => tab.uniqueDialogKey === key));
}

function markLinkOpened(el, key) {
    if (!el || !key) return;
    // Les boutons (dc-button--primary...) gardent leur style : aucun état gris permanent
    if (el.closest?.('[class*="dc-button"]')) return;
    // Seules les icônes de notes personnelles ne sont pas grisées (footnotes et renvois gardent leur gris)
    if (el.classList?.contains('note-indicator')) return;

    el.classList.add('link-open');

    let entry = openedLinkMarks.get(key);
    if (!entry) {
        entry = { els: new Set(), seen: false, at: Date.now() };
        openedLinkMarks.set(key, entry);
    }
    entry.els.add(el);

    // Si la fenêtre ne s'est finalement jamais ouverte, on ne laisse pas le lien grisé
    setTimeout(syncOpenedLinkMarks, 4000);
}

function syncOpenedLinkMarks() {
    openedLinkMarks.forEach((entry, key) => {
        if (isDialogKeyOpen(key)) {
            entry.seen = true;
            return;
        }
        // Fenêtre refermée (ou jamais apparue après un délai) : le lien redevient normal
        if (entry.seen || Date.now() - entry.at >= 3500) {
            entry.els.forEach(el => el.classList.remove('link-open'));
            openedLinkMarks.delete(key);
        }
    });
}

// Contenu redessiné (dialog de base) : les liens recréés dont la fenêtre est ouverte sont de nouveau grisés
function reapplyOpenedLinkMarks(root) {
    if (!root || openedLinkMarks.size === 0) return;

    root.querySelectorAll('a[href]').forEach(a => {
        const entry = openedLinkMarks.get(a.getAttribute('href'));
        if (entry) {
            a.classList.add('link-open');
            entry.els.add(a);
        }
    });
}

// Phase 2 : liens « Guide de recherche » et vidéos du guide « Bonne nouvelle selon Jésus »
function applyGuideInfo(container, results, index) {
    results.forEach(r => {
        const block = ensureVerseBlock(container, r.number, r.label);

        if (r.medias && r.medias.length > 0) {
            renderVerseInfoKey(block.querySelector('.bv-medias'), 'medias', r.medias, r.label, r.number);
        }

        const guideZone = block.querySelector('.bv-guide');
        if (r.guide && guideZone.childElementCount === 0) {
            guideZone.appendChild(createGuideLink(r.label, r.number, index));
        }
    });
}

function createGuideLink(label, verse, index) {
    const row = document.createElement('div');
    row.className = 'base-guide-row';

    const icon = document.createElement('span');
    icon.classList.add('jwf-jw-icons-all', 'jwi-publications-pile', 'base-guide-icon');

    const text = document.createElement('span');
    text.className = 'base-link';
    text.textContent = t('label_guide', 'Guide de recherche');

    row.append(icon, text);
    row.addEventListener('click', () => openResearchGuideDialog(label, verse, index));
    return row;
}

// « Page » du guide de recherche : elle s'ouvre tout de suite, les publications ne sont cherchées qu'après le clic
function openResearchGuideDialog(label, verse, index) {
    const href = `research-guide-${index}-${verse}`;
    const title = `${t('label_guide', 'Guide de recherche')} – ${label}`;
    const fetchGuide = () => window.webview_plus.callHandler('fetchVerseGuide', { index, verse });

    const buildGuideOptions = (data) => {
        const options = buildVerseInfoDialogOptions(pageCenter, { title, guide: data?.guide ?? [] }, href, verse, false, {
            expandAllGuide: true,
            // Avant : `async () => null` -> le guide n'était jamais rafraîchi (une note supprimée restait affichée).
            // Maintenant : on relit le guide (notes comprises) auprès de Flutter à chaque changement de userdata.
            refreshOptions: async () => {
                const fresh = await fetchGuide();
                return fresh ? buildGuideOptions(fresh) : null;
            }
        });

        const render = options.contentRenderer;
        options.contentRenderer = (contentContainer) => {
            render(contentContainer);
            repositionAllNotes(contentContainer);
        };
        return options;
    };

    showDialogLoading({
        type: 'verse-info',
        title,
        article: pageCenter,
        href,
        replace: false,
        fetchData: fetchGuide,
        buildOptions: buildGuideOptions
    });
}

// Dans la Bible : toucher un verset mène le dialog de base au bon verset (s'il est affiché)
function scrollBaseDialogToVerse(verse) {
    baseDialogViewState.pendingVerse = verse;
    baseDialogViewState.pendingIndex = currentIndex;
    applyPendingBaseVerse();
}

function applyPendingBaseVerse() {
    const verse = baseDialogViewState.pendingVerse;
    if (verse == null || baseDialogViewState.pendingIndex !== currentIndex) return false;

    const win0 = dialogWindowsHistory[0];
    if (!win0 || !win0.hasBaseNote || !win0.dialogElement || !win0.isVisible || win0.currentNumTab !== 0) return false;

    const blocks = Array.from(win0.dialogElement.querySelectorAll('.base-verse-block'));
    if (blocks.length === 0) return false;

    // Pas d'info pour ce verset : on va au premier verset suivant qui en a
    const target = blocks.find(b => Number(b.dataset.verse) >= verse) || blocks[blocks.length - 1];
    baseDialogViewState.pendingVerse = null;

    // Dernier(s) verset(s) du chapitre : le contenu est trop court pour que le bloc puisse monter tout en haut
    // (le défilement est plafonné et le bloc restait au milieu). On ajoute juste le vide nécessaire en bas.
    try {
        let sc = target.parentElement;
        while (sc && sc !== win0.dialogElement && !(sc.scrollHeight > sc.clientHeight + 1 && /(auto|scroll)/.test(getComputedStyle(sc).overflowY))) sc = sc.parentElement;
        if (sc && sc !== document.body) {
            const top = target.getBoundingClientRect().top - sc.getBoundingClientRect().top + sc.scrollTop;
            const missing = top - (sc.scrollHeight - sc.clientHeight);
            const root = sc.firstElementChild;
            if (missing > 0 && root) {
                root.style.paddingBottom = ((parseFloat(root.style.paddingBottom) || 0) + Math.ceil(missing)) + 'px';
            }
        }
    } catch (e) { /* le défilement simple suffit */ }

    target.scrollIntoView({ behavior: 'instant', block: 'start' });
    return true;
}

// ── Notes d'un article, rangées par paragraphe ──────────────────────────────
// Titre = numéro du paragraphe (DocumentParagraph.ParagraphNumberLabel) ; aucun titre s'il est NULL.
// Un paragraphe « question » (classe qu) prend le numéro du paragraphe visé (table Question).
function resolveParagraphGroup(ordinal, info) {
    if (ordinal === null || ordinal === undefined || ordinal === '') {
        return { key: 'page', sortKey: -1, label: '' };   // rattaché à aucun paragraphe
    }

    const ord = Number(ordinal);
    const el = pageCenter.querySelector(`[data-pid="${ord}"]`);
    const isQuestion = !!el && (el.classList.contains('qu') || !!el.querySelector('.qu'));
    const question = info.questions?.[ord];

    if (isQuestion && question) {
        const label = question.targetLabel ?? null;
        const sortKey = question.targetOrdinal ?? ord;
        return label !== null ? { key: `L:${label}`, sortKey, label } : { key: `O:${ord}`, sortKey, label: '' };
    }

    const label = info.paragraphLabels?.[ord] ?? null;
    return label !== null ? { key: `L:${label}`, sortKey: ord, label } : { key: `O:${ord}`, sortKey: ord, label: '' };
}

function renderDocumentBlocks(container, info, sortedNotes) {
    const groups = new Map();

    const add = (ordinal, kind, payload) => {
        const g = resolveParagraphGroup(ordinal, info);
        let group = groups.get(g.key);
        if (!group) {
            group = { label: g.label, sortKey: g.sortKey, footnotes: [], endnotes: [], notes: [] };
            groups.set(g.key, group);
        }
        else {
            group.sortKey = Math.min(group.sortKey, g.sortKey);
        }
        group[kind].push(payload);
    };

    info.footnotes.forEach(f => add(f.paragraphOrdinal, 'footnotes', f));
    (info.endnotes ?? []).forEach(e => add(e.paragraphOrdinal, 'endnotes', e));
    sortedNotes.forEach(n => add(n.BlockIdentifier, 'notes', n));

    Array.from(groups.values())
        .sort((a, b) => a.sortKey - b.sortKey)
        .forEach(group => {
            const block = createVerseBlock(group.sortKey, group.label);
            container.appendChild(block);

            const footnotesZone = block.querySelector('.bv-footnotes');
            group.footnotes.forEach(fn => {
                const marker = pageCenter.querySelector(`.fn[data-fnid="${fn.footnoteIndex}"]`);
                const symbol = (marker?.textContent || '').trim() || String(fn.footnoteIndex);
                footnotesZone.appendChild(createFootnoteBlock(symbol, fn.content, info.className, marker, fn.footnoteIndex));
            });
            // Notes de fin : sous les notes de bas de page du même paragraphe
            group.endnotes.forEach(en => {
                footnotesZone.appendChild(createFootnoteBlock(en.label, en.content, info.className, null, null));
            });

            const notesZone = block.querySelector('.bv-mynotes');
            liveNotes(group.notes).forEach(note => {
                const noteElement = NoteUI.createCard(notesZone, {
                    noteData: {
                        noteGuid: note.Guid,
                        title: note.Title,
                        content: note.Content,
                        tagsId: note.TagsId,
                        lastModified: note.LastModified,
                        colorIndex: note.ColorIndex
                    }
                });
                if (noteElement) noteElement.style.marginBottom = '12px';
            });
        });
}

// Bloc « symbole + texte » d'une note de bas de page. Toucher la note met son appel en évidence dans la page.
function createFootnoteBlock(symbol, html, className, markerEl, fnid) {
    const wrapper = document.createElement('div');
    wrapper.className = 'article-container-wrapper base-footnote';
    if (fnid !== undefined && fnid !== null) wrapper.dataset.fnid = fnid;

    const articleEl = document.createElement('article');
    articleEl.className = `article-dialog ${className || ''}`;
    articleEl.innerHTML = html || '';

    // Découpage en mots AVANT l'ajout du symbole : il ne doit pas compter dans les jetons de l'affichage du surlignage
    const canHighlight = fnid !== undefined && fnid !== null;
    if (canHighlight) wrapWordsWithSpan(articleEl, false);

    const symbolEl = document.createElement('span');
    symbolEl.className = 'fn-symbol';
    symbolEl.textContent = symbol;

    if (markerEl) {
        wrapper.style.cursor = 'pointer';
        wrapper.addEventListener('click', (e) => {
            // Un lien dans la note (renvoi biblique, publication...) garde son propre comportement
            if (e.target.closest && e.target.closest('a[href]')) return;
            if (isHighlightGestureActive() || hasNativeSelectionIn(wrapper)) return;
            e.stopImmediatePropagation();
            if (!markerEl.isConnected) return;

            if (fnid !== undefined && fnid !== null) {
                highlightFootnoteInPage(fnid);
            }
            else {
                closeDialogsIfPortrait();
                markerEl.scrollIntoView({ behavior: 'instant', block: 'center' });
            }
        });
    }

    // Le symbole doit être DANS le premier bloc de texte (sinon il se retrouve seul sur sa ligne)
    let host = articleEl.querySelector('p');
    if (!host) {
        host = document.createElement('p');
        while (articleEl.firstChild) host.appendChild(articleEl.firstChild);
        articleEl.appendChild(host);
    }
    host.classList.add('base-note-first');
    host.insertBefore(symbolEl, host.firstChild);
    symbolEl.insertAdjacentText('afterend', ' ');

    wrapper.appendChild(articleEl);
    setupLinksListeners(wrapper, null);
    if (canHighlight) showBaseFootnoteHighlights(wrapper, fnid, null);
    return wrapper;
}

// ── Ligne cliquable générique (icône + texte + chevron) ─────────────────────
function createInfoRow(text, iconClass, onClick) {
    const row = document.createElement('div');
    row.className = 'dialog-info-row';

    if (iconClass) {
        const icon = document.createElement('span');
        icon.classList.add('jwf-jw-icons-all', iconClass, 'dialog-info-row-icon');
        row.appendChild(icon);
    }

    const label = document.createElement('span');
    label.className = 'dialog-info-row-label';
    label.textContent = text;

    const arrow = document.createElement('span');
    arrow.classList.add('jwf-jw-icons-all', 'jwi-chevron-right', 'article-header-bar-arrow');

    row.append(label, arrow);
    if (onClick) row.addEventListener('click', onClick);
    return row;
}

// ═══════════════════════════════════════════════════════════════════════════
// INFOS D'UN PARAGRAPHE D'ARTICLE (bouton diamant de la barre d'outils)
// Tout est déjà ouvert : notes personnelles, notes de bas de page, versets cités et
// extraits de publications avec leur texte ; vidéos et autres liens : lignes cliquables.
// ═══════════════════════════════════════════════════════════════════════════
function getParagraphNotes(pid, blockType = null) {
    if (!Array.isArray(notes)) return [];
    return notes.filter(n => n && n.BlockIdentifier !== null && n.BlockIdentifier !== undefined && String(n.BlockIdentifier) === String(pid)
        && (blockType === null || n.BlockType === blockType));
}

function collectParagraphInfo(paragraphs) {
    const info = { footnotes: [], verses: [], commentaries: [], extracts: [], videos: [], links: [], total: 0 };
    const seen = new Set();

    const labelOf = (el, fallback = '') => (el.textContent || '').replace(/\s+/g, ' ').trim() || fallback;

    // Chaque lien du paragraphe est listé une fois (même cible + même texte = un seul)
    const isNew = (kind, key) => {
        const full = `${kind}|${key}`;
        if (seen.has(full)) return false;
        seen.add(full);
        return true;
    };

    (paragraphs || []).forEach(paragraph => {
        // Notes de bas de page
        paragraph.querySelectorAll('.fn[data-fnid]').forEach(el => {
            const fnid = el.getAttribute('data-fnid');
            if (!fnid || !isNew('fn', fnid)) return;
            info.footnotes.push({ fnid, symbol: labelOf(el, fnid), el });
        });

        // Vidéos (couverture <video data-video> ou lien <a data-video>)
        paragraph.querySelectorAll('[data-video]').forEach(el => {
            const link = el.getAttribute('data-video');
            if (!link || !isNew('video', link)) return;
            info.videos.push({ link, text: labelOf(el, el.getAttribute('title') || t('video', 'Vidéo')) });
        });

        // Tous les autres liens
        paragraph.querySelectorAll('a[href]').forEach(a => {
            const href = (a.getAttribute('href') || '').trim();
            if (!href || href.startsWith('#') || href.startsWith('javascript:') || a.hasAttribute('data-video') || a.classList.contains('fn')) return;

            const entry = { href, text: labelOf(a, href), el: a };
            if (!isNew('link', `${href}|${entry.text}`)) return;

            if (href.startsWith('jwpub://c/')) {
                info.commentaries.push(entry);  // note d'étude : verset + notes
            }
            else if (a.classList.contains('b') || href.startsWith('jwpub://b/')) {
                info.verses.push(entry);
            }
            else if (a.classList.contains('xt') || href.startsWith('jwpub://p/')) {
                info.extracts.push(entry);
            }
            else {
                info.links.push(entry);  // commentaires, publications, documents, sites web...
            }
        });
    });

    info.total = info.footnotes.length + info.verses.length + info.commentaries.length + info.extracts.length + info.videos.length + info.links.length;
    return info;
}

// Ouvre un lien du paragraphe comme si on avait cliqué dessus dans la page
function openParagraphLink(el) {
    onClickOnLink(pageCenter, el, { preventDefault() {}, stopPropagation() {}, clientX: 0, clientY: 0 }, null, false);
}

function fetchParagraphInfo(paragraphs, pid, info, blockType = null) {
    closeToolbar();

    const paragraphInfo = info || collectParagraphInfo(paragraphs);
    const title = t('paragraphInfo', 'Informations du paragraphe');
    // blockType 1 en Bible = titre du chapitre : ses notes ne sont pas celles du verset du même numéro
    const href = `paragraph-info-${currentIndex}-${blockType === 1 ? 't' : ''}${pid}`;

    // Le dialogue s'ouvre tout de suite avec un chargement, puis affiche TOUT d'un coup :
    // notes de bas de page, versets et extraits sont d'abord tous récupérés.
    showDialogLoading({
        type: 'paragraph-info',
        title,
        titleKey: 'paragraphInfo',
        article: pageCenter,
        replace: false,
        href,
        fetchData: async () => {
            const data = await loadParagraphInfoData(paragraphInfo);
            data.questions = await getParagraphQuestions(pid);
            return data;
        },
        buildOptions: (data) => buildParagraphInfoOptions(data)
    });

    function buildParagraphInfoOptions(data) {
        return {
            title,
            titleKey: 'paragraphInfo',
            type: 'paragraph-info',
            article: pageCenter,
            replace: false,
            href,
            // Relit tout depuis Flutter (notes, blockRanges...) quand une note est supprimée / modifiée ailleurs
            refreshOptions: async () => {
                const fresh = await loadParagraphInfoData(paragraphInfo);
                if (fresh) fresh.questions = await getParagraphQuestions(pid);
                return fresh ? buildParagraphInfoOptions(fresh) : null;
            },
            // Les notes sont relues à chaque dessin : elles restent à jour
            contentRenderer: (contentContainer) => renderParagraphInfo(contentContainer, paragraphInfo, getParagraphNotes(pid, blockType), data)
        };
    }
}

// Questions d'un paragraphe : celles de la table Question dont TargetParagraphOrdinal est CE paragraphe
// (le paragraphe « question » lui-même est ParagraphOrdinal). Affichées tout en haut des infos du paragraphe.
// `ordinal` : numéro du paragraphe « qu » dans le document (clé de la table Question) = son data-pid dans la page.
function questionsTargeting(info, pid) {
    return Object.entries(info?.questions ?? {})
        .filter(([, q]) => q && q.content && Number(q.targetOrdinal) === Number(pid))
        .map(([ordinal, q]) => ({ html: q.content, className: info.className, ordinal: Number(ordinal) }));
}

async function getParagraphQuestions(pid) {
    if (isBible()) return [];
    try {
        const list = questionsTargeting(await loadBaseDialogInfo(currentIndex), pid);
        if (list.length === 0) return list;

        // Surlignages et notes de la question (paragraphe « qu » du document), relus depuis Flutter pour être à jour
        let userdata = null;
        try { userdata = await window.webview_plus.callHandler('getUserdata', currentIndex); } catch (e) { /* repli : données de la page */ }
        const allRanges = userdata?.blockRanges ?? blockRanges ?? [];
        const allNotes = liveNotes(userdata?.notes ?? notes ?? []);

        list.forEach(q => {
            q.blockRanges = allRanges.filter(b => Number(b.Identifier) === q.ordinal);
            q.notes = allNotes.filter(n => n.BlockIdentifier !== null && n.BlockIdentifier !== undefined && Number(n.BlockIdentifier) === q.ordinal);
        });
        return list;
    }
    catch (e) {
        return [];
    }
}

// Un appel à Flutter, retenté une fois si le résultat est inutilisable
async function callHandlerWithRetry(args, isUsable) {
    for (let attempt = 0; attempt < 2; attempt++) {
        try {
            const res = await window.webview_plus.callHandler(...args);
            if (isUsable(res) || attempt === 1) return res;
        }
        catch (e) {
            if (attempt === 1) return null;
        }
        await new Promise(resolve => setTimeout(resolve, 150));
    }
    return null;
}

// Récupère tout ce que le paragraphe affiche. Une requête à la fois : plusieurs ouvertures simultanées
// des bases de la Bible pouvaient échouer à la première ouverture du dialogue.
async function loadParagraphInfoData(info) {
    const data = { footnotes: [], verses: [], commentaries: [], extracts: [] };

    for (const f of info.footnotes) {
        data.footnotes.push(await callHandlerWithRetry(['fetchFootnote', f.fnid], res => !!res?.content));
    }

    for (const v of info.verses) {
        data.verses.push(applyVerseSections(await callHandlerWithRetry(
            ['fetchVerses', { clicked: v.href, others: [], preview: true }],
            res => (res?.verses ?? []).some(item => item.isVerseExisting)
        )));
    }

    // Notes d'étude : le verset ET les notes (le 2e argument empêche Flutter de naviguer dans la Bible)
    for (const c of info.commentaries) {
        data.commentaries.push(await callHandlerWithRetry(
            ['fetchCommentaries', c.href, true],
            res => !!res?.verseContent
        ));
    }

    for (const x of info.extracts) {
        data.extracts.push(await callHandlerWithRetry(
            ['fetchExtractPublication', x.href, null, true],
            res => !!res?.extractsPublications?.length
        ));
    }

    return data;
}

// Verset cité : le texte du verset, avec la référence (« Matthieu 5:3 ») en titre de l'en-tête
// et le nom de la Bible en sous-titre. Retourne false si aucune Bible n'a ce verset.
function renderParagraphVersePreview(container, entry, data) {
    const existing = (data?.verses ?? []).filter(v => v.isVerseExisting).slice(0, 1);
    if (existing.length === 0) return false;

    existing[0].display = 'full';

    const area = document.createElement('div');
    area.className = 'base-preview';
    container.appendChild(area);

    buildVerseDialogOptions(pageCenter, { ...data, verses: existing }, { clicked: entry.href, others: [] }, false, undefined, false)
        .contentRenderer(area);
    area.querySelectorAll('.customize-btn, .no-bible-block').forEach(el => el.remove());

    const titleEl = area.querySelector('.article-header-bar-title');
    const subtitleEl = area.querySelector('.article-header-bar-subtitle');
    if (titleEl && data?.title) {
        if (subtitleEl) subtitleEl.textContent = titleEl.textContent;
        titleEl.textContent = data.title;
    }
    return true;
}

// Note d'étude : comme dans sa fenêtre, l'en-tête (verset), le texte du verset ET les notes d'étude
function renderParagraphCommentaryPreview(container, entry, data) {
    if (!data?.verseContent) return false;

    const area = document.createElement('div');
    area.className = 'base-preview';
    container.appendChild(area);

    buildVerseCommentaryDialogOptions(pageCenter, data, entry.href, undefined, false).contentRenderer(area);
    return true;
}

// Extrait de publication : son en-tête dit déjà ce que c'est
function renderParagraphExtractPreview(container, entry, data) {
    if (!data?.extractsPublications?.length) return false;

    const area = document.createElement('div');
    area.className = 'base-preview';
    container.appendChild(area);

    buildExtractPublicationDialogOptions(pageCenter, data, entry.href, undefined, false, null).contentRenderer(area);
    return true;
}

// Aucun intitulé de section : chaque bloc (note, verset, extrait...) s'explique déjà par son en-tête.
function renderParagraphInfo(container, info, paragraphNotes, data) {
    if (info.total === 0 && paragraphNotes.length === 0 && !(data?.questions?.length)) {
        const empty = document.createElement('div');
        empty.textContent = t('noContent', 'Aucun contenu disponible.');
        empty.style.cssText = 'padding: 15px; font-style: italic; opacity: 0.7;';
        container.appendChild(empty);
        return;
    }

    // Les questions qui visent ce paragraphe : tout en haut
    (data?.questions ?? []).forEach(question => {
        const wrapper = document.createElement('div');
        wrapper.className = 'article-container-wrapper base-question';

        const articleEl = document.createElement('article');
        articleEl.className = `article-dialog ${question.className || ''}`;
        articleEl.innerHTML = question.html;

        // Le paragraphe de la question porte son numéro dans le document (data-pid) : c'est lui qui rattache
        // surlignages et notes. Les paragraphes sont cherchés dans ce wrapper seulement : aucun conflit avec la page.
        if (question.ordinal !== undefined && !Number.isNaN(question.ordinal)) {
            const pEls = Array.from(articleEl.querySelectorAll('[data-pid]'));
            if (pEls.length > 0) pEls.forEach(el => el.setAttribute('data-pid', question.ordinal));
            else {
                let host = articleEl.firstElementChild;
                if (!host) {
                    host = document.createElement('p');
                    while (articleEl.firstChild) host.appendChild(articleEl.firstChild);
                    articleEl.appendChild(host);
                }
                host.setAttribute('data-pid', question.ordinal);
            }
        }

        wrapper.appendChild(articleEl);
        container.appendChild(wrapper);
        setupLinksListeners(articleEl, null);

        // Surlignage actif sur la question (document courant : pas de localisation), avec ses surlignages et ses notes
        wrapWordsWithSpan(wrapper, false);
        const questionMap = fetchAllParagraphsOfTheArticle(wrapper, false);
        paragraphsDataDialog = questionMap;
        registerSelectionRoot(wrapper, questionMap, {});

        const questionParagraphs = [...questionMap.values()];
        (question.blockRanges ?? []).forEach(b => {
            const pInfo = questionParagraphs.find(p => p.id === Number(b.Identifier));
            if (!pInfo || !pInfo.paragraphs?.length) return;
            addBlockRange(pInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
        });

        (question.notes ?? []).forEach(note => {
            const pInfo = questionParagraphs.find(p => p.id === Number(note.BlockIdentifier)) ?? questionParagraphs[0];
            if (!pInfo) return;
            const matching = (question.blockRanges ?? []).find(b => b.UserMarkGuid === note.UserMarkGuid);
            addNoteWithGuid(wrapper, pInfo, matching?.UserMarkGuid ?? null, note.Guid, note.ColorIndex ?? 0, false);
        });
    });
    if ((data?.questions ?? []).some(q => (q.notes ?? []).length > 0)) repositionAllNotes(container);

    // Notes personnelles du paragraphe
    paragraphNotes.forEach((note, i) => {
        const noteElement = NoteUI.createCard(container, {
            noteData: {
                noteGuid: note.Guid,
                title: note.Title,
                content: note.Content,
                tagsId: note.TagsId,
                lastModified: note.LastModified,
                colorIndex: note.ColorIndex
            }
        });
        if (noteElement) {
            noteElement.style.marginBottom = '12px';
            container.appendChild(noteElement);
        }
    });

    // Notes de bas de page (texte complet)
    info.footnotes.forEach((f, i) => {
        const res = data?.footnotes?.[i];
        if (res?.content) {
            container.appendChild(createFootnoteBlock(f.symbol, res.content, res.className, f.el, f.fnid));
        }
    });

    // Versets cités puis extraits : le contenu est déjà là ; s'il est introuvable le lien reste cliquable
    info.verses.forEach((v, i) => {
        if (!renderParagraphVersePreview(container, v, data?.verses?.[i])) {
            container.appendChild(createInfoRow(v.text, 'jwi-bible', () => openParagraphLink(v.el)));
        }
    });

    info.commentaries.forEach((c, i) => {
        if (!renderParagraphCommentaryPreview(container, c, data?.commentaries?.[i])) {
            container.appendChild(createInfoRow(c.text, 'jwi-bible', () => openParagraphLink(c.el)));
        }
    });

    info.extracts.forEach((x, i) => {
        if (!renderParagraphExtractPreview(container, x, data?.extracts?.[i])) {
            container.appendChild(createInfoRow(x.text, 'jwi-book-stack', () => openParagraphLink(x.el)));
        }
    });

    // Vidéos
    info.videos.forEach(v => container.appendChild(createInfoRow(v.text, 'jwi-image-stack', () => {
        window.webview_plus.callHandler('onVideoClick', v.link);
    })));

    // Tous les autres liens (commentaires, publications, documents, sites web...)
    info.links.forEach(l => container.appendChild(createInfoRow(l.text, 'jwi-book-stack', () => openParagraphLink(l.el))));
}
// Enveloppe : mémorise la promesse du dernier dessin pour que les appelants (ajout de note, note de bas de page,
// navigation vers une note...) puissent attendre que le dialog de base soit RÉELLEMENT construit,
// au lieu d'agir sur un DOM vide / en cours de chargement (cause des focus et scrolls qui ne se faisaient pas).
function createNotesDashboardContent(dialogContainer) {
    const promise = renderNotesDashboard(dialogContainer);
    baseDialogViewState.renderPromise = promise.catch(() => {});
    return promise;
}

// Attend la fin du dessin en cours ET de ceux lancés pendant l'attente (un dessin plus récent remplace le précédent).
async function waitBaseDialogRendered() {
    let current;
    do {
        current = baseDialogViewState.renderPromise;
        await current;
    } while (current !== baseDialogViewState.renderPromise);
}

async function renderNotesDashboard(dialogContainer) {
    // Changement de page : la référence de l'en-tête suit
    requestAnimationFrame(() => document.querySelectorAll('.dialog-title-text[data-sub]').forEach(el => setStudyPaneSubtitle(el, { type: 'base' })));
    // Appelé avec autre chose qu'un élément (cas d'un rendu détaché) : rien à dessiner
    if (!dialogContainer || typeof dialogContainer.appendChild !== 'function') return;

    const state = baseDialogViewState;
    const token = ++state.renderToken;
    const index = currentIndex;
    state.dirty = false;

    // Même page : on retrouve la position où on était (retour d'un lien, note modifiée...) ; autre page : le haut
    state.targetScroll = state.scrollByIndex.get(index) || 0;
    state.renderedIndex = null; // jusqu'à la fin du dessin, aucun scroll n'est enregistré
    state.restoring = true;
    bindBaseScrollTracking(dialogContainer);

    // Doigt posé sur la sidebar / le dialog (scroll en cours) : on attend qu'il soit relevé avant de redessiner
    if (dialogContainer.childElementCount > 0 && isDialogTouched()) {
        await waitDialogTouchEnd();
        if (token !== state.renderToken) return;
    }

    dialogContainer.innerHTML = '';
    const rootContainer = document.createElement('div');
    dialogContainer.appendChild(rootContainer);

    // Haut : aperçu du chapitre (Bible)
    const outlineContainer = document.createElement('div');
    rootContainer.appendChild(outlineContainer);

    // Notes d'un article (liste simple)
    const contentContainer = document.createElement('div');
    rootContainer.appendChild(contentContainer);

    // Bible : verset par verset (mes notes, commentaires, médias, notes de bas de page, guide).
    // Article : notes de bas de page du document.
    const infoContainer = document.createElement('div');
    rootContainer.appendChild(infoContainer);

    const ctx = {
        dialogContainer,
        rootContainer,
        outlineContainer,
        contentContainer,
        infoContainer,
        hasNotes: !!notes && notes.length > 0,
        isBibleMode: isBible(),
        token,
        index
    };

    // Données déjà là (préchargées ou déjà affichées) : tout apparaît d'un coup, sans chargement
    const ready = getReadyBaseData(index);
    if (ready) {
        fillBaseDialog(ctx, ready.info, ready.guide);
        finishBaseRender(ctx);
        return;
    }

    // Sinon : un chargement, puis tout apparaît en même temps (notes comprises)
    const loader = createDialogLoader();
    rootContainer.appendChild(loader);

    let loaded = null;
    try {
        loaded = await loadBaseDialogData(index);
    }
    catch (e) {
        console.error('Base dialog load error:', e);
    }

    loader.remove();

    // Un dessin plus récent a pris le relais
    if (token !== state.renderToken) return;

    fillBaseDialog(ctx, loaded?.info ?? null, loaded?.guide ?? []);
    finishBaseRender(ctx);
}

async function updateNotesInBaseDialog(create) {
    let justCreated = false;

    if (dialogWindowsHistory.length === 0 || !dialogWindowsHistory[0]?.hasBaseNote) {
        if (!create) {
            return;
        }
        // showBaseDialog() renvoie maintenant la promesse d'ouverture : avant, `await` ne bloquait sur rien
        // et la fenêtre 0 n'existait pas encore à la ligne suivante.
        await showBaseDialog();
        justCreated = true;
    }

    const win0 = dialogWindowsHistory[0];
    if (!win0 || !win0.dialogElement || !win0.hasBaseNote) {
        return;
    }

    // Le dashboard n'est dessiné que si son onglet est affiché : sinon il se redessine (avec `notes` à jour)
    // au moment où on revient dessus (setCurrentTab -> renderCurrentTabContent).
    // Si on vient de créer la fenêtre, son ouverture a déjà lancé le dessin : on l'attend simplement.
    if (win0.currentNumTab === 0 && !justCreated) {
        const dashContainer = win0.dialogElement._zones.contentContainer;
        if (isRendered(dashContainer)) {
            await createNotesDashboardContent(dashContainer);
        }
        else {
            // Dialog masqué : inutile de le redessiner maintenant, ce sera fait (une seule fois) à son affichage
            baseDialogViewState.dirty = true;
        }
    }
    else if (win0.currentNumTab !== 0) {
        baseDialogViewState.dirty = true;
    }

    win0.needsResizeTextAreas = true;
    await waitBaseDialogRendered();

    if (isDebugMode) console.log('✅ Notes dashboard mise à jour');
}

// ─── Dialog de base prêt (construit, visible, onglet 0, rendu terminé) ───────────────────────
// Construit le dialog s'il n'existe pas encore, le réaffiche s'il est masqué/réduit, revient sur l'onglet
// des notes et attend la fin complète du rendu. Ne crée JAMAIS d'onglet supplémentaire.
async function ensureBaseDialogReady(reveal = true) {
    if (dialogWindowsHistory.length === 0 || !dialogWindowsHistory[0]?.hasBaseNote) {
        await showBaseDialog();
    }

    const win0 = dialogWindowsHistory[0];
    if (!win0 || !win0.hasBaseNote || !win0.dialogElement) return null;

    if (reveal) {
        const baseTab = win0.tabs.find(t => t.type === 'base' || t.uniqueDialogKey === 'base');
        const alreadyShown = win0.isVisible && !win0.isIconified() && win0.currentNumTab === 0;
        if (!alreadyShown) {
            if (baseTab) showDialogFromHistory(baseTab);
            else win0.showDialogWindow(true);
        }
    }

    await waitBaseDialogRendered();
    await nextFrames(2);
    return win0;
}

// Attend que le contenu d'un dialog ait ses vraies dimensions (images, polices, textareas des notes)
async function settleDialogLayout(root) {
    fitAllTextareas(root);
    await nextFrames(2);
    await waitForLayoutReady(root, 400);
    fitAllTextareas(root);
    await nextFrame();
}

function findNoteCard(win0, noteGuid) {
    const container = win0?.dialogElement?._zones?.contentContainer;
    return container ? container.querySelector(`[${noteGuidAttr}="${noteGuid}"]`) : null;
}

// Donne le focus au champ « content » de la note (curseur en fin de texte), de façon fiable :
// plusieurs tentatives car la WebView peut perdre le focus pendant l'animation / le redimensionnement du dialog.
function focusNoteContent(card) {
    const ta = NoteUI.contentElement(card);
    if (!ta || isReadingMode) return;   // NoteUI.focusContent passe la carte en mode édition (barre d'outils riche)

    // Le clavier se déploie en redimensionnant la WebView image par image : s'il apparaît PENDANT que la feuille
    // (bottom sheet) glisse, elle saute / saccade. On attend donc la fin de l'animation d'ouverture avant de
    // donner le focus (le clavier arrive alors une fois la feuille en place).
    waitDialogOpenAnimation(card).then(() => {
        const startedAt = Date.now();
        const tryFocus = () => {
            if (!ta.isConnected) return true;
            if (_lastUserTapAt > startedAt) return true; // l'utilisateur a touché ailleurs : on respecte son choix
            if (document.activeElement !== ta) NoteUI.focusContent(card);   // curseur en fin de texte
            return document.activeElement === ta;
        };

        [0, 60, 160, 320, 600].forEach((delay, i, all) => setTimeout(() => {
            const ok = tryFocus();
            // Dernier passage : une fois le clavier ouvert, on remet le champ bien en vue
            if (i === all.length - 1 && ok && ta.isConnected) {
                const sc = card.closest('.dialog-dynamic-content-container');
                if (sc) scrollDialogToTop(sc, card);
                else ta.scrollIntoView({ block: 'start', behavior: 'instant' });
            }
        }, delay));
    });
}

// Résolue quand l'animation d'ouverture du dialog (et de la sidebar qui le contient) est terminée.
// Garde-fou de 450 ms : jamais de focus bloqué. Animations de fermeture ignorées.
function waitDialogOpenAnimation(el) {
    try {
        const win = el && el.closest ? el.closest('.universal-dialog-window') : null;
        const targets = [win, win && win.parentElement === sidebarPane ? sidebarPane : null].filter(Boolean);
        const anims = targets.flatMap(t => t.getAnimations()).filter(a => a.id !== 'dlg-close' && a.id !== 'sidebar-close');
        if (anims.length === 0) return Promise.resolve();
        return Promise.race([
            Promise.all(anims.map(a => a.finished.catch(() => {}))),
            new Promise(r => setTimeout(r, 450))
        ]);
    } catch (e) { return Promise.resolve(); }
}

// Fait défiler le dialog de base jusqu'à la carte de la note (après rendu complet), la met en évidence
// et, si demandé, place le curseur dans son champ « content ».
async function revealNoteInBaseDialog(noteGuid, { focus = false, flash = true } = {}) {
    if (!noteGuid) return false;

    // Un verset / une note de bas de page « en attente » ne doit pas reprendre la main sur le scroll
    baseDialogViewState.pendingVerse = null;
    baseDialogViewState.pendingFootnote = null;
    closeToolbar();

    const win0 = await ensureBaseDialogReady();
    if (!win0) return false;

    const scroller = win0.dialogElement._zones.contentContainer;

    let card = findNoteCard(win0, noteGuid);
    if (!card && noteExistsInNotesDashboard(noteGuid)) {
        // Dashboard périmé : un redessin avec la liste `notes` actuelle, puis seconde chance
        await createNotesDashboardContent(scroller);
        await waitBaseDialogRendered();
        card = findNoteCard(win0, noteGuid);
    }
    if (!card) {
        console.warn(`Card non trouvée pour le guid: ${noteGuid}`);
        return false;
    }

    await settleDialogLayout(scroller);

    const computeY = () => {
        const c = findNoteCard(win0, noteGuid);
        if (!c) return scroller.scrollTop;
        return c.getBoundingClientRect().top - scroller.getBoundingClientRect().top + scroller.scrollTop - 12;
    };
    const apply = () => {
        const y = Math.max(0, Math.round(computeY()));
        if (Math.abs(scroller.scrollTop - y) > 1) scroller.scrollTop = y;
        // Le dialog de base se souvient de cette position (retour d'un lien, redessin...)
        if (baseDialogViewState.renderedIndex === currentIndex) {
            baseDialogViewState.scrollByIndex.set(currentIndex, scroller.scrollTop);
        }
    };
    apply();
    setTimeout(apply, 120); // recalage si le layout a encore bougé (polices, images)

    if (focus) focusNoteContent(card);
    return true;
}

function getNoteElementsByGuid(noteGuid) {
    const noteElements = [];

    // 1. Tester si la note est sur le dashboard
    const isDashboard = noteExistsInNotesDashboard(noteGuid);

    if (isDashboard) {
        // 2. Continuer la logique existante si elle est bien sur le dashboard
        if (dialogWindowsHistory.length > 0) {
            const win0 = dialogWindowsHistory[0];
            
            if (win0 && win0.dialogElement && win0.hasBaseNote) {
                // Récupérer le contentContainer du dialog de base
                const contentContainer = win0.dialogElement.querySelector('.dialog-dynamic-content-container');
                
                if (contentContainer) {
                    // Chercher l'élément DOM correspondant à cette note
                    const dashboardElement = contentContainer.querySelector(`[${noteGuidAttr}="${noteGuid}"]`);
                    if (dashboardElement) {
                        noteElements.push(dashboardElement);
                    }
                } else if (isDebugMode) {
                    console.log('📌 getNoteElementsByGuid: contentContainer introuvable');
                }
            } else if (isDebugMode) {
                console.log('📌 getNoteElementsByGuid: Base tab ou dialog introuvable');
            }
        } else if (isDebugMode) {
            console.log('📌 getNoteElementsByGuid: Aucune fenêtre de dialog');
        }
    }

    // 2. Recherche dans TOUS les onglets de l'historique des dialogues (qu'elle soit sur le dashboard ou non)
    dialogWindowsHistory.forEach((win) => {
        if (win.tabs) {
            win.tabs.forEach((tab) => {
                // Vérification si l'onglet correspond à la note en question via son noteGuid
                if (tab.options && tab.options.noteData && tab.options.noteData.noteGuid === noteGuid) {
                    if (win.dialogElement && win.dialogElement._zones && win.dialogElement._zones.contentContainer) {
                        const tabElement = win.dialogElement._zones.contentContainer.querySelector(`[${noteGuidAttr}="${noteGuid}"]`);
                        if (tabElement) {
                            noteElements.push(tabElement);
                        }
                    }
                }
            });
        }
    });

    return noteElements;
}

function removeDialogByNoteGuid(noteGuid) {
    if (!noteGuid) return false;

    // 1. Suppression ou mise à jour si la note est sur la page de base / dashboard des notes
    // On vérifie d'abord si la fonction ou l'indicateur noteExistsInNotesDashboard renvoie true
    const isDashboard = noteExistsInNotesDashboard(noteGuid);
    let found = false;

    if (isDashboard) {
        if (dialogWindowsHistory.length === 0) {
            if (isDebugMode) console.log('📌 removeDialogByNoteGuid: Aucune fenêtre de dialog');
            return false;
        }
        
        const win0 = dialogWindowsHistory[0];
        
        if (!win0 || !win0.dialogElement || !win0.hasBaseNote) {
            if (isDebugMode) console.log('📌 removeDialogByNoteGuid: Base tab ou dialog introuvable');
            return false;
        }
        
        // Récupérer le contentContainer du dialog de base
        const contentContainer = win0.dialogElement.querySelector('.dialog-dynamic-content-container');
        
        if (!contentContainer) {
            if (isDebugMode) console.log('📌 removeDialogByNoteGuid: contentContainer introuvable');
            return false;
        }
        
        // Chercher la note avec ce GUID
        const note = notes.find(n => n.Guid === noteGuid);
        
        if (!note) {
            if (isDebugMode) console.log(`⚠️ removeDialogByNoteGuid: Note avec GUID "${noteGuid}" introuvable`);
            return false;
        }
        
        // Chercher l'élément DOM correspondant à cette note
        const noteElement = contentContainer.querySelector(`[${noteGuidAttr}="${noteGuid}"]`);
        
        if (!noteElement) {
            if (isDebugMode) console.log(`⚠️ removeDialogByNoteGuid: Élément DOM pour note "${noteGuid}" introuvable`);
            return false;
        }
        else {
            found = true;
        }

        // Action de suppression de l'élément de la note trouvé dans le tableau de bord (base)
        const verseBlock = noteElement.closest('.base-verse-block');
        noteElement.remove();

        // Bible : le titre du verset disparaît si plus rien ne s'y rattache
        if (verseBlock && isVerseBlockEmpty(verseBlock)) verseBlock.remove();
        const pageNotesZone = contentContainer.querySelector('.base-page-notes');
        if (pageNotesZone && pageNotesZone.childElementCount === 0) pageNotesZone.remove();

        const index = notes.indexOf(note);
        if (index > -1) {
            notes.splice(index, 1);
        }

        // Dialog spécial Bible : le titre du verset (et son carré d'index) n'a de
        // sens que s'il reste au moins une note pour ce verset. Si on vient de
        // supprimer la dernière note du verset, on retire aussi ce titre devenu orphelin.
        if (note.BlockIdentifier) {
            const hasRemainingNoteForBlock = notes.some(n => n.BlockIdentifier === note.BlockIdentifier);
            if (!hasRemainingNoteForBlock) {
                // Retire à la fois le titre (`blockElem`) et le carré d'index
                // correspondant (`square`), tous deux marqués avec ce même data-block-id.
                contentContainer.querySelectorAll(`[data-block-id="${note.BlockIdentifier}"]`).forEach(el => el.remove());
            }
        }

        if(notes.length === 0 && !contentContainer.querySelector('.base-section-title, .base-verse-block')) {
            // Plus rien à afficher : on redessine pour montrer « aucun contenu »
            createNotesDashboardContent(contentContainer);
        }
    }

    dialogWindowsHistory.forEach((win) => {
        win.tabs.forEach((tab, t) => {
            // Vérification si l'onglet correspond à la note en question via son noteGuid
            if (tab.options && tab.options.noteData && tab.options.noteData.noteGuid === noteGuid) {
                found = true;
                win.closeTab(t);
            }
        });
    });

    return found;
}

function initializeBaseDialog() {
    if (baseDialogTab) {
        return;
    }

    baseDialog = {
        options: {
            title: 'Contenus d’étude',
            type: 'base',
            contentRenderer: createNotesDashboardContent
        },
        type: 'base',
        dialogId: 'customDialog-base',
        numWin: 0,
        numTab: 0,
        contentType: 'base'
    };
    baseDialogTab = new DialogTab();
    baseDialogTab.numTab = 0;
    baseDialogTab.numWin = 0;
    baseDialogTab.uniqueDialogId = 'customDialog-base';
    baseDialogTab.uniqueDialogKey = 'base';
    baseDialogTab.options = baseDialog.options;
    baseDialogTab.type = baseDialog.type;
    baseDialogTab.dialogTitle = baseDialog.options.title;
}
  
function createUniqueDialogKey(href, type, noteData) {
    const currentUniqueKey = href || (type === 'base' ? 'base' : (type === 'note' && noteData?.noteGuid ? `noteGuid-${noteData.noteGuid}` : null));
    if (isDebugMode) {
        console.debug('currentUniqueKey : ', currentUniqueKey);
    }
    return currentUniqueKey
}

function chooseAndChangeTitleDialogDependingBySize(titleElement, options) {
    const rect = titleElement.getBoundingClientRect();
    const widthPxTitleElem  = rect.width;
    const heightPxTitleElem = rect.height;

    if (options.allTitles) {
        if (options.widthTitleL <= widthPxTitleElem) {
            titleElement.innerHTML = options.allTitles.large;
            return true;
        }
        else if (options.widthTitleM < options.widthTitleL && options.widthTitleM <= widthPxTitleElem) {
            titleElement.innerHTML = options.allTitles.medium;
            return true;
        }
        else {
            titleElement.innerHTML = options.allTitles.small;
            return true;
        }
    }

    titleElement.innerHTML = options.title;
    setStudyPaneSubtitle(titleElement, options);
    return false;
}

// « Contenus d'étude » : la référence affichée dessous (ex. Genèse 3), comme JW Library
function setStudyPaneSubtitle(titleElement, options) {
    const sub = options?.type === 'base' ? (cachedPages[currentIndex]?.title ?? '') : '';
    if (sub) titleElement.dataset.sub = sub;
    else delete titleElement.dataset.sub;
}

// Animation d'ouverture d'une fenêtre : le bottom sheet (portrait) monte du bas, la sidebar entre par le côté.
// Jouée une seule fois par ouverture (le drapeau _openAnimated est remis à zéro à la fermeture / au masquage).
function playDialogOpenAnimation(el, kind) {
    try {
        if (!el || typeof el.animate !== 'function') return;
        if (window.matchMedia && window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
        const rtl = document.body.classList.contains('rtl');
        if (kind === 'float') {   // fenêtre flottante : apparition en fondu avec un léger zoom
            el.animate(
                [{ transform: 'scale(0.92)', opacity: 0 }, { transform: 'scale(1)', opacity: 1 }],
                { duration: 180, easing: 'cubic-bezier(0.2, 0.8, 0.2, 1)' }
            );
            return;
        }
        const from = kind === 'sidebar'
            ? `translateX(${rtl ? '-' : ''}100%)`
            : 'translateY(100%)';
        return el.animate(
            [{ transform: from, opacity: 0.4 }, { transform: 'translate(0, 0)', opacity: 1 }],
            { duration: 260, easing: 'cubic-bezier(0.2, 0.8, 0.2, 1)' }
        );
    } catch (e) { /* animation décorative : jamais bloquante */ }
}

function showBaseDialog() {
    // Sidebar (écran large) : le dialog de base s'ouvre à côté de la page, la toolbar de sélection doit se fermer
    if (window.innerWidth >= SIDEBAR_BREAKPOINT) closeToolbar();
    initializeBaseDialog();
    return showDialog(baseDialog.options); // promesse : résolue quand la fenêtre 0 existe (rendu: waitBaseDialogRendered)
}

// Rétablit une position de défilement avec plusieurs tentatives (le contenu peut encore grandir), sans jamais
// lutter contre l'utilisateur : dès qu'il touche / fait défiler le conteneur, on arrête.
function restoreScrollWithRetry(container, target, isStale) {
    if (!container || !(target > 0)) return;
    let userTook = false;
    const stop = () => { userTook = true; };
    container.addEventListener('pointerdown', stop, { passive: true });
    container.addEventListener('wheel', stop, { passive: true });
    const apply = () => {
        if (userTook || (typeof isStale === 'function' && isStale())) return;
        if (Math.abs(container.scrollTop - target) > 1) container.scrollTop = target;
    };
    apply();
    requestAnimationFrame(apply);
    [120, 320].forEach(ms => setTimeout(apply, ms));
    setTimeout(() => {
        apply();
        container.removeEventListener('pointerdown', stop);
        container.removeEventListener('wheel', stop);
    }, 700);
}

function updateWindowsPositionAndOpacityOnScroll(isVisible) {
    // --- POSITIONNEMENT DES FENÊTRES ICONIFIED AU-DESSUS DE LA BOTTOM BAR ---
    const taskbarContainer = document.getElementById('dialog-taskbar-container');
    if (taskbarContainer) {
        if (isVisible && controlsVisible) {
            // Récupère dynamiquement la hauteur occupée par les composants du bas (bottom bar, audio player, note widget)
            taskbarContainer.style.opacity = '1';

        } 
        else {
            // Si les contrôles ne sont pas visibles ou qu'on scroll, on la plaque tout en bas ou suit le padding de base (0)
            taskbarContainer.style.opacity = '0';
        }
    }

    updateSidebarTopAndBottomPosition();
}

// ─── DÉDUPLICATION DES NOTES DÉJÀ PRÉSENTES DANS LE DASHBOARD ────────────────
function noteExistsInNotesDashboard(noteGuid) {
    return Array.isArray(notes) && notes.some(n => n && n.Guid === noteGuid);
}

// Si la note demandée existe déjà dans le dashboard des notes (fenêtre 0), on
// bascule directement sur ce dashboard et on scrolle jusqu'à elle, plutôt que
// d'ouvrir un nouveau dialog d'édition en doublon. Retourne true si on a pu
// rediriger, false si la note n'est pas (encore) dans le dashboard.
function scrollToNoteInDashboard(noteGuid, opts = {}) {
    if (!noteExistsInNotesDashboard(noteGuid)) return false;
    // Asynchrone et non bloquant : construit le dialog de base s'il n'existe pas encore, attend son rendu complet,
    // puis scrolle et met la note en évidence. Retourne true = « la note est gérée par le dashboard ».
    revealNoteInBaseDialog(noteGuid, opts);
    return true;
}

// Plusieurs notes au même endroit : on va tout en haut de la PREMIÈRE (dans l'ordre du dialog de base)
async function revealFirstOfNotes(article, guids) {
    const inDash = guids.filter(g => noteExistsInNotesDashboard(g));
    if (inDash.length === 0) return showNoteDialog(article, guids[0], false);
    const win0 = await ensureBaseDialogReady();
    let first = inDash[0];
    const order = (notes || []).map(n => n.Guid);
    if (win0) {
        const cards = inDash.map(g => ({ g, c: findNoteCard(win0, g) })).filter(x => x.c);
        if (cards.length) {
            cards.sort((a, b) => (a.c.compareDocumentPosition(b.c) & Node.DOCUMENT_POSITION_FOLLOWING) ? -1 : 1);
            first = cards[0].g;
        } else {
            first = [...inDash].sort((a, b) => order.indexOf(a) - order.indexOf(b))[0];
        }
    }
    return revealNoteInBaseDialog(first);
}

async function showNoteDialog(article, noteGuid, isNewWindow) {
    // La note existe déjà dans le dashboard ? On y va directement au lieu
    // d'ouvrir un dialog en double.
    if (article === pageCenter && !isNewWindow && noteExistsInNotesDashboard(noteGuid)) {
        await revealNoteInBaseDialog(noteGuid);
        return;
    }

    const note = await window.webview_plus.callHandler('getNoteByGuid', noteGuid);

    if (!note) {
        console.error('Note non trouvée pour le GUID:', noteGuid);
        return;
    }

    closeToolbar();

    showDialog({
        title: t('note', 'Note'),
        titleKey: 'note',
        type: 'note',
        isNewWindow: isNewWindow,
        noteData: {
            noteGuid: noteGuid,
            title: note.Title,
            content: note.Content,
            tagsId: note.TagsId,
            lastModified: note.LastModified,
            colorIndex: note.ColorIndex,
            article: article,
        },
        contentRenderer: (contentContainer, noteOptions) => {
            NoteUI.createCard(contentContainer, noteOptions);
        }
    }); 
}

function getScrollableAncestor(el) {
    let node = el.parentElement;
    while (node) {
        const style = getComputedStyle(node);
        if (style.overflowY === 'auto' || style.overflowY === 'scroll') {
            return node;
        }
        node = node.parentElement;
    }
    return document.scrollingElement || document.documentElement;
}

function createPubCover(item) {
    // Sécurité au cas où l'élément parent ou les données seraient manquants
    if (!item) return;

    let imgElement;

    // Vérifie si on doit générer une icône CSS ou charger une image
    if (item.imageUrl && item.imageUrl.startsWith('icon:')) {
        // Extraction de la classe d'icône (ex: "jwi-image-stack")
        const iconClass = item.imageUrl.replace('icon:', 'jwi-');
        
        imgElement = document.createElement('div');
        imgElement.className = `publication-extract-cover is-icon jwf-jw-icons-all ${iconClass}`;
    } 
    else if (item.imageUrl && item.imageUrl.trim() !== '') {
        // Chargement de l'image réelle (téléchargée ou distante)
        imgElement = document.createElement('img');
        
        if (item.imageUrl.startsWith('http') || item.imageUrl.startsWith('app-assets://')) {
            // Même si elle commence déjà par app-assets://, on s'assure que les espaces sont encodés
            imgElement.src = encodeURI(item.imageUrl);
        } else {
            // Normalisation du chemin : on remplace tous les '\' par des '/' pour Windows
            let normalizedPath = item.imageUrl.replace(/\\/g, '/');

            // Détection de macOS
            const isMacOS = platform === 'macos';
            
            // Pour macOS, il faut 'app-assets:///' (3 slashes). Pour Windows/Linux, 'file:///' (3 slashes est souvent plus sûr avec une lettre de lecteur comme C:)
            const protocol = isMacOS ? 'app-assets:///' : 'file:///';
            
            // On retire le premier slash du chemin s'il existe pour éviter les doublons avec le protocole
            const cleanPath = normalizedPath.startsWith('/') ? normalizedPath.substring(1) : normalizedPath;
            
            // encodeURI va transformer les espaces restants correctement
            imgElement.src = encodeURI(protocol + cleanPath);
        }
        
        imgElement.className = 'publication-extract-cover is-image';
        // Image introuvable / illisible : même icône sur fond gris que pour une publication sans image
        imgElement.addEventListener('error', () => {
            const ph = document.createElement('div');
            ph.className = 'publication-extract-cover is-icon jwf-jw-icons-all jwi-book-stack';
            imgElement.replaceWith(ph);
        }, { once: true });
    }
    else {
        // Aucune image : icône (livres) sur fond gris, comme dans l'application
        imgElement = document.createElement('div');
        imgElement.className = 'publication-extract-cover is-icon jwf-jw-icons-all jwi-book-stack';
    }

    return imgElement; // Retourne l'élément créé
}

// Construit le HTML des versets (verset principal + versets voisins) à partir des sections brutes envoyées par Flutter.
// Les styles sont dans DocumentStyle.css (.main-verse-focus, .has-focus-bg, .neighbor-verse-title, .neighbor-verse).
function buildVerseContentHtml(item) {
    const sections = item?.sections ?? [];
    return sections.map(section => {
        if (section.index === 0) {
            return `<div class="main-verse-focus${item.multipleLinks ? ' has-focus-bg' : ''}">${section.html}</div>`;
        }
        return `<div class="neighbor-verse-title">${section.display}</div><div class="neighbor-verse">${section.html}</div>`;
    }).join('');
}

// Remplit item.content de chaque Bible du résultat de fetchVerses
function applyVerseSections(res) {
    (res?.verses ?? []).forEach(item => {
        if (item.isVerseExisting && item.sections) item.content = buildVerseContentHtml(item);
    });
    return res;
}

async function fetchVersesData(payload) {
    return applyVerseSections(await window.webview_plus.callHandler('fetchVerses', payload));
}

// Fonction pour afficher le dialogue des différentes traductions de versets
// Icône casque dans l'en-tête d'un extrait / verset : n'apparaît que s'il existe un audio pour cette partie
// (la requête est faite après l'affichage). Un appui joue l'audio à la bonne position et le met en pause
// à la fin de l'extrait.
function attachDialogAudioButton(group, beforeNode, item) {
    try {
        if (!window.webview_plus || !item || !item.keySymbol || item.isSignLanguage) return;
        const slim = {
            keySymbol: item.keySymbol,
            issueTagNumber: item.issueTagNumber ?? 0,
            mepsLanguageId: item.mepsLanguageId,
            mepsDocumentId: item.mepsDocumentId ?? null,
            startParagraphId: item.startParagraphId ?? null,
            endParagraphId: item.endParagraphId ?? null,
            bookNumber: item.bookNumber ?? null,
            chapterNumber: item.chapterNumber ?? null,
            lastChapterNumber: item.lastChapterNumber ?? null,
            firstVerseNumber: item.firstVerseNumber ?? null,
            lastVerseNumber: item.lastVerseNumber ?? null,
        };
        const btn = document.createElement('span');
        btn.classList.add('jwf-jw-icons-all', 'jwi-headphones', 'article-header-bar-audio');
        btn.style.cssText = 'display:none; padding:6px 10px; font-size:22px; cursor:pointer;';
        // Casque toujours tout à droite (après le chevron éventuel). Le conteneur « texte + boutons » doit occuper toute la
        // largeur restante, sinon (flex-grow: 0 imposé par le thème) le casque se colle au texte.
        group.appendChild(btn);
        const row = group.parentElement;
        if (row) { row.style.setProperty('flex-grow', '1', 'important'); row.style.setProperty('min-width', '0'); }
        btn.addEventListener('click', (e) => {
            e.stopPropagation();
            window.webview_plus.callHandler('playDialogAudio', slim);
        });
        Promise.resolve(window.webview_plus.callHandler('findDialogAudio', slim))
            .then((ok) => { if (ok === true) btn.style.display = ''; })
            .catch(() => {});
    } catch (e) { /* sans audio : rien à afficher */ }
}

// Les vidéos du guide de recherche (type 4) sont présentées avec les médias
function moveGuideVideosToMedias(verseInfo) {
    if (!Array.isArray(verseInfo.guide)) return;
    const guides = [];
    verseInfo.guide.forEach(guideGroup => {
        if (guideGroup.commentaryType === 4 && Array.isArray(guideGroup.items)) {
            if (!verseInfo.medias) verseInfo.medias = [];
            guideGroup.items.forEach(item => {
                verseInfo.medias.push({
                    ...item,
                    label: item.label || '',
                    imagePath: item.imagePath || '',
                    href: item.href || null,
                    linkHref: null,
                    isVideo: true,
                });
            });
        }
        else {
            guides.push(guideGroup);
        }
    });
    verseInfo.guide = guides;
}

// Renvois d'un verset (onglet « Renvois »)
function createVerseRefsBlock(item) {
    const block = document.createElement('div');
    block.style.cssText = 'padding: 10px 16px 6px;';

    const title = document.createElement('div');
    title.className = 'article-header-bar-subtitle';
    title.textContent = item.title;
    block.appendChild(title);

    const list = document.createElement('div');
    list.style.cssText = 'display:flex; flex-direction:column; gap:10px; padding:8px 0; font-size:1.1em;';
    (item.refs || []).forEach(ref => {
        const link = document.createElement('a');
        link.className = 'b base-link';
        link.setAttribute('href', ref.href);
        link.textContent = ref.text;
        list.appendChild(link);
    });
    block.appendChild(list);
    setupLinksListeners(block, null);
    return block;
}

// Onglets de la fenêtre d'un verset. Les données sont chargées après l'affichage du texte,
// et seuls les onglets qui ont du contenu apparaissent.
async function addVerseStudyTabs(article, dialogContent, textPanel, dialogData, tabState) {
    const verse = (dialogData.verses || []).find(v => v.isVerseExisting && v.bookNumber != null && v.firstVerseNumber != null);
    if (!verse) return;

    const request = {
        keySymbol: verse.keySymbol,
        mepsLanguageId: verse.mepsLanguageId,
        bookNumber: verse.bookNumber,
        chapterNumber: verse.chapterNumber,
        firstVerse: verse.firstVerseNumber,
        lastVerse: verse.lastChapterNumber && verse.lastChapterNumber !== verse.chapterNumber
            ? verse.firstVerseNumber
            : verse.lastVerseNumber
    };
    const fetchStudy = async () => {
        const fresh = await window.webview_plus?.callHandler('fetchVerseStudy', request);
        if (fresh) moveGuideVideosToMedias(fresh);
        return fresh;
    };

    // La barre est posée tout de suite, pour que le texte ne descende pas quand les données arrivent :
    // le verset et « … », puis les autres onglets
    const bar = document.createElement('div');
    bar.className = 'verse-info-tab-bar verse-study-tab-bar';
    const tabButton = (key, iconClass) => {
        const button = document.createElement('button');
        button.classList.add('jwf-jw-icons-all', iconClass, 'verse-info-tab-btn');
        if (key) button.dataset.tab = key;
        return button;
    };
    const textButton = tabButton('text', 'jwi-bible');
    textButton.classList.add('is-active');
    // Outils : mémoriser, ajouter à une collection, créer une image
    const tools = tabButton(null, 'jwi-three-dots-horizontal');
    tools.addEventListener('click', () => window.webview_plus?.callHandler('everaryVerseTools', request));
    bar.append(textButton, tools);
    dialogContent.insertBefore(bar, textPanel);

    // Au redessin (retour d'une page...), les données connues servent d'abord, puis elles sont actualisées
    const cached = tabState.study;
    let study = cached || await fetchStudy();
    if (!study || !textPanel.isConnected) return;
    tabState.study = study;

    const tabs = [
        ['text', 'jwi-bible'],
        ['commentary', 'jwi-bible-speech-balloon'],
        ['refs', 'jwi-cross-reference'],
        ['guide', 'jwi-publications-pile'],
        ['medias', 'jwi-image-stack'],
        ['footnotes', 'jwi-bible-quote'],
        ['versions', 'jwi-bible-comparison'],
        ['notes', 'jwi-text-pencil'],
    ].filter(([key]) => key === 'text' || (study[key] || []).length > 0);

    const panel = document.createElement('div');
    const href = `verse-study-${verse.bookNumber}-${verse.chapterNumber}-${verse.firstVerseNumber}`;

    // Chaque onglet garde sa propre position de défilement
    tabState.scroll = tabState.scroll || {};

    const show = (key, fromClick = false) => {
        if (fromClick) tabState.scroll[tabState.current] = dialogContent.scrollTop;
        tabState.current = key;
        bar.querySelectorAll('button').forEach(b => b.classList.toggle('is-active', b.dataset.tab === key));
        textPanel.style.display = key === 'text' ? '' : 'none';
        panel.style.display = key === 'text' ? 'none' : '';
        panel.innerHTML = '';
        if (key === 'text') {
            repositionAllNotes(textPanel);
            if (fromClick) dialogContent.scrollTop = tabState.scroll[key] || 0;
            return;
        }
        tabState.expanded = tabState.expanded || {};
        buildVerseInfoDialogOptions(article, study, href, verse.firstVerseNumber, false, {
            dialogState: { currentTab: key, expandedStates: tabState.expanded },
            singleTab: key,
        }).contentRenderer(panel);
        if (fromClick) dialogContent.scrollTop = tabState.scroll[key] || 0;
    };

    tabs.forEach(([key, iconClass]) => {
        const button = key === 'text' ? textButton : tabButton(key, iconClass);
        button.addEventListener('click', () => show(key, true));
        if (button !== textButton) bar.insertBefore(button, tools);
    });

    dialogContent.appendChild(panel);
    show(tabs.some(([key]) => key === tabState.current) ? tabState.current : 'text');

    if (cached) {
        const fresh = await fetchStudy();
        if (!fresh || !textPanel.isConnected) return;
        const changed = JSON.stringify(fresh) !== JSON.stringify(study);
        tabState.study = study = fresh;
        if (changed && tabState.current !== 'text') {
            const top = dialogContent.scrollTop;
            show(tabState.current);
            dialogContent.scrollTop = top;
        }
    }
}

function showVerseDialog(article, dialogData, payload, replace, linkRect, isNewWindow) {
    showDialog(buildVerseDialogOptions(article, dialogData, payload, replace, linkRect, isNewWindow));
}

// Construit les options du dialogue des versets (aussi utilisé pour le rafraîchissement)
function buildVerseDialogOptions(article, dialogData, payload, replace, linkRect, isNewWindow, tabState = { current: 'text' }) {
    return {
        signature: dialogSignature(dialogData),
        title: dialogData.title,
        allTitles: dialogData.allTitles,
        type: 'verse',
        refreshOptions: async () => {
            const freshData = await fetchVersesData(payload);
            return freshData ? buildVerseDialogOptions(article, freshData, payload, true, linkRect, false, tabState) : null;
        },
        article: article,
        replace: replace,
        isNewWindow: isNewWindow,
        href: payload.clicked,
        linkRect: linkRect,
        contentRenderer: (dialogContent) => {
            const contentContainer = document.createElement('div');
            dialogContent.appendChild(contentContainer);
            addVerseStudyTabs(article, dialogContent, contentContainer, dialogData, tabState);

            const twoVerseContainer = document.createElement('div');
            twoVerseContainer.className = 'bibleVerseContainer2Columns';
        
            let currentRow = null;

            dialogData.verses.forEach((item) => {
                const headerBar = document.createElement('div');
                headerBar.className = 'article-header-bar';

                const img = createPubCover(item);

                const textContainer = document.createElement('div');
                textContainer.style.cssText = 'flex-grow: 1;';
                textContainer.style.display = 'flex';
                textContainer.style.alignItems = 'center';
                textContainer.style.justifyContent = 'space-between';

                const bibleTitle = document.createElement('div');
                bibleTitle.className = 'article-header-bar-title';
                bibleTitle.textContent = item.bibleTitle;

                const languageText = document.createElement('div');
                languageText.className = 'article-header-bar-subtitle';
                languageText.textContent = item.languageText;

                const textWrapper = document.createElement('div');
                textWrapper.style.cssText = 'min-width:0; overflow:hidden;'; // ellipsis dans flex
                textWrapper.appendChild(bibleTitle);
                textWrapper.appendChild(languageText);

                const icon = document.createElement('span');
                icon.classList.add('jwf-jw-icons-all', 'jwi-chevron-right', 'article-header-bar-arrow');

                textContainer.appendChild(textWrapper);
                const rightGroup = document.createElement('div');
                rightGroup.style.cssText = 'display:flex; align-items:center; flex-shrink:0; margin-inline-start:auto;';
                rightGroup.appendChild(icon);
                textContainer.appendChild(rightGroup);
                if (item.isVerseExisting) attachDialogAudioButton(rightGroup, icon, item);

                headerBar.appendChild(img);
                headerBar.appendChild(textContainer);

                const articleWrapper = document.createElement('div');
                articleWrapper.classList.add('article-container-wrapper');
                articleWrapper.style.cssText = `padding-top: 10px; padding-bottom: 16px;`;
                
                if(item.isVerseExisting) {
                    articleWrapper.innerHTML = `<article id="verse-dialog" class="article-dialog ${item.className}">${item.content}</article>`;

                    // Bible en langue des signes : vidéo (SVG) par défaut, avec bascule vers le texte du verset ;
                    // un clic sur le SVG ouvre le verset dans la vidéo
                    if (item.isSignLanguage) {
                        addSignLanguageSwitch(articleWrapper, articleWrapper.querySelector('article'), () => headerBar.click(), { mode: item.signLanguagePresentation, keySymbol: item.keySymbol });
                    }

                    wrapWordsWithSpan(articleWrapper, true);

                    paragraphsDataDialog = fetchAllParagraphsOfTheArticle(articleWrapper, true);
                    registerSelectionRoot(articleWrapper, paragraphsDataDialog, item);

                    item.blockRanges.forEach(b => {
                        const chapterNumber = b.Location?.ChapterNumber ?? null;
                        const bookNumber = b.Location?.BookNumber ?? null;

                        const allP = [...paragraphsDataDialog.values()];
                        const paragraphInfo = findVerseParagraph(allP, chapterNumber, bookNumber, b.Identifier);

                        if (!paragraphInfo || !paragraphInfo.paragraphs?.length) {
                            if (SEL_DEBUG) console.log('[JWSEL] surlignage de verset non retrouvé', { identifier: b.Identifier, chapitre: chapterNumber, versets: allP.map(p => p.key) });
                            return;
                        }
                        addBlockRange(paragraphInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
                    });

                    liveNotes(dialogData.notes).forEach(note => {
                        const matchingBlockRange = item.blockRanges.find(
                            b => b.UserMarkGuid === note.UserMarkGuid
                        );

                        const chapterNumber = note.Location?.ChapterNumber ?? null;
                        const bookNumber = note.Location?.BookNumber ?? null;

                        const paragraphInfo = findVerseParagraph([...paragraphsDataDialog.values()], chapterNumber, (typeof bookNumber === 'undefined' ? null : bookNumber), note.BlockIdentifier);

                        if (!paragraphInfo || !paragraphInfo.paragraphs?.length) {
                            return;
                        }

                        addNoteWithGuid(
                            articleWrapper,
                            paragraphInfo,
                            matchingBlockRange?.UserMarkGuid ?? null,
                            note.Guid,
                            note.ColorIndex ?? 0,
                            true
                        );
                    });

                    const infoBible = {
                        keySymbol: item.keySymbol,
                        mepsLanguageId: item.mepsLanguageId,
                        issueTagNumber: 0
                    };

                    setupLinksListeners(articleWrapper, infoBible);

                    headerBar.addEventListener('click', function() {
                        window.webview_plus?.callHandler('openMepsDocument', item, dialogData);
                    });
                }
                else {
                    articleWrapper.innerHTML = `<article id="verse-dialog" class="article-dialog ${item.className}">${getVerseNotPresentText((payload?.others?.length ?? 0) > 0)}</article>`;
                    articleWrapper.classList.add('dialog-padded');
                }

                //on crée éventuellement le bloc header+article en full ou en gauche/droite si 2 traductions
                const itemHeadArtDiv = document.createElement("div");

                // créer header + article
                itemHeadArtDiv.append(headerBar, articleWrapper);

                if (item.display === "left") {
                    currentRow = document.createElement("div");
                    currentRow.className = "bibleVerseRow";

                    itemHeadArtDiv.classList.add("bibleVerseRowLeft");
                    currentRow.appendChild(itemHeadArtDiv);
                    twoVerseContainer.appendChild(currentRow);

                } else if (item.display === "right" && currentRow) {

                    itemHeadArtDiv.classList.add("bibleVerseRowRight");
                    currentRow.appendChild(itemHeadArtDiv);

                    contentContainer.appendChild(twoVerseContainer);
                } else {
                    itemHeadArtDiv.classList.add("bibleVerseRowFull");
                    twoVerseContainer.appendChild(itemHeadArtDiv);
                    currentRow = null;

                    contentContainer.appendChild(twoVerseContainer);
                }
            });

            const hasVisibleVerse = dialogData.verses.some(item => item.isVerseExisting);
            if (!hasBibles && !hasVisibleVerse) {
                // Aucune Bible : pas de bouton « Personnaliser », on propose d'en télécharger une
                contentContainer.appendChild(createNoBibleBlock());
                repositionAllNotes(contentContainer);
                return;
            }

            if (!hasBibles) {
                repositionAllNotes(contentContainer);
                return;
            }

            // CRÉATION DU BOUTON "PERSONNALISER"
            const customizeButton = document.createElement('button');
            customizeButton.dataset.i18n = 'personalize';
            customizeButton.textContent = t('personalize', 'Personnaliser');
            customizeButton.className = 'customize-btn';

            // Ajouter le listener quand on clique sur le bouton
            customizeButton.addEventListener('click', async () => {
                await window.webview_plus.callHandler('openCustomizeVersesDialog');
            });

            // Ajout du bouton au bas du contentContainer
            contentContainer.appendChild(customizeButton);
            repositionAllNotes(contentContainer);
        }
    };
}

// Fonction pour afficher les références des versets bibliques
function showVerseReferencesDialog(article, dialogData, href, linkRect, isNewWindow, mid = null) {
    showDialog(buildVerseReferencesDialogOptions(article, dialogData, href, linkRect, isNewWindow, mid));
}

// Construit les options du dialogue (aussi utilisé pour le rafraîchissement des userdata)
function buildVerseReferencesDialogOptions(article, dialogData, href, linkRect, isNewWindow, mid = null) {
    return {
        signature: dialogSignature(dialogData),
        refreshOptions: async () => {
            if (mid === null || mid === undefined) return null;
            const fresh = await window.webview_plus.callHandler('fetchVersesReference', mid);
            return fresh ? buildVerseReferencesDialogOptions(article, fresh, href, linkRect, false, mid) : null;
        },
        title: t('marginalReferences'),
        titleKey: 'marginalReferences',
        type: 'verse-references',
        article: article,
        isNewWindow: isNewWindow,   
        href: href,
        linkRect: linkRect,
        contentRenderer: (contentContainer) => {
            dialogData.verseReferences.forEach((item) => {
                const headerBar = document.createElement('div');
                headerBar.className = 'article-header-bar';

                const img = createPubCover(item);

                const textContainer = document.createElement('div');
                textContainer.style.cssText = 'flex-grow: 1;';
                textContainer.style.display = 'flex';
                textContainer.style.alignItems = 'center';
                textContainer.style.justifyContent = 'space-between';

                const verseTitleDisplay = document.createElement('div');
                verseTitleDisplay.className = 'article-header-bar-title';
                verseTitleDisplay.textContent = item.verseTitleDisplay;

                const languageText = document.createElement('div');
                languageText.className = 'article-header-bar-subtitle';
                languageText.textContent = item.languageText;

                const textWrapper = document.createElement('div');
                textWrapper.style.cssText = 'min-width:0; overflow:hidden;';
                textWrapper.appendChild(verseTitleDisplay);
                textWrapper.appendChild(languageText);

                const icon = document.createElement('span');
                icon.classList.add('jwf-jw-icons-all', 'jwi-chevron-right', 'article-header-bar-arrow');
                icon.style.marginInlineStart = 'auto';

                textContainer.appendChild(textWrapper);
                textContainer.appendChild(icon);
                
                headerBar.addEventListener('click', function() {
                    window.webview_plus?.callHandler('openMepsDocument', item);
                });

                headerBar.appendChild(img);
                headerBar.appendChild(textContainer);

                const articleWrapper = document.createElement('div');
                articleWrapper.classList.add('article-container-wrapper');
                articleWrapper.style.cssText = `padding-top: 10px; padding-bottom: 16px;`;
                articleWrapper.innerHTML = `<article id="verse-references-dialog" class="article-dialog ${item.className}">${item.content}</article>`;

                wrapWordsWithSpan(articleWrapper, true);

                paragraphsDataDialog = fetchAllParagraphsOfTheArticle(articleWrapper, true);
                registerSelectionRoot(articleWrapper, paragraphsDataDialog, item);

                item.blockRanges.forEach(b => {
                    const chapterNumber = b.Location?.ChapterNumber ?? null;
                        const bookNumber = b.Location?.BookNumber ?? null;

                    const paragraphInfo = findVerseParagraph([...paragraphsDataDialog.values()], chapterNumber, (typeof bookNumber === 'undefined' ? null : bookNumber), b.Identifier);

                    if (!paragraphInfo || !paragraphInfo.paragraphs?.length) {
                        return;
                    }
                    addBlockRange(paragraphInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
                });

                liveNotes(item.notes).forEach(note => {
                    const matchingBlockRange = item.blockRanges.find(
                        b => b.UserMarkGuid === note.UserMarkGuid
                    );

                    const chapterNumber = note.Location?.ChapterNumber ?? null;
                        const bookNumber = note.Location?.BookNumber ?? null;

                    const paragraphInfo = findVerseParagraph([...paragraphsDataDialog.values()], chapterNumber, (typeof bookNumber === 'undefined' ? null : bookNumber), note.BlockIdentifier);

                    if (!paragraphInfo || !paragraphInfo.paragraphs?.length) {
                        return;
                    }

                    addNoteWithGuid(
                        articleWrapper,
                        paragraphInfo,
                        matchingBlockRange?.UserMarkGuid ?? null,
                        note.Guid,
                        note.ColorIndex ?? 0,
                        true
                    );
                });

                contentContainer.appendChild(headerBar);
                contentContainer.appendChild(articleWrapper);

                const infoBible = {
                    keySymbol: item.keySymbol,
                    mepsLanguageId: item.mepsLanguageId,
                    issueTagNumber: 0
                };

                setupLinksListeners(articleWrapper, infoBible);
            });
            repositionAllNotes(contentContainer);
        }
    };
}

let globalIdCounter = 0;

function showVerseInfoDialog(article, verseInfo, href, pid, replace) {
    showDialog(buildVerseInfoDialogOptions(article, verseInfo, href, pid, replace));
}

// Construit les options du dialogue d'infos d'un verset (aussi utilisé pour le rafraîchissement)
function buildVerseInfoDialogOptions(article, verseInfo, href, pid, replace, opts = {}) {
    // opts.dialogState       : état externe (onglet actif, blocs dépliés) conservé entre deux rendus
    // opts.expandAllGuide    : déplie tous les extraits du guide de recherche
    // opts.refreshOptions    : remplace le rafraîchissement par défaut (fetchVerseInfo)
    const dialogState = opts.dialogState ?? {
        currentTab: null,
        expandedStates: {}
    };

    if (!dialogState.expandedStates || typeof dialogState.expandedStates !== 'object') {
        dialogState.expandedStates = {};
    }

    if (opts.expandAllGuide && Array.isArray(verseInfo.guide)) {
        verseInfo.guide.forEach((group, groupIndex) => {
            (group.items || []).forEach((_, itemIndex) => {
                dialogState.expandedStates[`guide-${groupIndex}-${itemIndex}`] = true;
            });
        });
    }

    const setExpandButtonState = (btn, expanded) => {
        if (!btn) return;
        // Replié : chevron vers la droite ; déplié : chevron vers le bas (texte déroulé en dessous)
        btn.classList.toggle('jwi-chevron-right', !expanded);
        btn.classList.toggle('jwi-chevron-down', expanded);
        btn.classList.remove('jwi-chevron-left');
    };

    // Met à jour EN PLACE les surlignages / notes des données déjà affichées (sans redessiner).
    // Utilisé quand le surlignage vient de ce dialogue : le DOM courant est conservé, mais les rendus suivants
    // (changement d'onglet « tout » / commentaire...) relisent `verseInfo` et doivent donc être à jour.
    const copyLive = (oldItem, freshItem) => {
        if (!oldItem || !freshItem) return;
        if (Array.isArray(freshItem.blockRanges)) oldItem.blockRanges = freshItem.blockRanges;
        if (Array.isArray(freshItem.notes)) oldItem.notes = freshItem.notes;
    };
    const syncLiveData = (fresh) => {
        if (!fresh) return;
        ['commentary', 'versions', 'notes'].forEach(key => {
            if (!Array.isArray(verseInfo[key]) || !Array.isArray(fresh[key])) return;
            if (key === 'notes') { verseInfo.notes = fresh.notes; return; }
            verseInfo[key].forEach((it, i) => copyLive(it, fresh[key][i]));
        });
        // Le guide a été filtré au rendu (groupes de type 4 déplacés vers medias) : même filtre côté données fraîches
        if (Array.isArray(verseInfo.guide) && Array.isArray(fresh.guide)) {
            const freshGuide = fresh.guide.filter(g => g.commentaryType !== 4);
            verseInfo.guide.forEach((group, gi) => {
                (group.items || []).forEach((it, ii) => copyLive(it, freshGuide[gi]?.items?.[ii]));
            });
        }
    };

    return {
        signature: dialogSignature(verseInfo),
        title: verseInfo.title,
        type: 'verse-info',
        article: article,
        replace: replace,
        href: href,
        dialogState,
        syncLiveData,
        verseInfoData: verseInfo,
        refreshOptions: opts.refreshOptions || (async () => {
            const freshInfo = await window.webview_plus.callHandler('fetchVerseInfo', { id: pid });
            return freshInfo ? buildVerseInfoDialogOptions(article, freshInfo, href, pid, true) : null;
        }),
        contentRenderer: (contentContainer) => {
            const tabsDefinition = [
                {
                    key: 'commentary',
                    iconClass: 'jwi-bible-speech-balloon',
                    i18nKey: 'label_commentary',
                    label: t('label_commentary')
                },
                {
                    key: 'refs',
                    iconClass: 'jwi-cross-reference',
                    i18nKey: 'marginalReferences',
                    label: t('marginalReferences')
                },
                {
                    key: 'medias',
                    iconClass: 'jwi-image-stack',
                    i18nKey: 'label_medias',
                    label: t('label_medias')
                },
                {
                    key: 'guide',
                    iconClass: 'jwi-publications-pile',
                    i18nKey: 'label_guide',
                    label: t('label_guide')
                },
                {
                    key: 'footnotes',
                    iconClass: 'jwi-bible-quote',
                    i18nKey: 'label_footnotes',
                    label: t('label_footnotes')
                },
                {
                    key: 'notes',
                    iconClass: 'jwi-text-pencil',
                    i18nKey: 'label_notes',
                    label: t('label_notes')
                },
                {
                    key: 'versions',
                    iconClass: 'jwi-bible-comparison',
                    i18nKey: 'label_versions',
                    label: t('label_versions')
                },
            ];

            moveGuideVideosToMedias(verseInfo);

            // 1. Filtrer les onglets pour n'afficher que ceux qui ont du contenu.
            const filteredTabs = tabsDefinition.filter(tab => {
                const items = verseInfo[tab.key] || [];
                return items.length > 0 && (!opts.singleTab || tab.key === opts.singleTab);
            });

            const hasTabBar = filteredTabs.length > 1;

            // ── AJOUT : onglet "tout" en première position si plusieurs onglets ──
            const allFilteredTabs = hasTabBar
                ? [{ key: 'all', iconClass: 'jwi-gem', label: 'tout' }, ...filteredTabs]
                : filteredTabs;

            let currentTab = dialogState.currentTab && allFilteredTabs.some(t => t.key === dialogState.currentTab)
                ? dialogState.currentTab
                : (allFilteredTabs.length > 0 ? allFilteredTabs[0].key : null);

            dialogState.currentTab = currentTab;

            if (!dialogState.expandedStates || typeof dialogState.expandedStates !== 'object') {
                dialogState.expandedStates = {};
            }

            if (hasTabBar) {
                const tabBar = document.createElement('div');
                tabBar.className = 'verse-info-tab-bar';

                const tabButtons = allFilteredTabs.map(({ key, iconClass }) => {
                    const btn = document.createElement('button');
                    btn.classList.add('jwf-jw-icons-all', iconClass, 'verse-info-tab-btn');
                    
                    if (key === currentTab) {
                        btn.classList.add('is-active');
                    }

                    btn.addEventListener('click', () => {
                        // Chaque onglet garde sa propre position (un onglet jamais vu commence en haut)
                        const scroller = contentContainer.closest('.dialog-dynamic-content-container');
                        const tabScroll = dialogState.tabScroll = dialogState.tabScroll || {};
                        if (scroller) tabScroll[currentTab] = scroller.scrollTop;

                        currentTab = key;
                        dialogState.currentTab = key;
                        updateTabContent();
                        if (scroller) scroller.scrollTop = tabScroll[key] || 0;
                        
                        tabButtons.forEach(b => b.classList.remove('is-active'));
                        btn.classList.add('is-active');
                    });
                    tabBar.appendChild(btn);
                    return btn;
                });

                contentContainer.appendChild(tabBar);
            }

            const dynamicContent = document.createElement('div');
            contentContainer.appendChild(dynamicContent);
            
            function updateTabContent() {
                dynamicContent.innerHTML = '';

                if (!currentTab) {
                    const emptyDiv = document.createElement('div');
                    emptyDiv.textContent = t('noContent', 'Aucun contenu disponible.');
                    emptyDiv.style.cssText = `padding: 15px; font-style: italic; opacity: 0.7;`;
                    dynamicContent.appendChild(emptyDiv);
                    return;
                }

                if (currentTab === 'all') {
                    filteredTabs.forEach((tab, index) => {
                        const sectionHeader = document.createElement('div');
                        sectionHeader.className = 'verse-info-section-header';
                        if (index > 0) {
                            sectionHeader.classList.add('has-separator');
                        }
                        sectionHeader.dataset.i18n = tab.i18nKey;
                        sectionHeader.textContent = tab.label;
                        
                        dynamicContent.appendChild(sectionHeader);
                        renderTabKey(tab.key);
                    });

                    return;
                }

                renderTabKey(currentTab);
            }

            // ── AJOUT : extraction du rendu d'un onglet dans sa propre fonction ─
            function renderTabKey(key) {
                const items = verseInfo[key] || [];

                if (Array.isArray(items) && items.length > 0) {
                    items.forEach((item) => {
                        let isLast = items.indexOf(item) === items.length - 1;

                        if (key === 'refs') {
                            dynamicContent.appendChild(createVerseRefsBlock(item));
                        }
                        else if (key === 'commentary') {
                            const articleCommentary = document.createElement('div');
                            articleCommentary.id = 'commentary-dialog';
                            articleCommentary.dataset.studyNote = '1'; // toucher une note d'étude n'ouvre plus le document
                            articleCommentary.classList.add('article-container-wrapper');
                            articleCommentary.innerHTML = `<article class="article-dialog ${item.className}">${item.content}</article>`;
                            articleCommentary.style.cssText = `padding-top: 10px; padding-bottom: 16px;`;

                            articleCommentary.dataset.studyKey = studyNoteKeyOf(item, articleCommentary);
                            wrapWordsWithSpan(articleCommentary, false);
                            paragraphsDataDialog = fetchAllParagraphsOfTheArticle(articleCommentary);
                            registerSelectionRoot(articleCommentary, paragraphsDataDialog, item);

                            item.blockRanges.forEach(b => {
                                if ((item.startParagraphId == null || b.Identifier >= item.startParagraphId) && (item.endParagraphId == null   || b.Identifier <= item.endParagraphId)) {
                                    paragraphInfo = paragraphsDataDialog.get(b.Identifier);
                                    addBlockRange(paragraphInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
                                }
                            });

                            liveNotes(item.notes).forEach(note => {
                                const matchingBlockRange = item.blockRanges.find(b => b.UserMarkGuid === note.UserMarkGuid);
                                const paragraphInfo = paragraphsDataDialog.get(note.BlockIdentifier);
                                addNoteWithGuid(articleCommentary, paragraphInfo, matchingBlockRange?.UserMarkGuid || null, note.Guid, note.ColorIndex ?? 0, false);
                            });

                            setupLinksListeners(articleCommentary, item, item);

                            dynamicContent.appendChild(articleCommentary);

                        } 
                        else if (key === 'medias') {
                            const container = document.createElement('div');
                            container.style.paddingTop = '10px'; // Plus propre que cssText pour une seule propriété
                        
                            // 1. Création de la boîte de dialogue média
                            const dialogDiv = document.createElement('div');
                            dialogDiv.classList.add('article-dialog', 'mediaItem');
                            if (item.isVideo) {
                                dialogDiv.classList.add('hasVideo');
                            }
                        
                            // 2. Création du wrapper de l'image
                            const imgWrapperDiv = document.createElement('div');
                            imgWrapperDiv.classList.add('mediaImgWrapper');
                        
                            // 3. Création de la balise img
                            const mediaImg = document.createElement('img');
                            mediaImg.classList.add(item.isVideo ? 'video' : 'image');
                            mediaImg.src = item.imagePath;
                        
                            imgWrapperDiv.appendChild(mediaImg);
                        
                            // 4. Création du corps du média (titre)
                            const mediaBodyDiv = document.createElement('div');
                            mediaBodyDiv.classList.add('mediaBody');
                        
                            const mediaLink = document.createElement('a');
                            mediaLink.classList.add('mediaTitle');
                            mediaLink.innerHTML = item.label;
                        
                            mediaBodyDiv.appendChild(mediaLink);
                        
                            // 5. Assemblage de la structure interne
                            dialogDiv.appendChild(imgWrapperDiv);
                            dialogDiv.appendChild(mediaBodyDiv);
                            container.appendChild(dialogDiv);
                        
                            // 6. Écouteur d'événement (inchangé, fonctionne directement sur l'élément créé)
                            container.addEventListener("click", event => {
                                event.preventDefault();
                                if (item.isVideo) {
                                    window.webview_plus.callHandler('onVideoClick', item.href);
                                } else {
                                    window.webview_plus.callHandler('onImageClick', item.linkHref);
                                }
                            });
                        
                            // 7. Injection dans le DOM principal
                            dynamicContent.appendChild(container);
                        }
                        else if (key === 'guide') {
                            const container = document.createElement('article');
                            container.style.cssText = "display: flex; flex-direction: column; gap: 4px;";
                        
                            item.items.forEach((guideItem, guideIndex) => {
                                const tempArticleWrapper = document.createElement('div');
                                tempArticleWrapper.id = 'extract-publication';
                                tempArticleWrapper.classList.add('article-container-wrapper');
                                tempArticleWrapper.innerHTML = `<article class="article-dialog ${guideItem.className}">${guideItem.content}</article>`;
                                prepareExtractArticle(tempArticleWrapper, guideItem.publicationPath);
                        
                                try {
                                    wrapWordsWithSpan(tempArticleWrapper, false);
                                    const pData = fetchAllParagraphsOfTheArticle(tempArticleWrapper, false);
                                    // Surlignage actif aussi dans le guide de recherche (comme dans les extraits)
                                    paragraphsDataDialog = pData;
                                    registerSelectionRoot(tempArticleWrapper, pData, guideItem);
                        
                                    if (guideItem.blockRanges) {
                                        guideItem.blockRanges.forEach(b => {
                                            const pInfo = pData.get(b.Identifier);
                                            if (pInfo && pInfo.paragraphs && pInfo.paragraphs[0]) {
                                                addBlockRange(pInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
                                            }
                                        });
                                    }
                        
                                    if (guideItem.notes) {
                                        liveNotes(guideItem.notes).forEach(note => {
                                            const matchingBlockRange = guideItem.blockRanges.find(b => b.UserMarkGuid === note.UserMarkGuid);
                                            const paragraphInfo = pData.get(note.BlockIdentifier);
                                            addNoteWithGuid(tempArticleWrapper, paragraphInfo, matchingBlockRange?.UserMarkGuid ?? null, note.Guid, note.ColorIndex ?? 0, false);
                                        });
                                    }
                                } 
                                catch (e) {
                                    console.error("Erreur guide DOM", e);
                                }
                        
                                // --- DEBUT DE LA NOUVELLE STRUCTURE PROGRAMMATIQUE ---
                                
                                // Conteneur principal (la ligne)
                                const header = document.createElement('div');
                                header.className = 'article-header-bar'; // Cumul des classes nécessaires
                        
                                // 1. Génération de la couverture (Image ou icône) via ta fonction
                                const img = createPubCover(guideItem);
                        
                                // 2. Conteneur des textes (Titre + Sous-titre)
                                const textContainer = document.createElement('div');
                                textContainer.style.cssText = 'flex-grow: 1; display: flex; align-items: center; justify-content: space-between; overflow: hidden;';
                                
                                const textWrapper = document.createElement('div');
                                textWrapper.style.cssText = 'flex-grow: 1; overflow: hidden;';
                        
                                // Titre de la publication
                                const articleTitle = document.createElement('div');
                                articleTitle.className = 'article-header-bar-title';
                                articleTitle.textContent = guideItem.titleText || '';
                        
                                // Sous-titre
                                const subtitleText = document.createElement('div');
                                subtitleText.className = 'article-header-bar-subtitle';
                                subtitleText.textContent = guideItem.subtitleText;
                        
                                textWrapper.appendChild(articleTitle);
                                textWrapper.appendChild(subtitleText);
                        
                                // 3. Bouton/Icône d'expansion (chevron)
                                const expandKey = `guide-${items.indexOf(item)}-${guideIndex}`;
                                const expandBtn = document.createElement('span');
                                expandBtn.classList.add('jwf-jw-icons-all', 'article-header-bar-arrow');
                                expandBtn.setAttribute('data-expansion-button', 'true');
                                setExpandButtonState(expandBtn, !!dialogState.expandedStates[expandKey]);
                        
                                // Assemblage des textes et de l'icône de droite
                                textContainer.appendChild(textWrapper);
                                textContainer.appendChild(expandBtn);
                        
                                // Assemblage final de la ligne
                                header.appendChild(img);
                                header.appendChild(textContainer);
                        
                                // --- FIN DE LA STRUCTURE PROGRAMMATIQUE ---
                        
                                // Zone extensible cachée par défaut
                                const expandArea = document.createElement('div');
                                const guideExpanded = !!dialogState.expandedStates[expandKey];
                                expandArea.style.display = guideExpanded ? 'block' : 'none';

                                setupLinksListeners(expandArea, guideItem, guideItem);

                                if (guideExpanded) {
                                    expandArea.appendChild(tempArticleWrapper);
                                }

                                // Gestion globale des clics sur la ligne
                                header.addEventListener('click', (e) => {
                                    if (e.target.closest('[data-expansion-button]')) {
                                        e.stopPropagation(); // Évite de déclencher l'ouverture du document Flutter
                                        handleExpand(expandArea, tempArticleWrapper, expandBtn);
                                        dialogState.expandedStates[expandKey] = expandArea.style.display !== 'none';
                                        setExpandButtonState(expandBtn, dialogState.expandedStates[expandKey]);
                                    } else {
                                        window.webview_plus.callHandler('openMepsDocument', guideItem);
                                    }
                                });
                        
                                container.append(header, expandArea);
                            });
                        
                            dynamicContent.appendChild(container);
                        }
                        else if (key === 'notes') {
                            const noteData = {
                                noteGuid:   item.Guid,
                                title:      item.Title,
                                content:    item.Content,
                                tagsId:     item.TagsId,
                                colorIndex: item.ColorIndex,
                            };
                            const newNote = { 'noteData': noteData };
                            const noteElement = NoteUI.createCard(dynamicContent, newNote);
                            if (noteElement) {
                                noteElement.style.marginBottom = '16px';
                                if (items.indexOf(item) === items.length - 1) {
                                    noteElement.style.marginBottom = '0';
                                }
                                dynamicContent.appendChild(noteElement);
                            }
                        } 
                        else if (key === 'versions') {
                            const headerBar = document.createElement('div');
                            headerBar.className = 'article-header-bar';

                            const img = createPubCover(item);

                            const textContainer = document.createElement('div');
                            textContainer.style.cssText = 'flex-grow: 1;';
                            textContainer.style.display = 'flex';
                            textContainer.style.alignItems = 'center';
                            textContainer.style.justifyContent = 'space-between';

                            const pubTitle = document.createElement('div');
                            pubTitle.className = 'article-header-bar-title';
                            pubTitle.textContent = item.publicationTitle;

                            const subtitleText = document.createElement('div');
                            subtitleText.className = 'article-header-bar-subtitle';
                            subtitleText.textContent = item.subtitle;

                            const textWrapper = document.createElement('div');
                            textWrapper.style.cssText = 'min-width:0; overflow:hidden;';
                            textWrapper.appendChild(pubTitle);
                            textWrapper.appendChild(subtitleText);

                            const icon = document.createElement('span');
                            icon.classList.add('jwf-jw-icons-all', 'jwi-chevron-right', 'article-header-bar-arrow');
                            icon.style.marginInlineStart = 'auto';

                            textContainer.appendChild(textWrapper);
                            textContainer.appendChild(icon);

                            headerBar.appendChild(img);
                            headerBar.appendChild(textContainer);

                            headerBar.addEventListener('click', function () {
                                window.webview_plus?.callHandler('openMepsDocument', item);
                            });

                            const verseContainer = document.createElement('div');
                            verseContainer.id = 'verse-container';
                            verseContainer.classList.add('article-container-wrapper');

                            if(item.isVerseExisting) {
                                verseContainer.innerHTML = `<article class="article-dialog ${item.className}">${item.content}</article>`;

                                // Bible en langue des signes : vidéo (SVG) par défaut, avec bascule vers le texte du verset
                                if (item.isSignLanguage) {
                                    addSignLanguageSwitch(verseContainer, verseContainer.querySelector('article'), () => headerBar.click(), { mode: item.signLanguagePresentation, keySymbol: item.keySymbol });
                                }
                                verseContainer.style.cssText = `padding-top: 10px; padding-bottom: 16px;`;

                                wrapWordsWithSpan(verseContainer, true);
                                paragraphsDataDialog = fetchAllParagraphsOfTheArticle(verseContainer, true);
                                registerSelectionRoot(verseContainer, paragraphsDataDialog, item);

                                item.blockRanges.forEach(b => {
                                    const chapterNumber = b.Location?.ChapterNumber ?? null;
                        const bookNumber = b.Location?.BookNumber ?? null;
                                    const paragraphInfo = findVerseParagraph([...paragraphsDataDialog.values()], chapterNumber, (typeof bookNumber === 'undefined' ? null : bookNumber), b.Identifier);
                                    if (!paragraphInfo || !paragraphInfo.paragraphs?.length) return;
                                    addBlockRange(paragraphInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
                                });

                                liveNotes(item.notes).forEach(note => {
                                    const matchingBlockRange = item.blockRanges.find(h => h.UserMarkGuid === note.UserMarkGuid);
                                    const chapterNumber = note.Location?.ChapterNumber ?? null;
                        const bookNumber = note.Location?.BookNumber ?? null;
                                    const paragraphInfo = findVerseParagraph([...paragraphsDataDialog.values()], chapterNumber, (typeof bookNumber === 'undefined' ? null : bookNumber), note.BlockIdentifier);
                                        if (!paragraphInfo || !paragraphInfo.paragraphs?.length) return;
                                        addNoteWithGuid(verseContainer, paragraphInfo, matchingBlockRange?.UserMarkGuid ?? null, note.Guid, note.ColorIndex ?? 0, true);
                                });

                                const infoBible = {
                                    keySymbol: item.keySymbol,
                                    mepsLanguageId: item.mepsLanguageId,
                                    issueTagNumber: 0
                                };

                                setupLinksListeners(verseContainer, infoBible);
                            }
                            else {
                                verseContainer.innerHTML = `<article id="verse-dialog" class="article-dialog ${item.className}">${getVerseNotPresentText()}</article>`;
                                verseContainer.classList.add('dialog-padded');
                            }

                            dynamicContent.appendChild(headerBar);
                            dynamicContent.appendChild(verseContainer);

                            if (isLast && hasBibles) {
                                const customizeButton = document.createElement('button');
                                customizeButton.dataset.i18n = 'personalize';
                                customizeButton.textContent = t('personalize', 'Personnaliser');
                                customizeButton.className = 'customize-btn';

                                customizeButton.addEventListener('click', async () => {
                                    const hasChanges = await window.webview_plus.callHandler('openCustomizeVersesDialog');
                                    if (hasChanges === true) {
                                        const freshInfo = await window.webview_plus.callHandler('fetchVerseInfo', { id: pid });
                                        if (freshInfo) {
                                            showVerseInfoDialog(article, freshInfo, href, pid, true);
                                        }
                                    }
                                });

                                dynamicContent.appendChild(customizeButton);
                            }
                        } 
                        else if (key === 'footnotes') {
                            if (item.type === 'footnote') {
                                const letter = getFootnoteLetter(items.indexOf(item) + 1);
                            
                                // 1. Création du conteneur principal (div)
                                const footnoteDiv = document.createElement('div');
                                footnoteDiv.id = `footnote${item.footnoteIndex}`;
                                footnoteDiv.dataset.fnid = item.footnoteIndex;
                                footnoteDiv.className = 'article-container-wrapper';
                                footnoteDiv.style.cssText = 'display: flex; align-items: center; justify-content: space-between; width: 100%; padding: 10px 10px 10px 0; user-select: none; cursor: pointer;';

                                // 2. Création du span interne
                                const container = document.createElement('div');
                                container.className = 'article-dialog';
                                container.style.cssText = `user-select: none !important;`;

                                // 3. Création du lien de retour (a)
                                const anchor = document.createElement('span');
                                anchor.href = `#footnotesource${item.footnoteIndex}`;
                                anchor.className = 'fn-symbol';
                                anchor.textContent = letter;
                                anchor.style.fontSize = '1em';
                            
                                // 4. Assemblage des éléments
                                container.appendChild(anchor);
                                
                                // On injecte le contenu de la note. Si item.content contient du HTML, 
                                // insertAdjacentHTML permet de l'ajouter proprement sans casser l'élément 'anchor' déjà lié.
                                container.insertAdjacentHTML('beforeend', ` ${item.content}`);
                            
                                footnoteDiv.appendChild(container);
                            
                                // 5. Ajout direct et performant dans le DOM
                                dynamicContent.appendChild(footnoteDiv);
                            }
                            else if (item.type === 'verse-references') {
                                // 1. Génération du HTML interne traité (qui sera stocké dans l'attribut data-content-html)
                                const tempVersesWrapper = document.createElement('div');
                                tempVersesWrapper.style.padding = '0';
                            
                                item.verses.forEach(verse => {
                                    // En-tête riche du verset
                                    const richHeader = document.createElement('div');
                                    richHeader.className = 'article-header-bar';
                            
                                    // Utilisation de ta fonction de couverture avec fallback
                                    const img = createPubCover(item);
                            
                                    const textContainer = document.createElement('div');
                                    textContainer.style.cssText = 'flex-grow: 1;';
                                    textContainer.style.display = 'flex';
                                    textContainer.style.alignItems = 'center';
                                    textContainer.style.justifyContent = 'space-between';
                            
                                    const verseTitle = document.createElement('div');
                                    verseTitle.className = 'article-header-bar-title';
                                    verseTitle.textContent = verse.bibleVerseDisplay;
                            
                                    const languageText = document.createElement('div');
                                    languageText.className = 'article-header-bar-subtitle';
                                    languageText.textContent = item.subtitle;

                                    const textWrapper = document.createElement('div');
                                    textWrapper.style.cssText = 'min-width:0; overflow:hidden;';
                                    textWrapper.appendChild(verseTitle);
                                    textWrapper.appendChild(languageText);

                                    const icon = document.createElement('span');
                                    icon.classList.add('jwf-jw-icons-all', 'jwi-chevron-right', 'article-header-bar-arrow');
                                    icon.style.marginInlineStart = 'auto';

                                    textContainer.appendChild(textWrapper);
                                    textContainer.appendChild(icon);

                                    richHeader.appendChild(img);
                                    richHeader.appendChild(textContainer);
                            
                                    // Conteneur du contenu de l'article
                                    const articleWrapper = document.createElement('div');
                                    articleWrapper.className = 'article-container-wrapper';
                                    articleWrapper.style.cssText = `padding-top: 10px; padding-bottom: 16px;`;
                            
                                    const articleEl = document.createElement('article');
                                    articleEl.className = `article-dialog ${item.className || ''}`;
                                    articleEl.innerHTML = verse.content || 'Contenu non disponible'; // Considéré comme du HTML brut fourni
                            
                                    articleWrapper.appendChild(articleEl);

                                    wrapWordsWithSpan(articleWrapper, true);
                                    const pData = fetchAllParagraphsOfTheArticle(articleWrapper, true);

                                    // Surlignage actif aussi sur les versets en références (comme dans les autres onglets).
                                    // Livre / chapitre : relus sur les versets affichés si Flutter ne les donne pas.
                                    const firstVerseP = [...pData.values()].find(p => p.isVerse && p.bookId != null && p.chapterId != null);
                                    paragraphsDataDialog = pData;
                                    registerSelectionRoot(articleWrapper, pData, {
                                        keySymbol: verse.keySymbol ?? item.keySymbol,
                                        mepsLanguageId: verse.mepsLanguageId ?? item.mepsLanguageId,
                                        bookNumber: verse.bookNumber ?? firstVerseP?.bookId ?? null,
                                        chapterNumber: verse.chapterNumber ?? firstVerseP?.chapterId ?? null
                                    });

                                    verse.blockRanges.forEach(b => {
                                        const chapterNumber = b.Location?.ChapterNumber ?? null;
                        const bookNumber = b.Location?.BookNumber ?? null;

                                        const paragraphInfo = findVerseParagraph([...pData.values()], chapterNumber, bookNumber, b.Identifier);

                                        if (!paragraphInfo || !paragraphInfo.paragraphs?.length) {
                                            return;
                                        }
                                        addBlockRange(paragraphInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
                                    });

                                    liveNotes(verse.notes).forEach(note => {
                                        const matchingBlockRange = verse.blockRanges.find(
                                            b => b.UserMarkGuid === note.UserMarkGuid
                                        );
                
                                        const chapterNumber = note.Location?.ChapterNumber ?? null;
                        const bookNumber = note.Location?.BookNumber ?? null;
                
                                        const paragraphInfo = findVerseParagraph([...pData.values()], chapterNumber, bookNumber, note.BlockIdentifier);
                
                                        if (!paragraphInfo || !paragraphInfo.paragraphs?.length) {
                                            return;
                                        }
                
                                        addNoteWithGuid(
                                            articleWrapper,
                                            paragraphInfo,
                                            matchingBlockRange?.UserMarkGuid ?? null,
                                            note.Guid,
                                            note.ColorIndex ?? 0,
                                            true
                                        );
                                    });

                                    const infoBible = {
                                        keySymbol: item.keySymbol,
                                        mepsLanguageId: item.mepsLanguageId,
                                        issueTagNumber: 0
                                    };

                                    setupLinksListeners(articleWrapper, infoBible);
                
                                    richHeader.addEventListener('click', function() {
                                        window.webview_plus?.callHandler('openMepsDocument', item, verse);
                                    });
                            
                                    // Ajout au wrapper traité
                                    tempVersesWrapper.append(richHeader, articleWrapper);
                                });
                            
                                // 2. Construction de la ligne principale visible (XRef Container)
                                const header = document.createElement('div');
                                header.className = 'article-container-wrapper';
                                header.style.cssText = 'display: flex; align-items: center; justify-content: space-between; width: 100%; padding: 10px 10px 10px 0; user-select: none; cursor: pointer;'; // Ajout de cursor: pointer pour indiquer que c'est cliquable
                            
                                const container = document.createElement('div');
                                container.className = 'article-dialog';
                                container.style.cssText = `user-select: none !important;`;
                                
                                const marginalAnchor = document.createElement('a');
                                marginalAnchor.className = 'm';
                                marginalAnchor.textContent = item.marginalSymbol || '';
                                marginalAnchor.style.fontSize = '0.95em';
                            
                                container.appendChild(marginalAnchor);
                                
                                container.insertAdjacentHTML('beforeend', ` ${item.verses.map(v => v.bookDisplay).join('; ')}`);
                            
                                // Bouton d'expansion (Chevron)
                                const expandKey = `footnotes-${item.footnoteIndex ?? items.indexOf(item)}`;
                                const expandBtn = document.createElement('span');
                                expandBtn.classList.add('jwf-jw-icons-all', 'article-header-bar-arrow');
                                expandBtn.setAttribute('data-expansion-button', 'true');
                                setExpandButtonState(expandBtn, !!dialogState.expandedStates[expandKey]);

                                header.appendChild(container);
                                header.appendChild(expandBtn);
                            
                                // 3. Zone d'expansion cachée
                                const expandArea = document.createElement('div');
                                const footnoteExpanded = !!dialogState.expandedStates[expandKey];
                                expandArea.style.display = footnoteExpanded ? 'block' : 'none';
                                if (footnoteExpanded) {
                                    expandArea.appendChild(tempVersesWrapper);
                                }

                                header.addEventListener('click', (e) => {
                                    e.stopPropagation(); // Évite de déclencher l'ouverture du document Flutter
                                    handleExpand(expandArea, tempVersesWrapper, expandBtn);
                                    dialogState.expandedStates[expandKey] = expandArea.style.display !== 'none';
                                    setExpandButtonState(expandBtn, dialogState.expandedStates[expandKey]);
                                });
                                
                                dynamicContent.append(header, expandArea);
                            } 
                            else {
                                // Conversion du bloc Else (fallback article) en élément programmable
                                const articleFallback = document.createElement('article');
                                articleFallback.id = 'verse-info-dialog';
                                articleFallback.className = item.className || '';
                                articleFallback.innerHTML = item.content || '';
                                
                                dynamicContent.appendChild(articleFallback);
                            }
                        }
                    });
                } 
                else {
                    const emptyMessage = tabsDefinition.find(t => t.key === key)?.label || "Contenu";
                    const emptyDiv = document.createElement('div');
                    emptyDiv.textContent = t('noContent', 'Aucun contenu disponible.');
                    emptyDiv.style.cssText = `padding: 15px; font-style: italic; opacity: 0.7;`;
                    dynamicContent.appendChild(emptyDiv);
                }
            }

            updateTabContent();
        }
    };
}

function handleExpand(expandArea, contentHtml, expandBtn) {
    const isHidden = expandArea.style.display === 'none';

    if (isHidden) {
        expandArea.innerHTML = ''; // On nettoie d'abord
        expandArea.appendChild(contentHtml); // On injecte le VRAI nœud DOM (les listeners restent !)
        
        expandArea.style.display = 'block';
        repositionAllNotes(expandArea);
        if (expandBtn) {
            expandBtn.classList.remove('jwi-chevron-left', 'jwi-chevron-right');
            expandBtn.classList.add('jwi-chevron-down');
        }
    } 
    else {
        expandArea.style.display = 'none';
        // optionnel : retirer contentHtml et le stocker ailleurs si tu en as encore besoin
        expandArea.innerHTML = ''; 
        if (expandBtn) {
            expandBtn.classList.remove('jwi-chevron-down', 'jwi-chevron-left');
            expandBtn.classList.add('jwi-chevron-right');
        }
    }
}

// Bouton « Traduire » sous un extrait : au clic, rond de chargement puis traduction affichée EN DESSOUS
// de l'original (l'original n'est jamais retardé par la traduction).
function createTranslateSection(item) {
    const section = document.createElement('div');
    section.className = 'dialog-translate-section';

    const button = document.createElement('button');
    button.type = 'button';
    button.className = 'dialog-translate-btn';
    button.textContent = t('translate', 'Traduire');
    section.appendChild(button);

    let busy = false;
    button.addEventListener('click', async () => {
        if (busy) return;
        busy = true;

        section.innerHTML = '';
        const loader = createDialogLoader(true);
        section.appendChild(loader);

        let translated = '';
        try {
            const res = await window.webview_plus.callHandler('translateExtract', {
                html: item.originalHtml,
                sourceLang: item.sourceLang,
                targetLang: item.targetLang
            });
            translated = res?.translatedText || '';
        } catch (e) {
            console.error('translateExtract error:', e);
        }

        section.innerHTML = '';
        busy = false;

        if (!translated) {
            const err = document.createElement('p');
            err.className = 'dialog-translate-error';
            err.textContent = t('translationFailed', 'La traduction a échoué.');
            section.appendChild(err);
            section.appendChild(button);
            return;
        }

        const label = document.createElement('div');
        label.className = 'dialog-translate-label';
        label.textContent = item.translationLabel || '';

        const wrapper = document.createElement('div');
        wrapper.className = 'article-container-wrapper';
        const art = document.createElement('article');
        art.className = `article-dialog ${item.className}`;
        // pas de data-pid (évite tout conflit avec les paragraphes de l'original) ni d'images
        art.innerHTML = `<div class="extract-publication">${translated.replace(/\sdata-pid="[^"]*"/g, '')}</div>`;
        art.querySelectorAll('img').forEach(img => img.remove());
        wrapper.appendChild(art);
        adjustArticle(wrapper, '');

        section.appendChild(label);
        section.appendChild(wrapper);
        section.style.textAlign = 'start';
        section.style.padding = '0';
    });

    return section;
}

function showExtractPublicationDialog(article, dialogData, href, linkRect, isNewWindow, infoPublication = null) {
    showDialog(buildExtractPublicationDialogOptions(article, dialogData, href, linkRect, isNewWindow, infoPublication));
}

// Construit les options du dialogue (aussi utilisé pour le rafraîchissement des userdata)
// Dialogue « PDF » : chaque page du PDF (image PNG rendue par Dart, data URL) affichée en pleine largeur, défilable.
// En-tête noir comme les extraits de publication, avec l'icône jwi-document-pdf.
//   dialogData = { title, pages: [dataUrl...], pageCount }
function buildPdfDialogOptions(article, dialogData, href, linkRect, isNewWindow, linkTitle = '') {
    return {
        // Même titre de fenêtre que les extraits de publication
        title: t('extractedContent'),
        titleKey: 'extractedContent',
        type: 'publication',
        article: article,
        isNewWindow: isNewWindow,
        href: href,
        linkRect: linkRect,
        contentRenderer: (contentContainer) => {
            // En-tête noir identique à celui des extraits : miniature (1re page), titre, sous-titre, chevron.
            // Un clic ouvre le PDF en grand dans la page PDF (Dart : handler openPdfDocument).
            const headerBar = document.createElement('div');
            headerBar.className = 'article-header-bar';
            headerBar.style.cursor = 'pointer';

            // Petit carré : icône PDF (pas de miniature), comme les couvertures « icon: » des extraits
            const cover = createPubCover({ imageUrl: 'icon:document-pdf' });

            const textContainer = document.createElement('div');
            textContainer.style.cssText = 'flex-grow: 1; display: flex; align-items: center; justify-content: space-between; min-width: 0;';

            const titleText = document.createElement('div');
            titleText.className = 'article-header-bar-title';
            titleText.textContent = dialogData.title || linkTitle;

            const subtitleText = document.createElement('div');
            subtitleText.className = 'article-header-bar-subtitle';
            subtitleText.textContent = linkTitle;

            const textWrapper = document.createElement('div');
            textWrapper.style.minWidth = '0';
            textWrapper.appendChild(titleText);
            textWrapper.appendChild(subtitleText);

            const icon = document.createElement('span');
            icon.classList.add('jwf-jw-icons-all', 'jwi-chevron-right', 'article-header-bar-arrow');

            textContainer.appendChild(textWrapper);
            textContainer.appendChild(icon);

            headerBar.addEventListener('click', () => {
                window.webview_plus.callHandler('openPdfDocument', href);
            });

            headerBar.appendChild(cover);
            headerBar.appendChild(textContainer);
            contentContainer.appendChild(headerBar);

            const wrapper = document.createElement('div');
            wrapper.className = 'pdf-dialog-pages';
            wrapper.style.cssText = 'display:flex; flex-direction:column; gap:8px; padding:8px; box-sizing:border-box; background:#fff;';

            dialogData.pages.forEach((src, index) => {
                const img = document.createElement('img');
                img.src = src;
                img.alt = `${index + 1} / ${dialogData.pageCount ?? dialogData.pages.length}`;
                img.loading = 'lazy';
                img.draggable = false;
                img.style.cssText = 'display:block; width:100%; height:auto; box-shadow:0 0 4px rgba(0,0,0,0.35); -webkit-user-drag: none;';
                wrapper.appendChild(img);
            });

            contentContainer.appendChild(wrapper);
        }
    };
}

function buildExtractPublicationDialogOptions(article, dialogData, href, linkRect, isNewWindow, infoPublication = null) {
    return {
        signature: dialogSignature(dialogData),
        refreshOptions: async () => {
            const fresh = await window.webview_plus.callHandler('fetchExtractPublication', href, infoPublication, true);
            return fresh ? buildExtractPublicationDialogOptions(article, fresh, href, linkRect, false, infoPublication) : null;
        },
        title: t('extractedContent'),
        titleKey: 'extractedContent',
        type: 'publication',
        article: article,
        isNewWindow: isNewWindow,
        href: href,
        linkRect: linkRect,
        contentRenderer: (contentContainer) => {
            dialogData.extractsPublications.forEach((item, index) => {
                const headerBar = document.createElement('div');
                headerBar.className = 'article-header-bar';

                const img = createPubCover(item);

                // Conteneur des textes
                const textContainer = document.createElement('div');
                textContainer.style.cssText = 'flex-grow: 1;';
                textContainer.style.display = 'flex';
                textContainer.style.alignItems = 'center';
                textContainer.style.justifyContent = 'space-between';
                
                // Titre de la publication
                const titleText = document.createElement('div');
                titleText.className = 'article-header-bar-title';
                titleText.textContent = item.titleText;

                const subtitleText = document.createElement('div');
                subtitleText.className = 'article-header-bar-subtitle';
                subtitleText.textContent = item.subtitleText;

                const textWrapper = document.createElement('div');
                textWrapper.style.cssText = 'min-width:0; overflow:hidden;'; // ellipsis dans flex
                textWrapper.appendChild(titleText);
                textWrapper.appendChild(subtitleText);

                const icon = document.createElement('span');
                icon.classList.add('jwf-jw-icons-all', 'jwi-chevron-right', 'article-header-bar-arrow');

                textContainer.appendChild(textWrapper);
                const rightGroup = document.createElement('div');
                rightGroup.style.cssText = 'display:flex; align-items:center; flex-shrink:0; margin-inline-start:auto;';
                rightGroup.appendChild(icon);
                textContainer.appendChild(rightGroup);
                attachDialogAudioButton(rightGroup, icon, item);
                
                headerBar.addEventListener('click', function() {
                    window.webview_plus.callHandler('openMepsDocument', item);
                });

                headerBar.appendChild(img);
                headerBar.appendChild(textContainer);

                const articleWrapper = document.createElement('div');
                articleWrapper.id = 'publication-dialog';
                articleWrapper.classList.add('article-container-wrapper');
                articleWrapper.innerHTML = `<article class="article-dialog ${item.className}">${item.content}</article>`;
                prepareExtractArticle(articleWrapper, item.publicationPath);
                wrapWordsWithSpan(articleWrapper, false);

                paragraphsDataDialog = fetchAllParagraphsOfTheArticle(articleWrapper);
                registerSelectionRoot(articleWrapper, paragraphsDataDialog, item);

                item.blockRanges.forEach(b => {
                    if ((item.startParagraphId == null || b.Identifier >= item.startParagraphId) && (item.endParagraphId == null || b.Identifier <= item.endParagraphId)) {
                        paragraphInfo = paragraphsDataDialog.get(b.Identifier);
                        addBlockRange(
                            paragraphInfo,
                            b.StartToken,
                            b.EndToken,
                            b.UserMarkGuid,
                            b.StyleIndex,
                            b.ColorIndex
                        );
                    }
                });

                liveNotes(item.notes).forEach(note => {
                    const matchingBlockRange = item.blockRanges.find(b => b.UserMarkGuid === note.UserMarkGuid);
                    const paragraphInfo = paragraphsDataDialog.get(note.BlockIdentifier)

                    addNoteWithGuid(
                        articleWrapper,
                        paragraphInfo,
                        matchingBlockRange?.UserMarkGuid || null,
                        note.Guid,
                        note.ColorIndex ?? 0,
                        false
                    );
                });

                setupLinksListeners(articleWrapper, item);

                contentContainer.appendChild(headerBar);

                contentContainer.appendChild(articleWrapper);

                // Extrait d'une publication en langue des signes : SVG « vidéo » / texte, selon le mode enregistré.
                // La vidéo de l'extrait est lue depuis la publication ouverte (Extract / ExtractMultimedia /
                // ExtractVideoMarker) : pas de téléchargement de la publication de l'extrait.
                if (item.isSignLanguage) {
                    addSignLanguageSwitch(contentContainer, articleWrapper, () => {
                        // Extrait WOL (publication lue en ligne) : vidéo + marqueurs récupérés via vidlink
                        if (item.signLanguageVideos && item.signLanguageVideos.length) {
                            window.webview_plus.callHandler('openWolSignLanguageExtract', {
                                ...item.signLanguageVideos[0],
                                title: item.titleText,
                                subtitle: item.subtitleText,
                            });
                            return;
                        }
                        window.webview_plus.callHandler('openSignLanguageExtract', {
                            extractId: item.extractId,
                            sourceKeySymbol: item.sourceKeySymbol,
                            sourceIssueTagNumber: item.sourceIssueTagNumber,
                            sourceMepsLanguageId: item.sourceMepsLanguageId,
                        });
                    }, { mode: item.signLanguagePresentation, keySymbol: item.sourceKeySymbol });
                }

                // Texte dans une autre langue : original affiché d'abord, traduction à la demande
                if (item.canTranslate) {
                    contentContainer.appendChild(createTranslateSection(item));
                }

                if(!item.showImage) {
                    const images = articleWrapper.querySelectorAll('img');
                    let hasError = false;
        
                    images.forEach(img => {
                        img.onerror = () => {
                            img.remove();
                            hasError = true;
                        };
                    });
                }
                else {
                    const images = articleWrapper.querySelectorAll('img');
                    images.forEach(img => {
                        // user-select: none; pour empêcher le zoom sur les images
                        img.style.cssText = `
                            user-select: none;
                            ${img.style.cssText}
                        `;
                    });
                }

                // Séparateur entre les éléments (sauf le dernier)
                if (index < dialogData.extractsPublications.length - 1) {
                    const separator = document.createElement('div');
                    separator.className = 'publication-extract-separator';
                    contentContainer.appendChild(separator);
                }
            });

            // Premier calcul au cas où il n'y a pas d'erreur
            clearTimeout(window.repositionTimer);
            window.repositionTimer = setTimeout(() => {
                repositionAllNotes(contentContainer);
            }, 50); 
        }
    };
}

function showVerseCommentaryDialog(article, dialogData, href, linkRect, isNewWindow) {
    showDialog(buildVerseCommentaryDialogOptions(article, dialogData, href, linkRect, isNewWindow));
}

// Construit les options du dialogue (aussi utilisé pour le rafraîchissement des userdata)
function buildVerseCommentaryDialogOptions(article, dialogData, href, linkRect, isNewWindow) {
    return {
        signature: dialogSignature(dialogData),
        refreshOptions: async () => {
            const fresh = await window.webview_plus.callHandler('fetchCommentaries', href);
            return fresh ? buildVerseCommentaryDialogOptions(article, fresh, href, linkRect, false) : null;
        },
        title: t('commentary'),
        titleKey: 'commentary',
        type: 'commentary',
        article: article,
        isNewWindow: isNewWindow,
        href: href,
        linkRect: linkRect,
        contentRenderer: (contentContainer) => {
            const headerBar = document.createElement('div');
            headerBar.className = 'article-header-bar';

            const img = createPubCover(dialogData);

            const textContainer = document.createElement('div');
            textContainer.style.cssText = 'flex-grow: 1;';
            textContainer.style.display = 'flex';
            textContainer.style.alignItems = 'center';
            textContainer.style.justifyContent = 'space-between';

            const verseTitleDisplay = document.createElement('div');
            verseTitleDisplay.className = 'article-header-bar-title';
            verseTitleDisplay.textContent = dialogData.verseTitleDiaplay;

            const bibleTitle = document.createElement('div');
            bibleTitle.className = 'article-header-bar-subtitle';
            bibleTitle.textContent = dialogData.bibleTitle;

            const textWrapper = document.createElement('div');
            textWrapper.style.cssText = 'min-width:0; overflow:hidden;';
            textWrapper.appendChild(verseTitleDisplay);
            textWrapper.appendChild(bibleTitle);

            const icon = document.createElement('span');
            icon.classList.add('jwf-jw-icons-all', 'jwi-chevron-right', 'article-header-bar-arrow');
            icon.style.marginInlineStart = 'auto';

            textContainer.appendChild(textWrapper);
            textContainer.appendChild(icon);

            headerBar.addEventListener('click', function() {
                window.webview_plus?.callHandler('openMepsDocument', dialogData);
            });

            headerBar.appendChild(img);
            headerBar.appendChild(textContainer);

            const verseContainer = document.createElement('div');
            verseContainer.id = 'commentary-dialog';
            verseContainer.classList.add('article-container-wrapper');
            verseContainer.innerHTML = `<article class="article-dialog ${dialogData.verseClassName}">${dialogData.verseContent}</article>`;
            verseContainer.style.cssText = `padding-top: 10px; padding-bottom: 16px;`;

            wrapWordsWithSpan(verseContainer, true);

            paragraphsDataDialog = fetchAllParagraphsOfTheArticle(verseContainer, true);
            registerSelectionRoot(verseContainer, paragraphsDataDialog, dialogData);

            dialogData.blockRanges.forEach(b => {
                const chapterNumber = b.Location?.ChapterNumber ?? null;
                        const bookNumber = b.Location?.BookNumber ?? null;

                const paragraphInfo = findVerseParagraph([...paragraphsDataDialog.values()], chapterNumber, (typeof bookNumber === 'undefined' ? null : bookNumber), b.Identifier);

                if (!paragraphInfo || !paragraphInfo.paragraphs?.length) {
                    return;
                }
                addBlockRange(paragraphInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
            });

            liveNotes(dialogData.notes).forEach(note => {
                const matchingBlockRange = dialogData.blockRanges.find(
                    b => b.UserMarkGuid === note.UserMarkGuid
                );

                const chapterNumber = note.Location?.ChapterNumber ?? null;
                        const bookNumber = note.Location?.BookNumber ?? null;

                const paragraphInfo = findVerseParagraph([...paragraphsDataDialog.values()], chapterNumber, (typeof bookNumber === 'undefined' ? null : bookNumber), note.BlockIdentifier);

                if (!paragraphInfo || !paragraphInfo.paragraphs?.length) {
                    return;
                }

                addNoteWithGuid(
                    verseContainer,
                    paragraphInfo,
                    matchingBlockRange?.UserMarkGuid ?? null,
                    note.Guid,
                    note.ColorIndex ?? 0,
                    true
                );
            });


            contentContainer.appendChild(headerBar);
            contentContainer.appendChild(verseContainer);

            dialogData.commentaries.forEach((item) => {
                const commentaryContainerWrapper = document.createElement('div');
                commentaryContainerWrapper.id = 'commentary-dialog';
                commentaryContainerWrapper.dataset.studyNote = '1'; // toucher une note d'étude n'ouvre plus le document
                commentaryContainerWrapper.classList.add('article-container-wrapper');
                commentaryContainerWrapper.innerHTML = `<article class="article-dialog ${item.className}">${item.content}</article>`;
                commentaryContainerWrapper.style.cssText = `padding-bottom: 16px;`;

                commentaryContainerWrapper.dataset.studyKey = studyNoteKeyOf(item, commentaryContainerWrapper);
                wrapWordsWithSpan(commentaryContainerWrapper, false);

                paragraphsDataDialog = fetchAllParagraphsOfTheArticle(commentaryContainerWrapper);
                registerSelectionRoot(commentaryContainerWrapper, paragraphsDataDialog, item);

                item.blockRanges.forEach(b => {
                    if ((item.startParagraphId == null || b.Identifier >= item.startParagraphId) && (item.endParagraphId == null || b.Identifier <= item.endParagraphId)) {
                        paragraphInfo = paragraphsDataDialog.get(b.Identifier);
                        addBlockRange(
                            paragraphInfo,
                            b.StartToken,
                            b.EndToken,
                            b.UserMarkGuid,
                            b.StyleIndex,
                            b.ColorIndex
                        );
                    }
                });

                liveNotes(item.notes).forEach(note => {
                    const matchingBlockRange = item.blockRanges.find(b => b.UserMarkGuid === note.UserMarkGuid);
                    const paragraphInfo = paragraphsDataDialog.get(note.BlockIdentifier)

                    addNoteWithGuid(
                        commentaryContainerWrapper,
                        paragraphInfo,
                        matchingBlockRange?.UserMarkGuid || null,
                        note.Guid,
                        note.ColorIndex ?? 0,
                        false
                    );
                });

                setupLinksListeners(commentaryContainerWrapper, dialogData, item);

                contentContainer.appendChild(commentaryContainerWrapper);
            });
            repositionAllNotes(contentContainer);
        }
    };
}

function showFootNoteDialog(article, footnote, href, linkRect, isNewWindow, fnid = null) {
    showDialog(buildFootNoteDialogOptions(article, footnote, href, linkRect, isNewWindow, fnid));
}

// Construit les options du dialogue (aussi utilisé pour le rafraîchissement des userdata)
// Accepte une note de bas de page « normalisée » ({content, className, blockRanges, notes}, cas hors ligne)
// OU la réponse brute de WOL ({items: [{content, articleClasses}], title}) : sans `blockRanges` / `notes`
// le `forEach` du rendu plantait et le dialogue restait vide.
function normalizeFootnoteData(fn) {
    fn = fn || {};
    const items = Array.isArray(fn.items) ? fn.items : [];
    let content = fn.content ?? items.map(i => i?.content ?? '').join('');

    // Même forme que hors ligne : sans l'enveloppe .groupFootnote, et `fcc` sur .fn-ref
    // -> <div id="footnote24" data-fnid="24" class="fcc fn-ref"><p ...>...</p></div>
    if (content) {
        const tpl = document.createElement('template');
        tpl.innerHTML = content;
        tpl.content.querySelectorAll('.groupFootnote').forEach(g => g.replaceWith(...g.childNodes));
        tpl.content.querySelectorAll('.fn-ref').forEach(e => e.classList.add('fcc'));
        content = tpl.innerHTML.trim();
    }

    // Classes de l'article : « document pub-nwtsty docId-... docClass-13 jwac showRuby ml-F ms-ROMAN dir-ltr dialog-reading dialog-sidebar »
    const drop = new Set([
        'html5', 'pub-', 'bible', 'bibleBook',
        'layout-reading', 'layout-sidebar'
    ]);
    const classes = [];
    String(fn.className ?? items[0]?.articleClasses ?? '').split(/\s+/).forEach(c => {
        if (c && !drop.has(c) && !c.startsWith('docClass-') && !classes.includes(c)) classes.push(c);
    });
    const iJwac = classes.indexOf('jwac');
    classes.splice(iJwac < 0 ? classes.length : iJwac, 0, 'docClass-13');
    ['dialog-reading', 'dialog-sidebar'].forEach(c => { if (!classes.includes(c)) classes.push(c); });

    return {
        ...fn,
        content,
        className: classes.join(' '),
        blockRanges: Array.isArray(fn.blockRanges) ? fn.blockRanges : [],
        notes: Array.isArray(fn.notes) ? fn.notes : []
    };
}

function buildFootNoteDialogOptions(article, footnote, href, linkRect, isNewWindow, fnid = null) {
    footnote = normalizeFootnoteData(footnote);
    return {
        signature: dialogSignature(footnote),
        refreshOptions: async () => {
            if (fnid === null || fnid === undefined) return null;
            const fresh = await window.webview_plus.callHandler('fetchFootnote', fnid);
            return fresh ? buildFootNoteDialogOptions(article, fresh, href, linkRect, false, fnid) : null;
        },
        title: t('footnotes'),
        titleKey: 'footnotes',
        type: 'footnote',
        article: article,
        isNewWindow: isNewWindow,
        href: href,
        linkRect: linkRect,
        contentRenderer: (contentContainer) => {
            const footnoteContainerWrapper = document.createElement('div');
            footnoteContainerWrapper.id = 'footnote-dialog';
            footnoteContainerWrapper.classList.add('article-container-wrapper');
            footnoteContainerWrapper.innerHTML = `<article class="article-dialog ${footnote.className}">${footnote.content}</article>`;

            wrapWordsWithSpan(footnoteContainerWrapper, false);

            paragraphsDataDialog = fetchAllParagraphsOfTheArticle(footnoteContainerWrapper, false);
            registerSelectionRoot(footnoteContainerWrapper, paragraphsDataDialog, footnote, { tokenOffset: FOOTNOTE_TOKEN_OFFSET });

            footnote.blockRanges.forEach(b => {

                const paragraphInfo = [...paragraphsDataDialog.values()].find(p => p.id === b.Identifier);

                if (!paragraphInfo || !paragraphInfo.paragraphs?.length) {
                    return;
                }
                addBlockRange(paragraphInfo, b.StartToken - FOOTNOTE_TOKEN_OFFSET, b.EndToken - FOOTNOTE_TOKEN_OFFSET, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
            });

            liveNotes(footnote.notes).forEach(note => {
                const matchingBlockRange = footnote.blockRanges.find(b => b.UserMarkGuid === note.UserMarkGuid);
                const paragraphInfo = paragraphsDataDialog.get(note.BlockIdentifier)

                addNoteWithGuid(
                    footnoteContainerWrapper,
                    paragraphInfo,
                    matchingBlockRange?.UserMarkGuid || null,
                    note.Guid,
                    note.ColorIndex ?? 0,
                    false
                );
            });

            setupLinksListeners(footnoteContainerWrapper);

            contentContainer.appendChild(footnoteContainerWrapper);
        }
    };
}

function getAllBlockRanges(guid) {
    if (!guid) {
        return pageCenter.querySelectorAll(`[${blockRangeAttr}]`);
    }
    return pageCenter.querySelectorAll(`[${blockRangeAttr}="${guid}"]`);
}

function removeBlockRange(guid) {
    removeBlockRangeByGuid(guid);
    closeToolbar();
}

function getAllSelectedTargets(allowedSelector = null) {
    if(isDesktop) {
        const selection = window.getSelection();
        if (!selection.rangeCount || selection.isCollapsed) return [];

        const range = selection.getRangeAt(0);
        const selectedElements = [];

        let ancestorContainer = range.commonAncestorContainer;
        if (ancestorContainer.nodeType === Node.TEXT_NODE) {
            ancestorContainer = ancestorContainer.parentElement;
        }

        // Si l'ancestor lui-même correspond au sélecteur
        if (allowedSelector && ancestorContainer.matches?.(allowedSelector)) {
            return [ancestorContainer];
        }

        if (!allowedSelector) {
            return [ancestorContainer];
        }

        // Récupérer tous les éléments correspondants dans l'ancestor
        const candidates = ancestorContainer.querySelectorAll(allowedSelector);

        // Filtrer ceux qui intersectent avec la sélection
        for (const node of candidates) {
            // Vérifier si le range intersecte le node
            if (range.intersectsNode(node)) {
                selectedElements.push(node);
            }
        }

        // Espaces entre les mots sélectionnés : créés à la demande (texte copié + couleur continue)
        return allowedSelector.includes('.escape') ? withGaps(selectedElements.filter(n => !n.classList.contains('escape'))) : selectedElements;
    }
    else {
        // 1. Définir la base : on cherche ce qui est sélectionné
        const baseSelector = '.selected';
        
        // 2. Si aucun filtre n'est fourni, on renvoie tout ce qui est .selected
        if (!allowedSelector) {
            return Array.from(document.querySelectorAll(baseSelector));
        }
    
        // 3. Si on a un allowedSelector (ex: ".word, .punctuation"), 
        // on transforme la chaîne pour que chaque item exige aussi ".selected"
        // Résultat voulu : ".word.selected, .punctuation.selected, .escape.selected"
        const combinedSelector = allowedSelector
            .split(',')
            .map(part => `${part.trim()}${baseSelector}`)
            .join(', ');
    
        return Array.from(document.querySelectorAll(combinedSelector));
    }
}

// Enregistre une note créée dans la liste locale (sans doublon : l'ancien test comparait `n.guid` à `note.Guid`,
// donc ne trouvait jamais rien et empilait des doublons dans le dashboard).
function registerNote(note) {
    if (!note || !note.Guid) return;
    if (!Array.isArray(notes)) notes = [];
    removedNoteGuids.delete(note.Guid);
    if (!notes.some(n => n.Guid === note.Guid)) notes.push(note);
    _lastLocalNoteMutation = Date.now();
}

async function addNoteToDocument(note, isBible) {
    registerNote(note);
    recordNoteAdded(note.Guid);

    const paragraphInfo = Array.from(paragraphsData.values())[0];
    addNoteWithGuid(pageCenter, paragraphInfo, null, note.Guid, 0, isBible);

    closeToolbar();
    removeAllSelected();

    // Le bouton « Ajouter une note » est dans l'app bar Flutter : la WebView n'a plus le focus natif,
    // sans quoi textarea.focus() reste sans effet (pas de curseur, pas de clavier).
    const giveNativeFocusToWebView = () => {
        try { window.webview_plus?.callHandler('requestWebViewFocus'); } catch (e) { /* ignoré */ }
    };
    giveNativeFocusToWebView();

    // 1. construit / met à jour le dialog de base (attend la fin du rendu)
    await updateNotesInBaseDialog(true);
    giveNativeFocusToWebView();   // le menu / la barre Flutter a pu reprendre le focus pendant le rendu
    // 2. défile jusqu'à la note, la met en évidence et place le curseur dans « content »
    await revealNoteInBaseDialog(note.Guid, { focus: true });
    // Windows : le focus natif est repris par Flutter après la fermeture du menu → on réessaie plusieurs fois
    [150, 400, 800].forEach(ms => setTimeout(() => {
        giveNativeFocusToWebView();
        const win0 = dialogWindowsHistory[0];
        const card = win0 ? findNoteCard(win0, note.Guid) : null;
        const ta = NoteUI.contentElement(card);
        if (ta && ta.isConnected && document.activeElement !== ta) focusNoteContent(card);
        // Diagnostic : hasFocus=false -> le focus natif n'est pas donné à la WebView (côté Flutter / plugin) ;
        // hasFocus=true mais focused=false -> problème côté JS (champ absent, readOnly...)
        console.log(`[focusNote +${ms}ms] hasFocus=${document.hasFocus()} editor=${!!ta} editable=${ta?.contentEditable} focused=${document.activeElement === ta}`);
    }, ms));
}

// Note créée dans un dialog (extrait, verset) : icône dans la marge du dialog + ouverture de la note
async function finishDialogNote(root, note, paragraphInfo, userMarkGuid, colorIndex) {
    removedNoteGuids.delete(note.Guid);
    recordNoteAdded(note.Guid);
    addNoteWithGuid(root, paragraphInfo, userMarkGuid, note.Guid, colorIndex, !!paragraphInfo?.isVerse);
    closeToolbar();
    removeAllSelected();
    selDialogDirty = false;
    try { await refreshDialogsUserdata(); } catch (e) { console.error('refreshDialogsUserdata', e); }
    try { await showNoteDialog(root, note.Guid, false); }catch (e) { console.error('showNoteDialog', e); }

    // Note neuve : curseur directement dans « content », prêt à taper (même principe que pour une note de la page :
    // la WebView doit avoir le focus natif, et le dialog peut encore bouger → plusieurs tentatives)
    const focusNewNote = () => {
        try { window.webview_plus?.callHandler('requestWebViewFocus'); } catch (e) { /* ignoré */ }
        const cards = Array.from(document.querySelectorAll(`[${noteGuidAttr}="${note.Guid}"]`)).filter(c => c.isConnected);
        const card = cards[cards.length - 1];
        const ta = card ? NoteUI.contentElement(card) : null;
        if (ta && document.activeElement !== ta) focusNoteContent(card);
    };
    [0, 150, 400, 800].forEach(ms => setTimeout(focusNewNote, ms));
}

async function addNote(paragraphInfo, id, isBible, title) {
    const dialogRoot = selCtx ? selCtx.root : null;
    const note = await window.webview_plus.callHandler('addNote', {
        Title: title,
        BlockType: (id != null) ? (isBible ? 2 : 1) : 1,
        BlockIdentifier: id,
        UserMarkGuid: null,
        ColorIndex: 0,
        Location: selLocationFor(paragraphInfo)
    });

    if (dialogRoot) {
        await finishDialogNote(dialogRoot, note, paragraphInfo, null, 0);
        return;
    }

    registerNote(note);
    recordNoteAdded(note.Guid);
    addNoteWithGuid(pageCenter, paragraphInfo, null, note.Guid, 0, isBible);

    closeToolbar();
    removeAllSelected();

    await updateNotesInBaseDialog(true);
    await revealNoteInBaseDialog(note.Guid, { focus: true });
}

async function removeNote(noteGuid, dialog) {
    let confirmed = true;

    if (dialog) {
        confirmed = await window.webview_plus.callHandler('showConfirmationDialog', {
            title: 'Supprimer la note',
            message: 'Êtes-vous sûr de vouloir supprimer cette note ?'
        });

        if (!confirmed) return; // Annulation
    }

    // Annuler : photo de la note avant suppression (sauf si la suppression vient d'un surlignage ou d'un annuler)
    let _noteSnapshots = [];
    if (dialog !== false && !_undoInProgress) {
        try { _noteSnapshots = toArray(await window.webview_plus.callHandler('getNoteSnapshots', [noteGuid])); } catch (e) { /* ignoré */ }
    }

    const wasInPage = !!pageCenter.querySelector(`.note-indicator[${noteAttr}="${noteGuid}"]`);

    // 1. Retire l'icône de la note PARTOUT : page principale ET tous les dialogues
    //    (versets, extraits, commentaires, notes de bas de page, infos de verset...).
    document.querySelectorAll(`.note-indicator[${noteAttr}="${noteGuid}"]`).forEach(el => el.remove());

    // 2. Ferme les onglets dédiés à cette note et nettoie le dashboard (doit passer avant le retrait du DOM)
    removeDialogByNoteGuid(noteGuid);

    // 3. Retire toutes les instances d'édition restantes (onglet "notes" d'un verset, listes de notes...)
    NoteUI.removeCards(noteGuid);
    removeNoteFromNotesListDialogs(noteGuid);

    removedNoteGuids.add(noteGuid);        // les dialogues redessinés avec d'anciennes données ne la réaffichent plus
    _lastLocalNoteMutation = Date.now();
    notes = notes.filter(n => n.Guid !== noteGuid);

    await window.webview_plus.callHandler('removeNote', {
        Guid: noteGuid
    });

    if (_noteSnapshots.length) {
        const pageIndex = currentIndex;
        pushUndo(pageIndex, async () => {
            for (const ns of _noteSnapshots) {
                await window.webview_plus.callHandler('restoreNote', ns);
            }
        });
    }

    // Mise à jour ciblée : la note a déjà été retirée du DOM ci-dessus, rien n'est redessiné.
    // Le cache du dialog de base est invalidé (relu à son prochain affichage) ; le surlignage de la page,
    // lui, n'est relu que si la note s'y trouvait.
    clearBaseDialogCaches();
    if (wasInPage) {
        try {
            await refreshUserdataView(currentIndex, { dialogs: false });
        } catch (e) {
            console.error('refreshUserdataView', e);
        }
    }
}

// Retire une note supprimée des dialogues "liste de notes" ; ferme le dialogue s'il devient vide
function removeNoteFromNotesListDialogs(noteGuid) {
    [...dialogWindowsHistory].forEach(win => {
        if (!win) return;
        [...win.tabs].forEach(tab => {
            const guids = tab.options?.noteGuids;
            if (!Array.isArray(guids) || !guids.includes(noteGuid)) return;

            tab.options.noteGuids = guids.filter(g => g !== noteGuid);
            if (tab.options.noteGuids.length === 0) {
                win.closeTab(win.tabs.indexOf(tab));
            }
        });
    });
}

// Ferme les dialogues uniquement en mode portrait (appelé par Flutter quand un lien/openMepsDocument
// d'un dialogue navigue vers un document de la MÊME publication : on veut alors voir la page).
function closeDialogsIfPortrait() {
    if (!window.matchMedia('(orientation: portrait)').matches) return false;
    if (allDialogWindowsClosedOrHidden) return false;

    closeToolbar();
    closeAllWindowsAndCheck();
    return true;
}

// Ouvre, dans un seul dialogue, la liste de toutes les notes données (icône de note "multiple")
async function showNotesListDialog(article, noteGuids, isNewWindow) {
    const notesData = [];
    for (const guid of noteGuids) {
        const note = await window.webview_plus.callHandler('getNoteByGuid', guid);
        if (note) {
            notesData.push({
                noteGuid: guid,
                title: note.Title,
                content: note.Content,
                tagsId: note.TagsId,
                lastModified: note.LastModified,
                colorIndex: note.ColorIndex
            });
        }
    }
    if (notesData.length === 0) return;

    closeToolbar();

    showDialog({
        title: t('notes', 'Notes'),
        titleKey: 'notes',
        type: 'note',
        isNewWindow: isNewWindow,
        href: `notes-list-${notesData.map(n => n.noteGuid).join(',')}`,
        noteGuids: notesData.map(n => n.noteGuid),
        contentRenderer: (contentContainer, options) => {
            const guids = options?.noteGuids || notesData.map(n => n.noteGuid);
            guids.forEach((guid, index) => {
                const data = notesData.find(n => n.noteGuid === guid);
                if (!data) return;

                const el = NoteUI.createCard(contentContainer, { noteData: data });
                if (el) {
                    el.style.marginBottom = index === guids.length - 1 ? '0px' : '16px';
                }
            });
        }
    });
}

async function addNoteWithBlockRange(title, blockRangeTarget, userMarkGuid) {
    // Détermination de l'index de couleur actif
    const {
        styleIndex: targetStyleIndex,
        colorIndex: targetColorIndex
    } = getActiveStyleAndColorIndex(blockRangeTarget, currentStyleIndex, getColorIndex);

    // Utilisation de la config STYLE au lieu d’un tableau en dur
    const cfg = getStyleConfig(targetStyleIndex);

    const paragraphInfo = getTheFirstTargetParagraph(blockRangeTarget);
    const id = paragraphInfo.id;
    const paragraphs = paragraphInfo.paragraphs;
    const isVerse = paragraphInfo.isVerse;

    // Trouver l’index de la couleur appliquée en cherchant dans cfg.classes
    let colorIndex = cfg.classes.findIndex(cls => blockRangeTarget.classList.contains(cls));

    const dialogRoot = selCtx ? selCtx.root : null;
    const note = await window.webview_plus.callHandler('addNote', {
        Title: title,
        BlockType: isVerse ? 2 : 1,
        BlockIdentifier: id,
        UserMarkGuid: userMarkGuid,
        ColorIndex: colorIndex,
        Location: selLocationFor(getTheFirstTargetParagraph(blockRangeTarget))
    });

    if (dialogRoot) {
        await finishDialogNote(dialogRoot, note, paragraphInfo, userMarkGuid, colorIndex);
        return;
    }

    registerNote(note);
    recordNoteAdded(note.Guid);

    addNoteWithGuid(
        pageCenter,
        paragraphInfo,
        userMarkGuid,
        note.Guid,
        colorIndex,
        isVerse
    );

    closeToolbar();

    await updateNotesInBaseDialog(true);
    await revealNoteInBaseDialog(note.Guid, { focus: true });
}

function callHandler(name, args) {
    window.webview_plus.callHandler(name, args);
    closeToolbar();
    removeAllSelected();
}

function whenClickOnBlock(article, target, selector, idAttr, type) {
    const matched = target.closest(selector);

    if (!matched) {
        return; 
    }

    // Paroles / sous-titres : seuls les paragraphes du corps ont une toolbar (pas la catégorie / le titre de l'en-tête)
    if (simplePageKind && !matched.closest('.bodyTxt')) {
        return;
    }

    const rawId = matched.getAttribute(idAttr);
    const parts = rawId.split('-');

    if (type === 'title') {
        const titleInfo = paragraphsData.get(rawId);
        if (titleInfo) showToolbar(article, titleInfo, titleInfo.id, false, 'title');
        return;
    }

    const finalId = (type === 'verse') ? parseInt(parts[2], 10) : parseInt(rawId, 10);

    const audioMarkers = article === pageCenter
        ? (simplePageKind ? simpleAudioMarkers : cachedPages[currentIndex]?.audiosMarkers)
        : null;
    let hasAudio = false;
    if (audioMarkers) {
        for (let m of audioMarkers) {
            if ((type === 'verse' && m.verseNumber === finalId) || (type === 'paragraph' && m.mepsParagraphId === finalId)) {
                hasAudio = true; break;
            }
        }
    }

    const paragraphInfo = article === pageCenter ? paragraphsData.get(finalId) : paragraphsDataDialog.get(finalId);

    if (paragraphInfo) {
        showToolbar(article, paragraphInfo, finalId, hasAudio, type);
    }
}

function getTheFirstTargetParagraph(target) {
    if (!target || target.closest('#verse-dialog')) return null; // Ignore le dialogue
    const titleBlock = target.closest('[data-block-key]');
    if (titleBlock) return paragraphsData.get(titleBlock.dataset.blockKey) ?? null;
    const verse = target.closest('.v[id]');
    const idValue = verse ? verse.id.split('-')[2] : target.closest('[data-pid]')?.getAttribute('data-pid');
    return idValue ? paragraphsData.get(parseInt(idValue, 10)) : null;
}

async function loadUserdata(index) {
    // Lecture en ligne : si la liste des documents est réordonnée pendant la requête, les données reçues
    // sont celles d'un AUTRE document (mauvais surlignages / notes) : on les redemande pour la page affichée
    // AVANT de les appliquer au DOM.
    const wasCurrent = index === currentIndex;
    let epoch = documentListEpoch;
    let userdata = await window.webview_plus.callHandler('getUserdata', index, documentListVersion);
    while (wasCurrent && documentListEpoch !== epoch) {
        epoch = documentListEpoch;
        index = currentIndex;
        userdata = await window.webview_plus.callHandler('getUserdata', index, documentListVersion);
    }

    blockRanges = userdata.blockRanges;
    notes = userdata.notes;
    tags = userdata.tags;
    inputFields = userdata.inputFields;
    bookmarks = userdata.bookmarks;

    // Pré-indexation des données pour un accès plus rapide
    const blockRangeMap = new Map();
    const notesMap = new Map();
    const bookmarksMap = new Map();

    const paragraphInfo = Array.from(paragraphsData.values())[0];
    const processedNoteGuids = new Set(); // Pour éviter les doublons

    // Indexation des surlignages (BlockRanges)
    blockRanges.forEach(h => {
        const key = `${h.BlockType}-${h.Identifier}`;
        if (!blockRangeMap.has(key)) blockRangeMap.set(key, []);
        blockRangeMap.get(key).push(h);
    });

    // Indexation des notes
    notes.forEach(n => {
        if (n.BlockIdentifier === null && n.BlockType === 0 && paragraphInfo) {
            if (!processedNoteGuids.has(n.Guid)) {
                addNoteWithGuid(pageCenter, paragraphInfo, null, n.Guid, n.ColorIndex ?? 0, isBible());
                processedNoteGuids.add(n.Guid);
            }
            return;
        }

        // En Bible, une note de paragraphe (BlockType 1 = titre du chapitre) ne se confond pas avec celle du verset du même numéro
        const key = (isBible() && n.BlockType === 1) ? `t${n.BlockIdentifier}` : n.BlockIdentifier;
        if (n.BlockIdentifier !== null) {
            if (!notesMap.has(key)) notesMap.set(key, []);
            notesMap.get(key).push(n);
        }
    });

    // Indexation des signets (Bookmarks)
    bookmarks.forEach(b => {
        if (b.BlockIdentifier === null && b.BlockType === 0) {
            if (paragraphInfo) {
                addBookmark(pageCenter, paragraphInfo, b.BlockType, b.BlockIdentifier, b.Slot);
            }
            return;
        }

        // CORRECTION : Vérifiez si l'objet Flutter utilise b.Identifier ou b.BlockIdentifier.
        // On utilise ici une approche sécurisée qui accepte l'un ou l'outre.
        const identifier = b.BlockIdentifier !== undefined ? b.BlockIdentifier : b.Identifier;
        const key = `${b.BlockType}-${identifier}`;
        bookmarksMap.set(key, b);
    });

    // Itérer sur paragraphsData
    paragraphsData.forEach((currentParagraphInfo, numericId) => { // Changé le nom en currentParagraphInfo pour éviter les conflits de scope

        const { paragraphs, isVerse } = currentParagraphInfo;
        const blockIdentifier = currentParagraphInfo.id; // (numericId vaut 't<id>' pour le titre du chapitre)
        const blockType = isVerse ? 2 : 1;
        const idKey = `${blockType}-${blockIdentifier}`;

        // Gérer les signets (Bookmarks)
        const bookmark = currentParagraphInfo.isTitle ? null : bookmarksMap.get(idKey); // pas de signet sur le titre du chapitre
        if (bookmark) {
            // CORRECTION : Utilisation de b.BlockIdentifier ou b.Identifier selon ce qui est fourni
            const bId = bookmark.BlockIdentifier !== undefined ? bookmark.BlockIdentifier : bookmark.Identifier;
            addBookmark(pageCenter, currentParagraphInfo, bookmark.BlockType, bId, bookmark.Slot);
        }

        // Gérer les surlignages (BlockRanges)
        const matchingBlockRanges = blockRangeMap.get(idKey) || [];
        matchingBlockRanges.forEach(b => {
            // CORRECTION : Ne faites pas un paragraphsData.get(b.Identifier).
            // Vous possédez déjà le bon paragraphInfo de l'élément courant grâce à la boucle de paragraphsData !
            addBlockRange(currentParagraphInfo, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
        });

        // Gérer les notes (Notes)
        const matchingNotes = notesMap.get(currentParagraphInfo.isTitle ? currentParagraphInfo.key : blockIdentifier) || [];
        matchingNotes.forEach(note => {
            if (processedNoteGuids.has(note.Guid)) return;

            const matchingBlockRange = matchingBlockRanges.find(h => h.UserMarkGuid === note.UserMarkGuid);

            addNoteWithGuid(
                pageCenter,
                currentParagraphInfo,
                matchingBlockRange?.UserMarkGuid || null,
                note.Guid,
                note.ColorIndex ?? 0,
                isBible()
            );

            processedNoteGuids.add(note.Guid);
        });
    });

    // -----------------------------------------------------------------
    // Traitement des champs input/textarea (inchangé)
    // -----------------------------------------------------------------
    pageCenter.querySelectorAll('input, textarea').forEach(input => {
        const id = input.getAttribute('id');
        const inputField = inputFields.find(field => field?.TextTag === id);

        if (inputField) {
            if (input.type === 'checkbox') {
                input.checked = inputField.Value === '1';
            } else if (input.type === 'radio') {
                // Comme JW Library : seul le bouton coché du groupe a une entrée (sous son id).
                // Ne surtout pas toucher à sa « value ».
                input.checked = !!inputField.Value;
            } else {
                input.value = input.tagName === 'TEXTAREA'
                    ? String(inputField.Value ?? '').replace(/[\s​-‍⁠﻿]+$/, '')   // pas de lignes vides en fin de texte
                    : inputField.Value;
                // Même calcul que partout ailleurs (bordures incluses + observer de largeur) :
                // l'ancien « scrollHeight + 4 » figé à ce moment-là laissait une ligne en trop sous Windows
                if (input.tagName === 'TEXTAREA') fitTextarea(input);
                else {
                    input.style.height = 'auto';
                    input.style.height = `${input.scrollHeight + 4}px`;
                }
            }
        }

        const adjustTextareaHeight = (textarea) => {
            fitTextarea(textarea);

            repositionAllNotes(pageCenter);
            repositionAllBookmarks(pageCenter);
        };

        const eventType = input.tagName === 'TEXTAREA' ? 'input' : 'change';
        input.addEventListener(eventType, () => {
            const value = input.type === 'checkbox' ? (input.checked ? '1' : '0') : input.value;
            // Bouton radio : les autres boutons du même groupe perdent leur entrée
            const cleared = input.type === 'radio' && input.name
                ? Array.from(pageCenter.querySelectorAll('input[type="radio"]'))
                    .filter(other => other !== input && other.name === input.name && other.id)
                    .map(other => other.id)
                : [];
            window.webview_plus.callHandler('onInputChange', {
                tag: input.id || '',
                value: value,
                cleared: cleared
            });
        });

        if (input.tagName === 'TEXTAREA') {
            input.addEventListener('input', () => adjustTextareaHeight(input));

            // Quand on quitte le champ, on retire les espaces / retours à la ligne en fin de texte :
            // ils créent des lignes vides invisibles sous le texte (le curseur apparaît plus bas que le dernier mot)
            input.addEventListener('blur', () => {
                const trimmed = input.value.replace(/[\s​-‍⁠﻿]+$/, '');
                if (trimmed === input.value) return;
                input.value = trimmed;
                adjustTextareaHeight(input);
                window.webview_plus.callHandler('onInputChange', { tag: input.id || '', value: trimmed });
            });
        }
    });

    requestAnimationFrame(() => {
        requestAnimationFrame(() => {
            resizeElements();
        });
    });
}

function resizeAllTextAreaHeight(article, timeout = 0) {
    if (!article) return;
    setTimeout(() => {
        if (!article) return;
        // Chaque textarea masquée est ignorée ici et recalculée automatiquement dès qu'elle devient visible (fitTextarea)
        fitAllTextareas(article);
    }, timeout);
}

function getTarget(article, isBible, id) {
    if (isBible) {
        const elements = article.querySelectorAll('.v');

        for (const el of elements) {
            const idAttr = el.getAttribute('id');
            const idParts = idAttr.split('-');
            const thirdPart = idParts[2];

            if (thirdPart === String(id)) {
                return el;
            }
        }
    } 
    else {
        return article.querySelector(`[data-pid="${id}"]`);
    }

    return null;
}

function updateBookmarkPosition(article, target, bookmark) {
    // Calculer la position après le rendu
    const targetRect = target.getBoundingClientRect();
    const pageRect = article.getBoundingClientRect();
    const topRelativeToPage = targetRect.top - pageRect.top + article.scrollTop;

    bookmark.style.top = `${topRelativeToPage + 3}px`;
    bookmark.dataset.baseTop = topRelativeToPage + 3;
    requestAnimationFrame(() => separateBookmarks(article));
}

// Une note et un signet au même endroit : le signet descend sous la note, qui reste facile à toucher
function separateBookmarks(article) {
    if (!article) return;
    const notes = Array.from(article.querySelectorAll('.note-indicator'))
        .filter(n => !n.classList.contains('note-hidden') && !n.classList.contains('note-stacked-secondary'));
    article.querySelectorAll('.bookmark-icon').forEach(bookmark => {
        if (bookmark.dataset.baseTop === undefined) return;
        bookmark.style.top = `${bookmark.dataset.baseTop}px`;
        notes.forEach(note => {
            note.style.zIndex = '6';
            const b = bookmark.getBoundingClientRect(), n = note.getBoundingClientRect();
            const overlap = b.left < n.right && b.right > n.left && b.top < n.bottom && b.bottom > n.top;
            if (overlap) bookmark.style.top = `${parseFloat(bookmark.style.top) + (n.bottom - b.top) + 4}px`;
        });
    });
}

function repositionAllBookmarks(article) {
    article = article || pageCenter;
    if (!article) return;
    article.querySelectorAll('.bookmark-icon').forEach(bookmark => {
        const id = bookmark.getAttribute('bookmark-id');
        const target = id === 'page'
            ? Array.from(paragraphsData.values())[0]?.paragraphs[0]
            : getTarget(article, isBible(), id);
        if (target) updateBookmarkPosition(article, target, bookmark);
    });
}

function addBookmark(article, paragraphInfo, blockType, blockIdentifier, slot) {
    if (!article) {
        article = pageCenter;
    }
    
    if (!article) {
        return;
    }

    if (!paragraphInfo) {
        if(blockIdentifier != null) {
            paragraphInfo = paragraphsData.get(blockIdentifier);
            if (!paragraphInfo) return;
        }
        else {
            const firstParagraphEntry = Array.from(paragraphsData.values())[0];
            const firstParagraphElement = firstParagraphEntry ? firstParagraphEntry.paragraphs[0] : null;
            paragraphInfo = firstParagraphEntry;
            if (!paragraphInfo) return;
        }
    }

    const color = bookmarkColors[slot];
    const p = paragraphInfo.paragraphs[0];
    if (color && p) {
        requestAnimationFrame(() => {
            article.querySelectorAll(`.bookmark-icon[slot="${slot}"]`).forEach(el => el.remove());

            const bookmark = document.createElement('div');
            bookmark.setAttribute('bookmark-id', blockIdentifier ?? 'page');
            bookmark.setAttribute('slot', slot);
            bookmark.classList.add('bookmark-icon', 'jwf-jw-icons-all', 'jwi-bookmark--fill');
            bookmark.style.color = color;
            bookmark.style.fontSize = `${BOOKMARK_ICON_SIZE}px`;
            bookmark.style.width = `${BOOKMARK_ICON_SIZE}px`;
            bookmark.style.height = `${BOOKMARK_ICON_SIZE}px`;
            bookmark.style.lineHeight = `${BOOKMARK_ICON_SIZE}px`;
            
            // Application du scale horizontal de 0.8
            bookmark.style.transform = 'scaleX(0.8)';
            bookmark.style.transformOrigin = 'center';

            updateBookmarkPosition(article, p, bookmark);
            article.appendChild(bookmark);
        });
    }
}

function removeBookmark(article, blockIdentifier, slot) {
    article = article || pageCenter;
    if (!article) return;
    const idStr = (blockIdentifier === null || blockIdentifier === undefined || blockIdentifier === 'null')
        ? 'page' : String(blockIdentifier);
    article.querySelectorAll('.bookmark-icon').forEach(b => {
        if (b.getAttribute('bookmark-id') === idStr &&
            (slot === null || slot === undefined || b.getAttribute('slot') === String(slot))) {
            b.remove();
        }
    });
}

function addBlockRange(paragraphInfo, startToken, endToken, guid, styleIndex, colorIndex) {
    if (!paragraphInfo) return;

    ensureParagraphIndexed(paragraphInfo);
    const wordAndPunctTokens = paragraphInfo.wordAndPunctTokens;

    // Déterminer la classe CSS
    const styleClass = getStyleClass(styleIndex, colorIndex);

    // Tokens de la tranche (word / punctuation seulement), bornes incluses
    const selectedTokens = wordAndPunctTokens.slice(startToken, endToken + 1);

    selectedTokens.forEach((element, index) => {
        element.classList.add(styleClass);
        element.setAttribute(blockRangeAttr, guid);

        // L'espace entre deux tokens surlignés est coloré aussi (pas après le dernier)
        if (index < selectedTokens.length - 1) {
            const gap = ensureGap(element, selectedTokens[index + 1]);
            if (gap) {
                gap.classList.add(styleClass);
                gap.setAttribute(blockRangeAttr, guid);
            }
        }
    });
}

// Les variables globales (noteAttr, blockRangeAttr, isBible, colorsList, etc.) sont présumées définies ailleurs.
function updateNoteIndicatorPosition(article, element, noteIndicator) {
    if (!element) return;

    if (!noteIndicator.offsetParent) return;

    if (!element.classList.contains('word') && !element.classList.contains('punctuation')) {
        element = element.querySelector('.word, .punctuation');
    }
    if (!element) return;

    // Trouver le parent positionné
    const positionedParent = noteIndicator.offsetParent;

    // Position réelle dans le flux
    let top = element.offsetTop;

    // Remonter la hiérarchie jusqu'au parent positionné
    let current = element.offsetParent;
    while (current && current !== positionedParent) {
        top += current.offsetTop;
        current = current.offsetParent;
    }

    // Centrage vertical
    top += (element.offsetHeight - NOTE_INDICATOR_SIZE) / 2;

    noteIndicator.style.top = `${top}px`;
}

function updateNoteIndicatorSide(note) {
    const article = note.closest('article');
    if (!article || !note.offsetParent) return;
    const target = noteTargetOf(note, article);
    if (!target) return;
    const er = target.getBoundingClientRect(), rr = article.getBoundingClientRect();
    if (!er.width || !rr.width) return;
    const distLeft = Math.max(0, er.left - rr.left);
    const distRight = Math.max(0, rr.right - er.right);
    // Comme JW Library : marge de gauche, sauf dans un texte en colonnes (tableau)
    if (target.closest('table') && distRight + 8 < distLeft) { note.classList.add('at-right'); note.style.left = 'auto'; note.style.right = ''; }
    else { note.classList.remove('at-right'); note.style.right = 'auto'; note.style.left = ''; }
}

function repositionNoteIndicator(note, fallbackContainer) {
    // L'indicateur est toujours enfant direct de SON <article> : c'est la bonne référence
    const article = note.closest('article') || fallbackContainer;
    if (!article) return;
    const target = noteTargetOf(note, article);
    if (target) updateNoteIndicatorPosition(article, target, note);
}

function noteTargetOf(note, article) {
    let target = null;
    if (note.hasAttribute(noteBlockRangeAttr)) {
        target = article.querySelector(`[${blockRangeAttr}="${note.getAttribute(noteBlockRangeAttr)}"]`);
    }
    if (!target && note.hasAttribute(noteBlockIdAttr)) {
        const blockId = note.getAttribute(noteBlockIdAttr);
        if (String(blockId).startsWith('t')) {
            target = article.querySelector(`[data-block-key="${blockId}"]`); // titre du chapitre
        } else if (article.querySelector('.v[id]')) {
            const ch = note.dataset.noteChapter, bk = note.dataset.noteBook;
            target = Array.from(article.querySelectorAll('.v[id]')).find(el => {
                const parts = el.id.split('-');
                if (parts[2] !== String(blockId)) return false;
                if (ch != null && String(parseInt(parts[1], 10)) !== ch) return false;
                if (bk != null && String(parseInt(String(parts[0]).replace(/\D/g, ''), 10)) !== bk) return false;
                return true;
            }) || null;
        } else {
            target = article.querySelector(`[data-pid="${blockId}"]`);
        }
    }
    return target;
}

function repositionAllNotes(container) {
    if (!container) return;
    container.querySelectorAll(`[${noteAttr}]`).forEach(note => repositionNoteIndicator(note, container));

    // Les icônes empilées (plusieurs notes au même endroit = une icône à plusieurs couleurs) sont recalculées à chaque
    // repositionnement : au chargement, l'empilement calculé note par note pouvait rester incomplet.
    const articleEl = container.matches?.('article') ? container : (container.querySelector('article') ?? container.closest?.('article'));
    if (articleEl) {
        refreshAllStackedIndicators(articleEl);
        requestAnimationFrame(() => separateBookmarks(articleEl));
    }
}

function repositionNote(article, noteGuid) {
    if (!noteGuid) return;
    article = article || pageCenter;
    const note = article.querySelector(`[${noteAttr}="${noteGuid}"]`);
    if (note) repositionNoteIndicator(note, article);
}

/**
 * Vérifie si un élément est caché (dans un <details> fermé).
 * Remonte le DOM pour trouver si un parent <details> n'a pas l'attribut 'open'.
 */
function isInsideClosedDetails(element) {
    if (!element || !element.isConnected) return false;

    // Remonter le DOM pour vérifier si on est dans un <details> fermé
    let current = element;
    while (current && current !== document.body) {
        // Si on est dans un <summary>, on n'est pas caché (le summary est toujours visible)
        if (current.tagName === 'SUMMARY') {
            current = current.parentElement;
            continue;
        }

        // Si on trouve un <details> sans attribut 'open', l'élément est caché
        if (current.tagName === 'DETAILS' && !current.hasAttribute('open')) {
            return true;
        }

        current = current.parentElement;
    }

    return false;
}

/**
 * Met à jour la visibilité des notes selon l'état des <details>.
 * Cache les notes dont la cible est dans un <details> fermé.
 */
function updateNotesVisibilityForDetails(container) {
    if (!container) return;
    const notes = container.querySelectorAll(`[${noteAttr}]`);

    console.log('[Details] updateNotesVisibilityForDetails appelé, notes trouvées:', notes.length);

    notes.forEach(note => {
        // Toujours chercher frais dans le DOM pour avoir l'état actuel
        const article = note.closest('article') || container;
        const target = noteTargetOf(note, article);

        console.log('[Details] Note:', note.getAttribute(noteAttr),
            'target trouvé:', !!target,
            'target tagName:', target?.tagName,
            'target id/class:', target?.id || target?.className,
            'isInsideClosed:', target ? isInsideClosedDetails(target) : 'N/A');

        if (!target) {
            console.log('[Details] -> Pas de cible trouvée, skip');
            return;
        }

        if (isInsideClosedDetails(target)) {
            console.log('[Details] -> Cacher la note');
            note.classList.add('note-hidden');
        } else {
            console.log('[Details] -> Afficher la note');
            note.classList.remove('note-hidden');
            // Repositionner la note maintenant qu'elle est visible
            repositionNoteIndicator(note, container);
        }
    });
}

/**
 * Attache des écouteurs sur les <details> pour repositionner les notes
 * quand ils s'ouvrent ou se ferment.
 */
function setupDetailsToggleListeners(container) {
    if (!container) return;

    const handleDetailsChange = (event) => {
        console.log('[Details] Événement détecté:', event?.type);
        // Petit délai pour laisser le temps au navigateur de mettre à jour l'état
        setTimeout(() => {
            console.log('[Details] Mise à jour après délai');
            // Mettre à jour la visibilité des notes
            updateNotesVisibilityForDetails(container);
            // Repositionner toutes les notes visibles
            repositionAllNotes(container);
            // Mettre à jour le côté des notes (gauche/droite)
            container.querySelectorAll('.note-indicator').forEach(ind => updateNoteIndicatorSide(ind));
        }, 50);
    };

    const detailsElements = container.querySelectorAll('details');
    console.log('[Details] setupDetailsToggleListeners appelé, details trouvés:', detailsElements.length);

    detailsElements.forEach(details => {
        // Éviter d'ajouter plusieurs écouteurs
        if (details._notesToggleListenerAttached) return;
        details._notesToggleListenerAttached = true;

        console.log('[Details] Attachement écouteurs sur:', details.querySelector('summary')?.textContent?.trim().substring(0, 30));

        // Écouter l'événement toggle (natif)
        details.addEventListener('toggle', handleDetailsChange);

        // Écouter aussi le clic sur le summary (au cas où toggle ne se déclenche pas)
        const summary = details.querySelector('summary');
        if (summary) {
            summary.addEventListener('click', handleDetailsChange);
        }

        // Observer les changements d'attribut 'open' sur le <details>
        const observer = new MutationObserver((mutations) => {
            for (const mutation of mutations) {
                if (mutation.type === 'attributes' && mutation.attributeName === 'open') {
                    console.log('[Details] Changement d\'attribut open détecté');
                    handleDetailsChange({ type: 'open-change' });
                    break;
                }
            }
        });
        observer.observe(details, { attributes: true, attributeFilter: ['open'] });
    });

    // Mise à jour initiale de la visibilité
    console.log('[Details] Mise à jour initiale');
    updateNotesVisibilityForDetails(container);
}

// Taille (px) de l'icône de note affichée dans la marge
const NOTE_INDICATOR_SIZE = 22;

// Remplace le carré coloré par l'icône jwi-note--fill.
// On garde la couleur définie par les classes .note-indicator-<couleur> :
// le fond coloré est simplement découpé selon la forme du glyphe (background-clip: text).
function ensureNoteIndicatorStyle() {
    if (document.getElementById('note-indicator-icon-style')) return;
    const style = document.createElement('style');
    style.id = 'note-indicator-icon-style';
    style.textContent = `
        .note-indicator.jwi-note--fill {
            width: ${NOTE_INDICATOR_SIZE}px !important;
            height: ${NOTE_INDICATOR_SIZE}px !important;
            font-size: ${NOTE_INDICATOR_SIZE}px !important;
            line-height: ${NOTE_INDICATOR_SIZE}px !important;
            display: flex !important;
            align-items: center;
            justify-content: center;
            border: none !important;
            border-radius: 0 !important;
            box-shadow: none !important;
            color: transparent !important;
            -webkit-background-clip: text !important;
            background-clip: text !important;
            -webkit-text-fill-color: transparent;
        }
        .note-indicator.note-hidden {
            display: none !important;
        }
        /* Notes empilées : l'icône secondaire doit rester cachée. Sans cette règle, le display:flex ci-dessus
           (injecté après DocumentStyle.css, même spécificité) l'emporte et elle recouvre l'icône multi-couleurs. */
        .note-indicator.jwi-note--fill.note-stacked-secondary {
            display: none !important;
        }
    `;
    document.head.appendChild(style);
}

// ═══════════════════════════════════════════════════════════════════════════
// INDICATEURS DE NOTES EMPILÉES : affichage multi-couleurs (max 4)
// ═══════════════════════════════════════════════════════════════════════════

// Position verticale (centre de la ligne du mot visé) d'une icône de note, ou null si elle est introuvable / masquée.
// Sert à regrouper les notes « au même endroit » : une note posée sur un mot et une note de verset (sans mot) qui
// tombent sur la même ligne et du même côté de la marge se partagent UNE icône.
function noteIndicatorLine(articleElement, indicator) {
    if (indicator.classList.contains('note-hidden')) return null;
    let target = noteTargetOf(indicator, articleElement);
    if (!target) return null;
    if (!target.classList.contains('word') && !target.classList.contains('punctuation')) {
        target = target.querySelector('.word, .punctuation') ?? target;
    }
    const rect = target.getBoundingClientRect();
    if (!rect.height) return null;
    return {
        y: rect.top + rect.height / 2,
        right: indicator.classList.contains('at-right')
    };
}

// Trouve tous les indicateurs au même endroit : même ligne de texte et même côté de la marge,
// qu'ils soient rattachés à un mot (surlignage) ou non.
function findStackedIndicators(articleElement, referenceIndicator) {
    const all = Array.from(articleElement.querySelectorAll('.note-indicator'));
    const ref = noteIndicatorLine(articleElement, referenceIndicator);
    if (!ref) return [referenceIndicator];

    const LINE_TOLERANCE = 10; // px : les mots d'une même ligne ont leur centre à moins de quelques px
    return all.filter(el => {
        if (el === referenceIndicator) return true;
        const pos = noteIndicatorLine(articleElement, el);
        return !!pos && pos.right === ref.right && Math.abs(pos.y - ref.y) <= LINE_TOLERANCE;
    });
}

// Extrait le nom de couleur d'un indicateur (depuis data-note-color ou la classe)
function getIndicatorColorName(indicator) {
    // Priorité au data attribute (toujours présent même si la classe a été retirée)
    if (indicator.dataset.noteColor) return indicator.dataset.noteColor;
    // Fallback sur la classe CSS
    const cls = Array.from(indicator.classList).find(c => c.startsWith('note-indicator-') && c !== 'note-indicator');
    return cls ? cls.replace('note-indicator-', '') : 'gray';
}

// Retire toutes les classes de couleur d'un indicateur de note
function removeIndicatorColorClasses(indicator) {
    colorsList.forEach(c => indicator.classList.remove(`note-indicator-${c}`));
}

// Fond d'une icône de note qui regroupe plusieurs notes (4 max) : découpe en cases séparées par un fin « + »
//   2 notes : deux moitiés (gauche | droite)   3 notes : une moitié à gauche + deux quarts à droite
//   4 notes : quatre quarts (haut gauche, haut droite, bas gauche, bas droite)
function stackedNoteBackground(hexes) {
    const G = 'calc(50% - 0.5px)'; // case = moitié moins 0,5 px : le vide au milieu dessine le « + »
    const layer = (hex, pos, w, h) => `linear-gradient(${hex}, ${hex}) ${pos} / ${w} ${h} no-repeat`;
    const [a, b, c, d] = hexes;
    if (hexes.length <= 1) return layer(a, 'left top', '100%', '100%');
    if (hexes.length === 2) return [layer(a, 'left top', G, '100%'), layer(b, 'right top', G, '100%')].join(', ');
    if (hexes.length === 3) {
        return [layer(a, 'left top', G, '100%'), layer(b, 'right top', G, G), layer(c, 'right bottom', G, G)].join(', ');
    }
    return [layer(a, 'left top', G, G), layer(b, 'right top', G, G), layer(c, 'left bottom', G, G), layer(d, 'right bottom', G, G)].join(', ');
}

// Met à jour l'affichage des indicateurs empilés : un seul visible avec dégradé multi-couleurs
function updateStackedIndicators(articleElement, referenceIndicator) {
    const stacked = findStackedIndicators(articleElement, referenceIndicator);
    console.log('[StackedNotes] Found', stacked.length, 'notes at same location:', stacked.map(s => s.dataset.noteColor));

    if (stacked.length <= 1) {
        // Une seule note : réinitialiser l'affichage normal
        if (stacked.length === 1) {
            const ind = stacked[0];
            ind.classList.remove('note-stacked', 'note-stacked-secondary');
            ind.style.background = '';
            ind.removeAttribute('data-stacked-guids');
            // Restaurer la classe de couleur originale depuis data-note-color
            const colorName = ind.dataset.noteColor || 'gray';
            if (!ind.classList.contains(`note-indicator-${colorName}`)) {
                removeIndicatorColorClasses(ind);
                ind.classList.add(`note-indicator-${colorName}`);
            }
        }
        return;
    }

    // Limiter à 4 couleurs max
    const visibleStack = stacked.slice(0, 4);
    const colors = visibleStack.map(ind => getIndicatorColorName(ind));
    const colorMap = isDark ? indicatorColorsDark : indicatorColorsLight;

    // Découpe en cases (moitiés / quarts) séparées par un fin « + »
    const gradient = stackedNoteBackground(colors.map(color => colorMap[color] || colorMap.gray));

    // Le premier indicateur devient le principal (visible avec dégradé)
    const primary = stacked[0];
    primary.classList.add('note-stacked');
    primary.classList.remove('note-stacked-secondary');
    // Retirer les classes de couleur pour que le gradient s'applique
    removeIndicatorColorClasses(primary);
    primary.style.background = gradient;
    primary.setAttribute('data-stacked-guids', stacked.map(el => el.getAttribute(noteAttr)).join(','));

    // Les autres sont cachés (mais restent dans le DOM pour conserver les données)
    stacked.slice(1).forEach(ind => {
        ind.classList.add('note-stacked-secondary');
        ind.classList.remove('note-stacked');
    });
}

// Met à jour tous les indicateurs empilés d'un article (après suppression ou changement de couleur)
function refreshAllStackedIndicators(articleElement) {
    const processed = new Set();
    articleElement.querySelectorAll('.note-indicator').forEach(ind => {
        const guid = ind.getAttribute(noteAttr);
        if (processed.has(guid)) return;

        const stacked = findStackedIndicators(articleElement, ind);
        stacked.forEach(s => processed.add(s.getAttribute(noteAttr)));

        // Réinitialiser d'abord
        stacked.forEach(s => {
            s.classList.remove('note-stacked', 'note-stacked-secondary');
            s.style.background = '';
            s.removeAttribute('data-stacked-guids');
        });

        // Puis recalculer si plusieurs
        if (stacked.length > 1) {
            updateStackedIndicators(articleElement, ind);
        }
    });
}

function addNoteWithGuid(article, paragraphInfo, userMarkGuid, noteGuid, colorIndex, isBible) {
    if (!paragraphInfo) return;

    const idAttr = isBible ? 'id' : 'data-pid';
    const articleElement = article.querySelector('article');
    const isRtl = articleElement.classList.contains('dir-rtl') ?? false;

    // Une note n'a qu'UNE icône par article : si elle existe déjà (rafraîchissement, ajout en double), on la remplace
    // au lieu d'en empiler une seconde (la note paraissait « doublée » alors qu'il n'y en avait qu'une).
    articleElement.querySelectorAll(`.note-indicator[${noteAttr}="${noteGuid}"]`).forEach(old => old.remove());

    // Chercher le premier élément surligné si userMarkGuid est donné
    let firstBlockRangeElement = null;
    if (userMarkGuid) {
        // On transforme la liste en tableau (si c'est une NodeList) pour utiliser .find()
        firstBlockRangeElement = Array.from(paragraphInfo.paragraphs)
        .map(p => p.matches(`[${blockRangeAttr}="${userMarkGuid}"]`) 
                ? p 
                : p.querySelector(`[${blockRangeAttr}="${userMarkGuid}"]`))
        .find(el => el !== null);
        }

    // Créer l'icône de note
    ensureNoteIndicatorStyle();
    const noteIndicator = document.createElement('div');
    noteIndicator.className = 'note-indicator jwf-jw-icons-all jwi-note--fill';
    noteIndicator.setAttribute(noteAttr, noteGuid);
    if (userMarkGuid) {
        noteIndicator.setAttribute(noteBlockRangeAttr, userMarkGuid);
    }
    // Titre du chapitre (Bible) : 't<id>' pour ne pas se confondre avec le verset du même numéro
    const blockIdValue = paragraphInfo.isTitle ? paragraphInfo.key : paragraphInfo.id;
    noteIndicator.setAttribute(noteBlockIdAttr, blockIdValue);
    // Verset : livre + chapitre, sinon un dialog qui cite deux chapitres replaçait la note sur le verset
    // de même numéro du premier chapitre au moindre recalcul de position
    if (paragraphInfo.isVerse && paragraphInfo.chapterId != null) {
        noteIndicator.dataset.noteChapter = String(paragraphInfo.chapterId);
        if (paragraphInfo.bookId != null) noteIndicator.dataset.noteBook = String(paragraphInfo.bookId);
    }
    const classes = Array.from(articleElement.classList);
    const pubClass = classes.find(cls => cls.startsWith('pub-'));
    const mlClass = classes.find(cls => cls.startsWith('ml-'));
    const docIdClass = classes.find(cls => cls.startsWith('docId-'));

    noteIndicator.setAttribute(notePubClassAttr, pubClass);
    noteIndicator.setAttribute(noteMlClassAttr, mlClass);
    noteIndicator.setAttribute(noteDocIdClassAttr, docIdClass);

    // Couleurs
    const colorName = colorsList[colorIndex] || "gray";
    noteIndicator.classList.add(`note-indicator-${colorName}`);
    noteIndicator.dataset.noteColor = colorName;  // Stocker pour les indicateurs empilés

    // Détecter si le target (paragraphe) est dans une liste ul/ol
    const targetUl = paragraphInfo.paragraphs[0].closest('ul');
    const isInList = paragraphInfo.paragraphs[0].tagName === 'P' && paragraphInfo.paragraphs[0].hasAttribute(idAttr) && targetUl && targetUl.classList.contains('source');

    // Toutes les notes présentes à cet endroit (même ligne, même côté : avec ou sans surlignage)
    const getStackedNoteGuids = () => {
        const guids = findStackedIndicators(articleElement, noteIndicator).map(el => el.getAttribute(noteAttr));
        if (!guids.includes(noteGuid)) guids.push(noteGuid);
        return [...new Set(guids)];
    };

    // Appui long / clic droit : la note dans une nouvelle fenêtre (la liste s'il y en a plusieurs ici)
    const openInNewWindow = () => {
        const guids = getStackedNoteGuids();
        if (guids.length > 1) showNotesListDialog(article, guids, true);
        else showNoteDialog(article, noteGuid, true);
    };

    // Clic simple : dans un dialogue, s'il y a plusieurs notes on les affiche toutes ; sinon comportement habituel
    const openNotes = (isNewWindow) => {
        if (article !== pageCenter) {
            const guids = getStackedNoteGuids();
            if (guids.length > 1) {
                showNotesListDialog(article, guids, isNewWindow);
                return;
            }
        }
        else if (!isNewWindow) {
            const guids = getStackedNoteGuids();
            if (guids.length > 1) { revealFirstOfNotes(article, guids); return; }
        }
        showNoteDialog(article, noteGuid, isNewWindow);
    };

    // --- Détection de l'appui long (tactile / souris) ---
    const LONG_PRESS_MS = 500;
    let longPressTimer = null;
    let longPressTriggered = false;
    let pressStartX = 0;
    let pressStartY = 0;

    const cancelLongPress = () => {
        if (longPressTimer) {
            clearTimeout(longPressTimer);
            longPressTimer = null;
        }
    };

    let lastPointerType = 'mouse';
    noteIndicator.addEventListener('pointerdown', (e) => {
        lastPointerType = e.pointerType || 'mouse';
        if (e.pointerType === 'mouse' && e.button !== 0) return;
        longPressTriggered = false;
        pressStartX = e.clientX;
        pressStartY = e.clientY;
        cancelLongPress();
        longPressTimer = setTimeout(() => {
            longPressTimer = null;
            longPressTriggered = true;
            openInNewWindow();
        }, LONG_PRESS_MS);
    });

    noteIndicator.addEventListener('pointermove', (e) => {
        if (longPressTimer && Math.hypot(e.clientX - pressStartX, e.clientY - pressStartY) > 10) {
            cancelLongPress();
        }
    });
    noteIndicator.addEventListener('pointerup', cancelLongPress);
    noteIndicator.addEventListener('pointercancel', cancelLongPress);
    noteIndicator.addEventListener('pointerleave', cancelLongPress);

    // Clic simple (ignoré si l'appui long vient d'être déclenché)
    noteIndicator.addEventListener('click', (e) => {
        e.stopPropagation();
        if (longPressTriggered) {
            longPressTriggered = false;
            return;
        }
        openNotes(false);
    });

    // Clic droit (desktop) : nouvelle fenêtre. Sur mobile l'appui long déclenche aussi
    // "contextmenu" : dans ce cas on ne fait rien de plus (la fenêtre est déjà ouverte).
    noteIndicator.addEventListener('contextmenu', (e) => {
        e.preventDefault();
        // Tactile / stylet : l'appui long est déjà géré par le minuteur ci-dessus. Le « contextmenu » du navigateur
        // arrive en même temps et ouvrait une SECONDE fenêtre (liste des notes en double).
        if (lastPointerType !== 'mouse') return;
        if (longPressTriggered) return;
        openInNewWindow();
    });

    articleElement.appendChild(noteIndicator);

    // Stocker la référence à l'élément cible sur la note pour le toggle des <details>
    const targetElement = firstBlockRangeElement || paragraphInfo.paragraphs[0];
    noteIndicator._targetElement = targetElement;

    // Cacher la note si elle est dans un <details> fermé
    if (isInsideClosedDetails(targetElement)) {
        noteIndicator.classList.add('note-hidden');
    }

    setTimeout(() => {
        
        // On récupère la position relative par rapport au centre
        const elementRect = targetElement.getBoundingClientRect();
        const centerRect = article.getBoundingClientRect();
        
        // L'indicateur est positionné par rapport à <article> : on mesure donc les distances
        // aux bords gauche et droit de cet élément, pas du wrapper.
        const refRect = articleElement.getBoundingClientRect();
        const distLeft  = Math.max(0, elementRect.left - refRect.left);
        const distRight = Math.max(0, refRect.right - elementRect.right);

        // Droite uniquement si le paragraphe est NETTEMENT plus proche du bord droit.
        // En cas d'égalité (ou quasi-égalité, tolérance de 8px), la gauche est prioritaire.
        const SIDE_TOLERANCE = 8;
        const isAtRightSide = distRight + SIDE_TOLERANCE < distLeft;
    
        if (isAtRightSide) {
            noteIndicator.classList.add('at-right');
            noteIndicator.style.left = 'auto'; // On laisse le CSS agir
        } else {
            noteIndicator.classList.remove('at-right');
            noteIndicator.style.right = 'auto'; // On laisse le CSS agir
        }
        
        // getNotePosition doit juste gérer le TOP maintenant, pas le LEFT/RIGHT
        updateNoteIndicatorPosition(article, targetElement, noteIndicator);

        // Met à jour l'affichage des notes empilées (couleurs multiples)
        updateStackedIndicators(articleElement, noteIndicator);
    }, 0);
}

// Fonction utilitaire pour supprimer un surlignage spécifique par son UUID
async function removeBlockRangeByGuid(userMarkGuid) {
    const _syncOrigin = selCtx ? selCtx.root : null;
    // Photo de l'état AVANT suppression (surlignage + notes liées), lancée tout de suite
    const _beforePromise = _undoInProgress ? null : captureHighlightState(userMarkGuid);
    const blockRangeElements = document.querySelectorAll(`[${blockRangeAttr}="${userMarkGuid}"]`);
    blockRangeElements.forEach(element => {
        // Supprimer toutes les classes de style
        removeAllStylesClasses(element);
        // Supprimer l'attribut UUID
        element.removeAttribute(blockRangeAttr);
        // Espace devenu inutile : on le remet en simple texte
        if (element.classList.contains('escape') && element.isConnected) element.replaceWith(element.textContent);
    });

    const before = _beforePromise ? await _beforePromise : null;

    // (attend la réponse éventuelle de la boîte « supprimer aussi les notes ? »)
    await window.webview_plus.callHandler('removeBlockRange', {
        UserMarkGuid: userMarkGuid,
        ShowAlertDialog: true,
        Location: selLocation()
    });
    scheduleHighlightSync(_syncOrigin);

    if (before && before.blockRanges.length) {
        const pageIndex = currentIndex;
        pushUndo(pageIndex, async () => {
            for (const snap of before.blockRanges) {
                await window.webview_plus.callHandler('restoreBlockRange', snap);
            }
            // Notes liées qui ont été supprimées avec le surlignage : on les restaure
            if (before.noteSnapshots.length) {
                const fresh = await window.webview_plus.callHandler('getUserdata', pageIndex);
                const existing = new Set((fresh.notes || []).map(n => n.Guid));
                for (const ns of before.noteSnapshots) {
                    const g = ns.Note?.Guid;
                    if (!existing.has(g)) await window.webview_plus.callHandler('restoreNote', ns);
                }
            }
        });
    }
}

// Les onglets de note déjà ouverts (mais pas affichés) se redessinent depuis leurs données d'origine :
// on y met la nouvelle couleur, sinon le fond de la note garde l'ancienne au retour sur l'onglet.
function syncNoteColorInTabs(noteGuid, colorIndex) {
    dialogWindowsHistory.forEach(win => {
        (win?.tabs || []).forEach(tab => {
            const nd = tab?.options?.noteData;
            if (nd && nd.noteGuid === noteGuid) nd.colorIndex = colorIndex;
        });
    });
}

// Fonction utilitaire pour changer la couleur d'un surlignage spécifique
async function changeBlockRangeStyle(userMarkGuid, styleIndex, colorIndex) {
    const _syncOrigin = selCtx ? selCtx.root : null;
    markBaseDialogStale();
    const _oldSnapshotPromise = _undoInProgress ? null : captureBlockRangeSnapshots([userMarkGuid]);
    const blockRangeElements = document.querySelectorAll(`[${blockRangeAttr}="${userMarkGuid}"]`);
    const newStyleClass = getStyleClass(styleIndex, colorIndex);
    const newNoteIndicatorClass = getNoteClass(colorIndex, true);
    const newNoteClass = getNoteClass(colorIndex, false);

    blockRangeElements.forEach(element => {
        removeAllStylesClasses(element);
        element.classList.add(newStyleClass);
    });

    const noteIndicatorElements = document.querySelectorAll(`[${noteBlockRangeAttr}="${userMarkGuid}"]`);

    if (noteIndicatorElements.length !== 0) {
        noteIndicatorElements.forEach(element => {
            removeNoteClasses(element);
            element.classList.add(newNoteIndicatorClass);

            const noteGuid = element.getAttribute(noteAttr);

            const note = notes.find(n => n.Guid === noteGuid);
            if(note) {
                note.ColorIndex = colorIndex;
            }

            syncNoteColorInTabs(noteGuid, colorIndex);
            const noteElements = getNoteElementsByGuid(noteGuid);
            noteElements.forEach(noteElement => {
                removeNoteClasses(noteElement);
                noteElement.classList.add(newNoteClass);
            });

            window.webview_plus.callHandler('changeNoteColor', {
                Guid: noteGuid,
                StyleIndex: styleIndex,
                ColorIndex: colorIndex
            });
        });
    }

    // Appel Flutter
    await window.webview_plus.callHandler('changeBlockRangeStyle', {
        UserMarkGuid: userMarkGuid,
        StyleIndex: styleIndex,
        ColorIndex: colorIndex
    });
    scheduleHighlightSync(_syncOrigin);

    if (_oldSnapshotPromise) {
        const old = (await _oldSnapshotPromise)[0];
        if (old && (old.StyleIndex !== styleIndex || old.ColorIndex !== colorIndex)) {
            const pageIndex = currentIndex;
            pushUndo(pageIndex, async () => {
                await changeBlockRangeStyle(userMarkGuid, old.StyleIndex, old.ColorIndex);
            });
        }
    }
}

// Fonction utilitaire &pour changer la couleur d'une note
async function changeNoteColor(noteGuid, newColorIndex) {
    if (!noteGuid) return; // Sécurité

    const note = notes.find(n => n.Guid === noteGuid);
    const _oldNoteColor = note ? (note.ColorIndex ?? 0) : null;
    if(note) {
        note.ColorIndex = newColorIndex;
    }
    syncNoteColorInTabs(noteGuid, newColorIndex);
    if (!_undoInProgress && _oldNoteColor !== null && _oldNoteColor !== newColorIndex) {
        pushUndo(currentIndex, async () => { await changeNoteColor(noteGuid, _oldNoteColor); });
    }

    // Surlignage lié à la note : on le retrouve par l'icône de la note (si elle est dans le DOM), par la liste des
    // notes, sinon auprès de Flutter. Avant, sans l'icône dans le DOM (note ouverte dans son propre onglet, depuis
    // le dialog de base), la couleur du surlignage n'était jamais changée.
    let userMarkGuid = document.querySelector(`[${noteAttr}="${noteGuid}"][${noteBlockRangeAttr}]`)?.getAttribute(noteBlockRangeAttr)
        ?? note?.UserMarkGuid ?? null;
    if (!userMarkGuid) {
        try {
            const fresh = await window.webview_plus.callHandler('getNoteByGuid', noteGuid);
            userMarkGuid = fresh?.UserMarkGuid ?? null;
        } catch (e) { /* ignoré */ }
    }

    // Icônes de la note (partout où elles sont affichées)
    const newIndicatorClass = getNoteClass(newColorIndex, true);
    document.querySelectorAll(`.note-indicator[${noteAttr}="${noteGuid}"]`).forEach(el => {
        removeNoteClasses(el);
        el.classList.add(newIndicatorClass);
    });

    let targetStyleIndex = currentStyleIndex;
    if (userMarkGuid) {
        const blockRangeElements = document.querySelectorAll(`[${blockRangeAttr}="${userMarkGuid}"]`);
        if (blockRangeElements.length > 0) {
            targetStyleIndex = getActiveStyleAndColorIndex(blockRangeElements[0]).styleIndex;
        }
        const styleClass = getStyleClass(targetStyleIndex, newColorIndex);
        blockRangeElements.forEach(element => {
            removeAllStylesClasses(element);
            element.classList.add(styleClass);
        });

        await window.webview_plus.callHandler('changeBlockRangeStyle', {
            UserMarkGuid: userMarkGuid,
            StyleIndex: targetStyleIndex,
            ColorIndex: newColorIndex
        });
    }

    await window.webview_plus.callHandler('changeNoteColor', {
        Guid: noteGuid,
        StyleIndex: targetStyleIndex,
        ColorIndex: newColorIndex
    });

    // Rien n'est redessiné : la note (et son surlignage) viennent d'être mis à jour sur place ci-dessus.
    // On invalide seulement le cache du dialog de base, relu quand il sera réaffiché.
    clearBaseDialogCaches();
}

function changeFontSize(fontSize) {
    document.body.style.fontSize = `${fontSize}px`;
    resizeElements();

    dialogWindowsHistory.forEach(win => {
        resizeElements(win.dialogElement);    
    });
}

function resizeElements(article = pageCenter) {
    resizeAllTextAreaHeight(article);

    setTimeout(() => {
        repositionAllNotes(article);
        repositionAllBookmarks(article);
    }, 0);
}

// Référence vers le handler touchmove "actif" de pageCenter (celui qui peut
// appeler preventDefault pour le drag de sélection/loupe), assignée par
// setupPageCenterListeners(). N'est attachée au DOM que pendant la fenêtre de
// long-press (voir setLongPressing ci-dessous) : le reste du temps, le scroll
// normal de pageCenter ne dépend que de listeners passifs et n'est donc jamais
// retardé par l'attente d'un preventDefault() JS synchrone.
let pageCenterHandleMoveRef = null;

// Le stylet surligne par glissement direct (le doigt fait défiler). Mettre à false pour revenir au seul appui long.
const PEN_HIGHLIGHTS = true;
const PEN_DRAG_THRESHOLD_PX = 6;

// Annule un appui long de surlignage en cours (état, styles temporaires, loupe, blocage du scroll)
function cancelLongPressSelection() {
    if (pressTimer) {
        clearTimeout(pressTimer);
        pressTimer = null;
    }
    if (!isLongPressing && !currentGuid) return;

    const tokens = tempTokensByGuid.get(currentGuid);
    if (tokens) {
        const styleIndex = firstLongPressTarget
            ? getActiveStyleAndColorIndex(firstLongPressTarget).styleIndex
            : currentStyleIndex;
        tokens.forEach(t => restoreTokenIfNeeded(t, styleIndex));
        tempTokensByGuid.delete(currentGuid);
    }
    oldStylesMap.clear();
    magnifierElementMap.clear();
    hideMagnifier();

    setLongPressing(false);
    firstLongPressTarget = null;
    lastLongPressTarget = null;
    selectionStartTarget = null;
    selectionEndTarget = null;
    isLongTouchFix = false;
    currentGuid = '';
}

// Bloque / rétablit le scroll du conteneur actif (page principale ou dialog)
function lockSelectionScroll(lock) {
    if (lock) {
        selLockedEl = selScrollEl();
        if (selLockedEl) {
            selLockedEl.style[selCtx ? 'overflowY' : 'overflow'] = 'hidden';
            if (selCtx) selLockedEl.style.touchAction = 'none'; // le navigateur ne reprend pas le geste (touchcancel)
        }
    } else {
        const el = selLockedEl || selScrollEl();
        if (el === pageCenter && isPageZoomLocked()) {
            // Mode zoom d'une image : le défilement natif de la page reste figé (géré par le zoom)
            selLockedEl = null;
            return;
        }
        if (el) {
            el.style[(el === pageCenter) ? 'overflow' : 'overflowY'] = 'auto';
            if (el !== pageCenter) el.style.touchAction = '';
        }
        selLockedEl = null;
    }
}

// Filet de sécurité : si le doigt est relevé hors de l'élément (ou le geste annulé), on termine quand même
function selDocumentEnd() {
    document.removeEventListener('touchend', selDocumentEnd, false);
    document.removeEventListener('touchcancel', selDocumentEnd, false);
    selTouchActive = false;
    selGestureReleased = true;
    if (isLongPressing && Date.now() - selEndHandledAt > 100) {
        hideMagnifier();
        onLongPressEnd();
    }
}

function setLongPressing(value) {
    isLongPressing = value;
    if (isLongPressing && !isDesktop) {
        document.addEventListener('touchend', selDocumentEnd, false);
        document.addEventListener('touchcancel', selDocumentEnd, false);
        lockSelectionScroll(true); // bloque le scroll
        if (selAttachedMove) {
            selAttachedMove.host.removeEventListener('touchmove', selAttachedMove.fn, { passive: false });
            selAttachedMove = null;
        }
        if (selActiveMove && selActiveHost) {
            selAttachedMove = { host: selActiveHost, fn: selActiveMove };
            selActiveHost.addEventListener('touchmove', selActiveMove, { passive: false });
        }
    } 
    else {
        lockSelectionScroll(false); // rétablit le scroll
        if (selAttachedMove) {
            selAttachedMove.host.removeEventListener('touchmove', selAttachedMove.fn, { passive: false });
            selAttachedMove = null;
        }
    }
}

function setSelectingDrag(value) {
    isSelectingDrag = value;
    if (isSelectingDrag && !isDesktop) {
        lockSelectionScroll(true); // bloque le scroll
    } 
    else {
        lockSelectionScroll(false); // rétablit le scroll
    }
}

let isTouchDragging = false;
let scrollBarGrabOffset = 0;

// Variable globale pour stocker l'ID du timer
let scrollBarTimeout;

function hideScrollBar() {
    scrollBar.style.opacity = '0';
    scrollBar.addEventListener('transitionend', function handler() {
        scrollBar.style.display = 'none';
        scrollBar.removeEventListener('transitionend', handler);
    });
}

// Perf: `showScrollBar` est appelée à chaque tick de scroll. On évite de
// relire scrollHeight/clientHeight quand l'appelant les a déjà mesurés
// (évite un 2e layout forcé), et on ne déclenche le "reflow trick"
// (lecture de offsetHeight juste après un style.display='block') que
// lorsque c'est réellement nécessaire, c'est-à-dire quand la barre était
// cachée. Si elle est déjà affichée, il n'y a rien à forcer.
function showScrollBar(init = false, measured = null) {
    clearTimeout(scrollBarTimeout);

    const scrollHeight = measured ? measured.scrollHeight : pageCenter.scrollHeight;
    const clientHeight = measured ? measured.clientHeight : pageCenter.clientHeight;

    // --- 0. GESTION DU CONTENU NON SCROLLABLE ---
    // Si le contenu tient dans la page sans scroller
    if ((scrollHeight - 10) <= clientHeight) {
        hideScrollBar();
        return; // On stoppe tout
    }

    const wasHidden = scrollBar.style.display !== 'block';
    scrollBar.style.display = 'block';
    if (wasHidden) {
        // Force le reflow uniquement quand on part de "caché" -> "visible",
        // pour que la transition d'opacité redémarre proprement. Ce n'est
        // pas nécessaire (et donc coûteux pour rien) si la barre est déjà
        // affichée, ce qui est le cas la majorité du temps pendant un scroll.
        scrollBar.offsetHeight;
    }
    scrollBar.style.transition = 'opacity 0.5s ease-in-out';
    scrollBar.style.opacity = '1';

    if(!init) {
        scrollBarTimeout = setTimeout(hideScrollBar, 500);
    }
}

function setupNavArrows() {
    if (!isDesktop) return;

    const arrows = [
        { id: 'arrow-left', symbol: 'jwi-chevron-left', direction: 'left' },
        { id: 'arrow-right', symbol: 'jwi-chevron-right', direction: 'right' }
    ];

    arrows.forEach(arr => {
        const arrow = document.createElement('div');
        arrow.id = arr.id;
        arrow.classList.add('nav-arrow', 'jwf-jw-icons-all', arr.symbol);
        
        // Correction ici : On attache au container, pas au document
        document.body.appendChild(arrow);

        arrow.onclick = function() {
            // Navigation vers l'année précédente
            if (currentIndex === 0 && arr.direction === 'left') {
                if (hasPreviousYear) {
                    navigateToAdjacentYear('previous');
                }
                return;
            }
            // Navigation vers l'année suivante
            if (currentIndex === maxIndex && arr.direction === 'right') {
                if (hasNextYear) {
                    navigateToAdjacentYear('next');
                }
                return;
            }
            changePage(arr.direction)
        }
    });
}

function setupMagnifier() {
    if (isDesktop) return;

    magnifierWrapper = document.createElement('div');
    magnifierWrapper.id = 'magnifier-wrapper';
    magnifierWrapper.className = 'hide';

    const magnifier = document.createElement('div');
    magnifier.id = 'magnifier';

    magnifierContent = document.createElement('div');
    magnifierContent.id = 'magnifier-content';

    magnifier.appendChild(magnifierContent);
    magnifierWrapper.appendChild(magnifier);
    document.body.appendChild(magnifierWrapper);
}

// Position `top` de référence de la scrollbar (voir setupScrollBar et
// processScroll) : fixée une seule fois à la création, puis jamais
// réécrite pendant le scroll — seul un `transform: translateY(...)` est
// appliqué en continu, pour rester sur le compositeur GPU.
let scrollBarBaseTop = 0;

function setupScrollBar() {
    if(isDesktop) return;

    scrollBar = document.createElement('img');
    scrollBar.className = 'scroll-bar';
    scrollBar.src = speedBarScroll;
    scrollBar.style.transition = 'opacity 0.5s ease-in-out'; // Pour une disparition en douceur
    scrollBar.style.opacity = '0';

    const currentAppBarHeight = getDynamicTopPadding();
    scrollBar.style.top = `${currentAppBarHeight}px`;
    // Position de référence pour le translateY appliqué à chaque frame de
    // scroll dans processScroll (voir plus bas) : on ne veut recalculer/écrire
    // `top` (coûteux, déclenche un layout) qu'ici, une fois, jamais pendant le
    // scroll lui-même.
    scrollBarBaseTop = currentAppBarHeight;
    scrollBar.style.willChange = 'transform';

    scrollBar.style.zIndex = '999';

    scrollBar.addEventListener("touchstart", (e) => {
        if (e.targetTouches.length !== 1) return;
        isTouchDragging = true;
        // Point d'accroche : l'écart entre le doigt et le haut de la scrollbar au moment où on l'attrape
        scrollBarGrabOffset = e.targetTouches[0].clientY - scrollBar.getBoundingClientRect().top;
        e.preventDefault(); // bloque le scroll natif
    }, {
        passive: false
    });

    scrollBar.addEventListener("touchmove", (e) => {
        if (!isTouchDragging) return;

        // La scrollbar suit le doigt à l'endroit exact où on l'a saisie (plus de décalage)
        const touchY = (ownTouch(e) || e.touches[0]).clientY - scrollBarGrabOffset;

        // Calcul des hauteurs de barres en fonction de l'état des contrôles
        const currentAppBarHeight = getDynamicTopPadding();

        // La hauteur visible dépend maintenant de l'état des contrôles
        // Même formule que processScroll (barre du bas comptée seulement si les contrôles sont visibles)
        const visibleHeight = window.innerHeight - currentAppBarHeight - (barsInsetBottom(controlsVisible ? 1 : 0));

        // Les positions min et max de la scrollbar dépendent aussi de l'état des contrôles
        const minTop = currentAppBarHeight;
        const maxTop = currentAppBarHeight + (visibleHeight - scrollBar.offsetHeight);

        const clampedTop = Math.max(minTop, Math.min(touchY, maxTop));

        // Le ratio de défilement doit être calculé par rapport à la zone visible
        const scrollRatio = (clampedTop - minTop) / (maxTop - minTop);

        const scrollableHeight = pageCenter.scrollHeight - pageCenter.clientHeight;
        pageCenter.scrollTop = scrollRatio * scrollableHeight;
        e.preventDefault();
    }, {
        passive: false
    });

    scrollBar.addEventListener("touchend", () => {
        isTouchDragging = false;
    });

    scrollBar.addEventListener("touchcancel", () => {
        isTouchDragging = false;
    });

    // Filet de sécurité : si le touchend de la scrollbar est perdu (scrollbar masquée / retirée pendant le geste),
    // isTouchDragging restait vrai et les barres ne suivaient plus jamais le scroll.
    if (!window._touchDraggingSafetyNet) {
        window._touchDraggingSafetyNet = true;
        const release = (e) => { if (!e.touches || e.touches.length === 0) isTouchDragging = false; };
        document.addEventListener('touchend', release, { passive: true, capture: true });
        document.addEventListener('touchcancel', release, { passive: true, capture: true });
    }

    document.body.appendChild(scrollBar);

    showScrollBar(true);
}

// --- VARIABLES D'ÉTAT POUR LE SCROLL & LA COALESCENCE ---
let _scrollRafId = null;
let _pendingScrollElement = null;

/**
 * Gère l'événement de défilement (Scroll) avec coalescence par frame (rAF)
 * Évite le drop de framerate (lag) lors d'un fling dans la WebView Android.
 */
// Barre d'outils de surlignage : elle commence à se fermer dès le moindre défilement (>= 1 px), sans attendre la frame suivante
// ni les gardes de processScroll. Seule exception : les micro-décalages de mise en page juste après son apparition.
function closeToolbarOnPageScroll(pageElement) {
    try {
        const tb = document.querySelector('.toolbar:not([data-status="closing"])');
        if (!tb) return;
        const st = pageElement.scrollTop;
        if (tb.__scrollAnchor === undefined) { tb.__scrollAnchor = st; return; }
        if (Math.abs(st - tb.__scrollAnchor) >= 1 && Date.now() - (tb.__createdAt || 0) >= 250) closeToolbar();
    } catch (_) { /* barre absente */ }
}

function handleScroll(pageElement) {
    closeToolbarOnPageScroll(pageElement);
    _pendingScrollElement = pageElement;
    
    // Si une frame est déjà planifiée, on met simplement à jour l'élément cible et on sort
    if (_scrollRafId !== null) return;
    
    // Planification du calcul pour le prochain rafraîchissement d'écran (synchrone GPU)
    _scrollRafId = requestAnimationFrame(() => {
        _scrollRafId = null;
        processScroll(_pendingScrollElement);
    });
}

// États transitoires qui suspendent le suivi du scroll (changement de page, saut de paragraphe, appui long).
// Si l'un d'eux reste « vrai » sans jamais être relâché (exception pendant un chargement...), les barres ne
// bougeaient plus du tout au scroll : au-delà de 4 s de scroll continu bloqué, on les libère.
let _scrollGuardSince = 0;
function scrollGuardsBlocking() {
    if (!(isNavigating || isLongPressing || isChangingParagraph)) { _scrollGuardSince = 0; return false; }
    const now = performance.now();
    if (!_scrollGuardSince) _scrollGuardSince = now;
    if (now - _scrollGuardSince > 4000) {
        _scrollGuardSince = 0;
        isNavigating = false;
        isChangingParagraph = false;
        if (isLongPressing && !selTouchActive) setLongPressing(false);
        return false;
    }
    return true;
}

/**
 * Traitement effectif de la logique de scroll (exécuté au maximum 1 fois par frame)
 */
function processScroll(pageElement) {
    // Barre d'outils de surlignage : fermée dès un VRAI défilement (>= 3 px depuis son apparition), AVANT les gardes
    // ci-dessous. Juste après l'appui long qui a créé la sélection, `isLongPressing` reste vrai jusqu'à 4 s : la garde
    // coupait alors tout le traitement du scroll et la barre restait affichée pendant qu'on faisait défiler la page.
    // Exception : micro-décalages de mise en page dans les 400 ms qui suivent son apparition.
    closeToolbarOnPageScroll(pageElement);

    // 1. Sortie immédiate si l'application est dans un état transitoire
    if (scrollGuardsBlocking()) return;

    const scrollHeight = pageElement.scrollHeight;
    const clientHeight = pageElement.clientHeight;

    // --- 0. GESTION DU CONTENU NON SCROLLABLE ---
    // Si le contenu tient dans la page sans scroller (marge de tolérance de 5px)
    if ((scrollHeight - 5) <= clientHeight) {
        hideScrollBar();
        return; // On arrête les calculs ici
    }

    const targetIndex = currentIndex;
    const scrollTop = pageElement.scrollTop;

    // Re-flow / restauration d'ancre en cours (rotation...) : ce scroll n'est pas un geste de l'utilisateur.
    // Sans ça, le delta était pris pour un scroll « vers le bas / le haut » => barres masquées/affichées => nouveau
    // changement de mise en page => nouveau décalage du scroll (effet de cascade).
    // Pendant la saisie, le défilement vient du curseur (clavier, nouvelle ligne...) : jamais un geste de l'utilisateur
    const reflowLocked = performance.now() < (pageElement._anchorLockUntil || 0)
        || performance.now() < _typingScrollLockUntil;

    // --- 1. SAUVEGARDE DE LA POSITION ---
    if (targetIndex >= 0) {
        scrollTopPages[targetIndex] = scrollTop;
    }

    // Image zoomée (ou zoom en cours) : ce défilement est fait par le zoom / le déplacement de l'image, pas un scroll
    // de lecture. Surtout pas de barres affichées / masquées : chaque changement redimensionnait la WebView, donc
    // toute l'image zoomée (barres qui clignotent, saccades).
    if (typeof imageZoom !== 'undefined' && (imageZoom > 1.001 || isZooming || zoomLocked || zoomAnimFrame)) {
        lastScrollTop = scrollTop;
        return;
    }

    if (isDesktop) {
        return; 
    }

    // On réutilise scrollHeight/clientHeight déjà mesurés ci-dessus pour
    // éviter un second layout forcé à l'intérieur de showScrollBar.
    showScrollBar(false, { scrollHeight, clientHeight });

    // Glissement de la scrollbar avec le doigt : les barres restent dans leur état actuel,
    // sauf tout en haut où on les réaffiche (jamais d'autre changement, pas non plus en bas).
    const dragAtTop = isTouchDragging && scrollTop <= 0;
    if (isTouchDragging && !dragAtTop) directionChangePending = false;

    // Barres qui suivent le doigt : leur position (0..1) suit le scroll, puis se cale à 0 ou 1 quand il s'arrête
    if (progressiveBars && isFullscreenMode && !splitWindow && !reflowLocked && !isTouchDragging) {
        updateBarsFromScroll(scrollTop - lastScrollTop, scrollTop);
    }

    if ((!progressiveBars || splitWindow) && isFullscreenMode && !reflowLocked && (!isTouchDragging || dragAtTop)) {
        const scrollDelta = scrollTop - lastScrollTop;
        let scrollDirection = scrollDelta > 0 ? "down" : scrollDelta < 0 ? "up" : "none";
        const now = Date.now();
    
        if (scrollTop === 0) scrollDirection = "up";
    
        if (scrollDirection !== "none") {
            // L'utilisateur a changé de sens pendant l'attente : on repart de zéro
            if (directionChangePending && scrollDirection !== directionChangeTargetDirection) {
                directionChangePending = false;
            }
    
            // On compare à l'ÉTAT RÉEL des barres, pas au dernier sens de scroll
            const needsChange =
                (scrollDirection === 'down' && controlsVisible) ||
                (scrollDirection === 'up' && !controlsVisible);
    
            if (!needsChange) {
                directionChangePending = false;
            } else if (!directionChangePending) {
                directionChangePending = true;
                directionChangeStartTime = now;
                directionChangeStartScroll = scrollTop;
                directionChangeTargetDirection = scrollDirection;
            }
        }
    
        if (directionChangePending && scrollDirection === directionChangeTargetDirection) {
            const timeDiff = now - directionChangeStartTime;
            const scrollDiff = Math.abs(scrollTop - directionChangeStartScroll);
    
            if (scrollTop === 0 || (timeDiff < DIRECTION_CHANGE_THRESHOLD_MS && scrollDiff > DIRECTION_CHANGE_THRESHOLD_PX)) {
                const restoreTextFocus = captureTextFocus();
                window.webview_plus.callHandler('onScroll', scrollTop, scrollDirection);
                restoreTextFocus();
                lastDirection = scrollDirection;
                directionChangePending = false;
    
                const isKeyboardCurrentlyOpen = keyboardInset() > 0 || (window.visualViewport && (window.visualViewport.height < initialHeight - 150));
    
                if (scrollDirection === 'down') {
                    controlsVisible = false;
                    updateSidebarTopAndBottomPosition(); // la sidebar reprend toute la hauteur (barres masquées)
                    hideDockedDialogOnScroll(); // première fenêtre bloquée : elle se range au scroll
                    if(pageCenter.id === 'page-center') showFloatingButton();
                } else if (scrollDirection === 'up') {
                    controlsVisible = true;
                    updateSidebarTopAndBottomPosition(); // la sidebar se recale sous l'app bar / au-dessus de la bottom nav
                    restoreDockedDialogAfterScroll();
                    if (!isKeyboardCurrentlyOpen && pageCenter.id === 'page-center') showFloatingButton();
                    else wasButtonVisibleBeforeKeyboard = true;
                }
            } else if (timeDiff >= DIRECTION_CHANGE_THRESHOLD_MS) {
                directionChangePending = false;
            }
        }
    }

    lastScrollTop = scrollTop;

    // --- 3. MISE À JOUR ULTRA-FLUIDE DE LA POSITION DE LA SCROLLBAR EN GPU ---
    const currentAppBarHeight = getDynamicTopPadding();
    const bottomNavBarHeight = barsInsetBottom(controlsVisible ? 1 : 0);
    
    const visibleHeight = window.innerHeight - currentAppBarHeight - bottomNavBarHeight;
    const scrollableHeight = scrollHeight - clientHeight;

    if (scrollableHeight > 0) {
        const scrollRatio = scrollTop / scrollableHeight;
        // On calcule la position Top théorique pour que l'image de la scrollbar suive le document
        const scrollBarTop = currentAppBarHeight + (visibleHeight - cachedHeightOf(scrollBar)) * scrollRatio;

        // Optimisation majeure : Modification en "transform: translateY" au lieu de "top"
        // Cela évite de recalculer l'arbre de rendu (Reflow / Layout Thrashing) en utilisant le GPU.
        const mirror = document.body.classList.contains('rtl') ? ' scaleX(-1)' : '';
        scrollBar.style.transform = `translateY(${scrollBarTop - scrollBarBaseTop}px)${mirror}`;
    }
}

// --- VARIABLES D'ÉTAT (Assure-toi qu'elles sont déclarées) ---
let lastScrollTop = 0;

// ── Barres qui suivent le scroll (app bar + bottom nav, dessinées par Flutter) ─────────────────────
function cancelBarsAnim() {
    if (barsAnimRaf !== null) { cancelAnimationFrame(barsAnimRaf); barsAnimRaf = null; }
}

function sendBarsProgress(settle) {
    // Toujours envoyé tout de suite : processScroll() et l'animation de calage tournent déjà dans un
    // requestAnimationFrame. Un 2e rAF retardait les barres d'une image et pouvait livrer un message
    // périmé APRÈS le message de calage (barres bloquées à mi-course).
    barsSendPending = false;
    // + distance (px) parcourue par la barre du haut / du bas entre « visible » et « masqué » : Flutter translate ses
    // barres de EXACTEMENT ce que la page utilise pour caler la barre latérale et la fenêtre du bas (même calcul).
    const topTravel = getDynamicTopPadding() - (keepSystemBars ? (TOP_PADDING || 0) : 0);
    const bottomTravel = getDynamicBottomPadding() - (keepSystemBars ? (BOTTOM_PADDING || 0) : 0);
    try { window.webview_plus.callHandler('onBarsProgress', barsProgress, settle, topTravel, bottomTravel); } catch (_) {}
    // La barre latérale suit la même position, dans la même frame que les barres de Flutter
    updateSidebarTopAndBottomPosition();
    // Le bouton flottant et la feuille ancrée en bas suivent aussi les barres
    updateFloatingButtonFollowBars();
    dialogWindowsHistory.forEach(win => win.followBarsProgress?.());
}

// Le même changement d'état que l'ancien déclenchement « sens du scroll », mais décidé par la position des barres
function commitBarsState(visible) {
    if (visible === controlsVisible) return;
    controlsVisible = visible;
    updateSidebarTopAndBottomPosition();
    if (!visible) {
        hideDockedDialogOnScroll();
        if (pageCenter.id === 'page-center') showFloatingButton();
    } else {
        restoreDockedDialogAfterScroll();
        const isKeyboardCurrentlyOpen = keyboardInset() > 0 || (window.visualViewport && (window.visualViewport.height < initialHeight - 150));
        if (!isKeyboardCurrentlyOpen && pageCenter.id === 'page-center') showFloatingButton();
        else wasButtonVisibleBeforeKeyboard = true;
    }
}

function updateBarsFromScroll(delta, scrollTop) {
    const previous = barsProgress;
    if (barsAnimRaf !== null && (scrollTop <= 0 || Math.abs(delta) >= 1)) cancelBarsAnim(); // nouveau geste : il reprend la main
    if (scrollTop <= 0) {
        barsProgress = 1;
    } else {
        if (Math.abs(delta) < 1) return;   // micro-décalage de mise en page : pas un vrai défilement
        const travel = Math.max(getDynamicTopPadding(), 56);   // distance de scroll pour masquer entièrement les barres
        barsProgress = Math.min(1, Math.max(0, barsProgress - delta / travel));
    }
    if (barsProgress === previous) {
        // Rien n'a bougé (barres déjà entièrement visibles ou masquées selon la page). Mais Flutter a pu être déréglé
        // (autre page / fenêtre ouverte puis retour : barres masquées chez lui, « visibles » chez nous) : au plus toutes les
        // 250 ms de scroll, on lui rappelle l'état d'arrivée, qui réaligne les barres.
        const t = performance.now();
        if (t - _barsAckAt > 250 && (barsProgress >= 1 || barsProgress <= 0)) {
            _barsAckAt = t;
            sendBarsProgress(true);
        }
        return;
    }
    sendBarsProgress(false);
    if (barsProgress <= 0) commitBarsState(false);
    else if (barsProgress >= 1) commitBarsState(true);

    clearTimeout(barsSettleTimer);
    barsSettleTimer = setTimeout(settleBars, 140);
}

function settleBars() {
    barsSettleTimer = null;
    if (!progressiveBars) return;
    if (barsProgress > 0 && barsProgress < 1) {
        // Calage animé ICI (et non dans Flutter) : barres, sidebar, bouton flottant et feuille du bas
        // glissent exactement ensemble, image après image.
        cancelBarsAnim();
        const from = barsProgress;
        const to = from >= 0.5 ? 1 : 0;
        const startTime = performance.now();
        const DURATION = 160;
        const step = (now) => {
            const t = Math.min(1, (now - startTime) / DURATION);
            if (t >= 1) {
                barsAnimRaf = null;
                barsProgress = to;
                sendBarsProgress(true);
                commitBarsState(to === 1);
                return;
            }
            const eased = 1 - (1 - t) * (1 - t);
            barsProgress = from + (to - from) * eased;
            sendBarsProgress(false);
            barsAnimRaf = requestAnimationFrame(step);
        };
        barsAnimRaf = requestAnimationFrame(step);
    } else {
        sendBarsProgress(true);
    }
}

let lastDirection = null;
let directionChangePending = false;
let directionChangeStartTime = 0;
let directionChangeStartScroll = 0;
let directionChangeTargetDirection = null;
let isNavigating = false;

const DIRECTION_CHANGE_THRESHOLD_MS = 250;
const DIRECTION_CHANGE_THRESHOLD_PX = 40;

function setupLinksListeners(article, infoPublication = null, item = null) {
    article.addEventListener('click', (event) => {
        event.stopPropagation();

        if(isLongPressing) {
            event.preventDefault(); // le clic qui suit un appui long n'ouvre pas le lien
            setLongPressing(false);
            return;
        }

        firstLongPressTarget = null;
        lastLongPressTarget = null;
        isSelecting = false;

        onClickOnPage(article, event, infoPublication, item, false);
    });

    // Empêche le menu contextuel du navigateur (qui apparaît suite à un clic droit ou un appui long)
    // Dans setupLinksListeners (autour de la ligne 900)
    article.addEventListener('contextmenu', (event) => {
        if (usesNativeSelection(event.target)) return; // menu du système : copier, partager...
        event.stopPropagation();

        onClickOnPage(article, event, infoPublication, item, true);
    }, false);
}

// Alertes info : pas de surlignage, mais la sélection de texte du système
function usesNativeSelection(target) {
    const element = target?.nodeType === 1 ? target : target?.parentElement;
    return !!element?.closest?.('#newsAlerts');
}

function setupPageCenterListeners() {
    // Ancrage du scroll de l'article principal : après une rotation (ou tout changement de largeur) le texte se
    // re-flow ; on remet en haut de l'écran le MÊME passage qu'avant, au lieu de garder le même scrollTop en pixels.
    trackScrollAnchor(pageCenter);
    observeLayoutRoot(pageCenter);
    // Attachement des écouteurs
    pageCenter.addEventListener("scroll", () => { handleScroll(pageCenter) }, { passive: true });

    setupLinksListeners(pageCenter);

    attachSelectionListeners(pageCenter, null);
}

// Écouteurs du geste de surlignage (appui long + loupe + poignées sur mobile, sélection souris sur desktop).
// `host` = élément qui reçoit les évènements : pageCenter, ou le conteneur d'un dialog (ctx = son contexte).
// Pour la page principale ctx vaut null (selCtx === null).
function attachSelectionListeners(host, ctx) {
    // --- GESTION DES ÉVÉNEMENTS ---

    // On définit le début de l'action (Touch ou Clic)
    const handleStart = (e) => {
        if (isReadingMode || hideHighlights || usesNativeSelection(e.target)) return;
        if (isZooming || isPageZoomLocked()) return;   // mode zoom d'une image : le doigt déplace l'image
        selTouchActive = true;
        { const tt = ownTouch(e); if (tt) { startX = tt.clientX; startY = tt.clientY; } }
        activateSelectionForGesture(host, ctx);
        // Nouveau geste alors que l'appui long précédent est fini (son enregistrement Flutter dure 1-2 s) :
        // on le libère, sinon ce geste (un défilement) prolongeait l'ancien surlignage sur tout le texte parcouru.
        if (isLongPressing && selGestureReleased) setLongPressing(false);
        selGestureReleased = false;

        // Appui sur une vidéo : c'est le menu vidéo qui gère l'appui long, pas le surlignage
        if (e.target?.closest?.('[data-video]')) return;

        // Lien web (jw.org/finder...) : un simple clic (même un peu long) doit l'ouvrir. Le surlignage reste possible,
        // mais seulement par un vrai appui long (500 ms) : avec 180 ms, le clic était pris pour un appui long,
        // sélectionnait le mot et était avalé (il fallait cliquer 2 fois).
        const pressDelay = e.target?.closest?.('a[href^="http"]') ? 500 : 180;

        // Récupère la cible correcte selon l'appareil
        if (pressTimer) clearTimeout(pressTimer);

        prepareMagnifier();

        pressTimer = setTimeout(() => {
            if (isZooming || isPageZoomLocked()) return;   // un 2e doigt est arrivé (pinch) ou le zoom a commencé
            const tt = ownTouch(e);
            const x = tt ? tt.clientX : e.clientX;
            const y = tt ? tt.clientY : e.clientY;
            beginHighlightAt(x, y);
        }, pressDelay);
    };

    // Démarre le surlignage à partir du mot situé sous (x, y) : appui long du doigt OU glissement du stylet
    const beginHighlightAt = (x, y) => {
        {
            const closestElement = getClosestElementHorizontally(x, y, null);
            const isLink = closestElement?.closest('a') != null;
            const cl = closestElement?.classList;
            if (closestElement && cl && (cl.contains('word') || cl.contains('punctuation'))) {
                firstLongPressTarget = closestElement;
                selectionStartTarget = closestElement;
                selectionEndTarget = closestElement;

                if(isSelecting) {
                    closeToolbar();
                    removeAllSelected();
                    isSelecting = false;
                }

                isDragging = false;
                setLongPressing(true);
                isLongTouchFix = isLink ? false : true;
                let existingGuid = null;
                for (const [guid, tokens] of tempTokensByGuid.entries()) {
                    if (tokens.has(closestElement)) {
                        existingGuid = guid;
                        break;
                    }
                }
                currentGuid = existingGuid ?? generateGuid();
            }
        }
    };

    // On définit le mouvement (TouchMove ou MouseMove)
    const handleMove = throttle((e) => {
        if (isReadingMode || hideHighlights) return;
        // L'appel final différé du throttle peut arriver APRÈS le relâchement du doigt : il fermait alors la barre
        // d'outils qui venait d'apparaître (et refaisait un surlignage temporaire).
        if (!selTouchActive && !isDesktop) return;
        if (selGestureReleased && !isDesktop) return;

        if (isLongPressing && currentGuid && !isSelecting) {
            if (e.cancelable) e.preventDefault();

            const tt = ownTouch(e);
            const x = tt ? tt.clientX : e.clientX;
            const y = tt ? tt.clientY : e.clientY;

            // Calcul de la distance parcourue (Théorème de Pythagore)
            const distance = Math.sqrt(Math.pow(x - startX, 2) + Math.pow(y - startY, 2));

            // Seuil de tolérance (10 pixels)
            if (distance < 10) {
                return; // On ignore ce petit mouvement, on ne cancel pas le timer
            }

            updateMagnifier(x, y);
            isLongTouchFix = false;
            selectionStartTarget = null;
            selectionEndTarget = null;
            closeToolbar();

            const closestElement = getClosestElementHorizontally(x, y, Infinity);
            const cl = closestElement?.classList;
            if (closestElement && cl && (cl.contains('word') || cl.contains('punctuation'))) {
                const clamped = clampToAnchorVerse(firstLongPressTarget, closestElement);
                if (clamped !== lastLongPressTarget) {
                    lastLongPressTarget = clamped;
                    updateCurrentTempStyle();
                }
            }
        }
    }, 16);

    // Fin de l'action (TouchEnd ou MouseUp)
    const handleEnd = () => {
        selTouchActive = false;
        selGestureReleased = true;
        selEndHandledAt = Date.now();
        hideMagnifier();
        setTimeout(hideMagnifier, 80);
        setTimeout(hideMagnifier, 300);
        if (isReadingMode || hideHighlights) return;

        if (isLongPressing) {
            onLongPressEnd();
            // Normalement le « click » qui suit le relâchement remet isLongPressing à false (et rend le scroll).
            // Sans click (touchcancel, doigt qui a bougé, dialog...) le scroll restait bloqué : on libère nous-mêmes.
            setTimeout(() => {
                if (isLongPressing && selGestureReleased && !isSelectingDrag) setLongPressing(false);
            }, 450);
        }
        if (pressTimer) {
            clearTimeout(pressTimer);
            pressTimer = null;
        }
    };

    // Rendu accessible à setLongPressing(), qui attache/détache ce handler
    // non-passif uniquement pendant la fenêtre réelle de long-press.
    host.__selMove = handleMove;

    // --- ATTACHEMENT DES ÉCOUTEURS ---

    // Événements Tactiles
    //
    // touchstart et le touchmove "de croisière" (cancelPressTimerOnMove) sont
    // passifs : ni l'un ni l'autre n'appelle jamais preventDefault(), ce qui
    // laisse le navigateur démarrer le scroll natif de pageCenter sans jamais
    // attendre de JS synchrone à chaque frame. handleMove (celui qui PEUT
    // prévenir le scroll, pour le drag de sélection/loupe) n'est attaché qu'à
    // la demande, dans setLongPressing(), pendant la fenêtre réelle de long-press.
    // Tolérance de 10 px : un stylet (appui + inclinaison) ou un doigt qui tremble produit de micro-mouvements
    // qui annulaient l'appui long avant les 180 ms, donc le surlignage ne démarrait presque jamais.
    const cancelPressTimerOnMove = (e) => {
        if (!pressTimer) return;
        const t = e?.touches?.[0];
        if (t && Math.hypot(t.clientX - startX, t.clientY - startY) < 10) return;
        clearTimeout(pressTimer);
        pressTimer = null;
    };

    host.addEventListener('touchstart', handleStart, { passive: true });
    host.addEventListener('touchmove', cancelPressTimerOnMove, { passive: true });
    host.addEventListener('touchend', handleEnd, { passive: true });
    // Le navigateur peut reprendre le geste (scroll du dialog) et envoyer touchcancel au lieu de touchend :
    // sans ça la loupe restait affichée et la barre d'outils n'apparaissait jamais.
    host.addEventListener('touchcancel', handleEnd, { passive: true });

    // ─── Stylet (S Pen, Xiaomi Focus Pen...) ───
    // Le stylet surligne comme sur du papier : on pose la pointe et on GLISSE sur le texte (pas d'appui long à attendre),
    // le doigt continue de faire défiler. Un simple appui du stylet reste un clic (ouvre un lien, une note...).
    // Le bouton latéral du stylet (button !== 0) garde son rôle de clic droit / menu contextuel.
    if (PEN_HIGHLIGHTS) {
        let penGesture = null;

        host.addEventListener('pointerdown', (e) => {
            if (e.pointerType !== 'pen' || e.button !== 0 || isReadingMode || usesNativeSelection(e.target)) return;
            if (e.target?.closest?.('[data-video]')) return;
            selTouchActive = true;
            activateSelectionForGesture(host, ctx);
            penGesture = {id: e.pointerId, x: e.clientX, y: e.clientY, started: false };
            // Bloque le défilement pour ce geste (même mécanisme que l'appui long du doigt)
            if (!isDesktop) lockSelectionScroll(true);
        }, { passive: true });

        host.addEventListener('pointermove', (e) => {
            if (!penGesture || penGesture.started || e.pointerId !== penGesture.id || !(e.buttons & 1)) return;
            if (Math.hypot(e.clientX - penGesture.x, e.clientY - penGesture.y) < PEN_DRAG_THRESHOLD_PX) return;

            penGesture.started = true;
            if (pressTimer) { clearTimeout(pressTimer); pressTimer = null; }
            startX = penGesture.x;
            startY = penGesture.y;
            beginHighlightAt(penGesture.x, penGesture.y);
        }, { passive: true });

        const endPenGesture = (e) => {
            if (!penGesture || e.pointerId !== penGesture.id) return;
            selTouchActive = false;
            setTimeout(hideMagnifier, 80);
            const started = penGesture.started;
            penGesture = null;
            if (e.type === 'pointercancel' && started) {
                cancelLongPressSelection(); // le navigateur a repris la main : on nettoie proprement
            }
            // Pas de surlignage en cours (simple appui, ou glissement parti hors du texte) : le scroll est rétabli
            // et le clic suit normalement. Sinon touchend -> handleEnd -> onLongPressEnd() termine le surlignage.
            if (!isLongPressing) lockSelectionScroll(false);
        };
        host.addEventListener('pointerup', endPenGesture, { passive: true });
        host.addEventListener('pointercancel', endPenGesture, { passive: true });
    }

    if (isDesktop) {
        host.addEventListener('mousedown', (e) => {
            activateSelectionForGesture(host, ctx);
            // Générer un GUID
            currentGuid = generateGuid();

            if (isReadingMode || hideHighlights) return;

            if(isSelecting) {
                removeAllSelected();
                isSelecting = false;
            }
        });
        host.addEventListener('mouseup', (e) => {
            const selection = window.getSelection();
            if (!selection || selection.isCollapsed) {
                isSelecting = false;
                return;
            }

            closeToolbar();
    
            const range = selection.getRangeAt(0);
            const elOf = n => n.nodeType === Node.TEXT_NODE ? n.parentElement : n;
            let startEl = elOf(range.startContainer);
            let endEl = elOf(range.endContainer);

            // La sélection est limitée au verset où elle a commencé (là où la souris a été pressée)
            if (!ALLOW_MULTI_VERSE_SELECTION) {
                const kS = verseKeyOf(startEl), kE = verseKeyOf(endEl);
                if (kS && kE && kS !== kE) {
                    const anchorEl = selection.anchorNode ? elOf(selection.anchorNode) : startEl;
                    const anchoredInEnd = verseKeyOf(anchorEl) === kE;     // glissement vers le haut
                    if (anchoredInEnd) {
                        const first = versesElementsOf(endEl)[0];
                        if (first) { range.setStart(first, 0); startEl = first; }
                    } else {
                        const vs = versesElementsOf(startEl);
                        const last = vs[vs.length - 1];
                        if (last) { range.setEnd(last, last.childNodes.length); endEl = last; }
                    }
                }
            }

            firstLongPressTarget = startEl;
            lastLongPressTarget = endEl;
            isSelecting = true;
    
            showSelectedToolbar();
        });
    }
}

// Rend actif le contexte du geste qui démarre (et le handler touchmove associé)
// Scroll du dialog : la barre d'outils (et la sélection qu'elle concerne) disparaît.
// Posé au premier geste (à l'enregistrement le dialog n'est pas encore dans le DOM).
function hookDialogScroll(scrollEl) {
    if (!scrollEl || scrollEl === pageCenter || scrollEl.__selScrollHooked) return;
    scrollEl.__selScrollHooked = true;
    scrollEl.__selLastTop = scrollEl.scrollTop;
    scrollEl.addEventListener('scroll', () => {
        // Vrai défilement seulement (pas un simple événement dû au changement d'overflow / de mise en page)
        const moved = Math.abs(scrollEl.scrollTop - (scrollEl.__selLastTop ?? 0)) >= 3;
        if (!moved) return;
        scrollEl.__selLastTop = scrollEl.scrollTop;
        if (!isUserScrollOf(scrollEl)) return;   // défilement fait par l'app : la barre reste
        if (isSelectingDrag || (isLongPressing && selTouchActive)) return;
        const tb = document.querySelector('.toolbar:not([data-status="closing"])');
        if (!tb) return;
        // Un défilement résiduel du geste qui vient de finir (touchcancel, inertie) ne doit pas fermer la barre
        // qui vient d'apparaître.
        // Sélection manuelle (poignées) : elle reste, seule la barre d'outils suit le texte
        if (keepSelectionOnScroll(tb)) return;
        if (Date.now() - (tb.__createdAt || 0) < 250) return;
        if (isSelecting) removeAllSelected();
        closeToolbar();
    }, { passive: true });
}

// Sélection faite avec les poignées : un défilement ne doit ni l'effacer ni fermer sa barre d'outils.
// La barre est simplement replacée au-dessus du texte sélectionné (une fois par frame).
let selToolbarRaf = null;
function keepSelectionOnScroll(tb) {
    if (!isSelecting || !tb || !tb.classList.contains('selected')) return false;
    if (selToolbarRaf !== null) return true;
    selToolbarRaf = requestAnimationFrame(() => {
        selToolbarRaf = null;
        const current = document.querySelector('.toolbar.selected:not([data-status="closing"])');
        if (!current) return;
        const targets = getAllSelectedTargets('.word, .punctuation, .escape');
        if (targets.length) positionElementOverTargets(current, targets);
    });
    return true;
}

// Filet de sécurité : tout défilement d'un élément autre que la page (extrait de publication, guide, note d'étude...)
// ferme la barre d'outils tout de suite, même si le conteneur qui défile n'est pas celui qu'on surveille déjà
// (les événements « scroll » ne remontent pas, d'où la phase de capture sur document).
// Défilement fait par l'UTILISATEUR dans un élément : doigt / molette / souris posés DANS cet élément récemment.
// Un défilement fait par l'app (la sidebar qui va d'elle-même à la note du verset touché, par exemple) ne doit PAS
// fermer la barre d'outils qui vient d'apparaître pour ce verset.
let lastUserScrollGesture = { el: null, t: 0 };
['touchstart', 'touchmove', 'wheel', 'pointerdown'].forEach(type => {
    document.addEventListener(type, (e) => {
        lastUserScrollGesture = { el: e.target, t: Date.now() };
    }, { capture: true, passive: true });
});
function isUserScrollOf(el) {
    const g = lastUserScrollGesture;
    return !!(g.el && el && el.contains(g.el) && Date.now() - g.t < 3000);
}

const selScrollTops = new WeakMap();
document.addEventListener('scroll', (e) => {
    const el = e.target;
    if (!(el instanceof Element) || el === pageCenter) return;
    const last = selScrollTops.get(el) ?? el.scrollTop;
    selScrollTops.set(el, el.scrollTop);
    if (Math.abs(el.scrollTop - last) < 1) return;
    if (!isUserScrollOf(el)) return;   // défilement fait par l'app (sidebar, notes...) : la barre reste
    if (isSelectingDrag || (isLongPressing && selTouchActive)) return;
    const tb = document.querySelector('.toolbar:not([data-status="closing"])');
    if (!tb || tb.contains(el)) return;
    if (keepSelectionOnScroll(tb)) return;
    if (Date.now() - (tb.__createdAt || 0) < 250) return;
    if (isSelecting) removeAllSelected();
    closeToolbar();
}, true);

function activateSelectionForGesture(host, ctx) {
    if (ctx !== selCtx) {
        // On change de contexte (ex. de la page vers un dialog) : on abandonne ce qui était en cours
        closeToolbar();
        removeAllSelected();
    }
    selCtx = ctx;
    selActiveHost = host;
    selActiveMove = host.__selMove || null;
    if (ctx) {
        const se = ctx.scrollEl();
        hookDialogScroll(se);
        if (se) se.__selLastTop = se.scrollTop;
    }
}

let savePageCenterBottomPadding = 0;
let pageCenterKeyboardMargeActive = false;

function setupPageCenterKeyboardMarge() {
    if (!pageCenter) return;

    pageCenter.addEventListener('focusin', (event) => {
        const target = event.target;
        if (target.tagName === 'TEXTAREA' || target.tagName === 'INPUT') {
            // 1. On calcule la marge exacte nécessaire par rapport à l'écran visible
            // Utiliser visualViewport permet d'avoir la hauteur réelle du clavier mobile
            const viewportOffset = window.visualViewport 
                ? (window.innerHeight - window.visualViewport.height)
                : 250; // Valeur de repli modérée au lieu d'un trop grand padding

            if (!pageCenterKeyboardMargeActive) {
                savePageCenterBottomPadding = parseInt(pageCenter.style.paddingBottom) || 0;
                pageCenterKeyboardMargeActive = true;
            }

            // 2. On applique un padding ajusté au plus juste
            const targetPadding = getDynamicBottomPadding(Math.max(50, viewportOffset - 100));
            pageCenter.style.paddingBottom = `${targetPadding}px`;
        }
    });

    pageCenter.addEventListener('focusout', (event) => {
        const target = event.target;
        if (target.tagName === 'TEXTAREA' || target.tagName === 'INPUT') {
            // 3. Réinitialisation STRICTE sans rajouter de pixels superflus (0 au lieu de 30)
            setTimeout(() => {
                // Focus rendu entre-temps (ex: barres masquées au scroll) : on garde la marge
                if (isEditingText() && pageCenter.contains(document.activeElement)) return;

                pageCenter.style.paddingBottom = `${savePageCenterBottomPadding}px`;
                pageCenterKeyboardMargeActive = false;
            }, (Date.now() - _barToggleAt < 700) ? 700 : 100);
        }
    });
}

// Variables globales
let currentGuid = '';
let pressTimer = null;
let pressTimerMagnifier = null;
let firstLongPressTarget = null;
let lastLongPressTarget = null;
let isLongPressing = false;
let isLongTouchFix = false;
let isSelecting = false;
let isSelectingDrag = false;
let currentTranslate = -33.3334;

// Variables zoom/pan
let scale = 1;
let posX = 0;
let posY = 0;
let startX = 0, startY = 0;
let startPosX = 0, startPosY = 0;
let isZooming = false;
let isDragging = false;
let isPanning = false;
let isVerticalScroll = false;
let isScrollLocked = false;
let touchStartElement = null;
let initialPinchDistance = 0;
let initialScale = 1;
let pinchOriginX = 0, pinchOriginY = 0;   // origine (écran) du contenu NON transformé, figée au début du pinch
let gestureWasPinch = false;               // le geste en cours a impliqué 2 doigts
let pinchAnchorU = 0, pinchAnchorV = 0;   // point du contenu (px locaux) sous le centre du pinch
let edgeForceX = 0;
let activeTouchId = null; // Identifiant du doigt actuellement suivi pour le swipe de page

const throttle = (func) => {
    let scheduled = false;
    let lastArgs, lastContext;

    return function(...args) {
        lastArgs = args;
        lastContext = this;

        if (!scheduled) {
            // ✅ Exécuter tout de suite
            func.apply(lastContext, lastArgs);
            scheduled = true;

            requestAnimationFrame(() => {
                scheduled = false;
                if (lastArgs) {
                    func.apply(lastContext, lastArgs);
                    lastArgs = lastContext = null;
                }
            });
        }
    };
};

async function onClickOnPage(article, event, infoPublication = null, item = null, longPress = false) {
    const target = event.target;
    const tagName = target.tagName;

    // Surlignage : le contexte (page principale / dialog) est celui de l'élément touché
    activateSelectionContextFor(target);

    if(target.classList.contains('handle')) {
        return;
    }

    const hasSelectedText = window.getSelection().toString().trim().length > 0;

    // 2. On l'intègre dans ta condition
    if ((isDesktop && hasSelectedText) || (article !== pageCenter && hasSelectedText)) {
        return;
    }
    const closeToolbarResult = closeToolbar(article);

    if (!longPress && removeAllSelected()) {
        return;
    }

    // 1. Ignorer les clics sur les champs de formulaire
    if (tagName === 'TEXTAREA' || tagName === 'INPUT') {
        return;
    }

    // Appui long sur une vidéo (couverture <video> ou lien <a data-video>) : popup menu « Télécharger »
    if (longPress) {
        const videoEl = target.closest('[data-video]');
        const videoLink = videoEl?.getAttribute('data-video');
        if (videoLink) {
            // Le timer d'appui long (180 ms) a pu démarrer le mode surlignage sur le texte du lien :
            // on l'annule, sinon le doigt qui bouge après l'ouverture du menu surlignerait le texte.
            cancelLongPressSelection();
            window.webview_plus.callHandler('videoLongPressHandler', videoLink, event.clientX, event.clientY);
            return;
        }
    }

    if (tagName === 'IMG' && !target.classList.contains('suppressZoom') && !target.classList.contains('video-cover') && !target.closest('.bookmark-icon') && !target.closest('.sign-language-verse-placeholder')) {
        // Image entourée d'un lien (JW Documents, jw.org) : sans ceci, le lien s'ouvrait aussi
        // (navigateur) derrière la vue plein écran.
        event.preventDefault?.();
        if(longPress) {
            window.webview_plus.callHandler('imageLongPressHandler', target.src, event.clientX, event.clientY);
        }
        else {
            window.webview_plus.callHandler(
                'onImageClick',
                target.dataset.jworgZoomSrc || target.dataset.imgLargeSrc || target.src
            );
        }
        return;
    }

    const linkHandled = await onClickOnLink(article, target, event, infoPublication, longPress);

    if (linkHandled || closeToolbarResult || target.closest('.gen-field') || longPress) {
        if(linkHandled && longPress) {
            setLongPressing(false);
        }
        return;
    }

    // Note d'étude : on ne va plus sur le document au toucher (le surlignage / la barre d'outils restent actifs)
    const isStudyNote = article.dataset?.studyNote === '1';
    if (article.id === 'commentary-dialog' && !isStudyNote) {
        const paragraph = target.closest('[data-pid]');
        if (!paragraph || !item) return;
        item['startParagraphId'] = paragraph.getAttribute('data-pid');
        item['endParagraphId'] = paragraph.getAttribute('data-pid');
        window.webview_plus?.callHandler('openMepsDocument', item);
        return;
    }

    // Si on a une cible avec un blockRangeAttr, on affiche la toolbar de surlignage
    const blockRangeId = target.getAttribute(blockRangeAttr);
    if (blockRangeId && (article === pageCenter || selCtx)) {
        showToolbarBlockRange(target, blockRangeId, false);
        return;
    }

    if (isStudyNote) return; // pas de barre de paragraphe ni de navigation sur une note d'étude    

    // Sinon, on gère le clic sur le paragraphe/verset
    if (isBible() && article === pageCenter && target.closest('[data-block-key]')) {
        // Titre du chapitre : un paragraphe, avec sa toolbar (surlignage, note...)
        whenClickOnBlock(article, target, '[data-block-key]', 'data-block-key', 'title');
    }
    else if (isBible()) {
        whenClickOnBlock(article, target, '.v', 'id', 'verse');
    } 
    else {
        whenClickOnBlock(article, target, '[data-pid]', 'data-pid', 'paragraph');
    }
}

// true si `article` est le contenu d'un dialog de VERSET (showVerseDialog) ou d'une citation biblique WOL.
// Attention : les dialogs passent leur conteneur (`div.article-container-wrapper`) et non l'<article> lui-même,
// la classe `bibleCitation` / l'id `verse-dialog` se trouvent donc sur l'<article> à l'intérieur.
function isInsideVerseDialog(article) {
    if (!article || article === pageCenter) return false;
    if (article.classList?.contains('bibleCitation')) return true;
    return !!article.querySelector?.('article#verse-dialog, article.bibleCitation');
}

async function onClickOnLink(article, target, event, infoPublication = null, longPress = false) {
    const matchedElement = target.closest('a');
    const classList = target.classList;
    const absoluteLinkRect = matchedElement?.getBoundingClientRect();
    //TODO à vérifier sur le PC avec une page scrollée
    const linkRect = {
        left: absoluteLinkRect?.left + window.scrollX,
        top: absoluteLinkRect?.top + window.scrollY,
        width: absoluteLinkRect?.width,
        height: absoluteLinkRect?.height
    };

    // 1. Gestion des liens <a>
    if (matchedElement) {
        const href = matchedElement.getAttribute('href') || '';
        const linkClass = matchedElement.classList;

        // Empêche le comportement par défaut du navigateur pour TOUS les liens
        // (sinon sur Windows/WebView2, le navigateur tente de naviguer vers l'URL jwpub://
        // ce qui ouvre une nouvelle fenêtre vide)
        event.preventDefault();

        // Lien vidéo (<a data-video href="https://www.jw.org/finder...">) : son propre écouteur appelle déjà
        // 'onVideoClick'. Sans ce garde-fou, le href http(s) était AUSSI relancé plus bas (window.location.href),
        // ce qui ouvrait en plus la page dans le navigateur.
        if (matchedElement.hasAttribute('data-video')) return true;

        // Cas : Aller à une note en scrollant (#)
        if (href.startsWith('#')) {
            let targetElement = null;
            try { targetElement = article.querySelector(href); } catch (_) {}
            // Renvoi interne jw.org (<span id="linkN" class="refID">) : on va au paragraphe qui le contient
            const paragraph = targetElement?.classList.contains('refID') ? targetElement.closest('[data-pid]') : null;
            if (paragraph && !isBible()) {
                const pid = parseInt(paragraph.getAttribute('data-pid'), 10);
                if (!isNaN(pid)) {
                    // Même mise en évidence que les liens locaux / WOL : paragraphe centré, les autres atténués.
                    // (l'élément cliqué est DANS la page centrale : on teste l'appartenance, pas l'égalité)
                    const inPage = pageCenter.contains(paragraph);
                    await jumpToBlockId(inPage ? 'page-center' : 'containerDialog', pid, pid);
                    return true;
                }
            }
            if (targetElement) {
                const isEmptyAnchor = targetElement.tagName === 'SPAN' &&
                    (targetElement.innerHTML === '' || targetElement.classList.contains('refID') || targetElement.textContent.trim() === '');
                const elementToScroll = paragraph ?? (isEmptyAnchor ? targetElement.parentElement : targetElement);

                elementToScroll.scrollIntoView({ 
                    behavior: 'smooth', 
                    block: 'center' 
                });
            }
        } 
        // Cas : verset WOL (lecture en ligne) ouvert depuis un chapitre de Bible ou depuis un dialogue
        // -> dialogue « Renvois » (verse-references), comme les renvois marginaux
        else if (href.startsWith('jwpub://b/wol/bc/') && (isBible() || isInsideVerseDialog(article))) {
            showDialogLoadingDeferred({
                type: 'verse-references',
                title: t('marginalReferences'),
                titleKey: 'marginalReferences',
                article: article,
                href: href,
                linkRect: linkRect,
                isNewWindow: longPress,
                sourceElement: matchedElement,
                fetchData: () => window.webview_plus.callHandler('fetchVersesReference', href),
                buildOptions: (data) => buildVerseReferencesDialogOptions(article, data, href, linkRect, longPress, href)
            });
        }
        // Référence biblique JW.ORG : ouvrir le dialogue des renvois, pas le dialogue de citation.
        else if (href.startsWith('jwpub://b/jworg/xref/')) {
            showDialogLoadingDeferred({
                type: 'verse-references',
                title: t('marginalReferences'),
                titleKey: 'marginalReferences',
                article: article,
                href: href,
                linkRect: linkRect,
                isNewWindow: longPress,
                sourceElement: matchedElement,
                fetchData: () => window.webview_plus.callHandler('fetchVersesReference', href),
                buildOptions: (data) => buildVerseReferencesDialogOptions(article, data, href, linkRect, longPress, href)
            });
        }
        // Cas : Versets (b)
        else if ((linkClass.contains('b') || href.startsWith('jwpub://b/')) && !href.startsWith('jwpub://c/')) {
            const clickedHref = href;
            const neighbors = [];
        
            // 1. Chercher tous les voisins PRÉCÉDENTS (à gauche)
            let prev = matchedElement.previousElementSibling;
            const leftNeighbors = [];
            while (prev && (prev.classList.contains('b') || prev.getAttribute('href')?.startsWith('jwpub://b/'))) {
                leftNeighbors.unshift(prev.getAttribute('href')); // unshift pour garder l'ordre chronologique
                prev = prev.previousElementSibling;
            }
            neighbors.push(...leftNeighbors);
        
            // 2. Chercher tous les voisins SUIVANTS (à droite)
            let next = matchedElement.nextElementSibling;
            while (next && (next.classList.contains('b') || next.getAttribute('href')?.startsWith('jwpub://b/'))) {
                neighbors.push(next.getAttribute('href'));
                next = next.nextElementSibling;
            }
        
            const payload = {
                'clicked': clickedHref,
                'others': neighbors
            };
        
            showDialogLoadingDeferred({
                type: 'verse',
                title: '…',
                article: article,
                href: payload.clicked,
                linkRect: linkRect,
                isNewWindow: longPress,
                sourceElement: matchedElement,
                replace: false,
                fetchData: () => fetchVersesData(payload),
                buildOptions: (data) => buildVerseDialogOptions(article, data, payload, false, linkRect, longPress)
            });
        }
        // Cas : Extrait de commentaires (jwpub://c/)
        else if (href.startsWith('jwpub://c/')) {
            showDialogLoadingDeferred({
                type: 'commentary',
                title: t('commentary'),
                titleKey: 'commentary',
                article: article,
                href: href,
                linkRect: linkRect,
                isNewWindow: longPress,
                sourceElement: matchedElement,
                fetchData: () => window.webview_plus.callHandler('fetchCommentaries', href),
                buildOptions: (data) => buildVerseCommentaryDialogOptions(article, data, href, linkRect, longPress)
            });
        }
        // Cas : note de bas de page WOL (lecture en ligne) : dialogue « Notes de bas de page », sans bandeau noir
        else if (href.startsWith('jwpub://p/wol/fn/') ||
            href.startsWith('jwpub://p/jworg/fn') ||
            href.startsWith('jwpub://p/jworg/bible-footnote')) {
            showDialogLoadingDeferred({
                type: 'footnote',
                title: t('footnotes'),
                titleKey: 'footnotes',
                article: article,
                href: href,
                linkRect: linkRect,
                isNewWindow: longPress,
                sourceElement: matchedElement,
                fetchData: async () => {
                    const res = await window.webview_plus.callHandler('fetchExtractPublication', href, infoPublication, true);
                    return res?.footnote ?? null;
                },
                buildOptions: (data) => data ? buildFootNoteDialogOptions(article, data, href, linkRect, longPress) : null
            });
        }
        // Cas : Extraits de publications (xt) et liens document jwpub://p/<LANG>:<docId>[/<paragraphes>]
        else if (linkClass.contains('xt') || href.startsWith('jwpub://p/')) {
            showDialogLoadingDeferred({
                type: 'publication',
                title: t('extractedContent'),
                titleKey: 'extractedContent',
                article: article,
                href: href,
                linkRect: linkRect,
                isNewWindow: longPress,
                sourceElement: matchedElement,
                // previewOnly = false : Dart gère lui-même les liens SANS extrait et répond null => aucun dialogue :
                //  - même document (page ou extrait) -> centre le paragraphe
                //  - page principale, même langue, document dans la publication -> change de page
                //  - sinon, ou depuis un extrait -> nouvelle DocumentPage
                fetchData: () => window.webview_plus.callHandler('fetchExtractPublication', href, infoPublication, false),
                buildOptions: (data) => data?.extractsPublications?.length
                    ? buildExtractPublicationDialogOptions(article, data, href, linkRect, longPress, infoPublication)
                    : null
            });
        }
        // Lien de téléchargement jw.org (<a class="jsDownload" href="https://b.jw-cdn.org/apis/pub-media/GETPUBMEDIALINKS?...">)
        // ou webpubdl:// (Dart lit pub / docid / track / fileformat / langwritten dans l'URL).
        // - PDF : Dart télécharge / retrouve le PDF et renvoie ses pages en images -> affichées dans un dialogue d'extrait
        // - autre format : Dart affiche lui-même son dialogue de téléchargement et répond null => aucune fenêtre JS
        else if (href.startsWith('webpubdl://') ||
            linkClass.contains('jsDownload') ||
            /\/apis\/pub-media\/GETPUBMEDIALINKS/i.test(href)) {
            const linkTitle = (matchedElement.textContent || '').replace(/\s+/g, ' ').trim();
            showDialogLoadingDeferred({
                type: 'publication',
                title: linkTitle || t('extractedContent'),
                article: article,
                href: href,
                linkRect: linkRect,
                isNewWindow: longPress,
                sourceElement: matchedElement,
                fetchData: () => window.webview_plus.callHandler('showDocumentDialog', href, linkRect, longPress),
                buildOptions: (data) => data?.pages?.length ? buildPdfDialogOptions(article, data, href, linkRect, longPress, linkTitle) : null
            }, 400);
        }
        // Cas : lien web (jw.org/finder : vidéo, publication, document...). Le preventDefault ci-dessus a bloqué
        // la navigation native : on la relance, Flutter l'intercepte (onNavigationRequest) et ouvre le bon écran.
        else if (/^https?:\/\//i.test(href) && !longPress) {
            window.location.href = href;
        }
        return true;
    }

    if (article !== pageCenter) {
        return false;
    }

    // 2. Gestion des éléments spécifiques (notes, références) via la cible directe
    let handled = false;

    if (classList.contains('fn')) {
        const fnid = target.getAttribute('data-fnid');

        if (longPress) {
            // Appui long : même comportement que partout -> nouvelle fenêtre
            showDialogLoading({
                type: 'footnote',
                title: t('footnotes'),
                titleKey: 'footnotes',
                article: article,
                href: `footnote-${fnid}`,
                linkRect: undefined,
                isNewWindow: true,
                sourceElement: target.closest('a') || target,
                fetchData: () => window.webview_plus.callHandler('fetchFootnote', fnid, linkRect, longPress),
                buildOptions: (data) => buildFootNoteDialogOptions(article, data, `footnote-${fnid}`, undefined, true, fnid)
            });
        }
        else {
            // Appui court : réaffiche / construit le dialog de base, défile vers la note et la met en évidence
            await focusFootnoteInBaseDialog(fnid);
        }
        handled = true;
    } 
    else if (classList.contains('m')) {
        const mid = target.getAttribute('data-mid');
        showDialogLoading({
            type: 'verse-references',
            title: t('marginalReferences'),
            titleKey: 'marginalReferences',
            article: article,
            href: `verse-references-${mid}`,
            linkRect: linkRect,
            isNewWindow: longPress,
            sourceElement: target.closest('a') || target,
            fetchData: () => window.webview_plus.callHandler('fetchVersesReference', mid),
            buildOptions: (data) => buildVerseReferencesDialogOptions(article, data, `verse-references-${mid}`, linkRect, longPress, mid)
        });
        handled = true;
    }

    if (handled) {
        return true;
    }

    return false;
}

function selectWord(range, textNode, offset) {
    const text = textNode.textContent;

    // Détermine le point de départ du balayage (offset est la position du curseur/doigt)
    let left = offset;
    let right = offset;

    // On recule tant qu'on rencontre des caractères non-espace/non-séparateur
    while (left > 0 && /\w/.test(text[left - 1])) {
        left--;
    }

    // On avance tant qu'on rencontre des caractères non-espace/non-séparateur
    while (right < text.length && /\w/.test(text[right])) {
        right++;
    }

    // 3. Applique les limites à la Range
    range.setStart(textNode, left);
    range.setEnd(textNode, right);
}

function toggleSelection(active) {
    if (active) {
        document.body.classList.add('selection-active');
    } else {
        document.body.classList.remove('selection-active');
    }
}

// Variable pour ignorer le premier selectionchange lors de l'appui long
let isInitialSelectionChange = false;

/**************
 * SURLIGNAGE DES MOTS
 **************/
let oldStylesMap = new Map();
let tempTokensByGuid = new Map();
const magnifierSize = 120;
const zoomFactor = 1.15;
const visibleParagraphIds = new Set();
let magnifierElementMap = new Map();

const visibilityObserver = new IntersectionObserver((entries) => {
    entries.forEach(entry => {
        // On récupère l'ID (pid ou verse id)
        const blockKey = entry.target.dataset?.blockKey; // titre du chapitre : clé 't<id>'
        const idAttr = blockKey || entry.target.getAttribute('data-pid') || (entry.target.classList.contains('v') ? entry.target.id.split('-')[2] : null);
        
        if (!idAttr) return;
        const id = blockKey ? blockKey : parseInt(idAttr, 10);

        if (entry.isIntersecting) {
            visibleParagraphIds.add(id);
        } else {
            visibleParagraphIds.delete(id);
        }
    });
}, { threshold: 0.1 }); // Déclenche dès que 10% du paragraphe est visible

// À appeler après fetchAllParagraphsOfTheArticle
function observeParagraphs(paragraphsData) {
    paragraphsData.forEach((data) => {
        data.paragraphs.forEach(p => visibilityObserver.observe(p));
    });
}
function getClosestElementHorizontally(x, y, maxSearchDistance) {
    let closest = null;
    // Si maxSearchDistance est null, on initialise à Infinity pour ne pas bloquer 
    // la première comparaison, ou on le traitera dynamiquement dans la boucle.
    let minDistance = maxSearchDistance ?? Infinity;

    // Page principale : seulement les paragraphes visibles ; dialog : tous (le contenu est court)
    for (const id of (selCtx ? Array.from(selCtx.map.keys()) : visibleParagraphIds)) {
        const pData = selMap().get(id);
        if (!pData) continue;
        
        if (pData.paragraphs[0].closest('.dialog-content')) continue;

        ensureParagraphIndexed(pData);
        const result = findInTokens(pData.wordAndPunctTokens, x, y);

        // --- Logique dynamique si maxSearchDistance est null ---
        // On récupère la largeur de l'élément trouvé (le mot)
        const elementWidth = result.el ? result.el.offsetWidth : 0;
        
        // Si maxSearchDistance était null, on utilise la largeur du mot actuel comme seuil
        const currentThreshold = (maxSearchDistance === null) ? elementWidth : minDistance;

        if (result.distance < currentThreshold) {
            minDistance = result.distance;
            closest = result.el;
        }
    }

    return closest;
}

function findInTokens(tokens, x, y) {
    let bestEl = null;
    let minD = Infinity;
    
    for (const el of tokens) {
        const rects = el.getClientRects();
        for (const rect of rects) {
            // On vérifie si le Y du doigt est bien sur la ligne du mot
            if (y >= rect.top - 5 && y <= rect.bottom + 5) { // Marge de 5px pour le confort
                const elCenterX = rect.left + rect.width / 2;
                const d = Math.abs(x - elCenterX);
                if (d < minD) {
                    minD = d;
                    bestEl = el;
                }
            }
        }
    }
    return { el: bestEl, distance: minD };
}

function getColorIndex(styleIndex = currentStyleIndex) {
    const style = getStyleConfig(styleIndex);
    return style ? style.colorIndex : 1;
}

function setColorIndex(styleIndex = currentStyleIndex, colorIndex) {
    const style = getStyleConfig(styleIndex);
    style.colorIndex = colorIndex;
}

function getActiveStyleAndColorIndex(target) {
    // Résultat par défaut
    let result = {
        styleIndex: currentStyleIndex,
        colorIndex: getColorIndex()
    };

    // 1. Récupérer les clés de STYLE sous forme de tableau
    const styleKeys = Object.keys(STYLE);

    // 2. Parcourir les clés, en ayant accès à leur index de position (styleIndex)
    for (let i = 0; i < styleKeys.length; i++) {
        const styleKey = styleKeys[i]; // ex: 'highlight', 'underline'
        const style = STYLE[styleKey];
        const classes = style.classes;

        // 3. Itérer sur les classes de l'élément cible
        for (const className of target.classList) {
            const colorIndex = classes.indexOf(className);

            // Si la classe de couleur est trouvée
            if (colorIndex !== -1) {
                result.styleIndex = i;
                result.colorIndex = colorIndex;

                // Retourner immédiatement les deux index
                return result;
            }
        }
    }

    // Si aucun style n'est trouvé, on retourne le résultat par défaut (null pour styleIndex)
    return result;
}

function getStyleConfig(styleIndex = currentStyleIndex) {
    const styleTypes = Object.keys(STYLE);
    const styleType = styleTypes[styleIndex] || "highlight";
    return STYLE[styleType];
}

function getStyleClass(styleIndex = currentStyleIndex, colorIndex = 1) {
    const cfg = getStyleConfig(styleIndex);
    const opts = cfg.options;
    const idx = ((colorIndex % opts.length) + opts.length) % opts.length; // safe modulo
    return cfg.styleName + '-' + opts[idx];
}

function setCurrentStyle(styleIndex = 0, colorIndex = 0) {
    currentStyleIndex = styleIndex;
    setColorIndex(currentStyleIndex);
}

function removeStyleClasses(token, styleIndex) {
    const cfg = getStyleConfig(styleIndex);
    cfg.classes.forEach(c => token.classList.remove(c));
}

function removeAllStylesClasses(token) {
    Object.keys(STYLE).forEach((styleKey, index) => { // styleKey est 'highlight', 'underline', etc. ; index est 0, 1, etc.
        removeStyleClasses(token, index);
    });
}

function removeNoteClasses(token) {
    // Assuming colorsList is accessible in this scope
    colorsList.forEach(color => {
        // Correct usage of template literals (backticks) for interpolation
        token.classList.remove(`note-${color}`);
        token.classList.remove(`note-indicator-${color}`);
    });
}

function getNoteClass(colorIndex, isIndicator) {
    const colorName = colorsList[colorIndex ?? 0];

    if (colorName) {
        // Utilisation des template literals (accents graves) pour construire la classe
        return isIndicator ? `note-indicator-${colorName}` : `note-${colorName}`
    }

    // Si l'index est 0 ou en dehors des limites du tableau
    return isIndicator ? `note-indicator-gray` : `note-gray`;
}

// Toutes les classes de style (surlignage ET soulignage) d'un élément
function allStyleClassesOf(token) {
    const all = new Set(Object.keys(STYLE).flatMap((_, i) => getStyleConfig(i).classes));
    return Array.from(token.classList).filter(c => all.has(c));
}

function applyTempStyle(token, styleIndex, styleClass) {
    const existingId = token.getAttribute(blockRangeAttr);

    if (existingId && existingId !== currentGuid) {
        let perToken = oldStylesMap.get(token);
        if (!perToken) {
            perToken = new Map();
            oldStylesMap.set(token, perToken);
        }
        if (!perToken.has(styleIndex)) {
            // Ancien style mémorisé quel qu'il soit (surlignage OU soulignage) : il sera restauré si on sort de la sélection
            const oldClass = allStyleClassesOf(token)[0];
            perToken.set(styleIndex, {
                styleId: existingId,
                styleClass: oldClass || null
            });
        }
    }

    // Mise à jour de l'élément principal : le nouveau style REMPLACE l'ancien (un seul style par mot)
    removeAllStylesClasses(token);
    token.classList.add(styleClass);
    token.setAttribute(blockRangeAttr, currentGuid);

    // SYNCHRO LOUPE : Mise à jour du jumeau
    const twin = magnifierElementMap.get(token);
    if (twin) {
        removeAllStylesClasses(twin);
        twin.classList.add(styleClass);
    }
}

function restoreTokenIfNeeded(token, styleIndex) {
    const perToken = oldStylesMap.get(token);
    const twin = magnifierElementMap.get(token);
    
    removeStyleClasses(token, styleIndex);
    if (twin) removeStyleClasses(twin, styleIndex);

    if (perToken && perToken.has(styleIndex)) {
        const { styleId, styleClass } = perToken.get(styleIndex);
        perToken.delete(styleIndex);
        if (perToken.size === 0) oldStylesMap.delete(token);

        token.setAttribute(blockRangeAttr, styleId || "");
        if (styleClass) {
            token.classList.add(styleClass);
            if (twin) twin.classList.add(styleClass);
        }
    } else {
        token.removeAttribute(blockRangeAttr);
    }
}

function updateCurrentTempStyle() {
    if (!isLongPressing || !firstLongPressTarget || !lastLongPressTarget || !currentGuid) return;

    const firstPInfo = getTheFirstTargetParagraph(firstLongPressTarget);
    const lastPInfo = getTheFirstTargetParagraph(lastLongPressTarget);
    if (!firstPInfo || !lastPInfo) return;

    const { styleIndex: tStyleIdx, colorIndex: tColorIdx } = getActiveStyleAndColorIndex(firstLongPressTarget);
    const styleClass = getStyleClass(tStyleIdx, tColorIdx);

    const orderedIds = Array.from(selMap().keys());
    const firstIdxDOM = orderedIds.indexOf(firstPInfo.key ?? firstPInfo.id);
    const lastIdxDOM = orderedIds.indexOf(lastPInfo.key ?? lastPInfo.id);

    const fromIdx = Math.min(firstIdxDOM, lastIdxDOM);
    const toIdx = Math.max(firstIdxDOM, lastIdxDOM);

    // Utilisation de requestAnimationFrame pour grouper les changements visuels
    requestAnimationFrame(() => {
        if (!isLongPressing) return;

        const newTokens = new Set();

        for (let i = fromIdx; i <= toIdx; i++) {
            const pData = selMap().get(orderedIds[i]);
            if (!pData) continue;

            ensureParagraphIndexed(pData);
            const { wordAndPunctTokens } = pData;

            let startInP, endInP;
            if (firstIdxDOM === lastIdxDOM) {
                startInP = wordAndPunctTokens.indexOf(firstLongPressTarget);
                endInP = wordAndPunctTokens.indexOf(lastLongPressTarget);
            } else if (i === firstIdxDOM) {
                startInP = wordAndPunctTokens.indexOf(firstLongPressTarget);
                endInP = (firstIdxDOM < lastIdxDOM) ? wordAndPunctTokens.length - 1 : 0;
            } else if (i === lastIdxDOM) {
                startInP = (firstIdxDOM < lastIdxDOM) ? 0 : wordAndPunctTokens.length - 1;
                endInP = wordAndPunctTokens.indexOf(lastLongPressTarget);
            } else {
                startInP = 0;
                endInP = wordAndPunctTokens.length - 1;
            }

            const realStart = Math.min(startInP, endInP);
            const realEnd = Math.max(startInP, endInP);

            for (let j = realStart; j <= realEnd; j++) {
                const token = wordAndPunctTokens[j];
                if (!token) continue;
                newTokens.add(token);

                // Espace entre deux tokens de la sélection : créé à la demande
                if (j < realEnd) {
                    const gap = ensureGap(token, wordAndPunctTokens[j + 1]);
                    if (gap) newTokens.add(gap);
                }
            }
        }

        let currentTokens = tempTokensByGuid.get(currentGuid) || new Set();
        
        // On n'applique le style que sur ce qui est nouveau
        newTokens.forEach(t => {
            if (!currentTokens.has(t)) {
                applyTempStyle(t, tStyleIdx, styleClass); // Gère aussi la loupe
                currentTokens.add(t);
            }
        });

        // On restaure uniquement ce qui est sorti de la sélection
        currentTokens.forEach(t => {
            if (!newTokens.has(t)) {
                restoreTokenIfNeeded(t, tStyleIdx); // Gère aussi la loupe
                currentTokens.delete(t);
            }
        });

        tempTokensByGuid.set(currentGuid, currentTokens);
    });
}

function updateCurrentSelectionStyle() {
    if (!selectionStartTarget || !selectionEndTarget) return;

    const firstPInfo = getTheFirstTargetParagraph(selectionStartTarget);
    const lastPInfo = getTheFirstTargetParagraph(selectionEndTarget);
    if (!firstPInfo || !lastPInfo) return;

    const orderedIds = Array.from(selMap().keys());
    const idxStartDOM = orderedIds.indexOf(firstPInfo.key ?? firstPInfo.id);
    const idxEndDOM = orderedIds.indexOf(lastPInfo.key ?? lastPInfo.id);

    // On détermine qui est réellement avant qui dans le DOM
    const isForward = idxStartDOM < idxEndDOM || 
                     (idxStartDOM === idxEndDOM && 
                      selectionStartTarget.compareDocumentPosition(selectionEndTarget) & Node.DOCUMENT_POSITION_FOLLOWING);

    const fromIdx = Math.min(idxStartDOM, idxEndDOM);
    const toIdx = Math.max(idxStartDOM, idxEndDOM);

    // On nettoie l'ancienne sélection
    document.querySelectorAll('.selected').forEach(el => el.classList.remove('selected'));

    for (let i = fromIdx; i <= toIdx; i++) {
        const pData = selMap().get(orderedIds[i]);
        if (!pData) continue;

        ensureParagraphIndexed(pData);
        const { wordAndPunctTokens } = pData;

        // Paragraphe sans tokens (ex: div.gen-field avec textarea) → on saute
        if (!wordAndPunctTokens || wordAndPunctTokens.length === 0) continue;

        let startInP, endInP;
        // Logique de range identique à ton code précédent
        if (idxStartDOM === idxEndDOM) {
            startInP = wordAndPunctTokens.indexOf(selectionStartTarget);
            endInP = wordAndPunctTokens.indexOf(selectionEndTarget);
        } else if (i === idxStartDOM) {
            startInP = wordAndPunctTokens.indexOf(selectionStartTarget);
            endInP = isForward ? wordAndPunctTokens.length - 1 : 0;
        } else if (i === idxEndDOM) {
            startInP = isForward ? 0 : wordAndPunctTokens.length - 1;
            endInP = wordAndPunctTokens.indexOf(selectionEndTarget);
        } else {
            startInP = 0;
            endInP = wordAndPunctTokens.length - 1;
        }

        // Si indexOf n'a pas trouvé le token dans ce paragraphe, on ignore ce paragraphe
        // (peut arriver quand le target est dans un autre data-pid, ex: après un textarea)
        if (startInP === -1 || endInP === -1) continue;

        const realStart = Math.min(startInP, endInP);
        const realEnd = Math.max(startInP, endInP);

        for (let j = realStart; j <= realEnd; j++) {
            const token = wordAndPunctTokens[j];
            if (!token) continue;
            token.classList.add('selected');

            // Espace entre deux mots sélectionnés : créé à la demande
            if (j < realEnd) ensureGap(token, wordAndPunctTokens[j + 1])?.classList.add('selected');
        }
    }
}

// Variables globales pour suivre la sélection
let selectionStartTarget = null;
let selectionEndTarget = null;

// Rôle logique d'un handle : 'start' (début de la sélection dans le DOM) ou 'end'.
// Côté visuel : LTR → start à gauche / end à droite ; RTL → start à DROITE / end à GAUCHE
// (le premier mot dans le DOM est le plus à droite).
function applyHandleRole(handle, role) {
    const rtl = document.body.classList.contains('rtl');
    const side = ((role === 'start') !== rtl) ? 'left' : 'right';
    handle._isStart = (role === 'start');
    handle.classList.remove('handle-start', 'handle-end', 'handle-left', 'handle-right');
    handle.classList.add(role === 'start' ? 'handle-start' : 'handle-end', `handle-${side}`);
    handle.src = side === 'left' ? handleLeft : handleRight;
}

function initHandleDrag(handle, isStart) {
    handle._isStart = isStart;

    const onDrag = throttle((e) => {
        if(!isSelectingDrag) return;
        
        // Gestion unifiée Souris / Touch
        const tt = ownTouch(e);
        const x = tt ? tt.clientX : e.clientX;
        const y = tt ? tt.clientY : e.clientY;

        updateMagnifier(x, y);

        const closestElement = getClosestElementHorizontally(x, y, Infinity);
        const cl = closestElement?.classList;

        if (closestElement && cl && (cl.contains('word') || cl.contains('punctuation'))) {
            // Une poignée ne peut pas quitter le verset de l'autre poignée
            if (handle._isStart) {
                selectionStartTarget = clampToAnchorVerse(selectionEndTarget, closestElement);
            } else {
                selectionEndTarget = clampToAnchorVerse(selectionStartTarget, closestElement);
            }

            // Détection du croisement : si start est après end dans le DOM, on inverse
            if (selectionStartTarget && selectionEndTarget && selectionStartTarget !== selectionEndTarget) {
                const startAfterEnd = !!(selectionEndTarget.compareDocumentPosition(selectionStartTarget) & Node.DOCUMENT_POSITION_FOLLOWING);
                if (startAfterEnd) {
                    // Swap des targets
                    [selectionStartTarget, selectionEndTarget] = [selectionEndTarget, selectionStartTarget];

                    // Les deux handles échangent leur rôle (classes, image et côté recalculés selon la direction)
                    const hStart = document.querySelector('.handle-start');
                    const hEnd   = document.querySelector('.handle-end');
                    if (hStart && hEnd) {
                        applyHandleRole(hStart, 'end');
                        applyHandleRole(hEnd, 'start');
                    }
                }
            }

            updateCurrentSelectionStyle();
            repositionHandles();
        }
    }, 16);

    const stopDrag = () => {
        setSelectingDrag(false);
        if (onDrag.cancel) onDrag.cancel();

        // Nettoyage des événements Mobile
        document.removeEventListener('touchmove', onDrag, { passive: false });
        document.removeEventListener('touchend', stopDrag);

        // Nettoyage des événements PC
        document.removeEventListener('mousemove', onDrag);
        document.removeEventListener('mouseup', stopDrag);

        hideMagnifier();
        setTimeout(hideMagnifier, 80);
        showSelectedToolbar();
    };

    // --- LOGIQUE MOBILE (Touch) ---
    handle.addEventListener('touchstart', (e) => {
        if (e.cancelable) e.preventDefault();
        e.stopPropagation();

        closeToolbar();
        setSelectingDrag(true);
        
        document.addEventListener('touchmove', onDrag, { passive: false });
        document.addEventListener('touchend', stopDrag, { passive: true });
    });

    // --- LOGIQUE PC (Mouse) ---
    handle.addEventListener('mousedown', (e) => {
        e.preventDefault(); // Empêche la sélection de texte native du navigateur
        e.stopPropagation();

        closeToolbar();
        setSelectingDrag(true);

        document.addEventListener('mousemove', onDrag);
        document.addEventListener('mouseup', stopDrag);
    });

    handle.addEventListener('click', (e) => {
        closeToolbar();
        showSelectedToolbar();
    });
}

function repositionHandles() {
    let hStart = document.querySelector('.handle-start');
    let hEnd   = document.querySelector('.handle-end');

    if (selectionStartTarget && hStart && hStart.parentElement !== selectionStartTarget) {
        selectionStartTarget.appendChild(hStart);
    }
    if (selectionEndTarget && hEnd && hEnd.parentElement !== selectionEndTarget) {
        selectionEndTarget.appendChild(hEnd);
    }
}

const createHandle = (role, wordClass) => {
    const handle = document.createElement('img');
    handle.classList.add('handle', wordClass);
    applyHandleRole(handle, role);
    handle.draggable = false;
    // Forcer la taille en inline style — bat toute contrainte du parent inline
    handle.style.cssText = 'width:20px!important;height:20px!important;min-width:20px;min-height:20px;';
    return handle;
};

async function onLongPressEnd() {
    if(isLongTouchFix) {
        closeToolbar();

        isSelecting = true;

        const wordClass = selectionStartTarget.classList.contains('word') ? 'word' : 'punctuation';
        const hStart = createHandle('start', wordClass);
        const hEnd = createHandle('end', wordClass);

        // On attache les événements de drag
        initHandleDrag(hStart, true);
        initHandleDrag(hEnd, false);

        selectionEndTarget = selectionStartTarget;
        selectionStartTarget.classList.add('selected');
        selectionStartTarget.appendChild(hStart);
        selectionStartTarget.appendChild(hEnd);

        showSelectedToolbar();
    }
    else {
        selPendingSaves++;
        let longPressGuid = null; // déclaré ici pour rester visible dans finally
        try {
            const { styleIndex: finalStyleIndex, colorIndex: finalColorIndex } = getActiveStyleAndColorIndex(firstLongPressTarget);
    
            let tempBlockRangesElements = tempTokensByGuid.get(currentGuid);
            if (!tempBlockRangesElements) {
                tempBlockRangesElements = new Set(
                    document.querySelectorAll(`[${blockRangeAttr}="${currentGuid}"]`)
                );
                tempTokensByGuid.set(currentGuid, tempBlockRangesElements);
            }

            const finalClass = getStyleClass(finalStyleIndex, finalColorIndex);

            tempBlockRangesElements.forEach(token => {
                // 1. On s'assure que le token principal a la classe et le GUID final
                token.classList.add(finalClass);
                token.setAttribute(blockRangeAttr, currentGuid);

                // 2. On fait de même pour le jumeau dans la loupe s'il existe encore
                const twin = magnifierElementMap.get(token);
                if (twin) {
                    twin.classList.add(finalClass);
                }
            });

            // Tri des tokens pour garantir l'ordre logique (début -> fin)
            let tempArray = Array.from(tempBlockRangesElements).sort((a, b) =>
                a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING ? -1 : 1
            );

            // Annuler : on mémorise les anciens surlignages qui vont être fusionnés dans le nouveau
            const replacedGuids = new Set();
            oldStylesMap.forEach((perToken, token) => {
                if (!tempBlockRangesElements.has(token)) return;
                perToken.forEach(v => { if (v.styleId && v.styleId !== currentGuid) replacedGuids.add(v.styleId); });
            });
            // Capturés AVANT les await : un nouveau geste peut démarrer pendant l'aller-retour avec Flutter
            longPressGuid = currentGuid;
            const gestureLocation = selLocation();
            const gestureMap = selMap();
            const replacedSnapshots = await captureBlockRangeSnapshots([...replacedGuids]);

            // Gestion de la fusion des styles (si on surligne par-dessus un ancien)
            oldStylesMap.forEach((perToken, token) => {
                if (!tempBlockRangesElements.has(token)) return;
                perToken.forEach((value) => {
                    if (value.styleId) {
                        const newClass = getStyleClass(finalStyleIndex, finalColorIndex);
                        const elems = Array.from(
                            document.querySelectorAll(`[${blockRangeAttr}="${value.styleId}"]`)
                        );
                        elems.forEach(el => {
                            removeAllStylesClasses(el);
                            el.classList.add(newClass);
                            el.setAttribute(blockRangeAttr, longPressGuid);
                            tempBlockRangesElements.add(el);
                        });

                        window.webview_plus.callHandler('removeBlockRange', {
                            UserMarkGuid: value.styleId,
                            NewUserMarkGuid: longPressGuid,
                            ShowAlertDialog: false,
                            Location: gestureLocation
                        });
                    }
                });
            });

            oldStylesMap.clear();

            // Les anciens surlignages fusionnés (étendus) font partie du nouveau : on reconstruit la liste des mots,
            // sinon seuls les mots nouvellement sélectionnés étaient envoyés alors que les anciens blocs étaient supprimés.
            tempArray = Array.from(tempBlockRangesElements).sort((a, b) =>
                a === b ? 0 : (a.compareDocumentPosition(b) & Node.DOCUMENT_POSITION_FOLLOWING ? -1 : 1)
            );

            // Affichage de la toolbar à la position du premier mot
            if (SEL_DEBUG) console.log('[JWSEL] onLongPressEnd', { dialog: !!selCtx, mots: tempArray.length, guid: longPressGuid });
            if (tempArray.length > 0) {
                showToolbarBlockRange(tempArray[0], longPressGuid, true);
            }

            // Groupement par paragraphe pour l'envoi Flutter
            const blockRangesToSend = [];
            const rangePInfos = []; // verset/paragraphe de chaque range (même ordre que blockRangesToSend)
            const tokenLocKey = new Map();
            const locKeyOf = (p) => (selCtx && p?.isVerse && p.bookId != null) ? `${p.bookId}_${p.chapterId}` : '-';
            let currentParagraphId = -1; // clé dans paragraphsData (≠ identifiant pour le titre du chapitre)
            let tokensBuffer = [];

            tempArray.forEach(element => {
                const pInfo = getTheFirstTargetParagraph(element);
                if (!pInfo) return;

                const pKey = pInfo.key ?? pInfo.id;
                tokenLocKey.set(element, locKeyOf(pInfo));
                if (pKey !== currentParagraphId) {
                    if (tokensBuffer.length > 0) {
                        const prev = gestureMap.get(currentParagraphId);
                        blockRangesToSend.push(createRangeData(tokensBuffer, prev.id, prev));
                        rangePInfos.push(prev);
                    }
                    currentParagraphId = pKey;
                    tokensBuffer = [element];
                } else {
                    tokensBuffer.push(element);
                }
            });

            // Dernier buffer
            if (tokensBuffer.length > 0) {
                const last = gestureMap.get(currentParagraphId);
                blockRangesToSend.push(createRangeData(tokensBuffer, last.id, last));
                rangePInfos.push(last);
            }

            // Un surlignage appartient à UN seul livre/chapitre : si la sélection en traverse plusieurs, on en fait un par chapitre
            const locGroups = new Map();
            blockRangesToSend.forEach((r, i) => {
                const k = locKeyOf(rangePInfos[i]);
                if (!locGroups.has(k)) locGroups.set(k, { ranges: [], pInfo: rangePInfos[i], guid: null });
                locGroups.get(k).ranges.push(r);
            });
            let gi = 0;
            locGroups.forEach((g, k) => {
                g.guid = gi === 0 ? longPressGuid : generateGuid();
                if (gi > 0) tempArray.forEach(t => { if (tokenLocKey.get(t) === k) t.setAttribute(blockRangeAttr, g.guid); });
                gi++;
            });

            let firstGroup = true;
            for (const g of locGroups.values()) {
                const groupLocation = selLocationFor(g.pInfo);
                if (SEL_DEBUG) console.log('[JWSEL] enregistrement du surlignage', JSON.stringify({ location: groupLocation, ranges: g.ranges }));
                await window.webview_plus.callHandler(
                    'addBlockRanges',
                    g.guid,
                    finalStyleIndex,
                    finalColorIndex,
                    g.ranges,
                    groupLocation
                );
                recordHighlightAdded(g.guid, firstGroup ? replacedSnapshots : []);
                firstGroup = false;
            }

            tempTokensByGuid.delete(longPressGuid);
        } 
        catch (err) {
            console.error('Error in onLongPressEnd:', err);
        } 
        finally {
            selPendingSaves = Math.max(0, selPendingSaves - 1);
            flushDialogRefresh();
            // L'enregistrement Flutter (await ci-dessus) peut durer 1-2 s. Si un NOUVEAU surlignage a démarré entre-temps,
            // on ne doit pas effacer son état (guid, mots de départ, loupe) : il devenait impossible de surligner.
            if (longPressGuid === null || currentGuid === longPressGuid || currentGuid === '') {
                magnifierElementMap.clear();
                currentGuid = '';
                firstLongPressTarget = null;
                lastLongPressTarget = null;
            }
        }
    }
}

// Fonction utilitaire pour formater la donnée vers Flutter
function createRangeData(tokenArray, pid, pData) {
    const { wordAndPunctTokens, isVerse } = pData;
    const tokensInP = tokenArray.filter(t => wordAndPunctTokens.includes(t));
    const startIdx = wordAndPunctTokens.indexOf(tokensInP[0]);
    const endIdx = wordAndPunctTokens.indexOf(tokensInP[tokensInP.length - 1]);

    const offset = selCtx?.tokenOffset || 0;

    return {
        BlockType: isVerse ? 2 : 1,
        Identifier: pid,
        StartToken: Math.min(startIdx, endIdx) + offset,
        EndToken: Math.max(startIdx, endIdx) + offset,
    };
}

function prepareMagnifier() {
    if(isDesktop) return;

    // 1. Nettoyage
    magnifierContent.textContent = '';
    magnifierElementMap.clear();

    // Dialog : l'<article> du dialog actif ; page principale : #article-center
    const articleCenter = selCtx
        ? (selCtx.root.querySelector('article') || selCtx.root)
        : document.getElementById('article-center');
    if (!articleCenter) return;
    const magScrollEl = selScrollEl();
    const magScrollRect = magScrollEl.getBoundingClientRect();

    // 2. Création du conteneur "fantôme" (Ghost)
    // On lui donne le même ID/Classe pour hériter exactement des mêmes styles CSS
    const ghostContainer = document.createElement('div');
    if (!selCtx) ghostContainer.id = articleCenter.id; // pas d'id dupliqué pour un dialog
    ghostContainer.className = articleCenter.className;
    
    // Style pour simuler la zone de l'article sans tout cloner
    ghostContainer.style.cssText = `
        position: absolute;
        top: 0; 
        left: 0;
        width: ${articleCenter.offsetWidth}px;
        height: ${selCtx ? magScrollEl.scrollHeight : articleCenter.scrollHeight}px;
        pointer-events: none;
        background: transparent;
        border: none;
        margin: 0;
        padding: 0;
    `;

    // 3. Clonage sélectif (uniquement les éléments visibles)
    (selCtx ? Array.from(selCtx.map.keys()) : Array.from(visibleParagraphIds)).forEach(id => {
        // Récupération de l'élément réel dans le DOM via l'ID stocké
        // (S'adapte à ta structure data-pid ou id de verset)
        const originalEl = selMap().get(id)?.paragraphs[0];
        
        if (originalEl) {
            const clone = originalEl.cloneNode(true);
            
            // On force le positionnement absolu pour respecter la place originale dans l'article
            clone.style.position = 'absolute';
            if (selCtx) {
                // Dialog : position mesurée par rapport au conteneur qui défile (même repère que updateMagnifier)
                const r = originalEl.getBoundingClientRect();
                clone.style.top = `${r.top - magScrollRect.top + magScrollEl.scrollTop}px`;
                clone.style.left = `${r.left - magScrollRect.left}px`;
                clone.style.width = `${r.width}px`;
            } else {
                clone.style.top = `${originalEl.offsetTop}px`;
                clone.style.left = `${originalEl.offsetLeft}px`;
                clone.style.width = `${originalEl.offsetWidth}px`;
            }
            
            // Important : on s'assure que les marges ne se cumulent pas
            clone.style.margin = getComputedStyle(originalEl).margin;

            // 4. Mapping des tokens (mots/ponctuation) pour la loupe
            const originalTokens = originalEl.querySelectorAll('.word, .punctuation, .escape');
            const clonedTokens = clone.querySelectorAll('.word, .punctuation, .escape');
            
            for (let i = 0; i < originalTokens.length; i++) {
                if (originalTokens[i] && clonedTokens[i]) {
                    magnifierElementMap.set(originalTokens[i], clonedTokens[i]);
                }
            }

            ghostContainer.appendChild(clone);
        }
    });

    // 5. Injection dans la loupe
    magnifierContent.appendChild(ghostContainer);
}

function updateMagnifier(x, y) {
    if (isDesktop) return;
    // handleMove est « throttlé » avec un appel final différé : il pouvait se déclencher APRÈS le relâchement du doigt
    // et réafficher la loupe pour de bon (surtout dans les dialogs, plus lents à mesurer).
    if (!selTouchActive && !isSelectingDrag) return;

    // 1. Position de la bulle sur l'écran (Fixed)
    const offsetX = x - magnifierSize / 2;
    const offsetY = y - magnifierSize + 20; // Positionnée au dessus du doigt

    magnifierWrapper.style.transform = `translate3d(${offsetX}px, ${offsetY}px, 0)`;
    magnifierWrapper.classList.remove("hide");

    // 2. Alignement du contenu INTERNE
    // On doit utiliser le rectangle de pageCenter pour être précis au pixel près
    const magScroll = selScrollEl();
    const rect = magScroll.getBoundingClientRect();
    const scrollY = magScroll.scrollTop;

    const halfW = magnifierSize / 2;
    const halfH = 45 / 2; // Ta hauteur de loupe est de 45px dans ton CSS

    // On calcule la position relative du toucher par rapport au haut du contenu total
    // (Position du doigt dans le viewport) - (Position du conteneur) + (Scroll accumulé)
    const relativeX = (x - rect.left) * zoomFactor;
    const relativeY = (y - rect.top + scrollY + 20) * zoomFactor;

    const moveX = halfW - relativeX;
    const moveY = halfH - relativeY;

    if (magnifierContent) {
        const target = magnifierContent.firstElementChild;
        if (target) {
            target.style.transformOrigin = '0 0';
            // On utilise translate3d pour la performance
            target.style.transform = `translate3d(${moveX}px, ${moveY}px, 0) scale(${zoomFactor})`;
        }
    }
}

function hideMagnifier() {
    if (isDesktop) return;
    if (magnifierWrapper.classList.contains("hide")) return;
    magnifierWrapper.classList.add("hide");
}

// Votre fonction actuelle est la bonne méthode.
// ─── Un surlignage ne peut pas déborder sur un autre verset (page ET dialogs) ─────
// Clé du verset d'un élément (null hors verset : publications, titres...)
// Dans un dialog, les versets d'une MÊME référence (ex. « Matthieu 28:19, 20 ») forment un groupe qu'on peut
// surligner d'un coup ; une autre référence (ex. « Marc 13:10 ») est un groupe à part.
// Dans la page principale, la limite reste le verset.
let _selGroupCounter = 0;
// true  : un surlignage peut couvrir plusieurs versets (un blockRange par verset est envoyé à Flutter)
// false : ancien comportement, le surlignage reste limité au verset où il a commencé
const ALLOW_MULTI_VERSE_SELECTION = true;
function verseGroupElOf(el) {
    const v = el?.closest?.('.v[id]');
    if (!v) return null;
    const dlg = v.closest('.article-dialog');
    if (!dlg) return null;
    return v.closest('.main-verse-focus, .neighbor-verse') || dlg;
}
function verseKeyOf(el) {
    const v = el?.closest?.('.v[id]');
    if (!v) return null;
    const g = verseGroupElOf(el);
    if (g) {
        if (!g.dataset.selGroup) g.dataset.selGroup = 'g' + (++_selGroupCounter);
        return g.dataset.selGroup;
    }
    return v.id.split('-').slice(0, 3).join('-');
}

// Tous les éléments .v d'un même verset (un verset peut être découpé en plusieurs .v)
function versesElementsOf(el) {
    const key = verseKeyOf(el);
    if (!key) return [];
    const group = verseGroupElOf(el);
    if (group) return Array.from(group.querySelectorAll('.v[id]'));
    const root = el.closest('article') || document;
    return Array.from(root.querySelectorAll('.v[id]')).filter(v => v.id === key || v.id.startsWith(key + '-'));
}

// Renvoie `candidate` s'il est dans le même verset que `anchor`, sinon le mot du verset de `anchor`
// le plus proche dans la direction du glissement (dernier mot si on va vers la fin, premier sinon).
function clampToAnchorVerse(anchor, candidate) {
    if (ALLOW_MULTI_VERSE_SELECTION) return candidate;   // plusieurs versets surlignables d'un coup
    if (!anchor || !candidate) return candidate;
    const kA = verseKeyOf(anchor), kC = verseKeyOf(candidate);
    if (!kA || !kC || kA === kC) return candidate;

    const tokens = versesElementsOf(anchor).flatMap(v => Array.from(v.querySelectorAll('.word, .punctuation')));
    if (tokens.length === 0) return anchor;
    const forward = !!(anchor.compareDocumentPosition(candidate) & Node.DOCUMENT_POSITION_FOLLOWING);
    return forward ? tokens[tokens.length - 1] : tokens[0];
}

function getTheFirstTargetParagraph(target) {
    if (!target) return null;

    // Dialog (extrait, verset...) : on retrouve le paragraphe dans la table du dialog actif
    if (selCtx) {
        const el = target.nodeType === Node.ELEMENT_NODE ? target : target.parentElement;
        if (!el) return null;
        for (const p of selCtx.map.values()) {
            if (p.paragraphs.some(x => x === el || x.contains(el))) return p;
        }
        return null;
    }

    // SÉCURITÉ : Si on touche un élément dans un dialogue, on ignore.
    // Ajuste '.dialog-content' ou '.modal' selon ta classe CSS.
    if (target.closest('.dialog-content') || target.closest('[role="dialog"]')) {
        return null;
    }

    let targetIdValue = null;

    // Titre du chapitre (Bible) : paragraphe à part, clé 't<id>'
    const titleBlock = target.closest('[data-block-key]');
    if (titleBlock) return selMap().get(titleBlock.dataset.blockKey) ?? null;

    // On ne cherche que dans l'article principal (versets ou paragraphes)
    const verse = target.closest('.v[id]');
    if (verse) {
        targetIdValue = verse.id.split('-')[2];
    } else {
        const paragraph = target.closest('[data-pid]');
        if (paragraph) {
            targetIdValue = paragraph.getAttribute('data-pid');
        }
    }

    if (targetIdValue) {
        const targetIdInt = parseInt(targetIdValue, 10);
        if (selMap().has(targetIdInt)) {
            return selMap().get(targetIdInt);
        }
    }
    return null;
}

function getAllWords() {
    let allTokens = [];

    // Parcourir tous les paragraphes dans la Map
    selMap().forEach(paragraphData => {
        allTokens = allTokens.concat(paragraphData.wordAndPunctTokens.filter(t => t.classList.contains('word')));
    });

    return allTokens;
}

function getAllWordsAndPuncts() {
    let allTokens = [];

    // Parcourir tous les paragraphes dans la Map
    selMap().forEach(paragraphData => {
        // Ajouter les wordAndPunctTokens de chaque paragraphe
        allTokens = allTokens.concat(paragraphData.wordAndPunctTokens);
    });

    return allTokens;
}

function getAllWordsPunctsAndEscape() {
    let allTokens = [];

    // Parcourir tous les paragraphes dans la Map
    selMap().forEach(paragraphData => {
        // Ajouter les wordAndPunctTokens de chaque paragraphe
        allTokens = allTokens.concat(paragraphData.allTokens);
    });

    return allTokens;
}

function ensureParagraphIndexed(paragraphData) {
    if (!paragraphData || paragraphData.allTokens) return;

    const tokens = paragraphData.paragraphs.flatMap(el =>
        Array.from(el.querySelectorAll('.word, .punctuation'))
    );
    
    paragraphData.allTokens = tokens;
    paragraphData.wordAndPunctTokens = tokens.filter(t => 
        t.classList.contains('word') || t.classList.contains('punctuation')
    );
    
    const indexMap = new Map();
    tokens.forEach((t, i) => indexMap.set(t, i));
    paragraphData.indexInAll = indexMap;
}

function fetchAllParagraphsOfTheArticle(article, isVerseDialog = false) {
    const paragraphsDataMap = new Map();
    const fetchedParagraphs = fetchAllParagraphs(article);
    const indexedTokens = indexTokensOptimized(fetchedParagraphs);

    fetchedParagraphs.forEach(group => {
        const tokens = indexedTokens.get(group.paragraphs);

        const uniqueKey = group.key ?? (isVerseDialog && group.chapterId 
            ? `${group.bookId ?? ''}_${group.chapterId}_${group.id}` 
            : group.id);

        paragraphsDataMap.set(uniqueKey, {
            paragraphs: group.paragraphs,
            chapterId: group.chapterId || null,
            bookId: group.bookId ?? null,
            id: group.id,
            key: uniqueKey,
            isTitle: group.isTitle === true,
            isVerse: group.isVerse,
            allTokens: tokens.allTokens,
            wordAndPunctTokens: tokens.wordAndPunctTokens,
            indexInAll: tokens.indexInAll 
        });
    });

    if(article === document.getElementById("article-center")) {
        observeParagraphs(paragraphsDataMap);
    }

    return paragraphsDataMap;
}

function fetchAllParagraphs(article) {
    const finalList = [];
    const verses = Array.from(article.querySelectorAll('.v[id]'));

    if (verses.length > 0) {
        const grouped = {};

        verses.forEach(verse => {
            const parts = verse.id.split('-'); 
            const chapterId = parts[1];
            const verseNumber = parts[2];
            // Clé = livre-chapitre-verset : un dialog peut montrer Ps 66:3 et Ps 94:3 (ou un autre livre), sans les fusionner
            const verseUniqueKey = `${parts[0]}-${chapterId}-${verseNumber}`;

            if (!grouped[verseUniqueKey]) {
                grouped[verseUniqueKey] = {
                    chapterId: chapterId,
                    bookId: parseInt(String(parts[0]).replace(/\D/g, ''), 10),
                    verseNumber: verseNumber,
                    paragraphs: []
                };
            }
            grouped[verseUniqueKey].paragraphs.push(verse);
        });

        // Titre du chapitre (ex. « GENÈSE » : <h1 data-pid="1">) : un PARAGRAPHE (BlockType 1) à part des versets.
        // Clé 't<id>' pour ne pas être confondu avec le verset du même numéro (BlockType 2).
        const titleEl = (article.id === 'article-center') ? article.querySelector('header [data-pid]') : null;
        const titlePid = titleEl ? parseInt(titleEl.getAttribute('data-pid'), 10) : NaN;
        if (titleEl && !isNaN(titlePid)) {
            titleEl.dataset.blockKey = `t${titlePid}`;
            finalList.push({
                paragraphs: [titleEl],
                id: titlePid,
                key: `t${titlePid}`,
                isVerse: false,
                isTitle: true
            });
        }

        Object.entries(grouped).forEach(([id, data]) => {
            data.paragraphs.sort((a, b) => {
                return parseInt(a.id.split('-')[3], 10) - parseInt(b.id.split('-')[3], 10);
            });

            finalList.push({
                paragraphs: data.paragraphs,
                chapterId: parseInt(data.chapterId, 10),
                bookId: isNaN(data.bookId) ? null : data.bookId,
                id: parseInt(data.verseNumber, 10),
                isVerse: true
            });
        });
    } 
    else {
        const paras = Array.from(article.querySelectorAll('[data-pid]'));
        paras.forEach(p => {
            const pid = p.getAttribute('data-pid');

            finalList.push({
                paragraphs: [p],
                id: parseInt(pid, 10),
                isVerse: false
            });
        });
    }

    return finalList;
}

function indexTokensOptimized(groups) {
    const map = new Map();
    
    groups.forEach(group => {
        const p = group.paragraphs;
        
        const allTokens = [];
        p.forEach(el => {
            const tokens = el.querySelectorAll('.word, .punctuation');
            allTokens.push(...tokens);
        });
        
        const wordAndPunctTokens = [];
        const indexInAll = new Map();
        
        for (let i = 0; i < allTokens.length; i++) {
            const token = allTokens[i];
            indexInAll.set(token, i);
            
            if (token.classList.contains('word') || token.classList.contains('punctuation')) {
                wordAndPunctTokens.push(token);
            }
        }

        map.set(p, {
            allTokens,
            wordAndPunctTokens,
            indexInAll
        });
    });
    
    return map;
}

// Navigation vers l'année adjacente (texte du jour) : charge les textes de l'année adjacente sans changer de page
// Si la publication n'est pas téléchargée, Flutter affiche un dialog de téléchargement
async function navigateToAdjacentYear(direction) {
    console.log(`[DailyText] navigateToAdjacentYear(${direction}) - currentIndex=${currentIndex}, maxIndex=${maxIndex}, hasNextYear=${hasNextYear}, hasPreviousYear=${hasPreviousYear}`);

    // Vérifier qu'on est à la limite ET qu'une année adjacente existe
    const canNavigateNext = direction === 'next' && hasNextYear;
    const canNavigatePrev = direction === 'previous' && hasPreviousYear;

    if (!canNavigateNext && !canNavigatePrev) {
        console.log(`[DailyText] Navigation bloquée: canNavigateNext=${canNavigateNext}, canNavigatePrev=${canNavigatePrev}`);
        return false;
    }

    try {
        // Appeler Flutter pour charger les textes de l'année adjacente
        const result = await window.webview_plus.callHandler('loadAdjacentYearTexts', direction);

        // Si un nettoyage a eu lieu (publication supprimée), mettre à jour l'état
        if (result && result.cleaned) {
            console.log('[DailyText] Nettoyage effectué - mise à jour des indices');
            cachedPages = {};
            maxIndex = result.newMaxIndex;
            currentIndex = result.newCurrentIndex;
            if (result.hasNextYear !== undefined) hasNextYear = result.hasNextYear;
            if (result.hasPreviousYear !== undefined) hasPreviousYear = result.hasPreviousYear;

            // Recharger la page courante pour refléter le nouvel état
            await loadPages(currentIndex);
        }

        if (result && result.success) {
            // Mettre à jour maxIndex avec les nouveaux textes chargés
            const oldMaxIndex = maxIndex;
            maxIndex = result.newMaxIndex;

            // Si année précédente, l'index courant a été décalé
            if (direction === 'previous' && result.newCurrentIndex !== undefined) {
                // Invalider le cache pour les anciens indices (tout est décalé)
                cachedPages = {};
                currentIndex = result.newCurrentIndex;
            } else if (direction === 'next') {
                // Invalider le cache pour les nouveaux indices (pages après oldMaxIndex)
                for (let i = oldMaxIndex; i <= maxIndex; i++) {
                    delete cachedPages[i];
                }
            }

            // Mettre à jour hasNextYear/hasPreviousYear avec les nouvelles infos
            if (result.hasNextYear !== undefined) hasNextYear = result.hasNextYear;
            if (result.hasPreviousYear !== undefined) hasPreviousYear = result.hasPreviousYear;

            // Continuer la navigation vers la page adjacente
            if (direction === 'next') {
                changePage('right');
            } else {
                changePage('left');
            }
            return true;
        } else {
            // Échec : pas téléchargé ou annulé
            console.log('Navigation vers l\'année adjacente annulée:', result?.reason);
            return false;
        }
    } catch (e) {
        console.error('Erreur lors de la navigation vers l\'année adjacente:', e);
        return false;
    }
}

// Vérifie si on peut naviguer (dans l'année courante ou vers une année adjacente)
function canNavigate(direction) {
    if (direction === 'right' || direction === 'next') {
        return currentIndex < maxIndex || hasNextYear;
    } else if (direction === 'left' || direction === 'previous') {
        return currentIndex > 0 || hasPreviousYear;
    }
    return false;
}

async function changePage(direction) {
    isNavigating = true;
    saveBaseScrollNow();
    try {
        const currentPage = container.children[1];
        const zoomTarget = currentPage?.querySelector('.zoomable-content');
        // Page quittée : l'image revient à l'échelle 1 et le défilement natif est rétabli
        resetImageZoom(zoomTarget);
        scale = 1;
        posX = 0;
        posY = 0;
        edgeForceX = 0;

        container.style.transition = "transform 0.25s cubic-bezier(0.2, 0, 0, 1)";

        if (direction === 'right') {
            closeToolbar();
            currentTranslate = -66.6668;
            container.style.transform = "translateX(-66.6668%)";
            
            setTimeout(async () => {
                currentIndex++;
                // 1. Recharger le DOM (la page de droite devient la page centrale)
                skipPageFade = true;
                try { await loadPages(currentIndex); } catch (err) { console.error('loadPages:', err); } finally { skipPageFade = false; } 
                
                // 2. Remettre instantanément le conteneur au centre (-100%) sans animation
                container.style.transition = "none";
                currentTranslate = -33.3334;
                container.style.transform = "translateX(-33.3334%)";
                
                isNavigating = false;
            }, 250); // Aligné sur la durée de la transition CSS (0.25s)
        } 
        else if (direction === 'left') {
            closeToolbar();
            currentTranslate = 0;
            container.style.transform = "translateX(0%)";
            
            setTimeout(async () => {
                currentIndex--;
                // 1. Recharger le DOM (la page de gauche devient la page centrale)
                skipPageFade = true;
                try { await loadPages(currentIndex); } catch (err) { console.error('loadPages:', err); } finally { skipPageFade = false; }
                
                // 2. Remettre instantanément le conteneur au centre (-100%) sans animation
                container.style.transition = "none";
                currentTranslate = -33.3334;
                container.style.transform = "translateX(-33.3334%)";
                
                isNavigating = false;
            }, 250);
        } else {
            // Rétablir la page centrale en cas de direction invalide
            container.style.transition = "transform 0.2s ease-out";
            container.style.transform = `translateX(${currentTranslate}%)`;
            isNavigating = false;
        }
    } catch (error) {
        console.error('Error in changePage function:', error);
    }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ZOOM DES IMAGES (pages en mode image) — réécrit de A à Z, même principe que PdfView.js
//
//  • MODE SCROLL (zoom = 1) : la page défile en NATIF. Le JS ne fait que le swipe de page.
//  • MODE ZOOM (zoom > 1)   : l'image est réellement agrandie (largeur = zoom x 100 %), donc toujours nette.
//      - Écran tactile : le défilement natif de la page est figé (overflow hidden + touch-action none) et le
//        doigt fait défiler la page par le code (scrollLeft / scrollTop), avec élan. Le navigateur borne
//        lui-même le défilement : impossible de sortir des bords de l'image.
//      - PC : les barres de défilement natives restent ; glisser à la souris déplace aussi l'image.
//  • Double-tap / double-clic : x2,5 sur le point tapé  <->  retour à 1 (mode scroll).
//  • Pinch à 2 doigts : zoom ; relâché sous x1,15 -> retour animé à 1 (mode scroll).
//  • Ctrl + molette / pinch du pavé tactile (PC) : zoom sous le curseur.
//  • Sécurités WebView : doigts « fantômes » ignorés, paire de doigts la plus écartée pour le pinch,
//    pinch sans fin refermé automatiquement, défilement par le code quand le navigateur ne le fait pas.
// ═══════════════════════════════════════════════════════════════════════════
const MIN_IMAGE_ZOOM = 1;
const MAX_IMAGE_ZOOM = 5;
const DOUBLE_TAP_ZOOM = 2.5;
const ZOOM_EXIT_THRESHOLD = 1.15;

let imageZoom = 1;          // échelle de l'image zoomée
let zoomedEl = null;        // .zoomable-content actuellement zoomée
let zoomLocked = false;     // mode zoom tactile : défilement natif de la page figé
let zoomAnimFrame = 0;      // animation de zoom en cours (double-tap, retour à 1)
let zoomAnimFinish = null;  // termine l'animation en cours tout de suite
let panInertiaFrame = 0;    // élan d'un défilement fait par le code

function getCurrentZoomableContent() {
    const currentPage = container.children[1];
    return currentPage?.querySelector('.zoomable-content');
}

function getZoomScale(el) {
    return el && el === zoomedEl ? imageZoom : 1;
}

function isImageZoomed(el) {
    return !!el && el === zoomedEl && imageZoom > MIN_IMAGE_ZOOM + 0.001;
}

/** true si la page est en mode zoom tactile (son défilement natif est figé). Utilisé par le surlignage. */
function isPageZoomLocked() {
    return zoomLocked;
}

/** Zoom sur une image : masque les barres comme lors d'un défilement vers le bas (plein écran mobile). */
function hideControlsForZoom() {
    if (isDesktop || !isFullscreenMode || !controlsVisible) return;
    try {
        window.webview_plus.callHandler('onScroll', pageCenter.scrollTop, 'down');
    } catch (_) {}
    controlsVisible = false;
    directionChangePending = false;
    if (pageCenter.id === 'page-center' && typeof showFloatingButton === 'function') showFloatingButton();
}

/**
 * Taille réelle de l'image : largeur = z x 100 % de son conteneur, via la variable CSS --zoom
 * (DocumentStyle.css : .zoomable-content { width: calc(100% * var(--zoom, 1)) !important }).
 * Zoomé : .svg-wrapper-container.is-zoomed (CSS) laisse déborder l'image et l'aligne à gauche, pour que la page
 * puisse défiler sur toute sa largeur. Pas de classe .image-zoomed sur la page : c'est le JS qui la fait défiler.
 */
function applyImageZoomLayout(el, z) {
    const wrapper = el.parentElement;
    const zoomed = z > MIN_IMAGE_ZOOM + 0.001;
    el.style.setProperty('--zoom', zoomed ? String(z) : '1');
    el.dataset.scale = String(zoomed ? z : 1);
    el.style.transform = '';
    el.classList.remove('is-zoomed', 'is-gesture');
    pageCenter.classList.remove('image-zoomed');
    if (wrapper) {
        wrapper.classList.toggle('is-zoomed', zoomed);
        wrapper.style.overflow = zoomed ? 'visible' : '';
    }
}

/** Met le verrou du défilement natif en accord avec le zoom courant (écran tactile seulement). */
function syncZoomLock() {
    const want = !isDesktop && imageZoom > MIN_IMAGE_ZOOM + 0.001 && !!zoomedEl;
    zoomLocked = want;
    if (want) {
        pageCenter.style.overflow = 'hidden';
        pageCenter.style.touchAction = 'none';
    } else {
        pageCenter.style.overflow = '';
        pageCenter.style.overflowX = '';
        pageCenter.style.overflowY = 'auto';   // la page doit TOUJOURS pouvoir défiler verticalement
        pageCenter.style.touchAction = '';
        stopPanInertia();
    }
}

/**
 * Filet de sécurité : image au zoom minimum, aucun geste en cours -> jamais de verrou résiduel (overflow hidden /
 * touch-action none posés pendant un pincement dont la fin a été perdue). Sans lui la page ne défilait plus du tout
 * après un dézoom complet. Retourne true si un verrou résiduel vient d'être levé.
 */
function healPageScrollLock() {
    if (isDesktop || typeof pageCenter === 'undefined' || !pageCenter) return false;
    if (zoomAnimFrame || isZooming || isLongPressing || isSelecting) return false;
    if (imageZoom > MIN_IMAGE_ZOOM + 0.001) return false;
    const stuck = zoomLocked || pageCenter.style.overflow === 'hidden' || pageCenter.style.touchAction === 'none';
    if (!stuck) return false;
    zoomedEl = null;
    syncZoomLock();
    return true;
}

/** Point de l'image (fractions 0..1) sous (cx, cy) : valable avant ET après un changement d'échelle. */
function captureImageAnchor(el, cx, cy) {
    const r = el.getBoundingClientRect();
    return {
        fx: r.width ? (cx - r.left) / r.width : 0.5,
        fy: r.height ? (cy - r.top) / r.height : 0.5,
    };
}

/** Fait défiler la page pour que le point mémorisé revienne sous (cx, cy) (borné par le navigateur). */
function applyImageAnchor(el, a, cx, cy) {
    const r = el.getBoundingClientRect();
    pageCenter.scrollLeft += (r.left + a.fx * r.width) - cx;
    pageCenter.scrollTop += (r.top + a.fy * r.height) - cy;
}

/**
 * Zoom [z] de l'image [el], en gardant le point [anchor] (ou celui sous (cx, cy)) sous (cx, cy).
 */
function setImageZoom(el, z, cx, cy, anchor) {
    if (!el) return;
    z = Math.min(MAX_IMAGE_ZOOM, Math.max(MIN_IMAGE_ZOOM, z));
    if (zoomedEl && zoomedEl !== el) resetImageZoom(zoomedEl);
    const a = anchor || captureImageAnchor(el, cx, cy);
    zoomedEl = el;
    imageZoom = z;
    scale = z;
    applyImageZoomLayout(el, z);
    if (z <= MIN_IMAGE_ZOOM + 0.001) pageCenter.scrollLeft = 0;
    applyImageAnchor(el, a, cx, cy);
    if (z > MIN_IMAGE_ZOOM + 0.001) hideControlsForZoom();
    if (!isZooming) syncZoomLock();   // pendant un pinch, le verrou est remis à la fin du geste
    if (z <= MIN_IMAGE_ZOOM + 0.001) zoomedEl = null;
}

/** Remet l'image à l'échelle 1 immédiatement (changement de page...). */
function resetImageZoom(el) {
    cancelZoomAnimation();
    stopPanInertia();
    if (el) applyImageZoomLayout(el, 1);
    if (!el || el === zoomedEl) {
        zoomedEl = null;
        imageZoom = 1;
        scale = 1;
        isZooming = false;
        syncZoomLock();
        pageCenter.scrollLeft = 0;
    }
}

function stopPanInertia() {
    if (panInertiaFrame) { cancelAnimationFrame(panInertiaFrame); panInertiaFrame = 0; }
}

/** Élan après un défilement fait par le code (vitesse du doigt en px/ms). S'arrête net contre un bord. */
function startPanInertia(vx, vy) {
    stopPanInertia();
    if (Math.hypot(vx, vy) < 0.05) return;
    const decayPerMs = zoomLocked ? 0.995 : 0.997;
    let px = pageCenter.scrollLeft, py = pageCenter.scrollTop;
    let last = performance.now();
    const step = (now) => {
        const dt = Math.min(32, now - last);
        last = now;
        px -= vx * dt;
        py -= vy * dt;
        pageCenter.scrollLeft = px;
        pageCenter.scrollTop = py;
        if (Math.abs(pageCenter.scrollLeft - px) > 1) { px = pageCenter.scrollLeft; vx = 0; }
        if (Math.abs(pageCenter.scrollTop - py) > 1) { py = pageCenter.scrollTop; vy = 0; }
        const decay = Math.pow(decayPerMs, dt);
        vx *= decay; vy *= decay;
        if (Math.hypot(vx, vy) < 0.02) { panInertiaFrame = 0; return; }
        panInertiaFrame = requestAnimationFrame(step);
    };
    panInertiaFrame = requestAnimationFrame(step);
}

function cancelZoomAnimation() {
    if (zoomAnimFrame) cancelAnimationFrame(zoomAnimFrame);
    zoomAnimFrame = 0;
    zoomAnimFinish = null;
}

/** Termine immédiatement l'animation de zoom en cours. */
function finishZoomAnimation() {
    if (zoomAnimFinish) zoomAnimFinish();
}

/**
 * Zoom animé vers [target] : le point de l'image sous (fromX, fromY) glisse vers (toX, toY).
 */
function animateImageZoom(el, target, fromX, fromY, toX, toY, duration = 240) {
    if (!el) return;
    cancelZoomAnimation();
    stopPanInertia();
    const z0 = getZoomScale(el);
    const anchor = captureImageAnchor(el, fromX, fromY);
    const t0 = performance.now();
    const apply = (k) => setImageZoom(el, z0 + (target - z0) * k, fromX + (toX - fromX) * k, fromY + (toY - fromY) * k, anchor);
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

/** Double-tap / double-clic : mode scroll <-> mode zoom. */
function toggleImageZoomAt(el, cx, cy) {
    if (!el) return;
    if (isImageZoomed(el)) {
        animateImageZoom(el, MIN_IMAGE_ZOOM, cx, cy, cx, cy);
    } else {
        const v = pageCenter.getBoundingClientRect();
        animateImageZoom(el, DOUBLE_TAP_ZOOM, cx, cy, v.left + v.width / 2, v.top + v.height / 2);
    }
}

function getHorizontalScrollParent(el) {
    while (el && el !== container) {
        const style = window.getComputedStyle(el);
        const overflowX = style.getPropertyValue('overflow-x');
        const isScrollable = (overflowX === 'auto' || overflowX === 'scroll');

        if (isScrollable && el.scrollWidth > el.clientWidth) {
            return el;
        }
        el = el.parentElement;
    }
    return null;
}

function setupContainerListeners() {
    let lastTouchTime = 0;              // pour ignorer les événements souris simulés après un toucher
    let lastTap = 0, lastTapX = 0, lastTapY = 0;
    let tapStartX = 0, tapStartY = 0, tapT0 = 0, tapMulti = false, tapMoved = false;

    // ── Doigts fantômes (relâchement jamais transmis par la WebView) ──
    const STALE_TOUCH_MS = 400;
    const touchLastSeen = new Map();
    const ignoredTouches = new Set();
    const liveTouches = (list) => touchesWithin(list, container).filter(t => !ignoredTouches.has(t.identifier));
    const pruneIgnored = (list) => {
        const present = new Set(Array.from(list || []).map(t => t.identifier));
        ignoredTouches.forEach(id => { if (!present.has(id)) ignoredTouches.delete(id); });
    };

    let pinch = null;                   // { el, ids, d0, z0, anchor, mx, my }
    let pinchFrame = 0, pinchPending = null;
    let touchPan = null;                // déplacement à un doigt en mode zoom
    let manualScroll = null;            // défilement fait par le code en mode scroll

    const restoreCarousel = (transition = "transform 0.2s ease-out") => {
        container.style.transition = transition;
        container.style.transform = `translateX(${currentTranslate}%)`;
    };
    const resetGestureFlags = () => {
        isZooming = false; isPanning = false; isDragging = false; gestureWasPinch = false;
        isScrollLocked = false; isVerticalScroll = false; edgeForceX = 0;
    };

    const pinchInfo = (a, b) => ({
        d: Math.hypot(a.clientX - b.clientX, a.clientY - b.clientY) || 1,
        mx: (a.clientX + b.clientX) / 2,
        my: (a.clientY + b.clientY) / 2,
    });

    // Paire la plus écartée (un pointeur dupliqué au même endroit qu'un doigt n'est jamais pris pour un pinch)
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

    // Chien de garde : pinch dont la fin n'arrive jamais (0,6 s dézoomé au minimum, 1,5 s sinon)
    let pinchWatchdog = 0;
    const armPinchWatchdog = () => {
        clearTimeout(pinchWatchdog);
        const delay = imageZoom < ZOOM_EXIT_THRESHOLD ? 600 : 1500;
        pinchWatchdog = setTimeout(() => {
            if (!pinch) return;
            endPinch();
            finishZoomAnimation();
            resetGestureFlags();
        }, delay);
    };

    const startPinch = (el, a, b) => {
        cancelZoomAnimation();
        stopPanInertia();
        touchPan = null;
        manualScroll = null;
        const p = pinchInfo(a, b);
        pinch = {
            el, ids: [a.identifier, b.identifier], d0: p.d, z0: getZoomScale(el),
            anchor: captureImageAnchor(el, p.mx, p.my), mx: p.mx, my: p.my,
        };
        isZooming = true;
        gestureWasPinch = true;
        isDragging = false;
        // Deux doigts = zoom uniquement : défilement natif coupé tout de suite
        pageCenter.style.overflow = 'hidden';
        armPinchWatchdog();
    };

    const flushPinch = () => {
        if (pinchFrame) { cancelAnimationFrame(pinchFrame); pinchFrame = 0; }
        const q = pinchPending;
        pinchPending = null;
        if (q && pinch) {
            pinch.mx = q.mx; pinch.my = q.my;
            setImageZoom(pinch.el, q.zoom, q.mx, q.my, pinch.anchor);
        }
    };

    /** Fin du pinch. Dézoomé (quasi) au minimum : retour animé à 1 puis mode scroll natif. */
    const endPinch = () => {
        clearTimeout(pinchWatchdog);
        if (!pinch) return;
        flushPinch();
        const { el, mx, my } = pinch;
        pinch = null;
        isZooming = false;
        if (getZoomScale(el) < ZOOM_EXIT_THRESHOLD) {
            animateImageZoom(el, MIN_IMAGE_ZOOM, mx, my, mx, my, 200);
        } else {
            syncZoomLock();
        }
    };

    const startTouchPan = (t) => {
        stopPanInertia();
        touchPan = {
            id: t.identifier, x: t.clientX, y: t.clientY, t: performance.now(),
            px: pageCenter.scrollLeft, py: pageCenter.scrollTop, vx: 0, vy: 0, moved: false,
        };
        isPanning = true;
        isDragging = false;
    };

    const startManualScroll = (t) => {
        manualScroll = {
            id: t.identifier, x: t.clientX, y: t.clientY, top: pageCenter.scrollTop,
            ly: t.clientY, t: performance.now(), vy: 0, moved: false,
        };
    };

    // --- TOUCH START ---
    container.addEventListener('touchstart', (e) => {
        lastTouchTime = Date.now();
        const now = performance.now();
        const fresh = new Set();
        for (const t of e.changedTouches) { touchLastSeen.set(t.identifier, now); fresh.add(t.identifier); }
        pruneIgnored(e.touches);
        for (const t of e.touches) {
            if (fresh.has(t.identifier) || ignoredTouches.has(t.identifier)) continue;
            if (now - (touchLastSeen.get(t.identifier) ?? -Infinity) > STALE_TOUCH_MS) ignoredTouches.add(t.identifier);
        }
        let tl = liveTouches(e.touches);
        const liveIds = new Set(tl.map(t => t.identifier));

        // Geste précédent jamais terminé (touchend perdu) : on le clôt
        if (pinch && !pinch.ids.every(id => liveIds.has(id))) endPinch();
        if (touchPan && !liveIds.has(touchPan.id)) touchPan = null;
        manualScroll = null;
        stopPanInertia();
        if (tl.length === 0) return;

        // Verrou de défilement resté posé alors que l'image est dézoomée : on le lève, et CE geste (que le navigateur
        // ne défilera pas, le verrou étant décidé au toucher) est défilé par le code.
        const healedLock = !pinch && tl.length === 1 && healPageScrollLock();

        const zoomTarget = getCurrentZoomableContent();
        // Pointeurs confondus (doublon) : un seul doigt
        if (tl.length >= 2 && !pinch && !pickPinchPair(tl)) tl = [tl[0]];

        const zoomGesture = zoomTarget && (tl.length >= 2 || isImageZoomed(zoomTarget) || zoomAnimFrame);
        if (zoomGesture && isLongPressing && !isSelecting) setLongPressing(false);   // appui long « fantôme » libéré
        else if (isLongPressing || isSelecting) return;

        // ── 2 doigts sur une page image : PINCH ──
        if (tl.length >= 2 && zoomTarget) {
            if (e.cancelable) e.preventDefault();
            tapMulti = true;
            lastTap = 0;
            if (pinch) return;   // doigt supplémentaire : on garde les 2 déjà suivis
            const pair = pickPinchPair(tl);
            startPinch(zoomTarget, pair[0], pair[1]);
            restoreCarousel();   // un swipe de page commencé est annulé
            return;
        }

        // 1 doigt
        tapMulti = tl.length >= 2;
        tapMoved = false;
        tapT0 = Date.now();
        tapStartX = tl[0].clientX;
        tapStartY = tl[0].clientY;
        startX = tl[0].clientX;
        startY = tl[0].clientY;

        // Animation de zoom en cours : terminée tout de suite. Si elle ramenait au mode scroll, CE geste ne sera
        // pas défilé par le navigateur (la page était figée au toucher) : le code s'en charge.
        if (zoomAnimFrame) {
            const wasLocked = zoomLocked;
            finishZoomAnimation();
            if (wasLocked && !zoomLocked) { startManualScroll(tl[0]); isDragging = false; return; }
        }

        if (healedLock && !zoomLocked) { startManualScroll(tl[0]); isDragging = false; return; }

        // ── MODE ZOOM : le doigt fait défiler l'image ──
        if (zoomLocked) {
            startTouchPan(tl[0]);
            return;
        }

        // ── MODE SCROLL ──
        // Un doigt FANTÔME (immobile, relâchement jamais reçu) encore « posé » : le navigateur ne défile pas,
        // le code le fait. Un simple doublon du doigt (qui le suit) ne bloque pas le défilement natif : rien à faire.
        const hasGhost = Array.from(e.touches).some(t => ignoredTouches.has(t.identifier));
        if (hasGhost && !isLongPressing && !isSelecting) startManualScroll(tl[0]);

        if (isBlockingHorizontallyMode) { isDragging = false; return; }

        touchStartElement = e.target;
        isScrollLocked = false;
        isVerticalScroll = false;
        edgeForceX = 0;
        isZooming = false;
        isPanning = false;
        isDragging = true;
        gestureWasPinch = false;
        container.style.transition = "none";
    }, { passive: false });

    // --- TOUCH MOVE ---
    container.addEventListener('touchmove', (e) => {
        const now = performance.now();
        for (const t of e.changedTouches) touchLastSeen.set(t.identifier, now);
        const tl = liveTouches(e.touches);
        if (tl.length === 0) return;
        const t0 = tl[0];
        if (Math.hypot(t0.clientX - tapStartX, t0.clientY - tapStartY) > 10) tapMoved = true;

        // 1. PINCH
        if (pinch) {
            if (e.cancelable) e.preventDefault();
            const a = tl.find(t => t.identifier === pinch.ids[0]);
            const b = tl.find(t => t.identifier === pinch.ids[1]);
            if (!a || !b) return;
            const p = pinchInfo(a, b);
            pinchPending = { zoom: pinch.z0 * (p.d / pinch.d0), mx: p.mx, my: p.my };
            if (!pinchFrame) pinchFrame = requestAnimationFrame(() => { pinchFrame = 0; flushPinch(); });
            armPinchWatchdog();
            return;
        }

        // 2. MODE ZOOM : déplacement au doigt
        if (touchPan) {
            if (e.cancelable) e.preventDefault();
            const t = tl.find(x => x.identifier === touchPan.id);
            if (!t) return;
            const dx = t.clientX - touchPan.x;
            const dy = t.clientY - touchPan.y;
            const dt = Math.max(1, now - touchPan.t);
            if (tapMoved) touchPan.moved = true;
            touchPan.px -= dx;
            touchPan.py -= dy;
            pageCenter.scrollLeft = touchPan.px;
            pageCenter.scrollTop = touchPan.py;
            if (Math.abs(pageCenter.scrollLeft - touchPan.px) > 1) touchPan.px = pageCenter.scrollLeft;
            if (Math.abs(pageCenter.scrollTop - touchPan.py) > 1) touchPan.py = pageCenter.scrollTop;
            touchPan.vx = 0.8 * (dx / dt) + 0.2 * touchPan.vx;
            touchPan.vy = 0.8 * (dy / dt) + 0.2 * touchPan.vy;
            touchPan.x = t.clientX; touchPan.y = t.clientY; touchPan.t = now;
            return;
        }

        // Appui long / sélection de texte en cours : le geste leur appartient (pas de défilement par le code)
        if (isLongPressing || isSelecting) { manualScroll = null; isDragging = false; return; }

        // 3. Défilement fait par le code (mode scroll)
        if (manualScroll) {
            const m = tl.find(x => x.identifier === manualScroll.id);
            if (m) {
                if (e.cancelable) e.preventDefault();
                const ms = manualScroll;
                pageCenter.scrollTop = ms.top - (m.clientY - ms.y);
                const dt = Math.max(1, now - ms.t);
                ms.vy = 0.8 * ((m.clientY - ms.ly) / dt) + 0.2 * ms.vy;
                ms.ly = m.clientY; ms.t = now;
                if (tapMoved) ms.moved = true;
                return;
            }
        }

        if (isLongPressing || isSelecting) { isDragging = false; return; }

        // 4. MODE SCROLL : défilement vertical NATIF ; le JS ne gère que le swipe de page
        if (!isDragging || tl.length !== 1 || isBlockingHorizontallyMode) return;
        const dx = t0.clientX - startX;
        const dy = t0.clientY - startY;

        if (!isVerticalScroll) {
            if (Math.abs(dy) > Math.abs(dx) && Math.abs(dy) > 5) {
                isVerticalScroll = true;   // défilement vertical natif : surtout pas de preventDefault
                isDragging = false;
                return;
            }
            if (!(Math.abs(dx) > Math.abs(dy) && Math.abs(dx) > 5)) return;   // pas encore d'axe
        }

        // Tableaux ou sous-éléments scrollables horizontalement
        const scrollableParent = getHorizontalScrollParent(touchStartElement);
        const tableCanScroll = scrollableParent && (
            (dx > 0 && scrollableParent.scrollLeft > 2) ||
            (dx < 0 && scrollableParent.scrollLeft + scrollableParent.clientWidth < scrollableParent.scrollWidth - 2)
        );
        if (tableCanScroll) {
            isScrollLocked = true;
            return;
        }

        if (Math.abs(dx) > 15 && !isScrollLocked) {
            if (e.cancelable) e.preventDefault();
            const percentage = (dx / container.offsetWidth) * 100;
            container.style.transform = `translateX(${currentTranslate + percentage}%)`;
        }
    }, { passive: false });

    // --- TOUCH END / CANCEL ---
    const onTouchEnd = (e) => {
        lastTouchTime = Date.now();
        if (e.touches.length === 0) {
            // Tous les doigts levés : le prochain geste doit pouvoir défiler (voir healPageScrollLock)
            setTimeout(healPageScrollLock, 90);
            setTimeout(healPageScrollLock, 400);
        }
        for (const t of e.changedTouches) touchLastSeen.delete(t.identifier);
        const ch = touchesWithin(e.changedTouches, container).filter(t => !ignoredTouches.has(t.identifier));
        for (const t of e.changedTouches) ignoredTouches.delete(t.identifier);
        pruneIgnored(e.touches);
        const tl = liveTouches(e.touches);

        if (e.type === 'touchcancel') {
            endPinch();
            touchPan = null;
            manualScroll = null;
            resetGestureFlags();
            lastTap = 0;
            restoreCarousel();
            return;
        }
        if (ch.length === 0) return;

        // Fin (partielle) d'un pinch : jamais de changement de page ni de double-tap
        if (pinch) {
            if (tl.length >= 2) {
                const ids = new Set(tl.map(t => t.identifier));
                if (!pinch.ids.every(id => ids.has(id))) {
                    const el = pinch.el;
                    endPinch();
                    const pair = pickPinchPair(tl);
                    if (pair) startPinch(el, pair[0], pair[1]);
                }
                return;
            }
            endPinch();
            lastTap = 0;
            if (tl.length === 1 && zoomLocked && !zoomAnimFrame) startTouchPan(tl[0]);
            else if (tl.length === 0) { resetGestureFlags(); restoreCarousel(); }
            return;
        }

        if (isLongPressing || isSelecting) {
            setLongPressing(false);
            touchPan = null;
            manualScroll = null;
            resetGestureFlags();
            return;
        }

        const zoomTarget = getCurrentZoomableContent();
        const c = ch[0];
        const nowMs = Date.now();
        const wasTap = ch.length === 1 && !tapMulti && nowMs - tapT0 < 500 &&
            Math.hypot(c.clientX - tapStartX, c.clientY - tapStartY) < 10;

        // ── DOUBLE-TAP : mode scroll <-> mode zoom ──
        if (wasTap && tl.length === 0 && zoomTarget && lastTap && nowMs - lastTap < 300 &&
            Math.hypot(c.clientX - lastTapX, c.clientY - lastTapY) < 40) {
            lastTap = 0;
            if (e.cancelable) e.preventDefault();   // pas de clic fantôme (barres, liens) après le double-tap
            touchPan = null;
            manualScroll = null;
            toggleImageZoomAt(zoomTarget, c.clientX, c.clientY);
            resetGestureFlags();
            restoreCarousel();
            return;
        }
        if (tl.length === 0) {
            if (wasTap) { lastTap = nowMs; lastTapX = c.clientX; lastTapY = c.clientY; }
            else lastTap = 0;
        }

        // Fin d'un déplacement en mode zoom : élan
        if (touchPan) {
            const p = touchPan;
            if (tl.length === 0) {
                touchPan = null;
                isPanning = false;
                if (p.moved && performance.now() - p.t < 80) startPanInertia(p.vx, p.vy);
            } else {
                startTouchPan(tl[0]);
            }
            return;
        }

        // Fin d'un défilement fait par le code : élan
        if (manualScroll && tl.length === 0) {
            const ms = manualScroll;
            manualScroll = null;
            if (ms.moved) {
                if (performance.now() - ms.t < 80) startPanInertia(0, ms.vy);
                resetGestureFlags();
                restoreCarousel();
                return;
            }
        }

        if (isBlockingHorizontallyMode) { isDragging = false; return; }

        // Relâchement après un scroll vertical ou verrouillé
        if (isScrollLocked || isVerticalScroll || !isDragging) {
            restoreCarousel();
            isScrollLocked = false;
            isVerticalScroll = false;
            isDragging = false;
            return;
        }
        isDragging = false;

        // Navigation par swipe (mode scroll uniquement)
        const dx = c.clientX - startX;
        const percentage = dx / window.innerWidth;
        const threshold = Math.min(window.innerWidth * 0.15, 80);

        container.style.transition = "transform 0.25s cubic-bezier(0.2, 0, 0, 1)";

        if (Math.abs(dx) > threshold) {
            if (percentage < 0 && currentIndex < maxIndex) {
                changePage('right');
            } else if (percentage < 0 && currentIndex >= maxIndex && hasNextYear) {
                navigateToAdjacentYear('next');
            } else if (percentage > 0 && currentIndex > 0) {
                changePage('left');
            } else if (percentage > 0 && currentIndex === 0 && hasPreviousYear) {
                navigateToAdjacentYear('previous');
            } else {
                container.style.transform = `translateX(${currentTranslate}%)`;
            }
        } else {
            container.style.transform = `translateX(${currentTranslate}%)`;
        }
    };
    container.addEventListener('touchend', onTouchEnd, { passive: false });
    container.addEventListener('touchcancel', onTouchEnd, { passive: true });

    // ═══ SOURIS / PAVÉ TACTILE (PC) ═══

    // Double-clic : mode scroll <-> mode zoom
    container.addEventListener('dblclick', (e) => {
        if (Date.now() - lastTouchTime < 800) return;   // déjà géré par le double-tap tactile
        const zoomTarget = getCurrentZoomableContent();
        if (!zoomTarget || !pageCenter.contains(e.target)) return;
        e.preventDefault();
        window.getSelection()?.removeAllRanges();
        toggleImageZoomAt(zoomTarget, e.clientX, e.clientY);
    });

    // Glisser à la souris pour déplacer l'image zoomée
    let mouseDrag = null;
    container.addEventListener('mousedown', (e) => {
        if (e.button !== 0 || isSelecting || isLongPressing) return;
        if (Date.now() - lastTouchTime < 800) return;
        const zoomTarget = getCurrentZoomableContent();
        if (!zoomTarget || !isImageZoomed(zoomTarget) || !pageCenter.contains(e.target)) return;
        e.preventDefault();
        stopPanInertia();
        mouseDrag = { el: zoomTarget, x: e.clientX, y: e.clientY, left: pageCenter.scrollLeft, top: pageCenter.scrollTop };
        zoomTarget.style.cursor = 'grabbing';
    });
    window.addEventListener('mousemove', (e) => {
        if (!mouseDrag) return;
        pageCenter.scrollLeft = mouseDrag.left - (e.clientX - mouseDrag.x);
        pageCenter.scrollTop = mouseDrag.top - (e.clientY - mouseDrag.y);
    });
    const endMouseDrag = () => {
        if (!mouseDrag) return;
        mouseDrag.el.style.cursor = isImageZoomed(mouseDrag.el) ? 'grab' : '';
        mouseDrag = null;
    };
    window.addEventListener('mouseup', endMouseDrag);
    window.addEventListener('blur', endMouseDrag);

    container.addEventListener('mouseover', () => {
        const zt = getCurrentZoomableContent();
        if (zt && !mouseDrag) zt.style.cursor = isImageZoomed(zt) ? 'grab' : '';
    });

    // Ctrl + molette / pinch du pavé tactile : zoom sous le curseur
    let wheelFactor = 1, wheelX = 0, wheelY = 0, wheelFrame = 0;
    container.addEventListener('wheel', (e) => {
        if (!e.ctrlKey) return;
        const zoomTarget = getCurrentZoomableContent();
        if (!zoomTarget || !pageCenter.contains(e.target)) return;
        e.preventDefault();   // pas de zoom du navigateur / de la WebView
        const delta = e.deltaMode === 1 ? e.deltaY * 16 : e.deltaY;
        wheelFactor *= Math.exp(-delta * 0.0025);
        wheelX = e.clientX; wheelY = e.clientY;
        if (!wheelFrame) {
            wheelFrame = requestAnimationFrame(() => {
                wheelFrame = 0;
                const f = wheelFactor; wheelFactor = 1;
                setImageZoom(zoomTarget, getZoomScale(zoomTarget) * f, wheelX, wheelY);
            });
        }
    }, { passive: false });
}

// ═══════════════════════════════════════════════════════════════════════════
//  ANNULER — pile d'annulation (bouton « Annuler » de l'app bar → undoLastAction())
//  Côté Flutter : getBlockRangeSnapshots, restoreBlockRange, getNoteSnapshots,
//  restoreNote et undoStateChanged existent déjà (document_page.dart).
// ═══════════════════════════════════════════════════════════════════════════
const undoStack = [];
const UNDO_MAX = 50;
let _undoInProgress = false;

const toArray = v => Array.isArray(v) ? v : (v ? [v] : []);

function pushUndo(pageIndex, undoFn) {
    if (_undoInProgress) return;
    undoStack.push({ pageIndex, undo: undoFn });
    if (undoStack.length > UNDO_MAX) undoStack.shift();
    notifyUndoState();
}

function notifyUndoState() {
    try { window.webview_plus?.callHandler('undoStateChanged', { canUndo: undoStack.length > 0 }); } catch (e) { /* ignoré */ }
}

async function captureBlockRangeSnapshots(guids) {
    if (!guids || guids.length === 0) return [];
    try {
        const loc = selLocation();
        const snaps = toArray(await window.webview_plus.callHandler('getBlockRangeSnapshots', guids, loc));
        if (loc) snaps.forEach(s => { s.Location = loc; });
        return snaps;
    }
    catch (e) { return []; }
}

// Surlignage + notes qui lui sont liées (pour pouvoir tout remettre après une suppression)
async function captureHighlightState(userMarkGuid) {
    const blockRanges = await captureBlockRangeSnapshots([userMarkGuid]);
    const linked = new Set((notes || []).filter(n => n.UserMarkGuid === userMarkGuid).map(n => n.Guid));
    // Notes de dialog : absentes de la liste du document, mais présentes (icône) à côté du surlignage
    document.querySelectorAll(`[${noteBlockRangeAttr}="${userMarkGuid}"]`).forEach(el => {
        const g = el.getAttribute(noteAttr);
        if (g) linked.add(g);
    });
    let noteSnapshots = [];
    if (linked.size) {
        try { noteSnapshots = toArray(await window.webview_plus.callHandler('getNoteSnapshots', [...linked])); } catch (e) { /* ignoré */ }
    }
    return { blockRanges, noteSnapshots };
}

// Nouveau surlignage : annuler = le supprimer, puis remettre ceux qu'il avait remplacés (fusion)
function recordHighlightAdded(guid, replacedSnapshots) {
    if (!guid) return;
    scheduleHighlightSync(selCtx ? selCtx.root : null);
    const pageIndex = currentIndex;
    const undoLocation = selLocation();
    pushUndo(pageIndex, async () => {
        await window.webview_plus.callHandler('removeBlockRange', { UserMarkGuid: guid, ShowAlertDialog: false, Location: undoLocation });
        for (const snap of (replacedSnapshots || [])) {
            await window.webview_plus.callHandler('restoreBlockRange', snap);
        }
    });
}

// Nouvelle note : annuler = la supprimer
function recordNoteAdded(noteGuid) {
    if (!noteGuid) return;
    const pageIndex = currentIndex;
    pushUndo(pageIndex, async () => {
        await window.webview_plus.callHandler('removeNote', { Guid: noteGuid });
    });
}

// Redessine surlignages, notes et dialogues à partir des données Flutter (sans recharger la page)
async function refreshUserdataView(pageIndex, opts = {}) {
    const userdata = await window.webview_plus.callHandler('getUserdata', pageIndex);
    if (!userdata) return;

    // 1. Surlignages : on efface tout puis on redessine
    pageCenter.querySelectorAll(`[${blockRangeAttr}]`).forEach(el => {
        removeAllStylesClasses(el);
        el.removeAttribute(blockRangeAttr);
    });
    blockRanges = userdata.blockRanges || [];
    blockRanges.forEach(b => {
        const info = getParagraphInfoFor(b.BlockType, b.Identifier);
        if (!info) return;
        if (typeof ensureParagraphIndexed === 'function') ensureParagraphIndexed(info);
        addBlockRange(info, b.StartToken, b.EndToken, b.UserMarkGuid, b.StyleIndex, b.ColorIndex);
    });

    // 2. Notes : ajout / suppression / couleur (diff avec ce qui est affiché). Pas de focus sur une note restaurée.
    _lastLocalNoteMutation = Date.now();
    await updateAllNotesUI(userdata.notes || []);

    // 3. Positions des icônes + dialogues ouverts (versets, extraits...)
    resizeElements();
    // rerenderBase : le dialog de base (notes d'étude, guide...) est lui aussi redessiné, sinon il garde l'ancien état
    if (opts.dialogs !== false) await refreshDialogsUserdata({ rerenderBase: opts.rerenderBase !== false });
}

// Annule la dernière action faite dans la WebView, puis actualise l'affichage
async function undoLastAction() {
    if (_undoInProgress) return false;
    const entry = undoStack.pop();
    if (!entry) { notifyUndoState(); return false; }

    _undoInProgress = true;
    try {
        // L'action a eu lieu sur une autre page : on y retourne pour voir ce qui change
        if (entry.pageIndex != null && entry.pageIndex !== currentIndex) {
            await jumpToPage(entry.pageIndex);
        }
        await entry.undo();
        await refreshUserdataView(entry.pageIndex ?? currentIndex);
    }
    catch (e) {
        console.error('undoLastAction', e);
    }
    finally {
        _undoInProgress = false;
        notifyUndoState();
    }
    return true;
}