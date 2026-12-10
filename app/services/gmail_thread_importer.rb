# Importe un fil Gmail d'une boîte reliée (#13), pour l'import d'un libellé comme pour la synchronisation : le fil
# s'importe en entier dès que l'un de ses mails porte un libellé associé à un projet, et se rattache à chaque
# projet de la boîte dont un libellé figure sur le fil (#18). Chaque mail n'est lu dans Gmail qu'une fois par
# boîte (mailbox_messages) et stocké une seule fois (EmailImporter, #15). Un mail mal formé (EmailParser), un mail
# ou un fil disparu de Gmail est écarté sans interrompre les autres. Un fil sans libellé d'un projet n'enregistre
# rien, pas même dans mailbox_messages.
class GmailThreadImporter
  # connection : la GmailConnection de la boîte ; chaque appel à Gmail passe par son « request »
  def initialize(account, connection)
    @account = account
    @connection = connection
  end

  # Nombre de mails du fil rattachés à des projets
  def call(thread_id)
    messages = gmail { |s| s.get_user_thread("me", thread_id, format: "minimal") }.messages.to_a
    projects = projects_for(messages.flat_map { |message| message.label_ids.to_a })
    return 0 if projects.empty?

    attach(messages.filter_map { |message| store(message) }, projects)
  rescue Google::Apis::ClientError => e
    raise unless e.status_code == 404

    # Fil supprimé dans Gmail depuis qu'il a été listé (historique, libellé) : rien à importer
    Rails.logger.warn("[GmailThreadImporter] Fil #{thread_id} écarté : disparu de Gmail")
    0
  end

  private

  def attach(stored, projects)
    stored.sum do |email, attachments|
      projects.count do |project|
        EmailAttacher.new(email, project, source: "label", added_by: @account.user, attachments:).call
      end
    end
  end

  def gmail(&)
    @connection.request(&)
  end

  # Le mail et ses pièces jointes lues (nil si le mail était déjà connu de cette boîte) ; nil si le mail est
  # écarté (mal formé, disparu, ou effacé par l'utilisateur, #165). Seuls l'identifiant Gmail et la raison vont
  # dans le journal, jamais le contenu du mail.
  def store(message)
    known = @account.mailbox_messages.find_by(gmail_message_id: message.id)
    return refresh(known, message) if known

    record(message, gmail { |s| s.get_user_message("me", message.id, format: "raw") })
  rescue EmailParser::Malformed, Google::Apis::ClientError => e
    Rails.logger.warn("[GmailThreadImporter] Mail #{message.id} écarté : #{e.message}")
    nil
  end

  def record(message, full)
    received_at = Time.zone.at(full.internal_date.to_i / 1000.0) if full.internal_date
    parsed = EmailParser.new(full.raw, source_id: message.id, received_at:).call
    email = EmailImporter.new(parsed, raw: full.raw, user: @account.user, mail_account: @account).call
    [remember(email, message), parsed.attachments] if email # nil : effacé par l'utilisateur, il ne revient pas
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid => e
    # Un autre import de la même boîte vient d'enregistrer ce mail
    known = @account.mailbox_messages.find_by(gmail_message_id: message.id)
    raise e unless known

    refresh(known, message)
  end

  def remember(email, message)
    email.mailbox_messages.create!(mail_account: @account, gmail_message_id: message.id,
                                   gmail_thread_id: message.thread_id, label_ids: message.label_ids.to_a)
    email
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
