require "test_helper"

# Relance des suppressions de compte restées en plan (#165, revue de #208)
class ResumeAccountErasuresJobTest < ActiveJob::TestCase
  test "erases again the accounts asked for more than a day ago, and only them" do
    stuck = User.create!(email: "ancien@example.com", password: "Password-123!", erasing_at: 2.days.ago)
    User.create!(email: "recent@example.com", password: "Password-123!", erasing_at: 1.hour.ago)
    User.create!(email: "actif@example.com", password: "Password-123!")

    ResumeAccountErasuresJob.perform_now

    assert_enqueued_jobs 1, only: EraseAccountJob
    assert_enqueued_with(job: EraseAccountJob, args: [stuck])
  end

  test "does nothing for an account whose erasure was not asked" do
    user = User.create!(email: "actif@example.com", password: "Password-123!")

    EraseAccountJob.perform_now(user)

    assert User.exists?(user.id)
  end
end
