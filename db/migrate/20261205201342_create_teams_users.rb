class CreateTeamsUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :teams_users, id: false do |t|
      t.references :team, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true
    end

    add_index :teams_users, [ :team_id, :user_id ], unique: true
  end
end
