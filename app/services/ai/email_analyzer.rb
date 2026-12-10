require "json"
require_relative "client"
require_relative "analysis_context_builder"

module Ai
  class EmailAnalyzer
    # v3 : synthèse, événements, tâches et pièces seulement ; Timeline et décisions connues, existing_id (#230)
    # v4 : type de pièce choisi parmi les étiquettes de la Bibliothèque, une phase pour chaque élément (#243)
    PROMPT_VERSION = "global_v4"
    MAX_OUTPUT_TOKENS = 8_000

    # Rubriques de la réponse (#230) : la synthèse, puis les événements, les tâches et les pièces
    RESULT_ARRAY_FIELDS = %w[events tasks documents].freeze

    def initialize(client: Client.new, context_builder_factory: nil)
      @client = client
      @context_builder_factory = context_builder_factory ||
                                 ->(email, project) { AnalysisContextBuilder.new(email:, project:) }
    end

    def call(analysis:)
      context = @context_builder_factory.call(analysis.email, analysis.project).call
      response = request_analysis(context)
      result = parse_result(@client.output_text(response))
      validate_result!(result)

      build_output(result, context.fetch(:snapshot))
    end

    private

    def request_analysis(context)
      @client.create_response(
        input: context.fetch(:input),
        instructions: prompt,
        text_format: schema,
        max_output_tokens: MAX_OUTPUT_TOKENS
      )
    end

    def prompt
      Rails.root.join("config/ai/email_analysis_prompt.md").read
    end

    def schema
      JSON.parse(Rails.root.join("config/ai/email_analysis_schema.json").read)
    end

    def parse_result(text)
      JSON.parse(text)
    rescue JSON::ParserError, TypeError
      raise Ai::Errors::ResponseError, "OpenAI returned invalid analysis JSON"
    end

    def validate_result!(result)
      valid = result.is_a?(Hash) &&
              result["summary"].is_a?(String) &&
              RESULT_ARRAY_FIELDS.all? { |field| result[field].is_a?(Array) }

      raise Ai::Errors::ResponseError, "Invalid global analysis structure" unless valid
    end

    def build_output(result, context_snapshot)
      {
        "summary" => result.fetch("summary"),
        "result" => result,
        "context_snapshot" => context_snapshot,
        "provider" => "openai",
        "model" => @client.model,
        "prompt_version" => PROMPT_VERSION
      }
    end
  end
end
