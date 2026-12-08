module Ai
  # L'extrait d'une source envoyé à l'assistant de recherche (#173) : le passage de MAX_CHARS caractères qui contient
  # le plus de mots différents de la question (à égalité, le plus d'occurrences, puis le premier), avec une marge
  # avant le premier mot. Sur un long document, la réponse n'est pas forcément là où un mot de la question apparaît
  # pour la première fois.
  #
  #   Ai::SourceExcerpt.new(%w[depot garantie]).call(texte)   # mots déjà repliés par SearchTerms.fold
  class SourceExcerpt
    MAX_CHARS = 5_000
    MARGIN = 500
    MAX_POSITIONS_PER_TERM = 200

    def initialize(terms)
      @terms = terms
    end

    def call(content)
      text = content.to_s
      return text.first(MAX_CHARS) if text.length <= MAX_CHARS

      positions = term_positions(SearchTerms.fold(text))
      starts = positions.values.flatten.map { |position| [position - MARGIN, 0].max }.uniq
      best = starts.max_by { |start| [*window_score(positions, start), -start] }

      text[best || 0, MAX_CHARS].to_s
    end

    private

    # Pour chaque mot, ses positions dans le texte
    def term_positions(folded)
      @terms.to_h do |term|
        found = []
        index = folded.index(term)
        while index && found.size < MAX_POSITIONS_PER_TERM
          found << index
          index = folded.index(term, index + term.length)
        end
        [term, found]
      end
    end

    # [mots différents, occurrences] dans le passage qui commence à start
    def window_score(positions, start)
      finish = start + MAX_CHARS
      counts = positions.map do |term, list|
        list.count { |position| position >= start && position + term.length <= finish }
      end
      [counts.count(&:positive?), counts.sum]
    end
  end
end
