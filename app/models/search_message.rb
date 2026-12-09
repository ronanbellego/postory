class SearchMessage < ApplicationRecord
  ROLES = %w[user assistant].freeze

  belongs_to :search_conversation, inverse_of: :search_messages

  validates :role, inclusion: { in: ROLES }
  validates :content, presence: true
  validates :sources, presence: false

  # Retire des sources citées celles d'un mail ou d'une pièce effacé (#165), avec leur extrait :
  #   SearchMessage.forget_source("email:12")
  def self.forget_source(source_id)
    where("sources @> ?::jsonb", [{ source_id: }].to_json).find_each do |message|
      message.update_columns(sources: message.sources.reject { |source| source["source_id"] == source_id })
    end
  end
end
