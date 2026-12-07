module TestMailbox
  # Un PDF d'une page avec quelques lignes de texte, pour les pièces jointes des scénarios (#149) : assez pour qu'un
  # lecteur PDF l'ouvre et que deux versions d'une pièce aient des contenus, donc des empreintes, différents.
  # Texte en Helvetica (WinAnsi) : les accents passent, pas les caractères hors de cet alphabet.
  module Pdf
    module_function

    def render(text)
      stream = page_text(text)
      objects = [
        "<< /Type /Catalog /Pages 2 0 R >>",
        "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
        "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> " \
        "/Contents 5 0 R >>",
        "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>",
        "<< /Length #{stream.bytesize} >>\nstream\n".b + stream + "\nendstream".b
      ]
      assemble(objects.map(&:b))
    end

    # Une ligne de texte par ligne, en partant du haut de la page
    def page_text(text)
      lines = text.to_s.lines.map { |line| "(".b + escape(line.chomp) + ") Tj T*\n".b }
      "BT /F1 12 Tf 72 770 Td 16 TL\n".b + lines.join.b + "ET".b
    end

    def assemble(objects)
      pdf = "%PDF-1.4\n".b
      offsets = objects.each_with_index.map do |object, index|
        offset = pdf.bytesize
        pdf << "#{index + 1} 0 obj\n".b << object << "\nendobj\n".b
        offset
      end
      xref = pdf.bytesize
      pdf << "xref\n0 #{objects.size + 1}\n0000000000 65535 f \n"
      offsets.each { |offset| pdf << format("%010d 00000 n \n", offset) }
      pdf << "trailer\n<< /Size #{objects.size + 1} /Root 1 0 R >>\nstartxref\n#{xref}\n%%EOF\n"
    end

    # Texte en WinAnsi, avec les caractères spéciaux du PDF échappés
    def escape(line)
      line.encode("Windows-1252", invalid: :replace, undef: :replace, replace: "?")
          .b.gsub(/[\\()]/n) { |char| "\\#{char}".b }
    end
  end
end
