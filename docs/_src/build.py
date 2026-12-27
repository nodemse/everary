"""Génère le site d'Everary (GitHub Pages, dossier docs/).

Usage : python docs/_src/build.py
Produit docs/<langue>/index.html et docs/<langue>/privacy.html pour chaque langue,
plus docs/index.html (redirection selon la langue du navigateur).

Ajouter une langue : copier un bloc de LANGS, traduire, ajouter _src/privacy_<code>.html.
Aucune dépendance : bibliothèque standard uniquement.
"""
import json
import os
from pathlib import Path

DOCS = Path(__file__).resolve().parent.parent
SRC = DOCS / "_src"
SITE = "https://nodemse.github.io/everary"
# La version vient de pubspec.yaml : un seul endroit à modifier à chaque release.
VERSION = next(
    l.split(":", 1)[1].strip().split("+")[0].strip("\"' ")
    for l in (DOCS.parent / "pubspec.yaml").read_text(encoding="utf-8").splitlines()
    if l.startswith("version:")
)
DASH = VERSION.replace(".", "-")
DL = f"https://github.com/nodemse/everary/releases/download/v{VERSION}"
GH = "https://github.com/nodemse/everary"

SHOTS = ["home", "bible", "publications", "videos", "audios", "meetings", "conventions", "predication", "personal", "search"]

