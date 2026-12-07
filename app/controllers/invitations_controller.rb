require "digest"
require "securerandom"

class InvitationsController < ApplicationController
  include HomeLoading

  skip_before_action :authenticate_user!, only: %i[show register]

  before_action :set_invitation, only: %i[show accept register]
  before_action :set_project, only: %i[new create]
  before_action :authorize_project_owner!, only: %i[new create]

  # La fenêtre d'invitation s'ouvre par-dessus l'accueil, depuis « Régler le partage » d'une carte de projet
  layout -> { action_name == "new" ? home_layout : "application" }

  def new
    load_home unless turbo_frame_request?
  end

  def create
    email = params.require(:invitation).permit(:email)[:email].to_s.strip.downcase
    return invalid_email unless email.match?(/\A[^@\s]+@[^@\s]+\z/)
    return existing_member if @project.users.where("LOWER(users.email) = ?", email).exists?

    save_invitation(email)
  end

  def show
    user_signed_in? ? render_signed_in_invitation : render_guest_invitation
  end

  def accept
    @invitation.accept!(current_user)
    redirect_to project_path(@invitation.project),
                notice: "Vous avez rejoint le projet."
  rescue ActiveRecord::RecordNotFound
    head :not_found
  end

  def register
    return redirect_to invitation_path(params[:token]) if user_signed_in?

    @user = User.new(params.require(:user).permit(:password, :password_confirmation))
    @user.email = @invitation.email

    if @user.save
      redirect_to new_user_session_path,
                  notice: "Compte créé. Confirmez votre adresse email, puis revenez à votre invitation."
    else
      render :register, status: :unprocessable_entity
    end
  end

  private

  def invalid_email
    redirect_to root_path, alert: "Adresse email invalide."
  end

  def existing_member
    redirect_to root_path, alert: "Cette personne est déjà membre du projet."
  end

  def set_invitation
    @invitation = Invitation.find_by_token(params[:token])
    head :not_found unless @invitation&.pending?
  end

  def set_project
    @project = current_user.projects.find(params[:project_id])
  end

  def authorize_project_owner!
    return if current_user.memberships.exists?(project: @project, role: "owner")

    head :forbidden
  end

  def save_invitation(email)
    prepare_invitation(email)
    deliver_invitation if @invitation.save
    redirect_after_invitation_save
  end

  def prepare_invitation(email)
    @token = SecureRandom.urlsafe_base64(32)
    @invitation = @project.invitations.find_or_initialize_by(email: email)
    @invitation.assign_attributes(
      invited_by: current_user,
      token_digest: Digest::SHA256.hexdigest(@token),
      expires_at: 7.days.from_now,
      accepted_at: nil,
      accepted_by: nil
    )
  end

  def deliver_invitation
    InvitationMailer.with(invitation: @invitation, token: @token).invite.deliver_now
  end

  def redirect_after_invitation_save
    if @invitation.persisted? && @invitation.errors.empty?
      redirect_to root_path, notice: "Invitation envoyée à #{@invitation.email}."
    else
      redirect_to root_path, alert: @invitation.errors.full_messages.to_sentence
    end
  end

  def render_signed_in_invitation
    return render(:wrong_account, status: :forbidden) unless current_user.email.casecmp?(@invitation.email)
    return render :unconfirmed unless current_user.confirmed?

    render :show
  end

  def render_guest_invitation
    @user = User.find_by(email: @invitation.email)
    return redirect_existing_user if @user&.confirmed?
    return render :unconfirmed if @user

    @user = User.new(email: @invitation.email)
    render :register
  end

  def redirect_existing_user
    store_location_for(:user, invitation_path(params[:token]))
    redirect_to new_user_session_path,
                notice: "Connectez-vous pour accepter votre invitation."
  end
end
