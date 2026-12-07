require "test_helper"

# Import dans la boîte de test et remise à zéro (#149), avec un faux service Gmail qui note les appels
class TestMailbox::ImporterTest < ActiveSupport::TestCase
  class FakeService
    Label = Struct.new(:id, :name)
    Page = Struct.new(:messages, :next_page_token)
    attr_reader :labels, :imports, :trashed, :deleted_labels

    def initialize(labels: [], present: [], labeled: {})
      @labels = labels.each_with_index.map { |name, index| Label.new("Label_#{index}", name) }
      @present = present
      @labeled = labeled
      @imports = []
      @trashed = []
      @deleted_labels = []
    end

    def list_user_labels(_user) = Struct.new(:labels).new(@labels.dup)

    def create_user_label(_user, label)
      Label.new("Label_new_#{@labels.size}", label.name).tap { |created| @labels << created }
    end

    def list_user_messages(_user, q: nil, label_ids: nil, page_token: nil)
      return Page.new(@present.include?(q.delete_prefix("rfc822msgid:")) ? [Struct.new(:id).new("x")] : nil) if q

      ids = @labeled.fetch(label_ids.first, [])
      Page.new(ids.map { |id| Struct.new(:id).new(id) }, nil)
    end

    def import_user_message(_user, message, **options)
      @imports << { label_ids: message.label_ids, raw: options[:upload_source].read, **options.except(:upload_source) }
    end

    def trash_user_message(_user, id) = @trashed << id
    def delete_user_label(_user, id) = @deleted_labels << id
  end

  setup do
    @dir = Pathname(Dir.mktmpdir("test_mailbox"))
    @manifest = TestMailbox::Generator.new(scenarios: [Rails.root.join("lib/test_mailbox/scenarios/succession.yml")],
                                           out_dir: @dir, mailbox: "lea.test@example.com").call
    @entries = JSON.parse(File.read(@manifest))
  end

  teardown { FileUtils.rm_rf(@dir) }

  test "creates the missing Postory-test labels and imports each mail at its own date, under its labels" do
    service = FakeService.new(labels: ["INBOX", "Postory-test/Succession Le Bihan"])

    counts = TestMailbox::Importer.new(service:, manifest: @manifest, out: StringIO.new).call

    assert_equal({ imported: @entries.size, skipped: 0 }, counts)
    names = service.labels.to_h { |label| [label.id, label.name] }
    assert_equal ["Postory-test", "Postory-test/Achat appartement Brest"], names.values - ["INBOX", "Postory-test/Succession Le Bihan"]
    first = service.imports.first
    assert_equal "dateHeader", first[:internal_date_source]
    assert first[:never_mark_spam]
    assert_equal "message/rfc822", first[:content_type]
    assert_equal ["Postory-test/Succession Le Bihan"], first[:label_ids].map { |id| names[id] }
    assert_equal File.binread(@dir.join(@entries.first["file"])), first[:raw]
    assert_equal 2, service.imports.last[:label_ids].size
  end

  test "does not import again a mail already in the mailbox" do
    service = FakeService.new(present: @entries.first(3).pluck("message_id"))

    counts = TestMailbox::Importer.new(service:, manifest: @manifest, out: StringIO.new).call

    assert_equal({ imported: @entries.size - 3, skipped: 3 }, counts)
  end

  test "resets only the mails and labels under Postory-test" do
    service = FakeService.new(labels: ["Postory-test", "Postory-test/Succession", "Postory-tests", "Perso"],
                              labeled: { "Label_0" => [], "Label_1" => %w[m1 m2], "Label_2" => %w[m3],
                                         "Label_3" => %w[m4] })
    resetter = TestMailbox::Resetter.new(service:)

    assert_equal %w[m1 m2], resetter.message_ids
    assert_equal 2, resetter.call
    assert_equal %w[m1 m2], service.trashed
    assert_equal %w[Label_1 Label_0], service.deleted_labels
  end
end
