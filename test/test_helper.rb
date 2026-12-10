ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: :number_of_processors)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...

    # Variables d'environnement le temps d'un bloc (réglages de l'agent, #148) ; nil retire la variable
    def with_env(vars)
      previous = vars.keys.index_with { |key| ENV.fetch(key, nil) }
      vars.each { |key, value| value.nil? ? ENV.delete(key) : ENV.store(key, value) }
      yield
    ensure
      previous.each { |key, value| value.nil? ? ENV.delete(key) : ENV.store(key, value) }
    end
  end
end

# Projet, mails et fils de conversation pour la lecture par l'agent (#148)
module ReadingTestHelper
  def reading_project(user = nil)
    user ||= User.create!(email: "lea@example.com", password: "Password-123!", confirmed_at: Time.current)
    project = Project.create!(title: "Achat appartement")
    project.memberships.create!(user:, role: "owner")
    project
  end

  # Un mail rattaché au projet ; in_reply_to le place dans le fil du mail donné
  def thread_mail(project, message_id, sent_at:, in_reply_to: nil)
    user = project.memberships.first.user
    email = Email.create!(user:, message_id:, from_address: "claire@notaire.fr", subject: "Vente",
                          sent_at:, in_reply_to:)
    project.project_emails.create!(email:, source: "label")
    project.contacts.pending.update_all(status: "accepted") # contacts déjà validés (#172)
    email
  end

  # Une lecture du mail par l'agent pour le projet, et une suggestion qu'elle a produite (#152)
  def suggestion_for(project, email, title: "Signer le compromis", status: "pending", kind: "task", payload: {})
    analysis = email.email_analyses.create!(project:, trigger_source: "manual", status: "completed")
    payload = { "title" => title }.merge(payload)
    analysis.suggestions.create!(email:, project:, kind:, status:, source_type: "body", payload:,
                                 fingerprint: Suggestion.fingerprint_for(kind, payload))
  end
end

# Remplace la lecture des libellés Gmail le temps d'un bloc : les tests n'appellent jamais Google.
# GmailLabelLister.new renvoie un faux dont « call » rend les libellés donnés, ou lève l'erreur donnée.
module GmailTestHelper
  def with_gmail_labels(labels = [], error: nil)
    lister = Object.new
    lister.define_singleton_method(:call) { error ? raise(error) : labels }
    GmailLabelLister.singleton_class.define_method(:new) { |*| lister }
    yield
  ensure
    GmailLabelLister.singleton_class.remove_method(:new)
  end

  # Remplace l'appel à Google qui révoque l'accès d'une boîte (GmailAccountUnlinker) : réponse donnée, ou erreur
  def with_google_revocation(status: "200", body: "", error: nil)
    response = Net::HTTPResponse::CODE_TO_OBJ.fetch(status).new("1.1", status, "")
    response.define_singleton_method(:body) { body }
    http = Net::HTTP.singleton_class
    http.alias_method(:original_post_form, :post_form)
    http.define_method(:post_form) { |*| error ? raise(error) : response }
    yield
  ensure
    if http&.method_defined?(:original_post_form)
      http.alias_method(:post_form, :original_post_form)
      http.remove_method(:original_post_form)
    end
  end

  def gmail_label(id, name, threads_total = 0)
    GmailLabelLister::Label.new(id:, name:, threads_total:)
  end

  # Enregistre un mail brut comme le fait l'import : lu par EmailParser, enregistré par EmailImporter
  def import_raw(raw, user:, mail_account: nil)
    EmailImporter.new(EmailParser.new(raw).call, raw:, user:, mail_account:).call
  end

  # Texte brut d'un mail (format .eml), avec des pièces jointes { "nom" => contenu } et, si demandé, une image
  # intégrée au corps (un logo de signature)
  def raw_mail(message_id:, from: "Claire Notaire <claire@notaire.fr>", to: "lea@gmail.com", cc: nil,
               subject: "Compromis", body: "Bonjour,\nveuillez trouver le compromis.", date: "Tue, 01 Dec 2026 10:00:00 +0100",
               in_reply_to: nil, attachments: {}, inline_logo: false)
    mail = Mail.new
    mail.message_id = message_id if message_id
    mail.from = from if from
    mail.to = to
    mail.cc = cc if cc
    mail.subject = subject
    mail.date = date if date
    mail.in_reply_to = in_reply_to if in_reply_to
    mail.text_part = Mail::Part.new { body body }
    attachments.each { |name, content| mail.attachments[name] = content }
    mail.attachments.inline["logo.png"] = "logo" if inline_logo
    mail.to_s
  end
