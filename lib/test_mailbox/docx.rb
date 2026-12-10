require "zip"

module TestMailbox
  # Un document Word (.docx) minimal, un paragraphe par ligne de texte, pour les pièces jointes des scénarios (#244) :
  # l'extraction de texte de l'application (DocumentTextExtractor, #173) le lit comme un vrai document.
  module Docx
    module_function

    CONTENT_TYPES = <<~XML.freeze
      <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
      <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
        <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
        <Default Extension="xml" ContentType="application/xml"/>
        <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
      </Types>
    XML

    RELATIONSHIPS = <<~XML.freeze
      <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
      <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
        <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
      </Relationships>
    XML

    def render(text)
      buffer = Zip::OutputStream.write_buffer(StringIO.new) do |zip|
        { "[Content_Types].xml" => CONTENT_TYPES, "_rels/.rels" => RELATIONSHIPS,
          "word/document.xml" => document_xml(text) }.each do |name, content|
          zip.put_next_entry(name)
          zip.write(content)
        end
      end
      buffer.string.b
    end

    def document_xml(text)
      paragraphs = text.to_s.lines.map do |line|
        %(<w:p><w:r><w:t xml:space="preserve">#{line.chomp.encode(xml: :text)}</w:t></w:r></w:p>)
      end
      <<~XML
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>#{paragraphs.join}</w:body></w:document>
      XML
    end
  end
end
