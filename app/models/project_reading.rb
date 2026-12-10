# Lecture des conversations d'un projet par l'agent (#148). L'agent ne lit pas les mails un par un : il lit chaque
# fil de conversation du projet, en analysant son mail le plus récent avec les précédents en contexte. Un fil est
# « à lire » s'il n'a jamais été lu, si un mail y est arrivé depuis sa dernière lecture, ou si celle-ci a échoué.
#
# Deux déclencheurs, un seul état :
# - au fil de l'eau : après une synchronisation Gmail, un projet qui n'a que quelques fils à lire (au plus
#   AI_AUTO_READING_THRESHOLD, 5 par défaut) les fait lire tout seul, si AI_AUTO_ANALYSIS_ENABLED est activé ;
# - lecture initiale : au-delà (import d'un libellé, rattrapage, beaucoup de vieux fils libellés d'un coup), rien ne
#   part tout seul ; la Timeline propose « Faire lire par l'agent » (ProjectReadingsController).
#
# Les mails retirés du projet ne sont pas lus : les fils viennent de project.emails.
class ProjectReading
  DEFAULT_THRESHOLD = 5
  # État de lecture d'un fil : lu, en cours de lecture (en file ou en cours d'analyse), à lire
  STATES = %w[read reading unread].freeze

  def self.automatic?
    ActiveModel::Type::Boolean.new.cast(ENV.fetch("AI_AUTO_ANALYSIS_ENABLED", "false")) || false
  end

  def self.threshold
    Integer(ENV.fetch("AI_AUTO_READING_THRESHOLD", DEFAULT_THRESHOLD))
  rescue ArgumentError, TypeError
    DEFAULT_THRESHOLD
  end

  # Après une synchronisation : chaque projet qui a quelques fils à lire, sans dépasser le seuil, les fait lire
  def self.after_sync(projects)
    return unless automatic?

    projects.each do |project|
      reading = new(project)
      reading.start!(trigger_source: "automatic") if reading.unread_count.between?(1, threshold)
    end
  end

  def initialize(project)
    @project = project
  end

  # Mail le plus récent de chaque fil du projet, par clé de fil (Email.thread_keys)
  def threads
    @threads ||= begin
      emails = @project.emails.reload.to_a # pas la liste gardée en mémoire par le projet : un mail a pu arriver
      @thread_keys = Email.thread_keys(emails)
      emails.group_by { |email| @thread_keys[email.id] }
            .transform_values { |list| list.max_by { |email| [email.sent_at || email.created_at, email.id] } }
    end
  end

  # État de lecture du fil d'un mail du projet (STATES) : un mail prend l'état de son fil, que l'agent lit en entier
  def state_of(email)
    threads
    key = @thread_keys[email.id]
    reading = readings[key]
    return "unread" unless key && reading&.covers?(threads[key])

    reading.done? ? "read" : "reading"
  end

  def unread
    threads.reject { |key, latest| readings[key]&.covers?(latest) }
  end

  def unread_count
    unread.size
  end

  def total
    threads.size
  end

  def read_count
    current_readings.count(&:done?)
  end

  def in_progress_count
    current_readings.count { |reading| !reading.done? }
  end

  def in_progress?
    in_progress_count.positive?
  end

  # Une clé OpenAI et un modèle sont-ils configurés sur ce serveur ?
  def agent_configured?
    configuration = Ai::Configuration.new
    configuration.api_key.present? && configuration.model.present?
  end

  # Fait lire tous les fils à lire : une analyse par fil, dans le contexte du projet, mise en file après l'écriture
  # en base (un worker ne doit pas chercher une analyse pas encore enregistrée). Renvoie le nombre de fils.
  def start!(trigger_source:, requested_by: nil)
    analyses = @project.with_lock do
      reset
      unread.map { |key, latest| queue(key, latest, trigger_source, requested_by) }
    end
    analyses.each { |analysis| AnalyzeEmailJob.perform_later(analysis.id) }
    analyses.size
  end

  # Fait lire la conversation d'un mail du projet (« Lire le mail », #226), si elle est à lire : l'agent lit le fil
  # en entier, comme pour start!. Renvoie l'analyse lancée, ou nil.
  def start_thread!(email, trigger_source:, requested_by: nil)
    analysis = @project.with_lock do
      reset
      key = threads && @thread_keys[email.id]
      queue(key, unread[key], trigger_source, requested_by) if unread[key]
    end
    analysis&.tap { |queued| AnalyzeEmailJob.perform_later(queued.id) }
  end

  # Met à jour le bandeau de lecture de la Timeline ouverte (Turbo Stream « reading » du projet)
  def broadcast
    Turbo::StreamsChannel.broadcast_replace_to(@project, :reading, target: "project-reading",
                                                                   partial: "events/reading",
                                                                   locals: { project: @project, reading: self })
  end

  private

  def readings
    @readings ||= @project.thread_readings.includes(:email_analysis).index_by(&:thread_key)
  end

  def current_readings
    threads.filter_map do |key, latest|
      reading = readings[key]
      reading if reading&.covers?(latest)
    end
  end

  def reset
    @threads = nil
    @thread_keys = nil
    @readings = nil
  end

  def queue(key, latest, trigger_source, requested_by)
    analysis = @project.email_analyses.create!(email: latest, trigger_source:, requested_by:, status: "queued")
    @project.thread_readings.find_or_initialize_by(thread_key: key).update!(email: latest, email_analysis: analysis)
    analysis
  end
end
