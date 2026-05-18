class LedgerImporterService
  def initialize(json_path, entity)
    @json_path = json_path
    @entity = entity
  end

  def call
    unless File.exist?(@json_path)
      puts "Arquivo não encontrado: #{@json_path}"
      return { imported: 0, skipped: 0, errors: [] }
    end

    data = JSON.parse(File.read(@json_path))
    imported = 0
    skipped = 0
    errors = []

    ActiveRecord::Base.transaction do
      data.each do |transaction|
        # Busca a entrada pelo ID único para evitar duplicidade
        journal = JournalEntry.find_by(entity: @entity, reference: transaction['id'])
        
        if journal
          skipped += 1
          next
        end

        begin
          description_text = transaction['description'] + (transaction['details'] ? " - #{transaction['details']}" : "")
          if transaction['cost_center'] && !transaction['cost_center'].empty?
            description_text += " [CC: #{transaction['cost_center']}]"
          end

          journal = JournalEntry.create!(
            entity: @entity,
            date: transaction['date'],
            reference: transaction['id'],
            description: description_text,
            status: "POSTED"
          )

          # Alias primário
          account1 = Account.find_by!(entity: @entity, alias: transaction['account_alias'])
          entry_line1 = EntryLine.create!(
            journal_entry: journal,
            account: account1,
            nature: transaction['nature'],
            value: transaction['value']
          )

          # Contra-conta
          counter_alias = transaction['counter_account'] || 'desconhecido'
          account2 = Account.find_by!(entity: @entity, alias: counter_alias)
          counter_nature = transaction['nature'] == 'DEBIT' ? 'CREDIT' : 'DEBIT'
          entry_line2 = EntryLine.create!(
            journal_entry: journal,
            account: account2,
            nature: counter_nature,
            value: transaction['value']
          )

          if transaction['cost_center'] && !transaction['cost_center'].empty?
            cc = CostCenter.find_or_create_by!(entity: @entity, code: transaction['cost_center']) do |c|
              c.name = "Centro de custo #{transaction['cost_center']}"
            end
            EntryLineCostCenter.create!(
              entry_line: entry_line1,
              cost_center: cc,
              value: transaction['value']
            )
            EntryLineCostCenter.create!(
              entry_line: entry_line2,
              cost_center: cc,
              value: transaction['value']
            )
          end

          imported += 1
        rescue => e
          errors << "Erro ao importar #{transaction}: #{e.message}"
        end
      end
    end

    { imported: imported, skipped: skipped, errors: errors }
  end
end