LANGS = {
    "fr": {
        "name": "Français",
        "html_lang": "fr",
        "shots_themes": ["light", "dark"],  # dossiers dans assets/shots/fr/
        "title": "Everary · Application d'étude biblique pour Android et PC",
        "description": "Everary réunit la Bible, les publications, les médias, les notes et la prédication dans une seule application, sur Android, Windows, macOS et Linux. Gratuite et non officielle.",
        "og_description": "La Bible, les publications, les notes et la prédication dans une seule application.",
        "nav": {"features": "Fonctionnalités", "shots": "Captures", "news": "Nouveautés", "faq": "FAQ", "privacy": "Confidentialité", "download": "Télécharger"},
        "theme": {"label": "Changer de thème", "light": "Thème clair", "dark": "Thème sombre"},
        "lang_label": "Langue",
        "logo_alt": "Logo d'Everary : un livre ouvert et un crayon dorés",
        "hero_title": "Ta vie spirituelle, dans une seule application.",
        "hero_text": "La Bible, les publications, les vidéos, tes notes et ta prédication réunies au même endroit. Sur ton téléphone, ta tablette et ton ordinateur.",
        "hero_cta": f"Télécharger Everary {VERSION[:3]}",
        "hero_cta2": "Voir les fonctionnalités",
        "hero_web": "Ouvrir dans le navigateur",
        "hero_note": "Gratuit, sans publicité. Android, Windows, macOS et Linux.",
        "disclaimer": "<strong>Application non officielle.</strong> Everary est un projet indépendant, sans affiliation ni approbation de Watch Tower Bible and Tract Society of Pennsylvania ou de jw.org. Les publications, vidéos, enregistrements audio et images restent la propriété de leurs détenteurs et proviennent de jw.org. Everary ne produit ni ne modifie aucun contenu spirituel : elle facilite l'accès aux ressources déjà disponibles.",
        "features_title": "Tout ce dont tu as besoin, au même endroit",
        "features_text": "Pour l'étude personnelle, les réunions, la prédication et l'organisation du quotidien théocratique.",
        "features": [
            ("Lecture et étude", [
                "<b>Bible</b> dans de nombreuses traductions : chapitres, notes de bas de page, renvois, notes d'étude, guide de recherche et comparaison des versions d'un verset.",
                "<b>Publications</b> (JWPUB) : téléchargement, import, menus et recherche dans la publication.",
                "<b>Texte du jour</b>, articles et nouveautés de jw.org.",
                "<b>Fenêtres d'information</b> : versets, extraits et notes s'ouvrent dans des fenêtres à onglets, sans quitter ta page.",
                "Surlignage, soulignement, taille du texte, mode image ou texte.",
                "Stylet (S Pen…) : surligne comme sur du papier.",
            ]),
            ("Bibliothèque", [
                "Publications, vidéos et audios classés par catégories.",
                "Choix de la langue de chaque publication ou média.",
                "Téléchargements hors ligne et mises à jour en un clic.",
                "Import de tes propres <b>PDF</b> rangés comme des publications.",
            ]),
            ("Recherche", [
                "Une seule barre pour tout chercher, avec des onglets : Tout, Bible, Publications, Versets, Vidéos, Audios, Images, Notes.",
                "Dictionnaire, Wikipédia et Watchtower Online Library.",
                "Tri par pertinence ou par date.",
            ]),
            ("Notes et étude personnelle", [
                "<b>Notes</b> rangées par catégories, synchronisées en direct dans toutes les fenêtres.",
                "Champs de saisie dans les documents d'étude.",
                "<b>Listes de lecture</b> audio et vidéo, avec rognage de chaque élément.",
                "<b>Sauvegarde</b> : export, import, transfert vers un autre appareil et synchronisation avec Google Drive.",
            ]),
            ("Audio, vidéo et images", [
                "Lecteur audio avec paroles synchronisées, lecture en arrière-plan et commandes sur l'écran de verrouillage.",
                "Lecteur vidéo avec sous-titres, choix de la qualité, vitesse et fenêtre flottante.",
                "<b>Google Cast</b> pour regarder les vidéos sur ta télévision.",
                "<b>Deuxième écran</b> sur PC : images, vidéos et versets affichés sur un autre écran.",
            ]),
            ("Prédication et assemblée", [
                "Statut (proclamateur, pionnier…), objectifs d'heures et <b>rapport mensuel</b>.",
                "<b>Études bibliques</b> et <b>nouvelles visites</b>.",
                "Territoires, lettres et codes QR.",
                "Personnes, contacts et fiches des assemblées locales.",
                "Attributions pour les réunions et chronomètre.",
            ]),
            ("Et aussi", [
                "Interface en <b>127 langues</b>, thème clair ou sombre.",
                "Les liens jw.org s'ouvrent directement dans l'application.",
                "Rappels pour le texte du jour, la lecture de la Bible et le rapport.",
                "Page de suggestions intégrée pour proposer une idée ou signaler un bug.",
            ]),
        ],
        "shots_title": "Captures d'écran",
        "shots_text": "Fais défiler pour voir chaque page. Les captures suivent le thème du site.",
        "shots_label": "Captures d'écran de l'application",
        "shots": {"home": "Accueil", "bible": "Bible", "publications": "Publications", "videos": "Vidéos", "audios": "Audios", "meetings": "Réunions", "conventions": "Assemblées", "predication": "Prédication", "personal": "Personnel", "search": "Recherche"},
        "platforms_title": "Sur ton téléphone, ta tablette et ton ordinateur",
        "platforms_text": "L'interface s'adapte automatiquement à la taille de l'écran.",
        "platforms": [
            ("Téléphone", "Android", "Navigation par la barre du bas, lecture à une main et commandes audio flottantes."),
            ("Tablette", "Android", "Mise en page élargie, plus de contenu à l'écran, en portrait comme en paysage."),
            ("Ordinateur", "Windows, macOS, Linux", "Barre latérale, glisser-déposer de fichiers, raccourcis clavier et deuxième écran."),
        ],
        "platforms_note": "iPhone et iPad ne sont pas encore pris en charge.",
        "news_title": "Nouveau dans la version 2.0",
        "news_text": "JW Life devient Everary et arrive sur ordinateur.",
        "news": [
            ("Version PC", "Windows, macOS et Linux, avec une fenêtre redimensionnable, une barre latérale et le glisser-déposer des fichiers .jwpub, .jwlibrary et .jwlplaylist."),
            ("Deuxième écran", "Affiche les images, les vidéos et les versets sur un autre écran, avec le texte de l'année en fond."),
            ("Fenêtres d'information", "Ouvre plusieurs fenêtres à onglets pour les versets, extraits et notes, et choisis leur taille."),
            ("Nouveau lecteur audio et vidéo", "Vitesse, boucle, lecture aléatoire, fenêtre vidéo flottante, Google Cast et paroles synchronisées."),
            ("Notes en direct", "Une note modifiée dans une fenêtre se met à jour partout, avec un tableau de bord des notes de la page."),
            ("Recherche repensée", "Résultats par sections, tri par date ou pertinence, et un onglet Dictionnaire."),
        ],
        "news_link": "Lire l'historique complet des versions",
        "dl_title": "Télécharger Everary",
        "dl_text": f"Version {VERSION}. L'application te prévient quand une nouvelle version est disponible.",
        "dl_badge": "Pour ton appareil",
        "dl_button": "Télécharger",
        "dl_android": "Téléphone et tablette. Fichier .apk",
        "dl_android_more": f'Appareil ancien : <a href="{DL}/everary-{DASH}-armeabi-v7a.apk">version 32 bits</a>. Émulateur : <a href="{DL}/everary-{DASH}-x86_64.apk">x86_64</a>.',
        "dl_windows": "Windows 10 et 11. Installeur .exe",
        "dl_windows_more": f'Sans installation : <a href="{DL}/everary-{DASH}-windows-portable.exe">version portable (.exe)</a>. Paquet : <a href="{DL}/everary-{DASH}.msix">.msix</a> avec le <a href="{DL}/everary.cer">certificat everary.cer</a>.',
        "dl_macos": "Fichier .dmg",
        "dl_linux": "Fichier .AppImage",
        "dl_linux_more": f"Nécessite GTK 3 et WebKitGTK 4.1 (paquet <code>libwebkit2gtk-4.1-0</code> sous Debian/Ubuntu). <code>libmpv</code> est inclus. Mise à jour automatique. <a href=\"{DL}/everary-{DASH}-linux.tar.gz\">Archive .tar.gz</a> (conserve le droit d'exécution).",
        "dl_all": f'Toutes les versions sont sur la page <a href="{GH}/releases">des versions publiées</a>.',
        "install": [
            ("Installer sur Android", ["Télécharge le fichier .apk sur ton téléphone ou ta tablette.", "Ouvre-le. Si Android le demande, autorise l'installation d'applications inconnues pour ton navigateur.", "Touche Installer, puis ouvre Everary."]),
            ("Installer sur Windows", ["Le plus simple : télécharge l'installeur .exe, double-clique dessus et choisis si tu veux un raccourci dans le menu Démarrer et/ou sur le bureau. Everary apparaît ensuite dans les applications installées.", "Sans rien installer : télécharge la version portable (.exe), double-clique dessus et l'application s'ouvre.", "Variante .msix : télécharge le fichier .msix et le certificat everary.cer.", "Une seule fois : double-clique sur everary.cer, choisis Installer le certificat, puis Ordinateur local, Placer tous les certificats dans le magasin suivant, Personnes autorisées, et Terminer (droits administrateur requis).", "Double-clique sur le fichier .msix, puis clique sur Installer.", "Ouvre Everary depuis le menu Démarrer. Les mises à jour s'installent ensuite toutes seules."]),
            ("Installer sur macOS", ["Ouvre le fichier .dmg.", "Glisse Everary dans le dossier Applications.", "Au premier lancement, si macOS bloque l'application, fais un clic droit sur Everary puis Ouvrir."]),
            ("Installer sur Linux", ["Le plus simple : télécharge l'archive .tar.gz (elle conserve le droit d'exécution), extrais-la dans un dossier modifiable (par exemple ~/Applications) avec la commande ci-dessous, puis lance le fichier .AppImage.", "Si tu as téléchargé le .AppImage directement, le navigateur retire le droit d'exécution (erreur « Permission non accordée ») : clic droit, Propriétés, Permissions, Autoriser l'exécution, ou utilise la commande chmod ci-dessous.", "Everary s'ajoute tout seul au menu des applications, avec son icône. Les mises à jour s'installent ensuite toutes seules."]),
        ],
        "langs_title": "Disponible en 127 langues",
        "langs_text": "L'application suit la langue de ton appareil. Tu peux la changer à tout moment dans les paramètres.",
        "app_langs": ["Afrikaans", "Albanais", "Allemand", "Amharique", "Anglais", "Arabe", "Arménien", "Assamais", "Aymara", "Azerbaïdjanais", "Bambara", "Basque", "Bengali", "Bichelamar", "Birman", "Bulgare", "Cantonais", "Catalan", "Chichewa", "Chinois simplifié", "Chinois traditionnel (Hong Kong)", "Chinois traditionnel (Taïwan)", "Cingalais", "Coréen", "Créole haïtien", "Croate", "Danois", "Espagnol", "Estonien", "Éwé", "Fidjien", "Finnois", "Français", "Gaélique écossais", "Galicien", "Gallois", "Ganda", "Géorgien", "Goudjarati", "Grec", "Guarani", "Haoussa", "Hébreu", "Héréro", "Hindi", "Hiri motu", "Hongrois", "Igbo", "Indonésien", "Inuktitut", "Irlandais", "Islandais", "Italien", "Japonais", "Javanais", "Kannada", "Kazakh", "Khmer", "Kikongo", "Kikuyu", "Kinyarwanda", "Kirghize", "Kirundi", "Kuanyama", "Lao", "Letton", "Lingala", "Lituanien", "Luba-katanga (kiluba)", "Luxembourgeois", "Macédonien", "Malais", "Malayalam", "Malgache", "Maltais", "Maori", "Marathi", "Mongol", "Ndébélé du Nord", "Ndébélé du Sud", "Néerlandais", "Népalais", "Norvégien (bokmål)", "Odia", "Oromo", "Ouïghour", "Ourdou", "Ouzbek", "Pendjabi", "Persan", "Polonais", "Portugais", "Quechua", "Roumain", "Russe", "Samoan", "Sango", "Serbe", "Shona", "Slovaque", "Slovène", "Somali", "Sotho du Sud", "Suédois", "Swahili", "Swati", "Tadjik", "Tagalog", "Tahitien", "Tamoul", "Tatar", "Tchèque", "Télougou", "Thaï", "Tigrigna", "Tongien", "Tsonga", "Tswana", "Turc", "Turkmène", "Twi", "Ukrainien", "Venda", "Vietnamien", "Xhosa", "Yoruba", "Zoulou"],
        "faq_title": "Questions fréquentes",
        "faq_text": "Les réponses aux questions qu'on nous pose le plus souvent.",
        "faq": [
            ("Everary est-elle gratuite ?", "Oui. Everary est gratuite, sans publicité et sans achat intégré."),
            ("Est-ce une application officielle ?", "Non. Everary est un projet indépendant, sans affiliation avec jw.org ni Watch Tower. Elle donne accès à des ressources déjà publiées sur jw.org, sans les modifier."),
            ("Faut-il une connexion internet ?", "Seulement pour télécharger. Une fois téléchargés, les publications, vidéos et audios se lisent hors ligne. Tes notes et tes rapports sont toujours disponibles."),
            ("Où sont enregistrées mes données ?", "Sur ton appareil. Rien n'est envoyé à un serveur d'Everary. Si tu actives la sauvegarde Google Drive, elle va dans un dossier caché de ton propre Drive."),
            ("Puis-je utiliser Everary sur plusieurs appareils ?", "Oui. Exporte une sauvegarde puis importe-la sur l'autre appareil, ou utilise la synchronisation Google Drive."),
            ("Et sur iPhone ou iPad ?", "Pas encore. Everary fonctionne sur Android, Windows, macOS et Linux."),
            ("Comment mettre à jour l'application ?", "L'application te prévient quand une nouvelle version est disponible. Sur Windows et Linux (AppImage), les mises à jour s'installent toutes seules ; sur Android, installe le nouveau fichier .apk par-dessus l'ancien."),
            ("Windows affiche « le certificat de l'éditeur n'a pas pu être vérifié ».", "Everary n'est pas signée par une autorité payante. Télécharge le fichier everary.cer de la même page, double-clique dessus, choisis Installer le certificat, Ordinateur local, Personnes autorisées (droits administrateur requis), puis relance l'installation du .msix. Cette étape n'est à faire qu'une fois."),
            ("Sous Linux, « Permission non accordée » au lancement de l'AppImage.", "Le navigateur retire le droit d'exécution des fichiers téléchargés. Télécharge plutôt l'archive .tar.gz (elle le conserve), ou fais un clic droit sur le fichier, Propriétés, Permissions, Autoriser l'exécution, ou lance chmod +x sur le fichier."),
            ("Android refuse d'installer le fichier .apk.", "Autorise l'installation d'applications inconnues pour ton navigateur ou ton gestionnaire de fichiers, dans les paramètres d'Android, puis recommence."),
            ("Comment signaler un bug ou proposer une idée ?", "Utilise la page Suggestions dans l'application, ou ouvre un ticket sur GitHub en indiquant ton appareil, ta version d'Everary et les étapes pour reproduire le problème."),
        ],
        "data_title": "Tes données restent chez toi",
        "data_text": "Tes notes, surlignages, rapports et contacts sont enregistrés sur ton appareil. Pas de publicité, pas de pistage, pas de statistiques. La sauvegarde Google Drive est facultative : elle utilise un dossier caché réservé à Everary, dans ton propre Drive.",
        "data_link": "Lire les règles de confidentialité",
        "help_title": "Une idée ou un problème ?",
        "help_text": "Utilise la page Suggestions dans l'application, ou ouvre un ticket sur GitHub. Indique ton appareil, ton système, la version d'Everary et les étapes pour reproduire le problème.",
        "help_link": "Signaler un problème sur GitHub",
        "footer_rights": "© 2026 Everary. Tous droits réservés. Fait par Noam avec Flutter.",
        "footer_note": "Everary est un projet indépendant et non officiel. Les contenus affichés proviennent de jw.org et restent la propriété de leurs détenteurs.",
        "footer_links": {"privacy": "Confidentialité", "versions": "Versions", "github": "GitHub", "issues": "Signaler un problème", "home": "Accueil"},
        "privacy_title": "Règles de confidentialité",
    },
    "en": {
        "name": "English",
        "html_lang": "en",
        "shots_themes": ["light"],  # captures anglaises en thème clair uniquement
        "title": "Everary · Bible study app for Android and PC",
        "description": "Everary brings the Bible, publications, media, notes and ministry together in one app, on Android, Windows, macOS and Linux. Free and unofficial.",
        "og_description": "The Bible, publications, notes and ministry in one app.",
        "nav": {"features": "Features", "shots": "Screenshots", "news": "What's new", "faq": "FAQ", "privacy": "Privacy", "download": "Download"},
        "theme": {"label": "Change theme", "light": "Light theme", "dark": "Dark theme"},
        "lang_label": "Language",
        "logo_alt": "Everary logo: a golden open book and pencil",
        "hero_title": "Your spiritual life, in one app.",
        "hero_text": "The Bible, publications, videos, your notes and your ministry, all in one place. On your phone, your tablet and your computer.",
        "hero_cta": f"Download Everary {VERSION[:3]}",
        "hero_cta2": "See the features",
        "hero_web": "Open in the browser",
        "hero_note": "Free, no ads. Android, Windows, macOS and Linux.",
        "disclaimer": "<strong>Unofficial app.</strong> Everary is an independent project, not affiliated with or endorsed by the Watch Tower Bible and Tract Society of Pennsylvania or jw.org. Publications, videos, audio recordings and images remain the property of their owners and come from jw.org. Everary does not create or change any spiritual content: it makes the resources already available easier to reach.",
        "features_title": "Everything you need, in one place",
        "features_text": "For personal study, meetings, the ministry and organizing your theocratic routine.",
        "features": [
            ("Reading and study", [
                "<b>Bible</b> in many translations: chapters, footnotes, cross-references, study notes, research guide and comparison of a verse across versions.",
                "<b>Publications</b> (JWPUB): download, import, menus and search within the publication.",
                "<b>Daily text</b>, articles and what's new on jw.org.",
                "<b>Information windows</b>: verses, excerpts and notes open in tabbed windows, without leaving your page.",
                "Highlighting, underlining, text size, image or text mode.",
                "Stylus (S Pen…): highlight just like on paper.",
            ]),
            ("Library", [
                "Publications, videos and audio sorted by category.",
                "Choose the language of each publication or media item.",
                "Offline downloads and one-tap updates.",
                "Import your own <b>PDF</b> files and file them like publications.",
            ]),
            ("Search", [
                "One bar to search everything, with tabs: All, Bible, Publications, Verses, Videos, Audio, Images, Notes.",
                "Dictionary, Wikipedia and Watchtower Online Library.",
                "Sort by relevance or by date.",
            ]),
            ("Notes and personal study", [
                "<b>Notes</b> organized in categories, synced live across all windows.",
                "Input fields in study documents.",
                "Audio and video <b>playlists</b>, with trimming for each item.",
                "<b>Backup</b>: export, import, transfer to another device and sync with Google Drive.",
            ]),
            ("Audio, video and images", [
                "Audio player with synced lyrics, background playback and lock screen controls.",
                "Video player with subtitles, quality choice, speed and floating window.",
                "<b>Google Cast</b> to watch videos on your TV.",
                "<b>Second screen</b> on PC: images, videos and verses shown on another display.",
            ]),
            ("Ministry and congregation", [
                "Status (publisher, pioneer…), hour goals and <b>monthly report</b>.",
                "<b>Bible studies</b> and <b>return visits</b>.",
                "Territories, letters and QR codes.",
                "People, contacts and local congregation details.",
                "Meeting assignments and stopwatch.",
            ]),
            ("And more", [
                "Interface in <b>127 languages</b>, light or dark theme.",
                "jw.org links open directly in the app.",
                "Reminders for the daily text, Bible reading and your report.",
                "Built-in suggestions page to share an idea or report a bug.",
            ]),
        ],
        "shots_title": "Screenshots",
        "shots_text": "Scroll to see each page.",
        "shots_label": "App screenshots",
        "shots": {"home": "Home", "bible": "Bible", "publications": "Publications", "videos": "Videos", "audios": "Audio", "meetings": "Meetings", "conventions": "Conventions", "predication": "Ministry", "personal": "Personal", "search": "Search"},
        "platforms_title": "On your phone, your tablet and your computer",
        "platforms_text": "The interface adapts automatically to your screen size.",
        "platforms": [
            ("Phone", "Android", "Bottom bar navigation, one-handed reading and floating audio controls."),
            ("Tablet", "Android", "Wider layout, more content on screen, in portrait and landscape."),
            ("Computer", "Windows, macOS, Linux", "Sidebar, drag-and-drop files, keyboard shortcuts and second screen."),
        ],
        "platforms_note": "iPhone and iPad are not supported yet.",
        "news_title": "New in version 2.0",
        "news_text": "JW Life becomes Everary and comes to the computer.",
        "news": [
            ("PC version", "Windows, macOS and Linux, with a resizable window, a sidebar and drag-and-drop of .jwpub, .jwlibrary and .jwlplaylist files."),
            ("Second screen", "Show images, videos and verses on another display, with the year text in the background."),
            ("Information windows", "Open several tabbed windows for verses, excerpts and notes, and choose their size."),
            ("New audio and video player", "Speed, loop, shuffle, floating video window, Google Cast and synced lyrics."),
            ("Live notes", "A note edited in one window updates everywhere, with a dashboard of the page's notes."),
            ("Redesigned search", "Results by section, sort by date or relevance, and a Dictionary tab."),
        ],
        "news_link": "Read the full release history (in French)",
        "dl_title": "Download Everary",
        "dl_text": f"Version {VERSION}. The app tells you when a new version is available.",
        "dl_badge": "For your device",
        "dl_button": "Download",
        "dl_android": "Phone and tablet. .apk file",
        "dl_android_more": f'Older device: <a href="{DL}/everary-{DASH}-armeabi-v7a.apk">32-bit version</a>. Emulator: <a href="{DL}/everary-{DASH}-x86_64.apk">x86_64</a>.',
        "dl_windows": "Windows 10 and 11. .exe installer",
        "dl_windows_more": f'No install: <a href="{DL}/everary-{DASH}-windows-portable.exe">portable version (.exe)</a> or <a href="{DL}/everary-{DASH}-windows-portable.zip">.zip</a>. Store-style package: <a href="{DL}/everary-{DASH}.msix">.msix</a> with the <a href="{DL}/everary.cer">everary.cer certificate</a>.',
        "dl_macos": ".dmg file",
        "dl_linux": ".AppImage file",
        "dl_linux_more": f"Requires GTK 3 and WebKitGTK 4.1 (<code>libwebkit2gtk-4.1-0</code> package on Debian/Ubuntu). <code>libmpv</code> is bundled. Updates itself. <a href=\"{DL}/everary-{DASH}-linux.tar.gz\">.tar.gz archive</a> (keeps the executable permission).",
        "dl_all": f'All versions are on the <a href="{GH}/releases">releases page</a>.',
        "install": [
            ("Install on Android", ["Download the .apk file to your phone or tablet.", "Open it. If Android asks, allow your browser to install unknown apps.", "Tap Install, then open Everary."]),
            ("Install on Windows", ["Easiest: download the .exe installer, double-click it and choose whether you want a Start menu and/or desktop shortcut. Everary then shows up in installed apps.", "Without installing anything: download the portable version (.exe), double-click it and the app opens.", ".msix alternative: download the .msix file and the everary.cer certificate.", "One time only: double-click everary.cer, choose Install Certificate, then Local Machine, Place all certificates in the following store, Trusted People, and Finish (administrator rights needed).", "Double-click the .msix file, then click Install.", "Open Everary from the Start menu. Updates then install by themselves."]),
            ("Install on macOS", ["Open the .dmg file.", "Drag Everary into the Applications folder.", "On first launch, if macOS blocks the app, right-click Everary and choose Open."]),
            ("Install on Linux", ["Easiest: download the .tar.gz archive (it keeps the executable permission), extract it in a writable folder (for example ~/Applications) with the command below, then run the .AppImage file.", "If you downloaded the .AppImage directly, the browser removes the executable permission (\"Permission denied\" error): right-click, Properties, Permissions, Allow executing, or use the chmod command below.", "Everary adds itself to the applications menu, with its icon. Updates then install by themselves."]),
        ],
        "langs_title": "Available in 127 languages",
        "langs_text": "The app follows your device language. You can change it anytime in the settings.",
        "app_langs": ["Afrikaans", "Albanian", "Amharic", "Arabic", "Armenian", "Assamese", "Aymara", "Azerbaijani", "Bambara", "Basque", "Bengali", "Bislama", "Bulgarian", "Burmese", "Cantonese", "Catalan", "Chichewa", "Chinese (Simplified)", "Chinese (Traditional, Hong Kong)", "Chinese (Traditional, Taiwan)", "Croatian", "Czech", "Danish", "Dutch", "English", "Estonian", "Ewe", "Fijian", "Finnish", "French", "Galician", "Ganda", "Georgian", "German", "Greek", "Guarani", "Gujarati", "Haitian Creole", "Hausa", "Hebrew", "Herero", "Hindi", "Hiri Motu", "Hungarian", "Icelandic", "Igbo", "Indonesian", "Inuktitut", "Irish", "Italian", "Japanese", "Javanese", "Kannada", "Kazakh", "Khmer", "Kikuyu", "Kinyarwanda", "Kirundi", "Kongo", "Korean", "Kuanyama", "Kyrgyz", "Lao", "Latvian", "Lingala", "Lithuanian", "Luba-Katanga", "Luxembourgish", "Macedonian", "Malagasy", "Malay", "Malayalam", "Maltese", "Maori", "Marathi", "Mongolian", "Nepali", "North Ndebele", "Norwegian (Bokmål)", "Odia", "Oromo", "Persian", "Polish", "Portuguese", "Punjabi", "Quechua", "Romanian", "Russian", "Samoan", "Sango", "Scottish Gaelic", "Serbian", "Shona", "Sinhala", "Slovak", "Slovenian", "Somali", "South Ndebele", "Southern Sotho", "Spanish", "Swahili", "Swati", "Swedish", "Tagalog", "Tahitian", "Tajik", "Tamil", "Tatar", "Telugu", "Thai", "Tigrinya", "Tongan", "Tsonga", "Tswana", "Turkish", "Turkmen", "Twi", "Ukrainian", "Urdu", "Uyghur", "Uzbek", "Venda", "Vietnamese", "Welsh", "Xhosa", "Yoruba", "Zulu"],
        "faq_title": "Frequently asked questions",
        "faq_text": "Answers to the questions we get most often.",
        "faq": [
            ("Is Everary free?", "Yes. Everary is free, with no ads and no in-app purchases."),
            ("Is it an official app?", "No. Everary is an independent project, not affiliated with jw.org or Watch Tower. It gives access to resources already published on jw.org, without changing them."),
            ("Do I need an internet connection?", "Only to download. Once downloaded, publications, videos and audio work offline. Your notes and reports are always available."),
            ("Where is my data stored?", "On your device. Nothing is sent to an Everary server. If you turn on Google Drive backup, it goes to a hidden folder in your own Drive."),
            ("Can I use Everary on several devices?", "Yes. Export a backup and import it on the other device, or use Google Drive sync."),
            ("What about iPhone or iPad?", "Not yet. Everary runs on Android, Windows, macOS and Linux."),
            ("How do I update the app?", "The app tells you when a new version is available. On Windows and Linux (AppImage), updates install by themselves; on Android, install the new .apk file over the old one."),
            ("Windows says \"the publisher certificate could not be verified\".", "Everary is not signed by a paid authority. Download the everary.cer file from the same page, double-click it, choose Install Certificate, Local Machine, Trusted People (administrator rights needed), then run the .msix installation again. You only do this once."),
            ("On Linux, \"Permission denied\" when starting the AppImage.", "The browser removes the executable permission of downloaded files. Download the .tar.gz archive instead (it keeps it), or right-click the file, Properties, Permissions, Allow executing, or run chmod +x on the file."),
            ("Android refuses to install the .apk file.", "In Android settings, allow your browser or file manager to install unknown apps, then try again."),
            ("How do I report a bug or suggest an idea?", "Use the Suggestions page in the app, or open an issue on GitHub with your device, your Everary version and the steps to reproduce the problem."),
        ],
        "data_title": "Your data stays with you",
        "data_text": "Your notes, highlights, reports and contacts are stored on your device. No ads, no tracking, no analytics. Google Drive backup is optional: it uses a hidden folder reserved for Everary, in your own Drive.",
        "data_link": "Read the privacy policy",
        "help_title": "An idea or a problem?",
        "help_text": "Use the Suggestions page in the app, or open an issue on GitHub. Mention your device, your system, your Everary version and the steps to reproduce the problem.",
        "help_link": "Report a problem on GitHub",
        "footer_rights": "© 2026 Everary. All rights reserved. Made by Noam with Flutter.",
        "footer_note": "Everary is an independent, unofficial project. The content shown comes from jw.org and remains the property of its owners.",
        "footer_links": {"privacy": "Privacy", "versions": "Releases", "github": "GitHub", "issues": "Report a problem", "home": "Home"},
        "privacy_title": "Privacy policy",
    },
}

