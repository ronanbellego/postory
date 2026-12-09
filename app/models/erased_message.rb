require "digest"

# Un mail effacé pour de bon (#165) : seule l'empreinte de son Message-ID est gardée, pour chaque utilisateur qui
# l'avait reçu, pour que l'import ne le ramène pas chez lui (EmailImporter). Un autre compte qui reçoit le même mail
# peut toujours l'importer. Ni le Message-ID ni le contenu du mail ne sont conservés.
class ErasedMessage < ApplicationRecord
  belongs_to :user

  validates :message_id_digest, presence: true, uniqueness: { scope: :user_id }

  def self.digest(message_id)
    Digest::SHA256.hexdigest(message_id.to_s.strip.downcase)
  end

  def self.erased?(message_id, user)
    exists?(user:, message_id_digest: digest(message_id))
  end

  # user_ids : les utilisateurs qui avaient reçu le mail
  def self.record(message_id, user_ids)
    rows = user_ids.compact.uniq.map { |user_id| { user_id:, message_id_digest: digest(message_id) } }
    insert_all(rows, unique_by: %i[user_id message_id_digest]) if rows.any?
  end
end
