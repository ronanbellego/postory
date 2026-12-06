require "json"
require "net/http"
require "openssl"
require "timeout"
require "uri"

require_relative "errors"
require_relative "configuration"
require_relative "request_builder"
require_relative "response_parser"
require_relative "http_transport"

module Ai
  class Client
    ENDPOINT = URI("https://api.openai.com/v1/responses").freeze

    def initialize(configuration: Configuration.new, http_factory: nil)
      @configuration = configuration
      @request_builder = RequestBuilder.new(configuration)
      @transport = HttpTransport.new(http_factory: http_factory)
    end

    def create_response(
      input:,
      instructions: nil,
      text_format: nil,
      max_output_tokens: nil,
      model: @configuration.model
    )
      payload = build_payload(input, instructions, text_format, max_output_tokens, model)

      @transport.post(
        ENDPOINT,
        api_key: @configuration.api_key,
        payload: payload,
        configuration: @configuration
      )
    end

    def model
      @configuration.model
    end

    def output_text(response)
      ResponseParser.output_text(response)
    end

    private

    def build_payload(input, instructions, text_format, max_output_tokens, model)
      @request_builder.build(
        input: input,
        instructions: instructions,
        text_format: text_format,
        max_output_tokens: max_output_tokens,
        model: model
      )
    end
  end
end
