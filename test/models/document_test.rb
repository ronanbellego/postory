require "test_helper"

class DocumentTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Achat appartement", inbound_token: "token-1")
  end

  test "groups versions under the original document" do
    original = @project.documents.create!(name: "Compromis v1", checksum: "aaa")
    version = @project.documents.create!(name: "Compromis v2", checksum: "bbb", original: original)

    assert_nil original.original
    assert_equal [version], original.versions
  end

  test "attaches a file" do
    document = @project.documents.create!(name: "Diagnostic")
    document.file.attach(io: StringIO.new("%PDF-1.4"), filename: "diagnostic.pdf", content_type: "application/pdf")

    assert document.file.attached?
  end
end
