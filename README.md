# Emailia.me

Emailia.me transforme les mails rattachés à un projet en tableau de bord partageable. L'utilisateur relie sa boîte Gmail et associe à chaque projet un ou plusieurs libellés ; Emailia.me importe les mails qui les portent, ceux d'un achat immobilier par exemple, et en tire une chronologie, une bibliothèque de pièces versionnées et un annuaire des interlocuteurs. Un agent IA lit chaque nouveau mail et propose les mises à jour, que l'utilisateur accepte, modifie ou refuse.

Le projet s'appelait Postory ; sa mascotte est Emilia, une pieuvre tricotée. Le nom affiché vient de `config.x.app_name` (helper `app_name`) : ne pas l'écrire en dur. Le code garde le nom technique Postory (module `Postory`, bases `postory_*`, dépôt `ronanbellego/postory`, domaine `postory.invalid` des Message-ID fabriqués), décision du 6 décembre 2026 (#136).

C'est le projet final du bootcamp Web Development du Wagon. L'application a été générée avec [lewagon/rails-templates](https://github.com/lewagon/rails-templates).

## Ce que fait l'application

Le périmètre est découpé en trois versions. Le détail de chaque parcours se trouve dans la [documentation](docs/README.md).

| Version | Échéance | Contenu |
| --- | --- | --- |
| V1 | jeudi 3 décembre | Comptes et projets isolés, connexion de la boîte Gmail et import des mails selon les libellés choisis pour chaque projet, Timeline simple avec les blocs « À faire » et « En attente », Bibliothèque avec versions, Annuaire avec la toile des échanges. |
| V2 | vendredi 4 décembre (démo) | Suggestions de l'agent IA à chaque nouveau mail, questions en langage naturel sur le projet, partage en lecture et en contribution, notifications dans l'application. |
| V3 | semaine du 7 décembre | Brouillons de réponse, saisie manuelle, marqueur d'origine des informations, galerie de vues complémentaires avec la vue Budget achat immo, planning détaillé et journal de bord. |

## Stack

- Ruby 3.3.5 et Rails 8.1
- PostgreSQL
- Devise pour l'authentification
- Hotwire (Turbo et Stimulus) avec importmap, Bootstrap et Simple Form
- Solid Queue, Solid Cache et Solid Cable, dans la même base que l'application
- Active Storage pour les pièces jointes

## Installation

Prérequis : Ruby 3.3.5 et PostgreSQL en local.

```bash
git clone git@github.com:ronanbellego/postory.git
cd postory
bin/setup      # installe les gems, prépare la base et lance le serveur
```

Pour relancer le serveur ensuite :

```bash
bin/dev
```

L'application tourne alors sur http://localhost:3000. La commande `bin/rails db:seed` charge le projet de démonstration de Léa.

## Tests et qualité

```bash
bin/rails test           # tests unitaires et d'intégration
bin/rails test:system    # tests système
bin/rubocop              # style
bin/brakeman --no-pager  # analyse de sécurité
```

La CI lance ces vérifications sur chaque pull request.

## Boîte Gmail de test

Pour essayer l'import Gmail sur une vraie boîte, `lib/test_mailbox` génère des fils de mails fictifs (scénarios YAML dans `lib/test_mailbox/scenarios` : achat d'un appartement, succession) et les importe dans une boîte Gmail de test, sous les libellés `Postory-test/…`, à leur date d'origine (#149). C'est un outil de développement, lancé à la main, jamais dans la CI.

**Préparer le compte de test, une fois :**

1. Créer une boîte Gmail réservée aux essais et l'ajouter aux utilisateurs de test du client OAuth, dans Google Cloud.
2. Dans le même projet Google Cloud, créer un client OAuth de type « Application de bureau » : il accepte le retour sur `http://127.0.0.1:8765`, adresse locale où la tâche `authorize` attend la réponse de Google.
3. Dans `.env` (jamais versionné), renseigner `TEST_MAILBOX_ADDRESS` (l'adresse de la boîte de test), `TEST_MAILBOX_CLIENT_ID` et `TEST_MAILBOX_CLIENT_SECRET`.
4. Lancer `bin/rails test_mailbox:authorize`, ouvrir l'adresse affichée, se connecter avec la boîte de test et accepter. Copier dans `.env` la ligne `TEST_MAILBOX_REFRESH_TOKEN=…` affichée.

L'outil demande l'autorisation `gmail.modify` (importer, créer des libellés, mettre à la corbeille). L'application, elle, ne demande jamais que `gmail.readonly` à ses utilisateurs. L'outil vérifie à chaque fois que le jeton ouvre bien la boîte `TEST_MAILBOX_ADDRESS`, et ne touche à aucune autre.

**Les tâches :**

```bash
bin/rails test_mailbox:generate   # écrit les .eml dans tmp/test_mailbox, sans appeler Google
bin/rails test_mailbox:import     # génère, puis importe ; un mail déjà présent (même Message-ID) n'est pas réimporté
SCENARIOS=demo_du_jour bin/rails test_mailbox:import   # n'importe que les scénarios nommés (séparés par des virgules)
bin/rails test_mailbox:reset      # met à la corbeille les mails des libellés Postory-test/… et supprime ces libellés
                                  # (après confirmation ; CONFIRM=1 pour ne pas la demander)
```

Les scénarios du dossier `scenarios/a_la_demande` ne s'importent que lorsqu'on les nomme : `demo_du_jour` est le mail de la notaire qui décale la signature, importé pendant la démo (#244, #167), daté du moment de l'import. Une pièce jointe d'un scénario est un `.pdf`, un `.docx` (lu par l'extraction de texte) ou une image `.png`.

Ensuite, dans l'application, relier la boîte de test et choisir les libellés `Postory-test/…`, comme le ferait un utilisateur.

## Organisation du travail

Le travail est suivi dans les [issues](https://github.com/ronanbellego/postory/issues), une par ligne des parcours V1 à V3, et sur le board du projet, organisé en colonnes Backlog, Ready, In progress, In review et Done.

Chaque issue porte trois étiquettes :

- la version (`V1`, `V2` ou `V3`), qui correspond aussi à un [jalon](https://github.com/ronanbellego/postory/milestones) daté ;
- le parcours (`P1` à `P14`), numéroté comme dans les user stories, ou `socle` pour le socle technique ;
- la taille (`taille S`, `taille M` ou `taille L`).

Pour prendre une issue : on la passe en In progress, on crée une branche `<numéro>-<description>` (par exemple `23-import-eml`), puis on ouvre une pull request qui la mentionne (`Closes #23`). La carte passe en In review le temps de la relecture, puis en Done une fois les critères d'acceptation cochés et la pull request fusionnée. Personne ne pousse directement sur `master`.

Les règles détaillées (nommage, contrôleurs, services, tests) sont dans [CLAUDE.md](CLAUDE.md), que lisent aussi les assistants de code.
