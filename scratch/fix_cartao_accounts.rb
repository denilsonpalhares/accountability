require 'csv'

# Mapeamento de descrição → counter_account correto
DESCRIPTION_MAP = {
  /ANUIDADE VISA P/i                  => 'banco',
  /DESC ANUIDADE USO VISA/i           => 'banco',
  /PAGAMENTO DEBITO EM CONTA/i        => 'sicoob',
  /PAGAMENTO-BOLETO BANCARIO/i        => 'sicoob',
  /BRITANIA ECO/i                     => 'casa',
  /HTM \*LigaCrypto/i                 => 'denilson_pessoal',
  /MLP\*Magalu/i                      => 'denilson_pessoal',
  /NETFLIX/i                          => 'netflix',
  /DL\*GOOGLE/i                       => 'denilson_pessoal',
  /NORTON/i                           => 'denilson_pessoal',
  /MP\*SMARTKITS/i                    => 'denilson_pessoal',
  /ALLIANZ SEGU/i                     => 'carro',
  /MERCADOLIVRE/i                     => 'compras',
}

data_dir = '/home/denilson/claude/t1/accountability/data'

# Arquivos de 11/2025 em diante
files_to_fix = Dir.glob(File.join(data_dir, 'sicoob_cartao_*.csv')).select do |f|
  base = File.basename(f)
  if base =~ /sicoob_cartao_(\d{4})_(\d+)\.csv/
    year = $1.to_i
    month = $2.to_i
    (year == 2025 && month >= 11) || year >= 2026
  end
end.sort

puts "Fixing #{files_to_fix.size} files:"

files_to_fix.each do |file_path|
  rows = CSV.read(file_path, headers: true)
  changed = 0

  updated_rows = rows.map do |row|
    desc = row['description'].to_s
    current = row['counter_account'].to_s.strip

    if current.empty? || current == 'filipe_palhares'
      new_account = DESCRIPTION_MAP.find { |pattern, _| desc =~ pattern }&.last
      if new_account
        row['counter_account'] = new_account
        changed += 1
      end
    end
    row
  end

  CSV.open(file_path, 'w') do |csv|
    csv << rows.headers
    updated_rows.each { |row| csv << row }
  end

  puts "  #{File.basename(file_path)}: #{changed} corrections"
end

puts "\nDone."