FONTS = ('<link rel="preconnect" href="https://fonts.googleapis.com">\n'
         '  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>\n'
         '  <link href="https://fonts.googleapis.com/css2?family=Jost:wght@300;400;500&family=Literata:opsz,wght@7..72,400;7..72,600&display=swap" rel="stylesheet">')

# Appliqué avant l'affichage : pas de flash du mauvais thème
THEME_BOOT = ("<script>(function(){var t=null;try{t=localStorage.getItem('everary-theme')}catch(e){}"
              "if(t!=='light'&&t!=='dark'){t=matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light'}"
              "document.documentElement.dataset.theme=t})();</script>")

SUN_MOON = ('<svg class="icone-soleil" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="4.5"/>'
            '<path d="M12 1.5v3M12 19.5v3M1.5 12h3M19.5 12h3M4.6 4.6l2.1 2.1M17.3 17.3l2.1 2.1M4.6 19.4l2.1-2.1M17.3 6.7l2.1-2.1"/></svg>'
            '<svg class="icone-lune" viewBox="0 0 24 24" aria-hidden="true"><path d="M20.5 14.5A8.5 8.5 0 0 1 9.5 3.5a8.5 8.5 0 1 0 11 11z"/></svg>')


def head(t, code, page_title, description, path):
    alts = "\n  ".join(f'<link rel="alternate" hreflang="{c}" href="{SITE}/{c}/{path}">' for c in LANGS)
    return f"""<!doctype html>
<html lang="{t['html_lang']}">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{page_title}</title>
  <meta name="description" content="{description}">
  <meta property="og:title" content="Everary">
  <meta property="og:description" content="{t['og_description']}">
  <meta property="og:image" content="{SITE}/assets/icon.png">
  <meta property="og:url" content="{SITE}/{code}/{path}">
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="Everary">
  <meta name="twitter:card" content="summary">
  <meta name="twitter:title" content="Everary">
  <meta name="twitter:description" content="{t['og_description']}">
  <meta name="twitter:image" content="{SITE}/assets/icon.png">
  <meta name="color-scheme" content="light dark">
  <meta name="theme-color" content="#161c30">
  <link rel="canonical" href="{SITE}/{code}/{path}">
  {alts}
  <link rel="alternate" hreflang="x-default" href="{SITE}/">
  <link rel="icon" href="../assets/icon.png">
  <link rel="apple-touch-icon" href="../assets/icon.png">
  <link rel="manifest" href="../assets/site.webmanifest">
  {FONTS}
  <link rel="stylesheet" href="../assets/site.css">
  {THEME_BOOT}
</head>"""


