module TestMailbox
  # Une pièce jointe d'un scénario (#244), fabriquée selon son extension : PDF, document Word ou image PNG
  module Attachment
    module_function

    MIME_TYPES = {
      ".pdf" => "application/pdf",
      ".docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
      ".png" => "image/png"
    }.freeze

    # { mime_type:, content: } pour Mail#attachments ; une autre extension lève Generator::InvalidScenario
    def build(name, text)
      extension = File.extname(name.to_s).downcase
      unless MIME_TYPES.key?(extension)
        raise Generator::InvalidScenario, "pièce jointe « #{name} » : seuls les .pdf, .docx et .png sont prévus"
      end

      { mime_type: MIME_TYPES.fetch(extension), content: content(extension, name, text) }
    end

    def content(extension, name, text)
      case extension
      when ".pdf" then Pdf.render(text)
      when ".docx" then Docx.render(text)
      else Png.render(name)
      end
    end
  end
end
