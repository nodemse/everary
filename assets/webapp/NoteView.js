'use strict';
/* ==========================================================================
   NoteView.js : TOUTE l'interface d'une note (titre, texte riche + barre d'outils, tags + suggestions,
   menu) dans un composant partagé :  window.NoteUI

   Utilisé par :
     - NoteView.html  (page de note Flutter, mode « standalone » : #ne-standalone présent)
     - DocumentView.js (dialogs / dashboard de notes) : NoteView.js est chargé AVANT DocumentView.js

   Contrat avec l'hôte (NoteUI.configure({...})), tout est optionnel :
     t(key, fallback)            traduction                       getTags() -> [{TagId, Name}]
     isReadOnly() -> bool        mode lecture                     createEmpty(container)  état « aucune note »
     onSaved(guid, title, content)  note enregistrée              onTagsChanged(guid, 'id,id')
     removeNote(guid)            suppression (menu ...)           changeColor(guid, colorIndex)
     openLink(href, el)          clic sur un lien (sinon handlers Flutter openVerse / openLink)
     showMenu                    bouton « ... » (défaut : true hors standalone)

   Handlers Flutter utilisés (déjà présents côté DocumentPage) :
     updateNote, openNoteMenu, addTag, getFilteredTags, addTagIdToNote, removeTagIdFromNote, openTagPage
   Nouveaux : openVerse, openLink (+ onWebTap en standalone)

   Format de stockage (Note.content) : '<!--jwrich-->' + HTML assaini.
   Sans ce marqueur : ancienne note en texte brut, convertie à l'ouverture.
   ========================================================================== */
