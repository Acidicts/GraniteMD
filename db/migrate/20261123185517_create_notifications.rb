class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.references :user, null: false, foreign_key: true
      t.boolean :read
      t.string :title
      t.text :message
      t.integer :urgency

      t.timestamps
    end
  end
end
