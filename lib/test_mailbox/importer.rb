module TestMailbox
  # Importe dans la boîte de test (#149) les mails produits par TestMailbox::Generator, sous leurs libellés
  # « Postory-test/… », à leur date d'origine (en-tête Date). Un mail déjà présent dans la boîte (même Message-ID)
  # n'est pas réimporté. Renvoie { imported:, skipped: }.
  class Importer
    def initialize(service:, manifest:, out: $stdout)
      @service = service
      @manifest = Pathname(manifest)
      @out = out
    end

    def call
      entries = JSON.parse(File.read(@manifest))
      label_ids = ensure_labels(entries.flat_map { |entry| entry["labels"] }.uniq)
      counts = { imported: 0, skipped: 0 }
      entries.each do |entry|
        key = present?(entry["message_id"]) ? :skipped : :imported
        import(entry, label_ids) if key == :imported
        counts[key] += 1
      end
      counts
    end

    private

    def import(entry, label_ids)
      raw = File.binread(@manifest.dirname.join(entry["file"]))
      message = Google::Apis::GmailV1::Message.new(label_ids: entry["labels"].map { |name| label_ids.fetch(name) })
      @service.import_user_message("me", message, internal_date_source: "dateHeader", never_mark_spam: true,
                                                  upload_source: StringIO.new(raw), content_type: "message/rfc822")
      @out.puts "  importé : #{entry['subject']} (#{entry['date']})"
    end

    def present?(message_id)
      @service.list_user_messages("me", q: "rfc822msgid:#{message_id}").messages.present?
    end

    # Libellés « Postory-test/… » de la boîte, créés s'il le faut (le parent d'abord) : { nom => identifiant }
    def ensure_labels(names)
      existing = Array(@service.list_user_labels("me").labels).to_h { |label| [label.name, label.id] }
      ([Generator::LABEL_PREFIX] + names.sort).uniq.each do |name|
        existing[name] ||= @service.create_user_label("me", Google::Apis::GmailV1::Label.new(
                                                              name:, label_list_visibility: "labelShow",
                                                              message_list_visibility: "show"
                                                            )).id
      end
      existing
    end
  end
end
