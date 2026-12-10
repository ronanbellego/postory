module Ai
  # « Tout accepter » (#41) : accepte une à une les suggestions données, comme le bouton de chacune
  # (SuggestionAcceptor). Celle que l'agent a mal remplie (date illisible, tâche annulée, valeur refusée) n'arrête
  # pas les autres : elle reste à examiner, à corriger par « Modifier ».
  class SuggestionBatchAcceptor
    Result = Data.define(:accepted, :skipped)

    def initialize(project:, suggestions:, user: nil)
      @project = project
      @suggestions = suggestions
      @user = user
    end

    def call
      accepted = 0
      skipped = 0
      @suggestions.each do |suggestion|
        SuggestionAcceptor.new(suggestion:, project: @project, user: @user).call
        accepted += 1
      rescue SuggestionAcceptor::InvalidSuggestion, ActiveRecord::RecordInvalid, KeyError
        skipped += 1
      end
      Result.new(accepted:, skipped:)
    end
  end
end
