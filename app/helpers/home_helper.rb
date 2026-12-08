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

  # « Privé », ou « Partagé avec 2 personnes » (sans compter l'utilisateur)
  def home_sharing_summary(project)
    others = project.memberships.size - 1
    others.positive? ? "Partagé avec #{pluralize(others, 'personne')}" : "Privé"
  end

  # Seul le propriétaire invite des membres ; les membres du projet sont déjà chargés avec la carte
  def home_owner?(project)
    project.memberships.any? { |membership| membership.user_id == current_user.id && membership.role == "owner" }
  end

  # Filtre de l'accueil auquel appartient un projet : en cours ou archivé, et partagé ou non
  def home_filters(project)
    [project.archived? ? "archived" : "active", ("shared" if project.shared?)].compact.join(" ")
  end
end
