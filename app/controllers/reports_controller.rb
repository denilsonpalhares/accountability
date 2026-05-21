class ReportsController < ApplicationController
  def income_statement
    @entity = Entity.find_by(name: 'Denilson')
    @year = params[:year] ? params[:year].to_i : 2026
    @months = (1..12).to_a

    @report = IncomeStatementService.new(@entity, year: @year).generate
  end

  def account_details
    @account = Account.find(params[:id])
    @year = params[:year]&.to_i
    @month = params[:month]&.to_i
    @cost_center_id = params[:cost_center_id]

    # Find available cost centers for this account
    @available_cost_centers = CostCenter.joins(entry_line_cost_centers: :entry_line)
                                        .where(entry_lines: { account_id: @account.id })
                                        .distinct
                                        .order(:name)

    @lines = @account.entry_lines.joins(:journal_entry)
    
    if @cost_center_id.present?
      @lines = @lines.joins(:cost_centers).where(cost_centers: { cost_center_id: @cost_center_id })
    end
    
    if @year && @month
      start_date = Date.new(@year, @month, 1)
      end_date = start_date.end_of_month
      
      # Calculate opening balance for the filtered period
      opening_lines = @account.entry_lines.joins(:journal_entry).where("journal_entries.date < ?", start_date)
      if @cost_center_id.present?
        opening_lines = opening_lines.joins(:cost_centers).where(cost_centers: { cost_center_id: @cost_center_id })
      end

      opening_debits = opening_lines.where(nature: "DEBIT").sum(:value)
      opening_credits = opening_lines.where(nature: "CREDIT").sum(:value)
      
      @opening_balance = if @account.nature == "DEBIT"
                          opening_debits - opening_credits
                        else
                          opening_credits - opening_debits
                        end
      
      @lines = @lines.where(journal_entries: { date: start_date..end_date })
    else
      @opening_balance = 0
    end

    @lines = @lines.order('journal_entries.date ASC, entry_lines.id ASC')
    
    @running_balance = @opening_balance
    @history = @lines.map do |line|
      change = if @account.nature == "DEBIT"
                 line.nature == "DEBIT" ? line.value : -line.value
               else
                 line.nature == "CREDIT" ? line.value : -line.value
               end
      @running_balance += change
      {
        journal_entry_id: line.journal_entry_id,
        date: line.journal_entry.date,
        description: line.journal_entry.description,
        nature: line.nature,
        value: line.value,
        balance: @running_balance
      }
    end
  end
  def year_analysis
    @entity = Entity.find_by(name: 'Denilson')
    @year = params[:year] ? params[:year].to_i : Date.today.year
    @filter = params[:filter] || 'moved'
    @available_years = JournalEntry.where(entity: @entity)
                                   .distinct
                                   .pluck(Arel.sql("EXTRACT(YEAR FROM date)::int"))
                                   .sort

    @report = YearAnalysisService.new(@entity, year: @year, filter: @filter).generate
  end

  def monthly_analysis
    @entity = Entity.find_by(name: 'Denilson')
    @year = params[:year] ? params[:year].to_i : Date.today.year
    @month = params[:month] ? params[:month].to_i : Date.today.month
    @filter = params[:filter] || 'moved'

    @report = MonthlyAnalysisService.new(@entity, year: @year, month: @month, filter: @filter).generate
  end
end
