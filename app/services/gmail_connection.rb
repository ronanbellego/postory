# Client de l'API Gmail pour une boîte reliée (#7), avec un jeton d'accès valide : un jeton expiré (ou sur le
# point de l'être) est renouvelé grâce au jeton de rafraîchissement. Un accès retiré par l'utilisateur (ou un
# jeton refusé) passe la boîte en « error » et lève Unavailable : il faudra la relier de nouveau.
class GmailConnection
  TOKEN_URI = "https://oauth2.googleapis.com/token".freeze

  class Unavailable < StandardError; end

  # token_client : un client OAuth (Signet par défaut) ; les tests en passent un faux
  def initialize(account, token_client: nil)
    @account = account
    @token_client = token_client
  end

  def call
    refresh_token! if expiring?
    Google::Apis::GmailV1::GmailService.new.tap { |service| service.authorization = @account.access_token }
  end

  # Passe la boîte en « error » ; appelé aussi quand Google refuse le jeton pendant un appel
  def self.revoke!(account)
    account.update!(status: "error")
    raise Unavailable, "La boîte #{account.address} n'est plus accessible : reliez-la de nouveau."
  end

  private

  def expiring?
    @account.token_expires_at.nil? || @account.token_expires_at < 1.minute.from_now
  end

  def refresh_token!
    response = token_client.fetch_access_token!
    @account.update!(access_token: response.fetch("access_token"),
                     token_expires_at: response["expires_in"].to_i.seconds.from_now)
  rescue Signet::AuthorizationError
    self.class.revoke!(@account)
  end

  def token_client
    @token_client ||= Signet::OAuth2::Client.new(
      token_credential_uri: TOKEN_URI, refresh_token: @account.refresh_token,
      client_id: ENV.fetch("GOOGLE_CLIENT_ID", nil), client_secret: ENV.fetch("GOOGLE_CLIENT_SECRET", nil)
    )
  end
end
