class CreateViewingRules < ActiveRecord::Migration[8.0]
  def change
    create_table :viewing_rules do |t|
      t.references :child, null: false, foreign_key: true
      t.integer :rule_type
      t.string :content
      t.integer :action
      t.integer :priority
      t.boolean :enabled

      t.timestamps
    end
  end
end
