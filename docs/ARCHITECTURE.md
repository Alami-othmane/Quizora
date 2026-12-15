# Architecture technique

Flutter consomme une API REST JSON et un WebSocket JSON Spring Boot. Nginx fournit les fichiers Web et relaie les deux protocoles sur la même origine. Android utilise les mêmes écrans et le même contrat. PostgreSQL est la source de vérité. Flyway applique les migrations au démarrage.

```mermaid
flowchart LR
    Web[Flutter Web] --> Nginx
    Android[Flutter Android] --> Nginx
    Nginx -->|REST et WebSocket| Spring[Spring Boot]
    Spring -->|JPA et Flyway| PG[(PostgreSQL)]
```

## Modules Spring et invariants

| Module | Responsabilité |
| --- | --- |
| `account` | Profil, BCrypt, JWT HS256 de deux heures, permissions de rôle |
| `quiz` | Brouillons, validation de publication, versions immuables, bibliothèque et partage |
| `attempt` | Tentatives, réponses sauvegardées, échéance et correction |
| `group` | Groupes, affectations, suivi et export |
| `live` | Salons, sessions, scores, notifications WebSocket après validation des transactions |
| `assistance` | Prévisualisation Excel, extraction de PDF, fournisseur IA et validation humaine |
| `demo` | Initialisation facultative de comptes et de quiz locaux |

Une version publiée fige questions, choix, réponses et barème. Les tentatives, affectations et sessions conservent cette version après republication ou dépublication. Les tentatives autonomes sont comptées par participant et quiz, ou par affectation. Une tentative active est reprise. À échéance, le serveur clôt les réponses déjà enregistrées. Les QCM acceptent plusieurs réponses exactes avec égalité des ensembles et un barème fixe par question. Un résultat comportant des réponses ouvertes à corriger affiche un score provisoire.

Participant et Créateur sont proposés à l’inscription. Enseignant est attribué par un opérateur après vérification de l’identité. Le JWT et le rôle courant en base sont contrôlés pour les routes de gestion des groupes et des résultats. Les permissions liées à une ressource reposent sur la propriété ou l’appartenance à un groupe/salon. Un quiz privé est accessible par son code, une affectation ou son propriétaire. Un lien de partage contient donc un code à transmettre aux personnes autorisées. La bibliothèque affiche exclusivement les versions publiques. La popularité correspond au nombre de tentatives soumises, avec départage par date de publication puis identifiant.

En direct, la première version exige un compte et des QCM. La session est persistée dans PostgreSQL. Les verrous de ligne et la contrainte unique empêchent les doubles réponses. Le serveur utilise son horloge pour les échéances. Les réponses exactes valent entre 500 et 1 000 points selon le temps écoulé. Les réponses incorrectes valent zéro. Les ex æquo partagent leur rang. Le classement d’une question est révélé à sa clôture. Le serveur garde les versions et résultats dans PostgreSQL, et la diffusion WebSocket s’effectue dans l’instance qui gère les connexions. La configuration Compose exécute une réplique API.

## Administration du rôle Enseignant

Ouvrir une session `psql` autorisée sur la base cible. Dans Compose, la commande suivante réutilise la configuration existante.

```sh
docker compose exec db sh -c 'exec psql -U "$POSTGRES_USER" -d "$POSTGRES_DB"'
```

Lister les attributions existantes et vérifier leur provenance avant de changer un rôle. L’adresse dans l’exemple doit être celle du compte dont l’identité a été vérifiée.

```sql
SELECT id, email, role FROM accounts WHERE role = 'TEACHER' ORDER BY email;
\set verified_email 'compte-verifie@example.org'
UPDATE accounts
SET role = 'TEACHER'
WHERE email = lower(:'verified_email') AND role IN ('PARTICIPANT', 'CREATOR')
RETURNING id, role;
```

Le compte se reconnecte pour obtenir un JWT reflétant son nouveau rôle. Pour retirer le droit Enseignant, attribuer le rôle approprié au compte vérifié. Le prochain accès aux routes pédagogiques est alors refusé avec l’ancien JWT.

## Contrat REST

Les appels protégés utilisent `Authorization: Bearer <token>`. Sauf indication contraire, les entrées et sorties sont en JSON. Les index de choix et de question commencent à zéro. Les dates sont UTC au format ISO 8601. Les erreurs de validation et erreurs métier utilisent les statuts HTTP et les détails de problème.

