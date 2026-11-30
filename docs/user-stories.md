# Postory — User stories de la maquette V4

*Version du 30 novembre 2026, rédigée par Ronan. Chaque ligne des parcours V1 à V3 correspond à une issue du dépôt (étiquettes `P1` à `P14`).*

## Mode d'emploi

Ces user stories décrivent la maquette V4 de Postory, écran par écran, au format du board du Wagon. Chaque ligne indique ce que l'utilisateur doit pouvoir faire (*I want my user to…*), puis ce dont il a besoin pour y parvenir (*To do that, they need to…*).

- **Utilisateur** : la personne qui mène le projet et y rattache ses mails ; lorsqu'elle le partage, on l'appelle le propriétaire. L'exemple suivi est Léa, qui achète un appartement.
- **Membre invité** : une personne avec qui le projet est partagé, selon l'un des quatre niveaux de droits décrits au parcours 9. On dit aussi « invité ».
- La première partie reprend les quatorze parcours, classés par version. Dans leurs tableaux, la colonne Version indique quand chaque ligne sera livrée ; « Plus tard » désigne ce qui sort du périmètre du Wagon. Les parties suivantes décrivent la maquette complète écran par écran, toutes versions confondues, et renvoient aux parcours pour ce qui y est déjà détaillé.

## Glossaire

| Terme | Définition |
| --- | --- |
| **Projet** | Un dossier suivi dans Postory (un achat immobilier, une succession, un recrutement), alimenté par les mails qui lui sont rattachés. |
| **Mail rattaché** | Un mail importé dans Postory et affecté à un ou plusieurs projets. Son contenu n'est jamais modifié. |
| **Agent** | L'assistant IA de Postory : il lit chaque nouveau mail, propose des suggestions, répond aux questions et rédige les briefs et les brouillons. |
| **Suggestion** | Une mise à jour proposée par l'agent (date, pièce, contact, rubrique), que l'utilisateur accepte, modifie ou refuse. |
| **Vue native** | L'une des trois vues présentes dans tout projet : Timeline, Bibliothèque, Annuaire. |
| **Vue complémentaire** | Une vue ajoutée à un projet selon sa nature, à partir d'un template ou créée par l'utilisateur. |
| **Template** | Un modèle de vue complémentaire prêt à l'emploi, comme « Budget achat immo ». |
| **Phase** | Une grande étape du projet dans la Timeline, qui regroupe des tâches. |
| **Tâche** | Une étape d'une phase dans la Timeline, avec un acteur, une date de début et une date de fin. |
| **Jalon** | Un événement ponctuel décisif, comme une signature, marqué d'un losange. |
| **Échéance** | La date à laquelle une chose doit être faite ou reçue. Les rappels et les alertes se calent sur elle. |
| **Action à faire** | Ce que l'utilisateur doit faire lui-même, listé dans le bloc « À faire » de la Timeline. |
| **Action attendue** | Ce que l'utilisateur attend d'un interlocuteur (une réponse, une pièce, une signature), listé dans le bloc « En attente ». |
| **Journal de bord** | La suite des briefs hebdomadaires rédigés par l'agent, qui racontent la semaine et listent les prochaines actions. |
| **Brouillon** | Un texte préparé par l'agent, réponse ou relance, que l'utilisateur relit et modifie avant de l'envoyer. |
| **Pièce** | Un document, une image, un lien, une invitation ou une note conservés dans la Bibliothèque. |
| **Version en vigueur** | La dernière version d'une pièce, celle qui fait foi. |
| **Étiquette** | Une catégorie métier attribuée à une pièce ou à un contact (contrat et acte, offre de prêt, notaire, banque). |
| **Données clés** | Les valeurs repérées automatiquement dans les mails : téléphones, adresses, IBAN, références de dossier. |
| **Toile des échanges** | Le schéma de l'Annuaire qui montre qui échange avec qui. |
| **Données brutes** | Les mails tels que Postory les a lus, avec leurs en-têtes et les éléments extraits, exportables en CSV ou JSON. |
| **Utilisateur** | Toute personne qui se sert de Postory. Dans les user stories, c'est d'abord celle qui mène le projet, donc son propriétaire. |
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
| 2 | Importer des mails dans Postory | En tant qu'utilisateur, je veux importer dans Postory les mails utiles depuis ma messagerie ou mes fichiers, afin de réunir tout mon dossier en un seul endroit. | V1 |
| 3 | Rattacher ses mails au bon projet | En tant qu'utilisateur, je veux rattacher chaque mail à un ou plusieurs projets et corriger un mauvais classement, afin que chaque projet ne contienne que ce qui le concerne. | V1 |
| 4 | Suivre la chronologie et les actions du projet | En tant qu'utilisateur, je veux voir sur une même page l'histoire de mon projet, ce qu'il me reste à faire et ce que j'attends des autres, afin de savoir où il en est et de me décharger de son suivi. | V1 |
| 5 | Retrouver une pièce et ses versions | En tant qu'utilisateur, je veux retrouver une pièce et ses versions successives, afin de toujours m'appuyer sur le bon document. | V1 |
| 6 | Faire le point sur ses interlocuteurs | En tant qu'utilisateur, je veux voir qui intervient dans mon projet et qui échange avec qui, afin de garder une vue d'ensemble et la maîtrise de mes interlocuteurs. | V1 |
| 7 | Traiter les suggestions de l'agent sur un nouveau mail | En tant qu'utilisateur, je veux accepter, modifier ou refuser les suggestions que l'agent tire de chaque nouveau mail, afin de mettre mon projet à jour sans tout ressaisir. | V2 |
| 8 | Interroger son projet en langage naturel | En tant qu'utilisateur, je veux interroger mon projet par écrit et retrouver mes conversations passées, afin d'obtenir une information, un résumé ou une synthèse sans chercher dans mes mails. | V2 |
| 9 | Partager son projet et en garder la maîtrise | En tant que propriétaire d'un projet, je veux le partager avec d'autres personnes en réglant leurs droits, afin de collaborer sans perdre la maîtrise de mon dossier. | V2 |
| 10 | Recevoir des notifications sur l'essentiel | En tant qu'utilisateur, je veux être prévenu des échéances proches et des informations importantes, afin de ne rien laisser passer sans avoir à tout surveiller. | V2 |
| 11 | Répondre à un mail depuis Postory | En tant qu'utilisateur, je veux répondre à un mail depuis Postory à partir d'un brouillon préparé par l'agent, afin de gagner du temps et de joindre les bonnes pièces. | V3 |
| 12 | Saisir une information à la main | En tant qu'utilisateur, je veux saisir moi-même un événement, une pièce ou un contact, afin de compléter mon projet avec ce qui n'est passé par aucun mail. | V3 |
| 13 | Connaître l'origine de chaque information | En tant qu'utilisateur, je veux savoir d'où vient chaque information et qui l'a modifiée, afin de pouvoir me fier à ce que Postory m'affiche. | V3 |
| 14 | Ajouter une vue complémentaire | En tant qu'utilisateur, je veux ajouter à mon projet une vue complémentaire, choisie parmi des templates ou créée selon mon besoin, afin de suivre les informations propres à mon projet. | V3 |

