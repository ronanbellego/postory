require "test_helper"

class DocumentTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Achat appartement")
  end

  test "groups versions under the original document" do
    original = @project.documents.create!(name: "Compromis v1", checksum: "aaa")
    version = @project.documents.create!(name: "Compromis v2", checksum: "bbb", original: original)

    assert_nil original.original
    assert_equal [version], original.versions
  end

  test "rejects the same file twice in a project" do
    @project.documents.create!(name: "Compromis", checksum: "aaa")

    assert_not @project.documents.new(name: "Compromis (copie)", checksum: "aaa").valid?
  end

  test "takes its most recent version as the current one" do
    original = @project.documents.create!(name: "Compromis v1", received_at: Time.zone.parse("2026-10-01"))
    latest = @project.documents.create!(name: "Compromis v3", received_at: Time.zone.parse("2026-11-01"),
                                        original: original)
    @project.documents.create!(name: "Compromis v2", received_at: Time.zone.parse("2026-10-15"), original: original)

    assert_equal latest, original.reload.current_version
    assert_equal 3, original.version_count
    assert_equal ["Compromis v1", "Compromis v2", "Compromis v3"], original.history.map(&:name)
  end

  test "is its own current version when it has no other version" do
    document = @project.documents.create!(name: "Diagnostic")

    assert_equal document, document.current_version
    assert_equal 1, document.version_count
  end

  test "compares names without extension, case, accents, underscores or dashes" do
    key = Document.name_key("Compromis de vente.pdf")

    assert_equal "compromis de vente", key
    assert_equal key, Document.name_key("  compromis_de_vente.PDF ")
    assert_equal key, Document.name_key("Compromis-de  vente")
    assert_equal Document.name_key("Diagnostic énergétique.pdf"), Document.name_key("diagnostic energetique.pdf")
    assert_not_equal key, Document.name_key("Compromis signé.pdf")
    assert_nil Document.name_key("")
    assert_nil Document.name_key(nil)
  end

  test "groups two documents of the same name received at different dates" do
    piece = @project.documents.create!(name: "Compromis de vente.pdf", received_at: Time.zone.parse("2026-10-01"))
    latest = @project.documents.create!(name: "compromis_de_vente.PDF", received_at: Time.zone.parse("2026-11-01"))

    assert_equal piece, latest.original
    assert_equal [piece], @project.documents.pieces.to_a
    assert_equal [piece, latest], piece.reload.history
    assert_equal latest, piece.current_version
  end

  test "joins the piece when the name is the one of a later version" do
    piece = @project.documents.create!(name: "Compromis (projet).pdf")
    @project.documents.create!(name: "Compromis (corrigé).pdf", original: piece)
    third = @project.documents.create!(name: "Compromis (corrigé).pdf")

    assert_equal piece, third.original
    assert_equal 3, piece.reload.version_count
  end

  test "keeps a document of another name as a new piece" do
    @project.documents.create!(name: "Compromis de vente.pdf")
    other = @project.documents.create!(name: "Compromis signé.pdf")

    assert_nil other.original
    assert_equal 2, @project.documents.pieces.count
  end

  test "does not group documents without a name" do
    @project.documents.create!(name: nil)
    other = @project.documents.create!(name: "")

    assert_nil other.original
  end

  test "does not group documents of the same name in two projects" do
    other_project = Project.create!(title: "Succession Martin")
    other_project.documents.create!(name: "Compromis de vente.pdf")
    document = @project.documents.create!(name: "Compromis de vente.pdf")

    assert_nil document.original
  end

  test "keeps the piece given explicitly" do
    @project.documents.create!(name: "Compromis de vente.pdf")
    chosen = @project.documents.create!(name: "Avant-contrat.pdf")
    version = @project.documents.create!(name: "Compromis de vente.pdf", original: chosen)

    assert_equal chosen, version.original
  end

  test "takes the file type and the tag of its piece when it has none" do
    @project.documents.create!(name: "Offre de prêt.pdf", file_type: "pdf", tag: "offre de prêt")
    plain = @project.documents.create!(name: "Offre de prêt.pdf", checksum: "plain")
    tagged = @project.documents.create!(name: "Offre de prêt.pdf", checksum: "tagged", file_type: "image",
                                        tag: "justificatif")

    assert_equal %w[pdf offre\ de\ prêt], [plain.file_type, plain.tag]
    assert_equal %w[image justificatif], [tagged.file_type, tagged.tag]
  end

  test "keeps the first piece received, an older version arriving later becoming the v1" do
    piece = @project.documents.create!(name: "Compromis de vente.pdf", received_at: Time.zone.parse("2026-11-01"))
    older = @project.documents.create!(name: "Compromis de vente.pdf", received_at: Time.zone.parse("2026-10-01"))

    assert_equal piece, older.original
    assert_equal [older, piece], piece.reload.history
    assert_equal piece, piece.current_version
  end

  test "rejects a piece of another project" do
    other_piece = Project.create!(title: "Succession Martin").documents.create!(name: "Testament.pdf")
    document = @project.documents.new(name: "Testament.pdf", original: other_piece)

    assert_not document.valid?
    assert_includes document.errors[:original], "doit appartenir au même projet"
  end

  test "rejects a version as the piece of another version" do
    piece = @project.documents.create!(name: "Compromis v1")
    version = @project.documents.create!(name: "Compromis v2", original: piece)
    document = @project.documents.new(name: "Compromis v3", original: version)

    assert_not document.valid?
    assert_includes document.errors[:original], "doit être la première version de la pièce"
  end

  test "rejects a document as its own piece" do
    document = @project.documents.create!(name: "Diagnostic")
    document.original = document

    assert_not document.valid?
    assert_includes document.errors[:original], "ne peut pas être le document lui-même"
  end

  test "attaches a file" do
    document = @project.documents.create!(name: "Diagnostic")
    document.file.attach(io: StringIO.new("%PDF-1.4"), filename: "diagnostic.pdf", content_type: "application/pdf")

    assert document.file.attached?
  end

  test "takes its current version among the accepted ones, or among the pending ones before any is accepted (#172)" do
    original = @project.documents.create!(name: "Compromis v1", received_at: Time.zone.parse("2026-10-01"),
                                          status: "pending")
    refused = @project.documents.create!(name: "Compromis v2", received_at: Time.zone.parse("2026-10-15"),
                                         original:, status: "rejected")

    assert_equal [original], original.reload.history
    assert_empty Document.in_library

    accepted = @project.documents.create!(name: "Compromis v3", received_at: Time.zone.parse("2026-11-01"), original:)
    assert_equal [accepted], original.reload.history
    assert_equal accepted, original.current_version
    assert_not_includes original.history, refused
    assert_equal [original], Document.in_library.to_a
  end

  test "accepts only the known statuses (#172)" do
    assert_not @project.documents.new(name: "Compromis", status: "maybe").valid?
  end
end
