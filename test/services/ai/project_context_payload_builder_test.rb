require "test_helper"

module Ai
  class ProjectContextPayloadBuilderTest < ActiveSupport::TestCase
    include ReadingTestHelper

    test "gives the agent the phases already used in the project, to reuse them (#197)" do
      project = reading_project
      project.events.create!(kind: "task", title: "Envoyer le RIB", phase: "Financement")
      project.events.create!(kind: "event", title: "Compromis", phase: "Offre et compromis")
      project.events.create!(kind: "event", title: "Visite")

      payload = ProjectContextPayloadBuilder.new.call(project)

      assert_equal ["Financement", "Offre et compromis"], payload[:phases]
    end

    test "gives the agent the Timeline and the decisions already taken, those of the thread first (#230)" do
      project = reading_project
      mail = thread_mail(project, "<1@n.fr>", sent_at: 2.days.ago)
      other = thread_mail(project, "<2@n.fr>", sent_at: 1.day.ago)
      task = project.events.create!(kind: "task", title: "Envoyer le RIB", ends_on: Date.new(2027, 1, 15),
                                    status: "open")
      suggestion_for(project, other, title: "Ailleurs", status: "rejected")
      suggestion_for(project, mail, title: "Appeler le notaire", status: "rejected")
      suggestion_for(project, mail, title: "En attente")

      payload = ProjectContextPayloadBuilder.new.call(project, thread_email_ids: [mail.id])

      assert_equal [{ id: task.id, kind: "task", title: "Envoyer le RIB", starts_on: nil, ends_on: "2027-01-15",
                      status: "open", phase: nil }], payload[:timeline]
      assert_equal [["Appeler le notaire", "rejected", true], ["Ailleurs", "rejected", false]],
                   payload[:decisions].map { |decision| decision.values_at(:title, :decision, :same_thread) }
    end
  end
end
