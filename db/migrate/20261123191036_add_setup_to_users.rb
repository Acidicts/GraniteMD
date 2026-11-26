class AddSetupToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :setup, :boolean
  end
end
