require "json"
require_relative "client"

module Ai
  class DocumentAnalyzer
    PROMPT_VERSION = "document_v1"
    MAX_OUTPUT_TOKENS = 8_000
    MAX_INPUT_CHARS = 400_000

    ARRAY_FIELDS = %w[
      parties dates amounts obligations clauses conditions
      risks references points_to_verify
    ].freeze

    def initialize(client: Client.new)
      @client = client
    end

    def call(analysis:)
      document = analysis.document
      text = document.extracted_text.to_s
      raise Ai::Errors::ResponseError, "Document text is empty" if text.blank?

      context = build_context(document, text)
      result = request(context)
      validate_result!(result)
      output(result, context)
    end

    private

    def build_context(document, text)
      { "document_id" => document.id, "filename" => document.name, "file_type" => document.file_type,
        "received_at" => document.received_at&.iso8601, "project_id" => document.project_id,
        "original_document_id" => document.original_id, "version_count" => document.version_count,
        "extracted_text" => text.first(MAX_INPUT_CHARS), "text_truncated" => text.length > MAX_INPUT_CHARS }
    end

    def request(context)
      response = @client.create_response(input: JSON.generate(context), instructions: prompt, text_format: schema,
                                         max_output_tokens: MAX_OUTPUT_TOKENS)
      parse_result(@client.output_text(response))
    end

    def output(result, context)
      { "summary" => result.fetch("summary"), "result" => result,
        "context_snapshot" => context.except("extracted_text"), "provider" => "openai", "model" => @client.model,
        "prompt_version" => PROMPT_VERSION }
    end

    def prompt
      Rails.root.join("config/ai/document_analysis_prompt.md").read
    end

    def schema
      JSON.parse(Rails.root.join("config/ai/document_analysis_schema.json").read)
    end

    def parse_result(text)
      JSON.parse(text)
    rescue JSON::ParserError, TypeError
      raise Ai::Errors::ResponseError, "OpenAI returned invalid document analysis JSON"
    end

    def validate_result!(result)
      valid = result.is_a?(Hash) &&
              result["summary"].is_a?(String) &&
              result["document_type"].is_a?(String) &&
              ARRAY_FIELDS.all? { |field| result[field].is_a?(Array) }

      raise Ai::Errors::ResponseError, "Invalid document analysis structure" unless valid
    end
  end
end
