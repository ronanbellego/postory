require "test_helper"

class ExtractDocumentTextJobTest < ActiveJob::TestCase
  setup do
    @project = Project.create!(title: "Projet test")
  end

  test "extracts text and queues pending document analyses" do
    document = create_docx

    analysis = document.document_analyses.create!(status: "queued")

    assert_enqueued_with(job: AnalyzeDocumentJob, args: [analysis.id]) do
      ExtractDocumentTextJob.perform_now(document.id)
    end

    document.reload

    assert_equal "completed", document.extraction_status
    assert_includes document.extracted_text, "Compromis de vente"
    assert_includes document.extracted_text, "250 000 euros"
    assert_not_nil document.extracted_at
    assert_nil document.extraction_error
    assert_equal "queued", analysis.reload.status
  end

  test "marks unsupported formats without raising" do
    document = @project.documents.create!(name: "archive.txt")
    document.file.attach(
      io: StringIO.new("contenu"),
      filename: "archive.txt",
      content_type: "text/plain"
    )

    assert_nothing_raised do
      ExtractDocumentTextJob.perform_now(document.id)
    end

    document.reload

    assert_equal "unsupported", document.extraction_status
    assert_equal "Format non pris en charge", document.extraction_error
  end

  test "does not extract a document already being processed" do
    document = create_docx
    document.update!(extraction_status: "processing")

    ExtractDocumentTextJob.perform_now(document.id)

    assert_equal "processing", document.reload.extraction_status
    assert_nil document.extracted_text
  end

  private

  def create_docx
    xml = <<~XML
      <?xml version="1.0"?>
      <w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
        <w:body>
          <w:p><w:r><w:t>Compromis de vente</w:t></w:r></w:p>
          <w:p><w:r><w:t>Prix : 250 000 euros</w:t></w:r></w:p>
        </w:body>
      </w:document>
    XML

    buffer = Zip::OutputStream.write_buffer do |zip|
      zip.put_next_entry("word/document.xml")
      zip.write(xml)
    end

    document = @project.documents.create!(name: "compromis.docx")
    document.file.attach(
      io: StringIO.new(buffer.string),
      filename: "compromis.docx",
      content_type: "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
    )

    document
  end
end
