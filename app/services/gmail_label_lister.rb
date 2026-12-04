# Libellés d'une boîte Gmail reliée (#7) : seulement ceux créés par l'utilisateur (pas Boîte de réception,
# Envoyés…), avec le nombre de fils de chacun, triés par nom. Gmail ne donne ce nombre que libellé par
# libellé : les lectures passent par un seul appel groupé.
class GmailLabelLister
  Label = Data.define(:id, :name, :threads_total)

  # service : un client de l'API Gmail déjà prêt ; les tests en passent un faux (GmailConnection sinon)
  def initialize(account, service: nil)
    @account = account
    @service = service
  end

  # Un jeton refusé est renouvelé une fois ; un accès retiré lève GmailConnection::Unavailable, une panne de
  # Google GmailConnection::Temporary
  def call
    GmailConnection.new(@account, service: @service).request do |service|
      user_label_ids = service.list_user_labels("me").labels.to_a.select { |label| label.type == "user" }.map(&:id)
      read_labels(service, user_label_ids).sort_by { |label| label.name.downcase }
    end
  end

  private

  # Un libellé que Gmail n'a pas pu lire est laissé de côté
  def read_labels(service, ids)
    labels = []
    service.batch do |batch|
      ids.each do |id|
        batch.get_user_label("me", id) do |label, error|
          labels << Label.new(id: label.id, name: label.name, threads_total: label.threads_total.to_i) unless error
        end
      end
    end
    labels
  end
end
