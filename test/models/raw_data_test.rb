require "test_helper"

class RawDataTest < ActiveSupport::TestCase
  include ReadingTestHelper

  setup do
    @user = User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    @project = Project.create!(title: "Achat appartement")
    @other_project = Project.create!(title: "Succession Martin")
    @offre = mail("offre", "Offre de prêt", 3.days.ago)
    @compromis = mail("compromis", "Compromis signé", 2.days.ago)
    @pub = mail("pub", "Promotion de la semaine", 1.day.ago)
    @undated = mail("sans-date", "Sans date", nil)
    [@offre, @compromis, @pub, @undated].each { |email| @project.project_emails.create!(email:, source: "label") }
    @project.project_emails.find_by(email: @pub).update!(removed_at: Time.current)
    @project.documents.create!(name: "Compromis.pdf", email: @compromis)
  end

  test "lists the attached mails, newest first and undated last, without the removed ones" do
    raw = RawData.new(@project)

    assert_equal "all", raw.filter
    assert_equal [@compromis, @offre, @undated], raw.emails
  end

  test "filters on attachments and on removed mails, and counts every filter" do
    assert_equal [@compromis], RawData.new(@project, filter: "pieces").emails
    assert_equal [@pub], RawData.new(@project, filter: "removed").emails
    assert_equal({ "all" => 3, "pieces" => 1, "amounts" => 0, "suggestions" => 0, "removed" => 1 },
                 RawData.new(@project).counts)
  end

  test "filters the mails that carry a suggestion still to examine (#152)" do
    suggestion_for(@project, @offre)
    suggestion_for(@project, @compromis, status: "accepted")
    suggestion_for(@project, @pub) # mail retiré du projet
    suggestion_for(@other_project, @undated) # suggestion faite pour un autre projet
    suggestion_for(@project, @undated, kind: "amount") # un montant n'alimente encore aucune vue

    assert_equal [@offre], RawData.new(@project, filter: "suggestions").emails
  end

  test "gives the state of the suggestions of each mail, without the amounts (#175)" do
    suggestion_for(@project, @offre, title: "Signer", status: "accepted")
    suggestion_for(@project, @offre, title: "Relancer", status: "pending")
    suggestion_for(@project, @compromis, title: "Signer", status: "accepted")
    suggestion_for(@project, @compromis, title: "Payer", status: "rejected")
    suggestion_for(@project, @compromis, title: "Prix", kind: "amount") # un montant n'alimente encore aucune vue
    suggestion_for(@project, @undated, title: "Payer", status: "rejected")
    suggestion_for(@other_project, @undated, title: "Signer") # suggestion faite pour un autre projet

    raw = RawData.new(@project)

    assert_equal "pending", raw.suggestion_state(@offre)
    assert_equal "partial", raw.suggestion_state(@compromis)
    assert_equal "rejected", raw.suggestion_state(@undated)
    assert_nil RawData.new(@project, filter: "removed").suggestion_state(@pub)

    @project.suggestions.where(email: @offre).update_all(status: "accepted")
    assert_equal "accepted", RawData.new(@project).suggestion_state(@offre)
  end

  test "an unknown filter falls back on every mail" do
    assert_equal "all", RawData.new(@project, filter: "drop table").filter
  end

  test "reads the elements from the latest completed reading made for the project" do
    analyze(@offre, @project, { "amounts" => [{ "value" => 250_000 }, { "value" => 1200 }], "events" => [{}] }, 2.hours.ago)
    analyze(@offre, @project, { "amounts" => [] }, 3.hours.ago) # plus ancienne
    analyze(@offre, @other_project, { "tasks" => [{}] }, 1.hour.ago) # faite pour un autre projet
    @offre.email_analyses.create!(project: @project, trigger_source: "manual", status: "failed")
    raw = RawData.new(@project)

    assert_equal({ "events" => 1, "amounts" => 2 }, raw.elements(@offre))
    assert_empty raw.elements(@compromis)
    assert_nil raw.analysis(@compromis)
  end

  test "filters the mails with amounts on their latest reading only" do
    analyze(@offre, @project, { "amounts" => [{ "value" => 250_000 }] }, 2.hours.ago)
    analyze(@compromis, @project, { "amounts" => [{ "value" => 10 }] }, 3.hours.ago)
    analyze(@compromis, @project, { "amounts" => [] }, 1.hour.ago) # la dernière lecture n'en trouve plus
    analyze(@undated, @project, { "amounts" => "aucun" }, 1.hour.ago) # pas une liste

    assert_equal [@offre], RawData.new(@project, filter: "amounts").emails
  end

  test "gives the link and the pieces of each mail" do
    raw = RawData.new(@project, filter: "removed")

    assert_equal "label", raw.link(@pub).source
    assert raw.link(@pub).removed_at
    assert_equal ["Compromis.pdf"], RawData.new(@project).pieces(@compromis).map(&:name)
  end

  private

  def mail(key, subject, sent_at)
    @user.emails.create!(message_id: "<#{key}@example.com>", from_address: "contact@example.com", subject:, sent_at:)
  end

  def analyze(email, project, result, created_at)
    email.email_analyses.create!(project:, trigger_source: "manual", status: "completed", result:, created_at:)
  end
end
