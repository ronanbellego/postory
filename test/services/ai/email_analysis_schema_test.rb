require "test_helper"

module Ai
  # Format de réponse de l'agent (config/ai/email_analysis_schema.json) et sa consigne
  class EmailAnalysisSchemaTest < ActiveSupport::TestCase
    test "asks a phase, or null, for each event and task (#197)" do
      schema = JSON.parse(Rails.root.join("config/ai/email_analysis_schema.json").read)
      properties = schema.dig("schema", "properties")

      %w[events tasks].each do |key|
        item = properties.dig(key, "items")
        assert_equal({ "type" => %w[string null] }, item.dig("properties", "phase"), key)
        # Mode strict d'OpenAI : chaque propriété est obligatoire
        assert_equal item["properties"].keys.sort, item["required"].sort, key
        # Identifiant de l'élément de la Timeline que le mail modifie (#230)
        assert_equal({ "type" => %w[integer null] }, item.dig("properties", "existing_id"), key)
      end
    end

    test "only asks a summary, events, tasks and documents (#230)" do
      schema = JSON.parse(Rails.root.join("config/ai/email_analysis_schema.json").read)

      assert_equal %w[documents events summary tasks], schema.dig("schema", "properties").keys.sort
      assert_equal %w[documents events summary tasks], schema.dig("schema", "required").sort
    end

    test "tells the agent not to propose again what the Timeline or the decisions already hold (#230)" do
      prompt = Rails.root.join("config/ai/email_analysis_prompt.md").read

      assert_includes prompt, "project.timeline"
      assert_includes prompt, "project.decisions"
      assert_includes prompt, "existing_id"
    end

    test "tells the agent to reuse the phases of the project (#197)" do
      prompt = Rails.root.join("config/ai/email_analysis_prompt.md").read

      assert_includes prompt, "PHASES DU DOSSIER"
      assert_includes prompt, "project.phases"
    end
  end
end
