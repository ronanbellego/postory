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

## Organisation du travail

Le travail est suivi dans les [issues](https://github.com/ronanbellego/postory/issues), une par ligne des parcours V1 à V3, et sur le board du projet, organisé en colonnes Backlog, Ready, In progress, In review et Done.

Chaque issue porte trois étiquettes :

- la version (`V1`, `V2` ou `V3`), qui correspond aussi à un [jalon](https://github.com/ronanbellego/postory/milestones) daté ;
- le parcours (`P1` à `P14`), numéroté comme dans les user stories, ou `socle` pour le socle technique ;
- la taille (`taille S`, `taille M` ou `taille L`).

Pour prendre une issue : on la passe en In progress, on crée une branche `<numéro>-<description>` (par exemple `23-import-eml`), puis on ouvre une pull request qui la mentionne (`Closes #23`). La carte passe en In review le temps de la relecture, puis en Done une fois les critères d'acceptation cochés et la pull request fusionnée. Personne ne pousse directement sur `master`.

Les règles détaillées (nommage, contrôleurs, services, tests) sont dans [CLAUDE.md](CLAUDE.md), que lisent aussi les assistants de code.
