line = "18/09   DEB.TR.CT.DIF.TIT.                                                    D"
regex = %r{^(\d{2}/\d{2})\s+(.*?)(?:\s+([-+]?\d{1,3}(?:[\.\s]\d{3})*,\d{2}))?\s*([DC])?(\*)?$}

if line =~ regex
  puts "Match!"
  puts "1: #{$1}"
  puts "2: #{$2}"
  puts "3: #{$3}"
  puts "4: #{$4}"
  puts "5: #{$5}"
else
  puts "No match."
end
