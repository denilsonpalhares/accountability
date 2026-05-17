namespace :balance do
  desc "Verifica se os saldos na tabela de conferência batem com as journal entries"
  task verify: :environment do
    puts "Iniciando verificação de saldos..."
    puts "--------------------------------------------------"
    
    errors_found = false
    
    BalanceVerification.includes(:account).order(:year, :month).each do |bv|
      account = bv.account
      end_date = Date.new(bv.year, bv.month, 1).end_of_month
      
      # Busca todas as linhas de lançamento desta conta até a data final do mês
      lines = EntryLine.joins(:journal_entry)
                       .where(account_id: account.id)
                       .where("journal_entries.date <= ?", end_date)
      
      total_debit = lines.where(nature: "DEBIT").sum(:value)
      total_credit = lines.where(nature: "CREDIT").sum(:value)
      
      calculated_balance = if account.nature == "DEBIT"
                            total_debit - total_credit
                          else
                            total_credit - total_debit
                          end
      
      diff = calculated_balance - bv.balance
      
      status_icon = diff == 0 ? "✅" : "❌"
      month_str = "#{bv.year}/#{format('%02d', bv.month)}"
      
      printf("%s [%s] %-15s | Esperado: %12.2f | Calc: %12.2f | Dif: %12.2f\n", 
             status_icon, 
             month_str, 
             account.name, 
             bv.balance / 100.0, 
             calculated_balance / 100.0, 
             diff / 100.0)
      
      errors_found = true if diff != 0
    end
    
    puts "--------------------------------------------------"
    if errors_found
      puts "Verificação finalizada com ERROS de saldo encontrados."
      exit 1
    else
      puts "Verificação finalizada: Todos os saldos conferem!"
    end
  end
end
