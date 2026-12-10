# Boîte Gmail de test (#149) : générer des fils de mails fictifs, les importer dans la boîte de test, la remettre à
# zéro. Outil de développement, lancé à la main : jamais dans la CI. Mode d'emploi dans le README.
namespace :test_mailbox do
  desc "Génère les .eml des scénarios dans tmp/test_mailbox, sans appeler Google"
  task(generate: :environment) { TestMailbox::Commands.generate }

  desc "Autorise l'outil à écrire dans la boîte de test (une fois) et affiche le jeton à mettre dans .env"
  task(authorize: :environment) { TestMailbox::Commands.authorize }

  desc "Génère les mails puis les importe dans la boîte de test, sous les libellés Postory-test/… " \
       "(SCENARIOS=demo_du_jour : seulement les scénarios nommés)"
  task(import: :environment) { TestMailbox::Commands.import }

  desc "Met à la corbeille les mails des libellés Postory-test/… de la boîte de test (CONFIRM=1 : sans confirmation)"
  task(reset: :environment) { TestMailbox::Commands.reset(confirmed: ENV["CONFIRM"] == "1") }
end
