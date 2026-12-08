require "json"
require_relative "client"

module Ai
  # Assistant de recherche de la barre du bas (#173) : répond à une question à partir des mails et des pièces des
  # projets de l'utilisateur (Ai::SearchSources), en citant ses sources, et garde la conversation.
  class SearchAssistant
    PROMPT_VERSION = "search_assistant_v2"
    MAX_OUTPUT_TOKENS = 4_000
    MAX_HISTORY_MESSAGES = 12
    MAX_HISTORY_MESSAGE_CHARS = 2_000
    NO_SOURCE = "Je n'ai trouvé aucun email ou document accessible correspondant à cette recherche.".freeze
    # L'assistant répond pendant la requête web : sous les 30 s après lesquelles Heroku coupe la requête.
    # L'analyse des mails et des pièces, faite dans un job, garde le délai par défaut (OPENAI_READ_TIMEOUT, 60 s).
    READ_TIMEOUT = ENV.fetch("OPENAI_SEARCH_READ_TIMEOUT", "20")

    def initialize(user:, conversation:, query:, client: nil)
      @user = user
      @conversation = conversation
      @query = query.to_s.strip.first(200)
      @client = client || Client.new(configuration: Configuration.new(read_timeout: READ_TIMEOUT))
    end

    def call
      raise ArgumentError, "Question vide" if @query.blank?
      raise ArgumentError, "Conversation inaccessible" unless @conversation.user_id == @user.id

      @conversation.update!(title: @query.truncate(80)) if first_question?
      history = conversation_history
      @conversation.search_messages.create!(role: "user", content: @query)

      sources = SearchSources.new(user: @user, questions: questions(history)).call
      answer, cited_sources = sources.empty? ? [NO_SOURCE, []] : generate_answer(sources, history)
      @conversation.search_messages.create!(role: "assistant", content: answer, sources: cited_sources)
    end

    private

    def first_question?
      @conversation.search_messages.where(role: "user").none?
    end

    def conversation_history
      @conversation.search_messages
                   .order(created_at: :desc, id: :desc)
                   .limit(MAX_HISTORY_MESSAGES)
                   .reverse
                   .map do |message|
        {
          "role" => message.role,
          "content" => message.content.to_s.first(MAX_HISTORY_MESSAGE_CHARS)
        }
      end
    end

    # Les questions de la conversation, de la plus ancienne à celle posée
    def questions(history)
      previous = history.select { |message| message.fetch("role") == "user" }.map { |message| message.fetch("content") }
      previous + [@query]
    end

    def generate_answer(sources, history)
      response = @client.create_response(
        input: JSON.generate(question: @query, conversation_history: history, sources:),
        instructions: prompt, text_format: schema, max_output_tokens: MAX_OUTPUT_TOKENS
      )
      result = JSON.parse(@client.output_text(response))
      validate_result!(result, sources)

      cited_ids = result.fetch("citations").uniq
      [result.fetch("answer"), sources.select { |source| cited_ids.include?(source.fetch("source_id")) }]
    rescue JSON::ParserError, TypeError
      raise Ai::Errors::ResponseError, "Invalid search assistant response"
    end

    def validate_result!(result, sources)
      valid = result.is_a?(Hash) &&
              result["answer"].is_a?(String) &&
              result["citations"].is_a?(Array) &&
              result["citations"].all?(String)

      raise Ai::Errors::ResponseError, "Invalid search assistant structure" unless valid

      allowed_ids = sources.map { |source| source.fetch("source_id") }
      unknown_ids = result.fetch("citations") - allowed_ids

      return unless unknown_ids.any?

      raise Ai::Errors::ResponseError, "Assistant cited an unknown source"
    end

    def prompt
      Rails.root.join("config/ai/search_assistant_prompt.md").read
    end

    def schema
      JSON.parse(Rails.root.join("config/ai/search_assistant_schema.json").read)
    end
  end
end
