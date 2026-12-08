# Tableau de bord d'un projet (#152) : le bloc « À surveiller », puis les derniers mails rattachés, chacun avec
# l'état de lecture de son fil par l'agent et ce que l'agent en tire pour chaque vue native.
#
#   dashboard = Dashboard.new(project, today: Date.current)
#   dashboard.next_deadline              # tâche ouverte dont la date à surveiller est la plus proche, ou nil
#   dashboard.late_tasks                 # tâches ouvertes en retard, la plus ancienne d'abord
#   dashboard.recent_emails              # derniers mails rattachés, du plus récent au plus ancien
#   dashboard.reading_state(email)       # "read", "reading" ou "unread" (ProjectReading::STATES)
#   dashboard.suggestions(email)         # { "timeline" => [...], "library" => [...], nil => [montants] }
#   dashboard.pieces(email)              # pièces et versions de la Bibliothèque venues du mail
#   dashboard.new_contacts(email)        # contacts apparus dans le projet avec ce mail, jamais revus
#   dashboard.pending_suggestions_count  # suggestions à examiner, sur les mails encore rattachés
#   dashboard.older_emails_with_suggestions_count  # mails plus anciens qui en portent encore
#
# Seules les suggestions de la Timeline s'acceptent ici. Les pièces et les contacts entrent encore dans la
# Bibliothèque et l'Annuaire dès le rattachement du mail : ils sont montrés pour information.
class Dashboard
  RECENT_EMAILS_LIMIT = 8

  attr_reader :project, :today

  def initialize(project, today:)
    @project = project
    @today = today
  end

  def recent_emails
    @recent_emails ||= project.emails.order(Arel.sql("emails.sent_at DESC NULLS LAST"), id: :desc)
                              .limit(RECENT_EMAILS_LIMIT).to_a
  end

  def emails?
    recent_emails.any?
  end

  def reading_state(email)
    reading.state_of(email)
  end

  # Suggestions en attente du mail, par vue : la Timeline, la Bibliothèque, puis les autres (clé nil)
  def suggestions(email)
    suggestions_by_email.fetch(email.id, {})
  end

  def pieces(email)
    pieces_by_email.fetch(email.id, [])
  end

  def new_contacts(email)
    new_contacts_by_email.fetch(email.id, [])
  end

  # Le mail a-t-il quelque chose à montrer sous sa ligne ?
  def details?(email)
    suggestions(email).any? || pieces(email).any? || new_contacts(email).any?
  end

  # Action ouverte dont l'échéance est la plus proche, ou attente dont la réponse est attendue au plus tôt,
  # à partir d'aujourd'hui : une tâche en retard est dans late_tasks
  def next_deadline
    open_tasks.select { |task| task.deadline && task.deadline >= today }.min_by { |task| [task.deadline, task.id] }
  end

  def late_tasks
    open_tasks.select { |task| task.late?(today) }.sort_by { |task| [task.deadline, task.id] }
  end

  # Une suggestion portée par un mail retiré du projet n'est plus à examiner
  def pending_suggestions_count
    @pending_suggestions_count ||= to_examine.count
  end

  def older_emails_with_suggestions_count
    project.emails.where(id: to_examine.select(:email_id)).where.not(id: recent_emails.map(&:id)).count
  end

  private

  def open_tasks
    @open_tasks ||= project.events.open_tasks.to_a
  end

  def reading
    @reading ||= ProjectReading.new(project)
  end

  def to_examine
    project.suggestions.to_examine.where(email_id: project.emails.select("emails.id"))
  end

  def recent_ids
    recent_emails.map(&:id)
  end

  def suggestions_by_email
    @suggestions_by_email ||= project.suggestions.pending.where(email_id: recent_ids).order(:created_at, :id)
                                     .group_by(&:email_id)
                                     .transform_values { |list| group_by_view(list) }
  end

  def group_by_view(list)
    grouped = list.group_by(&:view)
    ["timeline", "library", nil].each_with_object({}) do |view, result|
      result[view] = grouped[view] if grouped[view]
    end
  end

  def pieces_by_email
    @pieces_by_email ||= project.documents.where(email_id: recent_ids).order(:received_at, :id).group_by(&:email_id)
  end

  # Un contact jamais revu se montre sous le mail où il est apparu dans le projet (son premier mail daté, la règle
  # de la colonne « Apparition dans le projet » de l'Annuaire), et seulement si ce mail est parmi les derniers.
  # reviewed_at n'est encore rempli par aucun écran : sans cette règle, une notaire qui écrit depuis deux mois
  # serait toujours un « nouveau contact ».
  def new_contacts_by_email
    @new_contacts_by_email ||= begin
      first_ids = first_email_id_by_address
      project.contacts.where(reviewed_at: nil).where.not(address: nil).order(:id)
             .group_by { |contact| first_ids[contact.address] }.slice(*recent_ids)
    end
  end

  # Premier mail du projet où figure chaque adresse : le plus ancien daté, sinon le premier enregistré
  def first_email_id_by_address
    project.emails.select(:id, :from_address, :to_addresses, :cc_addresses)
           .order(Arel.sql("emails.sent_at ASC NULLS LAST"), :id)
           .each_with_object({}) { |email, ids| email.addresses.each { |address| ids[address] ||= email.id } }
  end
end
