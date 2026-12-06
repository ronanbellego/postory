module Ai
  module Errors
    class ConfigurationError < StandardError; end

    class NetworkError < StandardError; end

    class ResponseError < StandardError; end

    class ApiError < StandardError
      attr_reader :status, :provider_code

      def initialize(message:, status:, provider_code: nil)
        @status = status
        @provider_code = provider_code

        super(message)
      end
    end

    # Limite de débit (429) ou panne d'OpenAI (5xx) : la requête peut réussir plus tard (#148)
    class TemporaryApiError < ApiError; end
  end
end
