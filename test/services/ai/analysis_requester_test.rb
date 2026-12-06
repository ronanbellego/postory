require "test_helper"

module Ai
  class AnalysisRequesterTest < ActiveSupport::TestCase
    class FakeJobResult
      def initialize(success)
        @success = success
      end

      def successfully_enqueued?
        @success
      end
    end

    class FakeJob
      attr_reader :analysis_ids

      def initialize(success: true, error: nil)
        @success = success
        @error = error
        @analysis_ids = []
      end

      def perform_later(analysis_id)
        raise @error if @error

        @analysis_ids << analysis_id
        FakeJobResult.new(@success)
      end
    end

    setup do
      @user = User.create!(
        email: "pauline@example.com",
        password: "Password-123!",
        confirmed_at: Time.current
      )

      @email = Email.create!(
        user: @user,
        message_id: "<requester-1@example.com>",
        from_address: "notaire@example.com"
      )

      @job = FakeJob.new
    end

    test "creates and enqueues an automatic analysis" do
      analysis = AnalysisRequester.new(
        email: @email,
        trigger_source: "automatic",
        job: @job
      ).call

      assert_equal "queued", analysis.status
      assert_nil analysis.requested_by
      assert_equal [analysis.id], @job.analysis_ids
    end

    test "creates a manual analysis with its requesting user" do
      analysis = AnalysisRequester.new(
        email: @email,
        trigger_source: "manual",
        requested_by: @user,
        job: @job
      ).call

      assert_equal "manual", analysis.trigger_source
      assert_equal @user, analysis.requested_by
      assert_equal [analysis.id], @job.analysis_ids
    end

    test "allows multiple independent analyses of one email" do
      requester = AnalysisRequester.new(
        email: @email,
        trigger_source: "automatic",
        job: @job
      )

      first = requester.call
      second = requester.call

      assert_not_equal first.id, second.id
      assert_equal 2, @email.email_analyses.count
    end

    test "rejects a manual analysis without a user" do
      assert_raises(ArgumentError) do
        AnalysisRequester.new(
          email: @email,
          trigger_source: "manual",
          job: @job
        ).call
      end

      assert_equal 0, EmailAnalysis.count
    end

    test "rejects an unsupported trigger source" do
      assert_raises(ArgumentError) do
        AnalysisRequester.new(
          email: @email,
          trigger_source: "unknown",
          job: @job
        ).call
      end

      assert_equal 0, EmailAnalysis.count
    end

    test "records a failed analysis when enqueue fails" do
      requester = AnalysisRequester.new(
        email: @email,
        trigger_source: "automatic",
        job: FakeJob.new(success: false)
      )

      assert_raises(AnalysisRequester::EnqueueError) do
        requester.call
      end

      analysis = EmailAnalysis.last

      assert_equal "failed", analysis.status
      assert analysis.completed_at.present?
      assert analysis.error_message.present?
    end

    test "records a failed analysis when enqueue raises" do
      requester = AnalysisRequester.new(
        email: @email,
        trigger_source: "automatic",
        job: FakeJob.new(error: RuntimeError.new("Queue unavailable"))
      )

      assert_raises(AnalysisRequester::EnqueueError) do
        requester.call
      end

      assert_equal "failed", EmailAnalysis.last.status
    end
  end
end
