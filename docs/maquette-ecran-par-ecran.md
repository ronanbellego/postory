# Maquette écran par écran

La maquette complète, toutes versions confondues. Pour le détail d'un parcours, voir [Parcours utilisateurs](parcours-utilisateurs.md).

## Éléments communs aux vues d'un projet

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| lire le contenu sans être distrait par le cadre | une seule page de fond blanche : le contenu de chaque vue s'y affiche directement ; seuls les éléments de navigation (barre du haut, barre de conversation, bouton Actions, menus, panneau latéral) sont translucides et flottent au-dessus du contenu qui défile dessous ; couleurs, police système et contrastes repris des Human Interface Guidelines d'Apple ; l'application suit le réglage clair ou sombre de l'appareil (les pages d'erreur restent claires) |
| revenir à l'accueil de l'application en un clic | un bouton Menu (icône maison) en haut à gauche, toujours visible |
| passer d'un projet à un autre | un bouton Projets qui ouvre un menu avec « Nouveau projet » en tête, puis les projets récents, le projet en cours mis en évidence |
| changer de vue dans le projet | une barre de navigation centrale : Tableau de bord, Timeline, Bibliothèque, Annuaire, puis les vues complémentaires et un bouton « + » ; l'onglet actif est nettement mis en valeur |
| être prévenu de ce qui demande son attention | un bouton Notifications avec un compteur de non-lus, qui liste les alertes, les mails rattachés, les échéances proches et les incidents de synchronisation avec Gmail |
| gérer son compte | un bouton Profil et paramètres en haut à droite, avec « Mon compte », « Boîte Gmail » et « Se déconnecter » ; « Boîte Gmail » ouvre une fenêtre qui montre, pour chaque boîte reliée, son adresse, la date de sa dernière synchronisation et les boutons « Synchroniser maintenant » et « Délier cette boîte » (#164 : accès révoqué auprès de Google, libellés retirés des projets, mails gardés), ou « Relier de nouveau » pour une boîte déliée ou que Google ne rend plus accessible (avec une alerte dans ce dernier cas) ; une boîte déliée ne compte plus sur l'accueil, qui propose de nouveau « Connecter Gmail » |
| interroger son dossier en langage naturel | une barre de conversation fixe en bas de l'écran (« Interroger les emails et documents… »). La réponse s'affiche dans un panneau au-dessus de la barre, avec la liste des sources citées (mail ou pièce, titre, date, extrait) ; un clic sur une source ouvre le mail ou la pièce (une version de pièce ouvre la pièce) ; un mail rattaché à aucun projet est cité sans lien. L'assistant cherche dans les mails et les pièces de tous les projets de l'utilisateur, même depuis un projet (portée à trancher en équipe), et garde le fil d'une conversation pour les questions de suivi (#173) |
| retrouver une réponse de l'agent | un bouton Historique, à gauche de la barre, qui liste les conversations passées (titre : la première question) et permet de les rouvrir, plus « Nouvelle conversation » dans le panneau. Les conversations sont privées : un autre membre du projet ne les voit pas (#173) |
| lancer une opération courante sans naviguer | un bouton Actions, à droite de la barre, qui déroule : Ajouter une tâche, Gérer le partage, Rattacher un mail, Importer un document, Ajouter une note, Exporter |
| partager le projet | une fenêtre de partage : invitation par adresse avec un niveau de droits (lecture, commentaire, contribution, co-gestion), liste des personnes ayant accès, choix des vues partagées, masquage des RIB, des montants ou des adresses, liens de partage partiels |
| savoir à quoi s'attendre en cliquant sur un élément | une règle commune à toutes les vues (#126) : dans sa vue native, un élément se déplie sur place (une tâche ou un événement dans la Timeline, les versions d'une pièce dans la Bibliothèque) ; ailleurs, il s'ouvre par-dessus la page en cours (mail, pièce, tâche ou événement) dans un panneau latéral en verre, à droite, qui laisse la vue visible (plein écran sur téléphone, #135) ; les formulaires (ajouter une tâche, créer un projet, Gmail) restent des fenêtres centrées, avec un lien « Voir dans la Timeline » ou « Voir dans la Bibliothèque » ; dans une fenêtre, un élément lié (le mail d'origine, une pièce jointe, le mail source d'une version) s'ouvre dans la même fenêtre ; seuls les onglets, les cartes de l'accueil, les liens « Voir dans… » et la fiche d'un contact changent de vue |

### Origine et traçabilité des informations

Le marqueur d'origine, le cadenas sur les données issues des mails, l'historique par élément et le journal d'audit sont décrits au parcours 13. Ils valent pour toutes les vues.

## Accueil de l'application

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| comprendre qu'il est sur la page principale d'Emailia.me | le nom Emailia.me en haut à gauche, une salutation (« Bonjour Ronan ») et un bloc d'accueil avec la signature, la mascotte (Emilia, une pieuvre tricotée, qui tricote une écharpe) et trois repères : nombre de projets, suggestions à examiner, points à vérifier |
| relier Emailia.me à sa messagerie | une pastille « Connecter Gmail » parmi les repères du bloc d'accueil, tant qu'aucune boîte n'est reliée ; elle ouvre une fenêtre qui explique ce qu'Emailia.me lira (la liste des libellés, les seuls mails portant les libellés choisis pour ses projets) et ce qu'il ne fera jamais (envoyer, modifier, déplacer ou supprimer un mail), puis « Continuer avec Google » ouvre l'autorisation ; une fois la boîte reliée, la pastille montre « Gmail relié » et son adresse (ou « Gmail à relier de nouveau » quand Google ne lui donne plus accès) et ouvre la fenêtre « Boîte Gmail » |
| voir d'un coup d'œil ses projets | des cartes en pleine largeur, sur fond gris clair comme les listes groupées d'Apple qui n'affichent par défaut que le titre, les alertes éventuelles et le bouton « Ouvrir le projet », la première carte visible sans défiler |
| accéder aux détails d'un projet sans l'ouvrir | une carte qui se déplie au clic sur son titre, une seule à la fois, avec trois colonnes : Vues, Partage, Paramétrage |
| aller directement à une vue d'un projet | dans la carte dépliée, un bouton par vue (Timeline, Bibliothèque, Annuaire, vues complémentaires) et la date du dernier mail |
| régler le partage d'un projet | dans la carte dépliée, les avatars des personnes ayant accès, un résumé (« Partagé avec 2 personnes · lien désactivé ») et le bouton « Régler le partage » ; en attendant la fenêtre de partage complète (#46), il ouvre pour le propriétaire une fenêtre « Inviter un membre » (adresse mail, puis « Envoyer l'invitation »), qui ramène à l'accueil (#152) |
| paramétrer un projet | dans la carte dépliée, les libellés Gmail du projet, puis les boutons « Libellés Gmail », « Ajouter une vue complémentaire », « Données brutes » (#19) et « Exporter » ; « Libellés Gmail » ouvre une fenêtre qui liste les libellés créés dans la boîte reliée, avec le nombre de fils de chacun et les autres projets qui s'en servent, à cocher ; sans boîte reliée, elle propose « Connecter Gmail » |
| trier ses projets | des filtres Tous, En cours, Partagés, Archivés au-dessus de la liste ; le filtre choisi est en bleu, comme dans toutes les vues |
| créer un projet | un bouton « Nouveau projet » discret en haut à droite et une carte « Créer un projet » en fin de liste, qui explique la marche à suivre ; ils ouvrent une fenêtre où l'on donne un titre au projet. Avec une boîte Gmail reliée, la fenêtre « Libellés Gmail » s'enchaîne aussitôt pour choisir les mails qui alimentent le projet, puis l'enregistrement (ou la fermeture) ouvre son Tableau de bord (#16) ; sans boîte reliée, la fenêtre de création propose « Connecter Gmail » et le projet s'ouvre directement |
| savoir par où commencer lors de sa première visite | un écran sans projet où la carte « Créer un projet » est seule et où le bloc d'accueil invite à connecter sa boîte Gmail puis à choisir les libellés du premier projet |

## Tableau de bord du projet

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| savoir dans quel projet il se trouve | le titre du projet et son type (« Achat immobilier ») sur une ligne discrète en haut de la page ; pas de titre « Tableau de bord », l'onglet actif le dit déjà (#152) |
| voir tout ce que l'agent attend de lui | une section « Suggestions à traiter » qui compte ce qui attend une décision (suggestions de l'agent, pièces jointes et contacts à valider, #172) et liste **tous** les mails rattachés qui en portent, quel que soit leur âge, du plus récent au plus ancien : expéditeur, objet, nombre de suggestions, ancienneté et état de lecture de leur fil par l'agent (« Lu », « En cours de lecture », « À lire » ; un mail prend l'état de son fil, que l'agent lit en entier, mis à jour au rechargement). Un clic sur l'expéditeur ou l'objet ouvre la fenêtre du mail, comme dans la Timeline. Un mail dont tout est accepté ou refusé quitte la section (#152, #175, #172) |
| parcourir rapidement une longue liste de suggestions | un clic sur la ligne d'un mail plie ou déplie ses suggestions ; « Tout déplier » et « Tout replier » en tête de section. Les mails repliés le restent après « Ajouter à la Timeline » ou « Refuser », le temps de la session de l'onglet (#175) |
| savoir en un instant si ce que l'agent propose est juste | sous chaque mail, ses suggestions groupées sous le nom et l'icône de la vue qu'elles alimentent, avec les mots de cette vue : Timeline (Événement et sa date, tâche « À faire » avec son échéance ou « En attente » avec la réponse attendue), Bibliothèque (pièce citée par l'agent, et les pièces ajoutées ou nouvelles versions venues du mail, avec leur type). Les montants ne sont pas affichés : aucune vue ne les exploite dans cette version (#152, #175) |
| valider ce que propose l'agent | sur chaque suggestion, un bouton d'acceptation et « Refuser ». « Ajouter à la Timeline » crée la tâche ou l'événement. « Ajouter à la Bibliothèque » sur une pièce citée fait entrer la pièce jointe correspondante dans la Bibliothèque et la classe : son étiquette, si elle n'en a pas et que le type donné par l'agent contient une étiquette connue (« diagnostic technique » donne « diagnostic »), et sa note, reprise de la description de l'agent si elle n'en a pas ; rien de ce que l'utilisateur a saisi n'est écrasé. Une pièce citée sans pièce jointe est seulement acceptée. La page se met à jour sur place, sans perdre sa position. Refuser une pièce citée refuse aussi sa pièce jointe si elle attend encore d'être validée. « Modifier » vient avec #40 (#152, #175, #172) |
| décider de ce qui entre dans la Bibliothèque et l'Annuaire | sous chaque mail, ses pièces jointes en attente (« Pièce jointe », « Nouvelle version ») avec « Ajouter à la Bibliothèque » et « Refuser », celles déjà acceptées (« Pièce ajoutée ») pour information, et, sous le mail où il est apparu dans le projet, chaque nouveau contact tiré des en-têtes avec « Ajouter à l'Annuaire » et « Refuser ». Une pièce citée par une suggestion en attente n'est proposée qu'une fois, par cette suggestion. Rien n'entre dans la Bibliothèque ni dans l'Annuaire sans être accepté ; un refus ne revient pas au mail suivant (#172) |
| savoir par où commencer dans un projet sans mail | à la place des mails, un message qui invite à choisir les libellés Gmail du projet, avec le bouton « Choisir les libellés Gmail » (la fenêtre ramène ensuite au Tableau de bord), ou « Connecter Gmail » tant qu'aucune boîte n'est reliée (#152) |
| retrouver n'importe quel mail du projet | sous les suggestions, une section « Tous les mails » : le tableau des Données brutes, avec ses filtres et ses exports ; un filtre change le tableau sans recharger le reste de la page, et l'adresse de la page le garde (#175) |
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
| lire un mail sans quitter la Timeline | un clic sur un mail de la frise, ou sur le « Mail d'origine » d'une tâche ou d'un événement déplié, ouvre la fenêtre du mail : expéditeur, destinataires, date, pièces jointes (chacune s'ouvre dans la même fenêtre), texte, lecture de l'agent |
| garder un œil sur l'essentiel | un bloc « À surveiller » avec les alertes (RIB envoyé en clair) et la prochaine échéance. En V2, sans les alertes : un bandeau gris en tête de la Timeline avec la prochaine échéance (action ouverte la plus proche, ou date de réponse attendue d'une attente) et les tâches en retard, chacune avec sa date (« dans 2 jours », « hier ») ; un clic amène la tâche au centre de la frise et la met en évidence, en effaçant les filtres qui la cachaient. Le bloc était sur le Tableau de bord dans la maquette V4 et en #152 (#175) |
| faire lire l'historique du projet par l'agent | en tête de la Timeline, tant que des conversations restent à lire : leur nombre, ce qui est envoyé à OpenAI et le bouton « Faire lire par l'agent » ; pendant la lecture, sa progression (« 34 sur 80 conversations »), mise à jour en direct. Ce bandeau ne figure pas dans la maquette V4 |
| voir ce que l'agent a tiré d'un mail | dans la fenêtre du mail, sous son texte : la « Lecture de l'agent » (le résumé, ou l'état de la lecture, avec « Faire lire par l'agent » ou « Relire »), puis ses suggestions, chacune avec son type, son état (À examiner, Acceptée, Refusée), ses dates, le passage du mail qui la justifie et les boutons « Ajouter à la Timeline » (tâche, événement) ou « Accepter » (pièce citée, montant ; un montant n'est qu'enregistré comme accepté, aucune vue ne l'exploite encore) et « Refuser » (#175) |
| retrouver ce qui a déjà été décidé sur un mail | dans la fenêtre du mail, sous les suggestions, un « Historique des décisions » : chaque suggestion acceptée ou refusée pour ce projet, y compris celles des lectures précédentes (une relecture du fil ne repropose pas une suggestion déjà traitée), la plus récente décision d'abord, avec son état, son type, son intitulé, la date de la décision et, pour une suggestion acceptée de la Timeline, « ajoutée à la Timeline », ou « classée dans la Bibliothèque » pour une pièce jointe (#175). La fenêtre s'ouvre aussi depuis le Tableau de bord, par un clic sur le mail ou sur une suggestion |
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

Les actions « À faire » et « En attente » (en V1, des filtres de la frise plutôt que des blocs), leurs alertes et les brouillons de relance sont décrits au parcours 4.

## Bibliothèque

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| ne voir que des pièces validées | seules les pièces acceptées (sur le Tableau de bord ou dans la fenêtre du mail) figurent dans la Bibliothèque et dans la recherche, avec leurs seules versions acceptées ; une pièce jointe en attente ou refusée reste visible dans la fenêtre de son mail et dans les Données brutes, avec son statut (#172) |
| avoir une première idée du contenu du dossier | une bande de raccourcis compacte qui montre le nombre de pièces par type de fichier (PDF, image, tableur, lien, invitation, note) ou par étiquette (contrat et acte, offre de prêt, diagnostic, justificatif, plans et photos, copropriété) |
| passer d'un classement à l'autre | un sélecteur « Type de fichier / Étiquette » qui change les raccourcis affichés |
| filtrer la liste en un clic | des raccourcis qui filtrent la liste des pièces, se combinent entre eux et se retirent d'un second clic |
| filtrer sans passer par les raccourcis | une barre de filtres dans le bloc des pièces : recherche par nom, type, étiquette, expéditeur et case « Plusieurs versions seulement », plus un lien « Effacer les filtres » |
| voir toutes les informations d'une pièce | une liste pleine largeur avec le nom, le type, l'étiquette, la version en vigueur et le nombre de versions, l'expéditeur, le mail source, la date de réception et la taille |
| classer la liste comme il l'entend | un tri croissant ou décroissant sur chaque colonne, les dates et les tailles étant triées comme des valeurs |
| retrouver l'historique d'un document | au clic sur une ligne, ses versions qui se déroulent juste en dessous, de la plus récente à la plus ancienne, la ligne restant en surbrillance |
| savoir ce qui a changé d'une version à l'autre | pour chaque version, la date, une note sur le changement, l'expéditeur, le mail source et la mention « en vigueur » sur la dernière |
| ouvrir ou télécharger une pièce | des boutons « Ouvrir » (nouvel onglet) et « Télécharger » en bout de ligne pour la version en vigueur, sur chaque version dépliée et dans la fenêtre de la pièce ; un lien Web s'ouvre directement dans un nouvel onglet. Le fichier passe par Emailia.me, qui vérifie l'accès au projet ; seuls les types que le navigateur affiche sans risque (PDF, images) s'ouvrent, les autres se téléchargent. En V1, en attendant le panneau d'aperçu ci-dessous (V3) |
| consulter une pièce | un clic sur son nom ou sur l'œil en bout de ligne, qui ouvre un panneau latéral avec l'aperçu adapté au type, les boutons Télécharger, Plein écran et Voir le mail source, et les métadonnées |
| comprendre une pièce sans la lire en entier | dans la fenêtre de la pièce, un bloc « Analyse documentaire » et le bouton « Analyser cette pièce », qui fait lire la version en vigueur (PDF ou DOCX) par l'agent : son résumé s'affiche une fois l'analyse terminée, après réouverture de la fenêtre. L'analyse n'est jamais lancée toute seule ; si le texte n'est pas encore extrait, l'extraction passe d'abord (#173) |
| consulter une version ancienne | un bouton « Ouvrir cette version » sur chaque version et des pastilles pour en changer dans le panneau, avec un bandeau qui signale une version antérieure |

## Annuaire

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| ne voir que des interlocuteurs validés | seuls les contacts acceptés sur le Tableau de bord figurent dans l'Annuaire, sur la toile des échanges et dans le choix de l'interlocuteur d'une tâche ; un contact refusé ne revient pas au mail suivant (#172) |
| voir comment circulent les échanges | une toile où chaque personne (contact du projet ou membre du projet) est un nœud et chaque trait relie deux personnes qui ont échangé, l'épaisseur suivant le nombre de mails (copies comprises : un mail relie son expéditeur à chacun de ses destinataires, pas les destinataires entre eux) ; la personne la plus reliée au centre (à égalité, un membre plutôt qu'un contact), les autres autour, groupées par organisation ; les 12 contacts les plus actifs au plus ; un clic sur un contact ouvre sa fiche, un membre est marqué « vous » ou « membre » |
| repérer un destinataire inattendu | l'adresse en cause signalée en pointillé rouge sur la toile |
| savoir qui intervient dans le dossier | une liste des contacts avec le nom, le rôle, l'organisation, le nombre de mails et la date du dernier échange ; un clic sur le nombre de mails ou sur la date ouvre la liste de ces mails dans le panneau latéral, et un mail de la liste s'ouvre à son tour dans le panneau |
| regrouper les interlocuteurs | un carrousel de cartes par organisation (étude du notaire, banque, agence, autres), 4 à 5 sur la largeur, avec un petit tableau de quatre indicateurs (fils de conversation, mails, pièces, contacts ; libellés et valeurs centrés, séparés par un filet), et un lien vers le site web quand il se déduit des adresses ; un clic sur une carte filtre la liste des contacts |
| retrouver tout ce qui concerne une personne | un clic sur un nom (ou sur l'adresse d'un contact sans nom) ouvre sa fiche : adresse, rôle, organisation et apparition dans le projet, puis ses mails (avec sa place : expéditeur, destinataire ou en copie), les pièces qu'elle a envoyées (une ligne par pièce, ses versions comptant pour une, comme dans les cartes d'organisation) et les tâches et événements de la Timeline qui la concernent ; chaque élément s'ouvre dans une fenêtre, sans quitter la fiche (le mail ; la pièce et ses versions ; la tâche ou l'événement), le mail lié s'ouvrant dans la même fenêtre, avec un lien « Voir dans la Timeline » ou « Voir dans la Bibliothèque ». Cette fiche ne figure pas dans la maquette V4 |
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
| vérifier ce qu'Emailia.me a lu dans ses mails | une page ouverte par le bouton « Données brutes » de la carte du projet, et la section « Tous les mails » du Tableau de bord (#175), qui listent les mails rattachés avec la date, l'expéditeur, l'objet, ce que l'agent y a repéré (« 2 montants », « 1 échéance »… d'après sa dernière lecture faite pour ce projet, ou « Pas encore lu »), l'état de ses suggestions (« À traiter », « Validé », « Refusé » ou « Partiellement validé », hors montants ; #175), les pièces jointes et l'origine du rattachement (libellé Gmail ou fichier .eml) |
| contrôler l'analyse d'un mail | un clic sur l'objet ouvre la fenêtre du mail : en-têtes, projets de l'utilisateur où il est rattaché, corps, lecture de l'agent et ses suggestions, puis un volet replié « Données brutes » (Message-ID, mail auquel il répond, origine, résultat complet de l'agent au format JSON) |
| isoler certains mails | des filtres avec leur nombre de mails : tous les mails, avec pièces jointes, avec montants, avec suggestions (une suggestion de l'agent pour la Timeline ou la Bibliothèque attend d'être examinée, #152), retirés du projet |
| corriger un mauvais rattachement (#19) | « Retirer de ce projet » en bas de la fenêtre du mail, après confirmation : le mail quitte la Timeline, l'Annuaire et les lectures de l'agent, et la synchronisation ne l'y remet pas ; ses pièces restent dans la Bibliothèque et ses contacts dans l'Annuaire. Le filtre « Retirés du projet » liste les mails retirés, avec leur date de retrait et un bouton « Remettre dans ce projet » (aussi dans leur fenêtre) |
| réutiliser ses données ailleurs | des boutons Exporter en CSV et Exporter en JSON, qui exportent les mails du filtre choisi. Le CSV (séparateur « ; ») s'ouvre directement dans Excel en français ; le JSON contient aussi le corps des mails et le résultat complet de l'agent |
