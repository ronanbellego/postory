module Ai
  # Retrouve dans la Timeline l'élément qu'un événement ou une tâche lu par l'agent désigne déjà (#230) : celui
  # dont l'agent a donné l'identifiant (existing_id), à défaut le seul élément au titre semblable. changes dit ce
  # que le mail y change : les dates qu'il donne, l'achèvement d'une tâche, la phase si l'élément n'en a pas.
  # L'intitulé n'est jamais changé : l'utilisateur garde le sien.
  class TimelineMatch
    def initialize(project)
      @project = project
    end

    def call(item, kind)
      return unless @project

      by_id(item["existing_id"]) || by_title(item["title"], kind)
    end

    # { "ends_on" => ["2027-01-15", "2027-01-22"] } ; vide quand le mail ne change rien
    def self.changes(event, item, kind)
      proposed = proposed_values(event, item, kind)
      proposed.each_with_object({}) do |(field, value), changes|
        current = event.public_send(field)&.to_s
        changes[field] = [current, value] if value.present? && value != current
      end
    end

    def self.proposed_values(event, item, kind)
      values = if kind == "event"
                 { "starts_on" => date(item["starts_at"]), "ends_on" => date(item["ends_at"]) }
               else
                 { "ends_on" => date(item["due_at"]) }
               end
      values["status"] = "done" if event.task? && item["status"] == "completed"
      values["phase"] = item["phase"].to_s.squish.presence if event.phase.blank?
      values
    end

    def self.date(value)
      return if value.blank?

      Time.zone.parse(value.to_s)&.to_date&.to_s
    rescue ArgumentError
      nil
    end

    private

    def by_id(id)
      return if id.blank?

      @project.events.find_by(id:)
    end

    def by_title(title, kind)
      matches = @project.events.where(kind:).select { |event| Event.similar_titles?(event.title, title) }
      matches.one? ? matches.first : nil
    end
  end
end