(() => {

const STANDALONE = !!document.getElementById('ne-standalone');

const RICH_MARK = '<!--jwrich-->';
const BIBLE_SYMBOL = 'NWTR';           // jwpub://b/NWTR/43:11:55-43:11:55  (livre:chapitre:verset)
const NOTE_COLORS = ['gray', 'yellow', 'green', 'blue', 'pink', 'orange', 'purple', 'red', 'brown'];
// Nombre de chapitres des 66 livres (numérotation standard 1..66)
const CHAPTER_COUNTS = [50,40,27,36,34,24,21,4,31,24,22,25,29,36,10,13,10,42,150,31,12,8,66,52,5,48,12,14,3,9,1,4,7,3,3,3,2,14,4,
                        28,16,24,21,28,16,16,13,6,6,4,4,5,3,6,4,3,1,13,5,5,3,5,1,1,1,22];
const TEXT_COLORS = ['#d32f2f','#e64a19','#f9a825','#388e3c','#00897b','#1976d2','#5e35b1','#c2185b','#6d4c41','#757575'];
const COLOR_SENTINEL = 'rgb(1, 2, 3)';
// Icônes de la police JW (nom : code). Généré depuis icons.dart (JwIcons, 725 icônes). Ex. : puzzle-pieces -> U+E7CC
const ICON_DATA = 'airplay:e600,airplay--fill:e601,angle-bracket-down:e602,angle-bracket-down--bold:e603,angle-bracket-left:e604,angle-bracket-left--bold:e605,angle-bracket-right:e606,angle-bracket-right--bold:e607,angle-bracket-up:e608,angle-bracket-up--bold:e609,arena:e60a,arena--fill:e60b,arrow-circular-half-dashed:e60c,arrow-circular-half-dashed--bold:e60d,arrow-circular-left:e60e,arrow-circular-left--bold:e60f,arrow-circular-left-1:e610,arrow-circular-left-1--bold:e611,arrow-circular-left-5:e612,arrow-circular-left-5--bold:e613,arrow-circular-left-clock:e614,arrow-circular-left-clock--bold:e615,arrow-circular-left-question:e616,arrow-circular-left-question--bold:e617,arrow-circular-right:e618,arrow-circular-right--bold:e619,arrow-circular-right-1:e61a,arrow-circular-right-1--bold:e61b,arrow-circular-right-15:e61c,arrow-circular-right-15--bold:e61d,arrow-curved-left:e61e,arrow-curved-left--bold:e61f,arrow-curved-right:e620,arrow-curved-right--bold:e621,arrow-down:e622,arrow-down--bold:e623,arrow-to-bar-left:e624,arrow-to-bar-left--bold:e625,arrow-to-bar-right:e626,arrow-to-bar-right--bold:e627,arrow-up:e628,arrow-up--bold:e629,arrows-circular:e62a,arrows-circular--bold:e62b,arrows-inward:e62c,arrows-inward--bold:e62d,arrows-loop:e62e,arrows-loop--bold:e62f,arrows-loop-1:e630,arrows-loop-1--bold:e631,arrows-loop-crossed:e632,arrows-loop-crossed--bold:e633,arrows-outward:e634,arrows-outward--bold:e635,arrows-twisted-right:e636,arrows-twisted-right--bold:e637,arrows-up-down:e638,arrows-up-down--bold:e639,article:e63a,article--fill:e63b,article-stack:e63c,article-stack--fill:e63d,assembly-hall:e63e,assembly-hall--fill:e63f,asterisk:e640,asterisk--bold:e641,atom:e642,atom--bold:e643,audio-description:e644,audio-description--fill:e645,awake-exclamation-mark:e646,awake-exclamation-mark--fill:e647,baptism:e648,baptism--fill:e649,bar-triangle-right:e64a,bar-triangle-right--fill:e64b,bell:e64c,bell--fill:e64d,bethel:e64e,bethel--fill:e64f,bible:e650,bible--fill:e651,bible-checkbox:e652,bible-checkbox--fill:e653,bible-comparison:e654,bible-comparison--fill:e655,bible-crossed:e656,bible-crossed--fill:e657,bible-gem:e658,bible-gem--fill:e659,bible-pencil:e65a,bible-pencil--fill:e65b,bible-play:e65c,bible-play--fill:e65d,bible-question:e65e,bible-question--fill:e65f,bible-quote:e660,bible-quote--fill:e661,bible-rays:e662,bible-rays--fill:e663,bible-speech-balloon:e664,bible-speech-balloon--fill:e665,biblical-man:e666,biblical-man--fill:e667,binder:e668,binder--fill:e669,binoculars:e66a,binoculars--fill:e66b,bold:e66c,book-stack:e66d,book-stack--fill:e66e,bookmark:e66f,bookmark--fill:e670,bookmark-square:e671,bookmark-square--fill:e672,boxes-masonry:e673,boxes-masonry--fill:e674,brochure-stack:e675,brochure-stack--fill:e676,brother:e677,brother--fill:e678,brother-sister:e679,brother-sister--fill:e67a,calendar:e67b,calendar--fill:e67c,calendar-check:e67d,calendar-check--fill:e67e,calendar-month:e67f,calendar-month--fill:e680,calendar-week:e681,calendar-week--fill:e682,calendar-x:e683,calendar-x--fill:e684,caption:e685,caption--fill:e686,caption-crossed:e687,caption-crossed--fill:e688,cart:e689,cart--fill:e68a,cast:e68b,cast--fill:e68c,cast-connected:e68d,cast-connected--fill:e68e,chart-graph:e68f,chart-graph--bold:e690,check:e691,check--bold:e692,check-circle:e693,check-circle--fill:e694,checklist:e695,checklist--bold:e696,chevron-double-left:e697,chevron-double-left--bold:e698,chevron-double-right:e699,chevron-double-right--bold:e69a,chevron-down:e69b,chevron-down--bold:e69c,chevron-left:e69d,chevron-left--bold:e69e,chevron-right:e69f,chevron-right--bold:e6a0,chevron-up:e6a1,chevron-up--bold:e6a2,children:e6a3,children--fill:e6a4,circle:e6a5,circle--fill:e6a6,circle-open:e6a7,circle-open--bold:e6a8,circle-small--fill:e6a9,clipboard:e6aa,clipboard--fill:e6ab,clipboard-check:e6ac,clipboard-check--fill:e6ad,clock:e6ae,clock--fill:e6af,cloud:e6b0,cloud--fill:e6b1,cloud-arrow-down:e6b2,cloud-arrow-down--fill:e6b3,cloud-arrow-up:e6b4,cloud-arrow-up--fill:e6b5,cloud-arrows-up-down:e6b6,cloud-arrows-up-down--fill:e6b7,cloud-crossed:e6b8,cloud-crossed--fill:e6b9,collapse-bottom-right:e6ba,collapse-bottom-right--fill:e6bb,compass:e6bc,compass--fill:e6bd,contact-card:e6be,contact-card--fill:e6bf,cross-reference:e6c0,cross-reference--fill:e6c1,device-bible:e6c2,device-bible--fill:e6c3,device-check:e6c4,device-check--fill:e6c5,device-text:e6c6,device-text--fill:e6c7,document:e6c8,document--fill:e6c9,document-aif:e6ca,document-aif--fill:e6cb,document-audio:e6cc,document-audio--fill:e6cd,document-brl:e6ce,document-brl--fill:e6cf,document-check:e6d0,document-check--fill:e6d1,document-daisy:e6d2,document-daisy--fill:e6d3,document-docx:e6d4,document-docx--fill:e6d5,document-envelope:e6d6,document-envelope--fill:e6d7,document-epub:e6d8,document-epub--fill:e6d9,document-form-pen:e6da,document-form-pen--fill:e6db,document-json:e6dc,document-json--fill:e6dd,document-lock:e6de,document-lock--fill:e6df,document-lock-unlocked:e6e0,document-lock-unlocked--fill:e6e1,document-magnifying-glass:e6e2,document-magnifying-glass--fill:e6e3,document-mp4:e6e4,document-mp4--fill:e6e5,document-pdf:e6e6,document-pdf--fill:e6e7,document-plus:e6e8,document-plus--fill:e6e9,document-png:e6ea,document-png--fill:e6eb,document-question:e6ec,document-question--fill:e6ed,document-rtf:e6ee,document-rtf--fill:e6ef,document-speaker:e6f0,document-speaker--fill:e6f1,document-stack:e6f2,document-stack--fill:e6f3,document-stack-link:e6f4,document-stack-link--fill:e6f5,document-text:e6f6,document-text--fill:e6f7,document-text-lock:e6f8,document-text-lock--fill:e6f9,document-text-lock-unlocked:e6fa,document-text-lock-unlocked--fill:e6fb,document-zip:e6fc,document-zip--fill:e6fd,donation:e6fe,donation--fill:e6ff,drag-handle-horizontal:e700,drag-handle-horizontal--bold:e701,drag-handle-vertical:e702,drag-handle-vertical--bold:e703,envelope:e704,envelope--fill:e705,exclamation-circle:e706,exclamation-circle--fill:e707,expand-top-left:e708,expand-top-left--fill:e709,eye:e70a,eye--fill:e70b,eye-crossed:e70c,eye-crossed--fill:e70d,family:e70e,family--fill:e70f,feather-pen:e710,feather-pen--fill:e711,film:e712,film--fill:e713,flame:e714,flame--fill:e715,floppy-disk:e716,floppy-disk--fill:e717,floppy-disk-star:e718,floppy-disk-star--fill:e719,folder:e71a,folder--fill:e71b,folder-open:e71c,folder-open--fill:e71d,funnel:e71e,funnel--fill:e71f,gear:e720,gear--fill:e721,gem:e722,gem--fill:e723,gem--simple:e724,globe-grid:e725,globe-grid--fill:e726,globe-lands:e727,globe-lands--fill:e728,grid-squares:e729,grid-squares--fill:e72a,grid-squares-tipped:e72b,grid-squares-tipped--fill:e72c,hammer-hardhat:e72d,hammer-hardhat--fill:e72e,hand:e72f,hand--fill:e730,hand-pointing:e731,hand-pointing--fill:e732,headphones:e733,headphones--fill:e734,headphones--simple:e735,headphones-square-stack:e736,headphones-square-stack--fill:e737,home:e738,home--fill:e739,hourglass:e73a,hourglass--fill:e73b,image:e73c,image--fill:e73d,image-box-text:e73e,image-box-text--fill:e73f,image-copyright:e740,image-copyright--fill:e741,image-plus:e742,image-plus--fill:e743,image-stack:e744,image-stack--fill:e745,information-circle:e746,information-circle--fill:e747,information-packet:e748,information-packet--fill:e749,italic:e74a,italic--bold:e74b,jw-square:e74c,jw-square--fill:e74d,jworg-logo--fill:e74e,jworg-logo-trademark--fill:e74f,kingdom-hall:e750,kingdom-hall--fill:e751,kingdom-ministry:e752,kingdom-ministry--fill:e753,language:e754,language--fill:e755,language-arrows-circular:e756,language-arrows-circular--fill:e757,level-sliders:e758,level-sliders--fill:e759,lightbulb:e75a,lightbulb--fill:e75b,line-horizontal:e75c,line-horizontal--bold:e75d,link:e75e,link--bold:e75f,link-crossed:e760,link-crossed--bold:e761,list-bulleted:e762,list-bulleted--bold:e763,list-bulleted-stepped-right:e764,list-bulleted-stepped-right--fill:e765,list-numbered:e766,list-numbered--bold:e767,list-play:e768,list-play--bold:e769,list-plus:e76a,list-plus--bold:e76b,list-thumbnail:e76c,list-thumbnail--bold:e76d,lock:e76e,lock--fill:e76f,lock-unlocked:e770,lock-unlocked--fill:e771,magazine-stack:e772,magazine-stack--fill:e773,magnet:e774,magnet--fill:e775,magnifying-glass:e776,magnifying-glass--fill:e777,magnifying-glass-crossed:e778,magnifying-glass-crossed--fill:e779,magnifying-glass-minus:e77a,magnifying-glass-minus--fill:e77b,magnifying-glass-plus:e77c,magnifying-glass-plus--fill:e77d,man-praying:e77e,man-praying--fill:e77f,man-sun:e780,man-sun--fill:e781,meeting-workbook-stack:e782,meeting-workbook-stack--fill:e783,megaphone:e784,megaphone--fill:e785,menu:e786,menu--bold:e787,microphone:e788,microphone--fill:e789,microphone-crossed:e78a,microphone-crossed--fill:e78b,minus:e78c,minus--bold:e78d,molecule:e78e,molecule--fill:e78f,music:e790,music--fill:e791,newspaper:e792,newspaper--fill:e793,newspaper-jw:e794,newspaper-jw--fill:e795,note:e796,note--fill:e797,note-plus:e798,note-plus--fill:e799,outline:e79a,outline--bold:e79b,page-arrow-up-down:e79c,page-arrow-up-down--fill:e79d,pages-spread:e79e,pages-spread--fill:e79f,pages-vertical:e7a0,pages-vertical--fill:e7a1,paper-airplane:e7a2,paper-airplane--fill:e7a3,parallel-bars-circle:e7a4,parallel-bars-circle--fill:e7a5,pause:e7a6,pause--bold:e7a7,pause-circle:e7a8,pause-circle--fill:e7a9,pencil:e7aa,pencil--fill:e7ab,person-circle:e7ac,person-circle--fill:e7ad,person-mirror:e7ae,person-mirror--fill:e7af,person-plus:e7b0,person-plus--fill:e7b1,person-raised-hand:e7b2,person-raised-hand--fill:e7b3,person-speech-balloon:e7b4,person-speech-balloon--fill:e7b5,person-studying:e7b6,person-studying--fill:e7b7,person-thinking:e7b8,person-thinking--fill:e7b9,persons:e7ba,persons--fill:e7bb,persons-bible-study:e7bc,persons-bible-study--fill:e7bd,persons-doorstep:e7be,persons-doorstep--fill:e7bf,play:e7c0,play--fill:e7c1,play-circle:e7c2,play-circle--fill:e7c3,plus:e7c4,plus--bold:e7c5,printed-text:e7c6,printed-text--fill:e7c7,printer:e7c8,printer--fill:e7c9,publication-video-music:e7ca,publication-video-music--fill:e7cb,publications-pile:e7cc,publications-pile--fill:e7cd,puzzle-pieces:e7ce,puzzle-pieces--fill:e7cf,question-circle:e7d0,question-circle--fill:e7d1,question-speech-bubble:e7d2,question-speech-bubble--fill:e7d3,question-square:e7d4,question-square--fill:e7d5,questions-answers:e7d6,questions-answers--fill:e7d7,quote-circle:e7d8,quote-circle--fill:e7d9,rocket:e7da,rocket--fill:e7db,rocket-crossed:e7dc,rocket-crossed--fill:e7dd,rss:e7de,rss--bold:e7df,ruby-furigana:e7e0,ruby-furigana--bold:e7e1,ruby-pinyin:e7e2,ruby-pinyin--bold:e7e3,ruby-yale:e7e4,ruby-yale--bold:e7e5,scales:e7e6,scales--fill:e7e7,scissors:e7e8,scissors--bold:e7e9,screen-chevrons-outwards:e7ea,screen-chevrons-outwards--fill:e7eb,screen-square-bottom:e7ec,screen-square-bottom--fill:e7ed,screen-square-bottom-left:e7ee,screen-square-bottom-left--fill:e7ef,screen-square-bottom-right:e7f0,screen-square-bottom-right--fill:e7f1,screen-square-center:e7f2,screen-square-center--fill:e7f3,screen-square-left:e7f4,screen-square-left--fill:e7f5,screen-square-right:e7f6,screen-square-right--fill:e7f7,screen-square-top:e7f8,screen-square-top--fill:e7f9,screen-square-top-left:e7fa,screen-square-top-left--fill:e7fb,screen-square-top-right:e7fc,screen-square-top-right--fill:e7fd,scroll:e7fe,scroll--fill:e7ff,share:e800,share--fill:e801,sheep:e802,sheep--fill:e803,sign-jw:e804,sign-jw--fill:e805,sign-language:e806,sign-language--fill:e807,sign-language-crossed:e808,sign-language-crossed--fill:e809,sister:e80a,sister--fill:e80b,sister-cart:e80c,sister-cart--fill:e80d,sound:e80e,sound--fill:e80f,sound-x:e810,sound-x--fill:e811,speaker:e812,speaker--fill:e813,speaker-audience:e814,speaker-audience--fill:e815,speaker-presentation-audience:e816,speaker-presentation-audience--fill:e817,speech-balloon:e818,speech-balloon--fill:e819,speech-balloon-three-dots:e81a,speech-balloon-three-dots--fill:e81b,speedometer:e81c,speedometer--fill:e81d,square:e81e,square--fill:e81f,square-arrow-diagonal-up:e820,square-arrow-diagonal-up--fill:e821,square-arrow-up:e822,square-arrow-up--fill:e823,square-magnifying-glass:e824,square-magnifying-glass--fill:e825,square-share:e826,square-share--fill:e827,square-stack:e828,square-stack--fill:e829,square-stack-arrow-diagonal-down:e82a,square-stack-arrow-diagonal-down--fill:e82b,square-stack-border:e82c,square-stack-border--fill:e82d,square-stack-border-dashed:e82e,square-stack-border-dashed--fill:e82f,square-stack-border-x:e830,square-stack-border-x--fill:e831,star:e832,star--fill:e833,stethoscope:e834,stethoscope--bold:e835,stopwatch:e836,stopwatch--fill:e837,stream:e838,stream--bold:e839,sun-half-fill:e83a,sun-half-fill--bold:e83b,t:e83c,t--bold:e83d,tag:e83e,tag--fill:e83f,tag-crossed:e840,tag-crossed--fill:e841,tag-plus:e842,tag-plus--fill:e843,target-arrow:e844,target-arrow--fill:e845,teenagers:e846,teenagers--fill:e847,text-1:e848,text-1--bold:e849,text-align-center:e84a,text-align-center--bold:e84b,text-align-left:e84c,text-align-left--bold:e84d,text-align-right:e84e,text-align-right--bold:e84f,text-box:e850,text-box--fill:e851,text-capital-a:e852,text-capital-a--bold:e853,text-chevron-left:e854,text-chevron-left--bold:e855,text-chevron-right:e856,text-chevron-right--bold:e857,text-lock:e858,text-lock--bold:e859,text-lock-unlocked:e85a,text-lock-unlocked--bold:e85b,text-paintbrush:e85c,text-paintbrush--fill:e85d,text-pencil:e85e,text-pencil--bold:e85f,text-size:e860,text-size--bold:e861,text-square:e862,text-square--fill:e863,text-underline-check:e864,text-underline-check--bold:e865,three-brothers:e866,three-brothers--fill:e867,three-dots-horizontal:e868,three-dots-horizontal--fill:e869,three-dots-vertical:e86a,three-dots-vertical--fill:e86b,toolbox:e86c,toolbox--fill:e86d,tract-stack:e86e,tract-stack--fill:e86f,trash:e870,trash--fill:e871,tray-arrow-down:e872,tray-arrow-down--fill:e873,triangle-double-left:e874,triangle-double-left--fill:e875,triangle-double-right:e876,triangle-double-right--fill:e877,triangle-to-bar-left:e878,triangle-to-bar-left--fill:e879,triangle-to-bar-right:e87a,triangle-to-bar-right--fill:e87b,triangles-left-right:e87c,triangles-left-right--fill:e87d,tv:e87e,tv--bold:e87f,two-horizontal-bar:e880,two-horizontal-bar--bold:e881,underline:e882,underline--bold:e883,vernacular-text:e884,vernacular-text--bold:e885,video:e886,video--fill:e887,video-camera:e888,video-camera--fill:e889,video-camera-crossed:e88a,video-camera-crossed--fill:e88b,video-encoding:e88c,video-encoding--fill:e88d,video-music:e88e,video-music--fill:e88f,video-stack:e890,video-stack--fill:e891,watchtower:e892,watchtower--fill:e893,watchtower-square:e894,watchtower-square--fill:e895,waveform:e896,waveform--bold:e897,webpage:e898,webpage--fill:e899,wheat:e89a,wheat--fill:e89b,wine-bread:e89c,wine-bread--fill:e89d,woman-praying:e89e,woman-praying--fill:e89f,woman-sun:e8a0,woman-sun--fill:e8a1,x:e8a2,x--bold:e8a3,x-circle:e8a4,x-circle--fill:e8a5,bookmark-stack-arrow:e8a6,bookmark-stack-arrow--fill:e8a7,book-stack-alphabet:e8a8,book-stack-alphabet--fill:e8a9,clip-chevrons-outward-line:e8aa,clip-chevrons-outward-line--fill:e8ab,cloud-check:e8ac,cloud-check--fill:e8ad,cloud-exclamation:e8ae,cloud-exclamation--fill:e8af,cloud-gear:e8b0,cloud-gear--fill:e8b1,cloud-x:e8b2,cloud-x--fill:e8b3,device-arrow-left:e8b4,device-arrow-left--fill:e8b5,device-arrow-right:e8b6,device-arrow-right--fill:e8b7,device-arrows-left-right:e8b8,device-arrows-left-right--fill:e8b9,exclamation-triangle:e8ba,exclamation-triangle--fill:e8bb,minus-circle:e8bc,minus-circle--fill:e8bd,plus-circle:e8be,plus-circle--fill:e8bf,qr-code:e8c0,qr-code--bold:e8c1,six-dots-horizontal:e8c2,six-dots-horizontal--bold:e8c3,six-dots-vertical:e8c4,six-dots-vertical--bold:e8c5,speech-balloon-language-plus:e8c6,speech-balloon-language-plus--fill:e8c7,square-arrow-left-down:e8c8,square-arrow-left-down--fill:e8c9,square-arrow-up-right:e8ca,square-arrow-up-right--fill:e8cb,star-crossed:e8cc,star-crossed--fill:e8cd,text-size-large:e8ce,text-size-large--bold:e8cf,text-size-small:e8d0,text-size-small--bold:e8d1,highlighter:e8d2,jwlibrary:e8d3,hand-pointing-fill:e732';
const ICONS = new Map(ICON_DATA.split(',').map(x => { const i = x.lastIndexOf(':'); return [x.slice(0, i), parseInt(x.slice(i + 1), 16)]; }));
const iconKey = t => String(t).toLowerCase().replace(/^:+|:+$/g, '').trim().replace(/[\s_]+/g, '-');
const iconSpanHtml = cp => `<span class="ne-icon jwf-jw-icons-all" data-cp="${cp.toString(16)}" contenteditable="false">${String.fromCodePoint(cp)}</span>`; // couleur temporaire = « couleur par défaut »

const TOOLS = [
    ['undo', 'jwi-arrow-curved-left'], ['redo', 'jwi-arrow-curved-right'], '|',
    ['bold', 'jwi-bold'], ['italic', 'jwi-italic'], ['underline', 'jwi-underline'], ['color', 'jwi-text-paintbrush'],
    ['caps', 'jwi-text-capital-a'], ['clear', 'jwi-trash'], '|',
    ['left', 'jwi-text-align-left'], ['center', 'jwi-text-align-center'], ['right', 'jwi-text-align-right'],
    ['outdent', 'jwi-text-chevron-left'], ['indent', 'jwi-text-chevron-right'], '|',
    ['ul', 'jwi-list-bulleted'], ['ol', 'jwi-list-numbered'], ['checklist', 'jwi-checklist'], ['quote', 'jwi-quote-circle'], '|',
    ['link', 'jwi-link'], ['unlink', 'jwi-link-crossed'], ['article', 'jwi-article'], ['publication', 'jwi-publications-pile'],
    ['media', 'jwi-video-music'], ['image', 'jwi-image'], ['grid', 'jwi-boxes-masonry'], ['date', 'jwi-calendar'], ['icon', 'jwi-puzzle-pieces'], '|',
    ['spell', 'jwi-text-underline-check']
];
// Icône placée DANS les liens <a> pour les distinguer (verset, document, publication, média)
const linkKind = href => { const m = /^jwpub:\/\/([bdpm])\//i.exec(href || ''); return m ? m[1].toLowerCase() : ''; };
const iconHtml = () => '';   // les liens (verset, document, publication, média) n'ont plus de logo : lien classique

// Clés de traduction (titre / note / catégorie réutilisent les clés de DocumentView ; le reste utilise ne_<clé>)
const KEYMAP = { title: 'noteTitlePlaceholder', note: 'noteContentPlaceholder', addCategory: 'addCategory' };

/* ==========================================================================
   HÔTE
   ========================================================================== */
const hooks = {};
function configure(h) { Object.assign(hooks, h || {}); }
function L(key) {
    const k = KEYMAP[key] || ('ne_' + key);
    return hooks.t ? hooks.t(k, key) : key;
}
function callFlutter(name, ...args) {
    try {
        if (window.webview_plus && window.webview_plus.callHandler) return window.webview_plus.callHandler(name, ...args);
    } catch (e) { console.error(name, e); }
    return Promise.resolve(null);
}
const extraTags = new Map();   // tags créés depuis cette page avant que l'hôte n'ait rafraîchi sa liste
const getTags = () => {
    const base = (hooks.getTags ? hooks.getTags() : null) || [];
    if (!extraTags.size) return base;
    const ids = new Set(base.map(t => t.TagId));
    return base.concat(Array.from(extraTags.values()).filter(t => !ids.has(t.TagId)));
};
const isReadOnly = () => !!(hooks.isReadOnly && hooks.isReadOnly());
const esc = s => String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const noteClass = idx => 'note-' + (NOTE_COLORS[idx ?? 0] || 'gray');
function parseTagIds(v) {
    if (Array.isArray(v)) return v.map(Number).filter(n => !isNaN(n));
    if (typeof v === 'string' && v !== '') return v.split(',').map(s => parseInt(s, 10)).filter(n => !isNaN(n));
    return [];
}

/* ==========================================================================
   MODÈLE PARTAGÉ PAR GUID (une note peut être affichée à plusieurs endroits : dashboard, onglets, versets...)
   ========================================================================== */
const models = new Map();   // guid -> { guid, title, content, tagIds, colorIndex, dirty, _t }
const cards = new Map();    // guid -> Set<card>
let activeCard = null;

const liveCards = guid => Array.from(cards.get(guid) || []).filter(c => c.el.isConnected);
function pruneCards(guid) {
    const s = cards.get(guid);
    if (!s) return;
    s.forEach(c => { if (!c.el.isConnected) s.delete(c); });
}

function saveNow(m) {
    clearTimeout(m._t);
    if (!m.dirty) return;
    m.dirty = false;
    const src = m._src; m._src = null;
    if (src) {                                                // sérialisation (coûteuse) : une seule fois, à l'enregistrement
        m.content = serialize(src);
        liveCards(m.guid).forEach(o => { if (o !== src && o.editor !== document.activeElement) { o.editor.innerHTML = loadContent(m.content); } });
    }
    callFlutter('updateNote', { Guid: m.guid, Title: m.title, Content: m.content });
    if (hooks.onSaved) hooks.onSaved(m.guid, m.title, m.content);
}
function scheduleSave(m) { m.dirty = true; clearTimeout(m._t); m._t = setTimeout(() => saveNow(m), 700); }   // sérialisation + envoi à Flutter : seulement quand la frappe s'arrête
function flush() { models.forEach(saveNow); }
window.addEventListener('pagehide', flush);
document.addEventListener('visibilitychange', () => { if (document.hidden) flush(); });

/* ==========================================================================
   CONTENU : chargement / sérialisation / assainissement
   ========================================================================== */
function loadContent(raw) {
    if (!raw) return '';
    if (raw.startsWith(RICH_MARK)) return sanitize(raw.slice(RICH_MARK.length));
    return raw.split('\n').map(l => l === '' ? '<div><br></div>' : `<div>${esc(l)}</div>`).join('');   // ancienne note en texte brut
}
function serialize(card) {
    stripFileSrc = true;                                   // images « data-file » : le src (base64) n'est jamais stocké dans la note
    let html;
    try { html = sanitize(card.editor.innerHTML); } finally { stripFileSrc = false; }
    const hasMedia = /<(img|li|table)\b/i.test(html);
    if (!card.editor.textContent.replace(/[​\s]/g, '') && !hasMedia) return '';
    return RICH_MARK + html;
}

const ALLOWED_TAGS = new Set(['B', 'STRONG', 'I', 'EM', 'U', 'A', 'UL', 'OL', 'LI', 'BLOCKQUOTE', 'BR', 'DIV', 'P', 'SPAN', 'IMG', 'FONT', 'TABLE', 'TBODY', 'TR', 'TD']);
const DROP_TAGS = new Set(['SCRIPT', 'STYLE', 'IFRAME', 'OBJECT', 'EMBED', 'LINK', 'META', 'SVG', 'MATH', 'FORM', 'INPUT', 'TEXTAREA', 'BUTTON', 'VIDEO', 'AUDIO', 'TEMPLATE', 'NOSCRIPT']);
const BLOCK_TAGS = new Set(['DIV', 'P', 'LI', 'BLOCKQUOTE', 'UL', 'OL']);
const SAFE_HREF = /^(https?:|mailto:|tel:|jwpub:\/\/)/i;
const SAFE_IMG = /^(data:image\/(png|jpe?g|gif|webp|svg\+xml|bmp);base64,|https:\/\/)/i;
const SAFE_FILE = /^[A-Za-z0-9._-]{1,120}$/;               // nom de fichier d'un IndependentMedia (dossier userData)
let stripFileSrc = false;
const SAFE_COLOR = /^(#[0-9a-f]{3,8}|rgba?\([\d\s.,%]+\)|(?!inherit|initial|unset|currentcolor|transparent)[a-z]+)$/i;

function sanitize(html) {
    const doc = new DOMParser().parseFromString('<body>' + html + '</body>', 'text/html'); // document inerte : rien n'est exécuté / chargé
    const out = document.createElement('div');
    sanitizeInto(doc.body, out);
    return out.innerHTML;
}
function sanitizeInto(src, dst) {
    for (const n of Array.from(src.childNodes)) {
        if (n.nodeType === 3) { dst.appendChild(document.createTextNode(n.data)); continue; }
        if (n.nodeType !== 1) continue;
        const tag = n.tagName;
        if (DROP_TAGS.has(tag)) continue;
        if (n.classList && n.classList.contains('jw-ico')) continue;          // anciennes icônes de liens : supprimées (liens classiques)
        if (tag === 'SPAN' && n.classList.contains('ne-icon')) {              // icône de la police JW (code Unicode privé)
            const cp = parseInt(n.getAttribute('data-cp') || '', 16);
            if (cp >= 0xE000 && cp <= 0xF8FF) {
                const ic = document.createElement('span');
                ic.className = 'ne-icon jwf-jw-icons-all'; ic.setAttribute('data-cp', cp.toString(16)); ic.setAttribute('contenteditable', 'false');
                ic.textContent = String.fromCodePoint(cp);
                dst.appendChild(ic);
            }
            continue;
        }
        if (!ALLOWED_TAGS.has(tag)) { sanitizeInto(n, dst); continue; }
        if (tag === 'BR') { dst.appendChild(document.createElement('br')); continue; }
        if (tag === 'IMG') {
            const s = n.getAttribute('src') || '';
            const f = n.getAttribute('data-file') || '';
            const img = document.createElement('img');
            if (SAFE_FILE.test(f)) {                                         // image stockée dans IndependentMedia, rattachée à la note
                img.setAttribute('data-file', f);
                if (!stripFileSrc && SAFE_IMG.test(s)) img.setAttribute('src', s);
            } else if (SAFE_IMG.test(s)) img.setAttribute('src', s);        // ancienne image intégrée (base64)
            else continue;
            if (n.getAttribute('alt')) img.setAttribute('alt', n.getAttribute('alt'));
            dst.appendChild(img);
            continue;
        }
        const style = n.style || {};
        let color = style.color || (tag === 'FONT' ? n.getAttribute('color') : '') || '';
        if (!SAFE_COLOR.test(color)) color = '';
        let align = style.textAlign || n.getAttribute('align') || '';
        if (!/^(left|center|right|justify)$/.test(align)) align = '';

        let el;
        if (tag === 'A') {
            const href = n.getAttribute('href') || '';
            if (!SAFE_HREF.test(href)) { sanitizeInto(n, dst); continue; }
            el = document.createElement('a');
            el.setAttribute('href', href);
            const k = linkKind(href);
            const noIco = n.getAttribute('data-noico') === '1';              // icône retirée volontairement par l'utilisateur
            if (k) {
                el.className = k === 'b' ? 'jw-verse' : 'jw-ref';
                if (noIco) el.setAttribute('data-noico', '1');
                else el.insertAdjacentHTML('afterbegin', iconHtml(k));
            }
        } else if (tag === 'FONT') el = document.createElement('span');
        else if (tag === 'BLOCKQUOTE' && (parseFloat(style.marginLeft) > 0 || parseFloat(style.marginRight) > 0)) el = document.createElement('div');   // retrait (indent) de Chrome, pas une citation
        else el = document.createElement(tag.toLowerCase());
        if (color && tag !== 'A') el.style.color = color;
        if (align && BLOCK_TAGS.has(tag)) el.style.textAlign = align;
        if (BLOCK_TAGS.has(tag)) {                                              // retrait (indent) : marges en px uniquement
            for (const side of ['marginLeft', 'marginRight']) {
                const v = style[side] || '';
                if (/^\d+(\.\d+)?px$/.test(v) && parseFloat(v) > 0 && parseFloat(v) <= 480) el.style[side] = v;
            }
        }
        if (tag === 'UL' && n.classList.contains('ne-checklist')) el.className = 'ne-checklist';
        if (tag === 'OL' && /^\d{1,4}$/.test(n.getAttribute('start') || '')) el.setAttribute('start', n.getAttribute('start'));   // numérotation qui continue après un texte intercalé
        if (tag === 'LI' && n.getAttribute('data-checked') === 'true') el.setAttribute('data-checked', 'true');
        if (tag === 'TABLE') el.className = 'ne-grid';

        let inner = el;
        const wrap = t => { const w = document.createElement(t); inner.appendChild(w); inner = w; };
        const fw = style.fontWeight || '';
        if (fw === 'bold' || fw === 'bolder' || parseInt(fw, 10) >= 600) wrap('b');
        if (style.fontStyle === 'italic') wrap('i');
        if ((style.textDecorationLine || style.textDecoration || '').includes('underline') && tag !== 'A') wrap('u');
        sanitizeInto(n, inner);
        dst.appendChild(el);
    }
}

/* ==========================================================================
   CARTE DE NOTE
   ========================================================================== */
// Titre : une seule ligne logique, mise en forme en ligne (gras, italique, souligné, couleur, alignement).
// Stockage : texte brut s'il n'a aucun style (compatible avec tout le code existant), sinon RICH_MARK + HTML.
function fitTitle() { /* le titre est un div : il s'adapte tout seul */ }
function sanitizeTitle(html) {
    const doc = new DOMParser().parseFromString('<body>' + html + '</body>', 'text/html');
    const out = document.createElement('div');
    let align = '';
    const inl = (src, dst) => {
        for (const n of Array.from(src.childNodes)) {
            if (n.nodeType === 3) { dst.appendChild(document.createTextNode(n.data.replace(/[\r\n]+/g, ' '))); continue; }
            if (n.nodeType !== 1 || DROP_TAGS.has(n.tagName)) continue;
            const tag = n.tagName, st = n.style || {};
            if (tag === 'BR') { dst.appendChild(document.createTextNode(' ')); continue; }
            if (!align) { const a = st.textAlign || n.getAttribute('align') || ''; if (/^(left|center|right)$/.test(a)) align = a; }
            let target = dst;
            const wrap = (t, css) => { const w = document.createElement(t); if (css) w.style.cssText = css; target.appendChild(w); target = w; };
            const fw = st.fontWeight || '';
            if (tag === 'B' || tag === 'STRONG' || fw === 'bold' || fw === 'bolder' || parseInt(fw, 10) >= 600) wrap('b');
            else if (fw === 'normal' || (fw && parseInt(fw, 10) < 600)) wrap('span', 'font-weight:normal');
            if (tag === 'I' || tag === 'EM' || st.fontStyle === 'italic') wrap('i');
            if (tag === 'U' || (st.textDecorationLine || st.textDecoration || '').includes('underline')) wrap('u');
            let color = st.color || (tag === 'FONT' ? n.getAttribute('color') : '') || '';
            if (SAFE_COLOR.test(color) && tag !== 'A') wrap('span', 'color:' + color);
            inl(n, target);
            if (BLOCK_TAGS.has(tag)) dst.appendChild(document.createTextNode(' '));
        }
    };
    inl(doc.body, out);
    let h = out.innerHTML.replace(/\u00a0|&nbsp;/g, ' ').replace(/\s+$/, '').replace(/^\s+/, '');
    if (align) h = `<div style="text-align:${align}">${h}</div>`;
    return h;
}
function loadTitle(raw) {
    if (!raw) return '';
    return raw.startsWith(RICH_MARK) ? sanitizeTitle(raw.slice(RICH_MARK.length)) : esc(raw);
}
function serializeTitle(card) {
    if (!card.titleEl.textContent.replace(/[\u200b\s]/g, '')) return '';
    const html = sanitizeTitle(card.titleEl.innerHTML);
    if (!/<(b|i|u|span|div)\b/i.test(html)) return card.titleEl.textContent.replace(/\s+/g, ' ').trim();   // pas de style : texte brut
    return RICH_MARK + html;
}

function formatNoteDate(value) {
    const d = value ? new Date(value) : null;
    if (!d || isNaN(d)) return '';
    const lang = document.documentElement.lang || navigator.language || 'fr';
    return new Intl.DateTimeFormat(lang, { day: 'numeric', month: 'long', year: 'numeric' }).format(d);
}

function createCard(container, options) {
    const nd = options && options.noteData;
    if (!nd || !nd.noteGuid) { if (hooks.createEmpty) hooks.createEmpty(container); return null; }
    const guid = nd.noteGuid;

    // Modèle : s'il y a déjà une carte vivante, c'est elle la plus à jour (les données reçues peuvent être périmées)
    pruneCards(guid);
    let m = models.get(guid);
    if (!m || liveCards(guid).length === 0) {
        if (m && m.dirty) saveNow(m);
        m = { guid, title: nd.title || '', content: nd.content || '', tagIds: parseTagIds(nd.tagsId), colorIndex: nd.colorIndex || 0, dirty: false };
        models.set(guid, m);
    }

    const el = document.createElement('div');
    el.setAttribute('note-guid', guid);
    el.className = `note-content-wrapper ${noteClass(m.colorIndex)}`;

    // Dans DocumentView les notes sont en lecture seule : on les modifie via « Modifier » du menu « ... » (startEdit).
    // Dans la page de note (standalone) la note est modifiable d'emblée.
    const card = { el, model: m, range: null, popoverKind: null, editing: STANDALONE || editingGuid === guid };
    el.__card = card;

    // « ... » (supprimer / couleur) : géré par l'hôte, absent de la page de note (menu dans l'app bar Flutter)
    if (hooks.showMenu !== false && !STANDALONE) {
        const menu = document.createElement('span');
        menu.className = 'jwf-jw-icons-all jwi-three-dots-horizontal note-menu-btn';
        menu.addEventListener('mouseenter', () => menu.style.opacity = '1');
        menu.addEventListener('mouseleave', () => menu.style.opacity = '0.7');
        menu.addEventListener('click', e => { e.stopPropagation(); openMenu(card, e); });
        el.appendChild(menu);
    }

    // Date en haut à gauche, et hors page de note le bouton « plein écran », comme JW Library
    {
        const head = document.createElement('div');
        head.className = 'note-card-head';
        const date = document.createElement('span');
        date.className = 'note-card-date';
        date.textContent = formatNoteDate(nd.lastModified);
        const expand = document.createElement('span');
        expand.className = 'jwf-jw-icons-all jwi-arrows-outward note-expand-btn';
        expand.addEventListener('click', e => { e.stopPropagation(); flush(); callFlutter('openNoteFullScreen', { Guid: guid }); });
        head.append(date);
        if (!STANDALONE) head.append(expand);
        el.appendChild(head);
    }

    buildToolbar(card);

    card.titleEl = document.createElement('div');
    card.titleEl.className = 'note-title ne-title';
    card.titleEl.setAttribute('role', 'textbox');
    card.titleEl.innerHTML = loadTitle(m.title);
    card.titleEl.dataset.placeholder = L('title');

    card.editor = document.createElement('div');
    card.editor.className = 'note-content ne-editor';
    card.editor.setAttribute('role', 'textbox');
    card.editor.setAttribute('aria-multiline', 'true');
    card.editor.dataset.placeholder = L('note');
    card.editor.innerHTML = loadContent(m.content);
    card.editor.spellcheck = spellOn; card.titleEl.spellcheck = spellOn;

    buildTags(card);

    el.append(card.titleEl, card.editor, card.tagsEl);
    container.appendChild(el);

    if (!cards.has(guid)) cards.set(guid, new Set());
    cards.get(guid).add(card);

    wireEditor(card);
    applyEditable(card);
    fitTitle(card.titleEl);

    // Clic simple sur la carte (hors édition) : notifie l'hôte pour scroller vers l'indicateur de note
    if (!STANDALONE && hooks.onCardClick) {
        el.addEventListener('click', e => {
            // 2e clic d'un double-clic : on annule le simple clic en attente (aller à l'indicateur) ;
            // c'est le double-clic (pointerup) qui ouvre l'édition.
            if (card._clickTimer) { clearTimeout(card._clickTimer); card._clickTimer = null; return; }
            // Fin d'un appui long (la note vient de s'ouvrir dans une nouvelle fenêtre) : pas de clic
            if (card._longPressed) { card._longPressed = false; return; }
            // Ignorer si la carte est en mode édition
            if (card.editing) return;
            // Ignorer si le clic est sur un élément interactif (menu, lien, bouton, tag)
            const target = e.target;
            if (target.closest('.note-menu-btn, a, button, .note-tags, .note-tag-item, .tag-close-btn, .tag-input-field, .add-tag-btn, .ne-tag, .tag-input')) return;
            // Simple clic : on attend un instant pour savoir si c'est le début d'un double-clic
            // (sinon, en portrait, le dialog se fermait au 1er clic et le 2e n'arrivait jamais sur la note).
            card._clickTimer = setTimeout(() => {
                card._clickTimer = null;
                if (!card.editing) hooks.onCardClick(guid);
            }, 250);
        });
    }

    // Appui long sur la carte (hors édition) : la note s'ouvre dans une nouvelle fenêtre
    if (!STANDALONE && hooks.onCardLongPress) wireLongPress(card, guid);

    return el;
}

function wireLongPress(card, guid) {
    const el = card.el;
    let timer = null, x = 0, y = 0;
    const cancel = () => { clearTimeout(timer); timer = null; };
    el.addEventListener('pointerdown', e => {
        cancel();
        card._longPressed = false;
        if (card.editing || e.button > 0) return;
        if (e.target.closest('.note-menu-btn, a, button, .note-tags, .note-tag-item, .tag-close-btn, .tag-input-field, .add-tag-btn, .ne-tag, .tag-input')) return;
        x = e.clientX; y = e.clientY;
        timer = setTimeout(() => {
            timer = null;
            if (card.editing || !el.isConnected) return;
            card._longPressed = true;
            if (card._clickTimer) { clearTimeout(card._clickTimer); card._clickTimer = null; }
            try { getSelection().removeAllRanges(); } catch (_) { /* ignoré */ }
            hooks.onCardLongPress(guid);
        }, 450);
    }, { passive: true });
    el.addEventListener('pointermove', e => { if (timer && Math.hypot(e.clientX - x, e.clientY - y) > 10) cancel(); }, { passive: true });
    ['pointerup', 'pointercancel', 'pointerleave'].forEach(n => el.addEventListener(n, cancel, { passive: true }));
    // Menu de sélection natif (appui long) : pas sur une carte en lecture seule
    el.addEventListener('contextmenu', e => { if (!card.editing && (timer || card._longPressed)) { e.preventDefault(); e.stopPropagation(); } });
}

// Mode lecture global de l'hôte (forcé par setReadOnly, sinon hooks.isReadOnly)
let forcedRO = null;
const globalReadOnly = () => (forcedRO !== null ? forcedRO : isReadOnly());

// Une carte est modifiable si elle est en mode édition (ou standalone) ET que l'hôte n'est pas en mode lecture.
// Lecture seule : ni texte, ni titre, ni barre d'outils, ni ajout / retrait de catégorie (voir NoteView.css).
function applyEditable(card) {
    const editable = !globalReadOnly() && (STANDALONE || card.editing);
    card.editor.contentEditable = editable ? 'true' : 'false';
    card.titleEl.contentEditable = editable ? 'true' : 'false';
    card.el.classList.toggle('ne-readonly', !editable);
    card.el.classList.toggle('ne-edit-mode', editable);
    // Dans un document, les catégories se modifient sans passer par « Modifier » (comme JW Library)
    card.el.classList.toggle('ne-tags-locked', STANDALONE ? !editable : globalReadOnly());
    if (STANDALONE && card.toolbarWrap) card.toolbarWrap.style.display = editable ? '' : 'none';
}
function setReadOnly(ro) {
    forcedRO = !!ro;
    cards.forEach(set => set.forEach(c => { if (forcedRO && !STANDALONE) stopEdit(c); else applyEditable(c); }));
}

let lastPointerAt = 0;
// Note en cours de modification (conservée si DocumentView reconstruit la carte : défilement, plein écran / fenêtré...)
let editingGuid = null;
function resolveCard(target) { return target && target.__card ? target.__card : target; }

// « Modifier » : la carte devient modifiable, la barre d'outils riche apparaît et le curseur est placé dans le texte
function startEdit(target, opts) {
    const card = resolveCard(target);
    if (!card || !card.el || globalReadOnly()) return;
    cards.forEach(set => set.forEach(c => { if (c !== card && c.editing && !STANDALONE) stopEdit(c); }));   // une seule carte à la fois
    const already = card.editing;
    card.editing = true;
    editingGuid = card.model.guid;
    applyEditable(card);
    if (already && card.el.contains(document.activeElement)) return;

    const startedAt = Date.now();
    callFlutter('requestWebViewFocus');                        // le menu Flutter a pu garder le focus natif
    [0, 60, 160, 320, 600].forEach(delay => setTimeout(() => {
        if (!card.editing || !card.el.isConnected || lastPointerAt > startedAt) return;   // l'utilisateur a touché ailleurs : on respecte son choix
        if (card.el.contains(document.activeElement) && document.activeElement !== document.body) return;
        const sel = getSelection(), a = sel.rangeCount ? sel.anchorNode : null;
        if (opts && opts.keepSelection && a && card.el.contains(a)) {          // double clic : le curseur reste là où on a touché
            (card.titleEl.contains(a) ? card.titleEl : card.editor).focus({ preventScroll: true });
        } else focusEnd(card);
    }, delay));
}

function focusEnd(card) {
    try {
        card.editor.focus({ preventScroll: true });
        const r = document.createRange();
        r.selectNodeContents(card.editor); r.collapse(false);
        const sel = getSelection(); sel.removeAllRanges(); sel.addRange(r);
    } catch (_) { /* ignoré */ }
}

// Fin de l'édition (toucher en dehors de la carte) : enregistrement immédiat, retour en lecture seule
function stopEdit(target) {
    const card = resolveCard(target);
    if (!card || STANDALONE || !card.editing) return;
    card.editing = false;
    if (editingGuid === card.model.guid) editingGuid = null;
    saveNow(card.model);
    closePopover(card);
    hideSuggest(); hideTagList();
    if (card.tagInput) { card.tagInput.value = ''; card.tagInput.style.display = 'none'; card.addTagBtn.style.display = 'inline-flex'; }
    if (card.el.contains(document.activeElement)) document.activeElement.blur();
    applyEditable(card);
}

function setCardColor(card, idx) {
    NOTE_COLORS.forEach(c => card.el.classList.remove('note-' + c, 'note-indicator-' + c));
    card.el.classList.add(noteClass(idx));
}
function setColor(guid, idx) {
    const m = models.get(guid);
    if (m) m.colorIndex = idx;
    liveCards(guid).forEach(c => setCardColor(c, idx));
}

// Appliqué quand la note change côté Flutter / autre vue : on ne touche jamais au champ en cours de saisie
function applyData(n) {
    const m = models.get(n.Guid);
    if (!m) return;
    const active = document.activeElement;
    const title = n.Title ?? '', content = n.Content ?? '';
    const tagIds = parseTagIds(n.TagsId);
    m.colorIndex = n.ColorIndex ?? m.colorIndex;
    m.tagIds = tagIds;
    liveCards(n.Guid).forEach(c => {
        if (!m.dirty && c.titleEl !== active && m.title !== title) c.titleEl.innerHTML = loadTitle(title);
        if (!m.dirty && c.editor !== active && m.content !== content) c.editor.innerHTML = loadContent(content);
        renderTags(c);
        setCardColor(c, m.colorIndex);
    });
    if (!m.dirty) { m.title = title; m.content = content; }
}

function removeCards(guid) {
    liveCards(guid).forEach(c => c.el.remove());
    const m = models.get(guid);
    if (m) clearTimeout(m._t);
    models.delete(guid); cards.delete(guid);
}
const instances = guid => liveCards(guid).map(c => c.el);
const contentElement = cardEl => (cardEl && cardEl.__card ? cardEl.__card.editor : null);

// Note neuve / « aller à la note » : on la passe en édition (sauf mode lecture) et on place le curseur
function focusContent(cardEl) {
    const card = cardEl && cardEl.__card;
    if (!card || globalReadOnly()) return;
    if (!card.editing && !STANDALONE) { startEdit(card); return; }
    focusEnd(card);
}

function relocalize() {
    cards.forEach(set => set.forEach(c => {
        c.titleEl.dataset.placeholder = L('title');
        c.editor.dataset.placeholder = L('note');
        updateAddBtn(c);
        c.toolbar.querySelectorAll('[data-act]').forEach(b => { b.title = L(b.dataset.act); b.setAttribute('aria-label', b.title); });
    }));
}

async function openMenu(card, e) {
    const guid = card.model.guid;
    const res = await callFlutter('openNoteMenu', { Guid: guid, x: e.clientX, y: e.clientY });
    if (!res) return;                                        // menu fermé sans choix
    if (res.Edit) { startEdit(card); return; }               // « Modifier »
    if (res.OpenFull) { flush(); callFlutter('openNoteFullScreen', { Guid: guid }); return; }   // plein écran : on enregistre d'abord ce qui est en cours de saisie
    if (res.Guid === '') { if (hooks.removeNote) hooks.removeNote(guid); return; }
    if (res.ColorIndex === card.model.colorIndex) return;
    if (hooks.changeColor) hooks.changeColor(guid, res.ColorIndex);
    setColor(guid, res.ColorIndex);
}

/* ==========================================================================
   ÉDITEUR : événements d'une carte
   ========================================================================== */
let spellOn = true;
try { spellOn = localStorage.getItem('ne-spell') !== '0'; } catch (_) {}
try { document.execCommand('defaultParagraphSeparator', false, 'div'); } catch (_) {}

function onEditorChanged(card) {
    const ed = card.editor;
    if (ed.childNodes.length <= 1 && /^(<br>|<div><br><\/div>)$/.test(ed.innerHTML)) ed.innerHTML = '';   // fait réapparaître le placeholder
    ed.querySelectorAll('.jw-ico').forEach(i => { if (!i.closest('a')) i.remove(); });   // lien retiré : on retire aussi son icône
    dropEmptyIconLinks(card);                                                              // dernière lettre du lien effacée : le lien (et son icône) disparaît
    clearSearchHighlight();
    const m = card.model;
    m._src = card;                                            // sérialisé dans saveNow (pas à chaque frappe : ça saccadait)
    scheduleSave(m);
    updateToolbar(card);
}

function dropEmptyIconLinks(card) {                                                       // dernière lettre d'un lien effacée : le lien disparaît
    card.editor.querySelectorAll('a.jw-verse, a.jw-ref').forEach(a => {
        if (a.textContent.replace(/[\u200b\s]/g, '')) return;
        const sel = getSelection(), caretIn = sel.rangeCount && a.contains(sel.anchorNode);
        const parent = a.parentNode, idx = Array.prototype.indexOf.call(parent.childNodes, a);
        a.remove();
        if (caretIn) {
            const r = document.createRange();
            r.setStart(parent, Math.min(idx, parent.childNodes.length)); r.collapse(true);
            sel.removeAllRanges(); sel.addRange(r);
        }
    });
}

function onTitleChanged(card) {
    const t = card.titleEl;
    t.classList.add('ne-touched');                                   // a été saisi : plus d'indication « Titre », même une fois vidé
    if (!t.textContent && t.innerHTML) t.innerHTML = '';             // fait réapparaître le placeholder
    clearSearchHighlight();
    const m = card.model;
    m.title = serializeTitle(card);
    liveCards(m.guid).forEach(o => { if (o !== card && o.titleEl !== document.activeElement) o.titleEl.innerHTML = loadTitle(m.title); });
    scheduleSave(m);
    updateToolbar(card);
}
// Dans le titre : pas de liste, citation, lien ni image (boutons grisés)
const BLOCK_ACTS = new Set(['ul', 'ol', 'checklist', 'quote', 'outdent', 'indent', 'link', 'unlink', 'article', 'publication', 'media', 'image', 'grid', 'icon']);
function syncToolbarMode(card) { card.toolbar.classList.toggle('ne-title-mode', card.active === card.titleEl); updateToolbar(card); }

const DELIMITER = /[\s .,;!?)»]/;
function wireEditor(card) {
    const { editor, titleEl, el } = card;

    titleEl.addEventListener('input', () => onTitleChanged(card));
    titleEl.addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); editor.focus(); } });
    titleEl.addEventListener('paste', e => {                      // titre : texte brut uniquement
        e.preventDefault();
        const t = ((e.clipboardData && e.clipboardData.getData('text/plain')) || '').replace(/\s+/g, ' ');
        document.execCommand('insertText', false, t);
    });
    titleEl.addEventListener('drop', e => e.preventDefault());
    // Élément actif (titre ou texte) : c'est sur lui que la barre d'outils agit
    editor.addEventListener('focus', () => { card.active = editor; syncToolbarMode(card); });
    titleEl.addEventListener('focus', () => { card.active = titleEl; syncToolbarMode(card); });

    editor.addEventListener('paste', e => {
        e.preventDefault();
        const cd = e.clipboardData;
        if (!cd) return;
        const img = Array.from(cd.files || []).find(f => f.type.startsWith('image/'));
        if (img) { saveImageFile(card, img); return; }
        const html = cd.getData('text/html');
        if (html) document.execCommand('insertHTML', false, sanitize(html));
        else document.execCommand('insertText', false, cd.getData('text/plain'));
        onEditorChanged(card);
    });

    editor.addEventListener('beforeinput', e => {
        // Entrée juste après une référence complète (« Mt 24:14 ») : lien avant le retour à la ligne
        if (card.tableSel && !/^delete/.test(e.inputType || '')) clearTableSel(card);
        if ((e.inputType === 'deleteContentBackward' || e.inputType === 'deleteContentForward') && tryDeleteTable(card, e.inputType === 'deleteContentForward')) { e.preventDefault(); return; }
        if (e.inputType === 'insertParagraph' || e.inputType === 'insertLineBreak') tryAutoLink(card, 0);
        // Entrée sur un numéro / une puce VIDE au milieu d'une liste : une ligne de texte libre s'intercale au-dessus (marche aussi au clavier tactile)
        if (e.inputType === 'insertParagraph' && trySplitListForText(card)) { e.preventDefault(); return; }
        // Retour arrière au début d'une puce / d'un numéro : on sort l'élément de la liste (au lieu de le fusionner avec le précédent)
        if (e.inputType === 'deleteContentBackward' && tryLiftListItem(card)) { e.preventDefault(); return; }
        // Retour arrière juste après l'icône d'un lien : on retire l'icône (et on s'en souvient : data-noico)
        if (e.inputType === 'deleteContentBackward' && dropLinkIcon(card)) e.preventDefault();
    });

    // Appui long sur un verset : barre grise (copier / ouvrir dans une fenêtre / écrire le verset dans la note)
    const lp = { t: 0, x: 0, y: 0, fired: false };
    const verseLinkOf = t => { const a = t && t.closest && t.closest('a.jw-verse'); return a && editor.contains(a) ? a : null; };
    const openVerseTb = a => { lp.fired = true; lp.t = 0; showVerseToolbar(card, a); };
    editor.addEventListener('pointerdown', e => {
        lp.fired = false; clearTimeout(lp.t); lp.t = 0;
        const a = verseLinkOf(e.target);
        if (!a || (e.pointerType === 'mouse' && e.button !== 0)) return;
        lp.x = e.clientX; lp.y = e.clientY;
        lp.t = setTimeout(() => openVerseTb(a), 450);
    }, true);
    editor.addEventListener('pointermove', e => { if (lp.t && Math.hypot(e.clientX - lp.x, e.clientY - lp.y) > 10) { clearTimeout(lp.t); lp.t = 0; } });
    ['pointerup', 'pointercancel'].forEach(t => editor.addEventListener(t, () => { clearTimeout(lp.t); lp.t = 0; }, true));
    editor.addEventListener('contextmenu', e => {                              // appui long natif / clic droit : même barre, sans menu du système
        const a = verseLinkOf(e.target);
        if (!a) return;
        e.preventDefault();
        if (!lp.fired) openVerseTb(a);
    });

    // Lien : un toucher ouvre le lien SANS donner le focus à l'éditeur (donc pas de clavier)
    let editorWasFocused = false;
    editor.addEventListener('pointerdown', () => { editorWasFocused = document.activeElement === editor; }, true);
    editor.addEventListener('mousedown', e => { if (e.target.closest && e.target.closest('a')) e.preventDefault(); });
    editor.__afterLinkTap = () => { if (!editorWasFocused && document.activeElement === editor) editor.blur(); };

    editor.addEventListener('input', e => {
        escapedAt = null; pending = null;
        const type = e.inputType || '';
        if (type === 'insertParagraph') {                                      // nouvelle ligne d'une liste à cocher : décochée
            const li = closestIn(card, 'li');
            if (li && li.parentElement && li.parentElement.classList.contains('ne-checklist')) li.removeAttribute('data-checked');
        }
        if (!/^(delete|history|format)/.test(type)) {
            const sel = getSelection(), node = sel.anchorNode;
            if (sel.isCollapsed && node && node.nodeType === 3 && sel.anchorOffset > 0 && DELIMITER.test(node.data[sel.anchorOffset - 1])) tryAutoLink(card, 1);
            if (e.data === ':') { tryColonIcon(card); tryColonVerse(card); }
        }
        if (/^delete/.test(type)) cleanupLists(card);                          // suppression : pas de liste vide ni de numérotation cassée
        onEditorChanged(card);
    });

    editor.addEventListener('click', () => { if (card.tableSel) clearTableSel(card); });
    editor.addEventListener('click', e => {
        const li = e.target;
        if (li.tagName === 'LI' && li.parentElement && li.parentElement.classList.contains('ne-checklist') && !globalReadOnly()) {
            const r = li.getBoundingClientRect(), rtl = getComputedStyle(li).direction === 'rtl';
            const off = rtl ? r.right - e.clientX : e.clientX - r.left;
            if (off >= 0 && off < 30) {                                           // clic sur la case
                e.preventDefault();
                if (li.getAttribute('data-checked') === 'true') li.removeAttribute('data-checked'); else li.setAttribute('data-checked', 'true');
                onEditorChanged(card);
                return;
            }
        }
        const a = e.target.closest && e.target.closest('a');
        if (a && editor.contains(a)) {
            if (lp.fired) { lp.fired = false; e.preventDefault(); e.stopPropagation(); return; }   // fin d'un appui long : pas d'ouverture
            e.preventDefault(); e.stopPropagation();
            // On ouvre un verset / une publication / un lien : le clavier doit se fermer (avant, il restait
            // ouvert s'il l'était, ou s'ouvrait au tap)
            editor.blur();
            const s = getSelection(); if (s) s.removeAllRanges();
            openHref(a.getAttribute('href') || '', a);
            return;
        }
        editor.querySelectorAll('img.selected').forEach(i => i.classList.remove('selected'));
        if (e.target.tagName === 'IMG' && !card.el.classList.contains('ne-readonly')) {   // Suppr / Retour arrière supprime l'image
            const r = document.createRange(); r.selectNode(e.target);
            const sel = getSelection(); sel.removeAllRanges(); sel.addRange(r);
            e.target.classList.add('selected');
        }
    });

    let hyd = 0;
    new MutationObserver(() => { if (!hyd) hyd = requestAnimationFrame(() => { hyd = 0; hydrateImages(editor); }); }).observe(editor, { childList: true, subtree: true });
    hydrateImages(editor);
    editor.addEventListener('keydown', e => onEditorKeydown(card, e));
    editor.addEventListener('blur', () => setTimeout(() => { if (!suggestEl || !suggestEl.contains(document.activeElement)) hideSuggest(); }, 120));
}

