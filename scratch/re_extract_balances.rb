require 'pdf-reader'
require 'json'

# Regex to capture balance and suffix C/D
BALANCE_REGEX = /(?:SALDO DO DIA|SALDO EM CONTA:)\s*([-+]?\d{1,3}(?:\.\d{3})*,\d{2})\s*([DC])?/i

def extract_balance(file_path)
  begin
    reader = PDF::Reader.new(file_path)
    final_balance = nil
    
    # Read pages in reverse to find the last balance
    reader.pages.reverse_each do |page|
      lines = page.text.split("\n").map(&:strip).reject(&:empty?)
      lines.reverse_each do |line|
        if line =~ BALANCE_REGEX
          value_str = $1
          suffix = $2
          value_cents = (value_str.gsub('.', '').gsub(',', '.').to_f * 100).round
          final_balance = suffix == 'D' ? -value_cents : value_cents
          return final_balance
        end
      end
    end
    final_balance
  rescue => e
    puts "Error reading #{file_path}: #{e.message}"
    nil
  end
end

results = []
# Ensure we use absolute paths correctly
data_dir = "/home/denilson/claude/t1/accountability/data"
Dir.glob("#{data_dir}/sicoob_*.pdf").each do |pdf_path|
  match = File.basename(pdf_path).match(/sicoob_(\d{4})_(\d{1,2})\.pdf/)
  next unless match
  
  year = match[1].to_i
  month = match[2].to_i
  balance_cents = extract_balance(pdf_path)
  
  if balance_cents
    results << { year: year, month: month, balance: balance_cents }
  end
end

# Sort by year and month
results.sort_by! { |r| [r[:year], r[:month]] }

# Format the output as JSON
File.write("/home/denilson/claude/t1/accountability/db/migrate/sicoob.json", JSON.pretty_generate(results))
puts "Successfully wrote #{results.size} balances to db/migrate/sicoob.json"
