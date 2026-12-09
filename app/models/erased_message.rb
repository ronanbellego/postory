require "digest"

# Un mail effacé pour de bon (#165) : seule l'empreinte de son Message-ID est gardée, pour que l'import Gmail
# ne le ramène pas (EmailImporter). Ni le Message-ID ni le contenu du mail ne sont conservés.
class ErasedMessage < ApplicationRecord
  validates :message_id_digest, presence: true, uniqueness: true

  def self.digest(message_id)
    Digest::SHA256.hexdigest(message_id.to_s.strip.downcase)
  end

  def self.erased?(message_id)
    exists?(message_id_digest: digest(message_id))
  end

  def self.record(message_id)
    insert_all([{ message_id_digest: digest(message_id) }], unique_by: :message_id_digest)
  end
end