CUR = ' aria-current="true"'


def header(t, code, path, home):
    pre = "" if home else "index.html"
    langs = "".join(
        f'<a href="../{c}/{path}" hreflang="{c}" lang="{c}"{CUR if c == code else ""}>{c.upper()}</a>'
        for c in LANGS)
    n = t["nav"]
    return f"""<header class="entete">
  <div class="conteneur">
    <a class="marque" href="{"#" if home else "index.html"}"><img src="../assets/logo-gold.png" alt="">Everary</a>
    <nav class="nav" aria-label="Sections">
      <a href="{pre}#fonctionnalites">{n['features']}</a>
      <a href="{pre}#captures">{n['shots']}</a>
      <a href="{pre}#nouveautes">{n['news']}</a>
      <a href="{pre}#faq">{n['faq']}</a>
      <a href="{"#confidentialite" if home else "privacy.html"}">{n['privacy']}</a>
    </nav>
    <div class="outils">
      <div class="langues-choix" role="group" aria-label="{t['lang_label']}">{langs}</div>
      <button type="button" class="theme-bouton" aria-label="{t['theme']['label']}" title="{t['theme']['label']}"
        data-label-light="{t['theme']['light']}" data-label-dark="{t['theme']['dark']}">{SUN_MOON}</button>
      <a class="bouton bouton-or" href="{pre}#telecharger">{n['download']}</a>
    </div>
  </div>
</header>"""


