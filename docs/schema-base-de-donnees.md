# Emailia.me — Schéma de base de données

*Version du 1er décembre 2026, rédigée par Ronan. Ce schéma est celui de `db/schema.rb`, mis en place par la pull request #89 (issue #5). En cas d'écart, `db/schema.rb` fait foi et cette page doit être corrigée.*

Schéma de la base d'Emailia.me (Rails 8.1, PostgreSQL). Il couvre toute la V1 et prépare la V2 et la V3 sans refonte. Les tables techniques de Rails (Active Storage, Solid Queue, Solid Cache, Solid Cable) ne sont pas décrites ici.

## Schéma de la V1

Onze tables suffisent pour la V1. Les noms suivent les conventions Rails : tables en anglais au pluriel, clés étrangères en `_id`. Chaque table a aussi `id`, `created_at` et `updated_at`, omis ici.

```mermaid
erDiagram
  USERS ||--o{ MEMBERSHIPS : a
  PROJECTS ||--o{ MEMBERSHIPS : partage
  USERS ||--o{ EMAILS : importe
  USERS ||--o{ MAIL_ACCOUNTS : connecte
  MAIL_ACCOUNTS |o--o{ EMAILS : alimente
  EMAILS ||--o{ MAILBOX_MESSAGES : "vu dans"
  MAIL_ACCOUNTS ||--o{ MAILBOX_MESSAGES : recoit
  PROJECTS ||--o{ PROJECT_LABELS : suit
  MAIL_ACCOUNTS ||--o{ PROJECT_LABELS : porte
  PROJECTS ||--o{ PROJECT_EMAILS : contient
  EMAILS ||--o{ PROJECT_EMAILS : rattache
  EMAILS }o..o{ CONTACTS : "meme adresse"
  PROJECTS ||--o{ CONTACTS : connait
  PROJECTS ||--o{ DOCUMENTS : range
  EMAILS ||--o{ DOCUMENTS : joint
  DOCUMENTS |o--o{ DOCUMENTS : "version de"
  PROJECTS ||--o{ EVENTS : suit
  EMAILS ||--o{ EVENTS : source
  CONTACTS ||--o{ EVENTS : concerne
  USERS {
    string email UK
    string encrypted_password
    string first_name
    integer failed_attempts
    datetime locked_at
  }
  MAIL_ACCOUNTS {
    bigint user_id FK
    string provider
    string address
    text access_token
    text refresh_token
    datetime token_expires_at
    string scopes
    string sync_cursor
    datetime last_synced_at
    string status
  }
  PROJECTS {
    string title
    string kind
    string status
  }
  MEMBERSHIPS {
    bigint user_id FK
    bigint project_id FK
    string role
  }
  EMAILS {
    bigint user_id FK
    bigint mail_account_id FK
    string message_id UK
    string from_address
    string from_name
    string_array to_addresses
    string_array cc_addresses
    string subject
    text body_text
    datetime sent_at
    string in_reply_to
  }
  MAILBOX_MESSAGES {
    bigint email_id FK
    bigint mail_account_id FK
    string gmail_message_id
    string gmail_thread_id
    string_array label_ids
  }
  PROJECT_EMAILS {
    bigint project_id FK
    bigint email_id FK
    bigint added_by_id FK
    string source
    datetime removed_at
  }
  PROJECT_LABELS {
    bigint project_id FK
    bigint mail_account_id FK
    string gmail_label_id
    string name
  }
  CONTACTS {
    bigint project_id FK
    string address
    string name
    string organization
    string phone
    string role
    string tag
    datetime reviewed_at
  }
  DOCUMENTS {
    bigint project_id FK
    bigint email_id FK
    bigint original_id FK
    string name
    string file_type
    string tag
    string checksum
    string url
    datetime received_at
    text note
    text extracted_text
    string extraction_status
  }
  EVENTS {
    bigint project_id FK
    bigint contact_id FK
    bigint email_id FK
    string kind
    string phase
    string title
    date starts_on
    date ends_on
    string status
  }
```

### Pipeline d'un mail

Le pipeline suit le trajet d'un mail, de sa réception jusqu'aux vues. En V1, les données enregistrées alimentent directement les vues. En V2, l'agent s'intercale et chaque mise à jour passe par la validation de l'utilisateur.

```mermaid
flowchart TD
  A["Import<br/>API Gmail, libellés du projet"] --> B["Lecture<br/>en-têtes, corps, pièces jointes"]
  B --> C["Enregistrement<br/>mails, adresses, documents"]
  C --> D["Extraction par l'agent<br/>suggestions en base (V2)"]
  D --> E["Validation<br/>accepter, modifier, refuser (V2)"]
  E --> F["Vues<br/>Timeline, Bibliothèque, Annuaire"]
  C -. "en V1" .-> F
```

### Schéma en flocon de neige

Le flocon place le mail au centre, comme table de faits, avec les tables qui le décrivent autour, elles-mêmes détaillées par d'autres. Ce sont les mêmes tables que dans le schéma relationnel, disposées pour l'analyse : indicateurs de la Timeline (fréquence des mails, délai de réponse) et toile des échanges.

```mermaid
flowchart LR
  M(("Mails<br/>emails<br/>from_address · to_addresses · cc_addresses · sent_at"))

  CON["Contacts<br/>contacts<br/>address · organization · role"]

  RAT["Rattachements<br/>project_emails<br/>added_by_id · source · removed_at"]
  PRO["Projets<br/>projects<br/>title · kind · status"]
  MEM["Membres<br/>memberships<br/>role"]
  USR["Utilisateurs<br/>users<br/>email · first_name"]
  ACC["Comptes mail<br/>mail_accounts<br/>provider · address · status"]
  LAB["Libellés<br/>project_labels<br/>gmail_label_id · name"]
  BAL["Messages par boîte<br/>mailbox_messages<br/>gmail_message_id · label_ids"]

  DOC["Documents<br/>documents<br/>name · checksum · original_id"]
  EVT["Événements et actions<br/>events<br/>kind · phase · status"]

  M -.-|"adresse (texte)"| CON

  M ---|email_id| RAT
  RAT ---|project_id| PRO
  PRO ---|project_id| MEM
  MEM ---|user_id| USR
  M ---|"user_id (import)"| USR
  M ---|mail_account_id| ACC
  ACC ---|user_id| USR
  LAB ---|project_id| PRO
  LAB ---|mail_account_id| ACC
  M ---|email_id| BAL
  BAL ---|mail_account_id| ACC

  M ---|email_id| DOC
  DOC ---|original_id| DOC

  M ---|email_id| EVT
  EVT ---|contact_id| CON

  classDef fait stroke-width:3px
  class M fait
```

Chaque branche est étiquetée par la clé étrangère qui la porte. Les liens directs vers le projet (`project_id` sur `contacts`, `documents` et `events`) sont omis pour garder le dessin lisible : le projet d'un mail se lit par `project_emails`.

## Choix de conception

