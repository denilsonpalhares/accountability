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
      if line =~ /^([-+]?\d{1,3}(?:[\.\s]?\d{3})*,\d{2})\s*([DC])?$/ && line !~ %r{^\d{2}/\d{2}}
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

        # Verifica se o D ou C caiu na linha de baixo
        if (suffix.nil? || suffix.empty?) && details.first =~ /^([DC])(\*)?$/
          suffix = $1
          has_asterisk = true if $2 == '*'
          line += " #{details.first}"
          details.shift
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
