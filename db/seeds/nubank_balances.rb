# db/seeds/nubank_balances.rb
require 'json'

puts "Seeding Nubank balances from JSON..."

denilson = Entity.find_by!(name: "Denilson")
nubank = Account.find_by!(entity: denilson, alias: "nubank")

json_path = Rails.root.join("db", "migrate", "nubank.json")

if File.exist?(json_path)
  balances = JSON.parse(File.read(json_path))
  balances.each do |data|
    bv = BalanceVerification.find_or_initialize_by(
      account: nubank,
      year: data["year"],
      month: data["month"]
    )
    bv.balance = data["balance"]
    bv.save!
  end
  puts "  - Seeded #{balances.size} balances for Nubank"
else
  puts "  - Warning: nubank.json not found in db/migrate/"
end