## Priorisation proposée

La V1 vise un premier outil utilisable jeudi 3 décembre, la V2 enrichit la démo du vendredi 4, la V3 occupe la semaine du 7 au 11 décembre. Plusieurs parcours sont découpés : on n'en livre d'abord que le socle, le reste arrive dans une version suivante.

| Version | Échéance | Ce qu'on livre | Ce qui attend |
| --- | --- | --- | --- |
| **V1** | jeudi 3 déc. | **1** inscription par mail et mot de passe, blocage après plusieurs échecs, projets isolés par compte. **2** adresse de réception par projet, transfert de mails, import de fichiers .eml, repérage des doublons. **3** mails à trier, rattachement à un ou plusieurs projets et correction d'un rattachement. **4** Timeline simple (liste datée des événements par phase) et blocs « À faire » et « En attente » remplis à la main. **5** Bibliothèque avec filtres, versions déroulées et ouverture des pièces. **6** Annuaire : contacts, organisations, nouveaux contacts, fiches et toile des échanges. Les vues sont alimentées par une extraction simple des en-têtes, des dates et des pièces jointes. | connexion Google, double authentification, module Gmail, copie cachée, import .mbox, projet suggéré pour les mails à trier, planning façon BTP, journal de bord, aperçu latéral des pièces |
| **V2** | vendredi 4 déc. (démo) | **3** projet suggéré par l'agent pour les mails à trier. **4** actions et attentes repérées par l'agent. **6** sujets traités par organisation et relations anormales. **7** suggestions de l'agent pour la Timeline, la Bibliothèque et l'Annuaire, avec accepter, modifier, refuser. **8** questions en langage naturel avec réponses sourcées et questions de suivi. **9** partage en lecture et en contribution. **10** notifications dans l'application. | historique des conversations, droits commentaire et co-gestion, liens de partage partiels, notifications par mail |
| **V3** | semaine du 7 déc. | **11** brouillon de réponse avec les pièces trouvées. **12** saisie manuelle d'un événement, d'une pièce, d'un contact. **13** marqueur d'origine, corrections signées et données des mails en lecture seule. **14** galerie de templates avec la vue Budget achat immo. Puis les compléments des parcours précédents : copie cachée et import .mbox (2) ; planning façon BTP, indicateurs, journal de bord et brouillons de relance (4) ; aperçu latéral des pièces (5) ; historique des conversations et réponses enregistrées comme notes (8) ; droits commentaire et co-gestion, choix des vues partagées et masquage des données sensibles (9). | Plus tard : connexion Google, double authentification, sessions et alertes de connexion, module Gmail, export et suppression du compte, liens de partage partiels, notifications par mail, envoi direct des réponses, historique par élément et journal d'audit, vue complémentaire personnalisée |

La V2 est la plus risquée : presque tout ce qu'elle ajoute repose sur l'agent IA, la partie la plus incertaine du projet. Mieux vaut le brancher dès mercredi sur la V1 en cours. Si le temps manque vendredi, les notifications (**10**) peuvent glisser en V3 sans affaiblir la démo.

## Core user journeys

**V1 — jeudi 3 décembre**

### 1. Se connecter en toute sécurité

