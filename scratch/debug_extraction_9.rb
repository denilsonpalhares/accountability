require_relative '../app/services/transaction_extractor_service'
require 'date'

file_path = '/home/denilson/claude/t1/accountability/data/sicoob_2023_9.pdf'
extractor = TransactionExtractorService.new(file_path)
transactions = extractor.extract

puts "Extracted #{transactions.size} transactions."
transactions.each do |t|
  if t[:date].strftime("%d/%m") == "18/09" || t[:date].strftime("%d/%m") == "15/09"
    puts "Date: #{t[:date].strftime("%d/%m")} | Desc: #{t[:description]} | Val: #{t[:value]}"
  end
end
