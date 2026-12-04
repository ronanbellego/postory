# Texte lisible tiré du HTML d'un mail : les paragraphes et les retours à la ligne deviennent des sauts de ligne,
# puis Nokogiri garde le texte (balises retirées, entités comme &nbsp; décodées). Utilisé par EmailParser.
module HtmlText
  def self.call(html)
    text = html.gsub(%r{<br\s*/?>}i, "\n").gsub(%r{</(p|div|li|tr|h\d)>}i, "\n\n")
    Nokogiri::HTML5.fragment(text).text.gsub(/[ \t]+/, " ").gsub(/ *\n */, "\n").gsub(/\n{3,}/, "\n\n")
  end
end