En tant qu'utilisateur, je veux me connecter par des moyens sécurisés, afin d'avoir la certitude que personne d'autre n'accède à mes données.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Connexion** | créer son compte | une inscription par adresse mail avec vérification de l'adresse et un mot de passe robuste | V1 |
| **Connexion** | éviter qu'on devine ses identifiants | un blocage temporaire après plusieurs tentatives échouées et un mail d'alerte | V1 |
| **Profil et paramètres** | avoir la certitude que personne d'autre ne lit ses données | des projets isolés compte par compte, accessibles aux seuls membres invités, des données chiffrées en transit et au repos, et aucun accès du support sans son autorisation explicite et limitée dans le temps | V1 |
| **Connexion** | se connecter sans créer de mot de passe | une connexion avec son compte Google | Plus tard |
| **Connexion** | protéger l'accès même si son mot de passe fuit | une double authentification obligatoire (application d'authentification ou clé d'accès) et des codes de secours | Plus tard |
| **Profil et paramètres** | savoir qui est connecté à son compte | la liste des appareils et des sessions ouvertes, avec le lieu et la date, et un bouton pour déconnecter chacune à distance | Plus tard |
| **Notifications** | être averti d'un accès inhabituel | une alerte en cas de connexion depuis un nouvel appareil ou un nouveau pays | Plus tard |
| **Profil et paramètres** | contrôler l'accès de Postory à sa messagerie | le détail des droits accordés à Postory sur sa boîte mail et un bouton Révoquer l'accès | Plus tard |
| **Profil et paramètres** | reprendre ou effacer ses données | l'export de toutes ses données et la suppression définitive de son compte et de ses projets | Plus tard |

### 2. Importer des mails dans Postory

En tant qu'utilisateur, je veux importer dans Postory les mails utiles depuis ma messagerie ou mes fichiers, afin de réunir tout mon dossier en un seul endroit.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Accueil** | savoir où envoyer ses mails | l'adresse de réception propre à chaque projet, affichée sur sa carte et copiable en un clic | V1 |
| **Messagerie** | envoyer un mail à Postory au moment où il le reçoit | le transférer en pièce jointe à l'adresse du projet, les métadonnées d'origine étant conservées | V1 |
| **Toutes les vues** | reconstituer un dossier passé | « Rattacher un mail » dans le menu Actions, qui accepte des fichiers .eml | V1 |
| **Tableau de bord** | être sûr qu'un mail n'est pas compté deux fois | un repérage automatique des doublons, signalé sans action de sa part | V1 |
| **Messagerie** | verser ses propres envois dans le projet | l'adresse du projet mise en copie cachée de ses envois | V3 |
| **Toutes les vues** | importer d'un coup tout un dossier de sa messagerie | une archive .mbox acceptée par « Rattacher un mail » | V3 |
| **Accueil** | relier Postory à sa messagerie | un parcours de connexion à sa boîte (Gmail en priorité) qui explique ce que Postory lira et ne lira pas | Plus tard |
| **Messagerie** | ajouter un mail sans quitter sa boîte | un bouton « Ajouter à un projet » dans le panneau Postory de sa messagerie | Plus tard |

### 3. Rattacher ses mails au bon projet

En tant qu'utilisateur, je veux rattacher chaque mail à un ou plusieurs projets et corriger un mauvais classement, afin que chaque projet ne contienne que ce qui le concerne.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Tableau de bord** | voir les mails qui attendent d'être classés | un bloc « Mails à trier » qui compte les mails reçus mais pas encore rattachés | V1 |
| **Mails à trier** | décider où va chaque mail | pour chaque mail, l'expéditeur, l'objet et les premières lignes, avec les boutons Rattacher, Choisir un projet et Ignorer | V1 |
| **Mails à trier** | classer un mail qui concerne deux dossiers | la possibilité de cocher plusieurs projets pour un même mail | V1 |
| **Données brutes** | corriger un mauvais rattachement | sur la fiche d'un mail, la liste des projets auxquels il appartient, avec Retirer et Déplacer vers un autre projet | V1 |
| **Mails à trier** | classer plus vite | un résumé de chaque mail et le projet que suggère l'agent, à confirmer d'un clic | V2 |

### 4. Suivre la chronologie et les actions du projet

En tant qu'utilisateur, je veux voir sur une même page l'histoire de mon projet, ce qu'il me reste à faire et ce que j'attends des autres, afin de savoir où il en est et de me décharger de son suivi.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Timeline** | comprendre l'histoire du projet | une liste datée des événements, regroupés par phase, avec le repère « Aujourd'hui » | V1 |
| **Timeline** | savoir ce qu'il doit faire et quand | un bloc « À faire » qui liste ses actions à venir par échéance | V1 |
| **Timeline** | savoir ce qu'il attend des autres | un bloc « En attente » qui liste les réponses, pièces ou signatures attendues, avec la date de la demande et le temps écoulé | V1 |
| **Timeline** | noter une action ou une attente | un bouton « Ajouter » dans chacun des deux blocs : intitulé, échéance, interlocuteur | V1 |
| **Timeline** | tenir la liste à jour | des boutons pour marquer une action comme faite, la reporter ou la supprimer | V1 |
| **Timeline** | ne plus tout noter lui-même | les actions et les attentes que l'agent repère dans chaque nouveau mail, proposées comme suggestions | V2 |
| **Timeline** | voir le projet d'un regard | un planning des grandes phases et des tâches sur une seule échelle de temps, avec le trait « Aujourd'hui » | V3 |
| **Timeline** | changer de niveau de détail | les échelles Projet, Mois et Semaine, et des phases à plier ou déplier | V3 |
| **Timeline** | vérifier que les échanges avancent | les indicateurs : fréquence des mails, délai moyen de réponse, mails sans réponse | V3 |
| **Timeline** | savoir ce qui s'est passé récemment | le journal de bord, avec le dernier brief hebdomadaire de l'agent ouvert | V3 |
| **Timeline** | relancer un interlocuteur en retard | un brouillon de relance prêt à envoyer sur chaque attente dépassée | V3 |

