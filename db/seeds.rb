# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).

puts "Starting seeding process..."

# 1. Accounts and Entities
load Rails.root.join("db", "seeds", "accounts.rb")

# 2. SICOOB Balances
load Rails.root.join("db", "seeds", "sicoob_balances.rb")

# 3. Nubank Balances
load Rails.root.join("db", "seeds", "nubank_balances.rb")

# 3. Journal Entries (if needed, currently empty in previous version)
# journal_entries_data = []
# ... logic to seed journal entries ...

puts "Seeding completed successfully."