end

# Faux client de l'API Gmail pour l'import : des fils, chacun avec ses messages (id, libellés, texte brut).
# Compte les lectures de messages, pour vérifier qu'un mail déjà connu n'est pas relu.
class FakeGmailService
  Message = Struct.new(:id, :thread_id, :label_ids, :internal_date, :raw, keyword_init: true)
  attr_reader :message_reads, :label_reads
  attr_accessor :authorization # posé par GmailConnection quand il renouvelle le jeton

  # Les fils, par identifiant : "t1" => [{ id:, label_ids:, raw: }, ...] ; page_size : fils par page de résultats
  def initialize(threads = {}, page_size: 50, unauthorized: false, **more_threads)
    @threads = threads.merge(more_threads)
    @page_size = page_size
    @unauthorized = unauthorized
    @message_reads = 0
    @label_reads = 0
  end

  def list_user_threads(_user, label_ids:, page_token: nil)
    raise Google::Apis::AuthorizationError, "Unauthorized" if @unauthorized

    @label_reads += 1
    raise Google::Apis::ClientError.new("Invalid label", status_code: 400) if deleted_labels.to_a.include?(label_ids.first)

    ids = @threads.select { |_id, messages| messages.any? { |m| m[:label_ids].include?(label_ids.first) } }.keys
    start = page_token.to_i
    page = ids[start, @page_size].to_a.map { |id| Struct.new(:id).new(id) }
    next_token = (start + @page_size).to_s if start + @page_size < ids.size
    Struct.new(:threads, :next_page_token).new(page, next_token)
  end

  def get_user_thread(_user, id, format:)
    raise Google::Apis::ClientError.new("Not Found", status_code: 404) if deleted_threads.to_a.include?(id)

    Struct.new(:messages).new(@threads.fetch(id).map { |m| message(id, m).tap { |copy| copy.raw = nil } })
  end

  def get_user_message(_user, id, format:)
    @message_reads += 1
    thread_id, data = @threads.each_pair.flat_map { |tid, ms| ms.map { |m| [tid, m] } }.find { |_t, m| m[:id] == id }
    message(thread_id, data)
  end

  # Synchronisation : historyId du profil, noms des libellés, historique et point de reprise trop ancien ;
  # fils et libellés supprimés dans Gmail
  attr_accessor :history_id, :label_names, :history, :expired_cursor, :deleted_threads, :deleted_labels

  def get_user_profile(_user)
    raise Google::Apis::AuthorizationError, "Unauthorized" if @unauthorized

    Struct.new(:history_id).new(history_id || 1000)
  end

  # Par défaut, les libellés posés sur les mails des fils, nommés d'après leur identifiant
  def list_user_labels(_user)
    names = label_names || @threads.values.flatten.flat_map { |m| m[:label_ids] }.uniq.to_h { |id| [id, id] }
    names = names.except(*deleted_labels.to_a)
    Struct.new(:labels).new(names.map { |id, name| Struct.new(:id, :name).new(id, name) })
  end

  # history : [{ added: "m1" }, { labeled: "m2", label_ids: ["Label_1"] }] ; une seule page de résultats
  def list_user_histories(_user, start_history_id:, history_types:, page_token: nil)
    raise Google::Apis::ClientError.new("Not Found", status_code: 404) if start_history_id == expired_cursor

    records = history.to_a.map do |change|
      added = change[:added] && [Struct.new(:message).new(find_message(change[:added]))]
      labeled = change[:labeled] && [Struct.new(:message, :label_ids).new(find_message(change[:labeled]),
                                                                          change[:label_ids])]
      Struct.new(:messages_added, :labels_added).new(added, labeled)
    end
    Struct.new(:history, :history_id, :next_page_token).new(records, history_id, nil)
  end

  private

  def find_message(id)
    thread_id, data = @threads.each_pair.flat_map { |tid, ms| ms.map { |m| [tid, m] } }.find { |_t, m| m[:id] == id }
    message(thread_id, data).tap { |copy| copy.raw = nil }
  end

  def message(thread_id, data)
    Message.new(id: data[:id], thread_id:, label_ids: data[:label_ids], internal_date: 1_796_000_000_000, raw: data[:raw])
  end
end

module ActionDispatch
  class IntegrationTest
    # Donne accès à sign_in(user) dans les tests de contrôleur.
    include Devise::Test::IntegrationHelpers
  end
end
