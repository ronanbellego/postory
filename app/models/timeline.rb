# Timeline d'un projet : les mails, les événements et les tâches réunis sur une seule frise.
#
#   timeline = Timeline.new(project, today: Date.current)
#   timeline.items        # éléments datés dans l'ordre chronologique, puis les non datés
#   timeline.days         # un jour par ligne, du premier au dernier élément, aujourd'hui compris
#   timeline.phases       # phases dans l'ordre de leur premier élément
#   timeline.phase_spans  # étendue de chaque phase et sa colonne, pour la roadmap
#
# Le filtrage, le tri et le choix de la vue (condensée ou calendrier) se font dans le
# navigateur : la Timeline fournit tous les éléments et tous les jours.
class Timeline
  FAMILIES = %w[mail event task].freeze

  # Un élément de la frise, quelle que soit sa famille.
  # state : "past", "ongoing" (commencé, pas fini), "upcoming" (aujourd'hui compris) ou "undated".
  Item = Data.define(:family, :record, :date, :end_date, :time, :title, :subtitle, :phase, :status, :state) do
    def dated?
      !date.nil?
    end

    def dom_id
      "timeline-#{family}-#{record.id}"
    end
  end

  attr_reader :project, :today

  def initialize(project, today: Date.current)
    @project = project
    @today = today
  end

  def items
    @items ||= begin
      all = mail_items + event_items
      dated, undated = all.partition(&:dated?)
      dated.sort_by { |item| sort_key(item) } + undated.sort_by { |item| [family_rank(item), item.title.to_s] }
    end
  end

  def dated_items
    @dated_items ||= items.select(&:dated?)
  end

  def undated_items
    @undated_items ||= items.reject(&:dated?)
  end

  delegate :days, :row_of, :phase_spans, :lane_count, to: :roadmap

  def phases
    @phases ||= begin
      firsts = {}
      items.each do |item|
        next if item.phase.blank?

        firsts[item.phase] = [firsts[item.phase], item.date].compact.min
      end
      dated, undated = firsts.partition { |_phase, first| first }
      dated.sort_by { |phase, first| [first, phase] }.map(&:first) + undated.map(&:first).sort
    end
  end

  # Rang d'une phase, pour lui donner une couleur stable dans la vue
  def phase_index(phase)
    phases.index(phase)
  end

  def unphased?
    items.any? { |item| item.phase.blank? }
  end

  def counts
    FAMILIES.index_with { |family| items.count { |item| item.family == family } }
  end

  def empty?
    items.empty?
  end

  # Suggestions de l'agent encore à examiner, affichées sous le mail dont elles viennent : un mail qui en porte
  # reste « à traiter » tant qu'elles ne sont ni acceptées ni refusées
  def suggestions_for(email)
    suggestions_by_email.fetch(email.id, [])
  end

  # Pièces jointes et contacts à valider, sous le même mail que les suggestions (#172)
  def reviews = (@reviews ||= PendingReviews.new(project))

  # Ce qui attend une décision sous un mail : suggestions de l'agent, pièces jointes et contacts à valider
  def to_examine?(email) = [suggestions_for(email), reviews.pieces_for(email), reviews.contacts_for(email)].any?(&:any?)

  # Nombre de suggestions de l'agent à examiner sous les mails de la Timeline (#41) ;
  # les éléments à valider se comptent par reviews.count (#249)
  def suggestion_count = suggestions_by_email.values.sum(&:size)

  private

  def roadmap
    @roadmap ||= Roadmap.new(dated_items, phases: phases, today: today)
  end

  def mail_items
    project.emails.map do |email|
      date = email.sent_at&.to_date
      Item.new(family: "mail", record: email, date: date, end_date: nil, time: email.sent_at,
               title: email.subject.presence || "(Sans objet)",
               subtitle: email.from_name.presence || email.from_address,
               phase: nil, status: nil, state: state_for(date, nil))
    end
  end

  def event_items
    project.events.includes(:contact, :email, event_changes: %i[user email]).map do |event|
      date = event.starts_on || event.ends_on
      end_date = end_date_for(event)
      Item.new(family: event.kind, record: event, date: date, end_date: end_date, time: nil,
               title: event.title.presence || "(Sans titre)",
               subtitle: event.contact&.name || event.contact&.organization,
               phase: event.phase.presence, status: event.status, state: state_for(date, end_date))
    end
  end

  # Une fin n'a de sens qu'après un début : sans début, ends_on sert de date à l'élément.
  def end_date_for(event)
    return if event.starts_on.nil? || event.ends_on.nil?

    event.ends_on if event.ends_on > event.starts_on
  end

  def state_for(date, end_date)
    return "undated" if date.nil?
    return "upcoming" if date >= today
    return "ongoing" if end_date && end_date >= today

    "past"
  end

  # Même jour : les événements et les tâches (datés au jour) d'abord, puis les mails par heure d'envoi.
  def sort_key(item)
    [item.date, item.time ? item.time.seconds_since_midnight : -1, family_rank(item), item.title.to_s]
  end

  def family_rank(item)
    FAMILIES.index(item.family)
  end

  def suggestions_by_email
    @suggestions_by_email ||= project.suggestions_to_examine.includes(:event)
                                     .order(:created_at, :id).group_by(&:email_id)
  end
end
