# Quizora

Quizora permet de créer des quiz, de s’entraîner et d’animer des compétitions en classe. L’application Android et Web partage le même code Flutter. Le serveur Spring Boot utilise PostgreSQL, Flyway, REST et WebSocket.

## Interface et rôles

L’accueil affiche les quiz populaires, puis l’activité, le profil et le classement des dernières compétitions du compte connecté. Le Studio regroupe les brouillons, publications et corrections. L’éditeur permet de prévisualiser les questions et de partager la version publiée. En direct, le chronomètre et le podium utilisent les données du serveur. Le nom affiché dans l’accueil et les salons provient du profil. La recette Flutter se connecte avec le nom **Othmane Alami**.

L’inscription publique propose Participant et Créateur. L’API refuse une demande de rôle Enseignant. Seul un opérateur ayant accès à la base peut attribuer ce rôle à une personne dont l’identité a été vérifiée. Les routes pédagogiques vérifient le rôle conservé en base, y compris si un ancien jeton revendique encore ce rôle. Les comptes existants sont conservés. Les attributions d’avant la correction peuvent être revues avec la procédure d’administration dans l’architecture.

## Installation et démarrage sur un autre PC

Installez Docker Desktop sous Windows ou macOS, ou Docker Engine avec le plugin Compose sous Linux. Utilisez Compose 2.17 ou supérieur avec BuildKit. Sous Windows, lancez les commandes depuis PowerShell 7. Sous Linux et macOS, les scripts utilisent `sh` et `openssl`. Ouvrez un terminal à la racine du dossier Quizora et démarrez le moteur Docker. [Installation de Docker](https://docs.docker.com/get-docker/) · [Contextes de build Compose](https://docs.docker.com/reference/compose-file/build/#additional_contexts)

Le démarrage standard compile les images dans Docker. Au premier lancement, le script crée `.env` avec un mot de passe PostgreSQL et une clé JWT générés localement. Pour réutiliser une installation, conservez son `.env` et le même projet Compose.

```powershell
docker version
docker compose version
pwsh -File scripts/start.ps1
```

Sous Linux ou macOS, utilisez le script POSIX.

```sh
docker version
docker compose version
sh scripts/start.sh
```

Avec Flutter **3.47.8** installé sur l’hôte, le mode précompilé résout les dépendances avec le fichier de verrouillage, compile le Web localement et assemble l’image Nginx. [Installation de Flutter](https://docs.flutter.dev/install)

```powershell
pwsh -File scripts/start.ps1 -PrebuiltWeb
```

```sh
sh scripts/start.sh --prebuilt-web
```

Ouvrez [Quizora](http://localhost:8080). Pour utiliser le port `19083` d’une installation locale, renseignez `QUIZORA_WEB_PORT=19083` et `QUIZORA_ALLOWED_ORIGINS=http://localhost:19083,http://127.0.0.1:19083` dans `.env`, puis relancez le script. Les commandes ci-dessous utilisent le port par défaut. Remplacez `8080` par le port configuré. Sous Windows, utilisez `curl.exe` si `curl` est un alias PowerShell.

```sh
docker compose ps
docker compose exec -T api curl -fsS http://localhost:8081/actuator/health
curl -fsSI http://localhost:8080/
curl -fsSI http://localhost:8080/main.dart.js
curl -fsS http://localhost:8080/api/library
docker compose logs -f api
```

`docker compose stop` arrête les services en conservant les conteneurs et le volume `quizora_db`. `docker compose start` les relance. Après le démarrage, `docker compose ps` indique leur état de santé. Pour actualiser uniquement le Web sur une installation précompilée déjà démarrée, exécutez les commandes suivantes depuis la racine. [Mise à jour ciblée avec Docker Compose](https://docs.docker.com/compose/how-tos/production/)

```sh
cd frontend
flutter pub get --enforce-lockfile
flutter build web --release --no-pub --no-web-resources-cdn
cd ..
docker compose -f compose.yaml -f compose.prebuilt.yaml config --quiet
docker compose -f compose.yaml -f compose.prebuilt.yaml build web
docker compose -f compose.yaml -f compose.prebuilt.yaml up -d --no-deps --no-build --wait --wait-timeout 180 web
docker compose -f compose.yaml -f compose.prebuilt.yaml ps
```

Pour activer les données de démonstration sur une base locale, renseigner `QUIZORA_DEMO_PASSWORD` dans `.env` avec un mot de passe de 10 caractères minimum. Relancer Compose et se connecter avec `enseignant@demo.quizora.test` ou `participant@demo.quizora.test`. Le groupe et ses quiz sont créés par les mêmes services que ceux utilisés par l’application. La participation et les résultats proviennent des actions des utilisateurs. Le mot de passe fourni au premier démarrage reste le mot de passe des comptes tant qu’il n’est pas modifié dans une procédure d’administration.

## Développement

- Java 21 et Maven 3.9+ pour le backend.
- Flutter 3.47.8 et Dart 3.13.7. Pour Android, installer les plateformes SDK 35 et 36, le NDK 28.2.13676358 et CMake 3.22.1.
- PostgreSQL 16 dans Compose et en intégration continue. Pour lancer le backend hors Compose, créer une base dédiée et fournir `SPRING_DATASOURCE_URL`, `SPRING_DATASOURCE_USERNAME`, `SPRING_DATASOURCE_PASSWORD` et `QUIZORA_JWT_SECRET` (au moins 32 octets).
- Le backend écoute sur le port 8081. Flyway applique les migrations et Hibernate valide le schéma. L’état du serveur est disponible à `/actuator/health`.

```sh
mvn -f backend/pom.xml spring-boot:run
```

Pour Chrome en développement, autoriser `http://localhost:3000` côté serveur.

```sh
cd frontend
flutter pub get
flutter run -d chrome --web-port=3000 --dart-define=QUIZORA_API_ORIGIN=http://localhost:8081
```

Pour un émulateur Android, `10.0.2.2` pointe vers l’hôte. Pour un appareil USB, utiliser `adb reverse tcp:8080 tcp:8080` et préciser une origine API `http://localhost:8080` en build debug. Les versions Android de distribution doivent définir une origine HTTPS. Utiliser `QUIZORA_WEB_ORIGIN` lorsque le lien public de partage diffère de l’origine API, notamment sur Android.

```sh
flutter run -d emulator-5554 --dart-define=QUIZORA_API_ORIGIN=http://10.0.2.2:8080 --dart-define=QUIZORA_WEB_ORIGIN=http://localhost:8080
```

## Parcours

1. S’inscrire comme Créateur ou se connecter avec un compte Enseignant habilité. Ouvrir le Studio, créer un quiz et cocher toutes les bonnes réponses des QCM avant de publier.
2. Ouvrir le quiz depuis la bibliothèque ou saisir son code. Se connecter comme Participant pour enregistrer les réponses, terminer la tentative et retrouver le résultat dans Activité. Pour une réponse ouverte, revenir au Studio du propriétaire et noter la réponse dans la file de correction.
3. Pour le direct, publier un quiz composé de QCM, ouvrir un salon depuis le Studio et transmettre son code. Les participants authentifiés rejoignent via En direct. L’hôte démarre, puis avance après chaque affichage des scores.
4. Avec le rôle Enseignant, ouvrir Groupes depuis le Studio, ajouter un apprenant par son e-mail et lui assigner un quiz publié. L’apprenant le retrouve dans Activité. Le suivi et l’export CSV se trouvent sur la page du groupe.

## Assistance à la création

Dans le Studio, ouvrez **Importer ou générer** depuis un quiz enregistré. Téléchargez le modèle Excel, remplissez sa première feuille et importez le fichier. Le champ `corrects` contient les positions à partir de 1, par exemple `1,3`. Les erreurs indiquent les numéros de ligne. Une fois l’aperçu valide, relisez ou modifiez les questions, puis validez leur ajout au brouillon.

Pour la génération, renseignez `QUIZORA_AI_ENDPOINT` (URL HTTPS complète d’une API compatible `/v1/chat/completions` avec mode JSON), `QUIZORA_AI_API_KEY` et `QUIZORA_AI_MODEL` dans l’environnement ou `.env`. Par thème ou PDF, un auteur choisit la langue, la difficulté et 1 à 10 questions. Le PDF doit contenir du texte sélectionnable. Les fichiers sont limités à 5 Mio. Le fournisseur reçoit un extrait des 20 premières pages, limité à 20 000 caractères. Le service conserve le nom du fichier comme provenance et n’enregistre ni le PDF ni son texte dans PostgreSQL. Relisez, modifiez ou écartez les propositions, puis validez l’ajout. La publication reste une opération du Studio.

## Tests locaux

```sh
mvn -B -ntp -f backend/pom.xml verify
cd frontend
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test test_driver
flutter analyze --no-pub
flutter test --no-pub
flutter build web --release --no-pub --no-web-resources-cdn
```

Sous Linux avec Chrome, `flutter test --no-pub --platform chrome` exécute aussi les widgets dans le navigateur. Le lanceur de widgets Chrome du SDK a renvoyé des erreurs CanvasKit sous Windows pendant la recette. La recette Web ChromeDriver ci-dessous couvre les parcours avec le serveur réel.

Pour la suite HTTP/WebSocket Java, démarrez une base PostgreSQL 16 dédiée en mémoire. Les valeurs ci-dessous servent uniquement à la recette locale. Depuis la racine du projet, exécutez la commande `pg_isready` jusqu’à ce que le serveur accepte les connexions. Sous Windows, utilisez un terminal dédié et fermez-le après les tests pour écarter ces variables de la session de démarrage de Quizora.

```sh
docker run -d --name quizora-test-db --tmpfs /var/lib/postgresql/data -p 127.0.0.1:15432:5432 -e POSTGRES_DB=quizora_test -e POSTGRES_USER=quizora -e POSTGRES_PASSWORD=quizora-ci-only postgres:16
docker exec quizora-test-db pg_isready -h 127.0.0.1 -U quizora -d quizora_test
```

```powershell
$env:SPRING_DATASOURCE_URL = 'jdbc:postgresql://127.0.0.1:15432/quizora_test'
$env:SPRING_DATASOURCE_USERNAME = 'quizora'
$env:SPRING_DATASOURCE_PASSWORD = 'quizora-ci-only'
$env:QUIZORA_JWT_SECRET = 'integration-only-signing-key-quizora-ci'
$env:QUIZORA_INTEGRATION = 'true'
mvn -B -ntp -f backend/pom.xml verify
```

```sh
SPRING_DATASOURCE_URL=jdbc:postgresql://127.0.0.1:15432/quizora_test \
SPRING_DATASOURCE_USERNAME=quizora SPRING_DATASOURCE_PASSWORD=quizora-ci-only \
QUIZORA_JWT_SECRET=integration-only-signing-key-quizora-ci QUIZORA_INTEGRATION=true \
mvn -B -ntp -f backend/pom.xml verify
```

Après la suite, exécutez `docker stop quizora-test-db` puis `docker rm quizora-test-db`. La suite applique Flyway à sa base dédiée. Le workflow [Quizora CI](.github/workflows/ci.yml) prévoit les tests Maven et Flutter, les builds Web et APK debug, la validation des deux images Web et une recette ChromeDriver contre la pile conteneurisée.

Définir également `QUIZORA_LOAD_TEST=true` pour mesurer le délai de réception du classement WebSocket par 30 joueurs. Le scénario IA réel est facultatif et ne s’exécute qu’avec `QUIZORA_AI_LIVE_TEST=true` et un fournisseur configuré dans l’environnement de recette.

La recette Flutter crée des comptes, des quiz et des résultats. Réservez les deux commandes suivantes à une instance Quizora de test avec sa propre base. La recette couvre le quiz privé et son historique, l’inscription Créateur et la publication dans le Studio, ainsi que la connexion au salon WebSocket, l’envoi d’une réponse et le podium. Sur Android, précisez l’identifiant de votre émulateur et l’origine de l’API de test.

```sh
flutter test integration_test/real_api_test.dart -d emulator-5554 --dart-define=QUIZORA_API_ORIGIN=http://10.0.2.2:8080
```

Sur Web, démarrer ChromeDriver sur le port 4444 et autoriser l’origine `http://localhost:3000` côté API. [Guide Flutter des tests d’intégration](https://docs.flutter.dev/testing/integration-tests).

```sh
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/real_api_test.dart -d web-server --web-port=3000 --dart-define=QUIZORA_API_ORIGIN=http://localhost:8081
```

## Exploitation et production

- `.env.example` documente les variables. Fournissez `POSTGRES_PASSWORD` et une `QUIZORA_JWT_SECRET` d’au moins 32 octets. Conservez `.env` dans un emplacement protégé. Laissez `QUIZORA_DEMO_PASSWORD` vide en production et renseignez les trois variables `QUIZORA_AI_*` uniquement si le fournisseur est activé.
- Compose publie le Web sur l’interface de bouclage. Pour une mise en ligne, placez un proxy HTTPS devant ce port et transmettez les mises à niveau WebSocket de `/ws/live`. Renseignez les origines HTTPS exactes autorisées dans `QUIZORA_ALLOWED_ORIGINS`. La santé Spring Boot se lit dans le conteneur `api`, et le healthcheck Web vérifie la page et les deux scripts de démarrage Flutter.
- Sauvegardez PostgreSQL avant une migration. Depuis la racine, `docker compose exec -T db sh -c 'pg_dump -Fc -U "$POSTGRES_USER" -d "$POSTGRES_DB" -f /tmp/quizora.dump'` produit une archive, puis `docker compose cp db:/tmp/quizora.dump ./quizora.dump` la copie sur l’hôte. Protégez l’archive et testez `pg_restore` dans une base distincte.
- Avec le SDK Android configuré, exécutez `flutter build apk --debug --no-pub` depuis `frontend`. Configurez la signature de distribution et une origine API HTTPS avant de distribuer un APK de production.

- [Architecture et contrat API](docs/ARCHITECTURE.md)
- [Progression et résultats réels](docs/PROGRESSION.md)
- [Cahier des charges v1.1](docs/Cahier_des_charges_Quizora_v1_1.pdf)
