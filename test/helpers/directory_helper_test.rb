require "test_helper"

class DirectoryHelperTest < ActionView::TestCase
  Participant = ExchangeWeb::Participant

  test "puts the initials of a person in the avatar of the web (#203)" do
    assert_equal "CD", exchange_web_initials(Participant.new(key: "c", name: "Claire Dubois", contact: nil, user: nil))
    assert_equal "L", exchange_web_initials(Participant.new(key: "u", name: "Léa", contact: nil, user: nil))
    assert_equal "JM", exchange_web_initials(Participant.new(key: "c", name: "jean-marc", contact: nil, user: nil))
  end

  test "draws a curve from the center, with the count in its middle (#203)" do
    center = ExchangeWeb::Node.new(participant: nil, mail_count: 3, x: 50, y: 50)
    right = ExchangeWeb::Node.new(participant: nil, mail_count: 1, x: 90, y: 50)
    curve = exchange_web_curve(ExchangeWeb::Link.new(source: right, target: center, mail_count: 1))

    assert_equal "M 50 50 Q 70.0 57.2 90 50", curve.path
    assert_equal [70.0, 53.6], [curve.label_x, curve.label_y]
  end
end