- **Un mail n'est stocké qu'une fois.** La table de jointure `project_emails` permet de le rattacher à plusieurs projets (parcours 3), et l'index unique sur `message_id` écarte les doublons (#15). Le rattachement suit les libellés Gmail associés au projet (voir plus bas l'import Gmail) ; les « mails à trier » et la colonne `ignored_at` qui les servait ont été supprimés. Un rattachement retiré à la main garde sa ligne, avec `removed_at` : `project.emails` ne renvoie que les rattachements en vigueur.
- **Les adresses d'un mail sont stockées dans `emails` même** : l'expéditeur dans `from_address` (avec son nom affiché dans `from_name`), les destinataires et les copies dans deux tableaux PostgreSQL, `to_addresses` et `cc_addresses`. Toutes les adresses sont en minuscules et sans espaces ; une méthode de normalisation dans les modèles s'en charge avant chaque enregistrement. Les mails d'un contact se trouvent par `from_address = :a OR to_addresses @> ARRAY[:a] OR cc_addresses @> ARRAY[:a]`, rapide grâce aux index GIN sur les deux tableaux. Le nombre de mails par interlocuteur et la toile des échanges demandent du SQL écrit à la main, qui déplie les tableaux avec `unnest` ; ces requêtes sont à regrouper dans des méthodes des modèles `Email` et `Contact`.
- **Les contacts appartiennent à un projet.** La même adresse peut ainsi correspondre à un contact différent d'un dossier à l'autre, avec son propre rôle et sa propre étiquette. L'Annuaire montre l'apparition de chaque contact dans le projet : la date du premier mail où figure son adresse, calculée à partir des mails. Chaque mail rattaché à un projet crée les contacts qui manquent (expéditeur, destinataires et copies, hors membres du projet) : c'est le rôle du service `ContactExtractor`, appelé à la création d'un `project_emails`. Un contact ainsi créé entre **directement dans l'Annuaire**, sans validation (décision du 10 décembre 2026, #253, qui revient sur #172). Un contact existant n'est pas modifié : un contact refusé quand la validation existait reste hors de l'Annuaire et ne revient pas au mail suivant. Le nombre de mails et la date du dernier échange affichés dans l'Annuaire ne sont pas stockés : ils sont recalculés à chaque affichage.
- **L'organisation d'un contact est un texte libre** (`contacts.organization`), prérempli à partir du domaine de son adresse : `etude-martin.fr` donne « Étude Martin ». L'Annuaire regroupe les contacts sur ce texte. Une table `organizations` ne deviendra utile que pour stocker des informations propres à l'organisation (adresse, téléphone, note).
- **Une seule table `events` pour la Timeline et les actions.** `kind` vaut `event` (un fait daté ou une période : une signature, un délai de rétractation) ou `task` (une tâche, avec `status` : `open` ou `done`). Toutes les tâches sont de la même sorte : les attentes (tâches intitulées « Attente : … ») ont été retirées en décembre 2026, et `rake events:remove_waiting_prefix` retire ce préfixe des anciennes. L'échéance d'une tâche est `ends_on`, à défaut `starts_on`.
- **La phase d'un événement est un texte libre** (`events.phase`). Une phase existe dès qu'un événement la porte. Le formulaire propose les phases déjà utilisées dans le projet et celles par défaut de son type (pour un achat immobilier : recherche, offre, compromis, financement, acte), mais accepte toute nouvelle saisie. Les phases sont triées par la date de leur premier événement, et un renommage se fait en une requête. L'agent reçoit les phases déjà utilisées (`project.phases` dans le contexte du projet) et propose une phase, ou `null`, pour chaque événement, échéance et tâche (`phase` dans `config/ai/email_analysis_schema.json`, consigne `global_v2`) ; `Suggestion#draft_event` la reprend, avec l'écriture de la phase existante si elle n'en diffère que par la casse (#197).
- **La réception d'un mail n'est pas recopiée en événement.** Sa date vit dans `emails.sent_at`, et la Timeline affiche ensemble les mails du projet et ses `events`. Recopier chaque mail dans `events` créerait deux sources pour la même date. En revanche, un événement ou une action tirés d'un mail (une signature annoncée, une pièce demandée) gardent le lien vers ce mail par `events.email_id`.
- **Chaque version d'une pièce est une ligne de `documents`**, avec son fichier (Active Storage), le mail d'où elle vient et une empreinte (`checksum`) qui repère les envois en double. Une nouvelle version porte dans `original_id` l'identifiant de la première version de la pièce ; la première version a un `original_id` vide. Toutes les versions d'une pièce se lisent en une requête, sans parcourir une chaîne de versions, et la version en vigueur est la plus récente. Le rattachement se fait à partir du nom (#26) : un document créé sans `original_id`, qui porte le nom d'une pièce du projet ou de l'une de ses versions, en devient une nouvelle version. Les noms sont comparés par `Document.name_key`, sans tenir compte de l'extension, des majuscules et des accents, et en prenant `_` et `-` pour des espaces. « Compromis de vente.pdf » et « compromis_de_vente.PDF » sont deux versions d'une même pièce, « Compromis signé.pdf » est une autre pièce. Une nouvelle version sans type ni étiquette reprend ceux de sa pièce. La pièce d'origine est la première reçue dans Emailia.me : si une version plus ancienne arrive ensuite (import d'un vieux mail), elle rejoint cette pièce sans la remplacer, et le tri par date en fait la v1. Une version pointe toujours vers une pièce du même projet, jamais vers une autre version. Le rattachement ne se corrige pas encore à la main ; une issue dédiée le prévoit.
- **Les droits passent par `memberships` dès la V1**, avec un rôle `owner` pour le créateur. Le partage de la V2 n'ajoutera que les rôles `reader` et `contributor`, sans refonte.
- **L'adresse de réception d'un projet** (`inbound_token`, prévue pour Action Mailbox) est abandonnée : les mails viennent désormais de la boîte Gmail reliée, filtrés par libellé. La colonne a été supprimée par la migration de l'import Gmail (#7).
- **Les boîtes mail reliées à Emailia.me sont dans `mail_accounts`.** Un utilisateur peut en connecter plusieurs, Gmail d'abord, Outlook ensuite. Chaque compte garde son fournisseur, son adresse, les jetons OAuth chiffrés par Rails (`encrypts :access_token, :refresh_token`), les droits accordés (`scopes`), le point de reprise de la synchronisation (`sync_cursor`, par exemple l'`historyId` de Gmail) et un statut (`active`, `revoked` ou `error`). Un mail importé depuis une boîte connectée garde dans `emails.mail_account_id` la boîte qui l'a importé en premier (vide pour un mail importé en fichier). Cette colonne ne dit pas quelles boîtes ont reçu le mail : quand deux membres reçoivent le même mail, il n'est stocké qu'une fois (`message_id` unique) et chaque boîte a sa ligne dans `mailbox_messages`, avec ses identifiants Gmail et ses libellés. Le code de l'import et de la synchronisation s'appuie sur `mailbox_messages`, jamais sur `emails.mail_account_id`. Révoquer l'accès (parcours 1) efface les jetons et passe le statut à `revoked`, sans toucher aux mails déjà importés. Depuis l'abandon de l'adresse de réception, cette table est la source des mails dès la V1 (parcours 2).

