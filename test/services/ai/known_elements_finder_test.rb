require "test_helper"

# Éléments repérés par une lecture, mais déjà proposés par une autre ou déjà dans la Timeline (#240)
module Ai
  class KnownElementsFinderTest < ActiveSupport::TestCase
    include ReadingTestHelper

    setup do
      @project = reading_project
      @first = thread_mail(@project, "<1@n.fr>", sent_at: 3.days.ago)
      @reply = thread_mail(@project, "<2@n.fr>", sent_at: 1.day.ago, in_reply_to: "<1@n.fr>")
    end

    test "finds what an earlier reading already proposed, with its mail and state" do
      earlier = suggestion_for(@project, @first, title: "Envoyer le RIB", status: "accepted")
      analysis = reading(@reply, "tasks" => [{ "title" => "Envoyer le RIB" }])

      element = KnownElementsFinder.new(analysis:, project: @project).call.sole

      assert_equal ["task", "Envoyer le RIB", earlier, nil], [element.kind, element.title, element.suggestion, element.event]
    end

    test "finds what is already in the Timeline" do
      event = @project.events.create!(kind: "event", title: "Signature de l'acte", starts_on: 1.month.from_now)
      analysis = reading(@reply, "events" => [{ "title" => "Signature de l'acte" }])

      element = KnownElementsFinder.new(analysis:, project: @project).call.sole

      assert_equal [nil, event], [element.suggestion, element.event]
    end

    test "leaves out what the reading proposed itself, and what is known nowhere" do
      analysis = reading(@reply, "tasks" => [{ "title" => "Relancer la banque" }, { "title" => "Appeler le syndic" }])
      payload = { "title" => "Relancer la banque" }
      analysis.suggestions.create!(email: @reply, project: @project, kind: "task", status: "pending", source_type: "body",
                                   payload:, fingerprint: Suggestion.fingerprint_for("task", payload))

      assert_empty KnownElementsFinder.new(analysis:, project: @project).call
    end

    private

    def reading(email, result)
      email.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed", result:)
    end
  end
end
