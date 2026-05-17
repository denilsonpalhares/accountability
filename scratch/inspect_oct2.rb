require 'pdf-reader'

file_path = '/home/denilson/claude/t1/accountability/data/sicoob_2023_10.pdf'
reader = PDF::Reader.new(file_path)
text = ""
reader.pages.each { |p| text << p.text << "\n" }
lines = text.split("\n").map(&:strip).reject(&:empty?)

# Show lines 18..34 for full context
lines[18..34].each_with_index do |l, j|
  puts "[#{18+j}] '#{l}'"
end
