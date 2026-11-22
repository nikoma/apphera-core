# Tables used by the app (review inbox items, OAuth authentications) that were
# missing from db/schema.rb. Columns follow each model's attribute list.
# Existing databases that already have them are left untouched.
class RestoreMissingTables < ActiveRecord::Migration[8.0]
  def change
    enable_extension "hstore" # Item#properties / has_sentiment scope

    create_table :items, if_not_exists: true do |t|
      t.string :subject
      t.text :body
      t.float :rating
      t.string :source
      t.integer :folder
      t.boolean :new, default: true
      t.boolean :completed, default: false
      t.boolean :visible, default: true
      t.datetime :reminder
      t.hstore :properties
      t.references :account, index: true
      t.references :organization, index: true
      t.references :reviewer, index: true
      t.references :kind, index: true
      t.timestamps
    end

    create_table :authentications, if_not_exists: true do |t|
      t.references :user, index: true
      t.string :provider
      t.string :uid
      t.string :token
      t.timestamps
    end
  end
end
