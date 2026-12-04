# Lit toutes les pages d'une liste de l'API Gmail (fils d'un libellé, historique d'une boîte). Chaque page passe
# par GmailConnection#request : un jeton refusé y est renouvelé et la page relue.
#
#   GmailPages.all(connection, :threads) { |service, page_token| service.list_user_threads("me", page_token:) }
module GmailPages
  # items : la méthode de la page qui donne ses éléments (threads, history…)
  def self.all(connection, items)
    results = []
    page_token = nil
    loop do
      page = connection.request { |service| yield service, page_token }
      results.concat(page.public_send(items).to_a)
      page_token = page.next_page_token
      break if page_token.blank?
    end
    results
  end
end
