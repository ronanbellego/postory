# Exporte les données brutes d'un projet (#19), avec le filtre choisi, en CSV ou en JSON.
#
#   RawDataExporter.new(RawData.new(project, filter: "all"), format: :csv).call   # => texte du fichier
#
# CSV : une ligne par mail, séparateur « ; » et marque d'ordre des octets, pour qu'Excel en français l'ouvre
# directement. Écrit sans la bibliothèque csv, qui quitte les gems par défaut de Ruby en 3.4 : chaque cellule est
# entre guillemets (RFC 4180), et une cellule qui commence par = + - @ est neutralisée, pour qu'un tableur ne
# l'exécute pas comme une formule (un objet de mail est écrit par n'importe quel expéditeur).
# JSON : tout ce qu'Emailia.me a lu, corps du mail et résultat complet de l'agent compris.
class RawDataExporter
  FORMATS = %i[csv json].freeze

  CSV_HEADERS = ["Date", "Expéditeur", "Adresse de l'expéditeur", "Destinataires", "Copie", "Objet",
                 "Pièces jointes", "Éléments repérés par l'agent", "Résumé de l'agent", "Origine", "Retiré le",
                 "Message-ID"].freeze

  def initialize(raw_data, format:)
    @raw_data = raw_data
    @format = format.to_sym
    raise ArgumentError, "format inconnu : #{format}" unless FORMATS.include?(@format)
  end

  def call
    @format == :csv ? csv : json
  end

  private

  def csv
    rows = [CSV_HEADERS] + @raw_data.emails.map { |email| csv_row(email) }
    "﻿#{rows.map { |row| row.map { |value| csv_cell(value) }.join(';') }.join("\r\n")}\r\n"
  end

  def csv_row(email)
    link = @raw_data.link(email)
    [email.sent_at&.iso8601, email.from_name, email.from_address, email.to_addresses.join(", "),
     email.cc_addresses.join(", "), email.subject, @raw_data.pieces(email).map(&:name).join(", "),
     @raw_data.elements(email).map { |type, count| "#{type}: #{count}" }.join(", "),
     @raw_data.analysis(email)&.summary, link&.source, link&.removed_at&.iso8601, email.message_id]
  end

  def csv_cell(value)
    text = value.to_s
    text = "'#{text}" if text.start_with?("=", "+", "-", "@", "\t", "\r")
    %("#{text.gsub('"', '""')}")
  end

  def json
    JSON.pretty_generate(
      project: @raw_data.project.title,
      filter: @raw_data.filter,
      exported_at: Time.current.iso8601,
      emails: @raw_data.emails.map { |email| json_email(email) }
    )
  end

  def json_email(email)
    link = @raw_data.link(email)
    {
      message_id: email.message_id, in_reply_to: email.in_reply_to, sent_at: email.sent_at&.iso8601,
      from: { name: email.from_name, address: email.from_address },
      to: email.to_addresses, cc: email.cc_addresses, subject: email.subject, body_text: email.body_text,
      attachments: @raw_data.pieces(email).map(&:name),
      project_link: { source: link&.source, removed_at: link&.removed_at&.iso8601 },
      analysis: json_analysis(@raw_data.analysis(email))
    }
  end

  def json_analysis(analysis)
    return unless analysis

    { summary: analysis.summary, model: analysis.model, completed_at: analysis.completed_at&.iso8601,
      result: analysis.result }
  end
end
