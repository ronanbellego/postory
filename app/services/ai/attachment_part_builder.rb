require "base64"

module Ai
  class AttachmentPartBuilder
    IMAGE_TYPES = %w[image/jpeg image/png image/gif image/webp].freeze

    FILE_TYPES = %w[
      application/pdf application/msword application/rtf text/rtf
      application/vnd.oasis.opendocument.text
      application/vnd.openxmlformats-officedocument.wordprocessingml.document
      application/vnd.ms-powerpoint
      application/vnd.openxmlformats-officedocument.presentationml.presentation
      application/vnd.ms-excel
      application/vnd.openxmlformats-officedocument.spreadsheetml.sheet
      text/csv application/csv text/tsv text/plain text/markdown
      application/json text/xml application/xml message/rfc822
    ].freeze

    MIME_BY_EXTENSION = {
      "pdf" => "application/pdf",
      "docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
      "doc" => "application/msword",
      "odt" => "application/vnd.oasis.opendocument.text",
      "xlsx" => "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
      "xls" => "application/vnd.ms-excel",
      "pptx" => "application/vnd.openxmlformats-officedocument.presentationml.presentation",
      "ppt" => "application/vnd.ms-powerpoint",
      "txt" => "text/plain",
      "md" => "text/markdown",
      "csv" => "text/csv",
      "tsv" => "text/tsv",
      "json" => "application/json",
      "xml" => "application/xml",
      "eml" => "message/rfc822",
      "rtf" => "application/rtf",
      "png" => "image/png",
      "jpg" => "image/jpeg",
      "jpeg" => "image/jpeg",
      "webp" => "image/webp",
      "gif" => "image/gif"
    }.freeze

    def call(document, remaining_bytes:)
      return omitted(document, "file_not_attached") unless document.file.attached?

      blob = document.file.blob
      mime = content_type(blob)

      return omitted(document, "unsupported_file_type") unless supported?(mime)
      return omitted(document, "request_size_limit") if blob.byte_size > remaining_bytes

      build_result(document, blob, mime)
    end

    private

    def build_result(document, blob, mime)
      data_url = "data:#{mime};base64,#{Base64.strict_encode64(blob.download)}"

      {
        part: build_part(blob, mime, data_url),
        bytes: blob.byte_size,
        manifest: attachment_manifest(document, blob, mime)
      }
    end

    def attachment_manifest(document, blob, mime)
      {
        document_id: document.id,
        filename: blob.filename.to_s,
        content_type: mime,
        byte_size: blob.byte_size
      }
    end

    def content_type(blob)
      mime = blob.content_type.to_s.downcase
      return mime unless mime.blank? || mime == "application/octet-stream"

      extension = File.extname(blob.filename.to_s).delete_prefix(".").downcase
      MIME_BY_EXTENSION[extension]
    end

    def supported?(mime)
      IMAGE_TYPES.include?(mime) || FILE_TYPES.include?(mime)
    end

    def build_part(blob, mime, data_url)
      return image_part(data_url) if IMAGE_TYPES.include?(mime)

      file_part(blob, mime, data_url)
    end

    def image_part(data_url)
      { type: "input_image", image_url: data_url, detail: "auto" }
    end

    def file_part(blob, mime, data_url)
      part = {
        type: "input_file",
        filename: blob.filename.to_s,
        file_data: data_url
      }
      part[:detail] = "auto" if mime == "application/pdf"
      part
    end

    def omitted(document, reason)
      {
        bytes: 0,
        omitted: { document_id: document.id, reason: reason }
      }
    end
  end
end
