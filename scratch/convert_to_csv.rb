require File.expand_path('../../config/environment', __FILE__)
require 'csv'

data_dir = Rails.root.join('data')
pattern = "*sicoob*.*"

puts "Iniciando conversão para CSV na pasta: #{data_dir}"

Dir.glob(File.join(data_dir, pattern)).sort.each do |file_path|
  ext = File.extname(file_path).downcase
  next unless ['.pdf', '.txt'].include?(ext)
  
  # Pula arquivos de texto que já possuem cabeçalhos de CSV
  begin
    first_line = File.read(file_path).lines.first.to_s.strip.downcase
    next if first_line.start_with?('id,') || first_line.start_with?('date,') || first_line.start_with?('data,')
  rescue
    next
  end

  puts "Processando: #{File.basename(file_path)}"
  
  extractor = TransactionExtractorService.new(file_path)
  raw_transactions = extractor.extract
  
  categorizer = TransactionCategorizerService.new(File.basename(file_path))
  categorized_transactions = categorizer.categorize(raw_transactions)
  
  next if categorized_transactions.empty?

  output_filename = File.basename(file_path, ext) + ".csv"
  output_path = File.join(data_dir, output_filename)

  CSV.open(output_path, "w") do |csv|
    csv << ["id", "date", "description", "value", "type", "details", "counter_account"]
    
    categorized_transactions.sort_by { |e| e[:date] }.each do |t|
      # Converte de centavos (2000) para formato decimal (20.00)
      formatted_value = sprintf("%.2f", t[:value] / 100.0)
      type_char = t[:nature] == 'CREDIT' ? 'C' : 'D'
      
      csv << [
        t[:id],
        t[:date].strftime("%d/%m/%Y"),
        t[:description],
        formatted_value,
        type_char,
        t[:details],
        t[:counter_account]
      ]
    end
  end
  
  puts "Gerado: #{output_filename}"
end

puts "\nConversão concluída! Revise os arquivos CSV gerados antes de importar."
