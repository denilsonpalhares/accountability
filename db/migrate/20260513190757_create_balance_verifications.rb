class CreateBalanceVerifications < ActiveRecord::Migration[8.1]
  def change
    create_table :balance_verifications, id: :uuid do |t|
      t.references :account, null: false, foreign_key: true, type: :uuid
      t.integer :year, null: false
      t.integer :month, null: false
      t.integer :balance, null: false

      t.timestamps
    end

    add_index :balance_verifications, [:account_id, :year, :month], unique: true
  end
end
