class InvitationMailer < ApplicationMailer
  def invite
    @invitation = params[:invitation]
    @token = params[:token]

    mail(
      to: @invitation.email,
      subject: "Invitation à rejoindre #{@invitation.project.title} sur Postory"
    )
  end
end
