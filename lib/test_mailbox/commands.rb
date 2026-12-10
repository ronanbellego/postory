module TestMailbox
  # Les tâches rake test_mailbox:* (#149), dans l'ordre où on les lance
  module Commands
    module_function

    OUT_DIR = Rails.root.join("tmp/test_mailbox")
    DEFAULT_ADDRESS = "boite.test@example.com".freeze

    SCENARIOS_DIR = Rails.root.join("lib/test_mailbox/scenarios")
    # Scénarios qu'on n'importe que lorsqu'on les nomme, comme le mail du jour de la démo (#244)
    ON_DEMAND_DIR = SCENARIOS_DIR.join("a_la_demande")

    def generate(out: $stdout, names: ENV.fetch("SCENARIOS", ""))
      scenarios = scenario_paths(names.split(",").map(&:strip).compact_blank)
      manifest = Generator.new(scenarios:, out_dir: OUT_DIR, mailbox: mailbox_address).call
      out.puts "#{JSON.parse(File.read(manifest)).size} mails générés dans #{OUT_DIR}"
      manifest
    end

    def authorize(out: $stdout)
      token = Client.authorize(out:)
      out.puts "\nAjoutez cette ligne à .env (sans la versionner) :\n\nTEST_MAILBOX_REFRESH_TOKEN=#{token}"
    end

    def import(out: $stdout)
      counts = Importer.new(service: Client.service, manifest: generate(out:), out:).call
      out.puts "#{counts[:imported]} mails importés, #{counts[:skipped]} déjà présents dans #{Client.address}"
    end

    def reset(confirmed:, out: $stdout, input: $stdin)
      resetter = Resetter.new(service: Client.service)
      names = resetter.labels.map(&:name)
      return out.puts("Aucun libellé #{Generator::LABEL_PREFIX} dans la boîte de test.") if names.empty?

      out.puts "#{resetter.message_ids.size} mails de #{Client.address} iront à la corbeille, libellés : " \
               "#{names.join(', ')}"
      unless confirmed
        out.print "Confirmer ? (oui/non) "
        return out.puts("Rien n'a été fait.") unless input.gets.to_s.strip.casecmp?("oui")
      end
      out.puts "#{resetter.call} mails mis à la corbeille."
    end

    # Tous les scénarios du dossier scenarios, ou seulement ceux nommés (SCENARIOS=demo_du_jour), cherchés aussi
    # dans scenarios/a_la_demande
    def scenario_paths(names)
      return Dir[SCENARIOS_DIR.join("*.yml")] if names.empty?

      names.map do |name|
        [SCENARIOS_DIR, ON_DEMAND_DIR].map { |dir| dir.join("#{name}.yml") }.find(&:exist?)&.to_s ||
          raise(ArgumentError, "scénario introuvable : « #{name} »")
      end
    end

    # L'adresse de la boîte de test, ou une adresse fictive pour générer sans avoir configuré la boîte
    def mailbox_address
      Client.address
    rescue Client::ConfigurationError
      warn "TEST_MAILBOX_ADDRESS absente de .env : « moi » sera #{DEFAULT_ADDRESS}."
      DEFAULT_ADDRESS
    end
  end
end