### 5. Retrouver une pièce et ses versions

En tant qu'utilisateur, je veux retrouver une pièce et ses versions successives, afin de toujours m'appuyer sur le bon document.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Bibliothèque** | trouver vite la pièce cherchée | des raccourcis par type ou par étiquette, une recherche par nom et des filtres combinables | V1 |
| **Bibliothèque** | retrouver la bonne version d'un document | les versions de la pièce déroulées sous sa ligne, la version en vigueur étant marquée | V1 |
| **Bibliothèque** | ouvrir la pièce | un lien pour la télécharger ou l'ouvrir dans un nouvel onglet, et un lien vers le mail source | V1 |
| **Bibliothèque** | consulter la pièce sans quitter la liste | un panneau latéral avec son aperçu, ses métadonnées et le lien vers le mail source | V3 |

### 6. Faire le point sur ses interlocuteurs

En tant qu'utilisateur, je veux voir qui intervient dans mon projet et qui échange avec qui, afin de garder une vue d'ensemble et la maîtrise de mes interlocuteurs.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Annuaire** | avoir une vision synthétique des personnes qui interviennent | la liste des contacts avec leur rôle, leur organisation, le nombre de mails échangés et la date du dernier échange, et des cartes qui les regroupent par organisation | V1 |
| **Annuaire** | maîtriser qui participe au projet | les nouveaux contacts signalés comme tels, avec le mail qui les a fait apparaître, et la possibilité de leur attribuer un rôle et une étiquette | V1 |
| **Annuaire** | comprendre qui échange avec qui | la toile des échanges, où chaque trait relie deux personnes et s'épaissit avec le nombre de mails, y compris les échanges dont il n'est qu'en copie | V1 |
| **Annuaire** | retrouver tout ce qui concerne une personne | une fiche par contact qui rassemble ses coordonnées, ses mails, les pièces qu'elle a envoyées et les tâches de la Timeline qui la concernent | V1 |
| **Annuaire** | savoir à qui s'adresser pour un sujet | pour chaque organisation, les sujets qu'elle traite (compromis, offre de prêt, visites) et son interlocuteur principal | V2 |
| **Annuaire** | repérer une relation anormale | une adresse inattendue signalée en rouge sur la toile, avec un accès direct aux mails en cause | V2 |

**V2 — vendredi 4 décembre (démo)**

### 7. Traiter les suggestions de l'agent sur un nouveau mail

En tant qu'utilisateur, je veux accepter, modifier ou refuser les suggestions que l'agent tire de chaque nouveau mail, afin de mettre mon projet à jour sans tout ressaisir.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Accueil** | repérer le projet qui a bougé | voir sur chaque carte le titre du projet, ses alertes et le bouton « Ouvrir le projet », et le nombre de suggestions à examiner dans le bloc d'accueil | V2 |
| **Tableau de bord** | comprendre ce que le dernier mail apporte | voir l'expéditeur, les destinataires, l'objet et les pastilles résumant ce que l'agent y a trouvé (pièces, dates, contacts, montants) | V2 |
| **Tableau de bord** | mettre le projet à jour sans tout ressaisir | voir les suggestions classées par vue (Timeline, Bibliothèque, Annuaire, pièces demandées) et pouvoir accepter, modifier ou refuser chacune | V2 |
| **Tableau de bord** | traiter vite un mail sans surprise | un bouton « Tout accepter » par bloc et un compteur des suggestions en attente | V2 |

### 8. Interroger son projet en langage naturel

En tant qu'utilisateur, je veux interroger mon projet par écrit et retrouver mes conversations passées, afin d'obtenir une information, un résumé ou une synthèse sans chercher dans mes mails.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Toutes les vues** | poser une question sur son projet | une barre de conversation fixe en bas de l'écran, qui accepte une question écrite (« Quel est le montant de la dernière offre de prêt ? ») | V2 |
| **Toutes les vues** | retrouver une information clé | une réponse courte qui cite le mail ou la pièce d'où elle vient, avec un lien pour l'ouvrir | V2 |
| **Toutes les vues** | obtenir une synthèse ou un résumé | une réponse mise en forme selon la demande : résumé d'une période, liste de points, comparaison, état d'avancement d'un sujet | V2 |
| **Toutes les vues** | poursuivre l'échange | la possibilité de poser une question de suivi sans tout réexpliquer, l'agent gardant le contexte de la conversation | V2 |
| **Toutes les vues** | retrouver une conversation antérieure | le bouton Historique, à gauche de la barre, qui liste les conversations passées du projet avec leur date et permet de les rouvrir | V3 |
| **Toutes les vues** | conserver une réponse utile | un bouton pour enregistrer la réponse comme note du projet | V3 |

