class YearAnalysisService
  def initialize(entity, year:, filter: 'moved')
    @entity = entity
    @year = year.to_i
    @filter = filter || 'moved'
    @year_start = Date.new(@year, 1, 1)
    @year_end = Date.new(@year, 12, 31)
  end

  def generate
    roots = @entity.accounts.where(parent_id: nil)
    data = roots.map { |root| build_node(root) }.compact

    {
      accounts: data,
      year: @year,
      filter: @filter,
      entity: @entity
    }
  end

  private

  def build_node(account)
    if account.is_analytic
      stats = calculate_account_stats(account)

      has_movement = stats[:months].any? { |m| m[:debits] != 0 || m[:credits] != 0 }
      has_balance  = stats[:year_opening] != 0 || stats[:months].any? { |m| m[:closing_balance] != 0 }

      should_include = case @filter
                       when 'moved'   then has_movement
                       when 'balance' then has_balance
                       else true
                       end

      return nil unless should_include

      {
        id: account.id,
        code: account.code,
        name: account.name,
        alias: account.alias,
        is_analytic: true,
        year_opening: stats[:year_opening],
        months: stats[:months],
        total_debits: stats[:months].sum { |m| m[:debits] },
        total_credits: stats[:months].sum { |m| m[:credits] },
        children: []
      }
    else
      children_data = account.children.map { |child| build_node(child) }.compact
      return nil if children_data.empty? && @filter != 'all'

      months = (1..12).map do |month_num|
        idx = month_num - 1
        {
          month: month_num,
          debits: children_data.sum { |c| c[:months][idx][:debits] },
          credits: children_data.sum { |c| c[:months][idx][:credits] },
          net_movement: children_data.sum { |c| c[:months][idx][:net_movement] },
          closing_balance: children_data.sum { |c| c[:months][idx][:closing_balance] }
        }
      end

      year_opening = children_data.sum { |c| c[:year_opening] }

      {
        id: account.id,
        code: account.code,
        name: account.name,
        alias: account.alias,
        is_analytic: false,
        year_opening: year_opening,
        months: months,
        total_debits: months.sum { |m| m[:debits] },
        total_credits: months.sum { |m| m[:credits] },
        children: children_data
      }
    end
  end

  def calculate_account_stats(account)
    opening_lines = account.entry_lines.joins(:journal_entry).where("journal_entries.date < ?", @year_start)
    year_opening  = compute_balance(account, opening_lines)

    year_lines = account.entry_lines.joins(:journal_entry)
                         .where(journal_entries: { date: @year_start..@year_end })

    debits_by_month  = year_lines.where(nature: "DEBIT")
                                 .group("EXTRACT(MONTH FROM journal_entries.date)::int")
                                 .sum(:value)
    credits_by_month = year_lines.where(nature: "CREDIT")
                                 .group("EXTRACT(MONTH FROM journal_entries.date)::int")
                                 .sum(:value)

    running = year_opening
    months = (1..12).map do |m|
      debits  = debits_by_month[m]  || 0
      credits = credits_by_month[m] || 0
      movement = account.nature == "DEBIT" ? debits - credits : credits - debits
      running += movement
      { month: m, debits: debits, credits: credits, net_movement: movement, closing_balance: running }
    end

    { year_opening: year_opening, months: months }
  end

  def compute_balance(account, lines)
    d = lines.where(nature: "DEBIT").sum(:value)
    c = lines.where(nature: "CREDIT").sum(:value)
    account.nature == "DEBIT" ? d - c : c - d
  end
end
