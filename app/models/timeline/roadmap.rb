class Timeline
  # Mise en page de la frise : un jour par ligne et les phases en colonnes à gauche.
  # Travaille sur les éléments datés, déjà triés, et sur les phases dans leur ordre d'apparition.
  class Roadmap
    # Un jour de la frise, avec ses éléments (aucun pour un jour vide).
    Day = Data.define(:date, :items) do
      def empty?
        items.empty?
      end

      def weekend?
        date.saturday? || date.sunday?
      end
    end

    # Une phase : du début de son premier élément à la fin du dernier (échéances comprises).
    # Deux phases qui se chevauchent prennent deux colonnes (lane) ; celles qui se suivent partagent la leur.
    PhaseSpan = Data.define(:name, :starts_on, :ends_on, :lane)

    def initialize(dated_items, phases:, today:)
      @dated_items = dated_items
      @phases = phases
      @today = today
    end

    # Tous les jours du premier au dernier élément, aujourd'hui inclus
    def days
      return [] if @dated_items.empty?

      @days ||= begin
        by_date = @dated_items.group_by(&:date)
        (first_day..last_day).map { |date| Day.new(date: date, items: by_date.fetch(date, [])) }
      end
    end

    # Rang d'un jour, à partir de 1 (rangée de la grille CSS)
    def row_of(date)
      (date - first_day).to_i + 1
    end

    def phase_spans
      @phase_spans ||= begin
        lane_ends = []
        spans_without_lane.map do |name, starts_on, ends_on|
          lane = lane_ends.index { |lane_end| lane_end < starts_on } || lane_ends.size
          lane_ends[lane] = ends_on
          PhaseSpan.new(name: name, starts_on: starts_on, ends_on: ends_on, lane: lane)
        end
      end
    end

    def lane_count
      phase_spans.empty? ? 0 : phase_spans.map(&:lane).max + 1
    end

    private

    def spans_without_lane
      by_phase = @dated_items.group_by(&:phase)
      @phases.filter_map do |phase|
        phase_items = by_phase[phase]
        [phase, phase_items.map(&:date).min, phase_items.map { |item| finish(item) }.max] if phase_items
      end
    end

    def first_day
      [@dated_items.first.date, @today].min
    end

    def last_day
      [@dated_items.map { |item| finish(item) }.max, @today].max
    end

    def finish(item)
      item.end_date || item.date
    end
  end
end
