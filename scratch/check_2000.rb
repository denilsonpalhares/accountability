require 'pdf-reader'

file_path = '/home/denilson/claude/t1/accountability/data/sicoob_2023_9.pdf'
reader = PDF::Reader.new(file_path)
text = ""
reader.pages.each { |p| text << p.text << "\n" }
lines = text.split("\n").map(&:strip).reject(&:empty?)

regex_val = /^([-+]?\d{1,3}(?:[\.\s]\d{3})*,\d{2})\s*([DC])?$/

lines.each do |line|
  if line.include?("2.000,00")
    puts "Line: '#{line}'"
    if line =~ regex_val
      puts "  MATCHED isolated value! $1: '#{$1}'"
    else
      puts "  FAILED isolated value match."
    end
  end
end
