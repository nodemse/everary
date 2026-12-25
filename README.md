<p align="center">
  <img src="https://github.com/nodemse/everary/blob/main/assets/icons/full_everary.png?raw=true" alt="Everary Logo" width="150">
</p>

<h1 align="center">Everary</h1>

<p align="center">
  <b>🇫🇷 Français</b> &nbsp;|&nbsp; <a href="README.en.md">🇺🇸 English</a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white" alt="Flutter">
  <img src="https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white" alt="Dart">
  <img src="https://img.shields.io/badge/Plateformes-Android%20%7C%20Windows%20%7C%20macOS%20%7C%20Linux-3DDC84" alt="Plateformes">
  <img src="https://img.shields.io/github/v/release/nodemse/everary?label=version" alt="Dernière version">
  <img src="https://img.shields.io/badge/Langues-127-blue" alt="127 langues">
  <img src="https://img.shields.io/badge/Th%C3%A8me-clair%20%2F%20sombre-444" alt="Thème clair / sombre">
</p>

Everary est une application développée avec Flutter pour enrichir la vie spirituelle d'un Témoin de Jéhovah.
Elle propose une expérience moderne avec une interface fluide, une navigation intuitive et des outils pratiques conçus pour accompagner l'étude personnelle, les réunions, la prédication et l'organisation du quotidien théocratique.

> ⚠️ **Application non officielle.** Everary est un projet indépendant, sans affiliation ni approbation de Watch Tower Bible and Tract Society of Pennsylvania ou de jw.org.
>
> Les publications, vidéos, enregistrements audio, images et autres contenus utilisés demeurent la propriété de leurs détenteurs respectifs et proviennent de jw.org.
>
> Everary ne produit, ne modifie et ne remplace aucun contenu spirituel. L'application a pour seul objectif de faciliter l'accès et l'organisation des ressources déjà mises à disposition sur jw.org.

---

## 📑 Sommaire

