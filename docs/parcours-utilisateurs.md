# Parcours utilisateurs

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
| **Timeline** | comprendre l'histoire du projet | une frise verticale qui réunit les mails, les événements et les tâches, avec le repère « Aujourd'hui », les phases en barres de couleur à gauche, une recherche, des filtres par famille, par statut de tâche et par phase, le tri dans les deux sens et deux vues : condensée ou calendrier (une ligne par jour) | V1 |
| **Timeline** | savoir ce qu'il doit faire et quand | un filtre « À faire » sur la frise, qui montre ses actions par échéance, les retards signalés en rouge | V1 |
| **Timeline** | savoir ce qu'il attend des autres | un filtre « En attente » sur la frise, qui montre les réponses, pièces ou signatures attendues (tâches intitulées « Attente : … »), avec l'interlocuteur, la date de la demande et la date de réponse attendue | V1 |
| **Timeline** | noter une action ou une attente | « Ajouter une tâche » dans le menu Actions, qui ouvre une fenêtre : action à faire ou attente, intitulé, échéance (ou date de la demande et réponse attendue), interlocuteur parmi les contacts du projet, phase | V1 |
| **Timeline** | tenir la liste à jour | la pastille de chaque tâche, qui la coche ou la rouvre d'un clic, et dans son détail de quoi la reporter ou la supprimer | V1 |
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
| **Annuaire** | maîtriser qui participe au projet | pour chaque contact, son apparition dans le projet (la date du premier mail où il figure) ; un clic sur cette date, sur celle du dernier échange ou sur le nombre de mails ouvre les mails concernés ; chacun s'ouvre dans une fenêtre, sans quitter l'Annuaire ; et la possibilité de modifier son rôle et son organisation directement dans la liste (l'étiquette viendra avec les suggestions de l'agent) | V1 |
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

