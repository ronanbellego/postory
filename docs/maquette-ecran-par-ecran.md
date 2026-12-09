# Maquette écran par écran

La maquette complète, toutes versions confondues. Pour le détail d'un parcours, voir [Parcours utilisateurs](parcours-utilisateurs.md).

## Éléments communs aux vues d'un projet

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| lire le contenu sans être distrait par le cadre | une seule page de fond blanche : le contenu de chaque vue s'y affiche directement ; seuls les éléments de navigation (barre du haut, barre de conversation, bouton Actions, menus, panneau latéral) sont translucides et flottent au-dessus du contenu qui défile dessous ; couleurs, police système et contrastes repris des Human Interface Guidelines d'Apple ; l'application suit le réglage clair ou sombre de l'appareil (les pages d'erreur restent claires) |
| revenir à l'accueil de l'application en un clic | un bouton Menu (icône maison) en haut à gauche, toujours visible |
| passer d'un projet à un autre | un bouton Projets qui fait apparaître, sous lui, un bouton en verre séparé par entrée, sans panneau commun (#195) : « Nouveau projet » en tête, puis un bouton par projet récent (initiale, nom, nombre de mails), le projet en cours repéré par son initiale à l'accent |
| changer de vue dans le projet | une barre de navigation centrale : Timeline, Bibliothèque, Annuaire ; l'onglet actif est nettement mis en valeur |
| sentir qu'il entre dans un projet | à l'arrivée dans un projet (depuis l'accueil ou un autre projet), la barre de navigation descend du haut de l'écran et la barre de conversation monte du bas ; d'une vue à l'autre du même projet, elles restent en place (#189) |
| être prévenu de ce qui demande son attention | un bouton Notifications avec un compteur de non-lus, qui liste les alertes, les mails rattachés, les échéances proches et les incidents de synchronisation avec Gmail |
| gérer son compte | un bouton Profil et paramètres en haut à droite, avec « Mon compte », « Boîte Gmail » et « Se déconnecter » ; « Boîte Gmail » ouvre une fenêtre qui montre, pour chaque boîte reliée, son adresse, la date de sa dernière synchronisation et les boutons « Synchroniser maintenant » et « Délier cette boîte » (#164 : accès révoqué auprès de Google, libellés retirés des projets, mails gardés), ou « Relier de nouveau » pour une boîte déliée ou que Google ne rend plus accessible (avec une alerte dans ce dernier cas) ; une boîte déliée ne compte plus sur l'accueil, qui propose de nouveau « Connecter Gmail » |
| effacer son compte et ses données (#165) | dans « Mon compte », « Supprimer mon compte », confirmé par le mot de passe : le compte est verrouillé et l'utilisateur déconnecté aussitôt, puis ses projets dont il est le seul membre, ses mails, ses boîtes Gmail reliées et ses conversations avec l'assistant sont effacés en arrière-plan ; il quitte les projets partagés, qui restent à leurs autres membres avec leurs mails |
| interroger son dossier en langage naturel | une barre de conversation fixe en bas de l'écran (« Interroger les emails et documents… »). La réponse s'affiche dans un panneau au-dessus de la barre, avec la liste des sources citées (mail ou pièce, titre, date, extrait) ; un clic sur une source ouvre le mail ou la pièce (une version de pièce ouvre la pièce) ; un mail rattaché à aucun projet est cité sans lien. L'assistant cherche dans les mails et les pièces de tous les projets de l'utilisateur, même depuis un projet (portée à trancher en équipe), et garde le fil d'une conversation pour les questions de suivi (#173) |
| retrouver une réponse de l'agent | un bouton Historique, à gauche de la barre, qui liste les conversations passées (titre : la première question) et permet de les rouvrir, plus « Nouvelle conversation » dans le panneau. Les conversations sont privées : un autre membre du projet ne les voit pas (#173) |
| lancer une opération courante sans naviguer | un bouton « + » (Actions), à droite de la barre, qui fait apparaître au-dessus de lui un bouton en verre séparé par action, sans panneau commun, un espace plus grand séparant les ajouts de la gestion des mails (#187, #195) : Ajouter un document (un fichier rangé dans la Bibliothèque, avec son étiquette et une note ; un fichier qui porte le nom d'une pièce en devient une nouvelle version, un fichier déjà présent est refusé), Ajouter une tâche, Ajouter un événement (intitulé, date ou période, interlocuteur, phase), Ajouter une note (titre, texte et étiquette, rangée dans la Bibliothèque et lue par l'assistant de recherche) ; puis Libellés Gmail (la fenêtre qui ajoute ou retire les libellés du projet), Actualiser les mails (synchronise tout de suite les boîtes Gmail de l'utilisateur qui alimentent le projet) et Exporter les données (les mails du projet en CSV ou en JSON) ; « Rattacher un mail » viendra plus tard. Chaque ajout se fait dans une fenêtre, sans quitter la vue |
| savoir à quoi s'attendre en cliquant sur un élément | une règle commune à toutes les vues (#126) : dans sa vue native, un élément se déplie sur place (une tâche ou un événement dans la Timeline, les versions d'une pièce dans la Bibliothèque) ; ailleurs, il s'ouvre par-dessus la page en cours (mail, pièce, tâche ou événement) dans un panneau latéral en verre, à droite, qui laisse la vue visible (plein écran sur téléphone, #135) ; les formulaires (ajouter une tâche, créer un projet, Gmail) restent des fenêtres centrées, avec un lien « Voir dans la Timeline » ou « Voir dans la Bibliothèque » ; dans une fenêtre, un élément lié (le mail d'origine, une pièce jointe, le mail source d'une version) s'ouvre dans la même fenêtre ; seuls les onglets, les cartes de l'accueil, les liens « Voir dans… » et la fiche d'un contact changent de vue |

### Origine et traçabilité des informations

Le marqueur d'origine, le cadenas sur les données issues des mails, l'historique par élément et le journal d'audit sont décrits au parcours 13. Ils valent pour toutes les vues.

## Accueil de l'application

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| se sentir accueilli | pas de nom d'application ni de feuille blanche : le fond coloré couvre toute la page ; en haut à gauche les boutons Accueil et Projets, comme dans les vues d'un projet, à droite les notifications et le compte ; puis un message d'accueil avec le prénom, qui change avec le moment de la journée (« Bonjour Léa », « Bon après-midi Léa », « Bonsoir Léa »), et une phrase qui varie selon le jour de la semaine (début de semaine, mi-semaine, vendredi, week-end) ou, à défaut, selon le moment de la journée |
| relier Emailia.me à sa messagerie | un bouton « Connecter Gmail » à droite du message d'accueil, tant qu'aucune boîte n'est reliée ; il ouvre une fenêtre qui explique ce qu'Emailia.me lira (la liste des libellés, les seuls mails portant les libellés choisis pour ses projets) et ce qu'il ne fera jamais (envoyer, modifier, déplacer ou supprimer un mail), puis « Continuer avec Google » ouvre l'autorisation ; une fois la boîte reliée, une pastille montre « Gmail relié » et son adresse (ou « Gmail à relier de nouveau » quand Google ne lui donne plus accès) et ouvre la fenêtre « Boîte Gmail » |
| voir d'un coup d'œil où en sont ses projets | une grille d'étiquettes en verre posées sur le fond coloré, une par projet (#189) : son nom, puis quatre données clés (mails rattachés, tâches à faire, pièces, suggestions de l'agent à examiner, ce dernier chiffre en bleu quand il y en a) ; ni type de projet ni date du dernier mail ; les projets archivés viennent en dernier, plus pâles |
| aller directement à une vue d'un projet | trois boutons en bas de chaque étiquette : Timeline, Bibliothèque, Annuaire ; le nom du projet n'est pas un lien |
| renommer un projet | un crayon discret à droite du nom, sur l'étiquette des projets dont il est propriétaire (#189) ; il ouvre une fenêtre « Renommer le projet » avec le titre à modifier, puis « Enregistrer » ramène à l'accueil |
| supprimer un projet et ses données (#165) | dans la fenêtre « Renommer le projet », un lien rouge « Supprimer le projet… » ouvre une fenêtre qui compte ce qui sera effacé (mails, pièces, tâches et événements, contacts) et demande d'écrire le nom du projet ; à la confirmation, plus personne n'y a accès, et l'effacement se fait en arrière-plan. Un mail que garde un autre projet y reste |
| paramétrer un projet | depuis ses vues : le bouton « + » propose les libellés Gmail, l'actualisation des mails et l'export des données (#187) ; l'accueil ne porte plus de réglages |
| créer un projet | une étiquette « Créer un projet » en pointillés en fin de grille, et « Nouveau projet » en tête du menu Projets ; ils ouvrent une fenêtre où l'on donne un titre au projet. Avec une boîte Gmail reliée, la fenêtre « Libellés Gmail » s'enchaîne aussitôt pour choisir les mails qui alimentent le projet, puis l'enregistrement (ou la fermeture) ouvre sa Timeline (#16) ; sans boîte reliée, la fenêtre de création propose « Connecter Gmail » et le projet s'ouvre directement |
| savoir par où commencer lors de sa première visite | un écran sans projet avec Emilia, la mascotte (une pieuvre tricotée), la signature « Vous écrivez des mails, Emailia.me écrit l'histoire. », la marche à suivre et un bouton « Créer un projet » ; « Connecter Gmail » reste à droite du message d'accueil |

## Tableau de bord du projet

Le Tableau de bord a été retiré de l'application (refonte V5) : un projet s'ouvre sur sa Timeline. Ce qu'il apportait passe dans la Timeline :

- les suggestions de l'agent encore à examiner (événements, tâches, pièces citées) s'affichent sous le mail dont elles viennent, dans les mots de la frise (« Événement » et sa date, « À faire » et son échéance), avec « Ajouter à la Timeline », « Ajouter à la Bibliothèque » (une pièce jointe au mail, que l'acceptation classe, #175) ou « Accepter » (une pièce seulement citée), « Modifier » et « Refuser » ; on reste sur la Timeline. « Modifier » (#40), proposé pour un événement, une tâche ou une pièce jointe, ouvre une fenêtre préremplie par ce que l'agent a lu (intitulé, dates, interlocuteur et phase ; étiquette et note pour une pièce) : l'enregistrer accepte la suggestion avec les valeurs corrigées. Un mail qui en porte reste « à traiter » tant qu'elles ne sont ni acceptées ni refusées ; les montants attendent la vue Budget ;
- un projet sans mail invite, sous la Timeline vide, à choisir ses libellés Gmail (la fenêtre ramène à la Timeline), ou à connecter Gmail tant qu'aucune boîte n'est reliée ;
- le bloc « À surveiller » disparaît : la Timeline montre déjà les tâches à venir au-dessus du repère « Aujourd'hui », et les retards en rouge.

Les lignes ci-dessous décrivent l'écran de la maquette, pour mémoire : ce qui en sera repris trouvera sa place dans la Timeline.

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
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
| garder un œil sur l'essentiel | un bloc « À surveiller » avec les alertes (RIB envoyé en clair) et la prochaine échéance. Retiré de l'interface (refonte V5) : la frise montre déjà les tâches à venir au-dessus du repère « Aujourd'hui » et les retards en rouge. Il a été un bandeau en tête de la Timeline en #175 |
| faire lire l'historique du projet par l'agent | en tête de la Timeline, tant que des conversations restent à lire : leur nombre, ce qui est envoyé à OpenAI et le bouton « Faire lire par l'agent » ; pendant la lecture, sa progression (« 34 sur 80 conversations »), mise à jour en direct. Ce bandeau ne figure pas dans la maquette V4 |
| voir ce que l'agent a tiré d'un mail | dans la fenêtre du mail, sous son texte : la « Lecture de l'agent » (le résumé, ou l'état de la lecture, avec « Faire lire par l'agent » ou « Relire »), puis ses suggestions, chacune avec son type, son état (À examiner, Acceptée, Refusée), ses dates, le passage du mail qui la justifie et les boutons « Ajouter à la Timeline » (tâche, événement), « Ajouter à la Bibliothèque » (pièce jointe au mail) ou « Accepter » (pièce seulement citée, montant ; un montant n'est qu'enregistré comme accepté, aucune vue ne l'exploite encore), « Modifier » (le même formulaire prérempli que dans la Timeline, #40) et « Refuser » (#175) |
| retrouver ce qui a déjà été décidé sur un mail | dans la fenêtre du mail, sous les suggestions, un « Historique des décisions » : chaque suggestion acceptée ou refusée pour ce projet, y compris celles des lectures précédentes (une relecture du fil ne repropose pas une suggestion déjà traitée), la plus récente décision d'abord, avec son état, son type, son intitulé, la date de la décision et, pour une suggestion acceptée de la Timeline, « ajoutée à la Timeline », ou « classée dans la Bibliothèque » pour une pièce jointe (#175), précédé de « modifiée puis » quand l'utilisateur l'a corrigée avant de l'accepter (#40). La fenêtre s'ouvre aussi depuis le Tableau de bord, par un clic sur le mail ou sur une suggestion |
| comprendre l'histoire du projet d'un regard | un planning prévisionnel : un bandeau des grandes phases légendées, puis les tâches regroupées sous chaque phase sur une seule échelle de temps (mois et semaines) |
| savoir qui fait quoi et quand | une colonne fixe à gauche avec, pour chaque tâche, l'intitulé, l'acteur, la date de début et la date de fin |
| distinguer le fait, l'en-cours et le prévu | des barres colorées par acteur : pleines si terminées, pleines jusqu'à aujourd'hui si en cours, hachurées si à venir ; des losanges pour les jalons |
| se situer dans le temps | un trait rouge « Aujourd'hui » qui traverse le planning ; la Timeline s'ouvre en haut de la page, et seul un lien vers un élément précis la fait défiler jusqu'à lui (#189) |
| remonter dans l'historique | un défilement horizontal vers la gauche, la colonne des tâches restant visible |
| changer de niveau de détail | trois échelles (Projet, Mois, Semaine) et la possibilité de plier ou déplier chaque phase, ou toutes à la fois |
| suivre un seul interlocuteur | des filtres par acteur (Agence, Notaire, Banque, Assurance, Diagnostics, Vous) avec le nombre de tâches de chacun |
| ajouter une échéance qu'aucun mail ne mentionne | un bouton « Ajouter une échéance » ; l'élément ajouté porte la mention « Ajoutée par vous » |
| corriger une tâche ou un événement | dans son détail déplié sur la frise, un bouton « Modifier », comme dans l'Annuaire (#201) : l'intitulé, les dates, l'interlocuteur et la phase (qui propose les phases du projet) deviennent des champs, avec « Enregistrer » et « Annuler » (ou Échap) ; la Timeline se met à jour sur place |
| savoir d'où vient une information | au survol d'une ligne, sa source : mail d'origine, ajout manuel ou suggestion validée |
| mesurer la vitalité des échanges | quatre petits indicateurs : fréquence des mails par semaine, délai moyen de réponse par interlocuteur, mails sans réponse, prochaine échéance |
| lire le récit de la semaine | un journal de bord fait des briefs hebdomadaires de l'agent : un texte rédigé et un encadré « Prochaines actions », le dernier ouvert, les autres repliables |

### Tâches à venir

Les tâches (en V1, le filtre « En cours » de la frise plutôt que des blocs), leurs alertes et les brouillons de relance sont décrits au parcours 4.

## Bibliothèque

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| retrouver ses repères d'une vue à l'autre | la même disposition que la Timeline et l'Annuaire : le nom de la page et, à sa droite, le choix de la vue ; la barre de recherche ; les filtres en étiquettes ; le nombre de pièces affichées ; puis les pièces |
| voir les pièces comme il préfère | deux vues : « Tableau » (la liste ci-dessous) et « Cartes » (maquette V5), quatre cartes par ligne, chacune avec une page posée sur l'aplat pastel de son étiquette, le nombre de versions s'il y en a plusieurs, le nom, l'expéditeur et la date ; une carte ouvre la pièce et ses versions dans une fenêtre |
| avoir une première idée du contenu du dossier et filtrer en un clic | des étiquettes qui montrent le nombre de pièces par type de fichier (PDF, image, tableur, lien, invitation, note) sur une ligne, et par étiquette de pièce (contrat et acte, offre de prêt, diagnostic, justificatif, plans et photos, copropriété) sur une seconde ligne, chacune dans la couleur de ses cartes et de son badge ; les phases de la Timeline, les étiquettes de pièce et les organisations de l'Annuaire prennent leurs couleurs dans la même suite (bleu, indigo, vert, jaune, orange, bleu-vert, rose), dans leur ordre d'affichage ; un clic choisit une étiquette et un second la retire, plusieurs étiquettes d'une ligne s'additionnent et les deux lignes se combinent, comme dans la Timeline et l'Annuaire |
| filtrer autrement | une recherche par nom, qui garde la vue et les étiquettes choisies, et un lien « Effacer les filtres » ; filtrer par expéditeur ou sur les pièces à plusieurs versions reste à faire |
| voir toutes les informations d'une pièce | une liste pleine largeur avec le nom, le type, l'étiquette, la version en vigueur et le nombre de versions, l'expéditeur, le mail source, la date de réception et la taille |
| classer la liste comme il l'entend | un tri croissant ou décroissant sur chaque colonne, les dates et les tailles étant triées comme des valeurs |
| retrouver l'historique d'un document | au clic sur une ligne, ses versions qui se déroulent juste en dessous, de la plus récente à la plus ancienne, la ligne restant en surbrillance |
| savoir ce qui a changé d'une version à l'autre | pour chaque version, la date, une note sur le changement, l'expéditeur, le mail source et la mention « en vigueur » sur la dernière |
| ouvrir ou télécharger une pièce | des boutons « Ouvrir » et « Télécharger » en bout de ligne pour la version en vigueur et sur chaque version dépliée ; « Ouvrir » affiche la pièce dans le panneau latéral (#193). Le fichier passe par Emailia.me, qui vérifie l'accès au projet ; seuls les types que le navigateur affiche sans risque (PDF, images) ont un aperçu, les autres se téléchargent |
| consulter une pièce | un clic sur son nom, sur sa carte ou sur « Ouvrir » ouvre le panneau latéral, comme pour un mail (#193) : l'aperçu adapté au type (PDF dans un cadre, image, texte d'une note, adresse d'un lien Web), les boutons « Nouvel onglet » et « Télécharger » (ou « Ouvrir le lien »), puis les métadonnées, l'analyse documentaire, les versions et le lien vers le mail source |
| corriger le classement d'une pièce | un bouton « Modifier » en bout de ligne, comme dans l'Annuaire (#201) : l'étiquette devient un champ, qui propose les étiquettes connues et celles du projet, avec « Enregistrer » et « Annuler » (ou Échap) ; la nouvelle étiquette s'applique à la pièce et à toutes ses versions, et la Bibliothèque se met à jour sur place (filtres, couleur de l'étiquette) ; vider le champ retire l'étiquette |
| comprendre une pièce sans la lire en entier | dans la fenêtre de la pièce, un bloc « Analyse documentaire » et le bouton « Analyser cette pièce », qui fait lire la version en vigueur (PDF ou DOCX) par l'agent : son résumé s'affiche une fois l'analyse terminée, après réouverture de la fenêtre. L'analyse n'est jamais lancée toute seule ; si le texte n'est pas encore extrait, l'extraction passe d'abord (#173) |
| consulter une version ancienne | un bouton « Ouvrir » sur chaque version, dans le tableau comme dans le panneau : la version s'affiche dans le même panneau, marquée « affichée » dans la liste des versions et « (remplacée) » dans ses métadonnées ; « Retour » ramène à la précédente (#193) |

## Annuaire

| Action (*I want my user to…*) | Contexte (*To do that, they need to…*) |
| --- | --- |
| retrouver ses repères d'une vue à l'autre | la même disposition que la Timeline et la Bibliothèque : le nom de la page et, à sa droite, le choix entre « Contacts » et « Toile des échanges » ; la barre de recherche (nom, adresse, rôle, organisation) ; les organisations en étiquettes ; le nombre de contacts affichés ; puis la vue choisie. La recherche et l'organisation choisie filtrent les deux vues ; les membres du projet restent toujours sur la toile |
| voir comment circulent les échanges | une toile où chaque personne (contact du projet ou membre du projet) est un nœud et chaque trait relie deux personnes qui ont échangé, l'épaisseur suivant le nombre de mails (copies comprises : un mail relie son expéditeur à chacun de ses destinataires, pas les destinataires entre eux) ; la personne la plus reliée au centre (à égalité, un membre plutôt qu'un contact), les autres autour, groupées par organisation ; les 12 contacts les plus actifs au plus ; un clic sur un contact ouvre sa fiche, un membre est marqué « vous » ou « membre » |
| repérer un destinataire inattendu | l'adresse en cause signalée en pointillé rouge sur la toile |
| savoir qui intervient dans le dossier | une liste des contacts avec le nom, le rôle, l'organisation, le nombre de mails et la date du dernier échange ; un clic sur le nombre de mails ou sur la date ouvre la liste de ces mails dans le panneau latéral, et un mail de la liste s'ouvre à son tour dans le panneau |
| regrouper les interlocuteurs | une étiquette par organisation (étude du notaire, banque, agence, « Autres interlocuteurs »), chacune dans sa couleur, reprise par le badge de l'organisation dans la liste et par les contacts de la toile (« Autres interlocuteurs » reste gris) ; un clic filtre les contacts et la toile, un second clic retire le filtre, et plusieurs organisations choisies s'additionnent ; « Effacer les filtres » retire tout |
| retrouver tout ce qui concerne une personne | un clic sur un nom (ou sur l'adresse d'un contact sans nom), dans la liste ou sur la toile, ouvre sa fiche dans le panneau latéral, sans quitter l'Annuaire : adresse, rôle, organisation et apparition dans le projet, puis ses mails (avec sa place : expéditeur, destinataire ou en copie), les pièces qu'elle a envoyées (une ligne par pièce, ses versions comptant pour une) et les tâches et événements de la Timeline qui la concernent ; chaque élément s'ouvre à sa place dans le même panneau (le mail ; la pièce et ses versions ; la tâche ou l'événement), le mail lié aussi ; le bouton « Retour », sous celui qui ferme le panneau, ramène à la fiche, avec un lien « Voir dans la Timeline » ou « Voir dans la Bibliothèque ». Cette fiche ne figure pas dans la maquette V4 |
| retrouver une coordonnée sans fouiller ses mails | un tableau de données clés repérées automatiquement : téléphones, adresses mail, adresses postales, IBAN, BIC, numéros de sécurité sociale, SIRET, références de dossier |
| savoir d'où vient chaque donnée | pour chacune, la personne ou l'organisation rattachée, l'endroit où elle a été trouvée (signature, en-têtes, pièce jointe), la date et le nombre de mails où elle apparaît |
| protéger les données sensibles | les IBAN et numéros de sécurité sociale masqués par défaut, un bouton « Afficher » ligne par ligne et une alerte quand une donnée a circulé en clair |
| réutiliser une donnée | un filtre par type de donnée et un bouton Copier sur chaque ligne |

## Vues complémentaires

*Hors périmètre depuis le 8 décembre 2026 (#177) : aucune entrée de l'interface n'y mène. La description est gardée pour mémoire.*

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
| effacer des mails pour de bon (#165) | pour le propriétaire du projet, une case à cocher par mail, une case d'en-tête pour tous les mails affichés et un bouton rouge « Effacer la sélection (N) », après confirmation : les mails quittent le projet aussitôt, avec leurs pièces jointes et ce que l'agent y a lu ; les tâches restent. Un mail que garde un autre projet y reste ; un mail effacé n'est plus importé depuis Gmail |
| réutiliser ses données ailleurs | des boutons Exporter en CSV et Exporter en JSON, qui exportent les mails du filtre choisi. Le CSV (séparateur « ; ») s'ouvre directement dans Excel en français ; le JSON contient aussi le corps des mails et le résultat complet de l'agent |