def footer(t, home):
    f = t["footer_links"]
    first = f'<a href="privacy.html">{f["privacy"]}</a>' if home else f'<a href="index.html">{f["home"]}</a>'
    return f"""<footer class="pied">
  <div class="conteneur">
    <div>
      <p>{t['footer_rights']}</p>
      <p>{t['footer_note']}</p>
    </div>
    <nav aria-label="Liens">
      {first}
      <a href="{GH}/blob/main/CHANGELOG.md">{f['versions']}</a>
      <a href="{GH}">{f['github']}</a>
      <a href="{GH}/issues">{f['issues']}</a>
    </nav>
  </div>
</footer>
<script src="../assets/site.js"></script>
</body>
</html>
"""


def home_page(code, t):
    feats = "\n".join(
        f"""        <div class="chapitre">
          <h3><span class="trait"></span>{title}</h3>
          <ul>
{chr(10).join(f'            <li>{i}</li>' for i in items)}
          </ul>
        </div>""" for title, items in t["features"])
    themes = t["shots_themes"]
    hero_theme = "dark" if "dark" in themes else themes[0]
    shots = "\n".join(
        f'        <figure><img src="../assets/shots/{code}/light/{s}.jpg" data-nom="{s}" alt="{t["shots"][s]}" loading="lazy" width="540" height="1200"><figcaption>{t["shots"][s]}</figcaption></figure>'
        for s in SHOTS)
    plats = "\n".join(
        f"""        <div class="plateforme">
          <h3>{a}</h3>
          <p class="systemes">{b}</p>
          <p>{c}</p>
        </div>""" for a, b, c in t["platforms"])
    news = "\n".join(f"""        <div>
          <h3>{a}</h3>
          <p>{b}</p>
        </div>""" for a, b in t["news"])

    mac = os.environ.get("MACOS_REPLI") or VERSION

    def card(os_, name, desc, file_, more="", base=DL):
        return f"""        <div class="carte-os" data-os="{os_}">
          <span class="badge">{t['dl_badge']}</span>
          <h3>{name}</h3>
          <p class="fichier">{desc}</p>
          <a class="bouton bouton-sombre" href="{base}/{file_}">{t['dl_button']}</a>{f'{chr(10)}          <p class="autres">{more}</p>' if more else ''}
        </div>"""
    cards = "\n".join([
        card("android", "Android", t["dl_android"], f"everary-{DASH}-arm64-v8a.apk", t["dl_android_more"]),
        card("windows", "Windows", t["dl_windows"], f"everary-{DASH}-windows-setup.exe", t["dl_windows_more"]),
        card("macos", "macOS", t["dl_macos"], f"everary-{mac.replace('.', '-')}.dmg",
             base=f"https://github.com/nodemse/everary/releases/download/v{mac}"),
        card("linux", "Linux", t["dl_linux"], f"everary-{DASH}.AppImage", t["dl_linux_more"]),
    ])
    inst = []
    for i, (title, steps) in enumerate(t["install"]):
        lis = "\n".join(f"            <li>{s}</li>" for s in steps)
        extra = f'\n          <code class="bloc-code">tar xzf everary-{DASH}-linux.tar.gz\n./everary-{DASH}.AppImage\n\nchmod +x everary-{DASH}.AppImage</code>' if i == 3 else ""
        inst.append(f"""        <div>
          <h3>{title}</h3>
          <ol>
{lis}
          </ol>{extra}
        </div>""")
    langs = "".join(f"<li>{l}</li>" for l in t["app_langs"])
    faq = "\n".join(f"        <details><summary>{q}</summary><p>{a}</p></details>" for q, a in t["faq"])

    ld = json.dumps({"@context": "https://schema.org", "@type": "SoftwareApplication", "name": "Everary",
                     "applicationCategory": "EducationalApplication", "operatingSystem": "Android, Windows, macOS, Linux",
                     "softwareVersion": VERSION, "description": t["description"], "inLanguage": code,
                     "image": f"{SITE}/assets/icon.png", "url": f"{SITE}/{code}/",
                     "offers": {"@type": "Offer", "price": "0", "priceCurrency": "EUR"}}, ensure_ascii=False)
    return f"""{head(t, code, t['title'], t['description'], '').replace('</head>', f'  <script type="application/ld+json">{ld}</script>' + chr(10) + '</head>')}
<body>

{header(t, code, '', True)}

<main>

  <section class="heros">
    <div class="conteneur">
      <div>
        <img class="heros-logo" src="../assets/logo-gold.png" alt="{t['logo_alt']}" width="640" height="434">
        <h1>{t['hero_title']}</h1>
        <p>{t['hero_text']}</p>
        <div class="heros-actions">
          <a class="bouton bouton-or" href="#telecharger">{t['hero_cta']}</a>
          <a class="bouton bouton-ligne" href="../app/">{t['hero_web']}</a>
          <a class="bouton bouton-ligne" href="#fonctionnalites">{t['hero_cta2']}</a>
        </div>
        <p class="heros-note">{t['hero_note']}</p>
      </div>
      <div class="telephones" aria-hidden="true" data-dossier="../assets/shots/{code}" data-themes="{' '.join(themes)}">
        <img src="../assets/shots/{code}/{hero_theme}/bible.jpg" data-nom="bible" alt="">
        <img src="../assets/shots/{code}/{hero_theme}/home.jpg" data-nom="home" alt="">
        <img src="../assets/shots/{code}/{hero_theme}/publications.jpg" data-nom="publications" alt="">
      </div>
    </div>
  </section>

  <div class="avertissement">
    <div class="conteneur">
      <p>{t['disclaimer']}</p>
    </div>
  </div>

  <section class="section" id="fonctionnalites">
    <div class="conteneur">
      <div class="section-intro">
        <h2>{t['features_title']}</h2>
        <p>{t['features_text']}</p>
      </div>
      <div class="sommaire">
{feats}
      </div>
    </div>
  </section>

  <section class="section galerie-section" id="captures">
    <div class="conteneur">
      <div class="section-intro">
        <h2>{t['shots_title']}</h2>
        <p>{t['shots_text']}</p>
      </div>
      <div class="galerie" tabindex="0" aria-label="{t['shots_label']}" data-dossier="../assets/shots/{code}" data-themes="{' '.join(themes)}">
{shots}
      </div>
    </div>
  </section>

  <section class="section">
    <div class="conteneur">
      <div class="section-intro">
        <h2>{t['platforms_title']}</h2>
        <p>{t['platforms_text']}</p>
      </div>
      <div class="plateformes">
{plats}
      </div>
      <p class="remarque">{t['platforms_note']}</p>
    </div>
  </section>

  <section class="section nouveautes" id="nouveautes">
    <div class="conteneur">
      <div class="section-intro">
        <h2>{t['news_title']}</h2>
        <p>{t['news_text']}</p>
      </div>
      <div class="nouveautes-liste">
{news}
      </div>
      <p class="remarque"><a class="lien-or" href="{GH}/blob/main/CHANGELOG.md">{t['news_link']}</a></p>
    </div>
  </section>

  <section class="section" id="telecharger">
    <div class="conteneur">
      <div class="section-intro">
        <h2>{t['dl_title']}</h2>
        <p>{t['dl_text']}</p>
      </div>
      <div class="telechargements">
{cards}
      </div>
      <p class="version-info">{t['dl_all']}</p>
      <div class="installation">
{chr(10).join(inst)}
      </div>
    </div>
  </section>

  <section class="section" id="faq">
    <div class="conteneur">
      <div class="section-intro">
        <h2>{t['faq_title']}</h2>
        <p>{t['faq_text']}</p>
      </div>
      <div class="faq">
{faq}
      </div>
    </div>
  </section>

  <section class="section section-suite">
    <div class="conteneur">
      <div class="section-intro">
        <h2>{t['langs_title']}</h2>
        <p>{t['langs_text']}</p>
      </div>
      <ul class="langues">{langs}</ul>
    </div>
  </section>

  <section class="section section-suite" id="confidentialite">
    <div class="conteneur duo">
      <div>
        <h2>{t['data_title']}</h2>
        <p>{t['data_text']}</p>
        <p><a href="privacy.html">{t['data_link']}</a></p>
      </div>
      <div>
        <h2>{t['help_title']}</h2>
        <p>{t['help_text']}</p>
        <p><a href="{GH}/issues">{t['help_link']}</a></p>
      </div>
    </div>
  </section>

</main>

{footer(t, True)}"""


