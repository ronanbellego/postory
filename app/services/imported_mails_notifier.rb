# Prévient les pages ouvertes d'un projet que des mails viennent d'y être rattachés (#258) : l'import d'un libellé
# et la synchronisation tournent en arrière-plan, et la Timeline, la Bibliothèque et l'Annuaire se mettent à jour
# sans qu'on recharge la page (action « live_refresh » sur le flux [projet, :mails], app/javascript/turbo).
#
# Pendant un long import, call est appelé après chaque fil avec le nombre de mails rattachés : la première arrivée
# est montrée tout de suite, les suivantes au plus toutes les INTERVAL secondes ; finish envoie la dernière.
#   notifier = ImportedMailsNotifier.new(projects)
#   notifier.call(2)   # après un fil
#   notifier.finish    # à la fin de l'import
class ImportedMailsNotifier
  INTERVAL = 3.seconds

  def self.broadcast(projects)
    projects.uniq.each do |project|
      Turbo::StreamsChannel.broadcast_action_to(project, :mails, action: "live_refresh", target: nil)
    end
  end

  def initialize(projects, clock: -> { Time.current })
    @projects = projects
    @clock = clock
    @pending = false
    @sent_at = nil
  end

  def call(attached)
    @pending ||= attached.to_i.positive?
    broadcast if @pending && (@sent_at.nil? || @clock.call - @sent_at >= INTERVAL)
  end

  def finish
    broadcast if @pending
  end

  private

  def broadcast
    self.class.broadcast(@projects)
    @pending = false
    @sent_at = @clock.call
  end
end
