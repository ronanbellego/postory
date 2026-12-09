# Efface les mails choisis d'un projet (#165), en arrière-plan : voir EmailEraser
class EraseEmailsJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError # projet supprimé entre-temps

  def perform(project, email_ids)
    EmailEraser.new(project, Email.where(id: email_ids).to_a).call
  end
end
