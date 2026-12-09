require "test_helper"

module Ai
  # Format de réponse de l'agent (config/ai/email_analysis_schema.json) et sa consigne
  class EmailAnalysisSchemaTest < ActiveSupport::TestCase
    test "asks a phase, or null, for each event, deadline and task (#197)" do
      schema = JSON.parse(Rails.root.join("config/ai/email_analysis_schema.json").read)
      properties = schema.dig("schema", "properties")

      %w[events deadlines tasks].each do |key|
        item = properties.dig(key, "items")
        assert_equal({ "type" => %w[string null] }, item.dig("properties", "phase"), key)
        # Mode strict d'OpenAI : chaque propriété est obligatoire
        assert_equal item["properties"].keys.sort, item["required"].sort, key
      end
    end

    test "tells the agent to reuse the phases of the project (#197)" do
      prompt = Rails.root.join("config/ai/email_analysis_prompt.md").read

      assert_includes prompt, "PHASES DU DOSSIER"
      assert_includes prompt, "project.phases"
    end
  end
end