// Retour arrière au tout début du texte d'un lien : supprime son icône (verset / document / publication / média)
function dropLinkIcon(card) {
    const sel = getSelection();
    if (!sel.rangeCount || !sel.isCollapsed || !sel.anchorNode) return false;
    let n = sel.anchorNode; if (n.nodeType === 3) n = n.parentElement;
    const a = n && n.closest && n.closest('a');
    if (!a || !card.editor.contains(a)) return false;
    const ico = a.querySelector('.jw-ico');
    if (!ico) return false;
    const r = document.createRange();
    r.selectNodeContents(a); r.setEnd(sel.anchorNode, sel.anchorOffset);
    if (r.toString().replace(/\u200b/g, '') !== '') return false;          // le curseur n'est pas au début du lien
    ico.remove();
    a.setAttribute('data-noico', '1');
    onEditorChanged(card);
    return true;
}

function openHref(href, el) {
    if (hooks.openLink) { hooks.openLink(href, el); return; }
    // Lien de verset : une ou plusieurs plages enchaînées par des tirets (anciennes virgules relues) ; on ouvre de la première à la dernière
    const mm = href.match(/^jwpub:\/\/b\/([^/]+)\/(\d+:\d+:\d+(?:[-,]\d+:\d+:\d+)+)$/);
    const pts = mm ? mm[2].split(/[-,]/) : [];
    if (mm && pts.length % 2 === 0) {
        const f = pts[0].split(':').concat(pts[1].split(':')).map(Number);
        const l = pts[pts.length - 2].split(':').concat(pts[pts.length - 1].split(':')).map(Number);
        callFlutter('openVerse', { href, book: f[0], chapter: f[1], verse: f[2], lastBook: l[3], lastChapter: l[4], lastVerse: l[5] });
    }
    else if (/^jwpub:\/\/[dpm]\//i.test(href)) callFlutter('openJwLink', { href });
    else if (/^(https?:|mailto:|tel:)/i.test(href)) callFlutter('openLink', { url: href });
}

/* ==========================================================================
   SÉLECTION / BARRE D'OUTILS
   ========================================================================== */
function cardFromNode(n) {
    if (!n) return null;
    if (n.nodeType === 3) n = n.parentElement;
    const ed = n && n.closest && n.closest('.ne-editor, .ne-title');
    const w = ed && ed.closest('[note-guid]');
    return w ? w.__card || null : null;
}
function cardFromSelection() {
    const sel = getSelection();
    return sel.rangeCount ? cardFromNode(sel.anchorNode) : null;
}
function saveRange(card) { const c = cardFromSelection(); if (c === card) card.range = getSelection().getRangeAt(0).cloneRange(); }
function restoreRange(card) {
    (card.active || card.editor).focus();
    if (card.range) { const sel = getSelection(); sel.removeAllRanges(); sel.addRange(card.range); }
}
function closestIn(card, selector) {
    if (cardFromSelection() !== card) return null;
    let n = getSelection().anchorNode;
    if (n.nodeType === 3) n = n.parentElement;
    const e = n && n.closest(selector);
    return e && card.editor.contains(e) ? e : null;
}

function exec(card, cmd, val) {
    const target = card.active || card.editor;
    if (cardFromSelection() !== card) restoreRange(card); else target.focus();
    document.execCommand('styleWithCSS', false, cmd === 'foreColor' || cmd.startsWith('justify') || cmd === 'indent' || cmd === 'outdent');
    document.execCommand(cmd, false, val === undefined ? null : val);
    document.execCommand('styleWithCSS', false, false);
    if (target === card.titleEl) onTitleChanged(card); else onEditorChanged(card);
}

function setActive(card, act, on) {
    const b = card.toolbar.querySelector(`[data-act="${act}"]`);
    if (b) b.classList.toggle('active', !!on);
}
const tbTimers = new Map();
function updateToolbar(card) {                       // différé : pas de travail de mise en page pendant la frappe
    clearTimeout(tbTimers.get(card));
    tbTimers.set(card, setTimeout(() => { tbTimers.delete(card); updateToolbarNow(card); }, 150));
}
function updateToolbarNow(card) {
    try { if (card.toolbarWrap && card.el) applyNoteToolbarColors(card.toolbarWrap, card.el); } catch (e) { /* couleurs par défaut */ }
    const inEd = cardFromSelection() === card;
    const st = cmd => { try { return inEd && document.queryCommandState(cmd); } catch (_) { return false; } };
    setActive(card, 'bold', st('bold')); setActive(card, 'italic', st('italic')); setActive(card, 'underline', st('underline'));
    const c = st('justifyCenter'), r = st('justifyRight');
    setActive(card, 'center', c); setActive(card, 'right', r); setActive(card, 'left', inEd && !c && !r);
    setActive(card, 'ul', st('insertUnorderedList')); setActive(card, 'ol', st('insertOrderedList'));
    setActive(card, 'quote', !!closestIn(card, 'blockquote'));
    setActive(card, 'checklist', !!closestIn(card, 'ul.ne-checklist'));
    setActive(card, 'link', !!closestIn(card, 'a'));
    setActive(card, 'spell', spellOn);
}

// Couleurs de la barre d'outils = celles de la note (comme dans la page de note) : fond OPAQUE réellement affiché derrière
// la carte (on remonte les parents et on compose les couleurs translucides) et couleur du texte de la carte.
function applyNoteToolbarColors(wrap, cardEl) {
    if (!wrap || !cardEl || typeof getComputedStyle !== 'function') return;
    const layers = [];
    for (let n = cardEl; n && n.nodeType === 1; n = n.parentElement) {
        const m = getComputedStyle(n).backgroundColor.match(/rgba?\(([^)]+)\)/);
        if (!m) continue;
        const p = m[1].split(',').map(x => parseFloat(x));
        const a = p.length > 3 ? p[3] : 1;
        if (!(a > 0)) continue;
        layers.push([p[0], p[1], p[2], a]);
        if (a >= 1) break;
    }
    const dark = document.body.classList.contains('cc-theme--dark');
    let base = dark ? [66, 66, 66] : [255, 255, 255];
    let i = layers.length - 1;
    if (i >= 0 && layers[i][3] >= 1) { base = layers[i].slice(0, 3); i--; }
    for (; i >= 0; i--) {
        const [r, g, b, a] = layers[i];
        base = [r * a + base[0] * (1 - a), g * a + base[1] * (1 - a), b * a + base[2] * (1 - a)];
    }
    wrap.style.setProperty('--ne-tb-bg', `rgb(${base.map(Math.round).join(',')})`);
    const fg = getComputedStyle(cardEl).color;
    if (fg) wrap.style.setProperty('--ne-tb-fg', fg);
}

