require "test_helper"

# Mots utiles d'une question (#173)
class SearchTermsTest < ActiveSupport::TestCase
  test "keeps the useful words of a question, in order, without the empty ones" do
    assert_equal %w[date notaire signer],
                 SearchTerms.extract("Est-ce que tu peux me dire à quelle date le notaire doit signer ?")
    assert_equal %w[dépôt garantie], SearchTerms.extract("Quel est le montant du dépôt de garantie ?") - ["montant"]
    assert_empty SearchTerms.extract("Et lesquels ?")
  end

  test "folds accents without moving the positions of the text" do
    text = "Échéance du dépôt"

    assert_equal "echeance du depot", SearchTerms.fold(text)
    assert_equal text.length, SearchTerms.fold(text).length
  end
end
