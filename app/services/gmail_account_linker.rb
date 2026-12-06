# Enregistre la boîte Gmail qu'un utilisateur vient de relier (#7), à partir de la réponse OAuth de Google :
# son adresse, ses jetons (chiffrés par MailAccount) et les droits accordés. Une boîte déjà reliée est mise
# à jour et repasse en « active » ; ses mails déjà importés ne changent pas.
#
#   GmailAccountLinker.new(user, request.env["omniauth.auth"]).call # => MailAccount
#
# Lève GmailAccountLinker::MissingScope si l'utilisateur a décoché la lecture de ses mails sur l'écran de Google.
class GmailAccountLinker
  READONLY_SCOPE = "https://www.googleapis.com/auth/gmail.readonly".freeze

  class MissingScope < StandardError; end

  def initialize(user, auth)
    @user = user
    @auth = auth
  end

  def call
    raise MissingScope unless scopes.include?(READONLY_SCOPE)

    account = @user.mail_accounts.find_or_initialize_by(provider: "gmail", address: @auth.info.email)
    account.update!(access_token: credentials.token, token_expires_at: expires_at, scopes: scopes.join(" "),
                    refresh_token: credentials.refresh_token.presence || account.refresh_token, status: "active")
    account
  end

  private

  def credentials
    @auth.credentials
  end

  # Droits accordés, séparés par des espaces : la stratégie Google les lit sur le jeton reçu
  def scopes
    @scopes ||= credentials.scope.to_s.split
  end

  def expires_at
    Time.zone.at(credentials.expires_at) if credentials.expires_at
  end
end
