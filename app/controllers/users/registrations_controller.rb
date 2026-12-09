module Users
  # « Supprimer mon compte » (#165) : après confirmation par le mot de passe, le compte est marqué en cours de
  # suppression (users.erasing_at : plus de connexion ni de synchronisation Gmail), l'utilisateur déconnecté, et
  # ses données sont effacées en arrière-plan (EraseAccountJob, AccountEraser).
  class RegistrationsController < Devise::RegistrationsController
    def destroy
      unless resource.valid_password?(params.dig(:user, :current_password).to_s)
        redirect_to edit_user_registration_path, status: :see_other,
                                                 alert: "Mot de passe incorrect : le compte n'a pas été supprimé."
        return
      end

      resource.update_columns(erasing_at: Time.current)
      EraseAccountJob.perform_later(resource)
      Devise.sign_out_all_scopes ? sign_out : sign_out(resource_name)
      redirect_to new_user_session_path, status: :see_other,
                                         notice: "Votre compte est en cours de suppression, avec vos données."
    end
  end
end
