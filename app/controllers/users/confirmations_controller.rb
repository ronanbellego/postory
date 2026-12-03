module Users
  class ConfirmationsController < Devise::ConfirmationsController
    def show
      @confirmation_user = find_confirmation_user

      return render_invalid_confirmation unless @confirmation_user
      return redirect_if_already_confirmed if already_confirmed?

      render :show
    end

    def confirm
      self.resource = resource_class.confirm_by_token(params[:confirmation_token])

      return render_confirmation_errors unless resource.errors.empty?

      set_flash_message!(:notice, :confirmed)
      redirect_to after_confirmation_path_for(resource_name, resource)
    end

    private

    def find_confirmation_user
      token = params[:confirmation_token].to_s
      return if token.blank?

      resource_class.find_by(confirmation_token: token) ||
        resource_class.find_by(
          confirmation_token: Devise.token_generator.digest(
            resource_class, :confirmation_token, token
          )
        )
    end

    def already_confirmed?
      @confirmation_user.confirmed? &&
        !@confirmation_user.pending_reconfirmation?
    end

    def redirect_if_already_confirmed
      redirect_to new_user_session_path,
                  notice: "Cette adresse email est déjà confirmée."
    end

    def render_invalid_confirmation
      self.resource = resource_class.new
      resource.errors.add(:confirmation_token, :invalid)
      render_confirmation_errors
    end

    def render_confirmation_errors
      render template: "devise/confirmations/new",
             status: :unprocessable_entity
    end
  end
end
