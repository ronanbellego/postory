# Emailia.me

Emailia.me transforme les mails rattachés à un projet (un achat immobilier, une succession…) en tableau de bord partageable : une Timeline, une Bibliothèque de pièces versionnées et un Annuaire des interlocuteurs. Un agent IA lit chaque nouveau mail et propose des mises à jour que l'utilisateur accepte, modifie ou refuse. C'est le projet final du bootcamp Web Development du Wagon.

Le projet s'appelait Postory ; sa mascotte est Emilia, une pieuvre tricotée. Le nom affiché vient de `config.x.app_name` (helper `app_name`) : ne pas l'écrire en dur. Le code garde le nom technique Postory (module `Postory`, bases `postory_*`, dépôt `ronanbellego/postory`, domaine `postory.invalid` des Message-ID fabriqués), décision du 6 décembre 2026 (#136).

## Documentation fonctionnelle

La documentation est dans le dossier [`docs/`](docs/README.md), versionné avec le code ; le [wiki](https://github.com/ronanbellego/postory/wiki) en est la version publiée. Avant de coder une fonctionnalité, lire la page qui la décrit :

- [`docs/user-stories.md`](docs/user-stories.md) : mode d'emploi, glossaire et sommaire des quatorze parcours ;
- [`docs/priorisation.md`](docs/priorisation.md) : ce qui est livré en V1, V2 et V3 ;
- [`docs/parcours-utilisateurs.md`](docs/parcours-utilisateurs.md) : le détail ligne par ligne (une ligne = une issue, étiquettes `P1` à `P14`) ;
- [`docs/maquette-ecran-par-ecran.md`](docs/maquette-ecran-par-ecran.md) : chaque écran de la maquette V4 ;
- [`docs/schema-base-de-donnees.md`](docs/schema-base-de-donnees.md) : les tables, les choix de conception et les ajouts prévus en V2 et V3.

Une pull request qui change un comportement décrit dans `docs/` met la page à jour dans la même pull request. Après la fusion, reporter le changement dans le wiki.

Utiliser les termes du glossaire, dans le code comme dans l'interface : projet, mail rattaché, agent, suggestion, vue native (Timeline, Bibliothèque, Annuaire), vue complémentaire, membre invité, lien de partage, marqueur d'origine, journal d'audit. En cas de doute sur le sens d'un terme, le glossaire tranche.

## Stack

Application générée avec le [template Le Wagon devise](https://github.com/lewagon/rails-templates).

| Couche | Outils |
| --- | --- |
| Langage et framework | Ruby 3.3.5, Rails 8.1 |
| Base de données | PostgreSQL (15 en local) |
| Authentification | Devise 5 (modèle `User`) |
| Front | Hotwire (Turbo 2, Stimulus 1.3) avec importmap, Bootstrap 5.3, Simple Form 5, Font Awesome 6 |
| Styles | Sprockets avec Sass (`sassc-rails`), feuilles de style du Wagon dans `app/assets/stylesheets` |
| Tâches de fond, cache, websockets | Solid Queue, Solid Cache, Solid Cable |
| Tests | Minitest, Capybara pour les tests système |
| Qualité | RuboCop (config du Wagon), Brakeman, bundler-audit |
| Déploiement | Kamal |

Ne pas changer de version de Ruby ni ajouter de gem ou de dépendance JavaScript sans en parler à l'équipe : chaque changement doit être installé sur toutes les machines.

## Modèle de données

Le schéma complet et ses justifications sont dans [`docs/schema-base-de-donnees.md`](docs/schema-base-de-donnees.md) ; `db/schema.rb` fait foi en cas d'écart. Les règles à connaître avant d'y toucher :

- **Onze tables métier** : `users`, `mail_accounts`, `projects`, `memberships`, `emails`, `mailbox_messages`, `project_emails`, `project_labels`, `contacts`, `documents`, `events`. L'agent (V2) ajoute `email_analyses`, `suggestions` et `thread_readings`.
- **L'agent lit des fils de conversation, pas des mails** : rattacher un mail ne lance aucune analyse. Passer par `ProjectReading` (fils à lire d'un projet, lecture initiale ou au fil de l'eau) ; une analyse porte le projet qui lui sert de contexte (`email_analyses.project_id`). Voir « Lecture des conversations par l'agent » dans `docs/schema-base-de-donnees.md`.
- **Accès aux projets** : uniquement par `memberships` (rôle `owner` en V1). Charger un projet par `current_user.projects`, jamais par `Project.find`.
- **Un mail n'est stocké qu'une fois** (`message_id` unique) et se rattache à un ou plusieurs projets par `project_emails`. Le rattachement suit les libellés Gmail associés au projet (`project_labels`, identifiés par leur identifiant Gmail, jamais par leur nom) ; voir « Import Gmail par libellés » dans `docs/schema-base-de-donnees.md`. Un rattachement retiré à la main garde sa ligne avec `project_emails.removed_at` : `project.emails` ne renvoie que les rattachements en vigueur, ne pas refiltrer. `project_emails.source` vaut `label` (import Gmail) ou `file` (par défaut). Les identifiants Gmail d'un mail et ses libellés sont propres à chaque boîte : ils vivent dans `mailbox_messages` (une ligne par couple mail / boîte), jamais dans `emails`. La synchronisation ne retire jamais de mail : retirer un libellé d'un projet, ou l'enlever dans Gmail, arrête seulement l'import de ses nouveaux mails ; seul « Retirer de ce projet » (`removed_at`) écarte un mail. `emails.mail_account_id` n'est que la boîte qui a importé le mail en premier : ne pas s'en servir pour savoir quelles boîtes l'ont reçu.
- **Adresses** : pas de table d'adresses ni de participants. L'expéditeur est dans `emails.from_address`, les destinataires et les copies dans les tableaux PostgreSQL `to_addresses` et `cc_addresses` (index GIN). Toutes les adresses passent par `normalizes` (minuscules, sans espaces). Les mails d'un contact se cherchent par `from_address = :a OR to_addresses @> ARRAY[:a]::varchar[] OR cc_addresses @> ARRAY[:a]::varchar[]` ; regrouper ces requêtes, et celles qui utilisent `unnest`, dans des méthodes des modèles `Email` et `Contact`.
- **Contacts** : propres à chaque projet, retrouvés par leur adresse ; l'organisation est un texte libre (`contacts.organization`). Un contact tiré des en-têtes entre dans l'Annuaire sans validation (#253) ; l'Annuaire et ce qui en dépend ne montrent que `Contact.accepted`, pour écarter les contacts refusés avant #253.
- **`events`** porte deux types (`Event::KINDS`) : `event` (un fait daté ou une période) et `task` (une tâche, avec `status` : `open` ou `done`). Il n'y a pas d'autre sorte de tâche : les attentes (titre « Attente : … ») ont été retirées en décembre 2026, `rake events:remove_waiting_prefix` convertit les anciennes. La phase est un texte libre. L'échéance d'une tâche est `ends_on`, à défaut `starts_on` (`Event#due_on`). La réception d'un mail n'est jamais recopiée dans `events` : la Timeline affiche ensemble les mails et les événements.
- **`documents`** : une ligne par version. Une nouvelle version porte dans `original_id` l'identifiant de la première version de la pièce (jamais celui de la version précédente) ; la première version a un `original_id` vide. La version en vigueur est la plus récente (`received_at`) parmi les versions acceptées : une pièce jointe importée est en attente (`documents.status`), et la Bibliothèque comme la recherche ne montrent que des pièces acceptées (`Document.in_library`, `Document.accepted`). Voir « Validation des pièces jointes » dans `docs/schema-base-de-donnees.md` (#172).
- **Effacement (#165)** : effacer un mail passe toujours par `EmailEraser` (jamais `email.destroy` seul), qui garde le mail qu'un autre projet rattache, efface pièces et lectures de l'agent, et note son empreinte dans `erased_messages` pour que l'import Gmail ne le ramène pas. Supprimer un projet ou un compte passe par `ProjectEraser` et `AccountEraser`, en arrière-plan ; seul `AccountEraser` détruit directement les mails qui restent à l'utilisateur, puisque le compte disparaît avec eux. L'empreinte est notée pour chaque utilisateur qui avait reçu le mail : un autre compte peut toujours l'importer. Un compte en cours de suppression (`users.erasing_at`) n'accepte plus de connexion et ses boîtes ne sont plus synchronisées. Voir « Effacement des données » dans `docs/schema-base-de-donnees.md`.
- **`mail_accounts`** porte la boîte Gmail reliée par l'utilisateur, source des mails depuis la V1 ; les jetons sont chiffrés par `encrypts`.
- Les valeurs autorisées sont des constantes des modèles (`Event::KINDS`, `MailAccount::STATUSES`…) ; les réutiliser plutôt que de réécrire les chaînes.

## Commandes utiles

```bash
bin/setup                       # installe les gems, prépare la base, lance le serveur
bin/dev                         # lance le serveur sur http://localhost:3000
bin/rails db:prepare            # crée la base et joue les migrations
bin/rails test                  # tests unitaires et d'intégration
bin/rails test test/models/user_test.rb   # un seul fichier
bin/rails test:system           # tests système
bin/rubocop                     # style (bin/rubocop -a pour corriger)
bin/brakeman --no-pager         # analyse de sécurité
bin/bundler-audit               # failles connues dans les gems
```

La CI (`.github/workflows/ci.yml`) lance Brakeman, bundler-audit, `importmap audit`, RuboCop et les tests sur chaque pull request. Lancer au minimum `bin/rubocop` et `bin/rails test` avant de pousser.

## Conventions

### Nommage

- Code en anglais (classes, méthodes, tables, colonnes) ; textes de l'interface, commits, issues et pull requests en français.
- Les termes du glossaire ont une traduction fixe dans le code ; la reprendre plutôt que d'en inventer une. Si un terme n'a pas encore d'équivalent dans le code, choisir une traduction et la signaler dans la pull request.
- Conventions Rails : modèles au singulier (`Project`), contrôleurs et tables au pluriel (`ProjectsController`, `projects`).

### Contrôleurs

- Contrôleurs REST, limités aux sept actions standard (`index`, `show`, `new`, `create`, `edit`, `update`, `destroy`). Pour une action qui sort de ce cadre, créer une ressource dédiée plutôt qu'une action sur mesure.
- Tous les contrôleurs exigent une connexion (`before_action :authenticate_user!` dans `ApplicationController`). Une page publique le déclare explicitement avec `skip_before_action`.
- Chaque utilisateur ne voit que ses projets : charger les enregistrements à partir de `current_user` (ou des projets partagés avec lui), jamais par un simple `find` sur l'identifiant.
- Paramètres filtrés dans une méthode privée `*_params`.
- Contrôleurs courts : la logique métier va dans les modèles ou dans les services.

### Services

- La logique qui dépasse un modèle (analyse d'un mail, appel à l'agent IA, import d'un fichier .eml) va dans `app/services`.
- Un service fait une seule chose, porte un nom qui dit ce qu'il fait (`EmailImporter`, `SuggestionBuilder`) et expose une méthode publique `call`.
- Les traitements longs (lecture d'un mail par l'agent, import) passent par un job Active Job, exécuté par Solid Queue, qui appelle le service.

### Styles

- Le design suit les [Human Interface Guidelines d'Apple](https://developer.apple.com/design/human-interface-guidelines/color) : une seule page de fond blanche, le contenu posé directement dessus (pas de tuiles ni de cadres superflus), et le Liquid Glass réservé aux éléments qui flottent au-dessus (barre du haut, barre de conversation, bouton « + », menus, panneau latéral). Ce qu'on consulte par-dessus une vue (mail, pièce, tâche ou événement, mails d'un contact) s'ouvre dans le panneau latéral en verre (gabarit `projects/layout/_side_panel`, classe `.ps-side`) : il part du bord gauche des onglets et les masque, se ferme par le bouton rond à sa gauche ou par un clic hors du panneau, propose « Retour » sous ce bouton quand on y a ouvert un autre élément, et son titre reste en haut quand on fait défiler ; les formulaires restent des feuilles centrées (`.ps-dialog`).
- Couleurs, police et rayons sont des variables CSS définies dans `app/assets/stylesheets/config/_apple.scss`, nommées par rôle comme chez Apple (`--ps-label`, `--ps-label-secondary`, `--ps-separator`, `--ps-fill-*`, `--ps-accent-strong`, `--ps-danger`…). Ne jamais écrire de couleur en dur dans un composant ; pour une couleur système ou sa teinte, utiliser `ps-color(blue)` ou `ps-color(blue, 12%)`.
- Texte et petits éléments colorés : la variante « contraste renforcé » (`ps-color(red-text)`), pour un contraste d'au moins 4,5:1. Le bleu (accent) est réservé à ce qui se clique.
- Police système (`var(--ps-font)` : SF Pro sur les appareils Apple), aucune police externe. Clair ou sombre selon le réglage du système (#134) : le bloc `prefers-color-scheme: dark` de `_apple.scss` redéfinit les variables. Un bouton plein prend `--ps-accent-fill` (texte blanc), pas `--ps-accent-strong` (texte et liens) ; un texte posé sur une couleur claire en mode sombre (vert, gris) prend `--ps-bg`, qui s'inverse avec le mode.
- sassc ne lit pas la syntaxe `rgb(0 0 0 / 12%)` dans une déclaration : écrire `rgba(0, 0, 0, 0.12)`.

### Tests

- Minitest, pas RSpec. Les générateurs ne créent pas de fixtures automatiquement (`fixture: false`) : écrire les fixtures utiles à la main dans `test/fixtures`.
- Tests de modèle pour les validations et les règles métier, tests de service pour chaque service, tests d'intégration pour les parcours de contrôleur.
- Un test système (Capybara) par parcours principal une fois l'écran stabilisé. Quand le premier test système existe, remettre le job `system-test` dans la CI.
- Toute nouvelle fonctionnalité arrive avec ses tests dans la même pull request.

## Règles d'équipe

- **Ne jamais pousser sur `master`.** Tout passe par une pull request relue, et la CI doit être verte avant la fusion.
- **Une branche par issue**, nommée `<numéro>-<description>` (par exemple `23-import-eml`). La pull request mentionne l'issue (`Closes #23`).
- **Pas de migration sans prévenir l'équipe.** Annoncer la migration avant de la pousser : elle modifie la base de tout le monde et peut entrer en conflit avec celles des autres. Ne jamais modifier une migration déjà fusionnée ; en créer une nouvelle. Une migration met à jour `docs/schema-base-de-donnees.md` dans la même pull request.
- Ne jamais versionner `config/master.key` ni `.env`.
- Le suivi se fait dans les [issues](https://github.com/ronanbellego/postory/issues) et sur le board du projet (Backlog, Ready, In progress, In review, Done).
