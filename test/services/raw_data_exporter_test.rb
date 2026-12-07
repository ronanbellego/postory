require "test_helper"

class RawDataExporterTest < ActiveSupport::TestCase
  setup do
    user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @email = user.emails.create!(message_id: "<offre@example.com>", from_address: "banque@example.com",
                                 from_name: "Banque \"Martin\"", to_addresses: ["lea@example.com"],
                                 subject: "=HYPERLINK(\"http://evil.example\")", body_text: "Votre offre",
                                 sent_at: Time.zone.parse("2026-10-17 16:05"))
    @project.project_emails.create!(email: @email, source: "label")
    @project.documents.create!(name: "Offre.pdf", email: @email)
    @email.email_analyses.create!(project: @project, trigger_source: "manual", status: "completed",
                                  summary: "Offre de prêt reçue", result: { "amounts" => [{ "value" => 250_000 }] })
    @raw = RawData.new(@project)
  end

  test "exports a CSV for a French spreadsheet, quoting every cell and neutralising formulas" do
    csv = RawDataExporter.new(@raw, format: :csv).call
    header, row = csv.delete_prefix("﻿").split("\r\n")

    assert csv.start_with?("﻿")
    assert header.start_with?('"Date";"Expéditeur";')
    assert_includes row, '"Banque ""Martin"""'
    assert_includes row, %("'=HYPERLINK(""http://evil.example"")")
    assert_includes row, '"Offre.pdf"'
    assert_includes row, '"amounts: 1"'
    assert_includes row, '"Offre de prêt reçue"'
    assert_includes row, '"<offre@example.com>"'
  end

  test "exports everything read in JSON, the agent result included" do
    data = JSON.parse(RawDataExporter.new(@raw, format: :json).call)
    email = data["emails"].first

    assert_equal "Achat appartement", data["project"]
    assert_equal "all", data["filter"]
    assert_equal "Votre offre", email["body_text"]
    assert_equal ["Offre.pdf"], email["attachments"]
    assert_equal({ "source" => "label", "removed_at" => nil }, email["project_link"])
    assert_equal [{ "value" => 250_000 }], email["analysis"]["result"]["amounts"]
  end

  test "refuses an unknown format" do
    assert_raises(ArgumentError) { RawDataExporter.new(@raw, format: :xml) }
  end
end
