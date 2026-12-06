require "test_helper"

class EmailParserTest < ActiveSupport::TestCase
  # Un message tel que l'API Gmail le donne au format « raw » : son contenu, son identifiant et sa date de réception
  GmailMessage = Struct.new(:id, :raw, :internal_date)

  setup do
    @received_at = Time.zone.parse("2026-12-02 09:00")
  end

  test "reads the senders, recipients, subject, text, dates and attachments of a mail" do
    parsed = parse("complete.eml")

    assert_equal({ message_id: "<compromis-signe@etude-dubois.fr>", from_address: "Claire.Dubois@Etude-Dubois.fr",
                   from_name: "Claire Dubois", to_addresses: ["lea@gmail.com", "julien.morel@agence-lilas.fr"],
                   cc_addresses: ["banque@horizon.fr"], subject: "Compromis de vente signé",
                   in_reply_to: "<compromis@etude-dubois.fr>" },
                 parsed.attributes.except(:body_text, :sent_at))
    assert_equal "Bonjour Léa, voici le compromis signé.", parsed.attributes[:body_text]
    assert_equal Time.zone.parse("2026-12-01 10:15"), parsed.attributes[:sent_at]
    assert_equal [["Compromis signé.pdf", "application/pdf", "%PDF-1.4 compromis"]],
                 parsed.attachments.map { |file| [file.filename, file.content_type, file.content] }
  end

  test "gives attributes an Email accepts" do
    user = User.create!(email: "lea@example.com", password: "Password-123!")

    email = user.emails.create!(parse("complete.eml").attributes)

    assert_equal "claire.dubois@etude-dubois.fr", email.from_address
  end

  test "sets aside a mail without a readable sender, saying why" do
    %w[without_sender.eml sender_without_address.eml garbage.eml].each do |file|
      error = assert_raises(EmailParser::Malformed, file) { parse(file) }

      assert_equal "sans expéditeur lisible", error.message
    end
    assert_raises(EmailParser::Malformed) { EmailParser.new(" \r\n").call }
  end

  test "gives a mail without Message-ID one made from its Gmail identifier, or from its content" do
    raw = file_fixture("emails/without_id_nor_date.eml").binread

    assert_equal "<gmail-18c2f@postory.invalid>", EmailParser.new(raw, source_id: "18c2f").call.attributes[:message_id]
    from_content = EmailParser.new(raw).call.attributes[:message_id]
    assert_match(/\A<\h{32}@postory\.invalid>\z/, from_content)
    assert_equal from_content, EmailParser.new(raw).call.attributes[:message_id], "le même fichier donne le même identifiant"
  end

  test "dates a mail without a valid date at its reception" do
    assert_equal @received_at, parse("without_id_nor_date.eml").attributes[:sent_at]
    assert_equal @received_at, parse("invalid_date.eml").attributes[:sent_at]
  end

  test "keeps a mail whose text is badly encoded, in valid UTF-8" do
    broken = parse("broken_charset.eml").attributes[:body_text]
    latin1 = parse("latin1.eml").attributes[:body_text]

    assert_equal "Visite de l'appartement le 3 d�cembre.", broken
    assert_equal "Offre acceptée.", latin1
    assert [broken, latin1].all?(&:valid_encoding?)
  end

  test "reads the text of a mail written only in HTML" do
    assert_equal "Votre offre de prêt est prête.", parse("html_only.eml").attributes[:body_text]
  end

  test "goes through every usable mail, sets aside the malformed ones and logs them without their content" do
    messages = [gmail_message("m1", "complete.eml"), gmail_message("m2", "garbage.eml"),
                gmail_message("m3", "without_sender.eml"), gmail_message("m4", "html_only.eml")]
    log = StringIO.new
    read = []

    skipped = EmailParser.each_valid(messages, logger: Logger.new(log)) do |parsed, message|
      read << [message.id, parsed.attributes[:subject]]
    end

    assert_equal [["m1", "Compromis de vente signé"], ["m4", "Offre de prêt"]], read
    assert_equal 2, skipped
    assert_match(/Mail m2 écarté : sans expéditeur lisible/, log.string)
    assert_match(/Mail m3 écarté : sans expéditeur lisible/, log.string)
    assert_no_match(/Un mail sans en-tête From/, log.string)
  end

  test "dates a mail at its Gmail reception when it has no date" do
    message = GmailMessage.new("m1", file_fixture("emails/without_id_nor_date.eml").binread,
                               @received_at.to_i * 1000)

    EmailParser.each_valid([message], logger: Logger.new(nil)) do |parsed, _message|
      assert_equal @received_at, parsed.attributes[:sent_at]
      assert_equal "<gmail-m1@postory.invalid>", parsed.attributes[:message_id]
    end
  end

  private

  def parse(file)
    EmailParser.new(file_fixture("emails/#{file}").binread, source_id: "18c2f", received_at: @received_at).call
  end

  def gmail_message(id, file)
    GmailMessage.new(id, file_fixture("emails/#{file}").binread, nil)
  end

  test "keeps the paragraphs and line breaks of an HTML-only mail" do
    raw = "From: agence@agence.fr\r\nTo: lea@gmail.com\r\nMessage-ID: <h@agence.fr>\r\n" \
          "Content-Type: text/html; charset=UTF-8\r\n\r\n" \
          "<p>Bonjour <b>Léa</b>,</p><p>la visite est confirmée<br>à 10&nbsp;h &amp; demie.</p>"

    assert_equal "Bonjour Léa,\n\nla visite est confirmée\nà 10\u00A0h & demie.",
                 EmailParser.new(raw).call.attributes[:body_text]
  end

  test "does not take an image embedded in the body for an attachment" do
    mail = Mail.new(from: "claire@notaire.fr", to: "lea@gmail.com", message_id: "<i@n.fr>", body: "Bonjour")
    mail.attachments["Compromis.pdf"] = "pdf"
    mail.attachments.inline["logo.png"] = "logo"

    assert_equal ["Compromis.pdf"], EmailParser.new(mail.to_s).call.attachments.map(&:filename)
  end
end
