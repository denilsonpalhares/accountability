require_relative '../app/services/transaction_extractor_service'

file_path = '/home/denilson/claude/t1/accountability/data/sicoob_2023_10.pdf'
extractor = TransactionExtractorService.new(file_path)
transactions = extractor.extract

puts "Extracted #{transactions.size} transactions."
puts ""
puts "=== Transactions around 06/10 ==="
transactions.select { |t| t[:date].strftime("%d/%m") == "06/10" }.each do |t|
  puts "Date: #{t[:date].strftime("%d/%m")} | Desc: #{t[:description]} | Val: #{'%.2f' % (t[:value]/100.0)} | Nature: #{t[:raw_nature]}"
  puts "  Details: #{t[:details]}" if t[:details] && !t[:details].empty?
end