### 9. Partager son projet et en garder la maîtrise

En tant que propriétaire d'un projet, je veux le partager avec d'autres personnes en réglant leurs droits, afin de collaborer sans perdre la maîtrise de mon dossier.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Toutes les vues ou Accueil** | inviter une tierce personne sur le projet | « Gérer le partage » dans le menu Actions, ou « Régler le partage » sur la carte du projet : invitation par adresse mail et choix d'un niveau de droits | V2 |
| **Partage** | choisir jusqu'où va l'invité | deux niveaux pour commencer : lecture et contribution (ajouter ses mails, saisir et valider des informations) | V2 |
| **Projet partagé** | permettre à l'invité d'alimenter le dossier | pour un contributeur, sa propre adresse de réception du projet et l'accès à « Rattacher un mail », ses mails étant marqués à son nom | V2 |
| **Partage** | garder la main sur son projet | la liste des personnes ayant accès, avec leurs droits modifiables à tout moment, un bouton Retirer l'accès et une notification quand un invité ajoute un mail ou modifie une information | V2 |
| **Partage** | affiner les droits | deux niveaux de plus : commentaire et co-gestion (agir comme sur son propre projet, sans pouvoir le supprimer ni retirer le propriétaire) | V3 |
| **Projet partagé** | laisser l'invité travailler normalement | pour un co-gestionnaire, les mêmes vues, suggestions de l'agent et actions que le propriétaire, dans la limite des droits accordés | V3 |
| **Partage** | restreindre ce que l'invité voit | le choix des vues partagées et le masquage des données sensibles (RIB, montants, adresses) personne par personne | V3 |
| **Bibliothèque, Timeline ou Annuaire** | partager seulement quelques éléments | une sélection de pièces, d'événements ou d'informations, puis « Créer un lien de partage », sans donner accès au reste du projet | Plus tard |
| **Partage** | encadrer un lien partiel | pour chaque lien, la liste des éléments inclus, une date d'expiration, un mot de passe facultatif, le nombre de consultations et un bouton Désactiver | Plus tard |

### 10. Recevoir des notifications sur l'essentiel

En tant qu'utilisateur, je veux être prévenu des échéances proches et des informations importantes, afin de ne rien laisser passer sans avoir à tout surveiller.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Toutes les vues** | savoir qu'une information demande son attention | un bouton Notifications avec un compteur de non-lus | V2 |
| **Notifications** | être averti des échéances clés | un rappel quelques jours avant chaque échéance importante, puis la veille | V2 |
| **Notifications** | être averti des informations clés | une notification quand un nouveau mail change le projet (date modifiée, pièce demandée, nouveau contact) ou quand une donnée sensible circule en clair | V2 |
| **Notifications** | agir directement depuis l'alerte | un lien vers l'élément concerné et, si besoin, vers la suggestion à examiner | V2 |
| **Profil et paramètres** | recevoir ce qui l'intéresse et seulement cela | le choix des types de notification et de leur délai | V2 |
| **Profil et paramètres** | être prévenu hors de l'application | les mêmes notifications envoyées par mail, au choix pour chaque type | Plus tard |

**V3 — semaine du 7 décembre**

### 11. Répondre à un mail depuis Postory

En tant qu'utilisateur, je veux répondre à un mail depuis Postory à partir d'un brouillon préparé par l'agent, afin de gagner du temps et de joindre les bonnes pièces.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Tableau de bord** | répondre au dernier mail reçu | un brouillon de réponse proposé par l'agent, qui tient compte de l'historique du projet | V3 |
| **Tableau de bord** | joindre les pièces demandées sans les chercher | les pièces retrouvées dans la Bibliothèque déjà jointes au brouillon, et la liste de celles qui manquent | V3 |
| **Tableau de bord** | relire et ajuster avant d'envoyer | une zone de texte modifiable, les destinataires et l'objet visibles, et un bouton pour copier le brouillon ou l'ouvrir dans sa messagerie | V3 |
| **Tableau de bord** | envoyer sans quitter Postory | un bouton Envoyer qui passe par sa messagerie connectée | Plus tard |
| **Timeline** | retrouver sa réponse dans l'histoire du projet | le mail envoyé rattaché automatiquement au projet, et les échéances qu'il mentionne proposées pour la Timeline | Plus tard |

### 12. Saisir une information à la main

En tant qu'utilisateur, je veux saisir moi-même un événement, une pièce ou un contact, afin de compléter mon projet avec ce qui n'est passé par aucun mail.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Timeline** | consigner un événement qui n'est passé par aucun mail (un appel, une visite) | un bouton « Ajouter une échéance » qui ouvre un formulaire : intitulé, date, acteur, phase et note, l'élément portant ensuite la mention « Ajoutée par vous » | V3 |
| **Bibliothèque** | ajouter une pièce reçue hors mail (un document papier numérisé, un fichier téléchargé) | « Importer un document » dans le menu Actions, avec le choix du type, de l'étiquette et, si besoin, du document dont il est une nouvelle version | V3 |
| **Annuaire** | ajouter un interlocuteur qui n'a pas encore écrit | un bouton « Ajouter un contact » : nom, adresse, téléphone, organisation, rôle et étiquette | V3 |
| **Toutes les vues** | distinguer ce qu'il a saisi de ce que l'agent a lu | une mention de l'origine sur chaque élément ajouté à la main, et la possibilité de le modifier ou de le supprimer | V3 |

