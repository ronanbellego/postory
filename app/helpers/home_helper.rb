# Accueil de l'application : cartes des projets
module HomeHelper
  # Données clés d'une carte : [libellé, valeur, mise en avant]. Les suggestions de l'agent à examiner
  # ressortent quand il y en a.
  def home_figures(overview)
    [
      [overview.mails > 1 ? "Mails" : "Mail", overview.mails, false],
      [overview.open_tasks > 1 ? "Tâches à faire" : "Tâche à faire", overview.open_tasks, false],
      [overview.pieces > 1 ? "Pièces" : "Pièce", overview.pieces, false],
      [overview.suggestions > 1 ? "Suggestions à examiner" : "Suggestion à examiner", overview.suggestions,
       overview.suggestions.positive?]
    ]
  end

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
end