## Tables de la V1

| Table | Rôle | Index et contraintes | Parcours |
| --- | --- | --- | --- |
| `users` | Comptes, gérés par Devise (confirmation et verrouillage activés) | `email` unique | 1 |
| `mail_accounts` | Boîtes mail reliées par l'utilisateur, avec les jetons OAuth chiffrés et l'état de la synchronisation | (`user_id`, `provider`, `address`) unique | 1, 2 |
| `projects` | Les dossiers suivis | — | tous |
| `memberships` | Qui accède à quel projet, avec quel rôle (`owner` en V1) | (`user_id`, `project_id`) unique | 1, 9 |
| `emails` | Les mails reçus ou importés, une seule fois chacun, avec leur expéditeur, leurs destinataires et leurs copies ; le fichier .eml d'origine est attaché par Active Storage | `message_id` unique, index sur `from_address`, index GIN sur `to_addresses` et `cc_addresses` | 2, 3, 6 |
| `mailbox_messages` | Un mail tel qu'une boîte Gmail reliée le voit : ses identifiants Gmail (le mail et son fil) et les libellés que cette boîte y a posés, une ligne par couple mail / boîte | (`mail_account_id`, `gmail_message_id`) unique, index sur (`mail_account_id`, `gmail_thread_id`), index GIN sur `label_ids` | 2, 3 |
| `project_emails` | Rattachement d'un mail à un ou plusieurs projets, avec son origine (`source` : `label` ou `file`, `file` par défaut) et sa date de retrait à la main (`removed_at`) | (`project_id`, `email_id`) unique | 2, 3 |
| `project_labels` | Libellés Gmail associés à un projet, chacun lié à la boîte reliée qui le porte | (`project_id`, `mail_account_id`, `gmail_label_id`) unique | 2, 3, 9 |
| `contacts` | Interlocuteurs d'un projet, avec adresse, organisation, rôle, étiquette et statut (`status`, #172 ; `accepted` à la création depuis #253) | (`project_id`, `address`) unique, index sur (`project_id`, `organization`) et (`project_id`, `status`) | 6 |
| `documents` | Pièces de la Bibliothèque, une ligne par version, reliées à la première version par `original_id`, avec leur statut de validation (`status`, #172) | index sur `original_id` et (`project_id`, `status`), (`project_id`, `checksum`) unique | 5 |
| `events` | Événements et tâches (`kind` : `event`, `task`) . Avec leur phase et le mail dont ils viennent | index sur (`project_id`, `kind`, `starts_on`) et (`project_id`, `phase`) | 4 |

## Import Gmail par libellés (parcours 2 et 3)

*Ajouté le 3 décembre 2026 ; migrations `PrepareGmailImport` (#7) et `CreateMailboxMessages` (4 décembre, #139).* L'adresse de réception par projet est remplacée par une connexion à la boîte Gmail de l'utilisateur. Chaque projet est associé à un ou plusieurs libellés Gmail, un libellé pouvant servir à plusieurs projets, et Emailia.me importe les fils de discussion qui les portent. Les rattachements qui existaient avant la migration ont la source `file` : la synchronisation ne les retire jamais.

| Table ou colonne | Changement | Contenu | Parcours |
| --- | --- | --- | --- |
| `project_labels` | nouvelle table | `project_id`, `mail_account_id`, `gmail_label_id` (identifiant stable, par exemple `Label_12`), `name` (nom affiché, rafraîchi à chaque synchronisation) ; (`project_id`, `mail_account_id`, `gmail_label_id`) unique | 2, 3, 9 |
| `mailbox_messages` | nouvelle table (migration `CreateMailboxMessages`, #139) | `email_id`, `mail_account_id`, `gmail_message_id` et `gmail_thread_id` (identifiants Gmail du mail et de son fil dans cette boîte), `label_ids` (tableau PostgreSQL des libellés posés par cette boîte lors de la dernière synchronisation, index GIN) ; (`mail_account_id`, `gmail_message_id`) unique | 2, 3 |
| `emails.gmail_message_id`, `emails.gmail_thread_id`, `emails.label_ids` | ajoutées par `PrepareGmailImport`, puis supprimées par `CreateMailboxMessages` (#139) | Remplacées par `mailbox_messages` : ces informations dépendent de la boîte qui reçoit le mail, pas du mail | 2, 3 |
| `project_emails.source` | nouvelle colonne | `label` (rattaché par un libellé) ou `file` (fichier .eml importé à la main) | 2, 3 |
| `project_emails.removed_at` | nouvelle colonne | Date à laquelle l'utilisateur a choisi « Retirer de ce projet » ; la synchronisation ne rattache plus ce mail à ce projet | 3 |
| `projects.inbound_token`, `emails.ignored_at` | suppression | Adresse de réception et mails à trier abandonnés | 2, 3 |

Règles de rattachement :

- **On identifie un libellé par son identifiant Gmail, jamais par son nom.** L'utilisateur peut renommer un libellé dans Gmail sans casser le lien avec ses projets.
- **Le libellé appartient à une boîte reliée.** C'est ce qui permet à un contributeur (parcours 9) de relier sa propre boîte et d'associer ses propres libellés au projet partagé, ses mails étant importés à son nom.
- **Les identifiants Gmail et les libellés sont propres à chaque boîte** (#139). Deux membres qui reçoivent le même mail lui donnent chacun leurs identifiants Gmail et leurs libellés : le mail n'est stocké qu'une fois dans `emails`, et chaque boîte a sa ligne dans `mailbox_messages`. La synchronisation d'une boîte ne lit et n'écrit que ses propres lignes.
- **On importe des fils entiers.** Gmail peut poser des libellés différents sur les mails d'un même fil ; Emailia.me importe tous les mails d'un fil dès que l'un d'eux porte un libellé du projet. Les réponses envoyées par l'utilisateur arrivent ainsi avec le reste de la conversation.
- **Un mail est rattaché à un projet** quand son fil porte un libellé du projet au moment de l'import, sauf si l'utilisateur l'a retiré à la main (`removed_at`). Le rattachement est ensuite durable : **la synchronisation ajoute des mails, elle n'en retire jamais**.
- **Retirer un libellé ne retire rien, ni dans Emailia.me ni dans Gmail** (décision du 4 décembre 2026, validée en équipe). Retirer un libellé d'un projet arrête l'import de ses nouveaux mails. Enlever un libellé d'un mail dans Gmail, ou supprimer le libellé dans Gmail, ne retire pas non plus le mail du projet : la synchronisation met seulement à jour `mailbox_messages.label_ids`. Les mails déjà rattachés restent dans le projet, avec leurs pièces et leurs contacts. Le seul moyen d'écarter un mail est « Retirer de ce projet » sur sa fiche.
- **Le dédoublonnage reste porté par `message_id`.** Un mail reçu par deux membres du projet, ou arrivé par deux libellés, n'est stocké qu'une fois.
- **La synchronisation repart du dernier `historyId`** de Gmail, gardé dans `mail_accounts.sync_cursor`. Si Gmail ne le connaît plus, la synchronisation relit entièrement les libellés associés aux projets.

Robustesse de la synchronisation (#7) :

- **Une boîte, un job.** Toutes les 10 minutes, `GmailSyncAllJob` (`config/recurring.yml`) met en file un `GmailSyncJob` par boîte Gmail `active`. Une boîte en erreur, ou dont la synchronisation plante, ne retarde ni n'empêche celle des autres ; une même boîte n'est jamais synchronisée deux fois en même temps. En production, les jobs tournent dans Puma (`SOLID_QUEUE_IN_PUMA`).
- **Un jeton expiré est renouvelé** par `GmailConnection` grâce au jeton de rafraîchissement, avant l'appel ou quand Google refuse le jeton d'accès (une seule fois par appel). Un nouveau jeton de rafraîchissement envoyé par Google remplace l'ancien.
- **Une boîte passe en `error` seulement quand son accès est retiré** : réponse `invalid_grant` de Google (accès retiré dans le compte Google, jeton expiré au bout de 7 jours en mode test…), jeton refusé même après renouvellement, ou pas de jeton de rafraîchissement. Il faut alors la relier de nouveau ; elle n'est plus synchronisée d'ici là.
- **Une boîte passe en `revoked` quand l'utilisateur la délie** (« Délier cette boîte », #164, `GmailAccountUnlinker`) : l'accès est révoqué auprès de Google, les jetons sont effacés et ses `project_labels` sont supprimés dans tous les projets. Ses mails, leurs `project_emails` et ses `mailbox_messages` restent : relier de nouveau la boîte la remet en `active`, et il faut rechoisir les libellés de chaque projet. Si Google ne confirme pas la révocation, la boîte est quand même déliée et l'utilisateur est invité à retirer l'accès dans son compte Google.
- **Une panne de Google ou du réseau** (erreur 5xx, quota, coupure) laisse la boîte `active` : le job réessaie, de plus en plus espacé, puis la synchronisation suivante reprend. Un refus du client OAuth d'Emailia.me lui-même (`invalid_client`) est une erreur de configuration : aucune boîte ne passe en `error`.
- **Un mail mal formé est écarté sans interrompre les autres** (`EmailParser.each_valid`) : seuls les mails illisibles ou sans expéditeur sont écartés, et notés dans le journal (identifiant Gmail et raison, jamais le contenu). Le reste est réparé : un mail sans `Message-ID` en reçoit un tiré de son identifiant Gmail (`<gmail-…@postory.invalid>`) ; un mail sans date valide prend sa date de réception dans Gmail ; un texte mal encodé est converti en UTF-8, les caractères illisibles devenant « � ».

Déroulé de l'import d'un libellé (#13), lancé en arrière-plan (`GmailLabelImportJob`) dès qu'un libellé est ajouté à un projet :

1. `GmailLabelImporter` liste, page par page, les fils de la boîte qui portent le libellé, puis lit chaque fil. Chaque appel à Gmail passe par `GmailConnection#request`, un par un : un jeton qui expire pendant un long import est renouvelé et l'appel rejoué, sans passer la boîte en `error`.
2. Un mail inconnu de la boîte est lu au format brut par `EmailParser`, le seul lecteur de mails d'Emailia.me (la partie HTML est convertie en texte en gardant les paragraphes si le mail n'a pas de partie texte), puis enregistré par `EmailImporter` avec son fichier .eml d'origine. Un Message-ID déjà connu renvoie le mail existant. Sa ligne `mailbox_messages` garde ses identifiants Gmail et ses libellés. Un mail déjà connu de la boîte n'est pas relu : seuls ses libellés sont mis à jour.
3. Chaque mail du fil est rattaché, par `EmailAttacher`, à tous les projets de la boîte dont un libellé figure sur le fil (`source = label`, `added_by` : le propriétaire de la boîte). Un rattachement retiré à la main n'est jamais recréé.
4. Ses pièces jointes deviennent des documents de chaque projet, avec le versionnage par nom habituel. Une image intégrée au corps (un logo de signature) n'est pas une pièce (`EmailParser` l'écarte), et un fichier déjà présent dans le projet (même empreinte SHA-256) n'est pas rangé deux fois. Les contacts suivent, par `ContactExtractor`.
5. Un mail mal formé ou disparu de Gmail est écarté et noté dans le journal (identifiant Gmail et raison, jamais le contenu), sans interrompre les autres.
6. Comme pour la synchronisation, un accès retiré arrête le job sans nouvel essai, et une panne de Google le relance, de plus en plus espacé ; l'import reprend là où il s'était arrêté, puisque les mails déjà importés ne sont ni relus ni rattachés deux fois. Un import et une synchronisation de la même boîte ne tournent jamais en même temps (`limits_concurrency`, groupe `GmailAccount`), et deux imports qui enregistrent le même mail au même moment ne s'interrompent pas.
7. Les pages ouvertes du projet montrent les mails au fur et à mesure, sans rechargement (#258). `ImportedMailsNotifier` envoie l'action Turbo `live_refresh` sur le flux du projet (`[projet, :mails]`) : tout de suite pour les premiers mails, puis au plus toutes les 3 secondes, et une dernière fois à la fin. La synchronisation l'envoie aussi quand elle a rattaché des mails. La Timeline, la Bibliothèque et l'Annuaire s'y abonnent et se mettent à jour sur place (morph, position gardée). Si une fenêtre ou le panneau latéral est ouvert, la mise à jour attend sa fermeture (`app/javascript/turbo/live_refresh.js`).

Déroulé d'une synchronisation (#13), toutes les 10 minutes pour chaque boîte active (`GmailSyncJob`, qui appelle `GmailSync`) :

1. Le profil Gmail de la boîte donne son `historyId` du moment : ce sera le prochain point de reprise. Il est pris avant l'import, pour qu'un mail arrivé pendant l'import soit revu la fois suivante (sans doublon) plutôt que manqué.
2. Le nom des libellés associés aux projets est rafraîchi d'après Gmail ; le lien, lui, passe toujours par leur identifiant.
3. Avec un point de reprise (`sync_cursor`), `users.history.list` donne les mails ajoutés ou libellés depuis (`messageAdded`, `labelAdded`). Chaque fil dont un mail porte un libellé d'un projet est importé en entier, par le même service que l'import d'un libellé (`GmailThreadImporter`).
4. Sans point de reprise (première synchronisation), ou si Gmail ne le connaît plus (réponse 404, au bout d'une semaine environ), tous les libellés associés aux projets sont relus en entier (`GmailLabelImporter`). Rien n'est importé deux fois.
5. La date de la synchronisation (`last_synced_at`) et le nouveau point de reprise sont enregistrés. Une boîte sans libellé associé à un projet ne fait que les noter.

La synchronisation ne retire jamais rien : `labelRemoved` n'est pas lu, et un mail dont le libellé a été enlevé dans Gmail reste dans ses projets.

## Lecture des conversations par l'agent (parcours 7)

Quatre tables, ajoutées par le socle de l'agent (#137), la lecture des conversations (#148) et le suivi des événements (#230), en plus des onze tables de la V1 :

| Table | Rôle | Index et contraintes |
| --- | --- | --- |
| `email_analyses` | Une lecture par l'agent : le mail lu (`email_id`), le projet qui a servi de contexte (`project_id`), qui l'a demandée (`requested_by_id`, `trigger_source` : `automatic` ou `manual`), son état (`status` : `queued`, `running`, `completed`, `failed`), le résumé, le résultat complet en jsonb, la liste des mails et pièces envoyés (`context_snapshot`) et le modèle utilisé | index sur `email_id`, `project_id` et `requested_by_id` |
| `suggestions` | Une proposition de l'agent à valider (`kind` : `event`, `task`, `document`, `amount` ; `status` : `pending`, `accepted`, `rejected`), avec son contenu (`payload`, qui garde la proposition de l'agent ; les valeurs corrigées par « Modifier » avant l'acceptation s'y ajoutent sous la clé `corrections`, #40), son extrait justificatif, sa confiance et son empreinte (`fingerprint`). Une suggestion de mise à jour (#230) porte l'élément de la Timeline qu'elle modifie (`event_id`) et les changements proposés dans `payload["changes"]` | (`email_analysis_id`, `fingerprint`) unique, index sur (`project_id`, `status`) et `event_id` |
| `event_changes` | Le suivi d'un événement ou d'une tâche (#230) : sa création (`action` : `created`) puis chaque modification (`updated`), avec les champs changés (`field_changes` : `{ "ends_on" => [ancienne, nouvelle] }`), qui l'a faite (`user_id`), la suggestion acceptée (`suggestion_id`) et le mail (`email_id`) d'où elle vient | index sur `event_id` ; supprimé avec l'événement |
| `thread_readings` | Pour chaque projet, la dernière lecture de chaque fil de conversation : le mail le plus récent lu (`email_id`) et l'analyse qui l'a lu (`email_analysis_id`), qui porte l'état de la lecture | (`project_id`, `thread_key`) unique |

**L'agent lit des fils, pas des mails.** Rattacher un mail à un projet ne lance aucune analyse. L'agent lit chaque fil de conversation du projet (clé de fil : `Email.thread_keys`) en analysant son mail le plus récent, avec les précédents en contexte ; il voit ainsi l'état final d'une demande (faite, ou toujours en attente) au lieu de la proposer à chaque mail. Un fil est **à lire** s'il n'a pas de ligne dans `thread_readings`, si un mail plus récent y est arrivé depuis, ou si l'analyse a échoué. Les mails retirés du projet (`removed_at`) ne sont ni lus ni envoyés en contexte.

**Un seul état, deux déclencheurs** (`ProjectReading`) :
- *au fil de l'eau* : après une synchronisation Gmail qui a rattaché des mails, un projet qui a au plus `AI_AUTO_READING_THRESHOLD` fils à lire (5 par défaut) les fait lire tout seul, si `AI_AUTO_ANALYSIS_ENABLED` est activé (désactivé par défaut) ;
- *lecture initiale* : au-delà, rien ne part tout seul ; la Timeline propose « Faire lire par l'agent ». On ne distingue pas les mails par leur date ni par leur chemin d'import : seul compte le nombre de fils à lire en même temps.

**Une analyse à la fois par projet** (`limits_concurrency` d'`AnalyzeEmailJob`), et les refus temporaires d'OpenAI (429, 5xx) sont réessayés avec une attente croissante. **Les suggestions appartiennent au projet de l'analyse**, même pour un mail rattaché à plusieurs projets ; la fenêtre d'un mail n'affiche que les analyses faites dans le contexte du projet ouvert. **Une proposition déjà faite au projet n'est pas recréée** quand le fil est relu : l'empreinte ne garde que ce qui fait son identité (titre, dates, statut, montant, nom de fichier), pas l'extrait, la description ni la confiance, qui varient d'une lecture à l'autre.

**Pas de doublon dans la Timeline (#230).** L'agent ne propose que la synthèse, des événements, des tâches et des pièces (plus de montants, d'échéances à part, de décisions ni de questions ouvertes ; une échéance est une tâche datée). Il reçoit dans le contexte du projet la Timeline (`timeline` : identifiant, intitulé, dates, statut, phase de chaque élément) et les décisions déjà prises sur ses suggestions (`decisions`, celles du fil d'abord). Côté serveur, `TimelineSuggestionGuard` écarte un événement ou une tâche dont l'intitulé ressemble (`Event.similar_titles?`) à un autre de la même lecture, à une suggestion en attente ou à une suggestion refusée. Quand l'élément est déjà dans la Timeline (identifiant donné par l'agent dans `existing_id`, sinon seul élément au titre semblable, `TimelineMatch`), la suggestion devient une **mise à jour** : « Mettre à jour » applique les nouvelles dates, l'achèvement d'une tâche ou une phase qui manquait, jamais un nouvel intitulé ; si le mail ne change rien, rien n'est proposé. Les doublons d'avant ne sont pas fusionnés.

**Suivi d'un événement (#230).** Chaque création et chaque modification d'un événement ou d'une tâche, à la main (`EventsController`) ou par une suggestion acceptée (`SuggestionAcceptor`), passe par `Event#save_with_history!` et ajoute une ligne à `event_changes`. Le suivi s'affiche dans le détail de l'élément, dans la Timeline et dans sa fenêtre : « Modifiée par l'agent, acceptée par Pauline, le 10 déc. 2026 à 11 h 30 · mail d'origine », l'ancienne valeur barrée.

Écarts avec la table `suggestions` prévue ci-dessous, à trancher en équipe : pas de type `contact` (l'Annuaire se remplit à partir des en-têtes, sans validation, #253), pas de statut `edited` ni de trace de la décision (`decided_by_id`, `decided_at`), et deux types de plus (`task`, `amount`).

## Pièces lues par l'agent et assistant de recherche (parcours 5 et 8)

Ajouts de la pull request #173 : trois tables, quatre colonnes sur `documents` et l'extension PostgreSQL `unaccent`.

| Table ou colonne | Rôle | Index et contraintes |
| --- | --- | --- |
| `documents.extracted_text`, `extraction_status`, `extraction_error`, `extracted_at` | Le texte extrait d'une version de pièce (PDF, avec un repère `[PAGE n]` par page, ou DOCX), plafonné à 500 000 caractères, et l'état de l'extraction (`extraction_status` : `pending` par défaut, `processing`, `completed`, `empty`, `unsupported`, `failed`) | index sur `extraction_status` |
| `document_analyses` | Une analyse d'une version de pièce par l'agent : qui l'a demandée (`requested_by_id`), son état (`status` : `queued`, `running`, `completed`, `failed`), le résumé, le résultat complet en jsonb (nature du document, parties, dates, montants, obligations, clauses, risques, points à vérifier…), ce qui a été envoyé sans le texte (`context_snapshot`) et le modèle utilisé | index sur (`document_id`, `created_at`) et `status`, contrainte sur les valeurs de `status` |
| `search_conversations` | Une conversation avec l'assistant de recherche, propre à un utilisateur (`user_id`), avec son titre (la première question) | index sur (`user_id`, `updated_at`) |
| `search_messages` | Une question (`role` : `user`) ou une réponse (`role` : `assistant`) d'une conversation, avec, pour une réponse, les sources citées (`sources` en jsonb : type, identifiant, projet, titre, date et extrait) | index sur (`search_conversation_id`, `created_at`), contrainte sur les valeurs de `role` |

**Extraction du texte.** Chaque pièce jointe importée met en file son extraction (`ExtractDocumentTextJob`, service `DocumentTextExtractor`) ; `bin/rails documents:extract_text` la lance pour les pièces importées avant #173. Un fichier de plus de 25 Mo n'est pas lu, et une image ou un tableur reste `unsupported`.

**Analyse d'une pièce.** Elle n'est jamais automatique : « Analyser cette pièce », dans la fenêtre de la pièce, analyse la version en vigueur (`DocumentAnalysisRequester`, puis `AnalyzeDocumentJob`). Si le texte n'est pas encore extrait, l'extraction passe d'abord et l'analyse suit. L'analyse porte sur une version, pas sur la pièce : une nouvelle version n'a pas d'analyse tant qu'on ne la demande pas.

**Assistant de recherche.** La barre du bas interroge `GlobalSearch` : les mails importés par l'utilisateur et ceux rattachés (rattachement en vigueur) à l'un de ses projets, et les pièces de ses projets, par leur nom, leur note, leur étiquette et leur texte extrait. La recherche ignore les accents (`unaccent`) et les mots vides (`SearchTerms`). `Ai::SearchSources` envoie au plus douze sources à OpenAI, chacune réduite au passage le plus utile (5 000 caractères), et l'assistant ne peut citer que ces sources. Il répond pendant la requête web, avec un délai de 20 s (`OPENAI_SEARCH_READ_TIMEOUT`) ; l'analyse des mails et des pièces, faite dans un job, garde 60 s. Les conversations sont privées : un autre membre du projet ne les voit pas.

Points ouverts, signalés à la relecture de #173 :
- **Portée de la barre** : elle interroge tous les projets de l'utilisateur et ses mails importés, même depuis la page d'un projet. À trancher en équipe.
- **Confidentialité** : les extraits des sources citées sont recopiés dans `search_messages.sources`. Un mail retiré d'un projet reste donc lisible dans les conversations où il a été cité.
- **Blocages** : une extraction ou une analyse interrompue (redémarrage du worker) reste en `processing` ou `running`, sans relance possible.
- **Performance** : `documents.extracted_text` est lu avec chaque document, y compris dans la Bibliothèque. Une table séparée réglerait ce point.

## Validation des pièces jointes (#172)

Rien n'entre dans la Bibliothèque sans validation. Une colonne `status` sur `documents` et sur `contacts` : `pending` (en attente), `accepted` (acceptée) ou `rejected` (refusée), `accepted` par défaut, avec un index sur (`project_id`, `status`). L'import (`EmailAttacher`) crée les pièces jointes en `pending` ; ce qui est ajouté à la main (pièce déposée, note) est accepté d'office. La migration a accepté les lignes existantes, sauf une pièce dont la suggestion avait été refusée sans qu'une autre suggestion de la même pièce ait été acceptée.

**Les contacts ne sont plus validés** (décision du 10 décembre 2026, #253) : `ContactExtractor` les crée acceptés, et la migration `AcceptPendingContacts` a accepté ceux qui attendaient encore. La colonne `contacts.status` reste pour les contacts refusés entre-temps, qui restent hors de l'Annuaire.

- Une pièce est dans la Bibliothèque dès qu'une de ses versions est acceptée (`Document.in_library`), et seules les versions acceptées comptent : la version en vigueur est la plus récente des versions acceptées.
- Refusée, une pièce garde sa ligne : son empreinte l'empêche de revenir au prochain import. Refuser n'enlève jamais un élément déjà accepté : on le supprime depuis sa vue.
- Accepter la suggestion de l'agent qui cite une pièce jointe accepte la pièce ; la refuser (`Ai::SuggestionRejecter`) refuse la pièce si elle est encore en attente.
- `PendingReviews` range les pièces en attente sous le mail qui les apporte, sauf celle qu'une suggestion en attente cite déjà. « Tout accepter » les accepte avec les suggestions.

| Où | Ce qui compte |
| --- | --- |
| Bibliothèque, recherche (`GlobalSearch`) et assistant, pièces envoyées d'une fiche contact, étiquettes proposées | les pièces acceptées |
| Annuaire, toile des échanges, interlocuteur d'une tâche | les contacts acceptés : tous, sauf ceux refusés avant #253 |
| Timeline (sous chaque mail), fenêtre du mail | les pièces en attente, à accepter ou refuser (`DocumentReviewsController`) ; la fenêtre du mail montre aussi les pièces refusées |
| Accueil (« À examiner ») | les suggestions et les pièces en attente |
| Données brutes | toutes les pièces jointes, suivies de « (à valider) » ou « (refusée) » |
| Agent | toutes les pièces jointes du mail qu'il lit ; le contexte du projet écarte les pièces refusées |

## Effacement des données (#165)

L'utilisateur peut effacer ses données pour de bon, au titre du droit à l'effacement (article 17 du RGPD). Trois points d'entrée, réservés au propriétaire du projet pour les deux premiers ; chacun retire l'accès aussitôt et fait l'effacement en arrière-plan (Solid Queue) :

| Ce qu'on efface | Où | Service et job |
| --- | --- | --- |
| Des mails choisis | Données brutes : cases à cocher, puis « Effacer la sélection » | `EmailEraser`, `EraseEmailsJob` |
| Un projet entier | Accueil, « Renommer le projet », puis « Supprimer le projet… », confirmé en écrivant son nom | `ProjectEraser`, `EraseProjectJob` |
| Son compte | « Mon compte », « Supprimer mon compte », confirmé par le mot de passe | `AccountEraser`, `EraseAccountJob` |

**Un mail effacé depuis un projet** perd tout ce qui le relie à ce projet : ses pièces jointes (fichiers compris ; si une pièce a d'autres versions, la plus ancienne restante devient la pièce), les lectures de l'agent faites pour ce projet, leurs suggestions et les fils lus. **Les tâches et les événements restent** : c'est le travail de l'utilisateur, ils perdent seulement leur lien vers le mail. Les contacts du projet que plus aucun mail ne mentionne et qu'aucune tâche ne cite partent aussi. Son rattachement est gardé, marqué retiré (`project_emails.removed_at`) : c'est lui qui empêche l'import Gmail de rattacher de nouveau au projet un mail qu'un autre projet garde ; le mail figure donc parmi les « Retirés du projet » des données brutes tant qu'un autre projet le garde.

**Le mail lui-même n'est effacé que si aucun autre projet ne le garde** (rattachement en vigueur) : son fichier .eml, ses identifiants Gmail (`mailbox_messages`), et ce qui le concernait dans les projets qui l'avaient retiré. Ses extraits sont retirés des sources citées par l'assistant de recherche (`search_messages.sources`) ; le texte des réponses déjà données, lui, n'est pas réécrit et peut encore reprendre une information du mail : l'interface ne doit donc pas promettre l'effacement de l'historique de l'assistant.

| Table | Rôle | Index et contraintes |
| --- | --- | --- |
| `erased_messages` | Pour chaque utilisateur qui avait reçu un mail effacé pour de bon (`user_id` : celui qui l'a importé en premier et les propriétaires des boîtes qui l'ont lu), l'empreinte SHA-256 de son Message-ID (`message_id_digest`), ni le Message-ID ni le contenu : l'import (`EmailImporter`) écarte tout mail dont l'empreinte est notée pour l'utilisateur qui importe, pour qu'un mail effacé ne revienne pas chez lui avec son libellé ou une réponse dans son fil | (`user_id`, `message_id_digest`) unique ; supprimée avec l'utilisateur |

L'empreinte ne vaut que pour ces utilisateurs : un autre compte qui a reçu le même mail (même Message-ID), un collègue ou un client par exemple, peut toujours l'importer.

**Supprimer un projet** efface ses mails comme ci-dessus (un mail que garde un autre projet y reste), puis le projet et tout ce qui lui appartient : pièces et fichiers, notes, tâches, contacts, libellés, invitations et accès des membres, qui le perdent dès la confirmation.

**Supprimer son compte** marque le compte en cours de suppression (`users.erasing_at`) et déconnecte l'utilisateur. Dès lors, plus aucune connexion n'est acceptée (`User#active_for_authentication?`, vérifié à chaque requête : les sessions ouvertes ailleurs sont coupées, et ni le déverrouillage ni un nouveau mot de passe ne rouvrent le compte), et ses boîtes ne sont plus synchronisées (`MailAccount.syncable`). `EraseAccountJob` réessaie en cas d'échec, et `ResumeAccountErasuresJob` relance chaque jour les suppressions demandées depuis plus d'un jour. L'effacement :
- supprime les projets dont il est le seul membre ;
- le fait quitter les projets partagés ; s'il en était le propriétaire, le membre le plus ancien le devient. Ses mails rattachés à un projet qui continue passent à un propriétaire de ce projet (`emails.user_id`) : ce sont les données du projet ;
- délie ses boîtes Gmail (accès révoqué chez Google) et les supprime ;
- efface ses autres mails (directement, sans `EmailEraser` : le compte disparaît avec eux), ses conversations avec l'assistant, ses invitations envoyées, puis le compte.

**Données envoyées à OpenAI.** Les lectures de l'agent partent avec `store: false` (`Ai::RequestBuilder`) : OpenAI ne garde pas les réponses pour les réutiliser. Les conditions de conservation côté fournisseur (journaux d'abus, 30 jours au plus selon ses conditions d'utilisation de l'API) restent à vérifier et à indiquer dans la politique de confidentialité.

## Ajouts prévus en V2 et en V3

Les versions suivantes ajoutent des tables et des colonnes, sans modifier celles de la V1.

| Version | Table ou colonne | Contenu | Parcours |
| --- | --- | --- | --- |
| V2 | `suggestions` | Créée par #137, avec `email_analyses` et `thread_readings` (#148) : voir « Lecture des conversations par l'agent ». Prévu à l'origine : `project_id`, `email_id`, `target_type` (event, document, contact), `payload` en jsonb, `status` (pending, accepted, edited, rejected), `decided_by_id`, `decided_at` | 3, 4, 7 |
| V2 | `search_conversations` et `search_messages` | Créées par #173 : voir « Pièces lues par l'agent et assistant de recherche ». Prévu à l'origine : `conversations` et `messages`, questions posées à l'agent ; chaque message a un `role`, un `content` et ses `sources` en jsonb. Les conversations appartiennent à l'utilisateur, pas au projet | 8 |
| V2 | `notifications` | `user_id`, `project_id`, `kind`, une cible polymorphe, `read_at` | 10 |
| V3 | `origin` et `author_id` | Sur `events`, `contacts` et `documents` : `email`, `agent` ou `user`, et l'auteur de la saisie | 12, 13 |
| V3 | `project_views` | `project_id`, `template` (par exemple `budget_immo`), `data` en jsonb | 14 |

Les colonnes `origin` et `author_id` gagnent à être créées dès la V1, avec la valeur `email` par défaut : elles ne coûtent rien et évitent une migration de données en V3.

## Décisions prises

- **Phases** : pas de table `phases`. La phase est un texte libre dans `events`, et un événement peut exister sans phase ; `events` porte donc directement un `project_id`.
- **Organisations** : pas de table `organizations`. L'organisation est un texte libre dans `contacts`, prérempli à partir du domaine de l'adresse.
- **Adresses et participants** : pas de table `email_addresses` ni `email_participants`. L'expéditeur, les destinataires et les copies sont stockés dans `emails`, en texte et en tableaux PostgreSQL normalisés, et un contact se relie à ses mails par son adresse.
- **Événements et actions** : une seule table `events`, distinguée par `kind`.
- **Versions des pièces** : pas de table `document_versions`. Chaque version est une ligne de `documents`, rattachée à la première version par `original_id`.

## Code DBML pour dbdiagram.io

À coller dans [dbdiagram.io](https://dbdiagram.io) pour obtenir un diagramme dont on peut déplacer les tables. Les colonnes `created_at` et `updated_at`, ajoutées par Rails, sont omises.

```text
Table users {
  id bigint [pk]
  email varchar [unique, not null]
  encrypted_password varchar [not null]
  first_name varchar
  failed_attempts integer [default: 0]
  locked_at timestamp
  erasing_at timestamp [note: 'suppression du compte demandée (#165)']
}

Table mail_accounts {
  id bigint [pk]
  user_id bigint [ref: > users.id, not null]
  provider varchar [not null, note: 'gmail, outlook']
  address varchar [not null, note: 'en minuscules']
  access_token text [note: 'chiffré par Rails']
  refresh_token text [note: 'chiffré par Rails']
  token_expires_at timestamp
  scopes varchar
  sync_cursor varchar [note: 'historyId Gmail, deltaLink Outlook']
  last_synced_at timestamp
  status varchar [not null, note: 'active, revoked, error']
  indexes { (user_id, provider, address) [unique] }
}

Table projects {
  id bigint [pk]
  title varchar [not null]
  kind varchar
  status varchar
}

Table memberships {
  id bigint [pk]
  user_id bigint [ref: > users.id, not null]
  project_id bigint [ref: > projects.id, not null]
  role varchar [not null, note: 'owner en V1']
  indexes { (user_id, project_id) [unique] }
}

Table emails {
  id bigint [pk]
  user_id bigint [ref: > users.id, not null]
  mail_account_id bigint [ref: > mail_accounts.id, note: 'boîte qui a importé le mail en premier ; vide si importé en fichier. Les boîtes qui l\'ont reçu sont dans mailbox_messages']
  message_id varchar [unique, not null]
  from_address varchar [not null, note: 'en minuscules']
  from_name varchar
  to_addresses "varchar[]" [default: `'{}'`, note: 'en minuscules, index GIN']
  cc_addresses "varchar[]" [default: `'{}'`, note: 'en minuscules, index GIN']
  subject varchar
  body_text text
  sent_at timestamp
  in_reply_to varchar
  indexes { from_address }
}

Table mailbox_messages {
  id bigint [pk]
  email_id bigint [ref: > emails.id, not null]
  mail_account_id bigint [ref: > mail_accounts.id, not null]
  gmail_message_id varchar [not null, note: 'identifiant Gmail du mail dans cette boîte']
  gmail_thread_id varchar [not null, note: 'identifiant Gmail du fil dans cette boîte']
  label_ids "varchar[]" [default: `'{}'`, not null, note: 'libellés posés par cette boîte à la dernière synchronisation, index GIN']
  indexes {
    email_id
    (mail_account_id, gmail_message_id) [unique]
    (mail_account_id, gmail_thread_id)
  }
}

Table project_emails {
  id bigint [pk]
  project_id bigint [ref: > projects.id, not null]
  email_id bigint [ref: > emails.id, not null]
  added_by_id bigint [ref: > users.id]
  source varchar [not null, default: 'file', note: 'label, file']
  removed_at timestamp [note: 'retiré à la main, seul moyen d\'écarter un mail ; la synchronisation ne le rattache plus']
  indexes { (project_id, email_id) [unique] }
}

Table project_labels {
  id bigint [pk]
  project_id bigint [ref: > projects.id, not null]
  mail_account_id bigint [ref: > mail_accounts.id, not null]
  gmail_label_id varchar [not null, note: 'identifiant stable, par exemple Label_12']
  name varchar [note: 'nom affiché, rafraîchi à chaque synchronisation']
  indexes { (project_id, mail_account_id, gmail_label_id) [unique] }
}

Table contacts {
  id bigint [pk]
  project_id bigint [ref: > projects.id, not null]
  address varchar [note: 'en minuscules']
  name varchar
  organization varchar
  phone varchar
  role varchar
  tag varchar
  reviewed_at timestamp [note: 'acceptation ou refus, #172']
  status varchar [not null, default: 'accepted', note: 'pending, accepted, rejected (#172)']
  indexes {
    (project_id, address) [unique]
    (project_id, status)
  }
}

Table documents {
  id bigint [pk]
  project_id bigint [ref: > projects.id, not null]
  email_id bigint [ref: > emails.id]
  original_id bigint [ref: > documents.id, note: 'première version ; vide pour elle-même']
  name varchar
  file_type varchar
  tag varchar
  checksum varchar
  url varchar
  received_at timestamp
  note text
  extracted_text text [note: 'texte extrait (PDF, DOCX), #173']
  extraction_status varchar [not null, default: 'pending', note: 'pending, processing, completed, empty, unsupported, failed']
  extraction_error text
  extracted_at timestamp
  status varchar [not null, default: 'accepted', note: 'pending, accepted, rejected (#172)']
  indexes {
    original_id
    (project_id, checksum) [unique]
    (project_id, status)
    extraction_status
  }
}

Table events {
  id bigint [pk]
  project_id bigint [ref: > projects.id, not null]
  contact_id bigint [ref: > contacts.id]
  email_id bigint [ref: > emails.id]
  kind varchar [not null, note: 'event, task']
  phase varchar
  title varchar
  starts_on date
  ends_on date [note: 'fin d\'une période, échéance d\'une tâche']
  status varchar [note: 'open, done pour une tâche']
}

Table event_changes {
  id bigint [pk]
  event_id bigint [ref: > events.id, not null]
  user_id bigint [ref: > users.id]
  suggestion_id bigint [ref: > suggestions.id]
  email_id bigint [ref: > emails.id]
  action varchar [not null, note: 'created, updated']
  field_changes jsonb [not null, note: '{ champ: [ancienne, nouvelle] }']
  created_at timestamp
}

Table email_analyses {
  id bigint [pk]
  email_id bigint [ref: > emails.id, not null]
  project_id bigint [ref: > projects.id, note: 'projet qui a servi de contexte']
  requested_by_id bigint [ref: > users.id]
  trigger_source varchar [not null, note: 'automatic, manual']
  status varchar [not null, note: 'queued, running, completed, failed']
  summary text
  result jsonb
  context_snapshot jsonb
  provider varchar
  model varchar
  prompt_version varchar
  started_at timestamp
  completed_at timestamp
  error_message text
}

Table suggestions {
  id bigint [pk]
  email_id bigint [ref: > emails.id, not null]
  email_analysis_id bigint [ref: > email_analyses.id, not null]
  project_id bigint [ref: > projects.id]
  document_id bigint [ref: > documents.id]
  event_id bigint [ref: > events.id, note: 'élément mis à jour (#230)']
  kind varchar [not null, note: 'event, task, document, amount']
  status varchar [not null, note: 'pending, accepted, rejected']
  payload jsonb [note: 'changes : changements proposés pour une mise à jour (#230)']
  evidence jsonb
  source_type varchar
  source_reference jsonb
  confidence decimal
  fingerprint varchar [not null]
  provider varchar
  model varchar
  prompt_version varchar
  indexes {
    (email_analysis_id, fingerprint) [unique]
  }
}

Table thread_readings {
  id bigint [pk]
  project_id bigint [ref: > projects.id, not null]
  thread_key varchar [not null, note: 'Email.thread_keys']
  email_id bigint [ref: > emails.id, not null, note: 'mail le plus récent du fil, au moment de la lecture']
  email_analysis_id bigint [ref: > email_analyses.id, not null, note: 'porte l\'état de la lecture']
  indexes {
    (project_id, thread_key) [unique]
  }
}

Table document_analyses {
  id bigint [pk]
  document_id bigint [ref: > documents.id, not null, note: 'la version analysée']
  requested_by_id bigint [ref: > users.id]
  status varchar [not null, default: 'queued', note: 'queued, running, completed, failed']
  summary text
  result jsonb [not null, default: '{}']
  context_snapshot jsonb [not null, default: '{}']
  provider varchar
  model varchar
  prompt_version varchar
  started_at timestamp
  completed_at timestamp
  error_message text
  indexes {
    (document_id, created_at)
    status
  }
}

Table search_conversations {
  id bigint [pk]
  user_id bigint [ref: > users.id, not null, note: 'conversation privée']
  title varchar [not null, default: 'Nouvelle conversation']
  indexes {
    (user_id, updated_at)
  }
}

Table search_messages {
  id bigint [pk]
  search_conversation_id bigint [ref: > search_conversations.id, not null]
  role varchar [not null, note: 'user, assistant']
  content text [not null]
  sources jsonb [not null, default: '[]', note: 'sources citées, avec leur extrait']
  indexes {
    (search_conversation_id, created_at)
  }
}

Table erased_messages {
  id bigint [pk]
  user_id bigint [not null, ref: > users.id, note: 'utilisateur qui avait reçu le mail']
  message_id_digest varchar [not null, note: 'SHA-256 du Message-ID d\'un mail effacé (#165)']
  created_at timestamp

  indexes { (user_id, message_id_digest) [unique] }
}
```
