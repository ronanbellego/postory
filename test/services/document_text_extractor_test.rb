require "test_helper"

class DocumentTextExtractorTest < ActiveSupport::TestCase
  setup do
    @project = Project.create!(title: "Projet test")
  end

  test "extracts text from a DOCX document" do
    xml = <<~XML
      <?xml version="1.0"?>
      <w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
        <w:body>
          <w:p><w:r><w:t>Première pièce</w:t></w:r></w:p>
          <w:p><w:r><w:t>Montant : 250 000 euros</w:t></w:r></w:p>
        </w:body>
      </w:document>
    XML

    buffer = Zip::OutputStream.write_buffer do |zip|
      zip.put_next_entry("word/document.xml")
      zip.write(xml)
    end

    document = @project.documents.create!(name: "offre.docx")
    document.file.attach(
      io: StringIO.new(buffer.string),
      filename: "offre.docx",
      content_type: "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
    )

    result = DocumentTextExtractor.new(document).call

    assert_includes result, "Première pièce"
    assert_includes result, "250 000 euros"
  end

  test "rejects unsupported formats" do
    document = @project.documents.create!(name: "archive.txt")
    document.file.attach(
      io: StringIO.new("contenu"),
      filename: "archive.txt",
      content_type: "text/plain"
    )

    assert_raises(DocumentTextExtractor::UnsupportedFormat) do
      DocumentTextExtractor.new(document).call
    end
  end

  test "rejects documents without an attached file" do
    document = @project.documents.create!(name: "absent.pdf")

    assert_raises(DocumentTextExtractor::UnsupportedFormat) do
      DocumentTextExtractor.new(document).call
    end
  end
end
