require 'pdf-reader'

file_path = '/home/denilson/claude/t1/accountability/data/sicoob_2023_9.pdf'
reader = PDF::Reader.new(file_path)
reader.pages.each_with_index do |page, i|
  puts "--- Page #{i+1} ---"
  puts page.text
end
