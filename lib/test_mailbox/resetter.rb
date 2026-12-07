module TestMailbox
  # Remet à zéro la boîte de test (#149) : met à la corbeille les mails qui portent un libellé « Postory-test/… »,
  # puis supprime ces libellés. Les autres mails et libellés de la boîte ne sont pas touchés.
  #
  #   resetter = TestMailbox::Resetter.new(service:)
  #   resetter.message_ids   # les mails concernés, à annoncer avant de confirmer
  #   resetter.call          # => nombre de mails mis à la corbeille
  class Resetter
    def initialize(service:)
      @service = service
    end

    def labels
      @labels ||= Array(@service.list_user_labels("me").labels).select do |label|
        label.name == Generator::LABEL_PREFIX || label.name.start_with?("#{Generator::LABEL_PREFIX}/")
      end
    end

    def message_ids
      @message_ids ||= labels.flat_map { |label| ids_with_label(label.id) }.uniq
    end

    def call
      message_ids.each { |id| @service.trash_user_message("me", id) }
      # Les libellés enfants avant leur parent
      labels.sort_by { |label| -label.name.length }.each { |label| @service.delete_user_label("me", label.id) }
      message_ids.size
    end

    private

    def ids_with_label(label_id)
      ids = []
      page_token = nil
      loop do
        page = @service.list_user_messages("me", label_ids: [label_id], page_token:)
        ids.concat(Array(page.messages).map(&:id))
        page_token = page.next_page_token
        break unless page_token
      end
      ids
    end
  end
end
