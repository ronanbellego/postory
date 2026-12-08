namespace :documents do
  desc "Met en file d'attente l'extraction des documents existants"
  task extract_text: :environment do
    count = 0

    Document.find_each do |document|
      next unless document.file.attached?
      next unless %w[pending failed].include?(document.extraction_status)

      ExtractDocumentTextJob.perform_later(document.id)
      count += 1
    end

    puts "#{count} document(s) mis en file d'attente."
  end
end
