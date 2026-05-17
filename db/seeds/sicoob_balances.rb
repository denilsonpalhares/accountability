# db/seeds/sicoob_balances.rb
require 'json'

puts "Seeding SICOOB balances from JSON..."

denilson = Entity.find_by!(name: "Denilson")
sicoob = Account.find_by!(entity: denilson, alias: "sicoob")

json_path = Rails.root.join("db", "migrate", "sicoob.json")

if File.exist?(json_path)
  balances = JSON.parse(File.read(json_path))
  balances.each do |data|
    bv = BalanceVerification.find_or_initialize_by(
      account: sicoob,
      year: data["year"],
      month: data["month"]
    )
    bv.balance = data["balance"]
    bv.save!
  end
  puts "  - Seeded #{balances.size} balances for SICOOB"
else
  puts "  - Warning: sicoob.json not found in db/migrate/"
end
