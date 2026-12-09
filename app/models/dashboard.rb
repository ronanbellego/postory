# Tableau de bord d'un projet (#152, #175) : les suggestions à traiter, mail par mail, puis tous les mails du
# projet (le tableau des Données brutes, RawData). Chaque mail à traiter montre l'état de lecture de son fil par
# l'agent, ses suggestions groupées par vue native et les pièces qu'il a apportées à la Bibliothèque.
#
#   dashboard = Dashboard.new(project, today: Date.current)
#   dashboard.emails_to_process          # mails qui portent une suggestion à examiner, du plus récent au plus ancien
#   dashboard.reading_state(email)       # "read", "reading" ou "unread" (ProjectReading::STATES)
#   dashboard.suggestions(email)         # { "timeline" => [...], "library" => [...] }
#   dashboard.pieces(email)              # pièces et versions de la Bibliothèque venues du mail
#   dashboard.pending_suggestions_count  # suggestions à examiner, celles qui sont listées
#
# Un mail quitte la liste quand toutes ses suggestions sont acceptées ou refusées : il reste dans les Données
# brutes, avec l'état de ses suggestions (RawData#suggestion_state). Les montants ne s'affichent pas : aucune vue
# ne les exploite encore (Suggestion.to_examine les écarte).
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
    @emails_to_process ||= project.emails.where(id: to_examine.select(:email_id))
                                  .order(Arel.sql("emails.sent_at DESC NULLS LAST"), id: :desc).to_a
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

  # Une suggestion portée par un mail retiré du projet n'est plus à examiner
  def pending_suggestions_count
    @pending_suggestions_count ||= to_examine.count
  end

  private

  def reading
    @reading ||= ProjectReading.new(project)
  end

  def to_examine
    project.suggestions.to_examine.where(email_id: project.emails.select("emails.id"))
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
    @pieces_by_email ||= project.documents.where(email_id: email_ids).order(:received_at, :id).group_by(&:email_id)
  end
end
