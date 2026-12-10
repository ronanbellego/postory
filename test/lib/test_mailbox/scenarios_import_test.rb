require "test_helper"

# Les mails du jeu de test (#149), passés à l'import Gmail de l'application par un faux service : sans Google, on
# vérifie qu'ils remplissent les projets comme prévu (fils, pièces en deux versions, contacts, mail dans deux projets)
class TestMailbox::ScenariosImportTest < ActiveSupport::TestCase
  LABELS = { "Postory-test/Achat appartement Brest" => "Label_A", "Postory-test/Succession Le Bihan" => "Label_S" }.freeze

  setup do
    @dir = Pathname(Dir.mktmpdir("test_mailbox"))
    @lea = User.create!(email: "lea.test@example.com", password: "Password-123!")
    @box = @lea.mail_accounts.create!(provider: "gmail", address: @lea.email, status: "active")
    @flat = project("Achat appartement", "Label_A")
    @estate = project("Succession", "Label_S")
    scenarios = Dir[Rails.root.join("lib/test_mailbox/scenarios/*.yml")]
    manifest = JSON.parse(File.read(TestMailbox::Generator.new(scenarios:, out_dir: @dir, mailbox: @lea.email).call))
    threads = manifest.group_by { |entry| entry["message_id"][/\A[a-z_]+\.\d+/] }
    @service = FakeGmailService.new(threads.transform_values do |entries|
      entries.map do |entry|
        { id: entry["message_id"], label_ids: entry["labels"].map { |name| LABELS.fetch(name) },
          raw: File.binread(@dir.join(entry["file"])) }
      end
    end)
  end

  teardown { FileUtils.rm_rf(@dir) }

  test "fills both projects from their labels, with the shared mails in both" do
    import_all

    assert_equal 37, @flat.emails.count # 36 mails du scénario, plus le mail de la succession sous deux libellés
    assert_equal 14, @estate.emails.count
    assert_equal 36 + 12, Email.count
    shared = @flat.emails.where("subject LIKE ? OR subject LIKE ?", "%Rendez-vous à l'étude%", "%vos deux dossiers")
    assert_equal 3, shared.count # le fil de deux mails de l'achat, le mail de la succession
    assert_equal shared.ids.sort, @estate.emails.where(id: shared.ids).ids.sort
  end

  test "keeps the two versions of a piece sent twice under the same name" do
    import_all

    piece = @flat.documents.pieces.find_by!(name: "compromis.pdf")
    assert_equal 2, piece.version_count
    estate_piece = @estate.documents.pieces.find_by!(name: "attestation-devolution.pdf")
    assert_operator estate_piece.version_count, :>=, 2
  end

  test "files the Word document and the images, and reads the text of the Word document (#244)" do
    import_all

    assert_equal %w[png png png], @flat.documents.where("name LIKE ?", "%.png").pluck(:file_type)
    word = @flat.documents.find_by!(name: "etat-date-lot-12.docx")
    assert_equal "docx", word.file_type
    assert_includes DocumentTextExtractor.new(word).call, "quote-part du lot 12 de 2 940 €"
  end

  test "lists the interlocutors in the directory, the one in copy only included, without the test mailbox" do
    import_all

    addresses = @flat.contacts.pluck(:address)
    assert_includes addresses, "sophie.riou@etude-legall.example.org"
    assert_includes addresses, "julien.morvan@lilas-immobilier.example.com"
    assert_not_includes addresses, @lea.email
    assert_includes @estate.contacts.pluck(:address), "maud.lebihan@example.net"
  end

  test "imports nothing new the second time" do
    import_all

    assert_no_difference "Email.count" do
      import_all
    end
  end

  private

  def project(title, label_id)
    Project.create!(title:).tap do |project|
      project.memberships.create!(user: @lea, role: "owner")
      project.project_labels.create!(mail_account: @box, gmail_label_id: label_id, name: title)
    end
  end

  def import_all
    ProjectLabel.find_each do |label|
      GmailLabelImporter.new(label, connection: GmailConnection.new(@box, service: @service)).call
    end
  end
end
