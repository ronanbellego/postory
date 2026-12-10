require "test_helper"

class EmailEraserTest < ActiveSupport::TestCase
  include ReadingTestHelper

  setup do
    @project = reading_project
    @user = @project.memberships.first.user
    @email = thread_mail(@project, "<compromis@n.fr>", sent_at: 2.days.ago)
  end

  test "erases a mail and everything it brought to the project, but keeps the tasks" do
    @email.raw.attach(io: StringIO.new("brut"), filename: "1.eml", content_type: "message/rfc822")
    piece = @project.documents.create!(name: "Compromis.pdf", email: @email)
    piece.file.attach(io: StringIO.new("pdf"), filename: "Compromis.pdf", content_type: "application/pdf")
    suggestion_for(@project, @email)
    task = @project.events.create!(kind: "task", title: "Signer", status: "open", email: @email)
    contact = @project.contacts.find_by!(address: "claire@notaire.fr")

    assert_equal 1, erase(@email)

    assert_not Email.exists?(@email.id)
    assert_not Document.exists?(piece.id)
    assert_empty @project.suggestions
    assert_empty @project.email_analyses
    assert_not Contact.exists?(contact.id)
    assert_nil task.reload.email_id
    assert ErasedMessage.erased?("<compromis@n.fr>", @user)
    assert_not ActiveStorage::Attachment.exists?(record_type: "Email", record_id: @email.id)
  end

  test "removes the excerpts of the erased mail from the sources of the search assistant" do
    conversation = @user.search_conversations.create!(title: "Prêt")
    answer = conversation.search_messages.create!(role: "assistant", content: "Le compromis est signé.",
                                                  sources: [{ "source_id" => "email:#{@email.id}", "excerpt" => "…" },
                                                            { "source_id" => "email:0", "excerpt" => "…" }])

    erase(@email)

    assert_equal ["email:0"], answer.reload.sources.pluck("source_id")
  end

  test "only takes the mail out of the project when another project keeps it" do
    other = Project.create!(title: "Succession")
    other.memberships.create!(user: @user, role: "owner")
    other.project_emails.create!(email: @email, source: "label")
    @project.documents.create!(name: "Compromis.pdf", email: @email)
    kept = other.documents.create!(name: "Compromis.pdf", email: @email)

    assert_equal 0, erase(@email)

    assert Email.exists?(@email.id)
    assert_empty @project.reload.emails
    assert_equal [@email], other.emails.to_a
    assert Document.exists?(kept.id)
    assert_not ErasedMessage.erased?("<compromis@n.fr>", @user)
    # Le rattachement reste, retiré : un nouvel import du libellé ne remet pas le mail dans le projet (revue de #208)
    assert @project.project_emails.find_by!(email: @email).removed_at
    assert_not EmailAttacher.new(@email, @project, source: "label").call
    assert_empty @project.reload.emails
  end

  test "erases the mail everywhere when the other projects had removed it" do
    other = Project.create!(title: "Succession")
    other.project_emails.create!(email: @email, source: "label", removed_at: 1.day.ago)
    leftover = other.documents.create!(name: "Compromis.pdf", email: @email)

    assert_equal 1, erase(@email)

    assert_not Email.exists?(@email.id)
    assert_not Document.exists?(leftover.id)
  end

  test "makes the next version the piece when the erased mail brought the first one" do
    reply = thread_mail(@project, "<v2@n.fr>", sent_at: 1.day.ago)
    piece = @project.documents.create!(name: "Compromis.pdf", email: @email, tag: "contrat et acte", received_at: 2.days.ago)
    v2 = @project.documents.create!(name: "Compromis v2.pdf", email: reply, original: piece, received_at: 1.day.ago)
    v3 = @project.documents.create!(name: "Compromis v3.pdf", original: piece, received_at: Time.current)

    erase(@email)

    assert_nil v2.reload.original_id
    assert_equal v2.id, v3.reload.original_id
    assert_equal [v2], @project.documents.pieces.to_a
  end

  test "keeps a contact who still writes in another mail or is named in a task" do
    other_mail = Email.create!(user: @user, message_id: "<autre@n.fr>", from_address: "claire@notaire.fr", subject: "Acte")
    @project.project_emails.create!(email: other_mail, source: "label")
    claire = @project.contacts.find_by!(address: "claire@notaire.fr")
    @email.update!(to_addresses: ["marc@banque.fr"])
    marc = @project.contacts.create!(name: "Marc", address: "marc@banque.fr")
    @project.events.create!(kind: "task", title: "Appeler Marc", status: "open", contact: marc)

    erase(@email)

    assert Contact.exists?(claire.id)
    assert Contact.exists?(marc.id)
  end

  test "is not imported again from Gmail once erased" do
    erase(@email)

    assert_no_difference -> { Email.count } do
      assert_nil EmailImporter.new(parsed_compromis, raw: "brut", user: @user).call
    end
  end

  test "blocks the mail only for the users who had received it, not for another account (revue de #208)" do
    colleague = User.create!(email: "collegue@example.com", password: "Password-123!", confirmed_at: Time.current)
    box = colleague.mail_accounts.create!(provider: "gmail", address: "collegue@gmail.com", status: "active")
    @email.mailbox_messages.create!(mail_account: box, gmail_message_id: "m1", gmail_thread_id: "t1")
    stranger = User.create!(email: "autre@example.com", password: "Password-123!", confirmed_at: Time.current)

    erase(@email)

    assert ErasedMessage.erased?("<compromis@n.fr>", @user)
    assert ErasedMessage.erased?("<compromis@n.fr>", colleague)
    assert_not ErasedMessage.erased?("<compromis@n.fr>", stranger)
    assert_nil EmailImporter.new(parsed_compromis, raw: "brut", user: colleague).call
    assert_difference -> { Email.count }, 1 do
      assert EmailImporter.new(parsed_compromis, raw: "brut", user: stranger).call
    end
  end

  private

  def parsed_compromis
    Struct.new(:attributes).new({ message_id: "<compromis@n.fr>", from_address: "claire@notaire.fr" })
  end

  def erase(*emails)
    EmailEraser.new(@project, emails).call
  end
end
