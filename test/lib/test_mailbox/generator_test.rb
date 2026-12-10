require "test_helper"

# Jeu de test de la boîte Gmail (#149) : les .eml générés, sans appeler Google
class TestMailbox::GeneratorTest < ActiveSupport::TestCase
  ME = "lea.test@example.com".freeze

  setup do
    @dir = Pathname(Dir.mktmpdir("test_mailbox"))
    scenarios = Dir[Rails.root.join("lib/test_mailbox/scenarios/*.yml")]
    @manifest = JSON.parse(File.read(TestMailbox::Generator.new(scenarios:, out_dir: @dir, mailbox: ME).call))
    @mails = @manifest.to_h { |entry| [entry["message_id"], Mail.read(@dir.join(entry["file"]).to_s)] }
  end

  teardown { FileUtils.rm_rf(@dir) }

  test "chains the replies of a thread on the Message-ID of the previous mails, with the same subject" do
    first, *replies = thread("achat_immobilier", 1)

    assert_equal 6, replies.size + 1
    assert_nil first.in_reply_to
    assert_equal "Offre d'achat — appartement rue de Siam", first.subject
    replies.each_with_index do |reply, index|
      previous = [first, *replies][0..index].map(&:message_id)
      assert_equal previous.last, reply.in_reply_to
      assert_equal previous, Array(reply.references)
      assert_equal "Re: Offre d'achat — appartement rue de Siam", reply.subject
    end
  end

  test "dates the mails at their scenario date, in Paris time, in increasing order within a thread" do
    first = thread("achat_immobilier", 1).first

    assert_equal Time.zone.parse("2026-10-03 18:12"), first.date.to_time
    assert_equal "+0200", first.header["Date"].value[/[+-]\d{4}\z/]
    @manifest.group_by { |entry| entry["message_id"][/\A[a-z_]+\.\d+/] }.each_value do |entries|
      dates = entries.map { |entry| Time.iso8601(entry["date"]) }
      assert_equal dates.sort, dates
    end
  end

  test "keeps the same Message-ID from one generation to the next, so a new import makes no duplicate" do
    again = JSON.parse(File.read(TestMailbox::Generator.new(scenarios: Dir[Rails.root.join(
      "lib/test_mailbox/scenarios/*.yml"
    )], out_dir: @dir, mailbox: ME).call))

    assert_equal @manifest.pluck("message_id"), again.pluck("message_id")
    assert_equal @manifest.size, @manifest.pluck("message_id").uniq.size
  end

  test "each scenario covers what the test mailbox needs (#149)" do
    { "achat_immobilier" => ["Achat appartement Brest", "compromis.pdf", "sophie.riou@etude-legall.example.org"],
      "succession" => ["Succession Le Bihan", "attestation-devolution.pdf", "maud.lebihan@example.net"] }
      .each do |slug, (label, piece, cc_only)|
      entries = @manifest.select { |entry| entry["file"].start_with?("#{slug}/") }
      mails = entries.map { |entry| @mails.fetch(entry["message_id"]) }

      assert entries.all? { |entry| entry["labels"].include?("Postory-test/#{label}") }, slug
      assert entries.any? { |entry| entry["labels"].size == 2 }, "#{slug} : un mail sous deux libellés"
      assert_operator entries.group_by { |entry| entry["file"][%r{/(\d+)-}, 1] }.values.map(&:size).max, :>=, 5
      versions = mails.flat_map(&:attachments).select { |file| file.filename == piece }.map(&:decoded).uniq
      assert_operator versions.size, :>=, 2, "#{slug} : deux versions de #{piece}"
      assert versions.all? { |pdf| pdf.start_with?("%PDF-1.4") }
      addresses = mails.flat_map { |mail| Array(mail.from) + Array(mail.to) }
      assert mails.any? { |mail| Array(mail.cc).include?(cc_only) }, slug
      assert_not_includes addresses, cc_only, "#{slug} : #{cc_only} n'apparaît qu'en copie"
    end
  end

  test "writes the test mailbox address for « moi », and only fictitious addresses for the others" do
    addresses = @mails.values.flat_map { |mail| Array(mail.from) + Array(mail.to) + Array(mail.cc) }.uniq

    assert_includes addresses, ME
    assert addresses.all? { |address| address == ME || address.match?(/\.example\.(com|org|net)\z|@example\.(com|org|net)\z/) },
           addresses.join(", ")
  end

  test "refuses a scenario that names an unknown interlocutor" do
    path = @dir.join("faux.yml")
    File.write(path, { "label" => "Faux", "people" => {},
                       "threads" => [{ "subject" => "S", "messages" => [{ "from" => "inconnu", "to" => "moi",
                                                                           "date" => "2026-10-01 10:00",
                                                                           "body" => "x" }] }] }.to_yaml)

    error = assert_raises(TestMailbox::Generator::InvalidScenario) do
      TestMailbox::Generator.new(scenarios: [path], out_dir: @dir.join("out"), mailbox: ME).call
    end
    assert_match "inconnu", error.message
  end

  test "builds each attachment from its extension: PDF, Word document or PNG image (#244)" do
    files = @mails.values.flat_map(&:attachments).index_by(&:filename)

    assert files.fetch("compromis.pdf").decoded.start_with?("%PDF-1.4")
    word = files.fetch("etat-date-lot-12.docx")
    assert_equal "application/vnd.openxmlformats-officedocument.wordprocessingml.document", word.mime_type
    assert word.decoded.start_with?("PK")
    photo = files.fetch("photo-sejour.png")
    assert_equal "image/png", photo.mime_type
    assert photo.decoded.start_with?("\x89PNG".b)
    assert_not_equal photo.decoded, files.fetch("photo-cuisine.png").decoded
  end

  test "refuses an attachment in a format the generator does not build" do
    path = @dir.join("bad.yml")
    File.write(path, <<~YAML)
      label: X
      people:
        a: { address: a@example.org }
      threads:
        - subject: S
          messages:
            - { from: a, to: moi, date: 2026-10-01 10:00, body: B, attachments: [{ name: x.zip }] }
    YAML

    assert_raises(TestMailbox::Generator::InvalidScenario) do
      TestMailbox::Generator.new(scenarios: [path], out_dir: @dir.join("bad"), mailbox: ME).call
    end
  end

  test "keeps the mail of the day aside, and dates it at generation time (#244)" do
    assert_not @manifest.any? { |entry| entry["file"].start_with?("demo_du_jour/") }

    scenarios = TestMailbox::Commands.scenario_paths(["demo_du_jour"])
    generator = TestMailbox::Generator.new(scenarios:, out_dir: @dir.join("jour"), mailbox: ME)
    manifest = JSON.parse(File.read(generator.call))

    assert_equal 1, manifest.size
    assert_equal ["Postory-test/Achat appartement Brest"], manifest.first["labels"]
    assert_in_delta Time.current, Time.iso8601(manifest.first["date"]), 2.minutes
  end

  test "selects the scenarios by name, all the ordinary ones by default (#244)" do
    names = ->(selection) { TestMailbox::Commands.scenario_paths(selection).map { |path| File.basename(path, ".yml") } }

    assert_equal %w[achat_immobilier succession], names.call([]).sort
    assert_equal ["succession"], names.call(["succession"])
    assert_raises(ArgumentError) { TestMailbox::Commands.scenario_paths(["inconnu"]) }
  end

  private

  def thread(slug, number)
    @manifest.select { |entry| entry["file"].start_with?(format("%<slug>s/%<n>02d-", slug:, n: number)) }
             .map { |entry| @mails.fetch(entry["message_id"]) }
  end
end