function buildToolbar(card) {
    const wrap = document.createElement('div');
    wrap.className = 'ne-toolbar-wrap';
    const bar = document.createElement('div');
    bar.className = 'ne-toolbar';
    TOOLS.forEach(t => {
        if (t === '|') { const s = document.createElement('span'); s.className = 'ne-sep'; bar.appendChild(s); return; }
        const b = document.createElement('button');
        b.type = 'button'; b.className = `ne-btn jwf-jw-icons-all ${t[1]}`; b.dataset.act = t[0];
        b.title = L(t[0]); b.setAttribute('aria-label', b.title);
        bar.appendChild(b);
    });
    const pop = document.createElement('div');
    pop.className = 'ne-popover'; pop.hidden = true;
    wrap.append(bar, pop);
    if (STANDALONE) {                                                       // hors de .ne-scroll : toujours visible, même tout en bas d'une longue note
        const host = document.getElementById('ne-standalone');
        host.querySelectorAll(':scope > .ne-toolbar-wrap').forEach(w => w.remove());
        host.insertBefore(wrap, document.getElementById('ne-scroll'));
    } else card.el.insertBefore(wrap, card.el.firstChild);   // en haut de la note : collée en haut (sticky) quand la note défile
    card.toolbar = bar; card.popover = pop; card.toolbarWrap = wrap;
    // Souris (Windows) : la molette fait défiler la barre horizontalement, et on peut aussi la glisser ; scrollbar masquée (CSS)
    bar.addEventListener('wheel', e => {
        if (bar.scrollWidth <= bar.clientWidth) return;
        const d = Math.abs(e.deltaX) > Math.abs(e.deltaY) ? e.deltaX : e.deltaY;
        if (!d) return;
        e.preventDefault();
        bar.scrollLeft += d * (e.deltaMode === 1 ? 33 : 1);
    }, { passive: false });
    let drag = null, dragged = false;
    bar.addEventListener('pointerdown', e => {
        if (e.pointerType !== 'mouse' || e.button !== 0 || bar.scrollWidth <= bar.clientWidth) return;
        drag = { x: e.clientX, left: bar.scrollLeft }; dragged = false;
    });
    window.addEventListener('pointermove', e => {
        if (!drag) return;
        const dx = e.clientX - drag.x;
        if (!dragged && Math.abs(dx) < 5) return;
        dragged = true; bar.scrollLeft = drag.left - dx;
    });
    window.addEventListener('pointerup', () => { drag = null; });
    bar.addEventListener('click', e => { if (dragged) { e.preventDefault(); e.stopPropagation(); dragged = false; } }, true);   // un glisser n'active pas le bouton survolé

    // PC : la molette fait défiler la barre horizontalement
    bar.addEventListener('wheel', e => {
        if (bar.scrollWidth <= bar.clientWidth) return;
        const d = Math.abs(e.deltaX) > Math.abs(e.deltaY) ? e.deltaX : e.deltaY;
        bar.scrollLeft += d; e.preventDefault();
    }, { passive: false });

    // Position de défilement de la barre mémorisée : déplacer la barre dans le DOM (épinglage au-dessus du clavier),
    // la masquer / réafficher ou ouvrir un popover / dialogue la remettait au début.
    bar._sl = 0; bar._lastUser = 0;
    const markUser = () => { bar._lastUser = performance.now(); };
    ['pointerdown', 'touchstart', 'wheel'].forEach(ev => bar.addEventListener(ev, markUser, { passive: true }));
    bar.addEventListener('scroll', () => {
        // Un retour à 0 sans geste de l'utilisateur = réinitialisation due au DOM : on ne l'enregistre pas
        if (bar.scrollLeft === 0 && bar._sl > 0 && performance.now() - bar._lastUser > 700) return;
        if (bar.clientWidth) bar._sl = bar.scrollLeft;
    }, { passive: true });
    bar._restoreScroll = () => {
        if (!bar.clientWidth || !(bar._sl > 0)) return;
        if (Math.abs(bar.scrollLeft - bar._sl) > 1) bar.scrollLeft = bar._sl;
    };
    try { new ResizeObserver(() => bar._restoreScroll()).observe(bar); } catch (_) { /* ignoré */ }

    pop.addEventListener('mousedown', e => { if (!e.target.closest('input')) e.preventDefault(); });
    bar.addEventListener('mousedown', e => e.preventDefault());       // ne vole pas le focus (sinon la sélection est perdue)
    wrap.addEventListener('pointerdown', e => { if (e.pointerType !== 'mouse' && !e.target.closest('input')) e.preventDefault(); });   // tactile : ne vole pas le focus de l'éditeur
    bar.addEventListener('click', e => {
        const btn = e.target.closest('[data-act]');
        if (!btn) return;
        const act = btn.dataset.act;
        if (card.active === card.titleEl && BLOCK_ACTS.has(act)) return;
        if (!POPOVER_ACTS.has(act)) closePopover(card);
        switch (act) {
            case 'bold': case 'italic': case 'underline': exec(card, act); break;
            case 'left': exec(card, 'justifyLeft'); break;
            case 'center': exec(card, 'justifyCenter'); break;
            case 'right': exec(card, 'justifyRight'); break;
            case 'ul': exec(card, 'insertUnorderedList'); break;
            case 'ol': exec(card, 'insertOrderedList'); break;
            case 'quote': exec(card, 'formatBlock', closestIn(card, 'blockquote') ? 'div' : 'blockquote'); break;
            case 'spell':
                spellOn = !spellOn;
                try { localStorage.setItem('ne-spell', spellOn ? '1' : '0'); } catch (_) {}
                cards.forEach(set => set.forEach(c => { c.editor.spellcheck = spellOn; c.titleEl.spellcheck = spellOn; c.editor.setAttribute('spellcheck', String(spellOn)); updateToolbar(c); }));
                break;
            case 'link': pickLinkDialog(card); break;                                  // lien : adresse + texte à afficher
            case 'color': case 'date': case 'grid': case 'icon': togglePopover(card, act, btn); break;
            case 'undo': case 'redo': exec(card, act); break;
            case 'outdent': case 'indent': exec(card, act); break;
            case 'checklist': toggleChecklist(card); break;
            case 'unlink': removeLink(card); break;
            case 'caps': cycleCase(card); break;
            case 'clear': clearFormatting(card); break;
            case 'article': case 'publication': case 'media': pickRefLink(card, act); break;
            case 'image': saveRange(card); pickImage(card); break;
        }
    });
}

/* ---------- le curseur de la note reste visible quand un popover / un dialogue recouvre la page ---------- */
function caretClientRect(card) {
    const base = card.range;
    if (!base || !base.startContainer || !base.startContainer.isConnected) return null;
    const r = base.cloneRange(); r.collapse(false);
    let rc = r.getClientRects()[0];
    if (!rc || (!rc.width && !rc.height)) {
        const n = r.startContainer.nodeType === 3 ? r.startContainer.parentElement : r.startContainer;
        rc = n && n.getBoundingClientRect ? n.getBoundingClientRect() : null;
    }
    return rc;
}
function noteScroller(card) {
    if (typeof findEditScroller === 'function') { try { const s = findEditScroller(card.editor); if (s) return s; } catch (_) {} }
    return document.getElementById('ne-scroll');
}
function restoreRevealPad(card) {
    const p = card._revealPad;
    if (!p) return;
    card._revealPad = null;
    const top = p.sc.scrollTop;
    p.sc.style.paddingBottom = p.orig;
    p.sc.scrollTop = top;
}
// `cover` = rectangle (viewport) de l'élément qui recouvre la page. Si le curseur de la note est dessous (ou dedans),
// on fait défiler la note pour l'amener juste au-dessus (ou au-dessous si c'est plus court) de cet élément.
function revealCaretFrom(card, cover) {
    const c = caretClientRect(card), sc = noteScroller(card);
    if (!c || !sc || !cover) return;
    const m = 12, sr = sc.getBoundingClientRect();
    let topLimit = sr.top + m;
    try { if (typeof barsInsetTop === 'function' && sc === (typeof pageCenter !== 'undefined' ? pageCenter : null)) topLimit = Math.max(topLimit, barsInsetTop(progressiveBars ? barsProgress : (controlsVisible ? 1 : 0)) + m); } catch (_) {}
    const botLimit = Math.min(sr.bottom, window.innerHeight) - m;
    const hidden = c.bottom > cover.top - m && c.top < cover.bottom + m && c.right > cover.left - 4 && c.left < cover.right + 4;
    if (!hidden) return;
    const dAbove = c.bottom + 6 - (cover.top - m);             // > 0 : faire défiler vers le bas du contenu
    const dBelow = c.top - (cover.bottom + m);                  // < 0 : faire défiler vers le haut du contenu
    const okAbove = c.top - dAbove >= topLimit;
    const okBelow = c.bottom - dBelow <= botLimit;
    let delta = dAbove;
    if (okAbove && okBelow) delta = Math.abs(dAbove) <= Math.abs(dBelow) ? dAbove : dBelow;
    else if (okBelow) delta = dBelow;
    if (Math.abs(delta) < 1) return;
    if (delta > 0) {                                           // fin de contenu : on ajoute la place manquante
        const shortfall = sc.scrollTop + delta - (sc.scrollHeight - sc.clientHeight);
        if (shortfall > 0.5) {
            if (!card._revealPad) card._revealPad = { sc, orig: sc.style.paddingBottom };
            sc.style.paddingBottom = Math.ceil((parseFloat(getComputedStyle(sc).paddingBottom) || 0) + shortfall) + 'px';
        }
    }
    sc.scrollTop += delta;
}

/* ---------- popovers (couleur, lien) : un par carte, dans la barre ---------- */
const POPOVER_ACTS = new Set(['color', 'link', 'date', 'grid', 'icon']);
function closePopover(card) {
    const ae = document.activeElement;
    // Le champ du popover (recherche d'icône, lien) a le focus : on rend d'abord le focus à l'éditeur, AVANT de retirer le champ du DOM,
    // sinon Android voit le champ disparaître, referme le clavier puis le rouvre.
    if (ae && card.popover.contains(ae) && card.editing !== false) {
        try {
            (card.active || card.editor).focus({ preventScroll: true });   // sans faire défiler la note (comportement v2.3.0)
            if (card.range) { const sel = getSelection(); sel.removeAllRanges(); sel.addRange(card.range); }
        } catch (_) {}
    }
    card.popover.hidden = true; card.popover.innerHTML = ''; card.popoverKind = null;
    restoreRevealPad(card);
    keepToolbarScroll(card);
}
// Remet la barre là où l'utilisateur l'avait fait défiler (plusieurs passages : le DOM peut encore bouger)
function keepToolbarScroll(card) {
    const bar = card && card.toolbar;
    if (!bar || !bar._restoreScroll) return;
    [0, 60, 200, 500].forEach(ms => setTimeout(() => bar._restoreScroll(), ms));
}
function togglePopover(card, kind, btn) {
    if (card.popoverKind === kind) { closePopover(card); return; }
    saveRange(card);
    const pop = card.popover;
    pop.innerHTML = ''; card.popoverKind = kind;
    if (kind === 'color') buildColorPopover(card);
    else if (kind === 'date') buildDatePopover(card);
    else if (kind === 'grid') buildGridPopover(card);
    else if (kind === 'icon') buildIconPopover(card);
    else buildLinkPopover(card);
    pop.hidden = false;
    const wr = pop.parentElement.getBoundingClientRect(), br = btn.getBoundingClientRect();
    pop.style.top = (wr.height + 2) + 'px';
    pop.style.left = Math.max(0, Math.min(br.left - wr.left, wr.width - pop.offsetWidth)) + 'px';
    const inp = pop.querySelector('input');
    // preventScroll : le focus du champ ne doit pas faire défiler la note (ni le dialog) située derrière le popover
    if (inp) setTimeout(() => { inp.focus({ preventScroll: true }); inp.select(); }, 0);
    // La note derrière ne défile plus à l'ouverture du popover (avant : revealCaretFrom la décalait, d'où un saut visible)
    keepToolbarScroll(card);   // la barre garde sa position de défilement horizontal
}

function buildColorPopover(card) {
    const grid = document.createElement('div');
    grid.className = 'ne-swatches';
    TEXT_COLORS.forEach(c => {
        const b = document.createElement('button');
        b.type = 'button'; b.className = 'ne-swatch'; b.style.background = c; b.setAttribute('aria-label', c);
        b.addEventListener('mousedown', e => e.preventDefault());
        b.addEventListener('click', () => { closePopover(card); restoreRange(card); exec(card, 'foreColor', c); });
        grid.appendChild(b);
    });
    const def = document.createElement('button');
    def.type = 'button'; def.className = 'ne-pop-btn'; def.textContent = L('defaultColor');
    def.addEventListener('mousedown', e => e.preventDefault());
    def.addEventListener('click', () => { closePopover(card); restoreRange(card); exec(card, 'foreColor', COLOR_SENTINEL); stripSentinelColor(card); });
    card.popover.append(grid, def);
}

// « Couleur par défaut » : on retire la couleur explicite pour que le texte suive le thème clair/sombre
function stripSentinelColor(card) {
    const root = card.active || card.editor;
    root.querySelectorAll('[style]').forEach(el => {
        if (el.style.color === COLOR_SENTINEL) {
            el.style.removeProperty('color');
            if (!el.getAttribute('style')) el.removeAttribute('style');
            if (el.tagName === 'SPAN' && !el.attributes.length) el.replaceWith(...el.childNodes);
        }
    });
    root.querySelectorAll('font[color]').forEach(el => {
        const c = (el.style.color || el.getAttribute('color') || '').replace(/\s/g, '');
        if (c === '#010203' || c === 'rgb(1,2,3)') el.replaceWith(...el.childNodes);
    });
    if (root === card.titleEl) onTitleChanged(card); else onEditorChanged(card);
}

