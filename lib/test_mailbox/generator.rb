require "json"
require "yaml"

module TestMailbox
  # Génère les fils de mails d'un ou plusieurs scénarios (#149) au format .eml, avec un manifeste qui dit, pour chaque
  # mail, ses libellés Gmail. Ne parle pas à Google : l'import est fait par TestMailbox::Importer.
  #
  #   TestMailbox::Generator.new(scenarios: Dir["lib/test_mailbox/scenarios/*.yml"], out_dir: "tmp/test_mailbox",
  #                              mailbox: "boite.test@example.com").call   # => chemin du manifeste
  #
  # Un scénario (YAML) décrit un projet : son libellé, ses interlocuteurs et ses fils de mails. « moi » désigne la
  # boîte de test (son adresse vient de TEST_MAILBOX_ADDRESS). Une pièce jointe est un .pdf, un .docx ou un .png ; un
  # mail daté « maintenant » prend l'heure de la génération. Chaque réponse d'un fil porte In-Reply-To et
  # References, chaînés sur les Message-ID précédents, et le sujet du fil préfixé de « Re: » : Gmail regroupe ainsi
  # les mails en fils, et l'import de Postory lit le fil entier. Les Message-ID sont stables d'une génération à
  # l'autre : réimporter ne crée pas de doublon dans Postory.
  class Generator
    LABEL_PREFIX = "Postory-test".freeze
    MESSAGE_ID_DOMAIN = "test-mailbox.postory.invalid".freeze
    TIME_ZONE = "Paris".freeze
    MIME_TYPES = {
      ".pdf" => "application/pdf",
      ".docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
      ".png" => "image/png"
    }.freeze
    # Date d'un mail qui arrive « maintenant » : le mail du jour de la démo (#244)
    NOW = "maintenant".freeze

    class InvalidScenario < StandardError; end

    def initialize(scenarios:, out_dir:, mailbox:)
      @scenarios = Array(scenarios).sort
      @out_dir = Pathname(out_dir)
      @mailbox = mailbox
    end

    def call
      FileUtils.rm_rf(@out_dir)
      FileUtils.mkdir_p(@out_dir)
      entries = @scenarios.flat_map { |path| generate_scenario(path) }
      manifest = @out_dir.join("manifest.json")
      File.write(manifest, JSON.pretty_generate(entries))
      manifest
    end

    def self.label_name(label)
      "#{LABEL_PREFIX}/#{label}"
    end

    private

    def generate_scenario(path)
      scenario = YAML.safe_load_file(path, permitted_classes: [Date, Time])
      slug = File.basename(path, ".yml")
      people = people(scenario, path)
      Array(scenario.fetch("threads")).each_with_index.flat_map do |thread, index|
        generate_thread(scenario, slug, index + 1, thread, people)
      end
    end

    # Interlocuteurs du scénario, plus « moi », la boîte de test
    def people(scenario, path)
      people = scenario.fetch("people").transform_values { |person| person.transform_keys(&:to_s) }
      people["moi"] = { "name" => people.dig("moi", "name"), "address" => @mailbox }
      people.each do |key, person|
        raise InvalidScenario, "#{path} : adresse manquante pour « #{key} »" if person["address"].blank?
      end
    end

    def generate_thread(scenario, slug, thread_number, thread, people)
      labels = ([scenario.fetch("label")] + Array(thread["also_labels"])).map { |label| self.class.label_name(label) }
      ids = []
      thread.fetch("messages").each_with_index.map do |message, index|
        ids << "#{slug}.#{thread_number}.#{index + 1}@#{MESSAGE_ID_DOMAIN}"
        mail = build_mail(thread, message, people, ids)
        file = write(mail, format("%<slug>s/%<thread>02d-%<n>02d.eml", slug:, thread: thread_number, n: index + 1))
        { "file" => file, "message_id" => ids.last, "labels" => labels, "date" => mail.date.iso8601,
          "subject" => mail.subject }
      end
    end

    def write(mail, relative_path)
      path = @out_dir.join(relative_path)
      FileUtils.mkdir_p(path.dirname)
      File.binwrite(path, mail.to_s)
      relative_path
    end

    # ids : les Message-ID du fil jusqu'à ce mail compris
    def build_mail(thread, message, people, ids)
      Mail.new.tap do |mail|
        mail.charset = "UTF-8"
        mail.from = address(people, message.fetch("from"))
        mail.to = addresses(people, message.fetch("to"))
        mail.cc = addresses(people, message["cc"]) if message["cc"].present?
        mail.subject = ids.one? ? thread.fetch("subject") : "Re: #{thread.fetch('subject')}"
        mail.date = date(message.fetch("date"))
        thread_headers(mail, ids)
        body(mail, message)
      end
    end

    def thread_headers(mail, ids)
      mail.message_id = "<#{ids.last}>"
      return if ids.one?

      mail.in_reply_to = "<#{ids[-2]}>"
      mail.references = ids[0..-2].map { |id| "<#{id}>" }.join(" ")
    end

    def body(mail, message)
      text = message.fetch("body").to_s
      attachments = Array(message["attachments"])
      return plain_body(mail, text) if attachments.empty?

      mail.text_part = Mail::Part.new { body text }
      mail.text_part.charset = "UTF-8"
      attachments.each do |attachment|
        name = attachment.fetch("name")
        mail.attachments[name] = { mime_type: mime_type(name), content: attachment_content(name, attachment["text"]) }
      end
    end

    # Le contenu d'une pièce selon son extension (#244) : PDF, document Word ou image PNG
    def attachment_content(name, text)
      case File.extname(name).downcase
      when ".pdf" then Pdf.render(text)
      when ".docx" then Docx.render(text)
      when ".png" then Png.render(name)
      else raise InvalidScenario, "pièce jointe « #{name} » : seuls les .pdf, .docx et .png sont prévus"
      end
    end

    def mime_type(name)
      MIME_TYPES.fetch(File.extname(name).downcase)
    end

    def plain_body(mail, text)
      mail.body = text
      mail.content_type = "text/plain; charset=UTF-8"
    end

    def addresses(people, keys)
      Array(keys).map { |key| address(people, key) }
    end

    def address(people, key)
      person = people.fetch(key.to_s) { raise InvalidScenario, "interlocuteur inconnu : « #{key} »" }
      Mail::Address.new(person["address"]).tap { |addr| addr.display_name = person["name"] if person["name"] }.to_s
    end

    def date(value)
      zone = ActiveSupport::TimeZone[TIME_ZONE]
      return zone.now.change(sec: 0) if value.to_s == NOW

      zone.parse(value.to_s) || raise(InvalidScenario, "date illisible : #{value}")
    end
  end
end
