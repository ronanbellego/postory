require "test_helper"
require "turbo/broadcastable/test_helper"

class ImportedMailsNotifierTest < ActiveSupport::TestCase
  include Turbo::Broadcastable::TestHelper

  setup do
    @project = Project.create!(title: "Achat appartement")
    @now = Time.zone.local(2026, 12, 10, 10)
    @notifier = ImportedMailsNotifier.new([@project, @project], clock: -> { @now })
  end

  test "shows the first mails at once, then at most every few seconds, and the last ones at the end (#258)" do
    broadcasts = capture_turbo_stream_broadcasts([@project, :mails]) do
      @notifier.call(0) # un fil sans mail rattaché : rien à montrer
      @notifier.call(2) # premiers mails : tout de suite
      @now += 1.second
      @notifier.call(1) # trop tôt : attend
      @now += 3.seconds
      @notifier.call(0) # le délai est passé : montre le mail en attente
      @notifier.call(1)
      @notifier.finish # le dernier
    end

    assert_equal 3, broadcasts.size
    assert(broadcasts.all? { |stream| stream["action"] == "live_refresh" })
  end

  test "sends nothing when no mail was attached (#258)" do
    assert_no_turbo_stream_broadcasts([@project, :mails]) do
      @notifier.call(0)
      @notifier.finish
    end
  end
end
