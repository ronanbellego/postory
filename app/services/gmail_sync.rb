# Synchronise une boîte Gmail reliée (#7, #13) : vérifie que Google lui donne toujours accès, rafraîchit le nom de
# ses libellés associés à des projets, importe les mails arrivés ou libellés depuis la dernière synchronisation,
# puis note la date de la synchronisation et le nouveau point de reprise.
#
# - Point de reprise connu (mail_accounts.sync_cursor, un historyId de Gmail) : users.history.list donne les mails
#   ajoutés ou libellés depuis ; chaque fil qui porte un libellé d'un projet, ou qui a déjà été importé, est
#   importé (GmailThreadImporter). Un fil supprimé entre-temps est écarté.
# - Pas encore de point de reprise, ou Gmail ne le connaît plus (404 sur l'historique, au bout d'une semaine
#   environ) : relecture complète des libellés associés aux projets (GmailLabelImporter). Rien n'est importé deux
#   fois. Un libellé supprimé dans Gmail est laissé de côté.
#
# La synchronisation ajoute des mails, elle n'en retire jamais (#144) : un libellé enlevé dans Gmail ne change
# rien aux projets. Chaque appel passe par @connection.request : un jeton refusé y est renouvelé, un accès retiré
# y passe la boîte en « error ».
class GmailSync
  HISTORY_TYPES = %w[messageAdded labelAdded].freeze

  # Gmail ne connaît plus le point de reprise : seul un 404 sur l'historique le signifie
  class CursorExpired < StandardError; end

  def initialize(account, connection: nil)
    @account = account
    @connection = connection || GmailConnection.new(account)
  end

  def call
    # Le point de reprise est pris avant l'import : un mail arrivé pendant l'import sera revu la fois suivante
    # (sans doublon), plutôt que manqué
    cursor = @connection.request { |service| service.get_user_profile("me") }.history_id
    refresh_label_names
    attached = import.to_i
    @account.update!(last_synced_at: Time.current, sync_cursor: next_cursor(cursor))
    return unless attached.positive?

    # Les pages ouvertes montrent les nouveaux mails sans rechargement (#258)
    ImportedMailsNotifier.broadcast(project_labels.map(&:project))
    # Lecture au fil de l'eau (#148) : un projet qui n'a que quelques conversations à lire les fait lire
    ProjectReading.after_sync(project_labels.map(&:project).uniq)
  end

  private

  def project_labels
    @project_labels ||= @account.project_labels.includes(:project).to_a
  end

  # Renvoie le nombre de rattachements créés
  def import
    return 0 if project_labels.empty?
    return import_all if @account.sync_cursor.blank?

    import_changes
  rescue CursorExpired
    # Seul l'historique lève CursorExpired : un 404 ailleurs (un fil supprimé) ne relance pas tout
    import_all
  end

  def import_changes
    threads = GmailThreadImporter.new(@account, @connection)
    changed_thread_ids.sum { |thread_id| threads.call(thread_id) }
  end

  # Les libellés supprimés dans Gmail ne ramènent plus rien : on ne les lit pas
  def import_all
    project_labels.uniq(&:gmail_label_id).sum do |project_label|
      next 0 unless @gmail_label_names.key?(project_label.gmail_label_id)

      GmailLabelImporter.new(project_label, connection: @connection).call
    end
  end

  # Fils où un mail est arrivé, ou a reçu un libellé, depuis le point de reprise : ceux dont le mail porte un
  # libellé d'un projet, et ceux déjà importés (une réponse arrivée dans un fil suivi, même sans libellé)
  def changed_thread_ids
    wanted = project_labels.map(&:gmail_label_id)
    changes = history_pages.flat_map do |record|
      record.messages_added.to_a.map { |added| [added.message, []] } +
        record.labels_added.to_a.map { |added| [added.message, added.label_ids.to_a] }
    end
    labeled = changes.filter_map do |message, label_ids|
      message.thread_id if (message.label_ids.to_a + label_ids).intersect?(wanted)
    end
    (labeled + known_threads(changes.map { |message, _| message.thread_id })).uniq
  end

  def known_threads(thread_ids)
    @account.mailbox_messages.where(gmail_thread_id: thread_ids.uniq).distinct.pluck(:gmail_thread_id)
  end

  def history_pages
    GmailPages.all(@connection, :history) do |service, page_token|
      service.list_user_histories("me", start_history_id: @account.sync_cursor, history_types: HISTORY_TYPES,
                                        page_token:)
    end
  rescue Google::Apis::ClientError => e
    raise unless e.status_code == 404

    raise CursorExpired
  end

  # Le nom affiché d'un libellé suit son nom dans Gmail ; le lien, lui, passe par son identifiant
  def refresh_label_names
    return if project_labels.empty?

    labels = @connection.request { |service| service.list_user_labels("me") }.labels.to_a
    @gmail_label_names = labels.to_h { |label| [label.id, label.name] }
    project_labels.each do |project_label|
      name = @gmail_label_names[project_label.gmail_label_id]
      project_label.update!(name:) if name && name != project_label.name
    end
  end

  # Sans historyId dans le profil (cas théorique), on garde l'ancien point de reprise plutôt que de tout relire
  def next_cursor(cursor)
    return cursor.to_s if cursor.present?

    Rails.logger.warn("[GmailSync] Boîte #{@account.id} : profil Gmail sans historyId, point de reprise inchangé")
    @account.sync_cursor
  end
end
