class GlobalSearch
  DEFAULT_LIMIT = 20
  MAX_QUERY_LENGTH = 200

  Result = Struct.new(:query, :emails, :documents, keyword_init: true)

  def initialize(user:, query:, limit: DEFAULT_LIMIT)
    @user = user
    @query = query.to_s.strip.first(MAX_QUERY_LENGTH)
    @limit = limit.to_i.clamp(1, 100)
  end

  def call
    return empty_result if @query.blank?

    Result.new(
      query: @query,
      emails: matching_emails,
      documents: matching_documents
    )
  end

  private

  def empty_result
    Result.new(query: @query, emails: [], documents: [])
  end

  def project_ids
    @project_ids ||= @user.projects.select(:id)
  end

  # Les mots utiles seulement : un mot vide (« est », « que »…) ramènerait presque tous les mails
  def terms
    @terms ||= SearchTerms.extract(@query)
  end

  def patterns
    @patterns ||= begin
      values = [@query, *terms].uniq
      values.to_h do |value|
        [value, "%#{ActiveRecord::Base.sanitize_sql_like(value)}%"]
      end
    end
  end

  def searchable_expression(table, fields)
    columns = fields.map { |field| "#{table}.#{field}" }.join(", ")
    "concat_ws(' ', #{columns})"
  end

  def matching_condition(expression)
    conditions = patterns.keys.map.with_index do |_value, index|
      "unaccent(#{expression}) ILIKE unaccent(:pattern_#{index})"
    end

    sql = conditions.join(" OR ")
    binds = patterns.values.each_with_index.to_h do |pattern, index|
      [:"pattern_#{index}", pattern]
    end

    [sql, binds]
  end

  def relevance_order(expression)
    connection = ActiveRecord::Base.connection

    scores = patterns.keys.map.with_index do |value, index|
      pattern = connection.quote(patterns.fetch(value))
      weight = index.zero? ? 100 : 10

      "CASE WHEN unaccent(#{expression}) ILIKE unaccent(#{pattern}) " \
        "THEN #{weight} ELSE 0 END"
    end

    scores.join(" + ")
  end

  # Mails importés par l'utilisateur, ou rattachés (rattachement en vigueur) à l'un de ses projets
  def matching_emails
    shared_email_ids = ProjectEmail.active.where(project_id: project_ids).select(:email_id)
    accessible = Email.where(user_id: @user.id).or(Email.where(id: shared_email_ids))
    ranked(accessible, searchable_expression("emails", %w[subject body_text from_name from_address]),
           "emails.sent_at DESC NULLS LAST, emails.id DESC")
  end

  def matching_documents
    ranked(Document.accepted.where(project_id: project_ids), # ni en attente ni refusées (#172)
           searchable_expression("documents", %w[name extracted_text note tag]),
           "documents.received_at DESC NULLS LAST, documents.id DESC")
  end

  # Les enregistrements qui contiennent la question ou l'un de ses mots utiles, les plus pertinents d'abord
  def ranked(scope, expression, tie_breaker)
    condition, binds = matching_condition(expression)
    scope.where(condition, binds)
         .order(Arel.sql("#{relevance_order(expression)} DESC"))
         .order(Arel.sql(tie_breaker))
         .limit(@limit)
  end
end
