# frozen_string_literal: true
class CreateOlaresFeaturedCards < ActiveRecord::Migration[7.2]
  def change
    create_table :olares_featured_cards do |t|
      t.string :title, null: false, limit: 160
      t.string :target_url, null: false, limit: 2048
      t.bigint :upload_id, null: false
      t.string :image_alt, null: false, default: "", limit: 250
      t.bigint :topic_id
      t.integer :position, null: false, default: 0
      t.boolean :published, null: false, default: false
      t.integer :lock_version, null: false, default: 0
      t.bigint :created_by_id, null: false
      t.bigint :updated_by_id, null: false
      t.timestamps
    end
    add_index :olares_featured_cards, [:position, :id]
    add_index :olares_featured_cards, :upload_id
    add_index :olares_featured_cards, :topic_id
  end
end
