# Lit un mail brut (RFC 822, tel que Gmail le donne au format « raw » ou tel qu'un fichier .eml le contient) et
# en tire les attributs d'un Email et ses pièces jointes, sans rien enregistrer (#7, #14).
#
#   parsed = EmailParser.new(raw, source_id: message.id, received_at: time).call
#   parsed.attributes  # => { message_id:, from_address:, from_name:, to_addresses:, cc_addresses:, subject:, … }
#   parsed.attachments # => [Attachment(filename:, content_type:, content:)]
#
# Un mail inutilisable lève Malformed avec la raison : illisible, ou sans expéditeur. Le reste est réparé pour
# perdre le moins de mails possible : un mail sans Message-ID en reçoit un tiré de source_id (l'identifiant Gmail)
# ou du contenu ; un mail sans date valide prend received_at ; un texte mal encodé garde ses caractères lisibles.
class EmailParser
  class Malformed < StandardError; end

  Parsed = Data.define(:attributes, :attachments)
  Attachment = Data.define(:filename, :content_type, :content)

  # Domaine réservé (RFC 2606) des Message-ID fabriqués par Postory : ils ne peuvent pas rencontrer un vrai
  FALLBACK_DOMAIN = "postory.invalid".freeze

  # Lit chaque mail donné et passe au bloc ceux qui sont utilisables ; un mail mal formé est écarté et noté dans le
  # journal (son identifiant et la raison, jamais son contenu), sans interrompre les autres. Chaque message répond
  # à raw, id et internal_date (millisecondes), comme un message de l'API Gmail. Renvoie le nombre de mails écartés.
  def self.each_valid(messages, logger: Rails.logger)
    messages.count do |message|
      received_at = Time.zone.at(message.internal_date.to_i / 1000.0) if message.internal_date
      parsed = new(message.raw, source_id: message.id, received_at:).call
      yield parsed, message
      false
    rescue Malformed => e
      logger.warn("[EmailParser] Mail #{message.id} écarté : #{e.message}")
      true
    end
  end

  def initialize(raw, source_id: nil, received_at: nil)
    @raw = raw.to_s
    @source_id = source_id
    @received_at = received_at
  end

  def call
    raise Malformed, "mail vide" if @raw.strip.empty?

    from = sender
    raise Malformed, "sans expéditeur lisible" unless from

    Parsed.new(attributes: { message_id:, from_address: from.first, from_name: from.last, to_addresses: addresses(:to),
                             cc_addresses: addresses(:cc), subject:, body_text:, sent_at:, in_reply_to: },
               attachments:)
  end

  private

  # silence_warnings : le gem mail recopie dans ses avertissements les en-têtes qu'il ne sait pas lire, donc des
  # morceaux du mail ; le contenu d'un mail ne doit jamais finir dans les journaux
  def mail
    @mail ||= silence_warnings { Mail.new(@raw.dup.force_encoding(Encoding::BINARY)) }
  rescue StandardError => e
    raise Malformed, "illisible (#{e.class.name})"
  end

  # [adresse, nom affiché] du premier expéditeur, ou nil si l'en-tête From manque ou ne contient pas d'adresse
  def sender
    field = mail[:from]
    return unless field.respond_to?(:addrs)

    address = field.addrs.first
    return unless address&.address.to_s.include?("@")

    [address.address, clean(address.display_name).presence]
  rescue Mail::Field::ParseError, NoMethodError
    nil
  end

  def addresses(header)
    field = mail[header]
    return [] unless field.respond_to?(:addrs)

    field.addrs.map(&:address).compact.select { |address| address.include?("@") }
  rescue Mail::Field::ParseError, NoMethodError
    []
  end

  def message_id
    id = mail.message_id.presence if mail[:message_id].respond_to?(:message_id)
    return "<#{id}>" if id

    "<#{@source_id ? "gmail-#{@source_id}" : Digest::SHA256.hexdigest(@raw).first(32)}@#{FALLBACK_DOMAIN}>"
  rescue Mail::Field::ParseError
    "<#{Digest::SHA256.hexdigest(@raw).first(32)}@#{FALLBACK_DOMAIN}>"
  end

  def in_reply_to
    id = Array(mail.in_reply_to).first
    "<#{id}>" if id.present?
  rescue Mail::Field::ParseError, NoMethodError
    nil
  end

  def subject
    clean(mail.subject).presence
  end

  # Une date absente, illisible ou farfelue (avant 1990 ou dans l'avenir) cède la place à la date de réception
  def sent_at
    date = mail.date&.to_time
    date && date.year >= 1990 && date <= 1.day.from_now ? date : @received_at
  rescue StandardError
    @received_at
  end

  # Le texte du mail : sa partie texte, ou à défaut sa partie HTML réduite à du texte
  def body_text
    part = mail.multipart? ? (mail.text_part || mail.html_part) : mail
    return unless part

    text = clean(part.decoded)
    text = HtmlText.call(text) if part.mime_type == "text/html"
    text&.strip.presence
  rescue StandardError
    nil
  end

  # Les fichiers joints au mail ; une image intégrée au corps (un logo de signature) n'est pas une pièce
  def attachments
    mail.attachments.reject(&:inline?).map do |part|
      Attachment.new(filename: clean(part.filename).presence || "pièce jointe",
                     content_type: part.mime_type.presence || "application/octet-stream", content: part.decoded)
    end
  rescue StandardError
    []
  end

  # Texte en UTF-8 valide : un texte dans un autre jeu de caractères connu est converti ; des octets bruts sont lus
  # comme de l'UTF-8 ; les octets illisibles (jeu de caractères faux ou inconnu) deviennent « � »
  def clean(text)
    return if text.nil?

    text = text.to_s
    text = if [Encoding::UTF_8, Encoding::BINARY, Encoding::US_ASCII].include?(text.encoding)
             text.dup.force_encoding(Encoding::UTF_8)
           else
             text.encode(Encoding::UTF_8, invalid: :replace, undef: :replace, replace: "�")
           end
    text.scrub("�")
  end
end
