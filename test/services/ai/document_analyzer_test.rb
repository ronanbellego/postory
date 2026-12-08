require "test_helper"

module Ai
  class DocumentAnalyzerTest < ActiveSupport::TestCase
    class FakeClient
      attr_reader :arguments

      def initialize(response:, model: "fake-model")
        @response = response
        @model = model
      end

      def create_response(**arguments)
        @arguments = arguments
        @response
      end

      def output_text(response)
        response
      end

      def model
        @model
      end
    end

    setup do
      project = Project.create!(title: "Projet analyse documentaire")
      document = project.documents.create!(name: "compromis.pdf")
      document.update!(
        extracted_text: "[PAGE 1]\nCompromis de vente entre les parties."
      )
      @analysis = document.document_analyses.create!(status: "queued")
    end

    test "sends extracted text and page markers to the AI client" do
      client = FakeClient.new(response: valid_response)
      output = DocumentAnalyzer.new(client: client).call(analysis: @analysis)

      context = JSON.parse(client.arguments.fetch(:input))

      assert_equal @analysis.document.id, context.fetch("document_id")
      assert_includes context.fetch("extracted_text"), "[PAGE 1]"
      assert_includes client.arguments.fetch(:instructions), "Ne devine jamais un numéro de page"
      assert_equal "fake-model", output.fetch("model")
      assert_equal "document_v1", output.fetch("prompt_version")
      assert_equal "Résumé fidèle du compromis.", output.fetch("summary")
      assert_equal "Compromis de vente", output.dig("result", "document_type")
      assert_not output.fetch("context_snapshot").key?("extracted_text")
    end

    test "passes the JSON schema to the AI client" do
      client = FakeClient.new(response: valid_response)

      DocumentAnalyzer.new(client: client).call(analysis: @analysis)

      format = client.arguments.fetch(:text_format)
      schema = format.fetch("schema")

      assert_equal "json_schema", format.fetch("type")
      assert_equal "object", schema.fetch("type")
      assert_equal false, schema.fetch("additionalProperties")
      assert_includes schema.fetch("required"), "summary"
      assert_includes schema.fetch("required"), "points_to_verify"
    end

    test "rejects a document without extracted text" do
      @analysis.document.update!(extracted_text: nil)
      client = FakeClient.new(response: valid_response)

      assert_raises(Ai::Errors::ResponseError) do
        DocumentAnalyzer.new(client: client).call(analysis: @analysis)
      end

      assert_nil client.arguments
    end

    test "rejects invalid JSON returned by the AI client" do
      client = FakeClient.new(response: "ceci n'est pas du JSON")

      assert_raises(Ai::Errors::ResponseError) do
        DocumentAnalyzer.new(client: client).call(analysis: @analysis)
      end
    end

    test "rejects an incomplete analysis structure" do
      client = FakeClient.new(response: JSON.generate("summary" => "Résumé"))

      assert_raises(Ai::Errors::ResponseError) do
        DocumentAnalyzer.new(client: client).call(analysis: @analysis)
      end
    end

    private

    def valid_response
      JSON.generate(
        "summary" => "Résumé fidèle du compromis.",
        "document_type" => "Compromis de vente",
        "parties" => [],
        "dates" => [],
        "amounts" => [],
        "obligations" => [],
        "clauses" => [],
        "conditions" => [],
        "risks" => [],
        "references" => [],
        "points_to_verify" => []
      )
    end
  end
end
