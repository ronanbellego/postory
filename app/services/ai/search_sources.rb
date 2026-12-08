module Ai
  # Les sources de l'assistant de recherche (#173) : mails et pièces des projets de l'utilisateur qui répondent aux
  # mots utiles de la question, ou à défaut des questions précédentes, avec l'extrait de chacune.
  #
  #   Ai::SearchSources.new(user:, questions: ["Quels devis ?", "Et lesquels ?"]).call   # de la plus ancienne
  class SearchSources
    MAX_SOURCES = 12
    MAX_EMAIL_SOURCES = 6
    MAX_DOCUMENT_SOURCES = 6
    # Requêtes GlobalSearch au plus par question : chacune parcourt les mails et les pièces sans index
    MAX_SEARCH_QUERIES = 15
    RESULTS_PER_QUERY = 8

    def initialize(user:, questions:)
      @user = user
      @questions = questions.uniq
    end

    def call
      emails, documents = found_records
      select(emails.map { |email| email_source(email) }, documents.map { |document| document_source(document) })
    end

    # De la question la plus récente à la plus ancienne : la question entière (ses mots utiles reliés par OU,
    # classés par pertinence), puis chacun de ses mots utiles. Une question de suivi sans mot utile
    # (« Et lesquels ? ») s'appuie ainsi sur les précédentes.
    def search_queries
      queries = @questions.reverse.flat_map do |question|
        terms = SearchTerms.extract(question)
        terms.any? ? [question, *terms] : []
      end
      queries.uniq.first(MAX_SEARCH_QUERIES)
    end

    # Les mots qui choisissent l'extrait : ceux de la question, ou à défaut ceux de la dernière question qui en a
    def excerpt_terms
      @questions.reverse.lazy.map { |question| SearchTerms.extract(question) }.find(&:any?) || []
    end

    private

    def found_records
      emails = {}
      documents = {}
      search_queries.each do |query|
        results = GlobalSearch.new(user: @user, query:, limit: RESULTS_PER_QUERY).call
        results.emails.each { |email| emails[email.id] ||= email }
        results.documents.each { |document| documents[document.id] ||= document }
        break if emails.size + documents.size >= MAX_SOURCES * 3
      end
      [emails.values, documents.values]
    end

    # Six mails et six pièces au plus, complétés par les suivants s'il reste de la place
    def select(email_sources, document_sources)
      chosen = email_sources.first(MAX_EMAIL_SOURCES) + document_sources.first(MAX_DOCUMENT_SOURCES)
      extras = email_sources.drop(MAX_EMAIL_SOURCES) + document_sources.drop(MAX_DOCUMENT_SOURCES)
      chosen + extras.first(MAX_SOURCES - chosen.size)
    end

    def email_source(email)
      content = ["Expéditeur : #{email.from_name} <#{email.from_address}>", "Objet : #{email.subject}",
                 "Date : #{email.sent_at}", email.body_text].compact.join("\n")
      { "source_id" => "email:#{email.id}", "type" => "email", "record_id" => email.id,
        "project_id" => accessible_project_for_email(email), "title" => email.subject.presence || "(Sans objet)",
        "date" => email.sent_at&.iso8601, "excerpt" => excerpt.call(content) }
    end

    # Une version de pièce renvoie vers la première version : c'est elle que la page d'une pièce ouvre
    def document_source(document)
      content = [document.name, document.note, document.extracted_text].compact.join("\n")
      { "source_id" => "document:#{document.id}", "type" => "document",
        "record_id" => document.original_id || document.id, "project_id" => document.project_id,
        "title" => document.name, "date" => document.received_at&.iso8601, "excerpt" => excerpt.call(content) }
    end

    def accessible_project_for_email(email)
      project_ids = @user.projects.select(:id)
      email.project_emails.active.where(project_id: project_ids).pick(:project_id) ||
        Document.where(email_id: email.id, project_id: project_ids).pick(:project_id)
    end

    def excerpt
      @excerpt ||= SourceExcerpt.new(excerpt_terms.map { |term| SearchTerms.fold(term) })
    end
  end
end
