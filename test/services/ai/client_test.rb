require "test_helper"
require "json"

module Ai
  class ClientTest < ActiveSupport::TestCase
    FakeResponse = Struct.new(:code, :body)

    class FakeHttp
      attr_accessor :use_ssl, :verify_mode, :open_timeout, :read_timeout, :write_timeout
      attr_reader :last_request

      def initialize(response:, error: nil)
        @response = response
        @error = error
      end

      def start
        yield self
      end

      def request(request)
        @last_request = request
        raise @error if @error

        @response
      end
    end

    setup do
      @configuration = Ai::Configuration.new(
        api_key: "test-secret",
        model: "test-model"
      )
    end

    test "sends an authenticated request to OpenAI Responses API" do
      client = build_client
      schema = {
        type: "json_schema",
        name: "email_analysis",
        strict: true,
        schema: { type: "object", properties: {}, required: [], additionalProperties: false }
      }

      response = client.create_response(
        input: "Analyse cet email.",
        instructions: "Tu es un assistant d'analyse.",
        text_format: schema,
        max_output_tokens: 500
      )

      payload = JSON.parse(@http.last_request.body)

      assert_equal "Bearer test-secret", @http.last_request["Authorization"]
      assert_equal "application/json", @http.last_request["Content-Type"]
      assert_equal "test-model", payload["model"]
      assert_equal "Analyse cet email.", payload["input"]
      assert_equal "Tu es un assistant d'analyse.", payload["instructions"]
      assert_equal schema.deep_stringify_keys, payload.dig("text", "format")
      assert_equal 500, payload["max_output_tokens"]
      assert_equal false, payload["store"]
      assert_equal "resp_test", response["id"]
    end

    test "extracts generated text from the API response" do
      client = build_client

      response = {
        "output" => [
          {
            "type" => "message",
            "content" => [
              {
                "type" => "output_text",
                "text" => '{"suggestions":[]}'
              }
            ]
          }
        ]
      }

      assert_equal '{"suggestions":[]}', client.output_text(response)
    end

    test "rejects an invalid response structure" do
      client = build_client

      assert_raises(Ai::Errors::ResponseError) do
        client.output_text("invalid")
      end
    end

    test "raises an API error when OpenAI rejects the request" do
      body = JSON.generate(
        error: {
          message: "Rate limit exceeded",
          code: "rate_limit_exceeded"
        }
      )

      client = build_client(status: "429", body: body)

      error = assert_raises(Ai::Errors::ApiError) do
        client.create_response(input: "Test")
      end

      assert_equal 429, error.status
      assert_equal "rate_limit_exceeded", error.provider_code
    end

    test "tells a temporary refusal (rate limit, outage) from a definitive one" do
      %w[429 500 503].each do |status|
        assert_raises(Ai::Errors::TemporaryApiError) do
          build_client(status:, body: "{}").create_response(input: "Test")
        end
      end

      error = assert_raises(Ai::Errors::ApiError) { build_client(status: "400", body: "{}").create_response(input: "Test") }
      assert_not_kind_of Ai::Errors::TemporaryApiError, error
    end

    test "rejects an invalid JSON response" do
      client = build_client(body: "not-json")

      assert_raises(Ai::Errors::ResponseError) do
        client.create_response(input: "Test")
      end
    end

    test "converts network errors into a dedicated error" do
      client = build_client(error: Net::OpenTimeout.new("timeout"))

      assert_raises(Ai::Errors::NetworkError) do
        client.create_response(input: "Test")
      end
    end

    test "requires an API key" do
      configuration = Ai::Configuration.new(
        api_key: nil,
        model: "test-model"
      )
      client = Ai::Client.new(configuration: configuration)

      assert_raises(Ai::Errors::ConfigurationError) do
        client.create_response(input: "Test")
      end
    end

    test "requires a model" do
      configuration = Ai::Configuration.new(
        api_key: "test-secret",
        model: nil
      )
      client = Ai::Client.new(configuration: configuration)

      assert_raises(Ai::Errors::ConfigurationError) do
        client.create_response(input: "Test")
      end
    end

    test "rejects empty input" do
      client = build_client

      assert_raises(ArgumentError) do
        client.create_response(input: "")
      end
    end

    private

    def build_client(status: "200", body: JSON.generate(id: "resp_test"), error: nil)
      response = FakeResponse.new(status, body)
      @http = FakeHttp.new(response: response, error: error)

      Ai::Client.new(
        configuration: @configuration,
        http_factory: ->(_uri) { @http }
      )
    end
  end
end
