require 'pdf-reader'
require 'csv'

class TransactionExtractorService
  PT_MONTHS = {
    'JANEIRO' => 1,  'JAN' => 1,
    'FEVEREIRO' => 2, 'FEV' => 2,
    'MARÇO' => 3,    'MAR' => 3,
    'ABRIL' => 4,    'ABR' => 4,
    'MAIO' => 5,     'MAI' => 5,
    'JUNHO' => 6,    'JUN' => 6,
    'JULHO' => 7,    'JUL' => 7,
    'AGOSTO' => 8,   'AGO' => 8,
    'SETEMBRO' => 9, 'SET' => 9,
    'OUTUBRO' => 10, 'OUT' => 10,
    'NOVEMBRO' => 11, 'NOV' => 11,
    'DEZEMBRO' => 12, 'DEZ' => 12
  }.freeze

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
    elsif @extension == '.pdf' && File.basename(@file_path) =~ /\ANU_909/i
      extract_from_nubank_pdf(text)
    else
      extract_from_pdf(text)
    end
  end

  def extract_metadata
    return {} unless File.exist?(@file_path) && @extension == '.pdf'

    text = extract_text
    extract_pdf_metadata(text)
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

  def extract_from_nubank_pdf(text)
    transactions = []

    period_end = parse_nubank_period_end(text)

    # Rendimento líquido → lançamento de juros (apenas para extratos mensais completos)
    if period_end && period_end == period_end.end_of_month
      rend_match = text.match(/Rendimento\s+l[íi]quido\s+\+?\s*([\d\.\s]+,\d{2})/i)
      if rend_match
        rend_cents = (rend_match[1].gsub(/[\.\s]/, '').gsub(',', '.').to_f * 100).round
        if rend_cents > 0
          transactions << {
            date:                period_end,
            description:         'Rendimento líquido',
            details:             nil,
            document:            nil,
            value:               rend_cents,
            raw_nature:          'DEBIT',
            raw_line:            rend_match[0],
            line_index:          0,
            txt_counter_account: 'juros'
          }
        end
      end
    end

    # Trabalha apenas dentro da seção "Movimentações"
    mov_idx    = text.index(/Movimenta[çc][õo]es/i)
    return transactions unless mov_idx
    footer_idx = text.index(/O saldo l[íi]quido/i) || text.length
    section    = text[mov_idx...footer_idx]

    lines = section.split("\n").map(&:strip).reject(&:empty?)

    # Cabeçalho com data: "DD MON YYYY Total de entradas/saídas +/- X,XX"
    dated_re    = /\A(\d{2})\s+([A-Z]{3})\s+(\d{4})\s+Total de (entradas|sa[íi]das)\s+[+\-]\s*([\d\.\s]+,\d{2})/i
    # Cabeçalho sem data (herda a data anterior): "Total de entradas/saídas +/- X,XX"
    dateless_re = /\ATotal de (entradas|sa[íi]das)\s+[+\-]\s*([\d\.\s]+,\d{2})/i

    current_date = nil
    i = 0

    while i < lines.size
      line = lines[i]

      if (m = line.match(dated_re))
        current_date = Date.new(m[3].to_i, PT_MONTHS[m[2].upcase], m[1].to_i)
        direction    = m[4]
        value_str    = m[5]
      elsif (m = line.match(dateless_re))
        direction = m[1]
        value_str = m[2]
      else
        i += 1
        next
      end

      raw_nature  = direction.downcase.include?('entrada') ? 'DEBIT' : 'CREDIT'
      value_cents = (value_str.gsub(/[\.\s]/, '').gsub(',', '.').to_f * 100).round

      i += 1

      # Coleta linhas de detalhe até o próximo cabeçalho
      detail_lines = []
      while i < lines.size &&
            !lines[i].match(dated_re) &&
            !lines[i].match(dateless_re)
        detail_lines << lines[i]
        i += 1
      end

      # Remove linhas que são só valores numéricos (repetem o total do cabeçalho)
      detail_lines.reject! { |l| l =~ /\A[+\-]?\s*[\d\.\s]+,\d{2}\z/ }

      description  = detail_lines.shift&.gsub(/\s{2,}/, ' ')&.strip || ''
      full_details = detail_lines.map { |l| l.gsub(/\s{2,}/, ' ').strip }.join(' | ')

      next unless current_date

      transactions << {
        date:        current_date,
        description: description,
        details:     full_details.empty? ? nil : full_details,
        document:    nil,
        value:       value_cents,
        raw_nature:  raw_nature,
        raw_line:    line,
        line_index:  transactions.size
      }
    end

    transactions
  end

  def parse_nubank_period_end(text)
    mon_re = PT_MONTHS.keys.join('|')
    m = text.match(/a\s*(\d{2})\s*(?:DE\s*)?(#{mon_re})\s*(?:DE\s*)?(\d{4})/i)
    return nil unless m
    Date.new(m[3].to_i, PT_MONTHS[m[2].upcase], m[1].to_i)
  rescue
    nil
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
      if line !~ %r{^(?:\d{2}/\d{2}|\d{2}\s+[A-Z]{3}\s+\d{4})} && line =~ /^([-+]?\d{1,3}(?:[\.\s]?\d{3})*,\d{2})\s*([DC])?$/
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
      elsif line =~ %r{^(\d{2})\s+([A-Z]{3})\s+(\d{4})\s+(.*?)(?:\s+([-+]?\s*\d{1,3}(?:[\.\s]?\d{3})*,\d{2}))?$}
        date_dm = "#{$1} #{$2} #{$3}"
        description = $4.strip
        value_str = $5
        suffix = nil
        has_asterisk = nil
      else
        i += 1
        next
      end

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
        
        # Lookahead: captura as próximas linhas que NÃO começam com data DD/MM ou DD MON AAAA
        # nem com texto de rodapé típico de extrato
        footer_regex = %r{^(?:O saldo líquido|Não nos responsabilizamos|Asseguramos a autenticidade|NuFinanceira|NuPagamentos|Extrato gerado dia|Tem alguma dúvida|Caso a solução fornecida|Atendimento|CNPJ:)}i
        while i < lines.size && lines[i] !~ %r{^(?:\d{2}/\d{2}|\d{2}\s+[A-Z]{3}\s+\d{4})} && lines[i] !~ footer_regex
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
                     elsif value_str.strip.start_with?('-')
                       'DEBIT'
                     else
                       'CREDIT'
                     end

        full_details = details.join(" | ")
        
        doc_match = full_details.match(/(\d{2,3}[\.\s]\d{3}[\.\s]\d{3}[\/\s]\d{4}[-\s]\d{2}|\d{3}[\.\s]\d{3}[\.\s]\d{3}[-\s]\d{2})/)
        document = doc_match ? doc_match[0] : nil

        parsed_date = if date_dm.include?('/')
                        Date.parse("#{date_dm}/#{year}")
                      else
                        day, mon_str, yr = date_dm.split
                        Date.new(yr.to_i, PT_MONTHS.fetch(mon_str.upcase), day.to_i)
                      end

        transactions << {
          date: parsed_date,
          description: description,
          details: full_details,
          document: document,
          value: value_cents,
          raw_nature: raw_nature,
          raw_line: line,
          line_index: current_line_idx
        }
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
      
      description = row_hash['description'] || row_hash['descricao'] || row_hash['descrição'] || row_hash['title']
      value_str = row_hash['value'] || row_hash['valor'] || row_hash['amount']

      type_str = row_hash['type'] || row_hash['tipo']
      details = row_hash['details'] || row_hash['detalhes']
      counter_account = row_hash['counter_account'] || row_hash['contra_conta'] || row_hash['contra conta']
      provided_id = row_hash['id'] || row_hash['identificador']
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

  def extract_pdf_metadata(text)
    metadata = {}

    metadata[:end_date] = parse_nubank_period_end(text)

    balance_match = text.match(/Saldo\s+final\s+do\s+per[íi]odo\s+([+-]?\d{1,3}(?:[\.\s]?\d{3})*,\d{2})/i)
    if balance_match
      metadata[:balance] = (balance_match[1].gsub(/[\.\s]/, '').gsub(',', '.').to_f * 100).round.abs
    end

    metadata
  end
end
