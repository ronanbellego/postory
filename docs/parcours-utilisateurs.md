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
| **Profil et paramètres** | couper l'accès d'Emailia.me à sa messagerie | « Délier cette boîte » dans la fenêtre « Boîte Gmail », après confirmation : l'accès est révoqué auprès de Google, la synchronisation s'arrête et les libellés de la boîte sont retirés des projets ; les mails déjà importés restent (#164) | V1 |
| **Profil et paramètres** | contrôler l'accès d'Emailia.me à sa messagerie | le détail des droits accordés à Emailia.me sur sa boîte mail | Plus tard |
| **Profil et paramètres** | reprendre ou effacer ses données | l'export de toutes ses données et la suppression définitive de son compte et de ses projets, ainsi que la suppression en masse des mails importés (#165) | Plus tard |

### 2. Importer ses mails depuis Gmail

En tant qu'utilisateur, je veux relier ma boîte Gmail à Emailia.me pour qu'il y récupère les mails que j'ai classés sous un libellé, afin de réunir tout mon dossier sans rien transférer.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Accueil** | relier Emailia.me à sa messagerie | un bouton « Connecter Gmail », affiché tant qu'aucune boîte n'est reliée, qui explique d'abord ce qu'Emailia.me lira (les seuls mails portant les libellés choisis pour ses projets) et ce qu'il ne fera jamais (envoyer, modifier ou supprimer un mail), puis ouvre l'autorisation Google | V1 |
| **Toutes les vues** | retrouver ses mails sans rien faire | l'import automatique des fils de discussion qui portent un libellé du projet : tout l'historique dès que le libellé est choisi, puis les nouveaux mails à chaque synchronisation, en arrière-plan | V1 |
| **Profil et paramètres** | savoir si l'import fonctionne | l'adresse de la boîte reliée, la date de la dernière synchronisation, un bouton « Synchroniser maintenant » et une alerte claire quand l'autorisation de Google a expiré, avec un bouton pour la renouveler | V1 |
| **Tableau de bord** | être sûr qu'un mail n'est pas compté deux fois | un repérage automatique des doublons (le même mail arrivé par deux libellés, par deux membres du projet ou par deux synchronisations), sans action de sa part | V1 |
| **Toutes les vues** | verser ses propres réponses dans le projet | ses réponses envoyées depuis Gmail, importées avec le reste du fil sans qu'il ait à les libeller une à une | V2 |
| **Toutes les vues** | ajouter un mail reçu hors de Gmail | « Rattacher un mail » dans le menu Actions, qui accepte des fichiers .eml | V3 |
| **Accueil** | relier une boîte Outlook | la même connexion pour Outlook, les catégories d'Outlook jouant le rôle des libellés | Plus tard |
| **Toutes les vues** | voir un mail arriver dès qu'il le libelle | une synchronisation instantanée, déclenchée par les notifications de Gmail plutôt qu'à intervalle régulier | Plus tard |

### 3. Rattacher ses mails au bon projet

En tant qu'utilisateur, je veux choisir pour chaque projet les libellés Gmail qui l'alimentent et corriger un rattachement erroné, afin que chaque projet ne contienne que ce qui le concerne.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Création et paramétrage du projet** | choisir les mails qui alimentent le projet | la liste de ses libellés Gmail, lue dans sa boîte, avec le nombre de fils de chacun ; il en coche un ou plusieurs, et un libellé déjà choisi ailleurs indique les projets qui s'en servent. Les libellés du projet sont rappelés sur sa carte de l'Accueil | V1 |
| **Paramétrage du projet** | faire évoluer le périmètre du projet | l'ajout d'un libellé, qui importe aussitôt ses mails, et le retrait d'un libellé, qui arrête l'import de ses nouveaux mails sans retirer ceux déjà rattachés | V1 |
| **Toutes les vues** | classer un mail qui concerne deux dossiers | un même libellé associé à plusieurs projets, ou deux libellés posés sur le mail dans Gmail : le mail apparaît dans chacun des projets concernés et n'est stocké qu'une fois | V1 |
| **Données brutes** | corriger un mauvais rattachement | « Retirer de ce projet » dans la fenêtre du mail (ouverte depuis les données brutes ou n'importe quelle vue), qui l'écarte durablement même si le libellé reste, sans toucher à ses pièces ni à ses contacts ; les mails retirés restent listés dans les données brutes, d'où on peut les remettre. Enlever le libellé dans Gmail ne retire rien d'Emailia.me | V1 |
| **Paramétrage du projet** | repérer les mails oubliés | un lien « Chercher dans Gmail » qui ouvre sa boîte sur une recherche des mails échangés avec les interlocuteurs du projet, pour qu'il libelle lui-même ceux qui manquent | V2 |

### 4. Suivre la chronologie et les actions du projet

En tant qu'utilisateur, je veux voir sur une même page l'histoire de mon projet, ce qu'il me reste à faire et ce que j'attends des autres, afin de savoir où il en est et de me décharger de son suivi.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Timeline** | comprendre l'histoire du projet | une frise verticale qui réunit les mails, les événements et les tâches, avec le repère « Aujourd'hui », les phases en barres de couleur à gauche, une recherche, des filtres en étiquettes par famille, par statut de tâche et par phase (rien n'est choisi au départ ; les étiquettes choisies d'une ligne s'additionnent, les lignes se combinent, « Effacer les filtres » remet tout), le plus récent en haut (on descend pour remonter l'historique) et trois vues : condensée, calendrier (une ligne par jour) ou tableau (les données brutes du projet, #206) | V1 |
| **Timeline** | savoir ce qu'il reste à faire et quand | un filtre de statut sur la frise, « En cours » ou « Terminées », qui montre les tâches par échéance, les retards signalés en rouge ; une tâche peut aussi porter sur ce qu'on attend d'un interlocuteur (une réponse, une pièce), avec cet interlocuteur | V1 |
| **Timeline** | ranger les éléments par phase | une phase proposée par l'agent avec chaque événement ou tâche suggéré, parmi les phases déjà utilisées dans le projet de préférence, modifiable avant d'accepter (« Modifier ») puis sur la frise (#197) | V2 |
| **Timeline** | noter une tâche | « Ajouter une tâche » dans le menu Actions, qui ouvre une fenêtre : intitulé, échéance, interlocuteur parmi les contacts du projet, phase | V1 |
| **Timeline** | tenir la liste à jour | la pastille de chaque tâche, qui la coche ou la rouvre d'un clic, et dans son détail de quoi la reporter ou la supprimer | V1 |
| **Timeline** | ne plus tout noter lui-même | les tâches que l'agent repère dans chaque nouveau mail, proposées comme suggestions | V2 |
| **Timeline** | voir le projet d'un regard | un planning des grandes phases et des tâches sur une seule échelle de temps, avec le trait « Aujourd'hui » | V3 |
| **Timeline** | changer de niveau de détail | les échelles Projet, Mois et Semaine, et des phases à plier ou déplier | V3 |
| **Timeline** | vérifier que les échanges avancent | les indicateurs : fréquence des mails, délai moyen de réponse, mails sans réponse | V3 |
| **Timeline** | savoir ce qui s'est passé récemment | le journal de bord, avec le dernier brief hebdomadaire de l'agent ouvert | V3 |
| **Timeline** | relancer un interlocuteur en retard | un brouillon de relance prêt à envoyer sur chaque tâche en retard qui dépend d'un interlocuteur | V3 |

### 5. Retrouver une pièce et ses versions

En tant qu'utilisateur, je veux retrouver une pièce et ses versions successives, afin de toujours m'appuyer sur le bon document.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Bibliothèque** | trouver vite la pièce cherchée | des étiquettes de filtre par type et par étiquette de pièce, une recherche par nom, et les pièces en tableau ou en cartes | V1 |
| **Bibliothèque** | retrouver la bonne version d'un document | les versions de la pièce déroulées sous sa ligne, la version en vigueur étant marquée | V1 |
| **Bibliothèque** | ouvrir la pièce | un lien pour la télécharger ou l'ouvrir dans un nouvel onglet, et un lien vers le mail source | V1 |
| **Bibliothèque** | consulter la pièce sans quitter la liste | un panneau latéral avec son aperçu, ses métadonnées et le lien vers le mail source (livré avec #193) | V3 |

### 6. Faire le point sur ses interlocuteurs

En tant qu'utilisateur, je veux voir qui intervient dans mon projet et qui échange avec qui, afin de garder une vue d'ensemble et la maîtrise de mes interlocuteurs.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Annuaire** | avoir une vision synthétique des personnes qui interviennent | la liste des contacts avec leur rôle, leur organisation, le nombre de mails échangés et la date du dernier échange, une recherche, les organisations en étiquettes de filtre et le choix entre la liste et la toile des échanges | V1 |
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
| **Timeline** | faire lire par l'agent les conversations déjà là | à l'arrivée de tout un historique (libellé choisi, rattrapage, beaucoup de vieux fils libellés d'un coup), le nombre de conversations à lire, ce qui sera envoyé à OpenAI et un bouton « Faire lire par l'agent », puis la progression de la lecture ; rien ne part sans cette action | V2 |
| **Toutes les vues** | ne rien avoir à faire pour les nouveaux mails | après chaque synchronisation, la lecture automatique des quelques conversations où un mail est arrivé (au plus 5 par défaut, au-delà c'est la ligne précédente), si elle est activée sur le serveur | V2 |
| **Accueil** | repérer le projet qui a bougé | voir sur chaque carte le titre du projet, ses alertes et le bouton « Ouvrir le projet », et le nombre de suggestions à examiner dans le bloc d'accueil | V2 |
| **Tableau de bord** | comprendre ce que le dernier mail apporte | voir l'expéditeur, les destinataires, l'objet et les pastilles résumant ce que l'agent y a trouvé (pièces, dates, contacts, montants) | V2 |
| **Tableau de bord** | mettre le projet à jour sans tout ressaisir | voir les suggestions classées par vue (Timeline, Bibliothèque, Annuaire, pièces demandées) et pouvoir accepter, modifier ou refuser chacune | V2 |
| **Timeline** | traiter vite un mail sans surprise | « Tout accepter » sous chaque mail et en tête de la Timeline, avec le nombre de suggestions à examiner et « Masquer » pour les cacher (#41) | V2 |

### 8. Interroger son projet en langage naturel

En tant qu'utilisateur, je veux interroger mon projet par écrit et retrouver mes conversations passées, afin d'obtenir une information, un résumé ou une synthèse sans chercher dans mes mails.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Toutes les vues** | poser une question sur son projet | une barre de conversation fixe en bas de l'écran, qui accepte une question écrite (« Quel est le montant de la dernière offre de prêt ? »). Livré par #173 : la recherche porte sur les mails et les pièces de tous les projets de l'utilisateur, portée à trancher en équipe | V2 |
| **Toutes les vues** | retrouver une information clé | une réponse courte qui cite le mail ou la pièce d'où elle vient, avec un lien pour l'ouvrir | V2 |
| **Toutes les vues** | obtenir une synthèse ou un résumé | une réponse mise en forme selon la demande : résumé d'une période, liste de points, comparaison, état d'avancement d'un sujet | V2 |
| **Toutes les vues** | poursuivre l'échange | la possibilité de poser une question de suivi sans tout réexpliquer, l'agent gardant le contexte de la conversation | V2 |
| **Toutes les vues** | retrouver une conversation antérieure | le bouton Historique, à gauche de la barre, qui liste les conversations passées du projet avec leur date et permet de les rouvrir. Livré en avance par #173, sans la date et pour toutes les conversations de l'utilisateur, privées | V3 |
| **Toutes les vues** | conserver une réponse utile | un bouton pour enregistrer la réponse comme note du projet | V3 |

### 9. Partager son projet et en garder la maîtrise

*Hors périmètre depuis le 8 décembre 2026 (#177).*

En tant que propriétaire d'un projet, je veux le partager avec d'autres personnes en réglant leurs droits, afin de collaborer sans perdre la maîtrise de mon dossier.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Toutes les vues ou Accueil** | inviter une tierce personne sur le projet | « Gérer le partage » dans le menu Actions, ou « Régler le partage » sur la carte du projet : invitation par adresse mail et choix d'un niveau de droits | V2 |
| **Partage** | choisir jusqu'où va l'invité | deux niveaux pour commencer : lecture et contribution (ajouter ses mails, saisir et valider des informations) | V2 |
| **Projet partagé** | permettre à l'invité d'alimenter le dossier | pour un contributeur, la connexion de sa propre boîte Gmail et le choix de ses libellés pour le projet, ses mails étant marqués à son nom | V2 |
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

### 11. Répondre à un mail depuis Emailia.me

En tant qu'utilisateur, je veux répondre à un mail depuis Emailia.me à partir d'un brouillon préparé par l'agent, afin de gagner du temps et de joindre les bonnes pièces.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Tableau de bord** | répondre au dernier mail reçu | un brouillon de réponse proposé par l'agent, qui tient compte de l'historique du projet | V3 |
| **Tableau de bord** | joindre les pièces demandées sans les chercher | les pièces retrouvées dans la Bibliothèque déjà jointes au brouillon, et la liste de celles qui manquent | V3 |
| **Tableau de bord** | relire et ajuster avant d'envoyer | une zone de texte modifiable, les destinataires et l'objet visibles, et un bouton pour copier le brouillon ou l'ouvrir dans sa messagerie | V3 |
| **Tableau de bord** | envoyer sans quitter Emailia.me | un bouton Envoyer qui passe par sa messagerie connectée | Plus tard |
| **Timeline** | retrouver sa réponse dans l'histoire du projet | le mail envoyé rattaché automatiquement au projet, et les échéances qu'il mentionne proposées pour la Timeline | Plus tard |

### 12. Saisir une information à la main

En tant qu'utilisateur, je veux saisir moi-même un événement, une pièce ou un contact, afin de compléter mon projet avec ce qui n'est passé par aucun mail.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Timeline** | consigner un événement qui n'est passé par aucun mail (un appel, une visite) | « Ajouter un événement » dans le bouton « + » (#187), qui ouvre un formulaire : intitulé, date ou période, interlocuteur et phase ; la mention « Ajoutée par vous » reste à faire | V3 |
| **Bibliothèque** | ajouter une pièce reçue hors mail (un document papier numérisé, un fichier téléchargé), ou une note | « Ajouter un document » dans le bouton « + » (#187), avec l'étiquette et une note ; un fichier qui porte le nom d'une pièce en devient une nouvelle version. « Ajouter une note » range une note (titre, texte, étiquette) dans la Bibliothèque | V3 |
| **Annuaire** | ajouter un interlocuteur qui n'a pas encore écrit | un bouton « Ajouter un contact » : nom, adresse, téléphone, organisation, rôle et étiquette | V3 |
| **Toutes les vues** | distinguer ce qu'il a saisi de ce que l'agent a lu | une mention de l'origine sur chaque élément ajouté à la main, et la possibilité de le modifier ou de le supprimer | V3 |

### 13. Connaître l'origine de chaque information

En tant qu'utilisateur, je veux savoir d'où vient chaque information et qui l'a modifiée, afin de pouvoir me fier à ce qu'Emailia.me m'affiche.

| Page | Action (*I want my user to…*) | Contexte (*To do that, they need to…*) | Version |
| --- | --- | --- | --- |
| **Toutes les vues** | distinguer d'un coup d'œil l'origine d'une information | un marqueur d'origine sur chaque élément, avec quatre valeurs : lu dans un mail, proposé par l'agent et validé, saisi par lui-même, saisi par un autre membre du projet (avec son nom) | V3 |
| **Toutes les vues** | remonter à la source | un clic sur le marqueur qui ouvre le mail d'origine, la suggestion validée ou l'auteur et la date de la saisie | V3 |
| **Toutes les vues** | corriger une information erronée | un bouton Modifier sur tout élément créé par l'agent, par lui-même ou par un autre membre, la correction étant signée et datée | V3 |
| **Toutes les vues** | être sûr que les preuves restent intactes | les données issues d'un mail (expéditeur, date, contenu, pièces jointes) affichées en lecture seule, avec un cadenas ; seule une annotation peut leur être ajoutée | V3 |
| **Toutes les vues** | comprendre comment une information a évolué | l'historique de chaque élément : valeur d'origine, modifications successives, auteur et date de chacune | Plus tard |
| **Paramétrage du projet** | contrôler l'ensemble des changements | un journal d'audit du projet, filtrable par auteur, par type d'action (ajout, modification, suppression, validation d'une suggestion) et par période, et exportable | Plus tard |

### 14. Ajouter une vue complémentaire

*Hors périmètre depuis le 8 décembre 2026 (#177).*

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

