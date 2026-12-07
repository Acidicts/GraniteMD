class AddPublicIdToTeams < ActiveRecord::Migration[8.1]
  def change
    add_column :teams, :public_id, :string
  end
end
