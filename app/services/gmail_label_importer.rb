# Importe les fils Gmail qui portent un libellé associé à un projet (#13) : tout l'historique du libellé, fil
# par fil. Un fil s'importe en entier dès que l'un de ses mails porte le libellé, et se rattache à chaque
# projet de la boîte dont un libellé figure sur le fil (#18). Chaque mail n'est lu dans Gmail qu'une fois par
# boîte (mailbox_messages) et stocké une seule fois (EmailImporter, #15). Un mail illisible est écarté sans
# interrompre les autres.
class GmailLabelImporter
  # service : le client de l'API Gmail (GmailConnection par défaut) ; les tests en passent un faux
  def initialize(project_label, service: nil)
    @project_label = project_label
    @account = project_label.mail_account
    @service = service
  end

  # Nombre de mails rattachés à des projets lors de cet import
  def call
    thread_ids.sum { |thread_id| import_thread(thread_id) }
  rescue Google::Apis::AuthorizationError
    GmailConnection.revoke!(@account)
  end

  private

  def thread_ids
    ids = []
    page_token = nil
    loop do
      page = service.list_user_threads("me", label_ids: [@project_label.gmail_label_id], page_token:)
      ids.concat(page.threads.to_a.map(&:id))
      page_token = page.next_page_token
      break if page_token.blank?
    end
    ids
  end

  def import_thread(thread_id)
    messages = service.get_user_thread("me", thread_id, format: "minimal").messages.to_a
    stored = messages.filter_map { |message| store(message) }
    projects = projects_for(messages.flat_map { |message| message.label_ids.to_a })
    stored.sum do |email, mail|
      projects.count do |project|
        EmailAttacher.new(email, project, source: "label", added_by: @account.user, mail: mail).call
      end
    end
  end

  # Le mail et sa version décodée (nil si le mail était déjà connu de cette boîte) ; nil si illisible
  def store(message)
    known = @account.mailbox_messages.find_by(gmail_message_id: message.id)
    return refresh(known, message) if known

    importer = new_importer(message)
    email = importer.call
    email.mailbox_messages.create!(mail_account: @account, gmail_message_id: message.id,
                                   gmail_thread_id: message.thread_id, label_ids: message.label_ids.to_a)
    [email, importer.mail]
  rescue EmailImporter::Invalid, Google::Apis::ClientError => e
    Rails.logger.warn("Import Gmail : mail #{message.id} écarté (#{e.message})")
    nil
  end

  # Un mail déjà connu de la boîte n'est pas relu : seuls ses libellés sont mis à jour
  def refresh(known, message)
    known.update!(label_ids: message.label_ids.to_a)
    [known.email, nil]
  end

  def new_importer(message)
    raw = service.get_user_message("me", message.id, format: "raw").raw
    sent_at = Time.zone.at(message.internal_date.to_i / 1000) if message.internal_date
    EmailImporter.new(raw, user: @account.user, mail_account: @account,
                           fallback_message_id: "#{message.id}@mail.gmail.com", fallback_sent_at: sent_at)
  end

  # Projets de la boîte dont l'un des libellés figure sur le fil
  def projects_for(label_ids)
    Project.where(id: @account.project_labels.where(gmail_label_id: label_ids.uniq).select(:project_id)).to_a
  end

  def service
    @service ||= GmailConnection.new(@account).call
  end
end
