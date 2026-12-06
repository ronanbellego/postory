module ApplicationHelper
  # Nom de l'application, affiché dans l'interface (config.x.app_name)
  def app_name
    Rails.configuration.x.app_name
  end
end
