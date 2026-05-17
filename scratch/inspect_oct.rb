require 'pdf-reader'

file_path = '/home/denilson/claude/t1/accountability/data/sicoob_2023_10.pdf'
reader = PDF::Reader.new(file_path)
text = ""
reader.pages.each { |p| text << p.text << "\n" }
lines = text.split("\n").map(&:strip).reject(&:empty?)

# Find CRED.TR.CT.INTERCRE and surrounding context
lines.each_with_index do |line, i|
  if line.include?("CRED.TR.CT.INTERCRE") || line.include?("ACSIV")
    start = [0, i-3].max
    finish = [lines.size-1, i+8].min
    puts "=== Context around line #{i} ==="
    lines[start..finish].each_with_index do |l, j|
      puts "  [#{start+j}] '#{l}'"
    end
    puts ""
  end
end
