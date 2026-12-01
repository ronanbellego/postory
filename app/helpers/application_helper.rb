module ApplicationHelper
  # Date au format français : 01/12/2026 (ou « 1 décembre 2026 » avec format: :long).
  def french_date(date, format: :default)
    l(date, format: format, locale: :fr)
  end
end
