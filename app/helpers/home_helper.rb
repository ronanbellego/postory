# Accueil de l'application : cartes des projets
module HomeHelper
  # « Dernier mail il y a 5 h », « hier », « le 4 nov. »
  def home_last_mail(time)
    return "Aucun mail rattaché pour l'instant" unless time

    "Dernier mail #{home_relative_time(time)}"
  end

  def home_relative_time(time)
    minutes = ((Time.current - time) / 60).floor
    return "à l'instant" if minutes < 1
    return "il y a #{minutes} min" if minutes < 60
    return "il y a #{minutes / 60} h" if time.to_date == Date.current
    return "hier" if time.to_date == Date.yesterday

    "le #{directory_date(time)}"
  end

  # Filtre de l'accueil auquel appartient un projet : en cours ou archivé
  def home_filters(project)
    project.archived? ? "archived" : "active"
  end
end
