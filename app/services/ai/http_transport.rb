module Ai
  class HttpTransport
    def initialize(http_factory: nil)
      @http_factory = http_factory || default_http_factory
    end

    def post(uri, api_key:, payload:, configuration:)
      http = @http_factory.call(uri)
      configure_http(http, configuration)

      response = http.start do |connection|
        connection.request(build_request(uri, api_key, payload))
      end

      Ai::ResponseParser.parse(response)
    rescue Timeout::Error, SocketError, SystemCallError,
           IOError, OpenSSL::SSL::SSLError => e
      raise Ai::Errors::NetworkError, "OpenAI request failed (#{e.class})"
    end

    private

    def default_http_factory
      ->(uri) { Net::HTTP.new(uri.host, uri.port) }
    end

    def configure_http(http, configuration)
      http.use_ssl = true
      http.verify_mode = OpenSSL::SSL::VERIFY_PEER
      http.open_timeout = configuration.open_timeout
      http.read_timeout = configuration.read_timeout
      http.write_timeout = configuration.write_timeout
    end

    def build_request(uri, api_key, payload)
      request = Net::HTTP::Post.new(uri)
      request["Authorization"] = "Bearer #{api_key}"
      request["Content-Type"] = "application/json"
      request["Accept"] = "application/json"
      request.body = JSON.generate(payload)
      request
    end
  end
end
