// Surlignage dans ContentView (aperçu d'un livre de la Bible, hors ligne et en ligne).
//
// Même modèle que DocumentView.js pour que les surlignages soient partagés avec le dialog de base et le reste de
// l'application :
//  - un paragraphe = un élément [data-pid] ; ses mots / ponctuations sont des <span class="word|punctuation">
//  - un surlignage (UserMark) = { guid, style, couleur } + des plages { Identifier (pid), StartToken, EndToken }
//    où les jetons sont les indices des mots / ponctuations du paragraphe, bornes incluses
//  - l'enregistrement passe par les handlers Flutter addBlockRanges / removeBlockRange / changeBlockRangeStyle
//
// Activé seulement quand Flutter appelle ContentHighlight.init(config) : les autres pages qui utilisent ContentView
// (conditions d'utilisation, alertes...) ne sont pas touchées.
//   config = { location: { mepsDocumentId, mepsLanguageId, keySymbol, issueTagNumber },
//              blockRanges: [BlockRange.toMap()...], styleIndex, colorIndex }
(function () {
    'use strict';

    const COLORS = ['gray', 'yellow', 'green', 'blue', 'pink', 'orange', 'purple', 'red', 'brown'];
    const STYLES = ['highlight', 'underline', 'text'];
    const BR_ATTR = 'block-range-id';
    const SKIP = new Set(["en", "fcc", "dc-button--secondary", "dc-button--tertiary", 'fn', 'm', 'cl', 'vl', 'dc-button--primary', 'gen-field', 'word', 'escape', 'punctuation', 'xrefLink']);

    const ALL_STYLE_CLASSES = [];
    STYLES.forEach(s => COLORS.forEach(c => ALL_STYLE_CLASSES.push(`${s}-${c}`)));

    let cfg = null;
    let article = null;
    let toolbar = null;
    let styleIndex = 0;
    let paragraphs = new Map();   // pid -> { tokens: [span...], all: [span word|punct|escape...] }
    let marks = new Map();        // guid -> { styleIndex, colorIndex, ranges: [{ pid, s, e }] }
    let target = null;            // cible de la barre : { type: 'selection', ranges } | { type: 'mark', guid }
    let selectionTimer = null;

    // ── Utilitaires ────────────────────────────────────────────────────────────
    function newGuid() {
        return 'xxxxxxxx-xxxx-4xxx-yxxx-xxxxxxxxxxxx'.replace(/[xy]/g, c => {
            const r = Math.random() * 16 | 0;
            return (c === 'x' ? r : (r & 0x3 | 0x8)).toString(16);
        });
    }

    function call(handler, ...args) {
        try {
            return window.webview_plus.callHandler(handler, ...args);
        } catch (e) {
            console.error('ContentHighlight', handler, e);
        }
    }

    function styleClass(style, color) {
        return `${STYLES[style] ?? STYLES[0]}-${COLORS[((color % COLORS.length) + COLORS.length) % COLORS.length]}`;
    }

    // ── Découpe du texte en mots (même règle que DocumentView.js : splitTokens) ──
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

    function wrapWords(element) {
        const walker = document.createTreeWalker(element, NodeFilter.SHOW_TEXT, {
            acceptNode: (node) => {
                for (let p = node.parentElement; p && p !== element.parentElement; p = p.parentElement) {
                    const tag = p.tagName.toLowerCase();
                    if (tag === 'sup' || tag === 'rt') return NodeFilter.FILTER_REJECT;
                    if ([...p.classList].some(c => SKIP.has(c))) return NodeFilter.FILTER_REJECT;
                }
                return NodeFilter.FILTER_ACCEPT;
            }
        });

        const nodes = [];
        while (walker.nextNode()) nodes.push(walker.currentNode);

        for (const node of nodes) {
            const fragment = document.createDocumentFragment();
            const inRef = !!node.parentElement.closest('a.b, a.xt');
            for (const token of splitTokens(node.textContent, inRef)) {
                const span = document.createElement('span');
                span.className = token.type;
                span.textContent = token.value;
                fragment.appendChild(span);
            }
            node.parentNode.replaceChild(fragment, node);
        }
    }

    function indexParagraphs() {
        paragraphs = new Map();
        article.querySelectorAll('[data-pid]').forEach(el => {
            const pid = parseInt(el.getAttribute('data-pid'), 10);
            if (isNaN(pid)) return;
            // Plusieurs éléments peuvent porter le même data-pid (ex. le n° de chapitre « 3 » et « Le péché originel » :
            // deux <p data-pid="17">) : comme dans DocumentView (fetchAllParagraphs), le DERNIER l'emporte,
            // sinon les jetons sont décalés par rapport à ceux enregistrés.
            const entry = { tokens: [], all: [], el };
            el.querySelectorAll('.word, .punctuation, .escape').forEach(t => {
                entry.all.push(t);
                if (!t.classList.contains('escape')) entry.tokens.push(t);
            });
            paragraphs.set(pid, entry);
        });
    }

    // ── Rendu d'un surlignage dans le DOM ──────────────────────────────────────
    function paint(guid) {
        const mark = marks.get(guid);
        if (!mark) return;
        const cls = styleClass(mark.styleIndex, mark.colorIndex);

        mark.ranges.forEach(({ pid, s, e }) => {
            const p = paragraphs.get(pid);
            if (!p) return;
            const first = p.tokens[s], last = p.tokens[e];
            if (!first || !last) return;
            const from = p.all.indexOf(first), to = p.all.indexOf(last);
            // Les espaces entre deux jetons surlignés sont colorés aussi (continuité), jamais avant / après
            for (let i = from; i <= to; i++) {
                p.all[i].classList.add(cls);
                p.all[i].setAttribute(BR_ATTR, guid);
            }
        });
    }

    function unpaint(guid) {
        article.querySelectorAll(`[${BR_ATTR}="${guid}"]`).forEach(el => {
            ALL_STYLE_CLASSES.forEach(c => el.classList.remove(c));
            el.removeAttribute(BR_ATTR);
        });
    }

    // ── Calcul sur les plages ──────────────────────────────────────────────────
    // Retire de `ranges` ({pid, s, e}) la partie couverte par `cut` (Map pid -> {s, e}) : renvoie les morceaux restants
    function subtract(ranges, cut) {
        const out = [];
        ranges.forEach(r => {
            const c = cut.get(r.pid);
            if (!c || c.e < r.s || c.s > r.e) { out.push(r); return; }
            if (c.s > r.s) out.push({ pid: r.pid, s: r.s, e: c.s - 1 });
            if (c.e < r.e) out.push({ pid: r.pid, s: c.e + 1, e: r.e });
        });
        return out;
    }

    function overlaps(ranges, cut) {
        return ranges.some(r => {
            const c = cut.get(r.pid);
            return c && !(c.e < r.s || c.s > r.e);
        });
    }

    function toBlockRanges(ranges) {
        return ranges.map(r => ({ BlockType: 1, Identifier: r.pid, StartToken: r.s, EndToken: r.e }));
    }

    // ── Actions ────────────────────────────────────────────────────────────────
    function removeMark(guid) {
        unpaint(guid);
        marks.delete(guid);
        call('removeBlockRange', { UserMarkGuid: guid, ShowAlertDialog: false, Location: cfg.location });
    }

    function addMark(style, color, ranges) {
        if (!ranges.length) return;
        const guid = newGuid();
        marks.set(guid, { styleIndex: style, colorIndex: color, ranges });
        paint(guid);
        call('addBlockRanges', guid, style, color, toBlockRanges(ranges), cfg.location);
    }

    // Enlève la zone `cut` des surlignages existants qu'elle touche (ils sont recréés sans cette partie)
    function clearArea(cut) {
        Array.from(marks.entries()).forEach(([guid, mark]) => {
            if (!overlaps(mark.ranges, cut)) return;
            const rest = subtract(mark.ranges, cut);
            const { styleIndex: st, colorIndex: co } = mark;
            removeMark(guid);
            addMark(st, co, rest);
        });
    }

    function selectionCut(ranges) {
        const cut = new Map();
        ranges.forEach(r => cut.set(r.pid, { s: r.s, e: r.e }));
        return cut;
    }

    function applyColor(color) {
        if (!target) return;

        if (target.type === 'mark') {
            const mark = marks.get(target.guid);
            if (!mark) return;
            mark.styleIndex = styleIndex;
            mark.colorIndex = color;
            unpaint(target.guid);
            paint(target.guid);
            call('changeBlockRangeStyle', { UserMarkGuid: target.guid, StyleIndex: styleIndex, ColorIndex: color });
        } else {
            clearArea(selectionCut(target.ranges));
            addMark(styleIndex, color, target.ranges);
        }
        closeToolbar(true);
    }

    function applyDelete() {
        if (!target) return;
        if (target.type === 'mark') removeMark(target.guid);
        else clearArea(selectionCut(target.ranges));
        closeToolbar(true);
    }

    // ── Barre d'outils : même structure et même style que DocumentView.js ────────
    //   barre principale : [surligner] [souligner] [couleur du texte] [corbeille si existant] [copier] [rechercher]
    //   clic sur un style : la barre de couleurs la remplace ([retour] + 8 cercles), un clic sur une couleur applique
    const STYLE_ICONS = ['jwi-highlighter', 'jwi-underline', 'jwi-text-paintbrush'];

    function createButton(icon, onClick) {
        const button = document.createElement('button');
        button.classList.add('jwf-jw-icons-all', icon, 'toolbar-button');
        // Un « clic fantôme » (doigt posé avant l'apparition de la barre) ne doit jamais déclencher un bouton
        let armedAt = 0;
        const arm = () => { armedAt = Date.now(); };
        button.addEventListener('touchstart', arm, { passive: true });
        button.addEventListener('pointerdown', arm, { passive: true });
        button.addEventListener('mousedown', arm, { passive: true });
        button.addEventListener('click', (e) => {
            if (e.detail !== 0 && Date.now() - armedAt > 1500) { e.preventDefault(); e.stopPropagation(); return; }
            armedAt = 0;
            e.stopPropagation();
            onClick(e);
        });
        return button;
    }

    function isDarkTheme() {
        return article.classList.contains('cc-theme--dark');
    }

    // Même calcul que getRgbValue de DocumentView.js (couleur du cercle + bordure)
    function rgbValue(colorName) {
        const raw = getComputedStyle(document.documentElement).getPropertyValue(`--color-${colorName}-rgb`).trim();
        if (!raw) return { main: '128,128,128', border: '100,100,100' };
        const [r, g, b] = raw.split(',').map(n => parseInt(n));
        const max = Math.max(r, g, b);
        if (isDarkTheme()) {
            return {
                main: [r, g, b].map(v => (v === max ? v : Math.round(v * 0.87))).join(', '),
                border: [r, g, b].map(v => Math.round(v * 0.65)).join(', ')
            };
        }
        return { main: [r, g, b].join(', '), border: [r, g, b].map(v => Math.round(v * 0.8)).join(', ') };
    }

    function newToolbarElement() {
        const el = document.createElement('div');
        el.classList.add('toolbar');
        // Le thème est porté par l'article (pas par le body) : on le reporte sur la barre
        // pour avoir le même fond, les mêmes couleurs de boutons et les variables --color-*-rgb
        const dark = isDarkTheme();
        el.classList.add(dark ? 'cc-theme--dark' : 'cc-theme--light');
        el.style.backgroundColor = dark ? '#424242' : '#ffffff';
        el.style.setProperty('--toolbar-button-color', dark ? 'white' : '#4f4f4f');
        el.style.setProperty('--toolbar-button-hover', dark ? '#606060' : '#e6e6e6');
        // Ne jamais retirer la sélection du texte quand on clique la barre (souris).
        // ATTENTION : jamais de preventDefault sur touchstart / pointerdown. Sur mobile cela annule le « click »
        // qui suit le toucher : aucun bouton de la barre (note, copier, rechercher...) ne réagissait.
        el.addEventListener('mousedown', e => e.preventDefault(), { passive: false });
        return el;
    }

    // Comme positionElementOverTargets : `left` = centre de la barre (translateX(-50%) du CSS)
    function positionToolbar(el, rect) {
        const margin = 10;
        const barH = el.offsetHeight || 45;
        const barW = el.offsetWidth || 280;

        let top = rect.top - barH - margin;
        if (top < margin) top = rect.bottom + margin;
        top = Math.max(margin, Math.min(top, window.innerHeight - barH - margin));

        let center = rect.left + rect.width / 2;
        center = Math.max(margin + barW / 2, Math.min(center, window.innerWidth - margin - barW / 2));

        el.style.position = 'absolute';
        el.style.left = `${center}px`;
        el.style.top = `${top}px`;
        el.style.transform = 'translateX(-50%)';
        el.style.zIndex = '2000';
    }

    function targetRanges() {
        if (!target) return [];
        return target.type === 'mark' ? (marks.get(target.guid)?.ranges ?? []) : target.ranges;
    }

    // Texte de la cible (pour copier / rechercher)
    function targetText() {
        return targetRanges().map(({ pid, s, e }) => {
            const p = paragraphs.get(pid);
            if (!p || !p.tokens[s] || !p.tokens[e]) return '';
            const from = p.all.indexOf(p.tokens[s]), to = p.all.indexOf(p.tokens[e]);
            return p.all.slice(from, to + 1).map(t => t.classList.contains('escape') ? ' ' : t.textContent).join('');
        }).join('\n\n');
    }

    // Crée une note (Flutter la crée puis l'ouvre en plein écran) liée au paragraphe / à la sélection / au surlignage
    function addNote() {
        const ranges = targetRanges();
        if (!ranges.length) return;
        const mark = target?.type === 'mark' ? marks.get(target.guid) : null;
        const title = target?.type === 'paragraph' ? '' : targetText();
        call('addNote', {
            Title: title,
            BlockType: 1,
            BlockIdentifier: ranges[0].pid,
            UserMarkGuid: mark ? target.guid : null,
            ColorIndex: mark ? mark.colorIndex : 0,
            Location: cfg.location
        });
        closeToolbar(true);
    }

    // Copier : Flutter (presse-papiers de l'app) ; copie directe côté WebView en secours. La barre se ferme ensuite.
    function copyTarget() {
        const text = targetText();
        if (!text) { closeToolbar(true); return; }
        call('copyText', { text });
        try { navigator.clipboard?.writeText(text).catch(() => {}); } catch (e) { /* ignoré */ }
        closeToolbar(true);
    }

    function searchTarget() {
        const query = targetText().replace(/\s*\n\n\s*/g, '  ').trim();
        if (!query) { closeToolbar(true); return; }
        call('search', { query });
        closeToolbar(true);
    }

    function createColorToolbar(styleIdx, mainBar, rect) {
        const bar = newToolbarElement();

        const back = document.createElement('button');
        back.classList.add('jwf-jw-icons-all', 'jwi-chevron-left', 'toolbar-button');
        back.addEventListener('click', (e) => {
            e.stopPropagation();
            bar.remove();
            colorBar = null;
            mainBar.style.transition = 'opacity 0.0s ease-out';
            mainBar.style.opacity = 1;
        });
        bar.appendChild(back);

        const current = target?.type === 'mark' ? marks.get(target.guid) : null;

        COLORS.forEach((name, colorIdx) => {
            if (colorIdx === 0) return;
            const button = document.createElement('button');
            button.classList.add('toolbar-button');
            const colors = rgbValue(name);

            const circle = document.createElement('div');
            circle.style.cssText = `width:25px;height:25px;border-radius:50%;background-color:rgb(${colors.main});
                border:1px solid rgb(${colors.border});box-sizing:border-box;display:flex;justify-content:center;align-items:center;`;

            if (current && current.styleIndex === styleIdx && current.colorIndex === colorIdx) {
                const check = document.createElement('span');
                check.classList.add('jwf-jw-icons-all', 'jwi-check--bold');
                check.style.cssText = 'font-size:16px;color:rgba(100,100,100,0.5);';
                circle.appendChild(check);
            }
            button.appendChild(circle);

            button.addEventListener('click', (e) => {
                e.stopPropagation();
                styleIndex = styleIdx;
                applyColor(colorIdx);
            });
            bar.appendChild(button);
        });

        document.body.appendChild(bar);
        positionToolbar(bar, rect);
        bar.style.opacity = '1';
        return bar;
    }

    let colorBar = null;

    function showToolbar(rect, canDelete, withStyles = true) {
        closeToolbar(false, true);

        toolbar = newToolbarElement();
        toolbar.__createdAt = Date.now();

        if (withStyles) {
            STYLE_ICONS.forEach((icon, i) => {
                toolbar.appendChild(createButton(icon, () => {
                    colorBar = createColorToolbar(i, toolbar, rect);
                    toolbar.style.opacity = '0';
                }));
            });
        }

        toolbar.appendChild(createButton('jwi-note-plus', addNote));

        if (canDelete) toolbar.appendChild(createButton('jwi-trash', applyDelete));

        toolbar.appendChild(createButton('jwi-document-stack', copyTarget));
        toolbar.appendChild(createButton('jwi-magnifying-glass', searchTarget));

        document.body.appendChild(toolbar);
        positionToolbar(toolbar, rect);
        toolbar.style.opacity = '1';
    }

    // Met le paragraphe touché en évidence : les autres sont assombris (même effet que dimOthers de DocumentView)
    function dimOthers(pid) {
        article.querySelectorAll('[data-pid]').forEach(el => {
            el.style.opacity = parseInt(el.getAttribute('data-pid'), 10) === pid ? '1' : '0.5';
        });
    }

    function restoreOpacity() {
        article.querySelectorAll('[data-pid]').forEach(el => { el.style.opacity = '1'; });
    }

    function closeToolbar(clearSelection, immediate) {
        restoreOpacity();
        [toolbar, colorBar].forEach(el => {
            if (!el || !el.parentNode) return;
            if (immediate) { el.remove(); return; }
            el.style.transition = 'opacity 0.15s ease-out';
            el.style.opacity = '0';
            el.style.pointerEvents = 'none';
            setTimeout(() => el.remove(), 150);
        });
        toolbar = null;
        colorBar = null;
        if (!immediate) target = null;
        if (clearSelection) window.getSelection()?.removeAllRanges();
    }

    // ── Sélection de l'utilisateur ─────────────────────────────────────────────
    function selectedRanges(range) {
        const result = [];
        paragraphs.forEach((p, pid) => {
            let s = -1, e = -1;
            for (let i = 0; i < p.tokens.length; i++) {
                if (range.intersectsNode(p.tokens[i])) {
                    if (s === -1) s = i;
                    e = i;
                }
            }
            if (s !== -1) result.push({ pid, s, e });
        });
        return result;
    }

    function onSelectionChange() {
        clearTimeout(selectionTimer);
        selectionTimer = setTimeout(() => {
            const sel = window.getSelection();
            if (!sel || sel.rangeCount === 0 || sel.isCollapsed) return;

            const range = sel.getRangeAt(0);
            if (!article.contains(range.commonAncestorContainer)) return;

            const ranges = selectedRanges(range);
            if (!ranges.length) return;

            target = { type: 'selection', ranges };
            const cut = selectionCut(ranges);
            const touchesMark = Array.from(marks.values()).some(m => overlaps(m.ranges, cut));
            showToolbar(range.getBoundingClientRect(), touchesMark);
        }, 350);
    }

    // Toucher un surlignage (sans sélection) : changer sa couleur ou le supprimer
    function onClick(event) {
        if (event.target.closest?.('#hl-toolbar')) return;

        const sel = window.getSelection();
        if (sel && !sel.isCollapsed) return;

        const noteEl = event.target.closest('.note-indicator');
        if (noteEl) {
            closeToolbar(false);
            // Plusieurs notes : la case touchée désigne la note à ouvrir (mêmes cases que le dessin de l'icône)
            const guids = (noteEl.getAttribute('data-note-guids') ?? '').split(',').filter(Boolean);
            const box = noteEl.getBoundingClientRect();
            const right = event.clientX - box.left >= (box.width || 1) / 2;
            const bottom = event.clientY - box.top >= (box.height || 1) / 2;
            let band = 0;
            if (guids.length === 2) band = right ? 1 : 0;
            else if (guids.length === 3) band = right ? (bottom ? 2 : 1) : 0;
            else if (guids.length >= 4) band = (bottom ? 2 : 0) + (right ? 1 : 0);
            if (guids[band]) call('openNote', { Guid: guids[band] });
            return;
        }

        if (event.target.closest('a')) { closeToolbar(false); return; }

        const el = event.target.closest?.(`[${BR_ATTR}]`);
        if (!el) {
            // Paragraphe touché : sa propre barre (note, copier, rechercher)
            const para = event.target.closest?.('[data-pid]');
            const pid = para ? parseInt(para.getAttribute('data-pid'), 10) : NaN;
            const p = paragraphs.get(pid);
            if (!p || !p.tokens.length) { closeToolbar(false); return; }
            // Re-toucher le paragraphe déjà en évidence : il revient à la normale (barre fermée)
            if (toolbar && target && target.type === 'paragraph' && target.ranges[0]?.pid === pid) {
                closeToolbar(false);
                return;
            }
            target = { type: 'paragraph', ranges: [{ pid, s: 0, e: p.tokens.length - 1 }] };
            showToolbar(para.getBoundingClientRect(), false, false);
            dimOthers(pid);
            return;
        }

        const guid = el.getAttribute(BR_ATTR);
        const mark = marks.get(guid);
        if (!mark) return;

        target = { type: 'mark', guid };
        styleIndex = mark.styleIndex;
        showToolbar(el.getBoundingClientRect(), true);
    }

    // ── Notes : une petite icône dans la marge, à la hauteur du paragraphe / du surlignage ──
    const NOTE_SIZE = 22;
    let notesList = [];

    function ensureNoteStyle() {
        if (document.getElementById('hl-note-style')) return;
        const style = document.createElement('style');
        style.id = 'hl-note-style';
        // Même rendu que DocumentView (ensureNoteIndicatorStyle) : l'icône est découpée dans la couleur de fond
        style.textContent = `
            #article .note-indicator.jwi-note--fill { position: absolute; width: ${NOTE_SIZE}px; height: ${NOTE_SIZE}px;
                font-size: ${NOTE_SIZE}px; line-height: ${NOTE_SIZE}px; display: flex; align-items: center;
                justify-content: center; border: none; border-radius: 0; box-shadow: none; color: transparent;
                -webkit-background-clip: text !important; background-clip: text !important; -webkit-text-fill-color: transparent;
                transform: none; cursor: pointer; z-index: 5; }`;
        document.head.appendChild(style);
    }

    // Couleurs des icônes de note (mêmes que DocumentView : indicatorColorsLight / indicatorColorsDark)
    const NOTE_COLORS_LIGHT = {
        gray: '#bfbfbf', yellow: '#fff379', green: '#b7e492', blue: '#98d8fe',
        pink: '#f698bc', orange: '#feba89', purple: '#c0a7e1', red: '#ff9696', brown: '#c8af91'
    };
    const NOTE_COLORS_DARK = {
        gray: '#808080', yellow: '#eac600', green: '#67a332', blue: '#4ba1de',
        pink: '#c64677', orange: '#ea6d01', purple: '#7a57a7', red: '#ff5050', brown: '#916432'
    };
    const MAX_STACKED_NOTES = 4;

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

    // Une icône par endroit : si plusieurs notes sont au même endroit (même surlignage, ou même paragraphe sans
    // surlignage), elle est découpée en cases, une couleur par note (4 maximum), comme dans DocumentView
    function renderNotes() {
        article.querySelectorAll('.note-indicator').forEach(el => el.remove());
        if (!notesList.length) return;
        ensureNoteStyle();
        if (getComputedStyle(article).position === 'static') article.style.position = 'relative';

        const colorMap = isDarkTheme() ? NOTE_COLORS_DARK : NOTE_COLORS_LIGHT;
        const articleTop = article.getBoundingClientRect().top;

        // Regroupement par emplacement : même ligne de texte, que la note soit sur un mot (surlignage) ou non
        const groups = [];
        notesList.forEach(n => {
            const pid = parseInt(n.blockIdentifier, 10);
            const markEl = n.userMarkGuid ? article.querySelector(`[${BR_ATTR}="${n.userMarkGuid}"]`) : null;
            const anchor = markEl || paragraphs.get(pid)?.el;
            if (!anchor) return;
            const word = anchor.querySelector?.('.word, .punctuation') ?? anchor;
            const box = word.getBoundingClientRect();
            const y = box.top + box.height / 2;
            const group = groups.find(g => Math.abs(g.y - y) <= 10);
            if (group) group.notes.push(n);
            else groups.push({ anchor, y, notes: [n] });
        });

        groups.forEach(({ anchor, notes }) => {
            const shown = notes.slice(0, MAX_STACKED_NOTES);
            const names = shown.map(n => COLORS[n.colorIndex] ?? 'gray');

            // Découpe en cases (moitiés / quarts) séparées par un fin « + » : 1 couleur unie, 2 moitiés, 3 = 1/2 + 2/4, 4 quarts
            const hexes = names.map(name => colorMap[name] ?? colorMap.gray);

            const el = document.createElement('div');
            el.className = 'note-indicator jwf-jw-icons-all jwi-note--fill';
            el.setAttribute('data-note-guids', shown.map(n => n.guid).join(','));
            el.style.background = stackedNoteBackground(hexes);
            el.style.top = `${anchor.getBoundingClientRect().top - articleTop}px`;
            el.style.left = '4px';
            article.appendChild(el);
        });
    }

    // Surlignages + notes enregistrés (relus depuis la base)
    function loadData(config) {
        marks.forEach((_, guid) => unpaint(guid));
        marks = new Map();
        (config.blockRanges ?? []).forEach(b => {
            const mark = marks.get(b.UserMarkGuid)
                ?? { styleIndex: b.StyleIndex, colorIndex: b.ColorIndex, ranges: [] };
            mark.ranges.push({ pid: parseInt(b.Identifier, 10), s: b.StartToken, e: b.EndToken });
            marks.set(b.UserMarkGuid, mark);
        });
        marks.forEach((_, guid) => paint(guid));
        notesList = config.notes ?? [];
        renderNotes();
    }

    // Appelé par Flutter quand les surlignages / notes ont changé (ici ou ailleurs, ex. retour d'un chapitre)
    function refresh(config) {
        if (!article || !article.__hlReady) return;
        if (config && config.location) cfg = config;
        loadData(config);
    }

    // ── Point d'entrée ─────────────────────────────────────────────────────────
    function init(config) {
        article = document.getElementById('article');
        if (!article || !config || !config.location) return;
        if (article.__hlReady) return;
        article.__hlReady = true;

        cfg = config;
        styleIndex = Number.isInteger(config.styleIndex) ? config.styleIndex : 0;

        article.querySelectorAll('[data-pid]').forEach(wrapWords);
        indexParagraphs();

        loadData(config);

        document.addEventListener('selectionchange', onSelectionChange);
        article.addEventListener('click', onClick);
        let resizeTimer = null;
        window.addEventListener('resize', () => { clearTimeout(resizeTimer); resizeTimer = setTimeout(renderNotes, 150); });
        const scroller = document.getElementById('content-container');
        if (scroller) scroller.addEventListener('scroll', () => closeToolbar(false), { passive: true });
    }

    // Thème changé : les icônes de note (couleurs claires / sombres) sont redessinées
    function refreshTheme() { if (article && article.__hlReady) renderNotes(); }

    window.ContentHighlight = { init, refresh, refreshTheme };
})();