- [Présentation](#-présentation)
- [Captures d'écran](#-captures-décran)
- [Fonctionnalités](#-fonctionnalités)
- [Plateformes : téléphone, tablette et PC](#-plateformes--téléphone-tablette-et-pc)
- [Installation](#-installation)
- [Lancer le projet (développeurs)](#-lancer-le-projet-développeurs)
- [Architecture du projet](#-architecture-du-projet)
- [Technologies](#-technologies)
- [Langues](#-langues)
- [Contribuer](#-contribuer)
- [Signaler un bug / proposer une idée](#-signaler-un-bug--proposer-une-idée)
- [Licence](#-licence)

---

## ✨ Présentation

**Everary** est une application conçue pour accompagner les Témoins de Jéhovah dans leur vie spirituelle au quotidien.

Elle vise à :

- Simplifier l'accès aux ressources et outils utiles,
- Enrichir l'expérience d'étude grâce à des fonctionnalités complémentaires,
- Offrir une interface moderne, rapide et agréable à utiliser,
- Réunir dans une seule application tout le nécessaire pour l'organisation théocratique,
- Proposer une expérience personnalisable adaptée aux besoins de chaque utilisateur.

---

## 📸 Captures d'écran

## ☀️ Captures d'écran - Thème Clair

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/fr/light/home.jpg" width="180"><br><sub>Accueil</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/bible.jpg" width="180"><br><sub>Bible</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/publications.jpg" width="180"><br><sub>Publications</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/videos.jpg" width="180"><br><sub>Vidéos</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/audios.jpg" width="180"><br><sub>Audios</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/fr/light/meetings.jpg" width="180"><br><sub>Réunions</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/conventions.jpg" width="180"><br><sub>Conventions</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/predication.jpg" width="180"><br><sub>Prédication</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/personal.jpg" width="180"><br><sub>Personnel</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/search.jpg" width="180"><br><sub>Recherche</sub></td>
  </tr>
</table>

<br>

## 🌙 Captures d'écran - Thème Sombre

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/fr/dark/home.jpg" width="180"><br><sub>Accueil</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/bible.jpg" width="180"><br><sub>Bible</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/publications.jpg" width="180"><br><sub>Publications</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/videos.jpg" width="180"><br><sub>Vidéos</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/audios.jpg" width="180"><br><sub>Audios</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/fr/dark/meetings.jpg" width="180"><br><sub>Réunions</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/conventions.jpg" width="180"><br><sub>Conventions</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/predication.jpg" width="180"><br><sub>Prédication</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/personal.jpg" width="180"><br><sub>Personnel</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/search.jpg" width="180"><br><sub>Recherche</sub></td>
  </tr>
</table>

---

## 🚀 Fonctionnalités

### 📖 Lecture et étude
- **Bible** (traductions disponibles dans beaucoup de langues) : lecture par chapitre, notes de bas de page, références, commentaires, guide de recherche, comparateur de versions d'un verset.
- **Publications** (fichiers JWPUB) : téléchargement, import manuel, navigation par menus, recherche dans la publication. Les publications non téléchargées peuvent être ouvertes directement sur **WOL** ou **jw.org**.
- **Texte du jour** et sélection d'**articles**, avec les nouveautés de jw.org.
- **Boîte à outils d'enseignement**, éléments **Favoris**, **Fréquemment utilisés** et **Nouveautés** sur la page d'accueil.
- Taille du texte, thème clair / sombre, surlignage (y compris dans les fenêtres) et recherche dans la page.
- **Onglets sur les versets** (texte, notes d'étude, médias, guide de recherche, références).
- **Plans de lecture**, **mémorisation**, **collections d'étude**, **images de versets**, **préparation des réunions**, **lecture vocale** et **statistiques d'étude**.

### 📚 Bibliothèque
- Publications, vidéos et audios classés par catégories.
- **Import de PDF** : importe n'importe quel PDF et range-le dans la catégorie de ton choix avec détection automatique du titre et de l'année.
- **Téléchargements** et **Mises à jour**.
- Choix de la langue d'une publication ou d'un média.
- Recherche dans toute la bibliothèque.

### 🔎 Recherche
Une recherche unifiée avec des onglets dédiés : Tout, Bible, Publications, Versets, Vidéos, Audios, Images, Notes, Champs de saisie, Dictionnaire, Wikipédia, Dictionnaire et Watchtower Online Library.

### 📝 Notes et étude personnelle
- **Notes en texte enrichi** : gras, italique, listes, insertion d'**images** et barre d'outils de formatage. Associées à des **Catégories** et aux champs de saisie dans les documents.
- **Playlists** audio/vidéo avec découpage et lecteur dédié.
- **Sauvegarde / transfert** de tes données personnelles (export, import, synchronisation avec Google Drive).

### 🎬 Audio, Vidéo et Image
- Lecteur **audio** avec paroles, lecture en arrière-plan et contrôles sur l'écran de verrouillage.
- Lecteur **vidéo** avec **sous-titres**, plein écran et téléchargement hors ligne.
- Mode **écran secondaire** pour afficher du contenu sur un second écran pour pc, les images, les vidéos et les versets de la Bible.

### 🏠 Prédication et vie de l'asselblée locale
- **Statut** personnel (proclamateur, pionnier…), objectifs d'heures et **rapport mensuel**.
- **Études bibliques**, **Nouvelles visites**, séances de lecture liées aux documents.
- **Territoire**, **Lettres et codes QR**.
- **Personnes et contacts**, fiches des assemblées locales, **assistants** / attributions pour les réunions.
- Import de contacts depuis l'appareil.
- **Chronomètre**, **agenda** avec rappels, **présentations**, **attributions** et **cahier d'assemblées**.

### ⚙️ Divers
- **Thèmes** personnalisables, accueil réorganisable et **recherche rapide** (Ctrl+K).
- **Verrouillage et chiffrement** des données sensibles, **sauvegarde automatique** avec historique.
- Interface en **127 langues**.
- Liens profonds (ouverture directe de liens jw.org dans l'application), notifications pour le texte du jour, la lecture de la bible et le rapport de prédication.
- Page de **retours / suggestions** intégrée à l'application.
- Notes de version et page de **débogage** pour les testeurs.

> Cette liste évolue avec l'application : n'hésite pas à consulter les notes de version dans **Paramètres → Notes de version**.

---

## 💻 Plateformes : téléphone, tablette et PC

Everary est **adaptatif** : l'interface s'ajuste automatiquement à la taille de l'écran.

| Appareil | Systèmes | Particularités |
|---|---|---|
| 📱 **Téléphone** | Android | Navigation par barre du bas, lecture une main, contrôles flottants audio. |
| 📲 **Tablette** | Android | Mise en page élargie, plus d'éléments à l'écran, orientation portrait et paysage. |
| 🖥️ **PC** | Windows, macOS, Linux | Mise en page large, barre latérale de navigation, glisser-déposer de fichiers, raccourcis souris/clavier, écran secondaire. |

> ℹ️ iOS (iPhone / iPad) n'est pas proposé pour le moment.

---

## 📥 Installation

<!-- DOWNLOADS:START (généré par scripts/sync_version_refs.py, ne pas modifier à la main) -->
Dernière version : **2.5.11** — toutes les versions sont sur la page [**Releases**](https://github.com/nodemse/everary/releases).

| Plateforme | Fichier | Téléchargement |
|---|---|---|
| 🤖 Android (téléphone / tablette) | `everary-2-5-11-arm64-v8a.apk` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11-arm64-v8a.apk) |
| 🪟 Windows | `everary-2-5-11.msix` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11.msix) |
| 🪟 Windows (installeur .exe) | `everary-2-5-11-windows-setup.exe` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11-windows-setup.exe) |
| 🪟 Windows (portable, .exe unique) | `everary-2-5-11-windows-portable.exe` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11-windows-portable.exe) |
| 🍎 macOS | `everary-2-5-11.dmg` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11.dmg) |
| 🐧 Linux | `everary-2-5-11.AppImage` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11.AppImage) |
<!-- DOWNLOADS:END -->

### Android
1. Télécharge le fichier `.apk` sur ton téléphone ou ta tablette.
2. Ouvre-le. Si Android le demande, autorise l'**installation d'applications de sources inconnues** pour ton navigateur ou ton gestionnaire de fichiers.
3. Installe-le, puis lance Everary.

### Windows

1. Télécharge le fichier `.msix` et le certificat `everary.cer` (page [Releases](https://github.com/nodemse/everary/releases/latest)).
2. **Une seule fois** : double-clique sur `everary.cer` → **Installer le certificat** → **Ordinateur local** → **Placer tous les certificats dans le magasin suivant** → **Personnes autorisées** → **Terminer** (il faut être administrateur). Cela évite l'erreur « le certificat de l'éditeur n'a pas pu être vérifié » : l'application n'est pas signée par une autorité payante.
3. Double-clique sur le fichier `.msix`, puis **Installer**.
4. Ouvre Everary depuis le menu Démarrer. Les mises à jour suivantes se font depuis l'application.

**Installeur `.exe`** : `everary-X-Y-Z-windows-setup.exe` installe l'app (elle apparaît dans « Applications installées ») et propose un raccourci menu Démarrer et/ou bureau.

**Version portable** : `everary-X-Y-Z-windows-portable.exe` est un seul fichier, sans installation ni droits administrateur : double-clique et l'app s'ouvre (au premier lancement elle est extraite une fois dans `%LOCALAPPDATA%\Everary-Portable`, les lancements suivants sont immédiats).


### macOS
1. Ouvre le fichier `.dmg` et glisse **Everary** dans le dossier **Applications**.
2. Au premier lancement, si macOS bloque l'application (développeur non identifié), fais un **clic droit → Ouvrir**.

### Linux
Prérequis : un environnement GTK 3 et **WebKitGTK 4.1** (paquet `libwebkit2gtk-4.1-0` sous Debian/Ubuntu, `webkit2gtk4.1` sous Fedora). `libmpv` est déjà inclus dans l'AppImage.

**Le plus simple :** télécharge `everary-2-1-2-linux.tar.gz` (il conserve le droit d'exécution), extrais-le (`tar xzf everary-2-1-2-linux.tar.gz`) et lance l'AppImage.

Si tu as téléchargé le `.AppImage` directement, le navigateur retire le droit d'exécution (erreur « Permission non accordée ») : clic droit → **Propriétés** → **Permissions** → *Autoriser l'exécution*, ou :

```bash
chmod +x everary-2-5-11.AppImage
./everary-2-5-11.AppImage
```

Au premier lancement, Everary s'ajoute tout seul au menu des applications (icône et lanceur dans `~/.local/share`) et se met ensuite à jour automatiquement. Range l'AppImage dans un dossier modifiable (par exemple `~/Applications`, pas `/opt`) pour que la mise à jour puisse le remplacer.

---

## 🛠️ Lancer le projet (développeurs)

### Prérequis
- [Flutter](https://docs.flutter.dev/get-started/install) (canal stable, avec une version de Dart récente)
- Android Studio ou VS Code avec les extensions Flutter / Dart
- Pour le PC : activer la plateforme souhaitée
  ```bash
  flutter config --enable-windows-desktop
  flutter config --enable-macos-desktop
  flutter config --enable-linux-desktop
  ```

### Étapes

```bash
# 1. Cloner le dépôt
git clone https://github.com/nodemse/everary.git
cd everary

# 2. Installer les dépendances
flutter pub get

# 3. Lancer l'application
flutter run                 # appareil / émulateur Android connecté
flutter run -d windows      # ou : macos / linux
```

### Générer une version

```bash
flutter build apk --release        # Android  (.apk)
flutter build windows --release    # Windows
flutter build macos --release      # macOS
flutter build linux --release      # Linux
```

---

## 🧱 Architecture du projet

Le code est organisé **par fonctionnalité** :

```
lib/
├─ main.dart
├─ app/        démarrage, navigation (shell), services applicatifs
├─ core/       API, constantes, thème (app_colors, app_dimens), utilitaires, WebView
├─ data/       bases de données, modèles, dépôts, contrôleurs, requêtes JWPUB (jwpub/)
├─ features/   audio, bible, daily_text, document, feedback, home, library, notes,
│              personal, playlists, predication, publication, search, settings,
│              video, workship…
├─ shared/     widgets, dialogues et actions communs
├─ i18n/       traductions (générées)
└─ generated/  fichiers générés
```

Conventions : couleurs dans `AppColors`, espacements et rayons dans `AppSpacing` / `AppRadius`, logique d'écran dans des `*Controller`.

---

## 🧰 Technologies

- **Flutter / Dart** — interface multiplateforme (mobile, tablette, PC)
- **SQLite** (`sqflite`) — bases de publications JWPUB et données personnelles
- **media_kit**, **audio_service** — lecture audio / vidéo, lecture en arrière-plan
- **WebView** — affichage des document des publications
- **dio** — requêtes réseau, téléchargements
- **share_plus**, **permission_handler**, **file_picker**, **desktop_drop** — partage, permissions, fichiers, glisser-déposer

---

## 🌍 Langues

L'application est disponible en **127 langues** :

- Afrikaans
- Albanais
- Allemand
- Amharique
- Anglais
- Arabe
- Arménien
- Assamais
- Aymara
- Azerbaïdjanais
- Bambara
- Basque
- Bengali
- Bichelamar
- Birman
- Bulgare
- Cantonais
- Catalan
- Chichewa
- Chinois simplifié
- Chinois traditionnel (Hong Kong)
- Chinois traditionnel (Taïwan)
- Cingalais
- Coréen
- Créole haïtien
- Croate
- Danois
- Espagnol
- Estonien
- Éwé
- Fidjien
- Finnois
- Français
- Gaélique écossais
- Galicien
- Gallois
- Ganda
- Géorgien
- Goudjarati
- Grec
- Guarani
- Haoussa
- Hébreu
- Héréro
- Hindi
- Hiri motu
- Hongrois
- Igbo
- Indonésien
- Inuktitut
- Irlandais
- Islandais
- Italien
- Japonais
- Javanais
- Kannada
- Kazakh
- Khmer
- Kikongo
- Kikuyu
- Kinyarwanda
- Kirghize
- Kirundi
- Kuanyama
- Lao
- Letton
- Lingala
- Lituanien
- Luba-katanga (kiluba)
- Luxembourgeois
- Macédonien
- Malais
- Malayalam
- Malgache
- Maltais
- Maori
- Marathi
- Mongol
- Ndébélé du Nord
- Ndébélé du Sud
- Néerlandais
- Népalais
- Norvégien (bokmål)
- Odia
- Oromo
- Ouïghour
- Ourdou
- Ouzbek
- Pendjabi
- Persan
- Polonais
- Portugais
- Quechua
- Roumain
- Russe
- Samoan
- Sango
- Serbe
- Shona
- Slovaque
- Slovène
- Somali
- Sotho du Sud
- Suédois
- Swahili
- Swati
- Tadjik
- Tagalog
- Tahitien
- Tamoul
- Tatar
- Tchèque
- Télougou
- Thaï
- Tigrigna
- Tongien
- Tsonga
- Tswana
- Turc
- Turkmène
- Twi
- Ukrainien
- Venda
- Vietnamien
- Xhosa
- Yoruba
- Zoulou

La langue est automatiquement définie en fonction de celle de l'appareil, mais peut être modifiée à tout moment dans **Paramètres**.

Ce README existe en : [🇫🇷 Français](README.md) · [🇺🇸 English](README.en.md)

---

## 🤝 Contribuer

Les retours et suggestions sont les bienvenus.

Si vous avez une idée d'amélioration ou si vous rencontrez un problème, n'hésitez pas à ouvrir une issue ou à utiliser la page **Retours** intégrée à l'application.

Les contributions au code peuvent être proposées via une Pull Request et seront étudiées au cas par cas.

---

## 🐞 Signaler un bug / proposer une idée

- Ouvre une **issue** : https://github.com/nodemse/everary/issues
- Indique si possible :
  - Ton appareil (téléphone, tablette ou PC)
  - Le système d'exploitation
  - La version d'Everary
  - Les étapes permettant de reproduire le problème
  - Une capture d'écran si nécessaire
- Tu peux également utiliser la page **Retours** intégrée à l'application.

---

## 📄 Licence

Le code source d'Everary est publié sous [licence MIT](LICENSE) : tu peux l'utiliser, le modifier et le redistribuer librement, en conservant la mention de copyright.

Les publications, vidéos, enregistrements audio, images et autres contenus utilisés demeurent la propriété de leurs détenteurs respectifs et proviennent de jw.org.
>
> Everary ne produit, ne modifie et ne remplace aucun contenu spirituel. L'application a pour seul objectif de faciliter l'accès et l'organisation des ressources déjà mises à disposition sur jw.org.

---

## 📑 Sommaire

- [Présentation](#-présentation)
- [Captures d'écran](#-captures-décran)
- [Fonctionnalités](#-fonctionnalités)
- [Plateformes : téléphone, tablette et PC](#-plateformes--téléphone-tablette-et-pc)
- [Installation](#-installation)
- [Lancer le projet (développeurs)](#-lancer-le-projet-développeurs)
- [Architecture du projet](#-architecture-du-projet)
- [Technologies](#-technologies)
- [Langues](#-langues)
- [Contribuer](#-contribuer)
- [Signaler un bug / proposer une idée](#-signaler-un-bug--proposer-une-idée)
- [Licence](#-licence)

---

## ✨ Présentation

**Everary** est une application conçue pour accompagner les Témoins de Jéhovah dans leur vie spirituelle au quotidien.

Elle vise à :

- Simplifier l'accès aux ressources et outils utiles,
- Enrichir l'expérience d'étude grâce à des fonctionnalités complémentaires,
- Offrir une interface moderne, rapide et agréable à utiliser,
- Réunir dans une seule application tout le nécessaire pour l'organisation théocratique,
- Proposer une expérience personnalisable adaptée aux besoins de chaque utilisateur.

---

## 📸 Captures d'écran

## ☀️ Captures d'écran - Thème Clair

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/fr/light/home.jpg" width="180"><br><sub>Accueil</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/bible.jpg" width="180"><br><sub>Bible</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/publications.jpg" width="180"><br><sub>Publications</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/videos.jpg" width="180"><br><sub>Vidéos</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/audios.jpg" width="180"><br><sub>Audios</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/fr/light/meetings.jpg" width="180"><br><sub>Réunions</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/conventions.jpg" width="180"><br><sub>Conventions</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/predication.jpg" width="180"><br><sub>Prédication</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/personal.jpg" width="180"><br><sub>Personnel</sub></td>
    <td align="center"><img src="docs/screenshots/fr/light/search.jpg" width="180"><br><sub>Recherche</sub></td>
  </tr>
</table>

<br>

## 🌙 Captures d'écran - Thème Sombre

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/fr/dark/home.jpg" width="180"><br><sub>Accueil</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/bible.jpg" width="180"><br><sub>Bible</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/publications.jpg" width="180"><br><sub>Publications</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/videos.jpg" width="180"><br><sub>Vidéos</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/audios.jpg" width="180"><br><sub>Audios</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/fr/dark/meetings.jpg" width="180"><br><sub>Réunions</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/conventions.jpg" width="180"><br><sub>Conventions</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/predication.jpg" width="180"><br><sub>Prédication</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/personal.jpg" width="180"><br><sub>Personnel</sub></td>
    <td align="center"><img src="docs/screenshots/fr/dark/search.jpg" width="180"><br><sub>Recherche</sub></td>
  </tr>
</table>

---

## 🚀 Fonctionnalités

### 📖 Lecture et étude
- **Bible** (traductions disponibles dans beaucoup de langues) : lecture par chapitre, notes de bas de page, références, commentaires, guide de recherche, comparateur de versions d'un verset.
- **Publications** (fichiers JWPUB) : téléchargement, import manuel, navigation par menus, recherche dans la publication. Les publications non téléchargées peuvent être ouvertes directement sur **WOL** ou **jw.org**.
- **Texte du jour** et sélection d'**articles**, avec les nouveautés de jw.org.
- **Boîte à outils d'enseignement**, éléments **Favoris**, **Fréquemment utilisés** et **Nouveautés** sur la page d'accueil.
- Taille du texte, thème clair / sombre, surlignage (y compris dans les fenêtres) et recherche dans la page.

### 📚 Bibliothèque
- Publications, vidéos et audios classés par catégories.
- **Import de PDF** : importe n'importe quel PDF et range-le dans la catégorie de ton choix avec détection automatique du titre et de l'année.
- **Téléchargements** et **Mises à jour**.
- Choix de la langue d'une publication ou d'un média.
- Recherche dans toute la bibliothèque.

### 🔎 Recherche
Une recherche unifiée avec des onglets dédiés : Tout, Bible, Publications, Versets, Vidéos, Audios, Images, Notes, Champs de saisie, Dictionnaire, Wikipédia, Dictionnaire et Watchtower Online Library.

### 📝 Notes et étude personnelle
- **Notes en texte enrichi** : gras, italique, listes, insertion d'**images** et barre d'outils de formatage. Associées à des **Catégories** et aux champs de saisie dans les documents.
- **Playlists** audio/vidéo avec découpage et lecteur dédié.
- **Sauvegarde / transfert** de tes données personnelles (export, import, synchronisation avec Google Drive).

### 🎬 Audio, Vidéo et Image
- Lecteur **audio** avec paroles, lecture en arrière-plan et contrôles sur l'écran de verrouillage.
- Lecteur **vidéo** avec **sous-titres**, plein écran et téléchargement hors ligne.
- Mode **écran secondaire** pour afficher du contenu sur un second écran pour pc, les images, les vidéos et les versets de la Bible.

### 🏠 Prédication et vie de l'asselblée locale
- **Statut** personnel (proclamateur, pionnier…), objectifs d'heures et **rapport mensuel**.
- **Études bibliques**, **Nouvelles visites**, séances de lecture liées aux documents.
- **Territoire**, **Lettres et codes QR**.
- **Personnes et contacts**, fiches des assemblées locales, **assistants** / attributions pour les réunions.
- Import de contacts depuis l'appareil.

### ⚙️ Divers
- Interface en **127 langues**.
- Liens profonds (ouverture directe de liens jw.org dans l'application), notifications pour le texte du jour, la lecture de la bible et le rapport de prédication.
- Page de **retours / suggestions** intégrée à l'application.
- Notes de version et page de **débogage** pour les testeurs.

> Cette liste évolue avec l'application : n'hésite pas à consulter les notes de version dans **Paramètres → Notes de version**.

---

## 💻 Plateformes : téléphone, tablette et PC

Everary est **adaptatif** : l'interface s'ajuste automatiquement à la taille de l'écran.

| Appareil | Systèmes | Particularités |
|---|---|---|
| 📱 **Téléphone** | Android | Navigation par barre du bas, lecture une main, contrôles flottants audio. |
| 📲 **Tablette** | Android | Mise en page élargie, plus d'éléments à l'écran, orientation portrait et paysage. |
| 🖥️ **PC** | Windows, macOS, Linux | Mise en page large, barre latérale de navigation, glisser-déposer de fichiers, raccourcis souris/clavier, écran secondaire. |

> ℹ️ iOS (iPhone / iPad) n'est pas proposé pour le moment.

---

## 📥 Installation

<!-- DOWNLOADS:START (généré par scripts/sync_version_refs.py, ne pas modifier à la main) -->
Dernière version : **2.5.11** — toutes les versions sont sur la page [**Releases**](https://github.com/nodemse/everary/releases).

| Plateforme | Fichier | Téléchargement |
|---|---|---|
| 🤖 Android (téléphone / tablette) | `everary-2-5-11-arm64-v8a.apk` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11-arm64-v8a.apk) |
| 🪟 Windows | `everary-2-5-11.msix` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11.msix) |
| 🪟 Windows (installeur .exe) | `everary-2-5-11-windows-setup.exe` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11-windows-setup.exe) |
| 🪟 Windows (portable, .exe unique) | `everary-2-5-11-windows-portable.exe` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11-windows-portable.exe) |
| 🍎 macOS | `everary-2-5-11.dmg` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11.dmg) |
| 🐧 Linux | `everary-2-5-11.AppImage` | [Télécharger](https://github.com/nodemse/everary/releases/download/v2.5.11/everary-2-5-11.AppImage) |
<!-- DOWNLOADS:END -->

### Android
1. Télécharge le fichier `.apk` sur ton téléphone ou ta tablette.
2. Ouvre-le. Si Android le demande, autorise l'**installation d'applications de sources inconnues** pour ton navigateur ou ton gestionnaire de fichiers.
3. Installe-le, puis lance Everary.

### Windows

1. Télécharge le fichier `.msix` et le certificat `everary.cer` (page [Releases](https://github.com/nodemse/everary/releases/latest)).
2. **Une seule fois** : double-clique sur `everary.cer` → **Installer le certificat** → **Ordinateur local** → **Placer tous les certificats dans le magasin suivant** → **Personnes autorisées** → **Terminer** (il faut être administrateur). Cela évite l'erreur « le certificat de l'éditeur n'a pas pu être vérifié » : l'application n'est pas signée par une autorité payante.
3. Double-clique sur le fichier `.msix`, puis **Installer**.
4. Ouvre Everary depuis le menu Démarrer. Les mises à jour suivantes se font depuis l'application.


### macOS
1. Ouvre le fichier `.dmg` et glisse **Everary** dans le dossier **Applications**.
2. Au premier lancement, si macOS bloque l'application (développeur non identifié), fais un **clic droit → Ouvrir**.

### Linux
Prérequis : un environnement GTK 3 et **WebKitGTK 4.1** (paquet `libwebkit2gtk-4.1-0` sous Debian/Ubuntu, `webkit2gtk4.1` sous Fedora). `libmpv` est déjà inclus dans l'AppImage.

**Le plus simple :** télécharge `everary-2-1-2-linux.tar.gz` (il conserve le droit d'exécution), extrais-le (`tar xzf everary-2-1-2-linux.tar.gz`) et lance l'AppImage.

Si tu as téléchargé le `.AppImage` directement, le navigateur retire le droit d'exécution (erreur « Permission non accordée ») : clic droit → **Propriétés** → **Permissions** → *Autoriser l'exécution*, ou :

```bash
chmod +x everary-2-5-11.AppImage
./everary-2-5-11.AppImage
```

Au premier lancement, Everary s'ajoute tout seul au menu des applications (icône et lanceur dans `~/.local/share`) et se met ensuite à jour automatiquement. Range l'AppImage dans un dossier modifiable (par exemple `~/Applications`, pas `/opt`) pour que la mise à jour puisse le remplacer.

---

## 🛠️ Lancer le projet (développeurs)

### Prérequis
- [Flutter](https://docs.flutter.dev/get-started/install) (canal stable, avec une version de Dart récente)
- Android Studio ou VS Code avec les extensions Flutter / Dart
- Pour le PC : activer la plateforme souhaitée
  ```bash
  flutter config --enable-windows-desktop
  flutter config --enable-macos-desktop
  flutter config --enable-linux-desktop
  ```

### Étapes

```bash
# 1. Cloner le dépôt
git clone https://github.com/nodemse/everary.git
cd everary

# 2. Installer les dépendances
flutter pub get

# 3. Lancer l'application
flutter run                 # appareil / émulateur Android connecté
flutter run -d windows      # ou : macos / linux
```

### Générer une version

```bash
flutter build apk --release        # Android  (.apk)
flutter build windows --release    # Windows
flutter build macos --release      # macOS
flutter build linux --release      # Linux
```

---

## 🧱 Architecture du projet

Le code est organisé **par fonctionnalité** :

```
lib/
├─ main.dart
├─ app/        démarrage, navigation (shell), services applicatifs
├─ core/       API, constantes, thème (app_colors, app_dimens), utilitaires, WebView
├─ data/       bases de données, modèles, dépôts, contrôleurs, requêtes JWPUB (jwpub/)
├─ features/   audio, bible, daily_text, document, feedback, home, library, notes,
│              personal, playlists, predication, publication, search, settings,
│              video, workship…
├─ shared/     widgets, dialogues et actions communs
├─ i18n/       traductions (générées)
└─ generated/  fichiers générés
```

Conventions : couleurs dans `AppColors`, espacements et rayons dans `AppSpacing` / `AppRadius`, logique d'écran dans des `*Controller`.

---

## 🧰 Technologies

- **Flutter / Dart** — interface multiplateforme (mobile, tablette, PC)
- **SQLite** (`sqflite`) — bases de publications JWPUB et données personnelles
- **media_kit**, **audio_service** — lecture audio / vidéo, lecture en arrière-plan
- **WebView** — affichage des document des publications
- **dio** — requêtes réseau, téléchargements
- **share_plus**, **permission_handler**, **file_picker**, **desktop_drop** — partage, permissions, fichiers, glisser-déposer

---

## 🌍 Langues

L'application est disponible en **127 langues** :

- Afrikaans
- Albanais
- Allemand
- Amharique
- Anglais
- Arabe
- Arménien
- Assamais
- Aymara
- Azerbaïdjanais
- Bambara
- Basque
- Bengali
- Bichelamar
- Birman
- Bulgare
- Cantonais
- Catalan
- Chichewa
- Chinois simplifié
- Chinois traditionnel (Hong Kong)
- Chinois traditionnel (Taïwan)
- Cingalais
- Coréen
- Créole haïtien
- Croate
- Danois
- Espagnol
- Estonien
- Éwé
- Fidjien
- Finnois
- Français
- Gaélique écossais
- Galicien
- Gallois
- Ganda
- Géorgien
- Goudjarati
- Grec
- Guarani
- Haoussa
- Hébreu
- Héréro
- Hindi
- Hiri motu
- Hongrois
- Igbo
- Indonésien
- Inuktitut
- Irlandais
- Islandais
- Italien
- Japonais
- Javanais
- Kannada
- Kazakh
- Khmer
- Kikongo
- Kikuyu
- Kinyarwanda
- Kirghize
- Kirundi
- Kuanyama
- Lao
- Letton
- Lingala
- Lituanien
- Luba-katanga (kiluba)
- Luxembourgeois
- Macédonien
- Malais
- Malayalam
- Malgache
- Maltais
- Maori
- Marathi
- Mongol
- Ndébélé du Nord
- Ndébélé du Sud
- Néerlandais
- Népalais
- Norvégien (bokmål)
- Odia
- Oromo
- Ouïghour
- Ourdou
- Ouzbek
- Pendjabi
- Persan
- Polonais
- Portugais
- Quechua
- Roumain
- Russe
- Samoan
- Sango
- Serbe
- Shona
- Slovaque
- Slovène
- Somali
- Sotho du Sud
- Suédois
- Swahili
- Swati
- Tadjik
- Tagalog
- Tahitien
- Tamoul
- Tatar
- Tchèque
- Télougou
- Thaï
- Tigrigna
- Tongien
- Tsonga
- Tswana
- Turc
- Turkmène
- Twi
- Ukrainien
- Venda
- Vietnamien
- Xhosa
- Yoruba
- Zoulou

La langue est automatiquement définie en fonction de celle de l'appareil, mais peut être modifiée à tout moment dans **Paramètres**.

Ce README existe en : [🇫🇷 Français](README.md) · [🇺🇸 English](README.en.md)

---

## 🤝 Contribuer

Les retours et suggestions sont les bienvenus.

Si vous avez une idée d'amélioration ou si vous rencontrez un problème, n'hésitez pas à ouvrir une issue ou à utiliser la page **Retours** intégrée à l'application.

Les contributions au code peuvent être proposées via une Pull Request et seront étudiées au cas par cas.

---

## 🐞 Signaler un bug / proposer une idée

- Ouvre une **issue** : https://github.com/nodemse/everary/issues
- Indique si possible :
  - Ton appareil (téléphone, tablette ou PC)
  - Le système d'exploitation
  - La version d'Everary
  - Les étapes permettant de reproduire le problème
  - Une capture d'écran si nécessaire
- Tu peux également utiliser la page **Retours** intégrée à l'application.

---

## 📄 Licence

© 2026 Everary. Tous droits réservés.

Le code source, les ressources graphiques, le nom, le logo et l'identité visuelle d'Everary ne peuvent être copiés, modifiés, redistribués ou réutilisés sans autorisation écrite préalable.

Les publications, vidéos, enregistrements audio, images et autres contenus affichés dans l'application proviennent de jw.org et demeurent la propriété de leurs détenteurs respectifs.

Everary est un projet indépendant et non officiel.

---

<p align="center">Fait par Noam avec ❤️ et Flutter</p>