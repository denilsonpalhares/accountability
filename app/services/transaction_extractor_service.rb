require 'pdf-reader'
require 'csv'

class TransactionExtractorService
  def initialize(file_path)
    @file_path = file_path
    @extension = File.extname(file_path).downcase
  end

  def extract
    return [] unless File.exist?(@file_path)

    text = extract_text
    first_line = text.lines.first.to_s.strip.downcase
    
    if @extension == '.csv' || @extension == '.imp' || first_line.start_with?('date,') || first_line.start_with?('data,')
      extract_from_csv(text)
    elsif @extension == '.txt'
      extract_from_txt(text)
    else
      extract_from_pdf(text)
    end
  end

  private

  def extract_text
    return File.read(@file_path) if @extension == '.txt' || @extension == '.csv' || @extension == '.imp'

    text = ""
    reader = PDF::Reader.new(@file_path)
    reader.pages.each do |page|
      text << page.text
      text << "\n"
    end
    text
  end

  def extract_from_pdf(text)
    lines = text.split("\n").map(&:strip).reject(&:empty?)
    transactions = []
    
    year_match = File.basename(@file_path).match(/(\d{4})/)
    year = year_match ? year_match[1] : Time.now.year.to_s

    pending_value = nil
    pending_suffix = nil

    i = 0
    while i < lines.size
      line = lines[i]
      
      # Tenta capturar um valor isolado que pode pertencer à próxima transação
      # Aceita ponto, espaço ou nada como separador de milhar
      # IMPORTANTE: o check !~ deve vir ANTES do =~ para não sobrescrever $1/$2
      if line !~ %r{^\d{2}/\d{2}} && line =~ /^([-+]?\d{1,3}(?:[\.\s]?\d{3})*,\d{2})\s*([DC])?$/
        pending_value = $1
        pending_suffix = $2
        i += 1
        next
      end

      # Regex para o cabeçalho da transação: DD/MM Descrição Valor[D/C][*]
      if line =~ %r{^(\d{2}/\d{2})\s+(.*?)(?:\s+([-+]?\d{1,3}(?:[\.\s]?\d{3})*,\d{2}))?\s*([DC])?(\*)?$}
        date_dm = $1
        description = $2.strip
        value_str = $3
        suffix = $4
        has_asterisk = $5
        
        # Se não encontrou valor na linha, tenta usar o valor pendente que veio de cima
        if value_str.nil? && pending_value
          value_str = pending_value
          suffix ||= pending_suffix
          pending_value = nil
          pending_suffix = nil
        end

        # Se ainda assim não achou valor, talvez esteja na linha de baixo (lookahead)
        if value_str.nil? && i + 1 < lines.size && lines[i+1] =~ /^([-+]?\d{1,3}(?:[\.\s]?\d{3})*,\d{2})\s*([DC])?$/
          value_str = $1
          suffix ||= $2
        end

        # Se ainda assim não achou valor, ignora a linha
        if value_str.nil?
          i += 1
          next
        end

        # Ignora saldos antes de capturar detalhes para não consumir as linhas seguintes
        if description.include?("SALDO DO DIA") || description.include?("SALDO ANTERIOR")
          i += 1
          next
        end

        current_line_idx = i
        i += 1
        details = []
        
        # Lookahead: captura as próximas linhas que NÃO começam com data DD/MM
        while i < lines.size && lines[i] !~ %r{^\d{2}/\d{2}}
          details << lines[i]
          i += 1
        end

        # Verifica se o último detalhe é um valor isolado que pertence à PRÓXIMA transação
        # Ex: CEMIG captura "2.200,00" como detalhe, mas esse valor é do CRED.TR.CT.INTERCRE seguinte
        if details.last =~ /^([-+]?\d{1,3}(?:[\.\s]?\d{3})*,\d{2})\s*([DC])?$/ && pending_value.nil?
          pending_value  = $1
          pending_suffix = $2
          details.pop
        end

        # Verifica se o D ou C caiu na linha de baixo
        if (suffix.nil? || suffix.empty?) && details.first =~ /^([DC])(\*)?$/
          suffix = $1
          has_asterisk = true if $2 == '*'
          line += " #{details.first}"
          details.shift
        end

        # Verifica se o asterisco veio como linha separada (ex: DEP.CH.BLOQ.1D-INTE)
        # Neste caso a transação é descritiva (bloqueio) sem efeito no saldo — descarta
        if details.first =~ /^\*$/
          has_asterisk = true
        end

        next if has_asterisk

        value_cents = (value_str.gsub(/[\.\s]/, '').gsub(',', '.').to_f * 100).round.abs
        
        raw_nature = if suffix == 'D'
                       'CREDIT'
                     elsif suffix == 'C'
                       'DEBIT'
                     else
                       'DEBIT'
                     end

        full_details = details.join(" | ")
        
        doc_match = full_details.match(/(\d{2,3}[\.\s]\d{3}[\.\s]\d{3}[\/\s]\d{4}[-\s]\d{2}|\d{3}[\.\s]\d{3}[\.\s]\d{3}[-\s]\d{2})/)
        document = doc_match ? doc_match[0] : nil

        transactions << {
          date: Date.parse("#{date_dm}/#{year}"),
          description: description,
          details: full_details,
          document: document,
          value: value_cents,
          raw_nature: raw_nature,
          raw_line: line,
          line_index: current_line_idx
        }
      else
        i += 1
      end
    end
    transactions
  end

  def extract_from_txt(text)
    lines = text.split("\n").map(&:strip).reject(&:empty?)
    transactions = []

    lines.each_with_index do |line, i|
      parts = line.split(',').map(&:strip)
      next if parts.size < 3

      date_str = parts[0]
      description = parts[1]
      
      value_part = parts.find { |p| p =~ /^-?\d+$/ }
      next unless value_part

      value_cents = value_part.to_i.abs
      raw_nature = value_part.to_i < 0 ? 'DEBIT' : 'CREDIT'
      txt_counter_acc = parts[parts.index(value_part) - 1] rescue nil

      transactions << {
        date: Date.parse(date_str),
        description: description,
        details: nil,
        document: nil,
        value: value_cents,
        raw_nature: raw_nature,
        raw_line: line,
        line_index: i,
        txt_counter_account: txt_counter_acc
      }
    rescue => e
      next
    end
    transactions
  end

  def extract_from_csv(text)
    transactions = []
    
    CSV.parse(text, headers: true, skip_blanks: true) do |row|
      row_hash = row.to_h.transform_keys { |k| k.to_s.strip.downcase }
      
      date_str = row_hash['date'] || row_hash['data']
      next if date_str.nil? || date_str.empty?
      
      description = row_hash['description'] || row_hash['descricao'] || row_hash['title']
      value_str = row_hash['value'] || row_hash['valor'] || row_hash['amount']
      
      type_str = row_hash['type'] || row_hash['tipo']
      details = row_hash['details'] || row_hash['detalhes']
      counter_account = row_hash['counter_account'] || row_hash['contra_conta'] || row_hash['contra conta']
      provided_id = row_hash['id']
      cost_center = row_hash['cost_center'] || row_hash['centro_custo'] || row_hash['centro de custo']

      value_str = value_str.to_s.strip
      value_cents = if value_str.include?('.') || value_str.include?(',')
                      if value_str.include?('.') && value_str.include?(',')
                        if value_str.index('.') < value_str.index(',')
                          value_str = value_str.gsub('.', '').gsub(',', '.')
                        else
                          value_str = value_str.gsub(',', '')
                        end
                      elsif value_str.include?(',')
                        value_str = value_str.gsub(',', '.')
                      end
                      (value_str.to_f * 100).round.abs
                    else
                      value_str.to_i.abs
                    end
      
      raw_nature = nil
      if type_str.to_s.upcase.start_with?('D')
        raw_nature = 'DEBIT'
      elsif type_str.to_s.upcase.start_with?('C')
        raw_nature = 'CREDIT'
      else
        raw_nature = value_str.to_s.include?('-') ? 'DEBIT' : 'CREDIT'
      end
      
      transactions << {
        date: Date.parse(date_str),
        description: description,
        details: details,
        document: nil,
        value: value_cents,
        raw_nature: raw_nature,
        raw_line: row.to_csv.strip,
        line_index: transactions.size,
        txt_counter_account: counter_account,
        provided_id: provided_id,
        cost_center: cost_center
      }
    rescue => e
      next
    end
    
    transactions
  end
end