def privacy_page(code, t):
    body = (SRC / f"privacy_{code}.html").read_text(encoding="utf-8")
    return f"""{head(t, code, f"{t['privacy_title']} · Everary", t['description'], 'privacy.html')}
<body>

{header(t, code, 'privacy.html', False)}

<main class="page-texte">
  <article class="conteneur">
{body}
  </article>
</main>

{footer(t, False)}"""


ROOT_REDIRECT = f"""<!doctype html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Everary</title>
  <meta name="description" content="{LANGS['fr']['description']}">
  <link rel="canonical" href="{SITE}/">
  {"".join(f'<link rel="alternate" hreflang="{c}" href="{SITE}/{c}/">' for c in LANGS)}
  <link rel="icon" href="assets/icon.png">
  <script>
    (function () {{
      var dispo = {list(LANGS)!r};
      var langues = navigator.languages || [navigator.language || 'fr'];
      var choix = 'en';
      for (var i = 0; i < langues.length; i++) {{
        var c = String(langues[i]).slice(0, 2).toLowerCase();
        if (dispo.indexOf(c) !== -1) {{ choix = c; break; }}
      }}
      location.replace(choix + '/' + location.hash);
    }})();
  </script>
</head>
<body style="font-family:system-ui,sans-serif;background:#161c30;color:#e7cf92;text-align:center;padding:4rem 1rem">
  <p>{"".join(f'<a style="color:inherit;margin:0 1rem" href="{c}/">{LANGS[c]["name"]}</a>' for c in LANGS)}</p>
  <p style="font-size:.9rem">{" · ".join(f'<a style="color:inherit" href="{c}/privacy.html">{LANGS[c]["privacy_title"]}</a>' for c in LANGS)}</p>
</body>
</html>
"""


