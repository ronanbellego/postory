# Enregistre un mail lu par EmailParser (#13), avec son fichier .eml d'origine. Un mail n'est stocké qu'une fois
# (#15) : si son Message-ID est déjà connu, le mail existant est renvoyé tel quel, quelle que soit la boîte ou le
# libellé par lequel il arrive. emails.mail_account_id garde la boîte qui l'a importé en premier.
# Un mail que cet utilisateur a effacé pour de bon (ErasedMessage, #165) n'est pas réimporté : call renvoie nil.
class EmailImporter
  # parsed : le résultat d'EmailParser ; raw : le texte brut du mail, gardé tel quel
  def initialize(parsed, raw:, user:, mail_account: nil)
    @parsed = parsed
    @raw = raw
    @user = user
    @mail_account = mail_account
  end

  def call
    Email.find_by(message_id:) || (create_email unless ErasedMessage.erased?(message_id, @user))
  rescue ActiveRecord::RecordNotUnique
    # Le même mail importé au même moment par un autre job : on reprend celui qui a gagné
    Email.find_by!(message_id:)
  end

  private

  def message_id
    @parsed.attributes.fetch(:message_id)
  end

  def create_email
    @user.emails.create!(@parsed.attributes.merge(mail_account: @mail_account)).tap do |email|
      email.raw.attach(io: StringIO.new(@raw), filename: "#{email.id}.eml", content_type: "message/rfc822")
    end
  end
end
