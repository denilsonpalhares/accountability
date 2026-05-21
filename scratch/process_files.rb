require File.expand_path('../../config/environment', __FILE__)
require 'csv'
require 'json'

data_dir = Rails.root.join('data')
raw_dir = data_dir.join('raw')
imp_dir = data_dir.join('imp')
nubank_json_path = Rails.root.join('db', 'migrate', 'nubank.json')

unless Dir.exist?(raw_dir)
  raise "Diretório de arquivos brutos não encontrado em #{raw_dir}"
end

puts "Processando arquivos .csv e .pdf de #{raw_dir}"

raw_files = Dir.glob(File.join(raw_dir, '**', '*.{csv,pdf}'), File::FNM_CASEFOLD).sort

if raw_files.empty?
  puts "Nenhum arquivo .csv ou .pdf encontrado em #{raw_dir}"
  exit 0
end

# Carrega o nubank.json existente
nubank_balances = if File.exist?(nubank_json_path)
                     JSON.parse(File.read(nubank_json_path))
                   else
                     []
                   end

raw_files.each do |file_path|
  ext = File.extname(file_path).downcase
  basename = File.basename(file_path)
  output_filename = "#{File.basename(file_path, ext)}.imp"
  year = basename.match(/20\d\d/)&.to_s
  year_dir = year ? File.join(imp_dir, year) : imp_dir
  FileUtils.mkdir_p(year_dir)
  output_path = File.join(year_dir, output_filename)

  puts "Processando arquivo: #{basename}"

  if ext == '.csv'
    first_line = File.read(file_path).lines.first.to_s.strip
    if first_line.downcase.start_with?('id,')
      puts "  ℹ️  Arquivo CSV já está em formato de importação — será pulado."
      next
    end
  end

  # Verifica se o arquivo .imp correspondente já existe
  if File.exist?(output_path)
    puts "  ℹ️  Arquivo .imp já existe — será pulado."
    next
  end

  extractor = TransactionExtractorService.new(file_path)
  raw_transactions = extractor.extract

  # PDFs Nubank: extrai metadados e atualiza nubank.json independente de ter transações
  if ext == '.pdf' && basename.include?('NU_') && basename.include?('909105829')
    metadata = extractor.extract_metadata
    if metadata[:end_date] && !metadata[:balance].nil?
      end_date = metadata[:end_date]
      balance  = metadata[:balance]
      existing = nubank_balances.find { |e| e['year'] == end_date.year && e['month'] == end_date.month }
      if existing
        existing['balance'] = balance
        puts "  ✓ Atualizado: #{end_date.strftime('%B/%Y')} = R$ #{balance / 100.0}"
      else
        nubank_balances << { 'year' => end_date.year, 'month' => end_date.month, 'balance' => balance }
        puts "  ✓ Adicionado: #{end_date.strftime('%B/%Y')} = R$ #{balance / 100.0}"
      end
    end
  end

  if raw_transactions.nil? || raw_transactions.empty?
    puts "  ℹ️  Nenhuma movimentação — saldo registrado, IMP não gerado."
    next
  end

  categorizer = TransactionCategorizerService.new(basename)
  categorized_transactions = categorizer.categorize(raw_transactions)

  if categorized_transactions.nil? || categorized_transactions.empty?
    raise "Falha ao processar #{basename}: nenhuma transação categorizada"
  end

  CSV.open(output_path, 'w') do |csv|
    csv << %w[id date description value type details counter_account]

    categorized_transactions.sort_by { |transaction| transaction[:date] }.each do |transaction|
      formatted_value = sprintf('%.2f', transaction[:value] / 100.0)
      type_char = transaction[:nature] == 'CREDIT' ? 'C' : 'D'

      csv << [
        transaction[:id],
        transaction[:date].strftime('%d/%m/%Y'),
        transaction[:description],
        formatted_value,
        type_char,
        transaction[:details],
        transaction[:counter_account]
      ]
    end
  end

  puts "Gerado: #{output_filename}"
end

# Salva o arquivo nubank.json atualizado
nubank_balances.sort_by! { |e| [e['year'], e['month']] }
File.write(nubank_json_path, JSON.pretty_generate(nubank_balances))
puts "\n✓ Arquivo #{nubank_json_path} atualizado."

puts "\nProcessamento concluído! #{raw_files.size} arquivo(s) processado(s)."