def main():
    for code, t in LANGS.items():
        out = DOCS / code
        out.mkdir(exist_ok=True)
        (out / "index.html").write_text(home_page(code, t), encoding="utf-8", newline="\n")
        (out / "privacy.html").write_text(privacy_page(code, t), encoding="utf-8", newline="\n")
    (DOCS / "index.html").write_text(ROOT_REDIRECT, encoding="utf-8", newline="\n")
    # Ancienne adresse donnée à Google : la page française de confidentialité y reste servie
    (DOCS / "privacy.html").write_text(
        privacy_page("fr", LANGS["fr"]).replace('href="../', 'href="').replace('src="../', 'src="')
        .replace('href="index.html"', 'href="fr/"').replace('href="privacy.html"', 'href="fr/privacy.html"'),
        encoding="utf-8", newline="\n")
    # Page 404 (GitHub Pages) : chemins absolus, car servie à n'importe quelle profondeur
    (DOCS / "404.html").write_text(f"""<!doctype html>
<html lang="fr">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>404 · Everary</title>
  <meta name="robots" content="noindex">
  <link rel="icon" href="{SITE}/assets/icon.png">
  <link rel="stylesheet" href="{SITE}/assets/site.css">
  {THEME_BOOT}
</head>
<body>
<main class="page-texte"><article class="conteneur" style="text-align:center">
  <img src="{SITE}/assets/logo-gold.png" alt="" width="160" style="margin:0 auto 1.5rem">
  <h1>404</h1>
  <p>Cette page n'existe pas. · This page does not exist.</p>
  <p>{" · ".join(f'<a href="{SITE}/{c}/">{LANGS[c]["name"]}</a>' for c in LANGS)}</p>
</article></main>
</body>
</html>
""", encoding="utf-8", newline="\n")
    urls = [f"{SITE}/{c}/{pg}" for c in LANGS for pg in ("", "privacy.html")]
    alt = lambda pg: "".join(f'<xhtml:link rel="alternate" hreflang="{c}" href="{SITE}/{c}/{pg}"/>' for c in LANGS)
    (DOCS / "sitemap.xml").write_text(
        '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n'
        + "".join(f"  <url><loc>{SITE}/{c}/{pg}</loc>{alt(pg)}</url>\n" for c in LANGS for pg in ("", "privacy.html"))
        + "</urlset>\n", encoding="utf-8", newline="\n")
    (DOCS / "robots.txt").write_text(f"User-agent: *\nAllow: /\nSitemap: {SITE}/sitemap.xml\n", encoding="utf-8", newline="\n")
    (DOCS / "assets" / "site.webmanifest").write_text(json.dumps({
        "name": "Everary", "short_name": "Everary", "start_url": "../", "display": "browser",
        "background_color": "#161c30", "theme_color": "#161c30",
        "icons": [{"src": "icon.png", "sizes": "512x512", "type": "image/png"}]}, indent=2), encoding="utf-8", newline="\n")
    print("Site généré :", ", ".join(LANGS))


if __name__ == "__main__":
    main()
