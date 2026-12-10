# Importe les fils Gmail qui portent un libellé associé à un projet (#13) : tout l'historique du libellé, fil
# par fil (GmailThreadImporter). Lancé quand le libellé est choisi, et par la synchronisation quand Gmail ne
# connaît plus son point de reprise.
#
# Chaque appel à Gmail passe par GmailConnection#request, un par un : un jeton qui expire pendant un long import
# est renouvelé et l'appel rejoué ; un accès retiré lève GmailConnection::Unavailable, une panne de Google
# GmailConnection::Temporary (le job réessaie plus tard).
class GmailLabelImporter
  # connection : une GmailConnection (les tests en passent une avec un faux client Gmail)
  def initialize(project_label, connection: nil)
    @project_label = project_label
    @account = project_label.mail_account
    @connection = connection || GmailConnection.new(@account)
  end

  # Nombre de mails rattachés à des projets lors de cet import. Le bloc, s'il est donné, reçoit après chaque fil
  # le nombre de mails qu'il a rattachés : les pages ouvertes se mettent à jour pendant l'import (#258).
  def call(&after_thread)
    threads = GmailThreadImporter.new(@account, @connection)
    thread_ids.sum do |thread_id|
      threads.call(thread_id).tap { |attached| after_thread&.call(attached) }
    end
  rescue Google::Apis::ClientError => e
    raise unless [400, 404].include?(e.status_code)

    # Libellé supprimé dans Gmail : il ne ramène plus rien
    Rails.logger.warn("[GmailLabelImporter] Libellé #{@project_label.gmail_label_id} introuvable dans Gmail")
    0
  end

  private

  def thread_ids
    GmailPages.all(@connection, :threads) do |service, page_token|
      service.list_user_threads("me", label_ids: [@project_label.gmail_label_id], page_token:)
    end.map(&:id)
  end
end
