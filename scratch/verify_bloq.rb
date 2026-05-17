require_relative '../app/services/transaction_extractor_service'

file_path = '/home/denilson/claude/t1/accountability/data/sicoob_2024_3.pdf'
extractor = TransactionExtractorService.new(file_path)
transactions = extractor.extract

puts "Extracted #{transactions.size} transactions."
puts ""
dep_bloq = transactions.select { |t| t[:description].include?("DEP.CH.BLOQ") }
liber_bloq = transactions.select { |t| t[:description].include?("LIBER") }

if dep_bloq.empty?
  puts "✅ DEP.CH.BLOQ.1D-INTE descartado corretamente"
else
  puts "❌ DEP.CH.BLOQ ainda aparece:"
  dep_bloq.each { |t| puts "  #{t[:date]} | #{t[:description]} | #{t[:value]}" }
end

puts ""
puts "LIBER.DEPÓSITO BLOQ (mantido, pois é liberação do bloqueio):"
liber_bloq.each { |t| puts "  #{t[:date]} | #{t[:description]} | #{t[:value]}" }