### 13. Connaître l'origine de chaque information

En tant qu'utilisateur, je veux savoir d'où vient chaque information et qui l'a modifiée, afin de pouvoir me fier à ce que Postory m'affiche.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Toutes les vues** | distinguer d'un coup d'œil l'origine d'une information | un marqueur d'origine sur chaque élément, avec quatre valeurs : lu dans un mail, proposé par l'agent et validé, saisi par lui-même, saisi par un autre membre du projet (avec son nom) | V3 |
| **Toutes les vues** | remonter à la source | un clic sur le marqueur qui ouvre le mail d'origine, la suggestion validée ou l'auteur et la date de la saisie | V3 |
| **Toutes les vues** | corriger une information erronée | un bouton Modifier sur tout élément créé par l'agent, par lui-même ou par un autre membre, la correction étant signée et datée | V3 |
| **Toutes les vues** | être sûr que les preuves restent intactes | les données issues d'un mail (expéditeur, date, contenu, pièces jointes) affichées en lecture seule, avec un cadenas ; seule une annotation peut leur être ajoutée | V3 |
| **Toutes les vues** | comprendre comment une information a évolué | l'historique de chaque élément : valeur d'origine, modifications successives, auteur et date de chacune | Plus tard |
| **Paramétrage du projet** | contrôler l'ensemble des changements | un journal d'audit du projet, filtrable par auteur, par type d'action (ajout, modification, suppression, validation d'une suggestion) et par période, et exportable | Plus tard |

### 14. Ajouter une vue complémentaire

