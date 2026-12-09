# Tableau de bord d'un projet (#152, #175, #172) : ce qui attend une décision, mail par mail, puis tous les mails du
# projet (le tableau des Données brutes, RawData). Chaque mail à traiter montre l'état de lecture de son fil par
# l'agent, ses suggestions groupées par vue native, ses pièces jointes et les contacts apparus avec lui.
#
#   dashboard = Dashboard.new(project, today: Date.current)
#   dashboard.emails_to_process     # mails qui portent quelque chose à valider, du plus récent au plus ancien
#   dashboard.reading_state(email)  # "read", "reading" ou "unread" (ProjectReading::STATES)
#   dashboard.suggestions(email)    # { "timeline" => [...], "library" => [...] }
#   dashboard.pieces(email)         # pièces jointes du mail, en attente ou acceptées
#   dashboard.new_contacts(email)   # contacts en attente apparus dans le projet avec ce mail
#   dashboard.pending_count(email)  # ce qui attend une décision sous le mail
#   dashboard.pending_total         # ce qui attend une décision dans le projet
#
# À valider : les suggestions de l'agent pour la Timeline et la Bibliothèque, les pièces jointes et les contacts
# tirés des en-têtes, qui n'entrent dans la Bibliothèque et l'Annuaire qu'une fois acceptés (#172). Une pièce
# citée par une suggestion en attente se valide par cette suggestion : elle n'est pas proposée deux fois.
# Un mail quitte la liste quand tout est décidé ; il reste dans les Données brutes. Les montants ne s'affichent
# pas : aucune vue ne les exploite encore (Suggestion.to_examine les écarte).
class Dashboard
  attr_reader :project, :today

  def initialize(project, today:)
    @project = project
    @today = today
  end

  # Le projet a-t-il des mails rattachés ? Sinon, la page invite à choisir des libellés Gmail.
  def emails?
    @emails = project.emails.exists? if @emails.nil?
    @emails
  end

  def emails_to_process
    @emails_to_process ||= begin
      ids = to_examine.distinct.pluck(:email_id) + pending_pieces.distinct.pluck(:email_id) +
            pending_contacts_by_email.keys
      project.emails.where(id: ids.uniq).order(Arel.sql("emails.sent_at DESC NULLS LAST"), id: :desc).to_a
    end
  end

  def reading_state(email)
    reading.state_of(email)
  end

  # Suggestions à examiner du mail, par vue : la Timeline, puis la Bibliothèque
  def suggestions(email)
    suggestions_by_email.fetch(email.id, {})
  end

  def pieces(email)
    pieces_by_email.fetch(email.id, [])
  end

  def new_contacts(email)
    pending_contacts_by_email.fetch(email.id, [])
  end

  def pending_count(email)
    suggestions(email).values.sum(&:size) + pieces(email).count(&:pending?) + new_contacts(email).size
  end

  def pending_total
    @pending_total ||= to_examine.count + pending_pieces.count + pending_contacts_by_email.values.sum(&:size)
  end

  private

  def reading
    @reading ||= ProjectReading.new(project)
  end

  # Une suggestion portée par un mail retiré du projet n'est plus à examiner
  def to_examine
    project.suggestions.to_examine.where(email_id: project.emails.select("emails.id"))
  end

  # Pièces jointes en attente des mails rattachés, sauf celles qu'une suggestion en attente cite déjà
  def pending_pieces
    project.documents.pending.where(email_id: project.emails.select("emails.id"))
           .where.not(id: covered_document_ids)
  end

  def covered_document_ids
    project.suggestions.to_examine.where.not(document_id: nil).select(:document_id)
  end

  def email_ids
    emails_to_process.map(&:id)
  end

  def suggestions_by_email
    @suggestions_by_email ||= project.suggestions.to_examine.where(email_id: email_ids).order(:created_at, :id)
                                     .group_by(&:email_id)
                                     .transform_values { |list| group_by_view(list) }
  end

  def group_by_view(list)
    grouped = list.group_by(&:view)
    %w[timeline library].each_with_object({}) do |view, result|
      result[view] = grouped[view] if grouped[view]
    end
  end

  def pieces_by_email
    @pieces_by_email ||= project.documents.not_rejected.where(email_id: email_ids).where.not(id: covered_document_ids)
                                .order(:received_at, :id).group_by(&:email_id)
  end

  # Un contact en attente se montre sous le mail où il est apparu dans le projet : son premier mail daté, la règle
  # de la colonne « Apparition dans le projet » de l'Annuaire
  def pending_contacts_by_email
    @pending_contacts_by_email ||= begin
      first_ids = first_email_id_by_address
      project.contacts.pending.where.not(address: nil).order(:id)
             .group_by { |contact| first_ids[contact.address] }.except(nil)
    end
  end

  # Premier mail du projet où figure chaque adresse : le plus ancien daté, sinon le premier enregistré
  def first_email_id_by_address
    project.emails.select(:id, :from_address, :to_addresses, :cc_addresses)
           .order(Arel.sql("emails.sent_at ASC NULLS LAST"), :id)
           .each_with_object({}) { |email, ids| email.addresses.each { |address| ids[address] ||= email.id } }
  end
end
