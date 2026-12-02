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

  test "attaches a file" do
    document = @project.documents.create!(name: "Diagnostic")
    document.file.attach(io: StringIO.new("%PDF-1.4"), filename: "diagnostic.pdf", content_type: "application/pdf")

    assert document.file.attached?
  end
end
