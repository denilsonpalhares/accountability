require 'csv'

data_dir = '/home/denilson/claude/t1/accountability/data'

Dir.glob(File.join(data_dir, 'sicoob_cartao_*.csv')).each do |file_path|
  base = File.basename(file_path)
  
  if base =~ /sicoob_cartao_(\d{4})_(\d+)\.csv/
    year = $1
    month = $2.rjust(2, '0')
    cost_center_code = "#{year}_#{month}"
    
    rows = CSV.read(file_path, headers: true)
    
    # Check if column already exists
    unless rows.headers.include?('centro_custo')
      rows.each do |row|
        row['centro_custo'] = cost_center_code
      end
      
      CSV.open(file_path, 'w') do |csv|
        headers = rows.headers
        headers << 'centro_custo' unless headers.include?('centro_custo')
        csv << headers
        rows.each do |row|
          csv << row.fields(*headers)
        end
      end
      puts "Updated #{base} with centro_custo: #{cost_center_code}"
    end
  end
end
