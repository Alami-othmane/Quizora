# Progression QUIZORA

## Finalisation DevOps du 24 novembre 2026

Flutter 3.47.8 a recompilé le Web en release à partir du lockfile. Docker Compose a assemblé l’image Nginx depuis ce bundle et remplacé le service `web` sur [localhost:19083](http://localhost:19083). Les identifiants des conteneurs PostgreSQL et Spring Boot ainsi que le volume `quizora_quizora_db` ont été comparés avant et après l’opération.

| Contrôle | Statut | Résultat observé |
| --- | --- | --- |
| Déploiement Web local | PASS | Le nouveau conteneur est healthy. Les empreintes SHA-256 des scripts HTTP servis correspondent au bundle compilé sur l’hôte. |
| Image Web autonome | PASS | `docker build` a compilé Flutter dans Docker. `index.html`, `flutter_bootstrap.js` et `main.dart.js` sont présents et non vides dans l’image. |
| PostgreSQL 16 et données existantes | PASS | Même conteneur et même volume. Comptes de lignes et empreintes de contenu identiques sur 12 tables publiques, dont 3 comptes, 2 quiz, 3 tentatives, 1 salon et 8 réponses en direct. |
| Spring Boot et relais Nginx | PASS | Même conteneur, healthy, Actuator interne `UP`. `/api/library` renvoie les 2 quiz publics. L’origine locale est autorisée et `/ws/live` répond à la mise à niveau par HTTP 101. |
| Santé Web, cache et configuration | PASS | Les deux variantes Compose passent `config --quiet`. Nginx valide sa configuration. Page et scripts Flutter accessibles, scripts de démarrage en `no-cache`, ressources absentes et Actuator public en HTTP 404. |
| Java / Maven local | PASS | `mvn -B -ntp verify` avec Java 21 et PostgreSQL 16.16 tempfs. 5 tests réussis et 2 scénarios facultatifs ignorés (charge et fournisseur IA réel). |
| Flutter local | PASS | Formatage vérifié, analyse sans diagnostic et 10 tests de widgets sur la VM. |
| Lanceur de widgets Chrome sous Windows | FAIL | En attente au chargement. Le serveur de tests a renvoyé HTTP 404 pour les fichiers CanvasKit Chromium `.js` et `.wasm` présents dans le SDK. Le lanceur a été arrêté après ce contrôle. |
| Recette ChromeDriver locale | PASS | Trois parcours `flutter drive` contre Nginx, Spring Boot et PostgreSQL isolés. Quiz privé et résultat, inscription et publication Studio, abonnement WebSocket, réponse et podium. |
| Workflow et scripts | PASS | `actionlint` 1.7.12, analyse syntaxique PowerShell et `sh -n` réussis. |
| GitHub Actions distant | NON TESTÉ | Audit statique et commandes exécutées localement. Aucun run distant observé. Le dépôt Git parent détecté correspond à un autre projet. |
| Android et HTTPS/WSS de production | NON TESTÉ | Le workflow contient un build APK debug. La recette de déploiement de cette passe porte sur le Web local via HTTP/WS. |

Le workflow utilise des actions compatibles Node 24, fixe la version du runner Linux et borne les démarrages. La recette ChromeDriver attend le pilote avant de lancer Flutter. Les deux variantes d’image Web sont couvertes par le workflow, avec un contrôle distinct du Dockerfile qui compile Flutter dans Docker. Le test d’intégration vérifie le nom de profil même si la ponctuation du message d’accueil change. [Retrait de Node 20 dans GitHub Actions](https://github.blog/changelog/2026-09-23-node-20-is-no-longer-available-in-github-actions/)

## Refonte et recette du 23 novembre 2026

Les trois maquettes de référence ne figuraient ni dans les pièces reçues ni dans le dépôt. La refonte s’appuie sur la palette bleu marine et lavande indiquée. Le thème, les cartes, les avatars, les options de réponse et le chronomètre sont mutualisés. L’accueil, le Studio et les compétitions affichent les informations de l’API. Le nom Othmane Alami correspond au profil utilisé par la recette.

L’API refuse l’auto-attribution du rôle Enseignant. Les opérations pédagogiques vérifient le rôle actuel conservé en base. Aucune attribution existante n’a été modifiée sur le volume du projet. La [procédure d’administration](ARCHITECTURE.md#administration-du-rôle-enseignant) permet de revoir les attributions antérieures.

### Campagne actuelle

| Domaine | Statut | Vérification |
| --- | --- | --- |
| Inscription, connexion, profils et permissions | PASS | Suite Java sur PostgreSQL isolé, contrôle de l’auto-attribution et d’un JWT antérieur au retrait du rôle. |
| Quiz publics et privés, partage, QCM, réponses ouvertes, correction, scores et tentatives | PASS | Suite Java, corrections et scores persistés sur PostgreSQL 16. |
| Compétitions et WebSocket | PASS | Création, adhésion, réponses uniques, reçus de classement et transitions testés avec le serveur Java. |
| Charge de 30 joueurs | PASS | 30 réponses concurrentes, classement reçu par les 30 clients et p95 mesuré à 1 684 ms après l’échéance, sous la cible de 2 secondes. Le banc de mesure attend l’abonnement de chaque client avant de lancer la question. |
| Groupes enseignants et CSV | PASS | Contrôle d’accès, affectation et export sur PostgreSQL isolé. |
| Import Excel valide et invalide | PASS | Aperçu, erreur de ligne et approbation testés par REST. |
| Génération IA par thème et PDF | NON TESTÉ | Aucun fournisseur réel configuré dans l’environnement inspecté. Les scénarios sont activables avec `QUIZORA_AI_LIVE_TEST=true` lorsque le fournisseur est disponible. |
| Analyse et widgets Flutter | PASS | Formatage Dart vérifié, analyse sans diagnostic et 5 tests de widgets réussis, dont l’éditeur mobile, le rafraîchissement du Studio et le podium. |
| Widgets avec le lanceur Chrome du SDK sous Windows | FAIL | Le lanceur `flutter test --platform chrome` renvoie HTTP 404 pour `/canvaskit/chromium/canvaskit.js` et `.wasm` avant d’exécuter les assertions. Les fichiers existent dans le cache du SDK. Le build release et les parcours ChromeDriver ont été validés séparément. |
| Intégration Chrome | PASS | Trois parcours réussis avec ChromeDriver et l’API isolée. Quiz privé et historique, inscription et publication depuis le Studio, question et podium WebSocket. |
| Intégration Android | PASS | Les trois mêmes parcours ont réussi sur l’émulateur Pixel 7 avec l’API isolée. |
| Appareil Android physique | NON TESTÉ | La recette Android a été exécutée sur émulateur. |
| Compilation Web release | PASS | Bundle Flutter produit à partir des sources finales, avec les ressources intégrées localement. |
| Compilation et démarrage de l’APK debug | PASS | `frontend/build/quizora-refonte-debug.apk` installé sur Pixel 7 avec l’accueil Flutter vérifié. Le build utilise l’origine `http://10.0.2.2:19083` depuis l’émulateur et crée les liens de partage vers `http://localhost:19083`. Une alerte de l’interface système Android a été fermée avant le contrôle. |
| Docker Compose | PASS | Images API et Web reconstruites avec la variante `compose.prebuilt.yaml`. PostgreSQL, l’API et le Web sont sains. L’accueil, `/api/library` et l’illustration de la bannière renvoient HTTP 200 sur `http://localhost:19083`. L’identifiant du conteneur PostgreSQL a été vérifié avant et après le remplacement du Web. Le volume existant a été conservé. |
| GitHub Actions | NON TESTÉ | Configuration YAML vérifiée localement. Exécution distante non lancée. |
| Compilation du SDK Flutter à l’intérieur de Docker | NON TESTÉ | Les deux variantes Compose ont été validées avec `config --quiet`. La variante utilisée en recette et dans la CI assemble Nginx à partir du bundle Web compilé sur l’hôte. |

La suite `mvn verify` sur PostgreSQL 16.16 a exécuté 5 tests sans échec. Les deux scénarios facultatifs (charge et IA) étaient désactivés pour cette commande. Le scénario de charge a été exécuté séparément avec succès. La recette Flutter a mis en évidence deux problèmes dans le Studio. Les actions de l’éditeur restaient en haut après défilement et le rafraîchissement pouvait déclencher une assertion Flutter. La barre d’actions est désormais fixe et les mises à jour d’état sont synchrones.

### Provenance visuelle

L’illustration [quizora-trophy.png](../frontend/assets/quizora-trophy.png) a été produite avec l’outil ImageGen intégré. Le texte et les données du tableau de bord sont rendus séparément par Flutter.

```text
Use case: stylized-concept. Asset type: dark educational quiz SaaS dashboard banner illustration, wide landscape 3:2. High-end studio 3D still life with a single dimensional lavender trophy with a star cutout, stacked dark navy quiz cards, one luminous lilac checkmark tile, and a few tiny orbital light particles. Midnight navy #11132b backdrop with a subtle cobalt-indigo pool of light. Close art direction, illustration objects clustered in right two thirds, softly fading left edge for blend into dashboard. Refined satin glass and brushed lilac metal surfaces, understated violet rim lighting, strong readable forms, ample breathing room, no typography, no numbers, no labels, no logos, no watermark. The app will lay out all text separately.
```

## Recette de la version initiale

### Réalisé dans le dépôt

- Les projets Flutter et Spring Boot existants ont servi de base. Le cahier des charges v1.1 a guidé les choix de versionnement, de notation, de synchronisation et d’isolation des résultats.
- P0. Comptes et profils, permissions, bibliothèque publique, partage, gestion des quiz, tentative autonome, correction manuelle, groupes, affectations et export CSV. Le direct persiste le salon et les scores et diffuse les transitions par WebSocket.
- P1. Modèle et import Excel avec aperçu et erreurs de ligne. Génération à partir d’un thème ou du texte d’un PDF via un fournisseur configuré. Relecture, modification, rejet et validation explicite avant ajout au brouillon.
- DevOps. PostgreSQL 16, migrations Flyway, Dockerfiles, Compose avec volume et healthchecks, scripts PowerShell et POSIX, données de démonstration activables et workflow GitHub Actions.

## Recette observée

| Scénario | Résultat |
| --- | --- |
| Backend Java 21, PostgreSQL 16.16 | `mvn verify` réussi avec 5 tests et 0 échec. V1 et V2 ont été appliquées sur une base vierge. |
| TA-01 à TA-04 et TA-09 | Publication versionnée, partage privé, accès enseignant isolé, limite de tentatives, score automatique, correction manuelle et export CSV contrôlés par REST. |
| TA-05 à TA-08 | Adhésion au salon, droits de l’hôte, réponse unique, délai et résultat final vérifiés avec REST et WebSocket. |
| TA-10 et TA-11 | Un XLSX invalide fournit le numéro de ligne. Le XLSX corrigé, les suggestions par thème et l’extraction de texte PDF passent par la prévisualisation et l’approbation. Le scénario utilise un fournisseur HTTP de test local. |
| TA-12 | 30 réponses concurrentes et 30 clients WebSocket sur le poste local. p95 de 310 ms entre l’échéance de la question et la réception du classement. |
| Flutter local | Analyse sans diagnostic, 2 tests de widgets réussis et compilation Web release réussie. |
| Flutter dans Chrome | Parcours contre l’API réelle réussi. Le test ouvre un lien privé, passe un QCM et vérifie le score enregistré. |
| Docker Compose | Les trois healthchecks passent avec le Web précompilé. La page de démarrage, la bibliothèque réelle, le JWT, le relais WebSocket Nginx et le volume PostgreSQL ont été vérifiés. |
| Android | APK debug compilé et manifeste vérifié. Le parcours Flutter sur l’émulateur Pixel 7 a ouvert un quiz privé, enregistré la réponse et retrouvé le score via PostgreSQL. |

## Points rencontrés et recette restante

- Docker Desktop était initialement arrêté. Le démarrage a rétabli le moteur. Le débit de téléchargement du SDK Flutter Linux a interrompu la validation complète de la construction Web dans Docker. Les deux Dockerfiles Web passent la validation statique. La variante avec artefact Web précompilé a été exécutée et sert aussi à la CI. Le délai Actuator a été augmenté après un démarrage lent sous pression mémoire.
- Le SDK Android local a installé la plateforme 35 et CMake 3.22.1 nécessaires aux plugins. La recette Android a ensuite réussi contre la même API réelle que Chrome.
- Le fournisseur IA externe peut être configuré avec les variables documentées. La recette avec un fournisseur réel attend une configuration externe.
- Le workflow GitHub Actions est en place. Une exécution sur le dépôt distant reste à observer.
- P2. RAG avancé, paiement, freemium et notifications restent des perspectives.
