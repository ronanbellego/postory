require "socket"

module TestMailbox
  # Accès Gmail de l'outil de boîte de test (#149), distinct de celui de l'application : l'application ne demande que
  # gmail.readonly à ses utilisateurs ; l'outil demande gmail.modify (importer, créer des libellés, mettre à la
  # corbeille), une seule fois, en local, sur le compte de test.
  #
  # Variables (.env, jamais dans le dépôt) :
  # - TEST_MAILBOX_ADDRESS : l'adresse de la boîte de test ; l'outil refuse de toucher une autre boîte
  # - TEST_MAILBOX_CLIENT_ID et TEST_MAILBOX_CLIENT_SECRET : un client OAuth « Application de bureau » de Google Cloud
  #   (à défaut, GOOGLE_CLIENT_ID et GOOGLE_CLIENT_SECRET, avec TEST_MAILBOX_REDIRECT_URI déclarée dans ce client)
  # - TEST_MAILBOX_REFRESH_TOKEN : donné par bin/rails test_mailbox:authorize
  class Client
    SCOPE = "https://www.googleapis.com/auth/gmail.modify".freeze
    AUTHORIZATION_URI = "https://accounts.google.com/o/oauth2/auth".freeze
    TOKEN_URI = "https://oauth2.googleapis.com/token".freeze
    DEFAULT_REDIRECT_URI = "http://127.0.0.1:8765".freeze

    class ConfigurationError < StandardError; end

    def self.address
      ENV["TEST_MAILBOX_ADDRESS"].presence&.strip&.downcase ||
        raise(ConfigurationError, "TEST_MAILBOX_ADDRESS manque dans .env : l'adresse de la boîte Gmail de test.")
    end

    # Le service Gmail de la boîte de test, après avoir vérifié que le jeton ouvre bien cette boîte
    def self.service
      token = ENV["TEST_MAILBOX_REFRESH_TOKEN"].presence ||
              raise(ConfigurationError, "TEST_MAILBOX_REFRESH_TOKEN manque dans .env : " \
                                        "lancez bin/rails test_mailbox:authorize.")
      oauth = oauth_client(refresh_token: token)
      oauth.fetch_access_token!
      service = Google::Apis::GmailV1::GmailService.new.tap { |gmail| gmail.authorization = oauth }
      check_mailbox!(service)
      service
    end

    def self.check_mailbox!(service)
      actual = service.get_user_profile("me").email_address.to_s.downcase
      return if actual == address

      raise ConfigurationError, "Le jeton ouvre #{actual}, pas la boîte de test #{address} : rien n'a été fait."
    end

    # Autorisation, une fois : ouvre l'écran de Google, attend le retour sur l'adresse locale, renvoie le jeton de
    # rafraîchissement (à copier dans .env)
    def self.authorize(out: $stdout)
      oauth = oauth_client
      oauth.update!(scope: SCOPE, redirect_uri:,
                    additional_parameters: { access_type: "offline", prompt: "consent", login_hint: address })
      out.puts "Ouvrez cette adresse, connectez-vous avec #{address} et acceptez :\n\n#{oauth.authorization_uri}\n\n"
      oauth.code = wait_for_code
      oauth.fetch_access_token!
      oauth.refresh_token.presence || raise(ConfigurationError, "Google n'a pas renvoyé de jeton de rafraîchissement.")
    end

    def self.oauth_client(refresh_token: nil)
      Signet::OAuth2::Client.new(
        authorization_uri: AUTHORIZATION_URI, token_credential_uri: TOKEN_URI, refresh_token:,
        client_id: env("TEST_MAILBOX_CLIENT_ID", "GOOGLE_CLIENT_ID"),
        client_secret: env("TEST_MAILBOX_CLIENT_SECRET", "GOOGLE_CLIENT_SECRET")
      )
    end

    def self.env(name, fallback)
      ENV[name].presence || ENV[fallback].presence ||
        raise(ConfigurationError, "#{name} (ou #{fallback}) manque dans .env.")
    end

    def self.redirect_uri
      ENV["TEST_MAILBOX_REDIRECT_URI"].presence || DEFAULT_REDIRECT_URI
    end

    # Écoute une seule requête sur l'adresse de retour (localhost) et en lit le paramètre « code »
    def self.wait_for_code
      uri = URI(redirect_uri)
      server = TCPServer.new(uri.host, uri.port)
      params = read_callback(server.accept)
      params["code"].presence ||
        raise(ConfigurationError, "Pas de code d'autorisation : #{params['error'] || 'refus'}.")
    ensure
      server&.close
    end

    def self.read_callback(socket)
      params = Rack::Utils.parse_query(URI(socket.gets.to_s.split[1].to_s).query.to_s)
      socket.print "HTTP/1.1 200 OK\r\nContent-Type: text/plain; charset=utf-8\r\n\r\n" \
                   "Autorisation reçue : vous pouvez fermer cet onglet."
      params
    ensure
      socket.close
    end
  end
end
