require "json"
require_relative "client"

module Ai
  class SearchAssistant
    PROMPT_VERSION = "search_assistant_v2"
    MAX_OUTPUT_TOKENS = 4_000
    MAX_SOURCES = 12
    MAX_EMAIL_SOURCES = 6
    MAX_DOCUMENT_SOURCES = 6
    MAX_SOURCE_CHARS = 5_000
    MAX_HISTORY_MESSAGES = 12
    MAX_HISTORY_MESSAGE_CHARS = 2_000
    # Requêtes GlobalSearch au plus par question : chacune parcourt les mails et les pièces sans index
    MAX_SEARCH_QUERIES = 15
    # Marge avant le premier mot trouvé, dans l'extrait d'une source
    EXCERPT_MARGIN = 500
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

      @conversation.search_messages.create!(
        role: "user",
        content: @query
      )

      sources = collect_sources(history)

      answer, cited_sources = if sources.empty?
                                [
                                  "Je n'ai trouvé aucun email ou document accessible correspondant à cette recherche.",
                                  []
                                ]
                              else
                                generate_answer(sources, history)
                              end

      @conversation.search_messages.create!(
        role: "assistant",
        content: answer,
        sources: cited_sources
      )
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

    # Les questions, de la plus récente à la plus ancienne ; pour chacune, la question entière (ses mots utiles
    # reliés par OU, classés par pertinence), puis chacun de ses mots utiles. Une question de suivi sans mot utile
    # (« Et lesquels ? ») s'appuie ainsi sur les précédentes.
    def search_queries(history)
      queries = questions(history).reverse.flat_map do |question|
        terms = SearchTerms.extract(question)
        terms.any? ? [question, *terms] : []
      end
      queries.uniq.first(MAX_SEARCH_QUERIES)
    end

    def questions(history)
      previous = history.select { |message| message.fetch("role") == "user" }.map { |message| message.fetch("content") }
      (previous + [@query]).uniq
    end

    # Les mots qui choisissent l'extrait d'une source : ceux de la question, ou à défaut ceux de la dernière
    # question qui en a
    def excerpt_terms(history)
      questions(history).reverse.lazy.map { |question| SearchTerms.extract(question) }.find(&:any?) || []
    end

    def collect_sources(history)
      @excerpt_terms = excerpt_terms(history).map { |term| SearchTerms.fold(term) }
      emails_by_id = {}
      documents_by_id = {}

      search_queries(history).each do |search_query|
        results = GlobalSearch.new(
          user: @user,
          query: search_query,
          limit: 8
        ).call

        results.emails.each do |email|
          emails_by_id[email.id] ||= email
        end

        results.documents.each do |document|
          documents_by_id[document.id] ||= document
        end

        break if emails_by_id.size + documents_by_id.size >= MAX_SOURCES * 3
      end

      email_sources = emails_by_id.values.map { |email| email_source(email) }
      document_sources = documents_by_id.values.map { |document| document_source(document) }

      selected_emails = email_sources.first(MAX_EMAIL_SOURCES)
      selected_documents = document_sources.first(MAX_DOCUMENT_SOURCES)

      remaining = MAX_SOURCES - selected_emails.size - selected_documents.size

      if remaining.positive?
        additional_emails = email_sources.drop(selected_emails.size)
        additional_documents = document_sources.drop(selected_documents.size)

        extras = (additional_emails + additional_documents).first(remaining)

        return selected_emails + selected_documents + extras
      end

      selected_emails + selected_documents
    end

    def email_source(email)
      project_id = accessible_project_for_email(email)

      content = [
        "Expéditeur : #{email.from_name} <#{email.from_address}>",
        "Objet : #{email.subject}",
        "Date : #{email.sent_at}",
        email.body_text
      ].compact.join("\n")

      {
        "source_id" => "email:#{email.id}",
        "type" => "email",
        "record_id" => email.id,
        "project_id" => project_id,
        "title" => email.subject.presence || "(Sans objet)",
        "date" => email.sent_at&.iso8601,
        "excerpt" => excerpt(content)
      }
    end

    def document_source(document)
      content = [
        document.name,
        document.note,
        document.extracted_text
      ].compact.join("\n")

      {
        "source_id" => "document:#{document.id}",
        "type" => "document",
        "record_id" => document.original_id || document.id,
        "project_id" => document.project_id,
        "title" => document.name,
        "date" => document.received_at&.iso8601,
        "excerpt" => excerpt(content)
      }
    end

    def accessible_project_for_email(email)
      project_ids = @user.projects.select(:id)

      email.project_emails.active
           .where(project_id: project_ids)
           .pick(:project_id) ||
        Document.where(email_id: email.id, project_id: project_ids).pick(:project_id)
    end

    # Le passage de MAX_SOURCE_CHARS caractères qui contient le plus de mots différents de la question (à égalité,
    # le plus d'occurrences, puis le premier), avec une marge avant le premier mot : sur un long document, la
    # réponse n'est pas forcément là où un mot de la question apparaît pour la première fois.
    def excerpt(content)
      text = content.to_s
      return text.first(MAX_SOURCE_CHARS) if text.length <= MAX_SOURCE_CHARS

      positions = term_positions(SearchTerms.fold(text))
      starts = positions.values.flatten.map { |position| [position - EXCERPT_MARGIN, 0].max }.uniq
      best = starts.max_by { |start| [*window_score(positions, start), -start] }

      text[best || 0, MAX_SOURCE_CHARS].to_s
    end

    # Pour chaque mot de la question, ses positions dans le texte (au plus 200 par mot)
    def term_positions(folded)
      @excerpt_terms.to_h do |term|
        found = []
        index = folded.index(term)
        while index && found.size < 200
          found << index
          index = folded.index(term, index + term.length)
        end
        [term, found]
      end
    end

    # [mots différents, occurrences] dans le passage qui commence à start
    def window_score(positions, start)
      finish = start + MAX_SOURCE_CHARS
      counts = positions.map do |term, list|
        list.count { |position| position >= start && position + term.length <= finish }
      end
      [counts.count(&:positive?), counts.sum]
    end

    def generate_answer(sources, history)
      response = @client.create_response(
        input: JSON.generate(
          question: @query,
          conversation_history: history,
          sources: sources
        ),
        instructions: prompt,
        text_format: schema,
        max_output_tokens: MAX_OUTPUT_TOKENS
      )

      result = JSON.parse(@client.output_text(response))
      validate_result!(result, sources)

      cited_ids = result.fetch("citations").uniq
      cited_sources = sources.select do |source|
        cited_ids.include?(source.fetch("source_id"))
      end

      [result.fetch("answer"), cited_sources]
    rescue JSON::ParserError, TypeError
      raise Ai::Errors::ResponseError, "Invalid search assistant response"
    end

    def validate_result!(result, sources)
      valid = result.is_a?(Hash) &&
              result["answer"].is_a?(String) &&
              result["citations"].is_a?(Array) &&
              result["citations"].all? { |citation| citation.is_a?(String) }

      raise Ai::Errors::ResponseError, "Invalid search assistant structure" unless valid

      allowed_ids = sources.map { |source| source.fetch("source_id") }
      unknown_ids = result.fetch("citations") - allowed_ids

      if unknown_ids.any?
        raise Ai::Errors::ResponseError, "Assistant cited an unknown source"
      end
    end

    def prompt
      Rails.root.join("config/ai/search_assistant_prompt.md").read
    end

    def schema
      JSON.parse(Rails.root.join("config/ai/search_assistant_schema.json").read)
    end
  end
end
