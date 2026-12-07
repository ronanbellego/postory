# « Délier cette boîte » (#164), dans la fenêtre « Boîte Gmail » : révoque l'accès d'Emailia.me à la boîte et retire
# ses libellés des projets (GmailAccountUnlinker). Les mails déjà importés restent. La fenêtre se rouvre avec un
# message.
class MailAccountLinksController < ApplicationController
  def destroy
    account = current_user.mail_accounts.gmail.find(params[:mail_account_id])
    if GmailAccountUnlinker.new(account).call
      redirect_to mail_accounts_path, notice: "La boîte #{account.address} est déliée : #{helpers.app_name} n'y a " \
                                              "plus accès. Les mails déjà importés restent dans vos projets."
    else
      redirect_to mail_accounts_path, alert: "La boîte #{account.address} est déliée, mais Google n'a pas confirmé " \
                                             "le retrait de l'accès : retirez-le aussi dans votre compte Google " \
                                             "(Sécurité, applications tierces)."
    end
  end
end
