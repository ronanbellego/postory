namespace :contacts do
  desc "Recalcule l'organisation des contacts nommés « Example » d'après leur adresse (#243)"
  task refresh_example_organizations: :environment do
    count = ContactOrganizationRefresher.new.call
    puts "#{count} contact(s) corrigé(s)."
  end
end
