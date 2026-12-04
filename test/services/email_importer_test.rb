require "test_helper"

class EmailImporterTest < ActiveSupport::TestCase
  include GmailTestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!")
    @account = @user.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active")
  end

  test "records what EmailParser read, with the original .eml and the mailbox that imported it" do
    raw = raw_mail(message_id: "1@notaire.fr", cc: "Marc <MARC@banque.fr>", in_reply_to: "0@notaire.fr")

    email = import_raw(raw, user: @user, mail_account: @account)

    assert_equal ["<1@notaire.fr>", "<0@notaire.fr>"], [email.message_id, email.in_reply_to]
    assert_equal ["claire@notaire.fr", "Claire Notaire"], [email.from_address, email.from_name]
    assert_equal [["lea@gmail.com"], ["marc@banque.fr"]], [email.to_addresses, email.cc_addresses]
    assert_equal "Bonjour,\nveuillez trouver le compromis.", email.body_text
    assert_equal [@user, @account], [email.user, email.mail_account]
    assert_equal "message/rfc822", email.raw.content_type
    assert_equal raw, email.raw.download
  end

  test "stores a mail only once, keeping the mailbox that imported it first" do
    raw = raw_mail(message_id: "1@notaire.fr")
    marc = User.create!(email: "marc@example.com", password: "Password-123!")
    marc_box = marc.mail_accounts.create!(provider: "gmail", address: "marc@gmail.com", status: "active")

    first = import_raw(raw, user: @user, mail_account: @account)
    again = import_raw(raw, user: marc, mail_account: marc_box)

    assert_equal first, again
    assert_equal 1, Email.count
    assert_equal [@user, @account], [again.user, again.mail_account]
  end
end
