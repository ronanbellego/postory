# Supprime un compte et ses données (#165), en arrière-plan : voir AccountEraser. Le compte est déjà verrouillé et
# l'utilisateur déconnecté (Users::RegistrationsController).
class EraseAccountJob < ApplicationJob
  queue_as :default

  discard_on ActiveJob::DeserializationError # déjà supprimé

  def perform(user)
    AccountEraser.new(user).call
  end
end
