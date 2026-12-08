require "test_helper"

class TimelineTest < ActiveSupport::TestCase
  TODAY = Date.new(2026, 12, 1)

  setup do
    @lea = User.create!(email: "lea@example.com", password: "Password-123!")
    @project = Project.create!(title: "Achat appartement")
  end

  test "watches the nearest deadline from today and the late tasks (#175)" do
    add_task("Envoyer le RIB", ends_on: TODAY + 5)
    nearest = add_task("Attente : Offre de prêt", starts_on: TODAY - 10, ends_on: TODAY + 2)
    add_task("Signer", ends_on: TODAY + 1, status: "done")
    late = add_task("Appeler la banque", ends_on: TODAY - 1)
    older = add_task("Relancer le notaire", ends_on: TODAY - 4)
    @project.events.create!(kind: "event", title: "Signature", starts_on: TODAY + 1)

    timeline = build_timeline

    assert_equal nearest, timeline.next_deadline
    assert_equal [older, late], timeline.late_tasks
  end

  test "takes a task due today as the next deadline, not as late (#175)" do
    today_task = add_task("Envoyer le RIB", ends_on: TODAY)

    timeline = build_timeline
    assert_equal today_task, timeline.next_deadline
    assert_empty timeline.late_tasks
  end

  test "is empty without mails, events or tasks" do
    timeline = build_timeline

    assert timeline.empty?
    assert_empty timeline.days
    assert_empty timeline.phases
  end

  test "brings mails, events and tasks together in chronological order" do
    add_mail("Offre acceptée", sent_at: "2026-10-02 18:00")
    add_event("event", "Signature du compromis", starts_on: "2026-10-20")
    add_event("task", "Instruction du prêt", starts_on: "2026-11-02", ends_on: "2026-12-10")

    timeline = build_timeline

    assert_equal %w[mail event task], timeline.items.map(&:family)
    assert_equal ["Offre acceptée", "Signature du compromis", "Instruction du prêt"], timeline.items.map(&:title)
    assert_equal({ "mail" => 1, "event" => 1, "task" => 1 }, timeline.counts)
  end

  test "leaves out mails removed from the project and mails of other projects" do
    add_mail("Gardé", sent_at: "2026-10-02 09:00")
    add_mail("Retiré", sent_at: "2026-10-03 09:00", removed: true)
    other = Project.create!(title: "Autre projet")
    other_mail = @lea.emails.create!(message_id: "<autre@example.com>", from_address: "a@b.fr", subject: "Autre",
                                     sent_at: Time.zone.parse("2026-10-04 09:00"))
    ProjectEmail.create!(project: other, email: other_mail)

    assert_equal ["Gardé"], build_timeline.items.map(&:title)
  end

  test "orders the same day with events and tasks first, then mails by sending time" do
    add_event("task", "Tâche", starts_on: "2026-10-20")
    add_event("event", "Événement", starts_on: "2026-10-20")
    add_mail("Mail du soir", sent_at: "2026-10-20 18:00")
    add_mail("Mail du matin", sent_at: "2026-10-20 08:00")

    assert_equal ["Événement", "Tâche", "Mail du matin", "Mail du soir"], build_timeline.items.map(&:title)
  end

  test "dates a task by its due date when it has no start" do
    add_event("task", "Envoyer le RIB", ends_on: "2026-12-05")
    item = build_timeline.items.sole

    assert_equal Date.new(2026, 12, 5), item.date
    assert_nil item.end_date
  end

  test "puts undated elements last" do
    add_event("task", "Sans date")
    add_mail("Mail", sent_at: "2026-10-02 09:00")

    timeline = build_timeline

    assert_equal ["Mail", "Sans date"], timeline.items.map(&:title)
    assert_equal ["Sans date"], timeline.undated_items.map(&:title)
    assert_equal "undated", timeline.undated_items.sole.state
  end

  test "has one day per line, from the first element to the last due date" do
    add_event("event", "Offre", starts_on: "2026-11-28")
    add_event("task", "Instruction du prêt", starts_on: "2026-11-29", ends_on: "2026-12-03")
    add_mail("Mail", sent_at: "2026-11-29 09:00")

    days = build_timeline.days

    assert_equal (Date.new(2026, 11, 28)..Date.new(2026, 12, 3)).to_a, days.map(&:date)
    assert_equal ["Instruction du prêt", "Mail"], days[1].items.map(&:title)
    assert days[2].empty?
  end

  test "always includes today among the days" do
    add_event("event", "Passé", starts_on: "2026-11-20")
    assert_equal Date.new(2026, 12, 1), build_timeline.days.last.date

    @project.events.destroy_all
    add_event("event", "À venir", starts_on: "2026-12-10")
    timeline = build_timeline

    assert_equal TODAY, timeline.days.first.date
    assert_equal 10, timeline.row_of(Date.new(2026, 12, 10))
  end

  test "has no days without dated elements" do
    add_event("task", "Sans date")

    assert_empty build_timeline.days
  end

  test "spans each phase from its first element to its last due date" do
    add_event("event", "Offre", starts_on: "2026-10-02", phase: "Offre et compromis")
    add_event("task", "Rétractation", starts_on: "2026-10-21", ends_on: "2026-10-30", phase: "Offre et compromis")
    add_event("task", "Prêt", starts_on: "2026-11-02", ends_on: "2026-12-10", phase: "Financement")
    add_event("event", "Acte", starts_on: "2027-01-15", phase: "Signature de l'acte")

    spans = build_timeline.phase_spans

    assert_equal ["Offre et compromis", "Financement", "Signature de l'acte"], spans.map(&:name)
    assert_equal [Date.new(2026, 10, 2), Date.new(2026, 10, 30)], [spans[0].starts_on, spans[0].ends_on]
    assert_equal Date.new(2026, 12, 10), spans[1].ends_on
    assert_equal [0, 0, 0], spans.map(&:lane), "phases that follow each other share a lane"
    assert_equal 1, build_timeline.lane_count
  end

  test "puts overlapping phases in separate lanes" do
    add_event("task", "Prêt", starts_on: "2026-11-02", ends_on: "2026-12-10", phase: "Financement")
    add_event("task", "Travaux", starts_on: "2026-11-15", ends_on: "2026-11-30", phase: "Travaux")
    add_event("event", "Acte", starts_on: "2026-12-15", phase: "Signature")

    timeline = build_timeline

    assert_equal({ "Financement" => 0, "Travaux" => 1, "Signature" => 0 }, timeline.phase_spans.to_h { [_1.name, _1.lane] })
    assert_equal 2, timeline.lane_count
  end

  test "has no phase span without dated phased elements" do
    add_mail("Mail", sent_at: "2026-10-02 09:00")
    add_event("task", "Sans date", phase: "Déménagement")

    assert_empty build_timeline.phase_spans
    assert_equal 0, build_timeline.lane_count
  end

  test "counts an element dated today as upcoming" do
    add_event("event", "Passé", starts_on: "2026-11-30")
    add_event("event", "Aujourd'hui", starts_on: "2026-12-01")
    add_event("event", "À venir", starts_on: "2026-12-15")

    assert_equal %w[past upcoming upcoming], build_timeline.items.map(&:state)
  end

  test "marks a started and unfinished element as ongoing" do
    add_event("task", "Instruction du prêt", starts_on: "2026-11-02", ends_on: "2026-12-10")
    add_event("task", "Délai de rétractation", starts_on: "2026-10-21", ends_on: "2026-10-30")

    states = build_timeline.items.to_h { |item| [item.title, item.state] }

    assert_equal "ongoing", states["Instruction du prêt"]
    assert_equal "past", states["Délai de rétractation"]
  end

  test "lists phases in the order of their first element" do
    add_event("event", "Acte", starts_on: "2027-01-15", phase: "Signature de l'acte")
    add_event("task", "Prêt", starts_on: "2026-11-02", phase: "Financement")
    add_event("event", "Offre", starts_on: "2026-10-02", phase: "Offre et compromis")
    add_event("task", "Relance", starts_on: "2026-12-20", phase: "Financement")
    add_event("task", "Sans date", phase: "Déménagement")

    timeline = build_timeline

    assert_equal ["Offre et compromis", "Financement", "Signature de l'acte", "Déménagement"], timeline.phases
    assert_not timeline.unphased?
  end

  test "knows when some elements have no phase, mails included" do
    add_event("event", "Offre", starts_on: "2026-10-02", phase: "Offre et compromis")
    add_mail("Mail", sent_at: "2026-10-03 09:00")

    assert build_timeline.unphased?
  end

  private

  def add_task(title, status: "open", **)
    @project.events.create!(kind: "task", status:, title:, **)
  end

  def build_timeline
    Timeline.new(@project.reload, today: TODAY)
  end

  def add_mail(subject, sent_at:, removed: false)
    email = @lea.emails.create!(message_id: "<#{subject.parameterize}@example.com>", from_address: "a@b.fr",
                                subject: subject, sent_at: Time.zone.parse(sent_at))
    ProjectEmail.create!(project: @project, email: email, removed_at: (Time.current if removed))
    email
  end

  def add_event(kind, title, starts_on: nil, ends_on: nil, phase: nil)
    @project.events.create!(kind: kind, title: title, starts_on: starts_on, ends_on: ends_on, phase: phase)
  end
end
