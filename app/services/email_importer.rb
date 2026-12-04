# Enregistre un mail à partir de son texte brut (RFC 822, le format d'un fichier .eml ou du format « raw » de
# Gmail) : expéditeur, destinataires, copies, objet, date, corps en texte et fichier .eml d'origine (#13).
# Un mail n'est stocké qu'une fois (#15) : si son Message-ID est déjà connu, le mail existant est renvoyé tel
# quel, quelle que soit la boîte ou le libellé par lequel il arrive.
class EmailImporter
  # Mail illisible (sans expéditeur, par exemple) : l'appelant l'écarte sans interrompre l'import des autres
  class Invalid < StandardError; end

  # fallback_message_id et fallback_sent_at servent quand le mail n'a pas d'en-tête Message-ID ou Date
  # (Gmail fournit son propre identifiant et sa date de réception)
  def initialize(raw, user:, mail_account: nil, fallback_message_id: nil, fallback_sent_at: nil)
    @raw = raw
    @user = user
    @mail_account = mail_account
    @fallback_message_id = fallback_message_id
    @fallback_sent_at = fallback_sent_at
  end

  def call
    Email.find_by(message_id:) || create_email
  rescue ActiveRecord::RecordNotUnique
    # Le même mail importé au même moment par un autre job : on reprend celui qui a gagné
    Email.find_by!(message_id:)
  end

  # Le mail décodé, réutilisé pour ranger ses pièces jointes sans le relire
  def mail
    @mail ||= Mail.new(@raw)
  end

  private

  def create_email
    @user.emails.create!(attributes).tap do |email|
      email.raw.attach(io: StringIO.new(@raw), filename: "#{email.id}.eml", content_type: "message/rfc822")
    end
  rescue Mail::Field::ParseError, ArgumentError => e
    raise Invalid, e.message
  end

  def attributes
    from = mail[:from]&.addrs&.first
    raise Invalid, "mail sans expéditeur" if from&.address.blank?

    { mail_account: @mail_account, message_id:, in_reply_to: bracketed(Array(mail.in_reply_to).first),
      from_address: from.address, from_name: from.display_name.presence,
      to_addresses: addresses(:to), cc_addresses: addresses(:cc),
      subject: mail.subject, sent_at: mail.date&.to_time || @fallback_sent_at, body_text: }
  end

  # Les Message-ID gardent leurs chevrons, comme dans les en-têtes (et dans in_reply_to)
  def message_id
    @message_id ||= bracketed(mail.message_id) || bracketed(@fallback_message_id) ||
                    raise(Invalid, "mail sans Message-ID")
  end

  def bracketed(id)
    "<#{id.to_s.delete_prefix('<').delete_suffix('>')}>" if id.present?
  end

  def addresses(field)
    Array(mail[field]&.addrs).filter_map { |address| address.address.presence }
  end

  # La partie texte si le mail en a une, sinon sa partie HTML réduite à du texte
  def body_text
    text = mail.multipart? ? mail.text_part : (mail unless mail.mime_type == "text/html")
    return utf8(text.decoded).strip if text

    html = mail.multipart? ? mail.html_part : mail
    html && html_to_text(utf8(html.decoded))
  end

  # Les paragraphes et les retours à la ligne du HTML deviennent des sauts de ligne, puis Nokogiri garde le
  # texte (balises retirées, entités comme &nbsp; décodées)
  def html_to_text(html)
    text = html.gsub(%r{<br\s*/?>}i, "\n").gsub(%r{</(p|div|li|tr|h\d)>}i, "\n\n")
    Nokogiri::HTML5.fragment(text).text.gsub(/[ \t]+/, " ").gsub(/ *\n */, "\n").gsub(/\n{3,}/, "\n\n").strip
  end

  def utf8(text)
    text.to_s.encode("UTF-8", invalid: :replace, undef: :replace)
  end
end
