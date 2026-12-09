require "test_helper"

class AccountEraserTest < ActiveSupport::TestCase
  include ReadingTestHelper

  setup do
    @lea = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @marc = User.create!(email: "marc@example.com", password: "Password-123!", confirmed_at: Time.current)
  end

  test "erases the projects of which the user is the only member, and the account" do
    alone = reading_project(@lea)
    email = thread_mail(alone, "<1@n.fr>", sent_at: 1.day.ago)

    erase(@lea)

    assert_not User.exists?(@lea.id)
    assert_not Project.exists?(alone.id)
    assert_not Email.exists?(email.id)
  end

  test "leaves a shared project to its other members, with its mails, and hands over the ownership" do
    shared = reading_project(@lea)
    shared.memberships.create!(user: @marc, role: "member")
    email = thread_mail(shared, "<1@n.fr>", sent_at: 1.day.ago)

    erase(@lea)

    assert Project.exists?(shared.id)
    assert_equal [[@marc.id, "owner"]], shared.memberships.reload.pluck(:user_id, :role)
    assert_equal @marc, email.reload.user
    assert_equal [email], shared.emails.to_a
  end

  test "erases a mail that the shared project had removed instead of handing it over (revue de #208)" do
    shared = reading_project(@lea)
    shared.memberships.create!(user: @marc, role: "owner")
    removed = thread_mail(shared, "<retire@n.fr>", sent_at: 1.day.ago)
    shared.project_emails.find_by!(email: removed).update!(removed_at: Time.current)

    erase(@lea)

    assert_not Email.exists?(removed.id)
  end

  test "unlinks the Gmail mailboxes at Google and removes them" do
    account = @lea.mail_accounts.create!(provider: "gmail", address: "lea@gmail.com", status: "active",
                                         refresh_token: "jeton")
    revoked = []

    erase(@lea, revoker: lambda { |token|
      revoked << token
      Net::HTTPOK.new("1.1", "200", "OK")
    })

    assert_equal ["jeton"], revoked
    assert_not MailAccount.exists?(account.id)
  end

  private

  def erase(user, revoker: ->(_) { Net::HTTPOK.new("1.1", "200", "OK") })
    AccountEraser.new(user, revoker:).call
  end
end