function normalizeUrl(u) {
    u = u.trim();
    if (!u) return '';
    if (SAFE_HREF.test(u)) return u;
    if (/^[\w-]+(\.[\w-]+)+(\/|$|\?|#)/.test(u)) return 'https://' + u;
    return '';
}

function buildLinkPopover(card) {
    const existing = closestIn(card, 'a');
    const row = document.createElement('div');
    row.className = 'ne-link-row';
    const input = document.createElement('input');
    input.type = 'url'; input.placeholder = L('linkUrl'); input.value = existing ? existing.getAttribute('href') : '';
    const ok = document.createElement('button');
    ok.type = 'button'; ok.textContent = L('ok');
    row.append(input, ok);
    card.popover.appendChild(row);

    const apply = () => {
        const url = normalizeUrl(input.value);
        if (!url) return;
        closePopover(card); restoreRange(card);
        if (existing && card.editor.contains(existing)) { existing.setAttribute('href', url); existing.classList.remove('jw-verse', 'jw-ref'); existing.querySelectorAll('.jw-ico').forEach(i => i.remove()); onEditorChanged(card); return; }
        if (getSelection().isCollapsed) exec(card, 'insertHTML', `<a href="${esc(url)}">${esc(url)}</a>`);
        else exec(card, 'createLink', url);
    };
    ok.addEventListener('click', apply);
    input.addEventListener('keydown', e => {
        if (e.key === 'Enter') { e.preventDefault(); apply(); }
        else if (e.key === 'Escape') { closePopover(card); restoreRange(card); }
    });
    if (existing) {
        const rm = document.createElement('button');
        rm.type = 'button'; rm.className = 'ne-pop-btn ne-link-remove'; rm.textContent = L('removeLink');
        rm.addEventListener('click', () => {
            closePopover(card); restoreRange(card);
            const r = document.createRange(); r.selectNodeContents(existing);
            const sel = getSelection(); sel.removeAllRanges(); sel.addRange(r);
            exec(card, 'unlink');
        });
        card.popover.appendChild(rm);
    }
}

/* ---------- listes : sortie / suppression fluide ---------- */
// Retour arrière au tout début d'un élément de liste : il sort de la liste (un niveau de retrait en moins s'il est imbriqué).
function tryLiftListItem(card) {
    if (card.active === card.titleEl || globalReadOnly()) return false;
    const sel = getSelection();
    if (!sel.rangeCount || !sel.isCollapsed) return false;
    const li = closestIn(card, 'li');
    if (!li || !caretAtStartOf(li)) return false;
    const wasOl = li.parentElement && li.parentElement.tagName === 'OL';
    exec(card, 'outdent');
    if (wasOl) continueNumbering(card);
    cleanupLists(card);
    return true;
}

// Entrée dans un élément de liste vide qui a un élément avant ET après : la liste est coupée juste avant lui, une ligne de texte
// libre est insérée entre les deux (curseur dedans) et l'élément vide reste en dessous, avec sa numérotation qui continue.
function trySplitListForText(card) {
    if (card.active === card.titleEl || globalReadOnly()) return false;
    const sel = getSelection();
    if (!sel.rangeCount || !sel.isCollapsed) return false;
    const li = closestIn(card, 'li');
    if (!li || li.textContent.replace(/[​\s]/g, '') || li.querySelector('img, table, .ne-icon')) return false;
    const list = li.parentElement;
    if (!list || (list.tagName !== 'OL' && list.tagName !== 'UL') || list.parentElement !== card.editor) return false;
    if (!li.previousElementSibling || !li.nextElementSibling) return false;           // dernier / premier élément : comportement habituel (sortie de liste)
    const tail = list.cloneNode(false);
    tail.removeAttribute('start');
    let n = li;
    while (n) { const nx = n.nextElementSibling; tail.appendChild(n); n = nx; }
    if (list.tagName === 'OL') tail.setAttribute('start', String((parseInt(list.getAttribute('start'), 10) || 1) + list.children.length));
    const line = document.createElement('div');
    line.appendChild(document.createElement('br'));
    list.after(line, tail);
    const r = document.createRange();
    r.setStart(line, 0); r.collapse(true);
    sel.removeAllRanges(); sel.addRange(r);
    onEditorChanged(card);
    return true;
}

// Un numéro sorti de la liste (texte entre deux numéros) : la liste qui suit continue la numérotation (attribut start)
// au lieu de repartir à 1. Ex. « 1. a / texte / 3. b » devient « 1. a / texte / 2. b ».
function continueNumbering(card) {
    const sel = getSelection();
    if (!sel.rangeCount) return;
    let n = sel.anchorNode;
    while (n && n.parentNode !== card.editor) n = n.parentNode;
    if (!n || n.nodeType !== 1) return;
    const prev = n.previousElementSibling, next = n.nextElementSibling;
    if (!prev || !next || prev.tagName !== 'OL' || next.tagName !== 'OL') return;
    const start = (parseInt(prev.getAttribute('start'), 10) || 1) + prev.children.length;
    next.setAttribute('start', String(start));
}

// Après une suppression : retire les listes / puces vides et regroupe les listes voisines de même type (numérotation continue)
function cleanupLists(card) {
    const ed = card.editor, sel = getSelection();
    const hasCaret = el => sel.rangeCount && el.contains(sel.anchorNode);
    ed.querySelectorAll('li').forEach(li => {
        if (!li.isConnected || hasCaret(li)) return;
        if (li.textContent.replace(/[\u200b\s]/g, '') || li.querySelector('img, table, li, .ne-icon')) return;
        const list = li.parentElement;
        li.remove();
        if (list && !list.querySelector('li') && !hasCaret(list)) list.remove();
    });
    ed.querySelectorAll('ul, ol').forEach(l => { if (l.isConnected && !l.querySelector('li') && !hasCaret(l)) l.remove(); });
    ed.querySelectorAll('ul, ol').forEach(l => {
        if (!l.isConnected) return;
        let next = l.nextElementSibling;
        while (next && next.tagName === l.tagName && next.className === l.className && !hasCaret(next) && !hasCaret(l)) {
            while (next.firstChild) l.appendChild(next.firstChild);
            next.remove();
            next = l.nextElementSibling;
        }
    });
}

// Retire les listes de la sélection (bouton « effacer la mise en forme »)
function unwrapListsInSelection(card) {
    for (let i = 0; i < 40; i++) {
        const sel = getSelection();
        if (!sel.rangeCount) return;
        const lis = Array.from(card.editor.querySelectorAll('li')).filter(li => { try { return sel.containsNode(li, true); } catch (_) { return false; } });
        if (!lis.length) return;
        const before = lis.length;
        document.execCommand(lis[0].parentElement.tagName === 'OL' ? 'insertOrderedList' : 'insertUnorderedList');
        const after = Array.from(card.editor.querySelectorAll('li')).filter(li => { try { return sel.containsNode(li, true); } catch (_) { return false; } }).length;
        if (after >= before) return;
    }
}

/* ---------- liste à cocher ---------- */
function toggleChecklist(card) {
    if (cardFromSelection() !== card) restoreRange(card); else card.editor.focus();
    let ul = closestIn(card, 'ul.ne-checklist');
    if (ul) {                                                                 // retour en liste normale
        ul.classList.remove('ne-checklist');
        ul.querySelectorAll(':scope > li').forEach(li => li.removeAttribute('data-checked'));
        onEditorChanged(card);
        return;
    }
    if (!closestIn(card, 'ul')) exec(card, 'insertUnorderedList');           // (convertit aussi une liste numérotée)
    ul = closestIn(card, 'ul');
    if (ul) { ul.classList.add('ne-checklist'); onEditorChanged(card); }
}

/* ---------- liens : retirer, document / publication / média ---------- */
function removeLink(card) {
    if (cardFromSelection() !== card) restoreRange(card); else (card.active || card.editor).focus();
    const a = closestIn(card, 'a');
    if (a) {
        a.querySelectorAll('.jw-ico').forEach(i => i.remove());
        a.replaceWith(...a.childNodes);
        onEditorChanged(card);
    } else exec(card, 'unlink');
}

/* Choix d'un lien (document / publication / média) : recherche + liste + titre du lien, DANS la page.
   Un seul <input> sert aux trois étapes et ne perd JAMAIS le focus : le clavier (déjà ouvert sur la note) ne bouge pas.
   (Les anciens dialogues Flutter déplaçaient le focus vers Flutter : Android fermait et rouvrait le clavier à chaque étape.)
   Flutter ne fournit que les données : handlers 'noteLinkItems' et 'noteLinkDocument' (note_webview_actions.dart). */
function openLinkPicker(kind, opts) {
    opts = opts || {};
    const card = opts.card;
    return new Promise(resolve => {
        const ov = document.createElement('div');
        ov.className = 'ne-lp';
        // Même habillage que les dialogues du nouveau design : en-tête avec titre centré et croix (jwi-x) à droite
        ov.innerHTML = '<div class="ne-lp-box"><div class="ne-lp-header"><span class="ne-lp-spacer"></span><span class="ne-lp-title"></span>'
            + '<button type="button" class="ne-lp-close jwf-jw-icons-all jwi-x"></button></div>'
            + '<div class="ne-lp-body"><input class="ne-lp-input" type="text" autocomplete="off" autocapitalize="off" autocorrect="off" spellcheck="false" enterkeyhint="done">'
            + '<input class="ne-lp-input ne-lp-input2" type="text" autocomplete="off" autocorrect="off" spellcheck="false" enterkeyhint="done" style="display:none"></div>'
            + '<div class="ne-lp-list"></div>'
            + '<div class="ne-lp-btns"><button type="button" class="ne-lp-ok"></button></div></div>';
        const box = ov.firstChild;
        const titleEl = box.querySelector('.ne-lp-title'), input = box.querySelector('.ne-lp-input'), input2 = box.querySelector('.ne-lp-input2'), list = box.querySelector('.ne-lp-list');
        const closeBtn = box.querySelector('.ne-lp-close'), okBtn = box.querySelector('.ne-lp-ok'), btns = box.querySelector('.ne-lp-btns');
        okBtn.textContent = L('ok');
        document.body.appendChild(ov);
        input.focus({ preventScroll: true });                                 // dans le geste de l'utilisateur : le clavier reste ouvert

        let closed = false, mode = 'loading', items = [], picked = null;      // mode : loading | list | docid | label | url (adresse + texte)
        const kbNow = () => {
            let k = 0;
            try { if (typeof keyboardInset === 'function') k = keyboardInset(); } catch (_) {}
            return k || parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--ne-kb')) || 0;
        };
        // Espace libre = entre l'app bar (si affichée) et le clavier ; clavier fermé : jusqu'aux barres du bas (ou au bord de l'écran)
        const bars = () => {
            try {
                if (typeof barsInsetTop === 'function') {
                    const r = progressiveBars ? barsProgress : (controlsVisible ? 1 : 0);
                    return { top: barsInsetTop(r) || 0, bottom: (typeof barsInsetBottom === 'function' ? barsInsetBottom(r) : 0) || 0 };
                }
            } catch (_) {}
            return { top: 0, bottom: 0 };
        };
        const place = () => {                                                 // boîte centrée verticalement dans l'espace libre
            const k = kbNow(), b = bars();
            const top = b.top, bottom = k > 0 ? k : b.bottom;
            const avail = Math.max(160, window.innerHeight - top - bottom);
            box.style.maxHeight = (avail - 16) + 'px';
            box.style.top = Math.max(top, top + (avail - box.offsetHeight) / 2) + 'px';
            // La note derrière la boîte ne défile plus (un décalage visible apparaissait à l'ouverture)
        };
        place();
        const timer = setInterval(place, 250);
        const finish = v => {
            if (closed) return;
            closed = true; clearInterval(timer);
            resolve(v);
            queueMicrotask(() => { ov.remove(); if (card) restoreRevealPad(card); });   // retiré APRÈS que l'appelant a rendu le focus à la note
        };

        const norm = x => String(x || '').toLowerCase();
        const render = () => {
            if (mode === 'loading') { list.innerHTML = '<div class="ne-lp-empty">…</div>'; return; }
            if (mode !== 'list') { list.innerHTML = ''; return; }
            const q = norm(input.value.trim());
            const shown = (q ? items.filter(i => norm(i.label).includes(q) || norm(i.subtitle).includes(q)) : items).slice(0, 200);
            list.innerHTML = shown.length ? shown.map((it, n) =>
                `<div class="ne-lp-item" data-n="${n}"><div class="ne-lp-l">${esc(it.label)}</div>${it.subtitle ? `<div class="ne-lp-s">${esc(it.subtitle)}</div>` : ''}</div>`).join('')
                : `<div class="ne-lp-empty">${esc(L('noResults'))}</div>`;
            list._shown = shown;
        };
        const setField = (m, title, value, placeholder, inputMode) => {
            mode = m; titleEl.textContent = title || '';
            input.value = value || ''; input.placeholder = placeholder || ''; input.inputMode = inputMode || 'text';
            btns.style.display = (m === 'docid' || m === 'label' || m === 'url') ? '' : 'none';
            input2.style.display = m === 'url' ? '' : 'none';
            render();
            place();
        };
        const load = async args => {
            setField('loading', titleEl.textContent, '', L('search'));
            let r = null;
            try { r = await callFlutter('noteLinkItems', Object.assign({ kind }, args)); } catch (_) {}
            if (closed) return;
            items = (r && r.items) || [];
            setField('list', (r && r.title) || '', '', L('search'));
        };
        const toLabel = (href, label) => { picked = { href, label }; setField('label', L('linkText'), label, L('linkText')); input.select(); };
        const choose = async it => {
            if (!it) return;
            if (it.final) return toLabel(it.value, it.label);
            if (it.value === 'manual') return setField('docid', 'ID du document', '', 'Ex: 202026120', 'numeric');
            const m = /^pub:(\d+)$/.exec(it.value);
            if (m) { await load({ step: 'docs', pub: +m[1] }); }
        };
        const submit = async () => {
            const v = input.value.trim();
            if (mode === 'list') { choose((list._shown || [])[0]); return; }
            if (mode === 'docid') {
                if (!/^\d+$/.test(v)) return;
                const docId = parseInt(v, 10);
                const r = await callFlutter('noteLinkDocument', { docId });
                if (!closed && r && r.href) toLabel(r.href, r.label);
                return;
            }
            if (mode === 'url') {
                const url = normalizeUrl(v);
                if (!url) { input.classList.add('ne-lp-bad'); input.focus(); return; }
                finish({ href: url, label: input2.value.trim() });
                return;
            }
            if (mode === 'label' && v) finish({ href: picked.href, label: v });
        };

        input.addEventListener('input', () => { input.classList.remove('ne-lp-bad'); if (mode === 'list') render(); });
        input.addEventListener('keydown', e => {
            if (e.key === 'Enter') { e.preventDefault(); if (mode === 'url' && normalizeUrl(input.value)) input2.focus(); else submit(); }
            else if (e.key === 'Escape') { e.preventDefault(); finish(null); }
        });
        input2.addEventListener('keydown', e => {
            if (e.key === 'Enter') { e.preventDefault(); submit(); }
            else if (e.key === 'Escape') { e.preventDefault(); finish(null); }
        });
        // Toucher la liste / un bouton ne doit pas retirer le focus du champ (sinon le clavier se ferme)
        ov.addEventListener('mousedown', e => { if (e.target !== input && e.target !== input2) e.preventDefault(); });
        input.addEventListener('blur', () => { setTimeout(() => { if (!closed && document.activeElement !== input && !ov.querySelector(':focus')) input.focus(); }, 0); });
        list.addEventListener('click', e => {
            const row = e.target.closest('.ne-lp-item');
            if (row) choose((list._shown || [])[+row.dataset.n]);
        });
        okBtn.addEventListener('click', submit);
        closeBtn.addEventListener('click', () => finish(null));
        ov.addEventListener('click', e => { if (e.target === ov) finish(null); });

        btns.style.display = 'none';
        render();
        if (kind === 'link') {                                                 // lien libre : adresse + texte à afficher (pas de liste)
            setField('url', L('link'), opts.url, L('linkUrl'), 'url');
            input2.value = opts.text || ''; input2.placeholder = L('linkText');
            place();
        } else load({ step: 'root' });
    });
}

async function pickRefLink(card, kind) {
    saveRange(card);
    let res = null;
    try { res = await openLinkPicker(kind, { card }); } catch (e) { console.error('openLinkPicker:', e); }
    restoreRange(card);                                                       // focus rendu à la note avant que le champ du sélecteur ne disparaisse
    // Curseur perdu ou périmé (nœuds remplacés pendant le choix) : on écrit à la fin de la note plutôt que de ne rien insérer
    try {
        const root = card.active || card.editor, sel = getSelection();
        if (!sel.rangeCount || !root.contains(sel.anchorNode)) {
            const r = document.createRange(); r.selectNodeContents(root); r.collapse(false);
            sel.removeAllRanges(); sel.addRange(r);
        }
    } catch (e) { console.error('pickRefLink caret:', e); }
    if (!res || !res.href || !linkKind(res.href)) return;
    exec(card, 'insertHTML', `<a href="${esc(res.href)}" class="${linkKind(res.href) === 'b' ? 'jw-verse' : 'jw-ref'}">${iconHtml(linkKind(res.href))}${esc(res.label || res.href)}</a>&nbsp;`);
}

/* Lien libre (bouton « lien ») : adresse + texte à afficher, même dialogue que le choix document / publication / média */
async function pickLinkDialog(card) {
    saveRange(card);
    const existing = closestIn(card, 'a');
    const sel0 = getSelection();
    const selText = (!existing && sel0.rangeCount && !sel0.isCollapsed && cardFromSelection() === card) ? sel0.toString() : '';
    let res = null;
    try { res = await openLinkPicker('link', { card, url: existing ? existing.getAttribute('href') : '', text: existing ? existing.textContent : selText }); }
    catch (e) { console.error('openLinkPicker(link):', e); }
    restoreRange(card);
    if (!res || !res.href) return;
    const text = res.label || res.href;
    if (existing && card.editor.contains(existing)) {                          // lien existant : adresse (et texte s'il a changé)
        existing.setAttribute('href', res.href);
        existing.classList.remove('jw-verse', 'jw-ref');
        existing.querySelectorAll('.jw-ico').forEach(i => i.remove());
        if (existing.textContent !== text) existing.textContent = text;
        onEditorChanged(card);
        return;
    }
    try {
        const root = card.active || card.editor, sel = getSelection();
        if (!sel.rangeCount || !root.contains(sel.anchorNode)) {
            const r = document.createRange(); r.selectNodeContents(root); r.collapse(false);
            sel.removeAllRanges(); sel.addRange(r);
        }
    } catch (e) { console.error('pickLinkDialog caret:', e); }
    if (!getSelection().isCollapsed && getSelection().toString() === text) exec(card, 'createLink', res.href);   // texte inchangé : garde la mise en forme
    else exec(card, 'insertHTML', `<a href="${esc(res.href)}">${esc(text)}</a>&nbsp;`);
}

/* ---------- verset : barre grise de l'appui long + « : » après une référence ---------- */
let verseTb = null;
function closeVerseToolbar() {
    if (!verseTb) return;
    verseTb.remove(); verseTb = null;
    document.removeEventListener('pointerdown', onVerseTbOutside, true);
    window.removeEventListener('scroll', closeVerseToolbar, true);
}
function onVerseTbOutside(e) { if (verseTb && !verseTb.contains(e.target)) closeVerseToolbar(); }

// Texte du verset (Flutter lit la Bible téléchargée) écrit dans la note, après la référence : « Jean 3:16 : Car Dieu… »
async function writeVerseAfter(card, a) {
    const res = await callFlutter('noteVerseText', { href: a.getAttribute('href') });
    if (!res || !res.text || !a.isConnected) return;
    const sel = getSelection(), r = document.createRange();
    card.editor.focus();
    r.setStartAfter(a); r.collapse(true);
    sel.removeAllRanges(); sel.addRange(r);
    document.execCommand('insertText', false, ' : ' + res.text);
    onEditorChanged(card);
}

// Un « : » tapé juste après une référence de verset validée (lien) écrit le texte du verset à la suite
async function tryColonVerse(card) {
    const sel = getSelection();
    if (!sel.rangeCount || !sel.isCollapsed) return;
    const node = sel.anchorNode, off = sel.anchorOffset;
    if (!node || node.nodeType !== 3 || !card.editor.contains(node) || off < 1 || node.data[off - 1] !== ':') return;
    if (!/^[\s\u00a0]*$/.test(node.data.slice(0, off - 1))) return;           // rien d'autre que des espaces entre le lien et « : »
    const a = node.previousSibling;
    if (!a || a.nodeType !== 1 || !a.matches('a.jw-verse')) return;
    const res = await callFlutter('noteVerseText', { href: a.getAttribute('href') });
    if (!res || !res.text || !node.isConnected || node.data[off - 1] !== ':') return;
    const r = document.createRange(), s2 = getSelection();
    r.setStart(node, off); r.collapse(true);
    card.editor.focus(); s2.removeAllRanges(); s2.addRange(r);
    document.execCommand('insertText', false, ' ' + res.text);
    onEditorChanged(card);
}

function showVerseToolbar(card, a) {
    closeVerseToolbar();
    const href = a.getAttribute('href') || '';
    const canWrite = !!card.editing && !globalReadOnly();
    const defs = [
        ['jwi-document-stack', () => callFlutter('noteVerseText', { href, copy: true, label: a.textContent })],                 // copier
        ['jwi-square-arrow-up-right', () => openHref(href, a)],                                           // ouvrir dans une fenêtre
    ];
    if (canWrite) defs.push(['jwi-text-pencil', () => writeVerseAfter(card, a)]);                         // écrire le verset dans la note
    const tb = document.createElement('div');
    tb.className = 'toolbar ne-vtb';                                           // même habillage gris que les barres du document
    tb.style.cssText = 'position:fixed;opacity:1;transform:none;z-index:100004;left:0;top:0;';
    const titles = { 'jwi-document-stack': L('copy'), 'jwi-square-arrow-up-right': L('openInWindow'), 'jwi-text-pencil': L('writeVerse') };
    defs.forEach(([icon, fn]) => {
        const b = document.createElement('button');
        b.type = 'button'; b.className = 'toolbar-button jwf-jw-icons-all ' + icon; b.title = titles[icon] || '';
        b.addEventListener('click', e => { e.preventDefault(); e.stopPropagation(); closeVerseToolbar(); fn(); });
        tb.appendChild(b);
    });
    tb.addEventListener('mousedown', e => e.preventDefault());                 // ne vole pas le focus de la note (le clavier reste)
    document.body.appendChild(tb);
    verseTb = tb;
    const rc = a.getClientRects()[0] || a.getBoundingClientRect(), w = tb.offsetWidth, h = tb.offsetHeight;
    let top = rc.top - h - 8;
    let minTop = 8;
    try { if (typeof barsInsetTop === 'function') minTop = barsInsetTop(progressiveBars ? barsProgress : (controlsVisible ? 1 : 0)) + 4; } catch (_) {}
    if (top < minTop) top = rc.bottom + 8;                                    // pas de place au-dessus : en dessous
    tb.style.top = Math.round(top) + 'px';
    tb.style.left = Math.round(Math.min(Math.max(8, rc.left + rc.width / 2 - w / 2), window.innerWidth - w - 8)) + 'px';
    document.addEventListener('pointerdown', onVerseTbOutside, true);
    window.addEventListener('scroll', closeVerseToolbar, true);
}

/* ---------- majuscules : Aa -> AA -> aa ---------- */
const titleCase = t => t.toLowerCase().replace(/(^|[\s\-'’(«"])(\p{L})/gu, (m, a, b) => a + b.toUpperCase());
function cycleCase(card) {
    const root = card.active || card.editor;
    if (cardFromSelection() !== card) restoreRange(card); else root.focus();
    const sel = getSelection();
    if (!sel.rangeCount) return;
    if (sel.isCollapsed) { sel.modify('move', 'backward', 'word'); sel.modify('extend', 'forward', 'word'); }   // mot sous le curseur
    const text = sel.toString();
    if (!text.trim()) return;
    const up = text.toUpperCase(), low = text.toLowerCase();
    const next = text === titleCase(text) ? up : (text === up ? low : titleCase(text));
    const range = sel.getRangeAt(0);
    if (range.startContainer === range.endContainer && range.startContainer.nodeType === 3) {   // un seul nœud : annulable (Ctrl+Z)
        document.execCommand('insertText', false, next);
        const n = sel.anchorNode, off = sel.anchorOffset;
        if (n && n.nodeType === 3 && off >= next.length) {
            const r = document.createRange(); r.setStart(n, off - next.length); r.setEnd(n, off);
            sel.removeAllRanges(); sel.addRange(r);
        }
    } else {                                                                   // plusieurs nœuds : on garde la mise en forme
        const nodes = [];
        const walker = document.createTreeWalker(range.commonAncestorContainer, NodeFilter.SHOW_TEXT);
        for (let n = walker.nextNode(); n; n = walker.nextNode()) if (range.intersectsNode(n)) nodes.push(n);
        const parts = nodes.map(n => {
            const s0 = n === range.startContainer ? range.startOffset : 0, e0 = n === range.endContainer ? range.endOffset : n.length;
            return { n, s0, e0 };
        });
        const all = parts.map(p => p.n.data.slice(p.s0, p.e0)).join('');
        const whole = all === text.replace(/\n/g, '') || true ? (all === titleCase(all) ? all.toUpperCase() : (all === all.toUpperCase() ? all.toLowerCase() : titleCase(all))) : all;
        let pos = 0;
        parts.forEach(p => {
            const len = p.e0 - p.s0;
            const piece = whole.length === all.length ? whole.slice(pos, pos + len) : p.n.data.slice(p.s0, p.e0);
            p.n.data = p.n.data.slice(0, p.s0) + piece + p.n.data.slice(p.e0);
            pos += len;
        });
    }
    if (root === card.titleEl) onTitleChanged(card); else onEditorChanged(card);
}

/* ---------- effacer la mise en forme ---------- */
function clearFormatting(card) {
    const root = card.active || card.editor;
    if (cardFromSelection() !== card) restoreRange(card); else root.focus();
    const sel = getSelection();
    if (!sel.rangeCount) return;
    if (sel.isCollapsed) { sel.modify('move', 'backward', 'paragraphboundary'); sel.modify('extend', 'forward', 'paragraphboundary'); }
    document.execCommand('styleWithCSS', false, false);
    document.execCommand('removeFormat');
    const inSel = el => { try { return sel.containsNode(el, true); } catch (_) { return false; } };
    root.querySelectorAll('[style]').forEach(el => {
        if (!inSel(el)) return;
        ['text-align', 'margin-left', 'margin-right', 'color', 'font-weight', 'font-style', 'text-decoration'].forEach(p => el.style.removeProperty(p));
        if (!el.getAttribute('style')) el.removeAttribute('style');
        if (el.tagName === 'SPAN' && !el.attributes.length) el.replaceWith(...el.childNodes);
    });
    root.querySelectorAll('b, strong, i, em, u, font').forEach(el => { if (inSel(el)) el.replaceWith(...el.childNodes); });
    if (root === card.editor) {
        unwrapListsInSelection(card);
        root.querySelectorAll('blockquote').forEach(el => { if (inSel(el)) { const d = document.createElement('div'); d.append(...el.childNodes); el.replaceWith(d); } });
    }
    if (root === card.titleEl) onTitleChanged(card); else onEditorChanged(card);
}

/* ---------- date (calendrier) ---------- */
function buildDatePopover(card) {
    const lang = (hooks.lang || navigator.language || 'en').slice(0, 2).toLowerCase();
    const loc = hooks.lang || navigator.language || 'en';
    const today = new Date();
    let year = today.getFullYear(), month = today.getMonth();
    const firstDay = lang === 'en' ? 0 : 1;                                    // dimanche en anglais, sinon lundi
    const box = document.createElement('div');
    box.className = 'ne-cal';
    card.popover.appendChild(box);
    const fmt = d => { try { return new Intl.DateTimeFormat(loc, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).format(d); } catch (_) { return d.toDateString(); } };
    const pick = d => { closePopover(card); restoreRange(card); exec(card, 'insertText', fmt(d)); };
    const draw = () => {
        box.innerHTML = '';
        const head = document.createElement('div'); head.className = 'ne-cal-head';
        const mk = (txt, fn) => { const b = document.createElement('button'); b.type = 'button'; b.textContent = txt; b.className = 'ne-cal-nav'; b.addEventListener('click', fn); return b; };
        const title = document.createElement('span');
        try { title.textContent = new Intl.DateTimeFormat(loc, { month: 'long', year: 'numeric' }).format(new Date(year, month, 1)); } catch (_) { title.textContent = `${month + 1}/${year}`; }
        head.append(mk('‹', () => { month--; if (month < 0) { month = 11; year--; } draw(); }), title,
                    mk('›', () => { month++; if (month > 11) { month = 0; year++; } draw(); }));
        const grid = document.createElement('div'); grid.className = 'ne-cal-grid';
        for (let i = 0; i < 7; i++) {
            const d = new Date(2023, 0, 1 + ((i + firstDay) % 7));            // 1er janvier 2023 = dimanche
            const h = document.createElement('span'); h.className = 'ne-cal-dow';
            try { h.textContent = new Intl.DateTimeFormat(loc, { weekday: 'narrow' }).format(d); } catch (_) { h.textContent = '·'; }
            grid.appendChild(h);
        }
        const lead = (new Date(year, month, 1).getDay() - firstDay + 7) % 7;
        for (let i = 0; i < lead; i++) grid.appendChild(document.createElement('span'));
        const days = new Date(year, month + 1, 0).getDate();
        for (let d = 1; d <= days; d++) {
            const b = document.createElement('button'); b.type = 'button'; b.textContent = d; b.className = 'ne-cal-day';
            if (year === today.getFullYear() && month === today.getMonth() && d === today.getDate()) b.classList.add('today');
            b.addEventListener('click', () => pick(new Date(year, month, d)));
            grid.appendChild(b);
        }
        const t = document.createElement('button'); t.type = 'button'; t.className = 'ne-pop-btn'; t.textContent = L('today');
        t.addEventListener('click', () => pick(new Date()));
        box.append(head, grid, t);
    };
    draw();
}

/* ---------- icône de la police JW (recherche par nom : « puzzle-pieces ») ---------- */
function buildIconPopover(card) {
    const box = document.createElement('div');
    box.className = 'ne-icon-pop';
    const input = document.createElement('input');
    input.type = 'text'; input.placeholder = L('iconName'); input.autocomplete = 'off'; input.spellcheck = false;
    input.setAttribute('autocapitalize', 'off'); input.setAttribute('autocorrect', 'off');
    const grid = document.createElement('div');
    grid.className = 'ne-icon-grid';
    box.append(input, grid);
    card.popover.appendChild(box);

    let first = null;
    const pick = cp => {
        closePopover(card); restoreRange(card);
        if (!insertIconInline(card, cp)) { exec(card, 'insertHTML', iconSpanHtml(cp) + '&nbsp;'); caretAfterInsertedIcon(card); }
    };
    const draw = () => {
        const key = iconKey(input.value);
        const list = [];
        ICONS.forEach((cp, name) => { if (!key || name.includes(key)) list.push([name, cp]); });
        list.sort((a, b) => (b[0] === key) - (a[0] === key) || (b[0].startsWith(key) - a[0].startsWith(key)) || a[0].localeCompare(b[0]));
        grid.innerHTML = '';
        first = list.length ? list[0] : null;
        if (!list.length) { const n = document.createElement('div'); n.className = 'ne-icon-none'; n.textContent = L('iconNone'); grid.appendChild(n); return; }
        list.forEach(([name, cp], i) => {
            const b = document.createElement('button');
            b.type = 'button'; b.className = 'ne-icon-btn' + (i === 0 && key ? ' first' : ''); b.title = name; b.setAttribute('aria-label', name);
            const g = document.createElement('span'); g.className = 'jwf-jw-icons-all'; g.textContent = String.fromCodePoint(cp);
            b.appendChild(g);
            b.addEventListener('mousedown', e => e.preventDefault());
            b.addEventListener('click', () => pick(cp));
            grid.appendChild(b);
        });
    };
    input.addEventListener('input', draw);
    input.addEventListener('keydown', e => {
        if (e.key === 'Enter') { e.preventDefault(); if (first) pick(first[1]); }
        else if (e.key === 'Escape') { closePopover(card); restoreRange(card); }
    });
    draw();
}

// Saisie rapide « :puzzle-pieces: » -> l'icône
function tryColonIcon(card) {
    const sel = getSelection();
    if (!sel.rangeCount || !sel.isCollapsed) return false;
    const node = sel.anchorNode;
    if (!node || node.nodeType !== 3 || !card.editor.contains(node) || node.parentElement.closest('a')) return false;
    const before = node.data.slice(0, sel.anchorOffset);
    const m = /:([A-Za-z0-9_-]{2,60}):$/.exec(before);
    if (!m) return false;
    const cp = ICONS.get(iconKey(m[1]));
    if (cp === undefined) return false;
    const r = document.createRange();
    r.setStart(node, m.index); r.setEnd(node, sel.anchorOffset);
    sel.removeAllRanges(); sel.addRange(r);
    if (!insertIconInline(card, cp)) {
        document.execCommand('insertHTML', false, iconSpanHtml(cp) + '&nbsp;');
        caretAfterInsertedIcon(card);
    }
    return true;
}

// Insère « icône + espace insécable » À LA POSITION DU CURSEUR, directement dans le DOM, et place le curseur après l'espace.
// (execCommand('insertHTML') autour d'un élément non éditable faisait passer le texte tapé ensuite à la ligne suivante.)
function insertIconInline(card, cp) {
    try {
        const target = card.active || card.editor;
        if (target !== card.editor) return false;
        const sel = getSelection();
        if (!sel.rangeCount) return false;
        const r = sel.getRangeAt(0);
        if (!card.editor.contains(r.startContainer)) return false;
        r.deleteContents();
        const tmp = document.createElement('div');
        tmp.innerHTML = iconSpanHtml(cp);
        const icon = tmp.firstChild;
        const sp = document.createTextNode(' ');
        r.insertNode(sp);       // d'abord l'espace, puis l'icône juste avant lui
        r.insertNode(icon);
        const c = document.createRange();
        c.setStart(sp, 1); c.collapse(true);
        sel.removeAllRanges(); sel.addRange(c);
        onEditorChanged(card);
        return true;
    } catch (_) { return false; }
}

// Après l'insertion « icône + espace insécable », Chrome laisse parfois le curseur entre l'icône et l'espace (donc « devant »
// ce qu'on tape ensuite) : on le replace explicitement APRÈS l'espace.
function caretAfterInsertedIcon(card) {
    try {
        const sel = getSelection();
        if (!sel.rangeCount || !sel.isCollapsed) return;
        let node = sel.anchorNode, off = sel.anchorOffset;
        if (!node || !card.editor.contains(node)) return;
        // Position exprimée en (élément, index) -> nœud juste après le curseur / juste avant
        let before = null, after = null;
        if (node.nodeType === 3) {
            if (off === 0) { before = node.previousSibling; after = node; }
            else return;                                          // curseur déjà dans le texte
        } else {
            before = node.childNodes[off - 1] || null;
            after = node.childNodes[off] || null;
        }
        if (!(before && before.nodeType === 1 && before.classList.contains('ne-icon'))) return;
        if (after && after.nodeType === 3 && /^[  ]/.test(after.data)) {
            const r = document.createRange(); r.setStart(after, 1); r.collapse(true);
            sel.removeAllRanges(); sel.addRange(r);
        }
    } catch (_) { /* purement cosmétique */ }
}

/* ---------- tableau (colonnes x lignes) ---------- */
function buildGridPopover(card) {
    const row = document.createElement('div'); row.className = 'ne-grid-form';
    const field = (label, val, max) => {
        const l = document.createElement('label'); l.textContent = label;
        const i = document.createElement('input'); i.type = 'number'; i.min = 1; i.max = max; i.value = val; i.inputMode = 'numeric';
        l.appendChild(i); return [l, i];
    };
    const [lc, ic] = field(L('columns'), 2, 6), [lr, ir] = field(L('rows'), 2, 30);
    const ok = document.createElement('button'); ok.type = 'button'; ok.textContent = L('insert');
    row.append(lc, lr, ok);
    card.popover.appendChild(row);
    const apply = () => {
        const cols = Math.max(1, Math.min(6, parseInt(ic.value, 10) || 1)), rows = Math.max(1, Math.min(30, parseInt(ir.value, 10) || 1));
        closePopover(card); restoreRange(card);
        const tr = '<tr>' + '<td><br></td>'.repeat(cols) + '</tr>';
        exec(card, 'insertHTML', `<table class="ne-grid" data-new="1"><tbody>${tr.repeat(rows)}</tbody></table><div><br></div>`);
        const t = card.editor.querySelector('table[data-new]');
        if (t) {
            t.removeAttribute('data-new');
            const r = document.createRange(); r.selectNodeContents(t.querySelector('td')); r.collapse(true);
            const sel = getSelection(); sel.removeAllRanges(); sel.addRange(r);
        }
    };
    ok.addEventListener('click', apply);
    [ic, ir].forEach(i => i.addEventListener('keydown', e => { if (e.key === 'Enter') { e.preventDefault(); apply(); } }));
}

/* ---------- images ----------
   L'image est choisie / compressée / enregistrée côté Flutter (IndependentMedia + NoteIndependentMediaMap).
   La note ne contient que <img data-file="uuid.jpg"> ; le src (data URL) est demandé à Flutter à l'affichage. */
const imgCache = new Map();                                   // data-file -> Promise<dataURL|null>
function hydrateImages(root) {
    root.querySelectorAll('img[data-file]:not([src])').forEach(async im => {
        const f = im.getAttribute('data-file');
        if (!imgCache.has(f)) imgCache.set(f, callFlutter('getNoteImage', { file: f }));
        const src = await imgCache.get(f);
        if (!src) { imgCache.delete(f); return; }
        if (im.isConnected && !im.getAttribute('src')) im.setAttribute('src', src);
    });
}
function insertNoteImage(card, r) {
    if (!r || !r.file || !SAFE_FILE.test(r.file)) return;
    if (r.src) imgCache.set(r.file, Promise.resolve(r.src));
    restoreRange(card);
    // Une ligne vide après l'image : le curseur s'y place, on peut écrire juste en dessous (sinon l'image reste le dernier élément)
    exec(card, 'insertHTML', `<img data-file="${esc(r.file)}"${r.src ? ` src="${r.src}"` : ''}><div><br></div>`);
    hydrateImages(card.editor);
    focusBelowImage(card, r.file);
}

// Après l'import : curseur sur la ligne juste sous l'image ET clavier rouvert, prêt à écrire.
// Le sélecteur d'image (Flutter) a pris le focus natif de la WebView : on le lui rend, puis on réessaie (le dialogue peut
// encore se refermer / la WebView être redimensionnée juste après).
function focusBelowImage(card, file) {
    const place = () => {
        if (!card.editor.isConnected) return false;
        const imgs = Array.from(card.editor.querySelectorAll('img[data-file]')).filter(i => i.getAttribute('data-file') === file);
        const img = imgs[imgs.length - 1];
        if (!img) return false;
        let line = img.nextSibling;
        while (line && line.nodeType === 3 && !line.data.trim()) line = line.nextSibling;
        if (!line || line.nodeType !== 1) { line = document.createElement('div'); line.appendChild(document.createElement('br')); img.after(line); }
        try { callFlutter('requestWebViewFocus', {}); } catch (_) { /* hors Flutter */ }
        if (document.activeElement !== card.editor) card.editor.focus({ preventScroll: true });
        const sel = getSelection(), rg = document.createRange();
        rg.setStart(line, 0); rg.collapse(true);
        sel.removeAllRanges(); sel.addRange(rg);
        // Le clavier (Flutter) arrive pendant que le focus n'est pas encore rendu à la note : la feuille du bas ne s'était
        // pas relevée au-dessus de lui (restait derrière). On force un recalage maintenant que le focus est en place.
        try { if (typeof scheduleKeyboardFollow === 'function') scheduleKeyboardFollow(); } catch (_) {}
        try { if (typeof updateDialogsForKeyboard === 'function') updateDialogsForKeyboard(); } catch (_) {}
        return true;
    };
    const startedAt = Date.now();
    [0, 150, 400, 800].forEach(ms => setTimeout(() => {
        // L'utilisateur a repris la main (saisie / déplacement du curseur ailleurs) : on ne le dérange plus
        if (ms > 0 && card._imgFocusAbort) return;
        place();
        if (ms === 800) card._imgFocusAbort = false;
    }, ms));
    card._imgFocusAbort = false;
    const stop = () => { if (Date.now() - startedAt > 100) card._imgFocusAbort = true; };
    card.editor.addEventListener('input', stop, { once: true });
}
async function pickImage(card) {
    saveRange(card);
    try {
        const r = await callFlutter('pickNoteImage', { guid: card.model.guid });
        if (r && r.file) insertNoteImage(card, r);
        else refocusAfterPicker(card);          // sélecteur annulé : on rend quand même le focus / le clavier à la note
    }
    catch (err) { console.error('image', err); refocusAfterPicker(card); }
}

// Retour d'un sélecteur natif (image annulée ou en erreur) : le focus natif de la WebView est perdu et le clavier revient
// sans que la page sache qu'on écrit dans la note -> la feuille du bas restait derrière lui. On redonne le focus à la note
// (à sa position précédente) et on force le recalage des fenêtres par rapport au clavier.
function refocusAfterPicker(card) {
    const run = () => {
        if (!card.editor.isConnected) return;
        try { callFlutter('requestWebViewFocus', {}); } catch (_) {}
        try { restoreRange(card); } catch (_) {}
        try { if (typeof scheduleKeyboardFollow === 'function') scheduleKeyboardFollow(); } catch (_) {}
        try { if (typeof updateDialogsForKeyboard === 'function') updateDialogsForKeyboard(); } catch (_) {}
    };
    [0, 150, 400, 800].forEach(ms => setTimeout(run, ms));
}
function saveImageFile(card, file) {                          // image collée
    const fr = new FileReader();
    fr.onload = async () => {
        try {
            const data = String(fr.result).split(',')[1] || '';
            const name = file.name || ('image.' + ((file.type.split('/')[1] || 'jpg').replace('svg+xml', 'svg')));
            insertNoteImage(card, await callFlutter('saveNoteImage', { guid: card.model.guid, name, data }));
        } catch (err) { console.error('image', err); }
    };
    fr.readAsDataURL(file);
}

/* ==========================================================================
   TAGS : pastilles, champ « ajouter une catégorie », liste de suggestions (une seule pour toute la page)
   ========================================================================== */
let tagListEl = null;

function ensureTagList() {
    if (tagListEl) return tagListEl;
    tagListEl = document.createElement('div');
    tagListEl.className = 'suggestions-list';
    tagListEl.activeIndex = -1;
    // Isolation du défilement : la liste défile sans entraîner le dialog / la page
    tagListEl.addEventListener('wheel', e => e.stopPropagation());
    tagListEl.addEventListener('touchstart', e => { tagListEl._startY = e.touches[0].pageY; }, { passive: true });
    tagListEl.addEventListener('touchmove', e => {
        if (tagListEl.scrollHeight <= tagListEl.offsetHeight) return;
        const delta = tagListEl._startY - e.touches[0].pageY;
        const atTop = tagListEl.scrollTop === 0 && delta < 0;
        const atBottom = (tagListEl.scrollHeight - tagListEl.offsetHeight - tagListEl.scrollTop) <= 1 && delta > 0;
        if (!atTop && !atBottom) e.stopPropagation(); else e.preventDefault();
    }, { passive: false });
    document.body.appendChild(tagListEl);
    return tagListEl;
}
function hideTagList() { if (tagListEl) tagListEl.style.display = 'none'; }

function positionTagList(card) {
    if (!tagListEl || tagListEl.style.display === 'none' || !card.tagInput.isConnected) return;
    const rect = card.tagInput.getBoundingClientRect();
    // Même largeur que le contenu de la carte
    const host = card.tagsEl.getBoundingClientRect();
    tagListEl.style.left = `${Math.max(4, host.left)}px`;
    tagListEl.style.right = `${Math.max(4, window.innerWidth - host.right)}px`;
    // TOUJOURS au-dessus du champ (en dessous, le clavier la cacherait) ; la hauteur s'adapte à la place disponible
    tagListEl.style.maxHeight = Math.max(72, Math.min(290, rect.top - 12)) + 'px';
    tagListEl.style.top = 'auto';
    tagListEl.style.bottom = `${window.innerHeight - rect.top + 5}px`;
}
function repositionTagSuggestions() {
    if (!tagListEl || tagListEl.style.display === 'none') return;
    const c = cardFromTagInput(document.activeElement);
    if (c) positionTagList(c);
}
function cardFromTagInput(n) {
    const w = n && n.closest && n.closest('[note-guid]');
    return w ? w.__card || null : null;
}
window.addEventListener('resize', repositionTagSuggestions);

function makeChip(card, tag) {
    const chip = document.createElement('span');
    chip.setAttribute('tag-id', tag.TagId);
    chip.className = 'note-tag-item';
    const text = document.createElement('span');
    text.textContent = tag.Name; text.className = 'tag-name'; text.style.pointerEvents = 'none';
    const close = document.createElement('span');
    close.className = 'tag-close-btn jwf-jw-icons-all jwi-x';
    close.onclick = e => { e.preventDefault(); removeTag(card.model, tag); };
    chip.append(text, close);
    chip.onclick = e => { if (e.target !== close) callFlutter('openTagPage', { TagId: tag.TagId }); };
    return chip;
}

function renderTags(card) {
    card.tagsEl.querySelectorAll('.note-tag-item').forEach(x => x.remove());
    const all = getTags();
    card.model.tagIds.forEach(id => {
        const tag = all.find(t => t.TagId === id);
        if (tag) card.tagsEl.insertBefore(makeChip(card, tag), card.tagWrapper);
    });
    updateAddBtn(card);
}
// Aucune catégorie : bouton « Ajouter une catégorie » ; au moins une : simple bouton jwi-plus
function updateAddBtn(card) {
    const btn = card.addTagBtn;
    if (!btn) return;
    {   // carte et page de note : icône « étiquette + » à gauche des pastilles, champ toujours visible dessous
        btn.className = 'add-tag-btn add-tag-icon jwf-jw-icons-all jwi-tag-plus';
        btn.textContent = '';
        btn.title = L('addCategory'); btn.setAttribute('aria-label', btn.title);
        card.tagInput.placeholder = L('addCategory');
    }
}
function refreshTags() { cards.forEach(set => set.forEach(c => { if (c.el.isConnected) renderTags(c); })); }

function tagsChanged(m) {
    liveCards(m.guid).forEach(renderTags);
    if (hooks.onTagsChanged) hooks.onTagsChanged(m.guid, m.tagIds.join(','));
}
function addTag(m, tag) {
    if (m.tagIds.includes(tag.TagId)) return;
    extraTags.set(tag.TagId, tag);
    m.tagIds.push(tag.TagId);
    tagsChanged(m);
    callFlutter('addTagIdToNote', { Guid: m.guid, TagId: tag.TagId });
}
function removeTag(m, tag) {
    const i = m.tagIds.indexOf(tag.TagId);
    if (i > -1) m.tagIds.splice(i, 1);
    tagsChanged(m);
    callFlutter('removeTagIdFromNote', { Guid: m.guid, TagId: tag.TagId });
}

function buildTags(card) {
    const box = document.createElement('div');
    box.className = 'note-tags';
    const wrapper = document.createElement('div');
    wrapper.className = 'tag-input-wrapper';
    const btn = document.createElement('span');
    btn.className = 'add-tag-btn';
    btn.setAttribute('role', 'button');
    const input = document.createElement('input');
    input.type = 'text'; input.className = 'tag-input-field';
    wrapper.append(btn, input);
    box.appendChild(wrapper);
    Object.assign(card, { tagsEl: box, tagWrapper: wrapper, addTagBtn: btn, tagInput: input });
    renderTags(card);

    btn.addEventListener('click', () => { if (!globalReadOnly()) input.focus(); });

    const closeInput = () => setTimeout(() => {
        if (input._isSelectingFromList) return;
        const f = document.activeElement;
        if (f && f !== input && f.classList.contains('tag-input-field')) return;
        input.value = '';
        hideTagList();
    }, 150);
    input.addEventListener('blur', closeInput);

    input.addEventListener('input', () => triggerTagList(card, input.value));
    input.addEventListener('focus', () => {
        if (input._isSelectingFromList) return;
        triggerTagList(card, input.value);
        setTimeout(() => { try { input.scrollIntoView({ block: 'center' }); } catch (_) {} }, 300);   // après l'animation du clavier, sans smooth
    });
    input.addEventListener('keydown', e => {
        const list = tagListEl;
        if (!list || list.style.display === 'none') return;
        const items = Array.from(list.children);
        if (!items.length) return;
        const mark = i => items.forEach((el, k) => el.classList.toggle('is-active', k === i));
        if (e.key === 'ArrowDown') { e.preventDefault(); list.activeIndex = (list.activeIndex + 1) % items.length; mark(list.activeIndex); items[list.activeIndex].scrollIntoView({ block: 'nearest' }); }
        else if (e.key === 'ArrowUp') { e.preventDefault(); list.activeIndex = (list.activeIndex - 1 + items.length) % items.length; mark(list.activeIndex); items[list.activeIndex].scrollIntoView({ block: 'nearest' }); }
        else if (e.key === 'Enter' && list.activeIndex >= 0 && list.activeIndex < items.length) { e.preventDefault(); e._handled = true; items[list.activeIndex]._action(); }
    });
    input.addEventListener('keypress', async e => {
        if (e.key !== 'Enter' || e._handled) return;
        e.preventDefault();
        const value = input.value.trim();
        if (!value) return;
        try {
            const filtered = await callFlutter('getFilteredTags', value, card.model.tagIds) || [];
            const exact = filtered.find(t => t.Name.toLowerCase() === value.toLowerCase());
            if (exact) addTag(card.model, exact);
            else { const r = await callFlutter('addTag', { Name: value }); if (r && r.Tag) addTag(card.model, r.Tag); }
            input.value = '';
            triggerTagList(card, '');
            input.focus();
        } catch (err) { console.error("Erreur lors de l'ajout du tag", err); }
    });
}

async function triggerTagList(card, query) {
    try {
        const filtered = await callFlutter('getFilteredTags', query, card.model.tagIds) || [];
        showTagList(card, filtered, query);
    } catch (err) { console.error('Erreur lors de la récupération des tags filtrés', err); }
}

function showTagList(card, filtered, query) {
    const list = ensureTagList();
    const input = card.tagInput;
    list.innerHTML = '';
    list.style.background = 'var(--dialog-bg, var(--suggestion-bg))';
    list.activeIndex = -1;

    const value = query.trim();
    const exact = filtered.some(t => t.Name.toLowerCase() === value.toLowerCase());

    const choose = async (isNew, tag) => {
        input._isSelectingFromList = true;                  // bloque le blur / focus pendant la sélection
        if (isNew) { const r = await callFlutter('addTag', { Name: value }); if (r && r.Tag) addTag(card.model, r.Tag); }
        else addTag(card.model, tag);
        input.value = '';
        const updated = await callFlutter('getFilteredTags', '', card.model.tagIds) || [];
        showTagList(card, updated, '');
        input.focus();
        setTimeout(() => { input._isSelectingFromList = false; }, 50);
    };

    if (value !== '' && !exact) {
        const add = document.createElement('div');
        add.className = 'suggestion-list-add-new' + (filtered.length === 0 ? ' no-border' : '');
        add.textContent = `${L('addCategory')} : « ${value} »`;
        add._action = () => choose(true);
        add.onmousedown = e => { e.preventDefault(); add._action(); };       // preventDefault : pas de blur du champ
        list.appendChild(add);
    }
    filtered.forEach(tag => {
        const item = document.createElement('div');
        item.className = 'suggestion-list-item';
        item.textContent = tag.Name;
        item._action = () => choose(false, tag);
        item.onmouseenter = () => { const its = Array.from(list.children); its.forEach(x => x.classList.remove('is-active')); item.classList.add('is-active'); list.activeIndex = its.indexOf(item); };
        item.onmouseleave = () => { item.classList.remove('is-active'); list.activeIndex = -1; };
        item.onmousedown = e => { e.preventDefault(); item._action(); };
        list.appendChild(item);
    });
    list.style.display = list.children.length ? 'block' : 'none';
    positionTagList(card);
}

/* ==========================================================================
   VERSETS : détection, suggestions, lien automatique
   « Mt » -> chapitres ; « Mat » -> livres ; « Mt 24: » ; « Mt 24:14 » + espace / Entrée -> lien cliquable
   ========================================================================== */
let bible = null;
const keyOf = s => String(s).normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().replace(/[\s.]/g, '');

function setBible(cfg) {
    bible = null;
    if (!cfg || !Array.isArray(cfg.books) || !cfg.books.length) return;
    const cvSeps = Array.from(new Set([':', cfg.chapterVerseSeparator].filter(Boolean)));
    const sepClass = cvSeps.map(s => s.replace(/[\\\]^-]/g, '\\$&')).join('');
    bible = {
        cvSep: cfg.chapterVerseSeparator || ':',
        books: cfg.books.map(b => ({
            n: b.number, name: b.name, abbr: b.abbr, single: !!b.single,
            chapters: Array.isArray(b.chapters) && b.chapters.length ? Math.max(...b.chapters) : (+b.chapters || CHAPTER_COUNTS[b.number - 1] || 1),   // chapitres lus dans la Bible (Dart), sinon valeurs standard
            keys: Array.from(new Set((b.aliases || []).concat([b.name, b.abbr]).filter(Boolean).map(keyOf))).filter(Boolean)
        })),
        // prefixe | espaces | chapitre | [: verset] | [- fin]
        tailRe: new RegExp(`^([\\s\\S]*?)(\\s*)(\\d{1,3})?(?:([${sepClass}])(\\d{0,3}))?(?:([\\-\\u2013\\u2014])(\\d{0,3}))?$`, 'u')
    };
}

function findBooks(key) {
    if (!bible || key.length < 2) return { exact: [], pref: [] };
    return { exact: bible.books.filter(b => b.keys.includes(key)), pref: bible.books.filter(b => b.keys.some(k => k.startsWith(key))) };
}

// Analyse la fin du texte avant le curseur : { start, bookText, exact, pref, chap, sep, vs, rsep, v2 } ou null
function detectRef(before) {
    if (!bible) return null;
    const tail = before.slice(-80), off = before.length - tail.length;
    const m = tail.match(bible.tailRe);
    if (!m) return null;
    const [, prefix, gap, chap, sep, vs, rsep, v2] = m;
    if ((sep !== undefined || rsep !== undefined) && chap === undefined) return null;
    if (chap === undefined && gap) return null;            // « Mt␣ » sans numéro : rien à proposer

    const toks = Array.from(prefix.matchAll(/[\p{L}\d][\p{L}\d.]*/gu));
    for (let k = Math.min(4, toks.length); k >= 1; k--) {
        const slice = toks.slice(-k), last = slice[k - 1];
        if (last.index + last[0].length !== prefix.length) continue;
        let contiguous = true;
        for (let i = 1; i < k; i++) {
            const prev = slice[i - 1];
            if (!/^\s+$/.test(prefix.slice(prev.index + prev[0].length, slice[i].index))) { contiguous = false; break; }
        }
        if (!contiguous) continue;
        const { exact, pref } = findBooks(keyOf(slice.map(t => t[0]).join('')));
        if (!exact.length && !pref.length) continue;
        const startInTail = slice[0].index;
        return { start: off + startInTail, bookText: tail.slice(startInTail, prefix.length), exact, pref, chap, sep, vs, rsep, v2 };
    }
    return null;
}

const startsUpperOrDigit = s => /^[\p{Lu}\d]/u.test(s);

function chapterRows(book, typed) {
    const rows = [];
    for (let c = 1; c <= book.chapters && rows.length < 150; c++) {
        if (!typed || String(c).startsWith(typed)) rows.push({ kind: 'chapter', book, ch: c });
    }
    return rows;
}

function suggestionsFor(ref) {
    const cand = ref.exact.length ? ref.exact : ref.pref;
    if (ref.chap === undefined) {
        if (!startsUpperOrDigit(ref.bookText)) return [];    // évite les popups sur les mots courants en minuscule
        if (ref.exact.length === 1) return chapterRows(ref.exact[0], '');
        return Array.from(new Set(cand)).slice(0, 8).map(b => ({ kind: 'book', book: b }));
    }
    if (cand.length !== 1) return [];
    const b = cand[0];
    const range = v1 => {
        if (ref.rsep === undefined) return v1;
        if (ref.v2 === '') return null;
        const v2 = +ref.v2;
        return v2 >= v1 ? v2 : null;
    };
    if (b.single) {                                          // « Jude 5-7 » : le nombre est un verset
        if (ref.sep !== undefined || !startsUpperOrDigit(ref.bookText)) return [];
        const v1 = +ref.chap; if (v1 < 1) return [];
        const v2 = range(v1); if (v2 === null) return [];
        return [{ kind: 'ref', book: b, ch: 1, v1, v2 }];
    }
    if (ref.sep === undefined) return ref.rsep !== undefined ? [] : chapterRows(b, ref.chap);
    const ch = +ref.chap;
    if (ch < 1 || ch > b.chapters || ref.vs === '') return [];
    const v1 = +ref.vs; if (v1 < 1) return [];
    const v2 = range(v1); if (v2 === null) return [];
    return [{ kind: 'ref', book: b, ch, v1, v2 }];
}

const verseHref = (b, ch, v1, v2) => `jwpub://b/${BIBLE_SYMBOL}/${b.n}:${ch}:${v1}-${b.n}:${ch}:${v2}`;
const refLabel = r => `${r.book.abbr || r.book.name} ${r.book.single ? '' : r.ch + bible.cvSep}${r.v1}${r.v2 !== r.v1 ? '-' + r.v2 : ''}`;

// « Gn 3:15, 16 » : après un lien de verset, « , 16 » (ou « , 16-18 ») devient un lien du même livre et du même chapitre
function tryContinueVerseList(card, node, end, delimLen) {
    const prev = node.previousSibling;
    if (!prev || prev.nodeType !== 1 || !prev.matches('a.jw-verse')) return false;
    const m = /^([\s\u00a0]*[,;][\s\u00a0]*)(\d{1,3})(?:[-\u2013\u2014](\d{1,3}))?$/.exec(node.data.slice(0, end));
    if (!m) return false;
    // Adresse : une ou plusieurs plages « livre:chap:verset-livre:chap:verset » ENCHAÎNÉES par des tirets (un seul lien) :
    // jwpub://b/NWTR/1:3:15-1:3:15-1:3:16-1:3:16. (L'ancien format avec virgules est encore relu, et converti ici.)
    const href = prev.getAttribute('href') || '';
    const hm = /^(jwpub:\/\/b\/[^/]+\/)(\d+:\d+:\d+(?:[-,]\d+:\d+:\d+)+)$/.exec(href);
    if (!hm) return false;
    const pts = hm[2].split(/[-,]/);
    if (pts.length % 2) return false;
    const last = pts.slice(-2).join(':').split(':').map(Number);               // [b, c, v1, b, c, v2]
    if (last[0] !== last[3] || last[1] !== last[4]) return false;               // même livre et même chapitre
    const v1 = +m[2], v2 = m[3] ? +m[3] : v1;
    if (v1 < 1 || v2 < v1) return false;
    prev.setAttribute('href', `${hm[1]}${pts.join('-')}-${last[0]}:${last[1]}:${v1}-${last[0]}:${last[1]}:${v2}`);
    prev.textContent += node.data.slice(0, end);                               // le texte tapé (« , 16 ») rejoint le lien : « Gn 3:15, 16 »
    node.deleteData(0, end);
    const caret = document.createRange(), sel = getSelection();
    caret.setStart(node, Math.min(delimLen, node.length)); caret.collapse(true);
    sel.removeAllRanges(); sel.addRange(caret);
    return true;
}

function tryAutoLink(card, delimLen) {
    const sel = getSelection();
    if (!bible || !sel.rangeCount || !sel.isCollapsed) return false;
    const node = sel.anchorNode;
    if (!node || node.nodeType !== 3 || !card.editor.contains(node) || node.parentElement.closest('a')) return false;
    const end = sel.anchorOffset - delimLen;
    if (end <= 0) return false;
    if (tryContinueVerseList(card, node, end, delimLen)) return true;
    const ref = detectRef(node.data.slice(0, end));
    if (!ref) return false;
    const rows = suggestionsFor(ref);
    if (rows.length !== 1 || rows[0].kind !== 'ref') return false;
    return insertVerseLink(card, node, ref.start, end, rows[0], delimLen);
}

// Premier nœud texte situé après un élément, dans l'ordre du document (sans entrer dans l'élément)
function firstTextAfter(el, root) {
    let n = el;
    while (n && n !== root && !n.nextSibling) n = n.parentNode;
    if (!n || n === root) return null;
    n = n.nextSibling;
    while (n && n.nodeType !== 3) n = n.firstChild || n.nextSibling;
    return n;
}

function insertVerseLink(card, node, start, end, row, delimLen, addSpace) {
    const text = node.data.slice(start, end);
    const r = document.createRange();
    r.setStart(node, start); r.setEnd(node, end);
    const sel = getSelection();
    sel.removeAllRanges(); sel.addRange(r);
    document.execCommand('insertHTML', false,
        `<a href="${verseHref(row.book, row.ch, row.v1, row.v2)}" class="jw-verse" data-jw-new="1">${iconHtml('b')}${esc(text)}</a>`);
    const a = card.editor.querySelector('a[data-jw-new]');
    if (!a) return false;
    a.removeAttribute('data-jw-new');
    const caret = document.createRange();
    const next = firstTextAfter(a, card.editor);       // le délimiteur peut être dans un élément (ex. <b> </b>)
    if (addSpace && !(next && /^[\s\u00a0]/.test(next.data))) {
        const sp = document.createTextNode(' '); a.after(sp); caret.setStart(sp, 1);
    } else if (delimLen > 0 && next) caret.setStart(next, Math.min(delimLen, next.length));
    else caret.setStartAfter(a);
    caret.collapse(true);
    sel.removeAllRanges(); sel.addRange(caret);
    return true;
}

/* ---------- popup de suggestions de versets (un seul pour la page) ---------- */
let suggestEl = null;
let sg = null;          // { rows, ctx, active, card }
let pending = null;     // { node, offset, book } : juste après le choix d'un livre dans la liste -> chapitres
let escapedAt = null;   // Échap : pas de popup à cette position

function ensureSuggest() {
    if (suggestEl) return suggestEl;
    suggestEl = document.createElement('div');
    suggestEl.id = 'ne-suggest'; suggestEl.className = 'ne-suggest'; suggestEl.hidden = true;
    document.body.appendChild(suggestEl);
    return suggestEl;
}
function hideSuggest() { if (suggestEl) { suggestEl.hidden = true; suggestEl.innerHTML = ''; } sg = null; }

function updateSuggest() {
    const card = activeCard;
    if (!bible || !card || document.activeElement !== card.editor) { hideSuggest(); return; }
    const sel = getSelection(), node = sel.anchorNode;
    if (!sel.rangeCount || !sel.isCollapsed || !node || node.nodeType !== 3 || !card.editor.contains(node) || node.parentElement.closest('a')) { hideSuggest(); return; }
    const off = sel.anchorOffset;
    if (escapedAt && escapedAt.node === node && escapedAt.off === off) { hideSuggest(); return; }

    let rows, ctx;
    if (pending && pending.node === node && pending.offset === off) {
        rows = chapterRows(pending.book, '');
        ctx = { node, start: off, caret: off, pending: true };
    } else {
        pending = null;
        const ref = detectRef(node.data.slice(0, off));
        if (!ref) { hideSuggest(); return; }
        rows = suggestionsFor(ref);
        ctx = { node, start: ref.start, caret: off, ref };
    }
    if (!rows.length) { hideSuggest(); return; }
    renderSuggest(card, rows, ctx);
}

function renderSuggest(card, rows, ctx) {
    const el = ensureSuggest();
    sg = { rows, ctx, active: -1, card };
    el.innerHTML = '';
    rows.forEach((row, i) => {
        const d = document.createElement('div');
        d.className = 'ne-sg-row' + (row.kind === 'ref' ? ' ref' : '');
        if (row.kind === 'book') d.innerHTML = `<span>${esc(row.book.name)}</span><span class="sub">${esc(row.book.abbr || '')}</span>`;
        else if (row.kind === 'chapter') d.innerHTML = `<span>${esc(row.book.abbr || row.book.name)} ${row.ch}</span><span class="sub">${esc(row.book.name)}</span>`;
        else d.innerHTML = `<span class="jwf-jw-icons-all jwi-bible"></span><span>${esc(refLabel(row))}</span>`;
        d.addEventListener('mousedown', e => e.preventDefault());       // garde le focus dans l'éditeur
        d.addEventListener('click', () => acceptRow(i));
        el.appendChild(d);
    });
    el.hidden = false;
    const sel = getSelection();
    let rect = sel.rangeCount ? sel.getRangeAt(0).getClientRects()[0] : null;
    if (!rect || (!rect.width && !rect.height && !rect.top)) rect = card.editor.getBoundingClientRect();
    el.style.maxHeight = Math.max(72, Math.min(232, rect.top - 14)) + 'px';   // TOUJOURS au-dessus du curseur
    const h = el.offsetHeight, w = el.offsetWidth;
    el.style.top = Math.max(8, rect.top - h - 6) + 'px';
    el.style.left = Math.max(8, Math.min(rect.left, innerWidth - w - 8)) + 'px';
}

function setActiveRow(i) {
    if (!sg) return;
    sg.active = (i + sg.rows.length) % sg.rows.length;
    Array.from(suggestEl.children).forEach((c, k) => c.classList.toggle('active', k === sg.active));
    suggestEl.children[sg.active].scrollIntoView({ block: 'nearest' });
}

function acceptRow(i) {
    if (!sg) return;
    const row = sg.rows[i], ctx = sg.ctx, card = sg.card;
    hideSuggest();
    card.editor.focus();
    const node = ctx.node;
    if (!node.isConnected) return;
    if (row.kind === 'ref') { insertVerseLink(card, node, ctx.start, ctx.caret, row, 0, true); onEditorChanged(card); return; }

    const r = document.createRange();
    r.setStart(node, ctx.start); r.setEnd(node, ctx.caret);
    const sel = getSelection(); sel.removeAllRanges(); sel.addRange(r);
    if (row.kind === 'book') {
        document.execCommand('insertText', false, row.book.name + ' ');
        const s2 = getSelection();
        pending = { node: s2.anchorNode, offset: s2.anchorOffset, book: row.book };   // enchaîne sur la liste des chapitres
    } else {
        const book = ctx.pending ? '' : ctx.ref.bookText + ' ';
        document.execCommand('insertText', false, `${book}${row.ch}${bible.cvSep}`);
    }
    onEditorChanged(card);
    updateSuggest();
}

/* ---------- suppression d'un tableau (Chrome ne le supprime pas avec Retour arrière) ----------
   - tableau vide (aucun texte) : Retour arrière / Suppr dedans le supprime ;
   - sinon : au début de la 1re cellule, ou au début de la ligne juste après le tableau, un 1er appui le sélectionne
     (contour), un 2e le supprime. */
function tableText(t) { return t.textContent.replace(/[\u200b\s]/g, '') || t.querySelector('img'); }
function caretAtStartOf(el) {
    const sel = getSelection();
    if (!sel.rangeCount || !sel.isCollapsed || !el.contains(sel.anchorNode)) return false;
    const r = document.createRange();
    r.selectNodeContents(el); r.setEnd(sel.anchorNode, sel.anchorOffset);
    return r.toString().replace(/\u200b/g, '') === '' && !r.cloneContents().querySelector('img');
}
function clearTableSel(card) {
    card.editor.querySelectorAll('table.ne-sel').forEach(t => t.classList.remove('ne-sel'));
    card.tableSel = null;
}
function deleteTable(card, t) {
    const sel = getSelection(), r = document.createRange();
    r.selectNode(t); sel.removeAllRanges(); sel.addRange(r);
    document.execCommand('delete');                                       // passe par l'historique : « Annuler » fonctionne
    if (t.isConnected) {                                                  // repli : suppression manuelle
        const next = t.nextElementSibling, prev = t.previousElementSibling;
        t.remove();
        const target = next || prev, rr = document.createRange();
        if (target) { rr.selectNodeContents(target); rr.collapse(!!next); } else { rr.selectNodeContents(card.editor); rr.collapse(true); }
        sel.removeAllRanges(); sel.addRange(rr);
    }
    card.tableSel = null;
    onEditorChanged(card);
}
function tryDeleteTable(card, forward) {
    if (card.active === card.titleEl || globalReadOnly()) return false;
    const sel = getSelection();
    if (!sel.rangeCount || !sel.isCollapsed || !card.editor.contains(sel.anchorNode)) return false;
    let table = null;
    const td = closestIn(card, 'td');
    if (td) {
        return false;                                                                            // dans une cellule : Retour arrière / Suppr. agissent normalement (le tableau n'est jamais supprimé)
    } else if (!forward) {                                                                       // ligne juste après un tableau
        let n = sel.anchorNode;
        if (n.nodeType === 3) n = n.parentElement;
        while (n && n !== card.editor) {
            const p = n.previousElementSibling;
            if (p && p.tagName === 'TABLE' && caretAtStartOf(n)) { table = p; break; }
            n = n.parentElement;
        }
        if (!table) return false;
        if (!tableText(table)) { deleteTable(card, table); return true; }
    }
    if (!table) return false;
    if (card.tableSel === table) { deleteTable(card, table); return true; }                    // 2e appui : supprime
    clearTableSel(card);
    table.classList.add('ne-sel'); card.tableSel = table;                                        // 1er appui : sélectionne (contour)
    return true;
}

function onEditorKeydown(card, e) {
    if ((e.key === 'Backspace' || e.key === 'Delete') && tryDeleteTable(card, e.key === 'Delete')) { e.preventDefault(); return; }
    if (e.key === 'Tab' && !sg) {                                              // tableau : Tab / Maj+Tab change de cellule
        const td = closestIn(card, 'td');
        if (td) {
            e.preventDefault();
            const cells = Array.from(td.closest('table').querySelectorAll('td'));
            let i = cells.indexOf(td) + (e.shiftKey ? -1 : 1);
            if (i >= cells.length) {                                           // dernière cellule : nouvelle ligne
                const tr = td.parentElement.cloneNode(true);
                tr.querySelectorAll('td').forEach(c => c.innerHTML = '<br>');
                td.parentElement.after(tr);
                i = cells.length;
                onEditorChanged(card);
            }
            const next = td.closest('table').querySelectorAll('td')[Math.max(0, i)];
            const r = document.createRange(); r.selectNodeContents(next); r.collapse(true);
            const sel = getSelection(); sel.removeAllRanges(); sel.addRange(r);
            return;
        }
    }
    if (e.key === 'Tab' && !sg && closestIn(card, 'li')) {                    // liste : Tab = sous-liste, Maj+Tab = remonter d'un niveau
        e.preventDefault();
        exec(card, e.shiftKey ? 'outdent' : 'indent');
        return;
    }
    if (e.key === 'Escape' && sg) {
        e.preventDefault();
        const s = getSelection();
        escapedAt = { node: s.anchorNode, off: s.anchorOffset };
        hideSuggest();
        return;
    }
    if (!sg || !suggestEl || suggestEl.hidden) return;
    if (e.key === 'ArrowDown') { e.preventDefault(); setActiveRow(sg.active + 1); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); setActiveRow(sg.active < 0 ? sg.rows.length - 1 : sg.active - 1); }
    else if (e.key === 'Tab') { e.preventDefault(); acceptRow(sg.active < 0 ? 0 : sg.active); }
    else if (e.key === 'Enter' && sg.active >= 0) { e.preventDefault(); acceptRow(sg.active); }
}

/* ==========================================================================
   ÉVÉNEMENTS GLOBAUX
   ========================================================================== */
document.addEventListener('selectionchange', () => {
    const c = cardFromSelection();
    if (c) { c.range = getSelection().getRangeAt(0).cloneRange(); activeCard = c; updateToolbar(c); }
    if (!sugPending) { sugPending = true; requestAnimationFrame(() => { sugPending = false; updateSuggest(); }); }
});
let sugPending = false;

let tapStart = null;
document.addEventListener('pointerdown', e => {
    lastPointerAt = Date.now();
    tapStart = { x: e.clientX, y: e.clientY, t: Date.now(), target: e.target };
    cards.forEach(set => set.forEach(c => {
        if (c.popoverKind && !c.popover.contains(e.target) && !(e.target.closest && e.target.closest('[data-act="color"],[data-act="link"],[data-act="date"],[data-act="grid"],[data-act="icon"]') && c.toolbar.contains(e.target))) closePopover(c);
    }));
    if (suggestEl && !suggestEl.hidden && !suggestEl.contains(e.target)) hideSuggest();
    if (STANDALONE && e.target.closest && e.target.closest('.ne-scroll')) callFlutter('onWebTap');   // Flutter : ferme ses propres menus
}, true);

// Un TOUCHER (et non un défilement : le défilement envoie pointercancel) hors de la carte en cours de modification la ferme.
// Un toucher / clic sur le texte d’une note : passe en modification.
document.addEventListener('pointerup', e => {
    const s = tapStart; tapStart = null;
    if (STANDALONE || !s) return;
    if (Math.hypot(e.clientX - s.x, e.clientY - s.y) > 10 || Date.now() - s.t > 600) return;
    const keep = e.target.closest && e.target.closest('.suggestions-list, .ne-suggest, .ne-popover, .ne-toolbar-wrap, .ne-lp, .ne-vtb');   // la barre d'outils épinglée (dans <body>) est hors de la carte : ne la compte pas comme « hors de la note »
    cards.forEach(set => set.forEach(c => { if (c.editing && !c.el.contains(e.target) && !keep) stopEdit(c); }));

    const w = e.target.closest && e.target.closest('[note-guid]');
    const card = w && w.__card;
    if (!card || card.editing || globalReadOnly() || card._longPressed) return;
    // Un seul clic sur le titre ou le texte ouvre la modification, curseur à l'endroit touché.
    // Ailleurs sur la carte (date, marges), le clic va toujours à l'indicateur de note.
    if (!e.target.closest('.note-title, .note-content') || e.target.closest('a')) return;
    startEdit(card, { keepSelection: true });
}, true);
document.addEventListener('pointercancel', () => { tapStart = null; }, true);

/* ==========================================================================
   RECHERCHE : surlignage via la CSS Custom Highlight API (ne modifie pas le contenu)
   ========================================================================== */
let hasSearchHighlight = false;
function clearSearchHighlight() {
    if (!hasSearchHighlight) return;
    hasSearchHighlight = false;
    try { CSS.highlights.delete('ne-search'); } catch (_) {}
}
function foldWithMap(s) {
    let str = ''; const map = [];
    for (let i = 0; i < s.length; i++) {
        const f = s[i].normalize('NFD').replace(/\p{M}/gu, '').toLowerCase();
        for (const ch of f) { str += ch; map.push(i); }
    }
    return { str, map };
}
function applySearchHighlight(query, root) {
    if (!query || !root || !window.CSS || !CSS.highlights || typeof Highlight === 'undefined') return;
    const q = foldWithMap(query).str;
    if (!q) return;
    const ranges = [];
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    for (let n = walker.nextNode(); n; n = walker.nextNode()) {
        const { str, map } = foldWithMap(n.data);
        for (let idx = str.indexOf(q); idx !== -1; idx = str.indexOf(q, idx + q.length)) {
            const r = document.createRange();
            r.setStart(n, map[idx]); r.setEnd(n, map[idx + q.length - 1] + 1);
            ranges.push(r);
        }
    }
    if (!ranges.length) return;
    CSS.highlights.set('ne-search', new Highlight(...ranges));
    hasSearchHighlight = true;
    const el = ranges[0].startContainer.parentElement;
    if (el) setTimeout(() => el.scrollIntoView({ block: 'center', behavior: 'smooth' }), 150);
}

/* ==========================================================================
   API PUBLIQUE
   ========================================================================== */
window.NoteUI = {
    configure, createCard, applyData, removeCards, instances, contentElement, focusContent,
    setColor, setReadOnly, startEdit, stopEdit, relocalize, refreshTags, setBible, flush,
    repositionTagSuggestions,
    // utilitaires exposés pour les tests / l'hôte
    sanitize, loadContent
};

/* ==========================================================================
   MODE STANDALONE : page de note Flutter (note_page.dart)
   API Flutter : initNote(data), setNoteColor(hex), changeTheme(isDark), updateTags(list), flushNote()
   ========================================================================== */
if (STANDALONE) {
    let tagsList = [];
    let strs = {};
    document.body.classList.add('ne-standalone', 'cc-theme--light');

    configure({
        showMenu: false,
        getTags: () => tagsList,
        t: (k, fb) => strs[k] ?? fb
    });

    window.initNote = function (data) {
        strs = Object.assign({}, data.strings || {});
        hooks.lang = data.lang;
        tagsList = Array.isArray(data.tags) ? data.tags : [];
        if (data.isRtl) { document.documentElement.dir = 'rtl'; document.body.classList.add('rtl'); }
        window.changeTheme(!!data.isDark);
        window.changeFontSize(data.fontSize);
        window.setNoteColor(data.colorHex);
        setBible(data.bible);

        const page = document.getElementById('ne-page');
        page.innerHTML = '';
        const el = createCard(page, { noteData: {
            noteGuid: data.guid, title: data.title, content: data.content, tagsId: data.tagsId, colorIndex: data.colorIndex,
            lastModified: data.lastModified
        } });
        const card = el.__card;
        if (data.searchQuery) applySearchHighlight(data.searchQuery, card.editor);
        else if (data.autoFocus && !card.editor.textContent.trim()) setTimeout(() => card.editor.focus(), 50);   // note NEUVE uniquement (autoFocus venant de Flutter) : sinon le clavier s'ouvrait à chaque ouverture
        updateToolbar(card);
        notifyRendered();

        // Mémorise le scroll (envoyé à Flutter) et restaure celui d'une ouverture précédente de la même note
        const sc = document.getElementById('ne-scroll');
        if (sc) {
            if (!sc._scrollHooked) {
                sc._scrollHooked = true;
                let pending = false;
                sc.addEventListener('scroll', () => {
                    if (pending || !sc._restored) return;
                    pending = true;
                    requestAnimationFrame(() => { pending = false; callFlutter('onNoteScroll', sc.scrollTop); });
                }, { passive: true });
            }
            sc._restored = false;
            const target = Number(data.scrollTop) || 0;
            if (target > 0 && !data.searchQuery) {
                // La mise en page (polices, images) peut finir après : on réessaie quelques fois jusqu'à atteindre la position
                [0, 60, 150, 350, 700].forEach(d => setTimeout(() => {
                    if (!sc._restored) sc.scrollTop = target;
                    if (d === 700 || Math.abs(sc.scrollTop - target) < 2) sc._restored = true;
                }, d));
                setTimeout(() => { sc._restored = true; }, 800);
            } else {
                sc._restored = true;
            }
        }
    };
    // Appelé par Flutter (après requestFocus natif) pour une note neuve : curseur dans le contenu
    window.focusNoteContent = function () {
        const c = document.querySelector('.note-content-wrapper');
        const card = c && c.__card;
        if (!card || card.editor.textContent.trim()) return;
        [0, 80, 250].forEach(d => setTimeout(() => { if (document.activeElement !== card.editor) focusEnd(card); }, d));
    };
    // Prévient Flutter une fois la note réellement dessinée (polices chargées, 2 images rendues) : il retire alors son cache.
    // Un petit will-change force la WebView mobile à recomposer sa couche (sinon le contenu pouvait rester invisible jusqu'au toucher).
    function notifyRendered() {
        const sc = document.getElementById('ne-scroll');
        const fonts = (document.fonts && document.fonts.ready) ? Promise.race([document.fonts.ready, new Promise(r => setTimeout(r, 600))]) : Promise.resolve();
        fonts.then(() => {
            if (sc) void sc.offsetHeight;
            requestAnimationFrame(() => {
                if (sc) sc.style.willChange = 'transform';
                requestAnimationFrame(() => {
                    if (sc) sc.style.willChange = '';
                    callFlutter('onNoteRendered');
                });
            });
        });
    }
    window.setNoteColor = hex => { if (hex) document.body.style.setProperty('--ne-bg', hex.startsWith('#') ? hex : '#' + hex); };
    // Même taille de texte que la page de document (préférence « taille de police »).
    window.changeFontSize = size => {
        const n = Number(size);
        if (n > 0) document.body.style.setProperty('--ne-fs', n + 'px');
    };

    window.changeTheme = isDark => {
        document.body.classList.remove('cc-theme--dark', 'cc-theme--light');
        document.body.classList.add(isDark ? 'cc-theme--dark' : 'cc-theme--light');
    };
    window.updateTags = list => { tagsList = Array.isArray(list) ? list : []; refreshTags(); };
    window.flushNote = flush;
    // Changement de langue de l'app : Flutter renvoie les textes (getWebViewStrings) sans recharger la page
    window.updateStrings = s => { strs = Object.assign({}, s || {}); relocalize(); };
    // px = hauteur du widget « publication liée » (posé par Flutter par-dessus le bas de la page) ;
    // kb = globalFixedKeyboardHeight de Flutter : la page se raccourcit de cette hauteur (--ne-kb, voir NoteView.css),
    // donc le curseur reste au-dessus du clavier. Envoyé une seule fois quand la valeur est stable.
    let footerPad = 0;
    window.setBottomInset = (px, kb) => {
        footerPad = +px || 0;
        const sc = document.getElementById('ne-scroll');
        if (sc) sc.style.paddingBottom = footerPad + 'px';
        document.documentElement.style.setProperty('--ne-kb', (+kb || 0) + 'px');
        requestAnimationFrame(() => {
            keepCaretVisible();
            keepTagInputVisible(+kb || 0);
            // Le clavier ne redimensionne pas la WebView (pas d'événement resize) : la liste des catégories
            // ouverte doit être replacée au-dessus du champ, à sa nouvelle position.
            repositionTagSuggestions();
        });
    };
    // Champ « ajouter une catégorie » focalisé : on le fait remonter au-dessus du clavier
    function keepTagInputVisible(kb) {
        const sc = document.getElementById('ne-scroll'), ae = document.activeElement;
        if (!sc || !ae || ae.tagName !== 'INPUT' || !cardFromTagInput(ae)) return;
        const r = ae.getBoundingClientRect();
        const visibleBottom = window.innerHeight - kb - footerPad - 12;
        if (r.bottom > visibleBottom) sc.scrollTop += r.bottom - visibleBottom;
    }
    let kcPending = false;
    function keepCaretVisible() {
        kcPending = false;
        const sc = document.getElementById('ne-scroll'), sel = getSelection(), ae = document.activeElement;
        if (!sc || !sel.rangeCount || !sel.isCollapsed || !ae || !ae.isContentEditable) return;
        const range = sel.getRangeAt(0);
        let rect = range.getClientRects()[0];
        if (!rect) { const n = range.startContainer, el = n.nodeType === 1 ? n : n.parentElement; if (!el) return; rect = el.getBoundingClientRect(); }
        if (rect.height > 200) return;
        const v = sc.getBoundingClientRect(), bottom = v.bottom - footerPad - 12, top = v.top + 12;
        if (rect.bottom > bottom) sc.scrollTop += rect.bottom - bottom;
        else if (rect.top < top) sc.scrollTop -= top - rect.top;
    }
    document.addEventListener('input', () => { if (!kcPending) { kcPending = true; requestAnimationFrame(keepCaretVisible); } }, true);
}

})();