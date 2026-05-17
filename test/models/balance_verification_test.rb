require "test_helper"

class BalanceVerificationTest < ActiveSupport::TestCase
  test "all balance verifications should match calculated entry balances" do
    errors = []
    
    BalanceVerification.includes(:account).find_each do |bv|
      account = bv.account
      end_date = Date.new(bv.year, bv.month, 1).end_of_month
      
      total_debit = EntryLine.joins(:journal_entry)
                             .where(account_id: account.id)
                             .where(nature: "DEBIT")
                             .where("journal_entries.date <= ?", end_date)
                             .sum(:value)
                             
      total_credit = EntryLine.joins(:journal_entry)
                              .where(account_id: account.id)
                              .where(nature: "CREDIT")
                              .where("journal_entries.date <= ?", end_date)
                              .sum(:value)
      
      calculated_balance = if account.nature == "DEBIT"
                            total_debit - total_credit
                          else
                            total_credit - total_debit
                          end
      
      if calculated_balance != bv.balance
        errors << "#{account.name} (#{bv.year}/#{bv.month}): " \
                  "Expected #{bv.balance}, got #{calculated_balance}"
      end
    end
    
    assert_empty errors, "Balance errors found:\n#{errors.join("\n")}"
  end
end
