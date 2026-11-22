# The rankings table was missing from db/schema.rb even though the Ranking
# model, admin and API use it. Recreate it from the model's attributes;
# existing databases that already have it are left untouched.
class CreateRankingsIfMissing < ActiveRecord::Migration[8.0]
  def change
    create_table :rankings, if_not_exists: true do |t|
      t.integer :rank
      t.string :name
      t.string :url
      t.string :token
      t.jsonb :ranks, default: {}
      t.references :organization, index: true
      t.references :keyword, index: true
      t.references :content_provider, index: true
      t.references :market, index: true
      t.timestamps
    end
  end
end
