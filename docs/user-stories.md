# Emailia.me — User stories de la maquette V4

*Version du 30 novembre 2026, rédigée par Ronan. Chaque ligne des parcours V1 à V3 correspond à une issue du dépôt (étiquettes `P1` à `P14`).*

## Mode d'emploi

Ces user stories décrivent la maquette V4 d'Emailia.me, écran par écran, au format du board du Wagon. Chaque ligne indique ce que l'utilisateur doit pouvoir faire (*I want my user to…*), puis ce dont il a besoin pour y parvenir (*To do that, they need to…*).

- **Utilisateur** : la personne qui mène le projet et y rattache ses mails ; lorsqu'elle le partage, on l'appelle le propriétaire. L'exemple suivi est Léa, qui achète un appartement.
- **Membre invité** : une personne avec qui le projet est partagé, selon l'un des quatre niveaux de droits décrits au parcours 9. On dit aussi « invité ».
- La première partie reprend les quatorze parcours, classés par version. Dans leurs tableaux, la colonne Version indique quand chaque ligne sera livrée ; « Plus tard » désigne ce qui sort du périmètre du Wagon. Les parties suivantes décrivent la maquette complète écran par écran, toutes versions confondues, et renvoient aux parcours pour ce qui y est déjà détaillé.

## Glossaire

| Terme | Définition |
| --- | --- |
| **Projet** | Un dossier suivi dans Emailia.me (un achat immobilier, une succession, un recrutement), alimenté par les mails qui lui sont rattachés. |
| **Mail rattaché** | Un mail importé dans Emailia.me et affecté à un ou plusieurs projets. Son contenu n'est jamais modifié. |
| **Libellé** | Un libellé Gmail, posé par l'utilisateur dans sa boîte. Chaque projet est associé à un ou plusieurs libellés, et un libellé peut servir à plusieurs projets. À ne pas confondre avec l'étiquette, propre à Emailia.me. |
| **Synchronisation** | Le passage régulier d'Emailia.me dans la boîte Gmail reliée, qui importe les mails nouvellement libellés. Elle ne retire jamais rien : un libellé enlevé dans Gmail ou retiré du projet arrête seulement l'import de ses nouveaux mails. |
| **Agent** | L'assistant IA d'Emailia.me : il lit chaque nouveau mail, propose des suggestions, répond aux questions et rédige les briefs et les brouillons. |
| **Suggestion** | Une mise à jour proposée par l'agent (date, pièce, contact, rubrique), que l'utilisateur accepte, modifie ou refuse. |
| **Élément à valider** | Une pièce jointe d'un mail, rangée par Emailia.me à l'import, avant toute lecture par l'agent. Elle n'entre dans la Bibliothèque qu'une fois acceptée. Les contacts tirés des en-têtes, eux, entrent directement dans l'Annuaire. À ne pas confondre avec une suggestion, qui vient de l'agent. |
| **Vue native** | L'une des trois vues présentes dans tout projet : Timeline, Bibliothèque, Annuaire. |
| **Vue complémentaire** | Une vue ajoutée à un projet selon sa nature, à partir d'un template ou créée par l'utilisateur. |
| **Template** | Un modèle de vue complémentaire prêt à l'emploi, comme « Budget achat immo ». |
| **Phase** | Une grande étape du projet dans la Timeline, qui regroupe des tâches. |
| **Tâche** | Une étape d'une phase dans la Timeline, avec un acteur, une date de début et une date de fin. |
| **Jalon** | Un événement ponctuel décisif, comme une signature, marqué d'un losange. |
| **Échéance** | La date à laquelle une chose doit être faite ou reçue. Les rappels et les alertes se calent sur elle. |
| **Tâche** | Ce qui doit être fait ou obtenu, avec son échéance : une tâche de la Timeline, « À faire » puis « Faite ». Elle peut porter sur ce que l'utilisateur attend d'un interlocuteur (une réponse, une pièce, une signature) : il n'y a pas de type de tâche à part pour les attentes. |
| **Journal de bord** | La suite des briefs hebdomadaires rédigés par l'agent, qui racontent la semaine et listent les prochaines actions. |
| **Brouillon** | Un texte préparé par l'agent, réponse ou relance, que l'utilisateur relit et modifie avant de l'envoyer. |
| **Pièce** | Un document, une image, un lien, une invitation ou une note conservés dans la Bibliothèque. |
| **Version en vigueur** | La dernière version d'une pièce, celle qui fait foi. |
| **Étiquette** | Une catégorie métier attribuée à une pièce ou à un contact (contrat et acte, offre de prêt, notaire, banque). |
| **Données clés** | Les valeurs repérées automatiquement dans les mails : téléphones, adresses, IBAN, références de dossier. |
| **Toile des échanges** | Le schéma de l'Annuaire qui montre qui échange avec qui. |
| **Données brutes** | Les mails tels qu'Emailia.me les a lus, avec leurs en-têtes et les éléments extraits, exportables en CSV ou JSON. |
| **Utilisateur** | Toute personne qui se sert d'Emailia.me. Dans les user stories, c'est d'abord celle qui mène le projet, donc son propriétaire. |
| **Propriétaire** | La personne qui a créé le projet et règle son partage. |
| **Membre invité** | Une personne avec qui le projet est partagé, selon un niveau de droits : lecture, commentaire, contribution ou co-gestion. On dit aussi « invité ». |
| **Lien de partage** | Un lien qui donne accès à une sélection de pièces, d'événements ou d'informations, sans ouvrir le reste du projet. |
| **Marqueur d'origine** | L'indication de la provenance d'une information : mail, agent, saisie de l'utilisateur ou d'un autre membre. |
| **Journal d'audit** | L'historique de toutes les modifications du projet, avec leur auteur et leur date. |
| **V1, V2, V3** | Les trois versions successives de l'outil prévues pour le projet du Wagon. « Plus tard » désigne ce qui viendra ensuite. |

