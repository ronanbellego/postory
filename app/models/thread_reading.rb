# Dernière lecture d'un fil de conversation par l'agent, pour un projet (#148). email est le mail le plus récent du
# fil au moment de la lecture ; l'analyse (email_analysis) porte l'état de la lecture : queued, running, completed
# ou failed. Les fils à lire d'un projet se calculent dans ProjectReading.
class ThreadReading < ApplicationRecord
  belongs_to :project
  belongs_to :email
  belongs_to :email_analysis

  validates :thread_key, presence: true, uniqueness: { scope: :project_id }

  # La lecture porte-t-elle sur le dernier mail du fil, et n'a-t-elle pas échoué ?
  def covers?(latest_email)
    email_id == latest_email.id && email_analysis.status != "failed"
  end

  def done?
    email_analysis.status == "completed"
  end
end