En tant qu'utilisateur, je veux ajouter à mon projet une vue complémentaire, choisie parmi des templates ou créée selon mon besoin, afin de suivre les informations propres à mon projet.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Accueil ou toutes les vues** | ouvrir le choix des vues complémentaires | le bouton « Ajouter une vue complémentaire » de la carte du projet, ou le « + » de la barre de navigation | V3 |
| **Galerie des templates** | choisir une vue toute faite | une carte par template (Budget achat immo, Suivi de procédure, Suivi des candidatures, Devis et travaux, Mission de conseil, Organisation d'un événement), avec ce qu'il rassemble et le type de projet auquel il s'adresse, et un bouton « Ajouter cette vue » | V3 |
| **Galerie des templates** | éviter les doublons | la mention « Déjà ajoutée à ce projet » sur les templates en place | V3 |
| **Vue ajoutée** | retrouver tout de suite des données utiles | une vue déjà remplie à partir des mails existants, chaque valeur renvoyant à sa source | V3 |
| **Tableau de bord** | garder la vue à jour | des suggestions propres à cette vue à chaque nouveau mail, à accepter, modifier ou refuser | V3 |
| **Galerie des templates** | créer une vue quand aucun template ne convient | un bouton « Créer ma propre vue » sous les templates proposés | Plus tard |
| **Création de vue** | décrire ce qu'il veut suivre | un nom de vue et une description en langage naturel, à partir de laquelle l'agent propose des rubriques typées (montant, date, personne, document, texte), à renommer, ajouter ou supprimer, avec un aperçu de la vue remplie avant de la valider | Plus tard |
| **Galerie des templates** | réutiliser sa vue sur un autre projet | l'enregistrement de sa vue comme template personnel | Plus tard |

## Éléments communs aux vues d'un projet

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| revenir à l'accueil de l'application en un clic | un bouton Menu (icône maison) en haut à gauche, toujours visible |
| passer d'un projet à un autre | un bouton Projets qui ouvre un menu avec « Nouveau projet » en tête, puis les projets récents, le projet en cours mis en évidence |
| changer de vue dans le projet | une barre de navigation centrale : Tableau de bord, Timeline, Bibliothèque, Annuaire, puis les vues complémentaires et un bouton « + » ; l'onglet actif est nettement mis en valeur |
| être prévenu de ce qui demande son attention | un bouton Notifications avec un compteur de non-lus, qui liste les alertes, les mails rattachés, les échéances proches et les mails à trier |
| gérer son compte | un bouton Profil et paramètres en haut à droite |
| interroger son dossier en langage naturel | une barre de conversation fixe en bas de l'écran, qui répond en citant les mails sources |
| retrouver une réponse de l'agent | un bouton Historique, à gauche de la barre, qui liste les conversations passées avec leur date |
| lancer une opération courante sans naviguer | un bouton Actions, à droite de la barre, qui déroule : Gérer le partage, Rattacher un mail, Importer un document, Ajouter une note, Exporter |
| partager le projet | une fenêtre de partage : invitation par adresse avec un niveau de droits (lecture, commentaire, contribution, co-gestion), liste des personnes ayant accès, choix des vues partagées, masquage des RIB, des montants ou des adresses, liens de partage partiels |

### Origine et traçabilité des informations

Le marqueur d'origine, le cadenas sur les données issues des mails, l'historique par élément et le journal d'audit sont décrits au parcours 13. Ils valent pour toutes les vues.

## Accueil de l'application

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| comprendre qu'il est sur la page principale de Postory | le nom Postory en haut à gauche, une salutation (« Bonjour Ronan ») et un bloc d'accueil avec la signature, la mascotte et trois repères : nombre de projets, suggestions à examiner, points à vérifier |
| voir d'un coup d'œil ses projets | des cartes en pleine largeur qui n'affichent par défaut que le titre, les alertes éventuelles et le bouton « Ouvrir le projet », la première carte visible sans défiler |
| accéder aux détails d'un projet sans l'ouvrir | une carte qui se déplie au clic sur son titre, une seule à la fois, avec trois colonnes : Vues, Partage, Paramétrage |
| aller directement à une vue d'un projet | dans la carte dépliée, un bouton par vue (Timeline, Bibliothèque, Annuaire, vues complémentaires) et la date du dernier mail |
| régler le partage d'un projet | dans la carte dépliée, les avatars des personnes ayant accès, un résumé (« Partagé avec 2 personnes · lien désactivé ») et le bouton « Régler le partage » |
| paramétrer un projet | dans la carte dépliée, les boutons « Ajouter une vue complémentaire », « Données brutes » et « Exporter » |
| trier ses projets | des filtres Tous, En cours, Partagés, Archivés au-dessus de la liste |
| créer un projet | un bouton « Nouveau projet » discret en haut à droite et une carte « Créer un projet » en fin de liste, qui explique la marche à suivre |
| savoir par où commencer lors de sa première visite | un écran sans projet où la carte « Créer un projet » est seule et où le bloc d'accueil invite à rattacher ses premiers mails |

## Tableau de bord du projet

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| savoir dans quel projet il se trouve | le titre du projet et son type (« Achat immobilier ») sur une ligne discrète en haut de la page |
| voir les mails reçus récemment | une colonne listant les derniers mails, le mail en cours d'analyse mis en évidence, les autres marqués comme traités |
| garder un œil sur l'essentiel | un bloc « À surveiller » avec les alertes (RIB envoyé en clair) et la prochaine échéance |
| savoir ce que l'agent a tiré du dernier mail | la fiche du mail déclencheur (expéditeur, destinataires, objet, ancienneté) et des pastilles colorées : pièces jointes, liens, dates, nouveaux contacts, montants |
| corriger le calendrier du projet | des suggestions pour la Timeline : date modifiée (ancienne valeur barrée, nouvelle valeur) ou nouvelle date à ajouter |
| classer les nouvelles pièces | des suggestions pour la Bibliothèque : nouveau document, nouvelle version d'un document existant, lien déjà connu à remplacer |
| enrôler les nouveaux interlocuteurs | des suggestions pour l'Annuaire : chaque nouveau contact avec un rôle, une étiquette et un groupe proposés |
| tenir à jour les vues complémentaires | des suggestions pour chaque vue ajoutée par template, par exemple les rubriques du budget à remplir ou à corriger |
| vérifier que les pièces demandées sont réunies | une liste de complétude : pièces retrouvées dans la Bibliothèque et pièces manquantes |
| répondre ou agir sans rédiger à partir de rien | des brouillons de réponse et d'action prêts à envoyer, modifiables dans une zone de texte |
| garder la main sur chaque mise à jour | pour chaque suggestion, trois boutons (Accepter, Modifier, Refuser), une étiquette de statut une fois traitée et la possibilité d'annuler |
| traiter vite un mail sans surprise | un bouton « Tout accepter » par bloc et un pour l'ensemble, avec un compteur des suggestions en attente |

## Timeline

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| comprendre l'histoire du projet d'un regard | un planning prévisionnel : un bandeau des grandes phases légendées, puis les tâches regroupées sous chaque phase sur une seule échelle de temps (mois et semaines) |
| savoir qui fait quoi et quand | une colonne fixe à gauche avec, pour chaque tâche, l'intitulé, l'acteur, la date de début et la date de fin |
| distinguer le fait, l'en-cours et le prévu | des barres colorées par acteur : pleines si terminées, pleines jusqu'à aujourd'hui si en cours, hachurées si à venir ; des losanges pour les jalons |
| se situer dans le temps | un trait rouge « Aujourd'hui » qui traverse le planning, et un affichage qui se place de lui-même autour de cette date |
| remonter dans l'historique | un défilement horizontal vers la gauche, la colonne des tâches restant visible |
| changer de niveau de détail | trois échelles (Projet, Mois, Semaine) et la possibilité de plier ou déplier chaque phase, ou toutes à la fois |
| suivre un seul interlocuteur | des filtres par acteur (Agence, Notaire, Banque, Assurance, Diagnostics, Vous) avec le nombre de tâches de chacun |
| ajouter une échéance qu'aucun mail ne mentionne | un bouton « Ajouter une échéance » ; l'élément ajouté porte la mention « Ajoutée par vous » |
| savoir d'où vient une information | au survol d'une ligne, sa source : mail d'origine, ajout manuel ou suggestion validée |
| mesurer la vitalité des échanges | quatre petits indicateurs : fréquence des mails par semaine, délai moyen de réponse par interlocuteur, mails sans réponse, prochaine échéance |
| lire le récit de la semaine | un journal de bord fait des briefs hebdomadaires de l'agent : un texte rédigé et un encadré « Prochaines actions », le dernier ouvert, les autres repliables |

### Actions à venir et attendues

Les blocs « À faire » et « En attente », leurs alertes et les brouillons de relance sont décrits au parcours 4.

## Bibliothèque

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| avoir une première idée du contenu du dossier | une bande de raccourcis compacte qui montre le nombre de pièces par type de fichier (PDF, image, tableur, lien, invitation, note) ou par étiquette (contrat et acte, offre de prêt, diagnostic, justificatif, plans et photos, copropriété) |
| passer d'un classement à l'autre | un sélecteur « Type de fichier / Étiquette » qui change les raccourcis affichés |
| filtrer la liste en un clic | des raccourcis qui filtrent la liste des pièces, se combinent entre eux et se retirent d'un second clic |
| filtrer sans passer par les raccourcis | une barre de filtres dans le bloc des pièces : recherche par nom, type, étiquette, expéditeur et case « Plusieurs versions seulement », plus un lien « Effacer les filtres » |
| voir toutes les informations d'une pièce | une liste pleine largeur avec le nom, le type, l'étiquette, la version en vigueur et le nombre de versions, l'expéditeur, le mail source, la date de réception et la taille |
| classer la liste comme il l'entend | un tri croissant ou décroissant sur chaque colonne, les dates et les tailles étant triées comme des valeurs |
| retrouver l'historique d'un document | au clic sur une ligne, ses versions qui se déroulent juste en dessous, de la plus récente à la plus ancienne, la ligne restant en surbrillance |
| savoir ce qui a changé d'une version à l'autre | pour chaque version, la date, une note sur le changement, l'expéditeur, le mail source et la mention « en vigueur » sur la dernière |
| consulter une pièce | un clic sur son nom ou sur l'œil en bout de ligne, qui ouvre un panneau latéral avec l'aperçu adapté au type, les boutons Télécharger, Plein écran et Voir le mail source, et les métadonnées |
| consulter une version ancienne | un bouton « Ouvrir cette version » sur chaque version et des pastilles pour en changer dans le panneau, avec un bandeau qui signale une version antérieure |

## Annuaire

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| voir comment circulent les échanges | une toile où chaque personne est un nœud et chaque trait relie deux personnes qui ont échangé, l'épaisseur suivant le nombre de mails |
| repérer un destinataire inattendu | l'adresse en cause signalée en pointillé rouge sur la toile |
| savoir qui intervient dans le dossier | une liste des contacts avec le nom, le rôle, l'organisation, le nombre de mails et la date du dernier échange |
| regrouper les interlocuteurs | des cartes par organisation (étude du notaire, banque, agence, autres) avec le nombre de personnes, de mails et les sujets traités |
| retrouver une coordonnée sans fouiller ses mails | un tableau de données clés repérées automatiquement : téléphones, adresses mail, adresses postales, IBAN, BIC, numéros de sécurité sociale, SIRET, références de dossier |
| savoir d'où vient chaque donnée | pour chacune, la personne ou l'organisation rattachée, l'endroit où elle a été trouvée (signature, en-têtes, pièce jointe), la date et le nombre de mails où elle apparaît |
| protéger les données sensibles | les IBAN et numéros de sécurité sociale masqués par défaut, un bouton « Afficher » ligne par ligne et une alerte quand une donnée a circulé en clair |
| réutiliser une donnée | un filtre par type de donnée et un bouton Copier sur chaque ligne |

## Vues complémentaires

La galerie des templates et la création d'une vue personnalisée sont décrites au parcours 14. Cette partie ne détaille que le template livré en V3, Budget achat immo.

### Vue Budget achat immo

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| connaître les grands chiffres de l'achat | quatre chiffres clés : prix d'achat, montant emprunté, mensualité retenue, frais de notaire |
| vérifier que le financement est bouclé | un plan de financement qui met en regard le besoin (prix et frais) et les ressources (apport et prêt) |
| choisir entre deux offres de prêt | un tableau comparatif (taux, durée, mensualité, coût des intérêts) et l'écart entre les offres |
| retrouver d'où vient chaque montant | la liste des éléments financiers repérés, avec la date, le mail ou la pièce source et le montant |
| éviter une erreur de virement | un encadré « Points à vérifier » (RIB envoyé en clair, coordonnées de l'étude à confirmer par téléphone) |
| anticiper les paiements | un échéancier des sommes payées et à venir |

## Données brutes du projet

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| vérifier ce que Postory a lu dans ses mails | une page ouverte depuis la carte du projet, qui liste les mails analysés avec la date, l'expéditeur, l'objet et des étiquettes par type d'élément extrait |
| contrôler l'analyse d'un mail | pour le mail sélectionné, les en-têtes, un extrait du corps, les entités repérées (personnes, dates, montants, pièces) et le résultat au format JSON |
| isoler certains mails | des filtres : tous les mails, avec pièces jointes, avec montants, non rattachés |
| réutiliser ses données ailleurs | des boutons Exporter en CSV et Exporter en JSON |