## Sommaire

Le document compte quatorze parcours, détaillés dans la partie suivante, puis repris écran par écran. La colonne Version reprend la priorisation ci-dessous.

| # | Parcours | User story | Version |
| --- | --- | --- | --- |
| 1 | Se connecter en toute sécurité | En tant qu'utilisateur, je veux me connecter par des moyens sécurisés, afin d'avoir la certitude que personne d'autre n'accède à mes données. | V1 |
| 2 | Importer ses mails depuis Gmail | En tant qu'utilisateur, je veux relier ma boîte Gmail à Emailia.me pour qu'il y récupère les mails que j'ai classés sous un libellé, afin de réunir tout mon dossier sans rien transférer. | V1 |
| 3 | Rattacher ses mails au bon projet | En tant qu'utilisateur, je veux choisir pour chaque projet les libellés Gmail qui l'alimentent et corriger un rattachement erroné, afin que chaque projet ne contienne que ce qui le concerne. | V1 |
| 4 | Suivre la chronologie et les actions du projet | En tant qu'utilisateur, je veux voir sur une même page l'histoire de mon projet, ce qu'il me reste à faire et ce que j'attends des autres, afin de savoir où il en est et de me décharger de son suivi. | V1 |
| 5 | Retrouver une pièce et ses versions | En tant qu'utilisateur, je veux retrouver une pièce et ses versions successives, afin de toujours m'appuyer sur le bon document. | V1 |
| 6 | Faire le point sur ses interlocuteurs | En tant qu'utilisateur, je veux voir qui intervient dans mon projet et qui échange avec qui, afin de garder une vue d'ensemble et la maîtrise de mes interlocuteurs. | V1 |
| 7 | Traiter les suggestions de l'agent sur un nouveau mail | En tant qu'utilisateur, je veux accepter, modifier ou refuser les suggestions que l'agent tire de chaque nouveau mail, afin de mettre mon projet à jour sans tout ressaisir. | V2 |
| 8 | Interroger son projet en langage naturel | En tant qu'utilisateur, je veux interroger mon projet par écrit et retrouver mes conversations passées, afin d'obtenir une information, un résumé ou une synthèse sans chercher dans mes mails. | V2 |
| 9 | Partager son projet et en garder la maîtrise | En tant que propriétaire d'un projet, je veux le partager avec d'autres personnes en réglant leurs droits, afin de collaborer sans perdre la maîtrise de mon dossier. | V2 |
| 10 | Recevoir des notifications sur l'essentiel | En tant qu'utilisateur, je veux être prévenu des échéances proches et des informations importantes, afin de ne rien laisser passer sans avoir à tout surveiller. | V2 |
| 11 | Répondre à un mail depuis Emailia.me | En tant qu'utilisateur, je veux répondre à un mail depuis Emailia.me à partir d'un brouillon préparé par l'agent, afin de gagner du temps et de joindre les bonnes pièces. | V3 |
| 12 | Saisir une information à la main | En tant qu'utilisateur, je veux saisir moi-même un événement, une pièce ou un contact, afin de compléter mon projet avec ce qui n'est passé par aucun mail. | V3 |
| 13 | Connaître l'origine de chaque information | En tant qu'utilisateur, je veux savoir d'où vient chaque information et qui l'a modifiée, afin de pouvoir me fier à ce qu'Emailia.me m'affiche. | V3 |
| 14 | Ajouter une vue complémentaire | En tant qu'utilisateur, je veux ajouter à mon projet une vue complémentaire, choisie parmi des templates ou créée selon mon besoin, afin de suivre les informations propres à mon projet. | V3 |

## Suite du document

- [Priorisation](priorisation.md) : ce qui est livré en V1, V2 et V3.
- [Parcours utilisateurs](parcours-utilisateurs.md) : les quatorze parcours détaillés, classés par version.
- [Maquette écran par écran](maquette-ecran-par-ecran.md) : la maquette complète, toutes versions confondues.
