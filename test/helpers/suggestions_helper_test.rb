require "test_helper"

class SuggestionsHelperTest < ActionView::TestCase
  test "labels kinds and statuses in French" do
    suggestion = Suggestion.new(kind: "task", status: "accepted", payload: {})

    assert_equal "Tâche", suggestion_kind_label(suggestion)
    assert_equal "Acceptée", suggestion_status_label(suggestion)
    assert_equal "Tâche", suggestion_title(suggestion)
  end

  test "formats ISO dates and leaves other values as they are" do
    assert_equal "mardi 20 octobre 2026", suggestion_date("2026-10-20")
    assert_equal "fin octobre", suggestion_date("fin octobre")
  end
end
