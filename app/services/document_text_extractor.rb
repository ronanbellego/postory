require "pdf/reader"
require "zip"
require "nokogiri"

class DocumentTextExtractor
  MAX_FILE_SIZE = 25.megabytes
  MAX_EXTRACTED_CHARS = 500_000
  MAX_DOCX_XML_SIZE = 10.megabytes

  class UnsupportedFormat < StandardError; end
  class FileTooLarge < StandardError; end

  def initialize(document)
    @document = document
  end

  def call
    raise UnsupportedFormat, "Fichier absent" unless @document.file.attached?

    blob = @document.file.blob
    raise FileTooLarge if blob.byte_size > MAX_FILE_SIZE

    normalize(extract(extension(blob.filename.to_s), @document.file.download)).first(MAX_EXTRACTED_CHARS)
  end

  private

  def extract(extension, content)
    case extension
    when "pdf" then extract_pdf(content)
    when "docx" then extract_docx(content)
    else raise UnsupportedFormat
    end
  end

  def extension(filename)
    File.extname(filename).delete_prefix(".").downcase
  end

  def extract_pdf(content)
    reader = PDF::Reader.new(StringIO.new(content))

    reader.pages.each_with_index.map do |page, index|
      "[PAGE #{index + 1}]\n#{page.text}"
    end.join("\n\n")
  end

  # Le texte de word/document.xml, un paragraphe par ligne ; le XML est lu sans accès réseau et avec une taille
  # plafonnée (une archive peut cacher un très gros fichier)
  # (open_buffer renvoie l'archive, pas la valeur du bloc)
  def extract_docx(content)
    text = nil
    Zip::File.open_buffer(StringIO.new(content)) do |archive|
      text = paragraphs(Nokogiri::XML(document_xml(archive), &:nonet))
    end
    text
  end

  def document_xml(archive)
    entry = archive.find_entry("word/document.xml")
    raise UnsupportedFormat, "Document Word invalide" unless entry
    raise FileTooLarge if entry.size > MAX_DOCX_XML_SIZE

    xml = entry.get_input_stream.read(MAX_DOCX_XML_SIZE + 1)
    raise FileTooLarge if xml.bytesize > MAX_DOCX_XML_SIZE

    xml
  end

  def paragraphs(xml_document)
    xml_document.xpath("//*[local-name()='p']").map do |paragraph|
      paragraph.xpath(".//*[local-name()='t']").map(&:text).join
    end.join("
")
  end

  def normalize(text)
    text.to_s
        .encode("UTF-8", invalid: :replace, undef: :replace, replace: "")
        .gsub("\u0000", "")
        .gsub(/[ \t]+\n/, "\n")
        .gsub(/\n{3,}/, "\n\n")
        .strip
  end
end
