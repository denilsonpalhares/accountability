# Extrai transações de um PDF Nubank e gera o arquivo .imp correspondente em data/imp/
# Uso: rails runner scratch/pdf_to_imp.rb data/raw/NU_909105829_01JAN2026_31JAN2026.pdf
require File.expand_path('../../config/environment', __FILE__)

pdf_path = ARGV[0]
unless pdf_path
  puts "Uso: rails runner scratch/pdf_to_imp.rb <caminho_do_pdf>"
  exit 1
end

pdf_path = Rails.root.join(pdf_path).to_s unless pdf_path.start_with?('/')

unless File.exist?(pdf_path)
  puts "Arquivo não encontrado: #{pdf_path}"
  exit 1
end

file_name = File.basename(pdf_path)
imp_name  = file_name.sub(/\.pdf$/i, '.imp')
year      = file_name.match(/20\d\d/)&.to_s || 'outros'
imp_dir   = Rails.root.join('data', 'imp', year)
FileUtils.mkdir_p(imp_dir)
imp_path  = imp_dir.join(imp_name)

puts "Extraindo: #{file_name}"
extractor    = TransactionExtractorService.new(pdf_path)
transactions = extractor.extract

if transactions.empty?
  puts "Nenhuma transação extraída."
  exit 1
end

categorizer   = TransactionCategorizerService.new(file_name)
categorized   = categorizer.categorize(transactions)

require 'csv'

CSV.open(imp_path, 'w') do |csv|
  csv << %w[id date description value type details counter_account]
  categorized.each do |t|
    csv << [
      t[:id],
      t[:date].strftime('%d/%m/%Y'),
      t[:description],
      t[:value] / 100.0,
      t[:nature] == 'DEBIT' ? 'D' : 'C',
      t[:details],
      t[:counter_account]
    ]
  end
end

puts "Gerado: #{imp_path}"
puts "Transações: #{categorized.size}"
puts "\nRevisão rápida (primeiras 5):"
categorized.first(5).each do |t|
  puts "  #{t[:date]} | #{t[:description][0..40]} | #{t[:value] / 100.0} | #{t[:counter_account]}"
end
