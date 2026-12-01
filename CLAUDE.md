# Postory

Postory transforme les mails rattachés à un projet (un achat immobilier, une succession…) en tableau de bord partageable : une Timeline, une Bibliothèque de pièces versionnées et un Annuaire des interlocuteurs. Un agent IA lit chaque nouveau mail et propose des mises à jour que l'utilisateur accepte, modifie ou refuse. C'est le projet final du bootcamp Web Development du Wagon.

## Documentation fonctionnelle

Le [wiki](https://github.com/ronanbellego/postory/wiki) fait foi. Avant de coder une fonctionnalité, lire la page qui la décrit :

- [User stories](https://github.com/ronanbellego/postory/wiki/User-stories) : mode d'emploi, [glossaire](https://github.com/ronanbellego/postory/wiki/User-stories#glossaire) et sommaire des quatorze parcours ;
- [Priorisation](https://github.com/ronanbellego/postory/wiki/Priorisation) : ce qui est livré en V1, V2 et V3 ;
- [Parcours utilisateurs](https://github.com/ronanbellego/postory/wiki/Parcours-utilisateurs) : le détail ligne par ligne (une ligne = une issue, étiquettes `P1` à `P14`) ;
- [Maquette écran par écran](https://github.com/ronanbellego/postory/wiki/Maquette-ecran-par-ecran).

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

### Tests

- Minitest, pas RSpec. Les générateurs ne créent pas de fixtures automatiquement (`fixture: false`) : écrire les fixtures utiles à la main dans `test/fixtures`.
- Tests de modèle pour les validations et les règles métier, tests de service pour chaque service, tests d'intégration pour les parcours de contrôleur.
- Un test système (Capybara) par parcours principal une fois l'écran stabilisé. Quand le premier test système existe, remettre le job `system-test` dans la CI.
- Toute nouvelle fonctionnalité arrive avec ses tests dans la même pull request.

## Règles d'équipe

- **Ne jamais pousser sur `master`.** Tout passe par une pull request relue, et la CI doit être verte avant la fusion.
- **Une branche par issue**, nommée `<numéro>-<description>` (par exemple `23-import-eml`). La pull request mentionne l'issue (`Closes #23`).
- **Pas de migration sans prévenir l'équipe.** Annoncer la migration avant de la pousser : elle modifie la base de tout le monde et peut entrer en conflit avec celles des autres. Ne jamais modifier une migration déjà fusionnée ; en créer une nouvelle.
- Ne jamais versionner `config/master.key` ni `.env`.
- Le suivi se fait dans les [issues](https://github.com/ronanbellego/postory/issues) et sur le board du projet (Backlog, Ready, In progress, In review, Done).
