# Supprime un compte et ses données (#165), en arrière-plan : voir AccountEraser. Le compte est déjà marqué en cours
# de suppression (users.erasing_at) et l'utilisateur déconnecté (Users::RegistrationsController). Un échec est
# réessayé ; au-delà, ResumeAccountErasuresJob relance chaque jour les suppressions restées en plan.
class EraseAccountJob < ApplicationJob
  queue_as :default

  # Un seul effacement à la fois par compte, si la relance quotidienne croise un essai en cours
  limits_concurrency to: 1, key: :id.to_proc, duration: 1.hour

  retry_on StandardError, wait: :polynomially_longer, attempts: 5
  discard_on ActiveJob::DeserializationError # déjà supprimé

  def perform(user)
    return unless user.erasing_at # suppression annulée, ou compte jamais marqué

    AccountEraser.new(user).call
  end
end
