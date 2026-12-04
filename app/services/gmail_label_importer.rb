# Importe les fils Gmail qui portent un libellé associé à un projet (#13) : tout l'historique du libellé, fil
# par fil. Un fil s'importe en entier dès que l'un de ses mails porte le libellé, et se rattache à chaque
# projet de la boîte dont un libellé figure sur le fil (#18). Chaque mail n'est lu dans Gmail qu'une fois par
# boîte (mailbox_messages) et stocké une seule fois (EmailImporter, #15).
#
# Chaque appel à Gmail passe par GmailConnection#request, un par un : un jeton qui expire pendant un long import
# est renouvelé et l'appel rejoué ; un accès retiré lève GmailConnection::Unavailable, une panne de Google
# GmailConnection::Temporary (le job réessaie plus tard). Un mail mal formé (EmailParser) ou disparu de Gmail
# est écarté sans interrompre les autres.
class GmailLabelImporter
  # connection : une GmailConnection (les tests en passent une avec un faux client Gmail)
  def initialize(project_label, connection: nil)
    @project_label = project_label
    @account = project_label.mail_account
    @connection = connection || GmailConnection.new(@account)
  end

  # Nombre de mails rattachés à des projets lors de cet import
  def call
    thread_ids.sum { |thread_id| import_thread(thread_id) }
  end

  private

  def gmail(&)
    @connection.request(&)
  end

  def thread_ids
    ids = []
    page_token = nil
    loop do
      page = gmail { |s| s.list_user_threads("me", label_ids: [@project_label.gmail_label_id], page_token:) }
      ids.concat(page.threads.to_a.map(&:id))
      page_token = page.next_page_token
      break if page_token.blank?
    end
    ids
  end

  def import_thread(thread_id)
    messages = gmail { |s| s.get_user_thread("me", thread_id, format: "minimal") }.messages.to_a
    stored = messages.filter_map { |message| store(message) }
    projects = projects_for(messages.flat_map { |message| message.label_ids.to_a })
    stored.sum do |email, attachments|
      projects.count do |project|
        EmailAttacher.new(email, project, source: "label", added_by: @account.user, attachments:).call
      end
    end
  end

  # Le mail et ses pièces jointes lues (nil si le mail était déjà connu de cette boîte) ; nil si le mail est
  # écarté. Seuls l'identifiant Gmail et la raison vont dans le journal, jamais le contenu du mail.
  def store(message)
    known = @account.mailbox_messages.find_by(gmail_message_id: message.id)
    return refresh(known, message) if known

    record(message, gmail { |s| s.get_user_message("me", message.id, format: "raw") })
  rescue EmailParser::Malformed, Google::Apis::ClientError => e
    Rails.logger.warn("[GmailLabelImporter] Mail #{message.id} écarté : #{e.message}")
    nil
  end

  def record(message, full)
    received_at = Time.zone.at(full.internal_date.to_i / 1000.0) if full.internal_date
    parsed = EmailParser.new(full.raw, source_id: message.id, received_at:).call
    email = EmailImporter.new(parsed, raw: full.raw, user: @account.user, mail_account: @account).call
    email.mailbox_messages.create!(mail_account: @account, gmail_message_id: message.id,
                                   gmail_thread_id: message.thread_id, label_ids: message.label_ids.to_a)
    [email, parsed.attachments]
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid => e
    # Un autre import de la même boîte (un second libellé coché en même temps) vient d'enregistrer ce mail
    known = @account.mailbox_messages.find_by(gmail_message_id: message.id)
    raise e unless known

    refresh(known, message)
  end

  # Un mail déjà connu de la boîte n'est pas relu : seuls ses libellés sont mis à jour
  def refresh(known, message)
    known.update!(label_ids: message.label_ids.to_a)
    [known.email, nil]
  end

  # Projets de la boîte dont l'un des libellés figure sur le fil
  def projects_for(label_ids)
    Project.where(id: @account.project_labels.where(gmail_label_id: label_ids.uniq).select(:project_id)).to_a
  end
end
