# Mots utiles d'une question pour la recherche (#173) : sans les mots vides (articles, pronoms, mots
# interrogatifs, auxiliaires…), qui se trouvent dans presque tous les mails et noieraient les vrais résultats.
# Une seule liste, utilisée par GlobalSearch et par Ai::SearchAssistant (requêtes et choix de l'extrait).
#
#   SearchTerms.extract("Est-ce que tu peux me dire à quelle date le notaire doit signer ?")
#   # => ["date", "notaire", "signer"]
module SearchTerms
  STOP_WORDS = %w[
    a à afin ai aie aient ainsi alors as au aucun aucune aupres auprès aussi autre autres aux avais avait avant avec
    avez avoir avons ayant bah bien bon ca ça car ce ceci cela celle celles celui ces cet cette ceux chaque chez ci
    combien comme comment d da dans de des desquelles desquels deja déjà depuis dit dire dis dois doit donc dont du
    duquel elle elles en encore entre es est et etaient étaient etait était ete été etre être eu eux fait faire fais
    faut il ils j je jusqu jusque l la laquelle le lequel les lesquelles lesquels leur leurs lui m ma mais me meme
    même mes moi mon n ne ni non nos notre nous on ont ou où par parce pas peu peut peux plus pour pourquoi pouvez
    puis qu quand que quel quelle quelles quels qui quoi s sa sans se ses si sien soit son sont sous suis sur t ta
    te tes toi ton tous tout toute toutes tres très tu un une unes uns vers voici voila voilà vos votre vous y
    the of and or to in for is are what when where who which how
  ].to_set.freeze

  MIN_LENGTH = 2

  module_function

  # Les mots utiles d'un texte, en minuscules, sans doublon, dans l'ordre
  def extract(text)
    text.to_s.downcase.scan(/[[:alnum:]]+/).uniq.reject do |word|
      word.length < MIN_LENGTH || STOP_WORDS.include?(word) || STOP_WORDS.include?(fold(word))
    end
  end

  # Minuscules sans accents, caractère pour caractère : les positions restent celles du texte d'origine
  def fold(text)
    text.to_s.downcase.tr("àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ", "aaaaaaceeeeiiiinooooouuuuyyoa")
  end
end
