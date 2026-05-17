class MonthlyAnalysisService
  def initialize(entity, year:, month:, filter: 'moved')
    @entity = entity
    @year = year.to_i
    @month = month.to_i
    @filter = filter || 'moved'
    @start_date = Date.new(@year, @month, 1)
    @end_date = @start_date.end_of_month
  end

  def generate
    # Root accounts
    roots = @entity.accounts.where(parent_id: nil)
    
    # Build data tree
    data = roots.map { |root| build_node(root) }.compact

    {
      accounts: data,
      year: @year,
      month: @month,
      filter: @filter,
      entity: @entity
    }
  end

  private

  def build_node(account)
    if account.is_analytic
      stats = calculate_account_stats(account)
      
      should_include = case @filter
                       when 'moved'
                         stats[:debits] != 0 || stats[:credits] != 0
                       when 'balance'
                         stats[:opening_balance] != 0 || stats[:debits] != 0 || stats[:credits] != 0
                       else # 'all'
                         true
                       end

      return nil unless should_include

      {
        id: account.id,
        code: account.code,
        name: account.name,
        alias: account.alias,
        is_analytic: true,
        opening_balance: stats[:opening_balance],
        debits: stats[:debits],
        credits: stats[:credits],
        closing_balance: stats[:closing_balance],
        children: []
      }
    else
      children_data = account.children.map { |child| build_node(child) }.compact
      
      # For synthetic accounts, we only show them if they have included children,
      # OR if we are in 'all' mode.
      return nil if children_data.empty? && @filter != 'all'

      opening_balance = children_data.sum { |c| c[:opening_balance] }
      debits = children_data.sum { |c| c[:debits] }
      credits = children_data.sum { |c| c[:credits] }
      closing_balance = children_data.sum { |c| c[:closing_balance] }

      {
        id: account.id,
        code: account.code,
        name: account.name,
        alias: account.alias,
        is_analytic: false,
        opening_balance: opening_balance,
        debits: debits,
        credits: credits,
        closing_balance: closing_balance,
        children: children_data
      }
    end
  end

  def calculate_account_stats(account)
    # Opening Balance
    opening_lines = account.entry_lines.joins(:journal_entry).where("journal_entries.date < ?", @start_date)
    opening_debits = opening_lines.where(nature: "DEBIT").sum(:value)
    opening_credits = opening_lines.where(nature: "CREDIT").sum(:value)
    
    opening_balance = if account.nature == "DEBIT"
                        opening_debits - opening_credits
                      else
                        opening_credits - opening_debits
                      end

    # Current Month Movements
    month_lines = account.entry_lines.joins(:journal_entry).where(journal_entries: { date: @start_date..@end_date })
    debits = month_lines.where(nature: "DEBIT").sum(:value)
    credits = month_lines.where(nature: "CREDIT").sum(:value)

    # Closing Balance
    closing_balance = opening_balance + (account.nature == "DEBIT" ? (debits - credits) : (credits - debits))

    {
      opening_balance: opening_balance,
      debits: debits,
      credits: credits,
      closing_balance: closing_balance
    }
  end
end
