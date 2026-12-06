class InvitationMailer < ApplicationMailer
  def invite
    @invitation = params[:invitation]
    @token = params[:token]

    mail(
      to: @invitation.email,
      subject: "Invitation à rejoindre #{@invitation.project.title} sur #{Rails.configuration.x.app_name}"
    )
  end
end
