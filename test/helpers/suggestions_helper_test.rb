require "test_helper"

class SuggestionsHelperTest < ActionView::TestCase
  test "labels kinds and statuses in French" do
    suggestion = Suggestion.new(kind: "task", status: "accepted", payload: {})

    assert_equal "Tâche", suggestion_kind_label(suggestion)
    assert_equal "Acceptée", suggestion_status_label(suggestion)
    assert_equal "Tâche", suggestion_title(suggestion)
  end

  test "dates a decision and says what it changed (#175)" do
    time = Time.zone.local(2026, 12, 8, 14, 5)
    accepted = Suggestion.new(kind: "task", status: "accepted", updated_at: time)
    rejected = Suggestion.new(kind: "document", status: "rejected", updated_at: time)

    assert_equal "le 8 déc. 2026 à 14 h 05 · ajoutée à la Timeline", suggestion_decision(accepted)
    assert_equal "le 8 déc. 2026 à 14 h 05", suggestion_decision(rejected)
  end

  test "says when the user corrected the suggestion before accepting it (#40)" do
    corrected = Suggestion.new(kind: "task", status: "accepted",
                               payload: { "title" => "Signer", "corrections" => { "title" => "Signer l'acte" } })

    assert_equal "Signer l'acte", suggestion_title(corrected)
    assert_equal "modifiée puis ajoutée à la Timeline", suggestion_outcome(corrected)
  end

  test "says what accepting a suggestion does, in the words of its view (#175)" do
    task = Suggestion.new(kind: "task", status: "accepted", payload: { "title" => "Signer" })
    cited = Suggestion.new(kind: "document", status: "accepted", payload: { "filename" => "offre.pdf" })
    attached = Suggestion.new(kind: "document", status: "accepted", document: Document.new(id: 1, name: "DPE.pdf"))

    assert_equal ["Ajouter à la Timeline", "Accepter", "Ajouter à la Bibliothèque"],
                 [task, cited, attached].map { |s| suggestion_accept_label(s) }
    assert_equal "« Signer » a été ajoutée à la Timeline.", suggestion_accepted_notice(task)
    assert_equal "« offre.pdf » a été acceptée.", suggestion_accepted_notice(cited)
    assert_equal "« DPE.pdf » a été classée dans la Bibliothèque.", suggestion_accepted_notice(attached)
    assert_equal ["ajoutée à la Timeline", nil, "classée dans la Bibliothèque"],
                 [task, cited, attached].map { |s| suggestion_outcome(s) }
  end

  test "formats ISO dates and leaves other values as they are" do
    assert_equal "mardi 20 octobre 2026", suggestion_date("2026-10-20")
    assert_equal "fin octobre", suggestion_date("fin octobre")
  end
end
