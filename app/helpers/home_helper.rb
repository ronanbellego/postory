# Accueil de l'application : message d'accueil et étiquettes des projets
module HomeHelper
  Greeting = Struct.new(:title, :message)

  # Message du jour selon le jour de la semaine (0 : dimanche), sinon selon le moment de la journée
  HOME_DAY_MESSAGES = {
    1 => "Une nouvelle semaine commence : voici où en sont vos projets.",
    3 => "Mi-semaine : un coup d'œil pour voir ce qui avance.",
    5 => "Dernière ligne droite avant le week-end.",
    6 => "Un samedi au calme pour faire le point sur vos dossiers ?",
    0 => "Un dimanche tranquille : vos projets vous attendent sans presse."
  }.freeze
  HOME_TIME_MESSAGES = {
    morning: "Un café, et on fait le point sur vos projets ?",
    afternoon: "Voici où en sont vos projets cet après-midi.",
    evening: "Un dernier coup d'œil avant de fermer la journée ?"
  }.freeze

  # « Bonjour Léa » le matin, « Bon après-midi Léa », puis « Bonsoir Léa » ; le message varie avec le jour
  # de la semaine, ou à défaut avec le moment de la journée
  def home_greeting(user, now = Time.current)
    moment = home_moment(now)
    salutation = { morning: "Bonjour", afternoon: "Bon après-midi", evening: "Bonsoir" }.fetch(moment)
    message = (HOME_DAY_MESSAGES[now.wday] unless moment == :evening) || HOME_TIME_MESSAGES.fetch(moment)
    Greeting.new("#{salutation} #{user_display_name(user)}", message)
  end

  def home_moment(now)
    case now.hour
    when 5...12 then :morning
    when 12...18 then :afternoon
    else :evening
    end
  end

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

  def home_relative_time(time)
    minutes = ((Time.current - time) / 60).floor
    return "à l'instant" if minutes < 1
    return "il y a #{minutes} min" if minutes < 60
    return "il y a #{minutes / 60} h" if time.to_date == Date.current
    return "hier" if time.to_date == Date.yesterday

    "le #{directory_date(time)}"
  end
end
