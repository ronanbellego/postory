require "test_helper"

class PendingReviewsTest < ActiveSupport::TestCase
  include ReadingTestHelper

  setup do
    @project = reading_project
    @first = thread_mail(@project, "<1@n.fr>", sent_at: 2.days.ago)
    @second = thread_mail(@project, "<2@n.fr>", sent_at: 1.day.ago)
  end

  test "puts the pending attachments under their mail, except one cited by a pending suggestion (#172)" do
    offre = @project.documents.create!(name: "Offre.pdf", email: @first, status: "pending")
    cited = @project.documents.create!(name: "DPE.pdf", email: @first, status: "pending")
    suggestion_for(@project, @first, kind: "document", title: "DPE").update!(document: cited)
    @project.documents.create!(name: "Accepté.pdf", email: @first)
    @project.documents.create!(name: "Refusé.pdf", email: @first, status: "rejected")

    reviews = PendingReviews.new(@project)

    assert_equal [offre], reviews.pieces_for(@first)
    assert_empty reviews.pieces_for(@second)
  end

  test "accepts what waits under one mail, or under every mail of the project (#172)" do
    first_piece = @project.documents.create!(name: "Offre.pdf", email: @first, status: "pending")
    second_piece = @project.documents.create!(name: "Plan.pdf", email: @second, status: "pending")

    assert_equal 1, PendingReviews.new(@project).accept!(email: @first)
    assert_equal %w[accepted pending], [first_piece.reload.status, second_piece.reload.status]

    assert_equal 1, PendingReviews.new(@project).accept!
    assert_equal "accepted", second_piece.reload.status
  end
end
