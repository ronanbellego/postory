module EventsHelper
  # Libellé français du type d'événement : "milestone" devient « Jalon ».
  def event_kind_label(event)
    t(event.kind, scope: "events.kinds", locale: :fr)
  end
end
