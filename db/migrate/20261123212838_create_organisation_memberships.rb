class CreateOrganisationMemberships < ActiveRecord::Migration[8.1]
  def change
    create_table :organisation_memberships do |t|
      t.references :organisation, null: false, foreign_key: true
      t.integer :status
      t.integer :role
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end

    add_index :organisation_memberships, [ :organisation_id, :user_id ], unique: true
  end
end
