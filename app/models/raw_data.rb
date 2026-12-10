# Données brutes d'un projet (#19) : les mails tels qu'Emailia.me les a lus, avec ce que l'agent en a extrait.
#
#   raw = RawData.new(project, filter: "amounts")
#   raw.emails           # mails du filtre, les plus récents d'abord, les non datés à la fin
#   raw.counts           # { "all" => 12, "pieces" => 4, "amounts" => 2, "suggestions" => 3, "removed" => 1 }
#   raw.analysis(email)  # dernière lecture terminée de l'agent dans le contexte du projet, ou nil
#   raw.elements(email)  # { "amounts" => 2, "events" => 1 } : éléments repérés par l'agent, par type
#   raw.link(email)      # rattachement au projet (ProjectEmail) : origine et date de retrait
#   raw.pieces(email)    # pièces du projet issues du mail
#   raw.suggestion_state(email)  # "pending", "accepted", "rejected", "partial", ou nil sans suggestion
#
# « Avec suggestions » garde les mails dont une suggestion de l'agent attend d'être examinée (Tableau de bord, #152).
# Le tableau est aussi affiché sous les suggestions à traiter du Tableau de bord (#175).
# Tous ces filtres ne montrent que les mails en vigueur (project.emails), sauf « Retirés » :
# « Retirés » montre les mails écartés par « Retirer de ce projet », qu'on peut y remettre.
class RawData
  FILTERS = %w[all pieces amounts suggestions removed].freeze

  # État des suggestions d'un mail, celles qui alimentent une vue (les montants n'en ont pas encore) :
  # au moins une à examiner, toutes acceptées, toutes refusées, ou certaines acceptées et d'autres refusées
  SUGGESTION_STATES = %w[pending accepted rejected partial].freeze

  # Types d'éléments repérés par l'agent (Ai::EmailAnalyzer::RESULT_ARRAY_FIELDS), dans l'ordre d'affichage
  ELEMENTS = %w[participants events deadlines tasks amounts decisions documents project_updates open_questions].freeze

  # Analyse dont la liste de montants n'est pas vide (une valeur qui n'est pas une liste ne compte pas)
  AMOUNTS_FOUND = "jsonb_typeof(email_analyses.result -> 'amounts') = 'array' " \
                  "AND email_analyses.result -> 'amounts' <> '[]'::jsonb"
  private_constant :AMOUNTS_FOUND

  attr_reader :project, :filter

  def initialize(project, filter: nil)
    @project = project
    @filter = FILTERS.include?(filter) ? filter : FILTERS.first
  end

  def emails
    @emails ||= scope(filter).order(Arel.sql("emails.sent_at DESC NULLS LAST"), :id).to_a
  end

  # Nombre de mails de chaque filtre
  def counts
    @counts ||= FILTERS.index_with { |name| scope(name).count }
  end

  def total
    counts["all"]
  end

  def analysis(email)
    analyses[email.id]
  end

  # État de lecture de la conversation du mail (ProjectReading::STATES) : « Lire le mail » sur un mail à lire (#226).
  # Un mail retiré du projet n'est plus lu : il n'a pas d'état.
  def reading_state(email)
    reading.state_of(email) if active_email_ids.include?(email.id)
  end

  def agent_configured?
    reading.agent_configured?
  end

  def elements(email)
    result = analysis(email)&.result
    return {} unless result.is_a?(Hash)

    ELEMENTS.filter_map { |type| [type, result[type].size] if result[type].is_a?(Array) && result[type].any? }.to_h
  end

  def link(email)
    links[email.id]
  end

  def pieces(email)
    pieces_by_email.fetch(email.id, [])
  end

  def suggestion_state(email)
    statuses = suggestion_statuses[email.id]
    return if statuses.blank?
    return "pending" if statuses.include?("pending")

    statuses.size == 1 ? statuses.first : "partial"
  end

  private

  def reading
    @reading ||= ProjectReading.new(project)
  end

  def active_email_ids
    @active_email_ids ||= project.emails.ids.to_set
  end

  def scope(name)
    case name
    when "removed" then Email.where(id: project.project_emails.where.not(removed_at: nil).select(:email_id))
    when "pieces" then project.emails.where(id: project.documents.select(:email_id))
    when "amounts" then project.emails.where(id: latest_analyses.where(AMOUNTS_FOUND).select(:email_id))
    when "suggestions" then project.emails.where(id: project.suggestions.to_examine.select(:email_id))
    else project.emails
    end
  end

  # Dernière lecture terminée de chaque mail, faite dans le contexte de ce projet (ou avant #148, sans projet) :
  # comme dans la fenêtre du mail, la lecture faite pour un autre projet n'est pas montrée
  def latest_analyses
    latest_ids = EmailAnalysis.where(project: [project, nil], status: "completed")
                              .select("DISTINCT ON (email_analyses.email_id) email_analyses.id")
                              .order("email_analyses.email_id, email_analyses.created_at DESC")
    EmailAnalysis.where(id: latest_ids)
  end

  def analyses
    @analyses ||= latest_analyses.where(email_id: emails.map(&:id)).index_by(&:email_id)
  end

  def links
    @links ||= project.project_emails.where(email_id: emails.map(&:id)).index_by(&:email_id)
  end

  # Statuts distincts des suggestions de chaque mail, dans ce projet
  def suggestion_statuses
    @suggestion_statuses ||= project.suggestions.where(email_id: emails.map(&:id), kind: Suggestion::VIEWS.keys)
                                    .distinct.pluck(:email_id, :status)
                                    .group_by(&:first).transform_values { |pairs| pairs.map(&:last) }
  end

  def pieces_by_email
    @pieces_by_email ||= project.documents.where(email_id: emails.map(&:id)).order(:name).group_by(&:email_id)
  end
end
