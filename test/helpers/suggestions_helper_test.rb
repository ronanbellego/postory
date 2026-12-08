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

  test "formats ISO dates and leaves other values as they are" do
    assert_equal "mardi 20 octobre 2026", suggestion_date("2026-10-20")
    assert_equal "fin octobre", suggestion_date("fin octobre")
  end
end
