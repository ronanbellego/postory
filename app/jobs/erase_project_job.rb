# Supprime un projet et ses données (#165), en arrière-plan : voir ProjectEraser. Les membres n'y ont déjà plus
# accès (ProjectErasuresController).
class EraseProjectJob < ApplicationJob
  queue_as :default

  retry_on StandardError, wait: :polynomially_longer, attempts: 5
  discard_on ActiveJob::DeserializationError # déjà supprimé

  def perform(project)
    ProjectEraser.new(project).call
  end
end
