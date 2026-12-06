# Client de l'API Gmail pour une boîte reliée (#7), avec un jeton d'accès valide : un jeton expiré (ou sur le
# point de l'être) est renouvelé grâce au jeton de rafraîchissement.
#
#   GmailConnection.new(account).request { |service| service.list_user_labels("me") }
#
# Trois issues possibles quand Google ne répond pas comme prévu :
# - Unavailable : l'accès a été retiré (ou n'a jamais eu de jeton de rafraîchissement). La boîte passe en
#   « error » ; il faudra la relier de nouveau. Les autres boîtes ne sont pas touchées.
# - Temporary : Google ou le réseau est momentanément indisponible (5xx, quota, coupure). La boîte reste
#   « active » ; on réessaiera plus tard.
# - Error : Google refuse le client OAuth de l'application lui-même (identifiant ou secret faux). C'est une erreur de
#   configuration, pas de la boîte : elle reste « active ».
class GmailConnection
  TOKEN_URI = "https://oauth2.googleapis.com/token".freeze

  class Error < StandardError; end
  class Unavailable < Error; end
  class Temporary < Error; end

  # Erreurs de l'API Gmail qui ne disent rien de la boîte : on réessaiera plus tard
  TEMPORARY_API_ERRORS = [Google::Apis::RateLimitError, Google::Apis::ServerError, Google::Apis::TransmissionError,
                          Google::Apis::RequestTimeOutError].freeze
  # Erreurs du renouvellement du jeton qui ne disent rien de la boîte
  TEMPORARY_TOKEN_ERRORS = [Signet::RemoteServerError, Signet::UnexpectedStatusError, Faraday::Error].freeze

  # token_client : un client OAuth (Signet par défaut) ; service : un client de l'API Gmail déjà prêt.
  # Les tests passent des faux.
  def initialize(account, token_client: nil, service: nil)
    @account = account
    @token_client = token_client
    @service = service
  end

  # Le client de l'API Gmail, avec un jeton d'accès valide
  def call
    return @service if @service

    refresh_token! if expiring?
    Google::Apis::GmailV1::GmailService.new.tap { |service| service.authorization = @account.access_token }
  end

  # Passe le client au bloc et traduit les erreurs de Google. Si Google refuse le jeton d'accès (401), on le
  # renouvelle une fois et on rejoue le bloc : le bloc ne doit donc faire que des lectures.
  def request
    renewed = false
    begin
      yield call
    rescue Google::Apis::AuthorizationError
      renew_after_refusal!(renewed)
      renewed = true
      retry
    rescue *TEMPORARY_API_ERRORS => e
      raise Temporary, "Gmail ne répond pas pour le moment (#{e.class.name.demodulize}) : réessayez plus tard."
    end
  end

  # Passe la boîte en « error » ; appelé aussi quand Google refuse le jeton pendant un appel
  def self.revoke!(account)
    account.update!(status: "error")
    raise Unavailable, "La boîte #{account.address} n'est plus accessible : reliez-la de nouveau."
  end

  private

  # Un jeton refusé une seconde fois, juste après son renouvellement, signe un accès retiré
  def renew_after_refusal!(already_renewed)
    self.class.revoke!(@account) if already_renewed

    refresh_token!
    @service&.authorization = @account.access_token
  end

  def expiring?
    @account.token_expires_at.nil? || @account.token_expires_at < 1.minute.from_now
  end

  # Sans jeton de rafraîchissement, aucun renouvellement n'est possible : la boîte doit être reliée de nouveau.
  # Google peut renvoyer un nouveau jeton de rafraîchissement : il remplace l'ancien.
  def refresh_token!
    self.class.revoke!(@account) if @account.refresh_token.blank?

    store_tokens(token_client.fetch_access_token!)
  rescue Signet::AuthorizationError => e
    raise Error, "Google refuse le client OAuth de l'application : vérifiez GOOGLE_CLIENT_ID et GOOGLE_CLIENT_SECRET." \
      unless withdrawn?(e)

    self.class.revoke!(@account)
  rescue *TEMPORARY_TOKEN_ERRORS => e
    raise Temporary, "Google ne répond pas pour le moment (#{e.class.name.demodulize}) : réessayez plus tard."
  end

  def store_tokens(response)
    @account.update!({ access_token: response.fetch("access_token"),
                       token_expires_at: response["expires_in"].to_i.seconds.from_now,
                       refresh_token: response["refresh_token"].presence }.compact)
  end

  # « invalid_grant » : le jeton de rafraîchissement ne vaut plus rien (accès retiré dans le compte Google,
  # mot de passe changé, jeton expiré au bout de 7 jours en mode test…). Les autres refus visent le client OAuth.
  def withdrawn?(error)
    body = error.response.respond_to?(:body) ? error.response.body.to_s : ""
    "#{body} #{error.message}".include?("invalid_grant")
  end

  def token_client
    @token_client ||= Signet::OAuth2::Client.new(
      token_credential_uri: TOKEN_URI, refresh_token: @account.refresh_token,
      client_id: ENV.fetch("GOOGLE_CLIENT_ID", nil), client_secret: ENV.fetch("GOOGLE_CLIENT_SECRET", nil)
    )
  end
end
