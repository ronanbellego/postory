# Synchronise une boîte Gmail reliée (#7, #13) : vérifie que Google lui donne toujours accès, rafraîchit le nom de
# ses libellés associés à des projets, importe les mails arrivés ou libellés depuis la dernière synchronisation,
# puis note la date de la synchronisation et le nouveau point de reprise.
#
# - Point de reprise connu (mail_accounts.sync_cursor, un historyId de Gmail) : users.history.list donne les mails
#   ajoutés ou libellés depuis ; chaque fil qui porte un libellé d'un projet est importé (GmailThreadImporter).
# - Pas encore de point de reprise, ou Gmail ne le connaît plus (404, au bout d'une semaine environ) : relecture
#   complète des libellés associés aux projets (GmailLabelImporter). Rien n'est importé deux fois.
#
# La synchronisation ajoute des mails, elle n'en retire jamais (#144) : un libellé enlevé dans Gmail ne change
# rien aux projets. Chaque appel passe par @connection.request : un jeton refusé y est renouvelé, un accès retiré
# y passe la boîte en « error ».
class GmailSync
  HISTORY_TYPES = %w[messageAdded labelAdded].freeze

  def initialize(account, connection: nil)
    @account = account
    @connection = connection || GmailConnection.new(account)
  end

  def call
    # Le point de reprise est pris avant l'import : un mail arrivé pendant l'import sera revu la fois suivante
    # (sans doublon), plutôt que manqué
    cursor = @connection.request { |service| service.get_user_profile("me") }.history_id
    refresh_label_names
    import
    @account.update!(last_synced_at: Time.current, sync_cursor: cursor&.to_s)
  end

  private

  def project_labels
    @project_labels ||= @account.project_labels.to_a
  end

  def import
    return if project_labels.empty?
    return import_all if @account.sync_cursor.blank?

    threads = GmailThreadImporter.new(@account, @connection)
    changed_thread_ids.each { |thread_id| threads.call(thread_id) }
  rescue Google::Apis::ClientError => e
    raise unless e.status_code == 404

    # Point de reprise trop ancien : Gmail ne garde son historique qu'un temps
    import_all
  end

  def import_all
    project_labels.uniq(&:gmail_label_id).each do |project_label|
      GmailLabelImporter.new(project_label, connection: @connection).call
    end
  end

  # Fils où un mail portant un libellé d'un projet est arrivé, ou a reçu un libellé, depuis le point de reprise
  def changed_thread_ids
    wanted = project_labels.map(&:gmail_label_id)
    history_pages.flat_map do |record|
      changes = record.messages_added.to_a.map { |added| [added.message, []] } +
                record.labels_added.to_a.map { |added| [added.message, added.label_ids.to_a] }
      changes.filter_map do |message, label_ids|
        message.thread_id if (message.label_ids.to_a + label_ids).intersect?(wanted)
      end
    end.uniq
  end

  def history_pages
    GmailPages.all(@connection, :history) do |service, page_token|
      service.list_user_histories("me", start_history_id: @account.sync_cursor, history_types: HISTORY_TYPES,
                                        page_token:)
    end
  end

  # Le nom affiché d'un libellé suit son nom dans Gmail ; le lien, lui, passe par son identifiant
  def refresh_label_names
    return if project_labels.empty?

    labels = @connection.request { |service| service.list_user_labels("me") }.labels.to_a
    names = labels.to_h { |label| [label.id, label.name] }
    project_labels.each do |project_label|
      name = names[project_label.gmail_label_id]
      project_label.update!(name:) if name && name != project_label.name
    end
  end
end
