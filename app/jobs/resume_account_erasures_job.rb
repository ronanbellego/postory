# Relance chaque jour (config/recurring.yml) l'effacement des comptes dont la suppression a été demandée depuis plus
# d'un jour et qui existent encore : EraseAccountJob a échoué ou n'est jamais passé (#165, revue de #208).
class ResumeAccountErasuresJob < ApplicationJob
  queue_as :default

  def perform
    User.erasing.where(erasing_at: ...1.day.ago).find_each { |user| EraseAccountJob.perform_later(user) }
  end
end
