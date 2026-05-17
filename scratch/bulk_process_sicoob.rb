# Script para processamento em lote dos PDFs do Sicoob
require File.expand_path('../../config/environment', __FILE__)

data_dir = Rails.root.join('data')

pattern = "*sicoob*.*"
output_filename = "sicoob.json"

puts "Iniciando processamento em lote na pasta: #{data_dir}"

all_entries = []

Dir.glob(File.join(data_dir, pattern)).sort.each do |file_path|
  next unless ['.csv'].include?(File.extname(file_path).downcase)
  
  puts "Processando arquivo: #{file_path}"
  extractor = TransactionExtractorService.new(file_path)
  raw_transactions = extractor.extract
  
  categorizer = TransactionCategorizerService.new(File.basename(file_path))
  categorized_transactions = categorizer.categorize(raw_transactions)
  
  all_entries.concat(categorized_transactions)
end

output_path = File.join(data_dir, output_filename)
File.write(output_path, JSON.pretty_generate(all_entries.sort_by { |e| e[:date] }))

result = {
  total_found: all_entries.size,
  output_path: output_path
}

puts "\nProcessamento concluído!"
puts "Total de lançamentos únicos: #{result[:total_found]}"
puts "Arquivo gerado: #{result[:output_path]}"

# Mostra as primeiras 5 linhas do JSON gerado
puts "\n--- PRIMEIROS LANÇAMENTOS DO sicoob.json ---"
system("head -n 25 #{result[:output_path]}")

puts "\n--- IMPORTAÇÃO PARA O BANCO DE DADOS ---"

entity = Entity.find_by(name: "Denilson")
if entity
  importer = LedgerImporterService.new(result[:output_path], entity)
  import_result = importer.call
  puts "Importação concluída!"
  puts "Lançamentos importados: #{import_result[:imported]}"
  puts "Lançamentos ignorados (já existiam): #{import_result[:skipped]}"
  if import_result[:errors].any?
    puts "Erros encontrados: #{import_result[:errors].size}"
    puts import_result[:errors].first(5).join("\n")
    puts "..." if import_result[:errors].size > 5
  end
else
  puts "Entidade 'Denilson' não encontrada. Importação ignorada."
end
