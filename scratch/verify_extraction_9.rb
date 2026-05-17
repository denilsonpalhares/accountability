require_relative '../app/services/transaction_extractor_service'
require 'date'

file_path = '/home/denilson/claude/t1/accountability/data/sicoob_2023_9.pdf'
extractor = TransactionExtractorService.new(file_path)
transactions = extractor.extract

found = transactions.find { |t| t[:date].strftime("%d/%m") == "18/09" && t[:description] == "DEB.TR.CT.DIF.TIT." }

if found
  puts "Transaction found!"
  puts "Date: #{found[:date]}"
  puts "Description: #{found[:description]}"
  puts "Value: #{found[:value]}"
  puts "Details: #{found[:details]}"
else
  puts "Transaction NOT found."
  puts "Available dates on 18/09:"
  transactions.select { |t| t[:date].strftime("%d/%m") == "18/09" }.each do |t|
    puts "- #{t[:description]} | #{t[:value]}"
  end
end
