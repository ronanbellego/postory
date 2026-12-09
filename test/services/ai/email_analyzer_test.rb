require "test_helper"

module Ai
  class EmailAnalyzerTest < ActiveSupport::TestCase
    RESULT_FIELDS = %w[
      participants events deadlines tasks amounts
      decisions documents project_updates open_questions
    ].freeze

    Analysis = Struct.new(:email, :project)

    class FakeClient
      attr_reader :arguments

      def initialize(output)
        @output = output
      end

      def create_response(**arguments)
        @arguments = arguments
        :fake_response
      end

      def output_text(_response)
        @output
      end

      def model
        "test-model"
      end
    end

    class FakeContextBuilder
      def initialize(context)
        @context = context
      end

      def call
        @context
      end
    end

    setup do
      @email = Object.new
      @snapshot = { email_id: 42 }
      @context = { input: "Email à analyser", snapshot: @snapshot }
    end

    test "sends one global analysis request and builds the output" do
      client = FakeClient.new(JSON.generate(valid_result))
      analyzer = build_analyzer(client)

      output = analyzer.call(analysis: Analysis.new(@email))

      assert_equal "Email à analyser", client.arguments[:input]
      assert_equal 8_000, client.arguments[:max_output_tokens]
      assert_equal "global_v2", output["prompt_version"]
      assert_equal "openai", output["provider"]
      assert_equal "test-model", output["model"]
      assert_equal @snapshot, output["context_snapshot"]
      assert_equal valid_result, output["result"]
      assert_equal valid_result["summary"], output["summary"]
      assert client.arguments[:instructions].present?
      assert_equal "postory_email_analysis",
                   client.arguments.dig(:text_format, "name")
    end

    test "rejects invalid JSON returned by the client" do
      analyzer = build_analyzer(FakeClient.new("not-json"))

      assert_raises(Ai::Errors::ResponseError) do
        analyzer.call(analysis: Analysis.new(@email))
      end
    end

    test "rejects an incomplete global analysis structure" do
      result = valid_result.except("tasks")
      analyzer = build_analyzer(FakeClient.new(JSON.generate(result)))

      assert_raises(Ai::Errors::ResponseError) do
        analyzer.call(analysis: Analysis.new(@email))
      end
    end

    private

    def build_analyzer(client)
      Ai::EmailAnalyzer.new(
        client: client,
        context_builder_factory: lambda do |email, project|
          assert_same @email, email
          assert_nil project
          FakeContextBuilder.new(@context)
        end
      )
    end

    def valid_result
      RESULT_FIELDS.index_with { [] }.merge(
        "summary" => "Résumé de l'analyse"
      )
    end
  end
end
