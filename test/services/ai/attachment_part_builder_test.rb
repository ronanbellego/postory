require "test_helper"

module Ai
  class AttachmentPartBuilderTest < ActiveSupport::TestCase
    setup do
      @project = Project.create!(title: "Achat appartement")
      @builder = AttachmentPartBuilder.new
      @document = @project.documents.create!(name: "piece")
    end

    test "builds a PDF input file with its manifest" do
      attach_file("document.pdf", "application/pdf", "%PDF-1.4")

      result = @builder.call(@document, remaining_bytes: 1_000)

      assert_equal 8, result[:bytes]
      assert_equal(
        {
          type: "input_file",
          filename: "document.pdf",
          file_data: "data:application/pdf;base64,JVBERi0xLjQ=",
          detail: "auto"
        },
        result[:part]
      )
      assert_equal "application/pdf", result.dig(:manifest, :content_type)
      assert_equal 8, result.dig(:manifest, :byte_size)
    end

    test "builds an image input with its data URL" do
      attach_file("photo.png", "image/png", "image-data")

      result = @builder.call(@document, remaining_bytes: 1_000)

      assert_equal(
        {
          type: "input_image",
          image_url: "data:image/png;base64,aW1hZ2UtZGF0YQ==",
          detail: "auto"
        },
        result[:part]
      )
      assert_equal "image/png", result.dig(:manifest, :content_type)
    end

    test "omits a document without an attached file" do
      result = @builder.call(@document, remaining_bytes: 1_000)

      assert_equal 0, result[:bytes]
      assert_equal(
        { document_id: @document.id, reason: "file_not_attached" },
        result[:omitted]
      )
      assert_nil result[:part]
    end

    test "omits an unsupported file type" do
      attach_file("archive.zip", "application/zip", "archive")

      result = @builder.call(@document, remaining_bytes: 1_000)

      assert_equal(
        { document_id: @document.id, reason: "unsupported_file_type" },
        result[:omitted]
      )
      assert_nil result[:part]
    end

    test "omits a file exceeding the remaining size limit" do
      attach_file("document.pdf", "application/pdf", "%PDF-1.4")

      result = @builder.call(@document, remaining_bytes: 2)

      assert_equal 0, result[:bytes]
      assert_equal(
        { document_id: @document.id, reason: "request_size_limit" },
        result[:omitted]
      )
      assert_nil result[:part]
    end

    private

    def attach_file(filename, content_type, content)
      @document.file.attach(
        io: StringIO.new(content),
        filename: filename,
        content_type: content_type
      )
    end
  end
end
