module Ai
  # Refuse une suggestion de l'agent. Une pièce citée refuse aussi sa pièce jointe si elle attend encore d'être
  # validée ; une pièce déjà acceptée reste dans la Bibliothèque : refuser n'enlève rien (#172).
  class SuggestionRejecter
    def initialize(suggestion:)
      @suggestion = suggestion
    end

    def call
      @suggestion.with_lock do
        raise SuggestionAcceptor::InvalidSuggestion, "Cette suggestion n'est plus en attente." unless pending?

        @suggestion.update!(status: "rejected")
        @suggestion.document.review!("rejected") if @suggestion.document&.pending?
      end
    end

    private

    def pending? = @suggestion.status == "pending"
  end
end
