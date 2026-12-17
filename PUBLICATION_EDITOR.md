# Créer une publication (.jwpub) dans Everary

**Réglages → Créer une publication** : éditeur visuel + génération d'un fichier `.jwpub` (l'inverse de l'import).
Le format est décrit dans [`JWPUB_FORMAT.md`](JWPUB_FORMAT.md).

## Utilisation
1. **Nouvelle publication** : titre, symbole (ex. `mpub`), année, langue (`F` = index MEPS 3), type.
   ⚠️ symbole + année + langue servent à **chiffrer** le contenu : non modifiables ensuite.
2. Écrivez dans l'éditeur. Le rendu est celui du lecteur (`collector.css` + `DocumentStyle.css`).
   - **Style…** : paragraphe, paragraphe numéroté, question d'étude, titres, sur-titre, texte thème…
   - **Insérer…** : intertitre, bloc « En bref », verset thème, encadré, liste, zone de réponse, séparateur.
   - **Image**, **Note** (note de bas de page, lettres a, b, c… automatiques), **Liens bibliques** (« Jean 17:17 » → lien).
3. **Documents** (icône liste) : ajouter, réordonner, supprimer, titre/sommaire/regroupement/type.
4. **Générer le .jwpub** (icône) : crée le fichier, affiche les avertissements, puis *Partager* ou *Ouvrir dans Everary*.
   Les projets sont enregistrés automatiquement dans `publication_projects/` (dossier documents de l'app).

## Ce qui est généré
Base SQLite au schéma officiel (51 tables), contenu chiffré (zlib → AES-128-CBC, clé dérivée du symbole/année/langue),
table des matières, paragraphes (positions en octets), notes, questions d'étude, citations bibliques (IDs NWTR via la base MEPS d'Everary),
images + manifeste (hashs), le tout dans `manifest.json` + `contents`.

## Architecture
| Dossier | Rôle |
|---|---|
| `packages/jwpub_builder/` | Cœur **Dart pur** et testé (`dart test`) : crypto, HTML → jwpub, schéma, base, zip, manifeste. |
| `assets/webapp/EditorView.{html,js,css}` | Éditeur WYSIWYG (WebView). |
| `lib/features/publication_editor/` | Pages Flutter, projets sur disque, génération via sqflite. |
| `test/publication_editor_roundtrip_test.dart` | Relit un .jwpub généré avec le **décodeur d'Everary**. |

## Limites actuelles
- Pas d'index de recherche plein texte (tables vides : la publication s'ouvre, mais la recherche ne la trouve pas).
- Pas d'aperçus `Extract` / liens internes entre documents (`jwpub://p/…` conservés mais non indexés).
- Pas de vidéos/audio, pas de textes du jour (`DatedText`), pas de numéro de revue.
- Interface en français seulement (textes non traduits dans les 127 langues).
- Non testé sur appareil : compilé et analysé avec Flutter 3.50, tests Dart/Flutter et rendu vérifiés sous Chromium.
