# Postory

Postory transforme les mails rattachés à un projet en tableau de bord partageable. On y transfère les mails d'un dossier, un achat immobilier par exemple, et l'application en tire une chronologie, une bibliothèque de pièces versionnées et un annuaire des interlocuteurs. Un agent IA lit chaque nouveau mail et propose les mises à jour, que l'utilisateur accepte, modifie ou refuse.

C'est le projet final du bootcamp Web Development du Wagon.

## Ce que fait l'application

Le périmètre est découpé en trois versions. Le détail de chaque parcours se trouve dans les [user stories du wiki](https://github.com/ronanbellego/postory/wiki/User-stories).

| Version | Échéance | Contenu |
| --- | --- | --- |
| V1 | jeudi 3 décembre | Comptes et projets isolés, réception des mails à l'adresse de chaque projet, import de fichiers .eml, mails à trier, Timeline simple avec les blocs « À faire » et « En attente », Bibliothèque avec versions, Annuaire avec la toile des échanges. |
| V2 | vendredi 4 décembre (démo) | Suggestions de l'agent IA à chaque nouveau mail, questions en langage naturel sur le projet, partage en lecture et en contribution, notifications dans l'application. |
| V3 | semaine du 7 décembre | Brouillons de réponse, saisie manuelle, marqueur d'origine des informations, galerie de vues complémentaires avec la vue Budget achat immo, planning détaillé et journal de bord. |

## Stack

- Ruby 3.3.5 et Rails 8.1
- PostgreSQL
- Hotwire (Turbo et Stimulus) avec importmap
- Solid Queue, Solid Cache et Solid Cable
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

L'application tourne alors sur http://localhost:3000.

## Tests et qualité

```bash
bin/rails test           # tests unitaires et d'intégration
bin/rails test:system    # tests système
bin/rubocop              # style
bin/brakeman             # analyse de sécurité
```

## Organisation du travail

La documentation fonctionnelle (user stories, priorisation, maquette écran par écran) vit dans le [wiki](https://github.com/ronanbellego/postory/wiki), qui fait foi.

Le travail est suivi dans les [issues](https://github.com/ronanbellego/postory/issues), une par ligne des parcours V1 à V3, et sur le board du projet, organisé en colonnes Backlog, Ready, In progress, In review et Done.

Chaque issue porte trois étiquettes :

- la version (`V1`, `V2` ou `V3`), qui correspond aussi à un [jalon](https://github.com/ronanbellego/postory/milestones) daté ;
- le parcours (`P1` à `P14`), numéroté comme dans les [parcours du wiki](https://github.com/ronanbellego/postory/wiki/Parcours-utilisateurs), ou `socle` pour le socle technique ;
- la taille (`taille S`, `taille M` ou `taille L`).

Pour prendre une issue : on la passe en In progress, on travaille sur une branche dédiée, puis on ouvre une pull request qui la mentionne (`Closes #23`). La carte passe en In review le temps de la relecture, puis en Done une fois les critères d'acceptation cochés et la pull request fusionnée.
