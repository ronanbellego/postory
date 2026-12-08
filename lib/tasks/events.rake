namespace :events do
  desc "Transforme les anciennes attentes (titre « Attente : … ») en tâches simples"
  task remove_waiting_prefix: :environment do
    count = WaitingPrefixRemover.new.call
    puts "#{count} tâche(s) renommée(s)."
  end
end