| Route sous `/api` | Verbe | Usage |
| --- | --- | --- |
| `/auth/register`, `/auth/login` | POST | Profil et JWT |
| `/profile` | GET, PUT | Lecture et nom affiché du compte |
| `/library` | GET | Bibliothèque publique. Paramètres `q`, `subject`, `difficulty`, `popular`, `page` |
| `/library/share/{code}` | GET | Résumé par code |
| `/quizzes` | GET, POST | Liste des brouillons du créateur et création |
| `/quizzes/{id}` | PUT | Modification du brouillon |
| `/quizzes/{id}/publication` | POST, DELETE | Publication ou dépublication |
| `/quizzes/{id}/attempts` | POST | Démarrage ou reprise. Corps avec `code` ou `assignmentId` si applicable |
| `/attempts`, `/attempts/{id}` | GET | Historique et détail |
| `/attempts/{id}/answers/{index}` | PUT | Enregistrement de `choices` ou de `text` |
| `/attempts/{id}/submit` | POST | Soumission idempotente des réponses enregistrées |
| `/reviews`, `/reviews/{id}` | GET | File et détail de correction du propriétaire |
| `/reviews/{id}/{index}` | PUT | Note et commentaire par réponse ouverte |
| `/groups` | GET, POST | Groupes de l’enseignant |
| `/groups/{id}/members`, `/groups/{id}/assignments` | POST | Ajout par e-mail et affectation d’une version publiée |
| `/assignments` | GET | Quiz affectés à l’apprenant |
| `/groups/{id}/results`, `/groups/{id}/results.csv` | GET | Résultats des tentatives affectées et CSV |
| `/live` | GET, POST | Historique et création de salon |
| `/live/join`, `/live/{id}/next`, `/live/{id}/cancel` | POST | Rejoindre, avancer, annuler |
| `/live/{id}` | GET | État du salon réservé aux participants et à l’hôte |
| `/live/{id}/answers` | POST | Soumission de l’index de question et des choix |
| `/assistance`, `/assistance/excel/template` | GET | Disponibilité de l’IA et téléchargement du modèle |
| `/assistance/excel/preview` | POST multipart | Lecture de `file`, aperçu et erreurs par ligne |
| `/assistance/ai/theme`, `/assistance/ai/pdf` | POST | Génération avec `count`, `difficulty`, `language` et `theme` (JSON) ou `file` (multipart) |
| `/assistance/proposals/{id}/approve` | POST | Validation par l’auteur avec `quizId` et les questions relues |

## Contrat WebSocket

Le client se connecte à `/ws/live` et envoie un objet avec `roomId` et `token`. Le serveur vérifie le JWT et l’accès au salon. Il envoie un objet `{"type":"room","room":{…}}` à l’abonnement puis à chaque changement d’état ou inscription. Le message comprend une révision croissante, l’heure du serveur, la durée assignée à la question et son échéance et le classement visible. Le client peut rouvrir la connexion avec le même compte. Le serveur émet un message `heartbeat` toutes les 20 secondes.

## Assistance

Apache POI lit le classeur .xlsx avec des limites de taille et de nombre d’entrées. PDFBox extrait un volume borné de texte. L’intégration IA est facultative et traite le document comme une donnée du modèle, puis valide le schéma et les contraintes métier de chaque question. Une proposition non validée expire après 24 h. L’approbation associe la provenance à l’auteur et au quiz, puis ajoute les questions au brouillon dans une transaction. Une version déjà publiée conserve son contenu jusqu’à une nouvelle publication. [Apache POI](https://poi.apache.org/download.html) · [Apache PDFBox](https://pdfbox.apache.org/download.html).

## DevOps

Compose attend le healthcheck PostgreSQL avant de lancer l’API et le healthcheck Actuator avant de lancer le Web. Les données sont sur le volume `quizora_db`. La CI exécute les tests Java sur PostgreSQL, les tests et l’analyse Flutter, les compilations et un démarrage Compose qui réutilise l’artefact Web compilé. Un scénario Chrome exerce le parcours utilisateur contre cette API conteneurisée. Le démarrage local expose uniquement Nginx sur la boucle locale.
