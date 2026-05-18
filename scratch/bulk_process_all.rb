# Script para processamento em lote de todos os arquivos definidos no mapping.yml
require File.expand_path('../../config/environment', __FILE__)

data_dir = Rails.root.join('data')
mapping_path = data_dir.join('mapping.yml')

unless File.exist?(mapping_path)
  puts "Arquivo mapping.yml não encontrado em #{mapping_path}"
  exit
end

mapping = YAML.load_file(mapping_path)
patterns = mapping['mappings'].map { |m| m['pattern'] }

puts "Iniciando processamento em lote para todos os padrões do mapping.yml"
puts "Padrões encontrados: #{patterns.join(', ')}"

all_entries = []
processed_files = Set.new

patterns.each do |pattern|
  Dir.glob(File.join(data_dir, pattern), File::FNM_CASEFOLD).sort.each do |file_path|
    next if processed_files.include?(file_path)
    # Only process CSV for now as per user preference for this script type, 
    # but we can allow others if they are in mapping
    next unless ['.csv', '.txt', '.pdf', '.imp'].include?(File.extname(file_path).downcase)
    
    puts "Processando arquivo: #{File.basename(file_path)}"
    extractor = TransactionExtractorService.new(file_path)
    raw_transactions = extractor.extract
    
    if raw_transactions.empty?
      puts "  ⚠️ Nenhuma transação extraída."
      next
    end

    categorizer = TransactionCategorizerService.new(File.basename(file_path))
    categorized_transactions = categorizer.categorize(raw_transactions)
    
    all_entries.concat(categorized_transactions)
    processed_files << file_path
  end
end

if all_entries.empty?
  puts "Nenhum lançamento encontrado para processar."
  exit
end

output_filename = "all_transactions.json"
output_path = File.join(data_dir, output_filename)
File.write(output_path, JSON.pretty_generate(all_entries.sort_by { |e| [e[:date], e[:id]] }))

puts "\nProcessamento concluído!"
puts "Arquivos processados: #{processed_files.size}"
puts "Total de lançamentos únicos: #{all_entries.size}"
puts "Arquivo consolidado gerado: #{output_path}"

puts "\n--- IMPORTAÇÃO PARA O BANCO DE DADOS ---"

entity = Entity.find_by(name: "Denilson")
if entity
  importer = LedgerImporterService.new(output_path, entity)
  import_result = importer.call
  puts "Importação concluída!"
  puts "Lançamentos importados: #{import_result[:imported]}"
  puts "Lançamentos ignorados (já existiam): #{import_result[:skipped]}"
  if import_result[:errors].any?
    puts "Erros encontrados: #{import_result[:errors].size}"
    puts import_result[:errors].first(10).join("\n")
    puts "..." if import_result[:errors].size > 10
  end
else
  puts "Entidade 'Denilson' não encontrada. Importação ignorada."
end
