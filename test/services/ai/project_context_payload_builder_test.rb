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
  end
end
