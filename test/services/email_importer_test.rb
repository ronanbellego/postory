require "test_helper"

class EmailImporterTest < ActiveSupport::TestCase
  include GmailTestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!")
    @account = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
  end

  test "records the headers, the text body and the original .eml of a mail" do
    raw = raw_mail(message_id: "1@notaire.fr", cc: "Marc <MARC@banque.fr>", in_reply_to: "0@notaire.fr")

    email = EmailImporter.new(raw, user: @user, mail_account: @account).call

    assert_equal ["<1@notaire.fr>", "<0@notaire.fr>"], [email.message_id, email.in_reply_to]
    assert_equal ["claire@notaire.fr", "Claire Notaire"], [email.from_address, email.from_name]
    assert_equal [["lea@gmail.com"], ["marc@banque.fr"]], [email.to_addresses, email.cc_addresses]
    assert_equal "Compromis", email.subject
    assert_equal Time.zone.parse("2026-12-01 09:00 UTC"), email.sent_at
    assert_equal "Bonjour,\nveuillez trouver le compromis.", email.body_text
    assert_equal [@user, @account], [email.user, email.mail_account]
    assert_equal "message/rfc822", email.raw.content_type
    assert_includes email.raw.download, "Message-ID: <1@notaire.fr>"
  end

  test "stores a mail only once, whatever the mailbox it comes from" do
    raw = raw_mail(message_id: "1@notaire.fr")
    marc = User.create!(email: "marc@example.com", password: "Password-123!")

    first = EmailImporter.new(raw, user: @user, mail_account: @account).call
    again = EmailImporter.new(raw, user: marc).call

    assert_equal first, again
    assert_equal 1, Email.count
    assert_equal @user, again.user
  end

  test "uses the Gmail id and date when the mail has no Message-ID nor Date" do
    raw = raw_mail(message_id: nil, date: nil).gsub(/^(Message-ID|Date):.*\r\n/i, "")

    email = EmailImporter.new(raw, user: @user, fallback_message_id: "abc@mail.gmail.com",
                                   fallback_sent_at: Time.zone.parse("2026-11-30 08:00")).call

    assert_equal "<abc@mail.gmail.com>", email.message_id
    assert_equal Time.zone.parse("2026-11-30 08:00"), email.sent_at
  end

  test "turns an HTML-only mail into text" do
    mail = Mail.new do
      message_id "<2@agence.fr>"
      from "agence@agence.fr"
      to "lea@gmail.com"
      content_type "text/html; charset=UTF-8"
      body "<p>Bonjour <b>Léa</b>,</p><p>la visite est confirmée<br>à 10&nbsp;h &amp; demie.</p>"
    end

    email = EmailImporter.new(mail.to_s, user: @user).call

    assert_equal "Bonjour Léa,\n\nla visite est confirmée\nà 10\u00A0h & demie.", email.body_text
  end

  test "refuses a mail without a sender" do
    assert_raises(EmailImporter::Invalid) do
      EmailImporter.new(raw_mail(message_id: "3@x.fr", from: nil), user: @user).call
    end
    assert_equal 0, Email.count
  end
end
