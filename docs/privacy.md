---
title: Règles de confidentialité d'Everary
---

# Règles de confidentialité d'Everary

*Dernière mise à jour : 2 décembre 2026*

Everary est une application gratuite et indépendante d'étude biblique (Android, Windows, macOS, Linux). Elle n'est pas affiliée à jw.org. Cette page explique quelles données l'application utilise, où elles vont et comment les supprimer.

**En résumé : vos notes, surlignages, rapports de prédication, contacts et autres données personnelles restent sur votre appareil. Rien n'est envoyé sans une action de votre part. Il n'y a ni publicité, ni pistage, ni outil de statistiques.**

---

## 1. Données stockées uniquement sur votre appareil

Ces données sont enregistrées localement et ne sont envoyées à aucun serveur :

- notes, surlignages, signets, favoris, listes de lecture, historique ;
- données de prédication et d'assemblée (personnes, visites, études, rapports, territoires) ;
- publications, médias et PDF téléchargés ou importés ;
- réglages de l'application.

**Contacts** : si vous importez un contact dans l'application, seules les informations du contact choisi sont copiées dans l'application, sur votre appareil. Votre carnet d'adresses n'est jamais envoyé.

**Localisation, Wi-Fi, Bluetooth et appareils à proximité** : ces autorisations servent uniquement au **transfert direct de vos données d'un appareil à un autre** (sans passer par Internet). Votre position n'est ni enregistrée ni envoyée.

**Caméra** : utilisée uniquement pour scanner un code QR. Aucune image n'est conservée ni envoyée.

**Microphone** : l'application n'enregistre et n'envoie aucun son.

---

## 2. Sauvegarde sur Google Drive (facultative)

Si vous activez la sauvegarde dans le cloud et connectez votre compte Google :

- l'application demande uniquement l'accès **`drive.appdata`**. Elle peut lire et écrire **seulement dans un dossier caché qui lui est réservé** sur votre Google Drive. Elle **n'a pas accès** à vos autres fichiers, photos ou documents ;
- elle y enregistre votre sauvegarde Everary (fichier `everary_backup.jwlibrary`) et les fichiers de synchronisation entre vos appareils ;
- ces fichiers sont stockés **dans votre propre Google Drive**. Le développeur d'Everary n'y a pas accès ;
- le jeton de connexion est conservé sur votre appareil, dans le stockage sécurisé du système.

**Supprimer ces données** : dans Google Drive, ouvrez **Paramètres → Gérer les applications → Everary → Options → Supprimer les données d'application masquées**. Pour retirer l'accès, rendez-vous sur [myaccount.google.com/permissions](https://myaccount.google.com/permissions).

L'utilisation des informations reçues des API Google par Everary respecte les [règles relatives aux données utilisateur des services API Google](https://developers.google.com/terms/api-services-user-data-policy), y compris les exigences d'utilisation limitée (« Limited Use »). Ces données ne sont jamais vendues, partagées avec des tiers ni utilisées à des fins publicitaires.

---

## 3. Page de suggestions et de signalement de bugs (facultative)

La page de suggestions permet d'envoyer des idées ou des problèmes au développeur. Pour l'utiliser, vous devez vous identifier une fois. Les données suivantes sont alors enregistrées sur un serveur [Supabase](https://supabase.com/privacy) :

- votre **prénom, votre nom et votre date de naissance** (pour vous reconnaître si vous changez d'appareil) ;
- vos suggestions, commentaires et « j'aime » ;
- pour chaque suggestion : le **système d'exploitation, le modèle de l'appareil et la version de l'application** (pour aider à corriger les bugs) ;
- les **captures d'écran** que vous joignez, hébergées par le service [imgbb](https://imgbb.com/privacy).

Ces informations servent uniquement à suivre et à corriger les problèmes signalés. Si vous n'utilisez pas cette page, rien n'est envoyé. Vous pouvez supprimer vos suggestions et commentaires depuis l'application, ou demander la suppression de votre profil (voir « Contact »).

---

## 4. Contenus téléchargés depuis Internet

Pour afficher les publications, la Bible, les vidéos, les audios et les articles, l'application télécharge ces contenus depuis **jw.org**, **wol.jw.org** et leurs serveurs de contenu, ainsi que depuis ce dépôt GitHub (configuration de l'application, liste des mises à jour). Comme pour tout site web, ces serveurs reçoivent les informations techniques habituelles d'une requête (adresse IP, langue demandée). Aucune donnée personnelle de l'application n'y est jointe.

Les fonctions de traduction, de dictionnaire et de recherche Wikipédia, quand vous les utilisez, envoient le mot ou le texte concerné au service correspondant.

---

## 5. Journal de débogage

L'application garde sur votre appareil un journal technique pour aider à corriger les erreurs. Il n'est **jamais envoyé automatiquement**. Il n'est transmis que si vous choisissez vous-même de le partager (bouton « Envoyer les logs »), à la personne et par le moyen que vous choisissez.

---

## 6. Enfants

L'application ne s'adresse pas spécifiquement aux enfants de moins de 13 ans et ne collecte pas sciemment leurs données. La page de suggestions (seule partie qui envoie des données personnelles) ne devrait pas être utilisée par un enfant sans l'accord d'un parent.

---

## 7. Modifications

Cette page peut être mise à jour quand l'application évolue. La date en haut de la page indique la dernière modification. L'historique complet est visible dans ce dépôt GitHub.

---

## 8. Contact

Pour toute question, ou pour demander la suppression de vos données de la page de suggestions, ouvrez un ticket sur [github.com/nodemse/everary/issues](https://github.com/nodemse/everary/issues) ou passez par la page de suggestions de l'application.
