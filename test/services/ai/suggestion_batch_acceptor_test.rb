require "test_helper"

module Ai
  class SuggestionBatchAcceptorTest < ActiveSupport::TestCase
    include ReadingTestHelper

    test "accepts every suggestion, and leaves the unreadable ones to correct (#41)" do
      project = reading_project
      email = thread_mail(project, "<1@n.fr>", sent_at: 1.day.ago)
      rib = suggestion_for(project, email, title: "Envoyer le RIB", payload: { "due_at" => "2026-12-12" })
      signature = suggestion_for(project, email, kind: "event", title: "Signature", payload: { "starts_at" => "2027-01-15" })
      unreadable = suggestion_for(project, email, title: "Relancer", payload: { "due_at" => "bientôt" })

      result = SuggestionBatchAcceptor.new(project:, suggestions: [rib, signature, unreadable]).call

      assert_equal [2, 1], [result.accepted, result.skipped]
      assert_equal %w[accepted accepted pending], [rib, signature, unreadable].map { |suggestion| suggestion.reload.status }
      assert_equal ["Envoyer le RIB", "Signature"], project.events.order(:title).pluck(:title)
    end
  end
end
