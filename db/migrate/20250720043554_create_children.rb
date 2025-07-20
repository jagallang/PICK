class CreateChildren < ActiveRecord::Migration[8.0]
  def change
    create_table :children do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name
      t.date :birth_date
      t.integer :gender

      t.timestamps
    end
  end
end
