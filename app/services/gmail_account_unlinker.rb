require "net/http"

# Délie une boîte Gmail (#164) : révoque l'accès d'Emailia.me auprès de Google, efface les jetons, passe la boîte
# en « revoked » (déliée par l'utilisateur ; « error » reste l'accès retiré du côté de Google) et retire ses libellés
# de tous les projets. Les mails déjà importés restent dans leurs projets (décision du 7 décembre 2026) ; leur
# suppression viendra avec #165. Relier de nouveau la boîte (GmailAccountLinker) la réactive, sans ses libellés.
#
#   GmailAccountUnlinker.new(account).call   # => true si Google a confirmé la révocation
#
# Si Google ne répond pas, la boîte est quand même déliée côté Emailia.me : plus aucune synchronisation, et sans
# jetons Emailia.me ne peut plus rien lire. L'utilisateur peut alors retirer l'accès dans son compte Google.
class GmailAccountUnlinker
  REVOKE_URI = URI("https://oauth2.googleapis.com/revoke").freeze

  # revoker : reçoit le jeton et renvoie la réponse HTTP de Google ; les tests passent un faux
  def initialize(account, revoker: nil)
    @account = account
    @revoker = revoker || ->(token) { Net::HTTP.post_form(REVOKE_URI, token:) }
  end

  def call
    revoked = revoke_at_google
    @account.transaction do
      @account.project_labels.destroy_all
      @account.update!(status: "revoked", access_token: nil, refresh_token: nil, token_expires_at: nil)
    end
    revoked
  end

  private

  # Révoquer le jeton de rafraîchissement retire toute l'autorisation. Google répond 200, ou 400 « invalid_token »
  # pour un jeton déjà révoqué ou expiré : dans les deux cas, Emailia.me n'a plus accès.
  def revoke_at_google
    token = @account.refresh_token.presence || @account.access_token.presence
    return true unless token

    response = @revoker.call(token)
    response.is_a?(Net::HTTPSuccess) || response.body.to_s.include?("invalid_token")
  rescue StandardError => e
    Rails.logger.warn("[GmailAccountUnlinker] Boîte #{@account.id} : révocation Google impossible (#{e.class.name})")
    false
  end
end
