require "zlib"

module TestMailbox
  # Une image PNG unie, pour les photos et les plans des scénarios (#244) : un fichier que tout lecteur d'images ouvre.
  # La couleur vient du nom du fichier, pour que deux images du même mail ne soient pas identiques.
  module Png
    module_function

    WIDTH = 320
    HEIGHT = 200

    def render(name)
      color = Zlib.crc32(name.to_s).to_s(16).rjust(8, "0")[0, 6].scan(/../).map { |hex| (hex.to_i(16) / 2) + 96 }
      row = "\x00".b + (color.pack("C3") * WIDTH)
      header = [WIDTH, HEIGHT, 8, 2, 0, 0, 0].pack("NNCCCCC")
      "\x89PNG\r\n\x1A\n".b + chunk("IHDR", header) + chunk("IDAT", Zlib::Deflate.deflate(row * HEIGHT)) +
        chunk("IEND", "".b)
    end

    def chunk(type, data)
      [data.bytesize].pack("N") + type.b + data + [Zlib.crc32(type + data)].pack("N")
    end
  end
end
