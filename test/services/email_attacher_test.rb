require "test_helper"

class EmailAttacherTest < ActiveSupport::TestCase
  include GmailTestHelper

  setup do
    @user = User.create!(email: "lea@gmail.com", password: "Password-123!")
    @project = Project.create!(title: "Achat appartement")
    @project.memberships.create!(user: @user, role: "owner")
  end

  test "attaches the mail, files its attachments (not its inline logo) in the library and creates its contacts" do
    raw = raw_mail(message_id: "1@notaire.fr", attachments: { "Compromis de vente.pdf" => "%PDF-1 v1" },
                   inline_logo: true)
    email = import_raw(raw, user: @user)

    assert EmailAttacher.new(email, @project, source: "label", added_by: @user).call

    link = @project.project_emails.sole
    assert_equal [email, "label", @user], [link.email, link.source, link.added_by]
    document = @project.documents.sole
    assert_equal ["Compromis de vente.pdf", "pdf", email, email.sent_at], [document.name, document.file_type,
                                                                            document.email, document.received_at]
    assert_equal "%PDF-1 v1", document.file.download
    assert_equal ["claire@notaire.fr"], @project.contacts.pluck(:address)
    # La pièce attend une validation avant la Bibliothèque (#172) ; le contact entre dans l'Annuaire (#253)
    assert_equal %w[pending accepted], [document.status, @project.contacts.sole.status]
  end

  test "makes a new version of a piece that comes again under the same name" do
    first = import_raw(raw_mail(message_id: "1@n.fr", attachments: { "Compromis.pdf" => "v1" }), user: @user)
    second = import_raw(raw_mail(message_id: "2@n.fr", attachments: { "compromis.PDF" => "v2" }), user: @user)

    EmailAttacher.new(first, @project, source: "label").call
    EmailAttacher.new(second, @project, source: "label").call

    piece = @project.documents.pieces.sole
    assert_equal %w[v1 v2], piece.history.map { |document| document.file.download }
  end

  test "does not file twice the same file, nor attach twice the same mail" do
    raw = raw_mail(message_id: "1@n.fr", attachments: { "Plan.pdf" => "plan" })
    email = import_raw(raw, user: @user)
    copy = import_raw(raw_mail(message_id: "2@n.fr", attachments: { "Plan (copie).pdf" => "plan" }), user: @user)

    assert EmailAttacher.new(email, @project, source: "label").call
    assert_not EmailAttacher.new(email, @project, source: "label").call
    assert EmailAttacher.new(copy, @project, source: "label").call

    assert_equal 2, @project.project_emails.count
    assert_equal ["Plan.pdf"], @project.documents.pluck(:name)
  end

  test "never attaches again a mail removed by hand" do
    email = import_raw(raw_mail(message_id: "1@n.fr"), user: @user)
    @project.project_emails.create!(email:, removed_at: Time.current)

    assert_not EmailAttacher.new(email, @project, source: "label").call
    assert_empty @project.emails
  end

  test "reads the attachments from the stored .eml when no decoded mail is given" do
    email = import_raw(raw_mail(message_id: "1@n.fr", attachments: { "Plan.pdf" => "plan" }), user: @user)

    EmailAttacher.new(Email.find(email.id), @project, source: "file").call

    assert_equal ["Plan.pdf"], @project.documents.pluck(:name)
  end
end
