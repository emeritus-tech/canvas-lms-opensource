class CreateEmMetadata < ActiveRecord::Migration[7.0]
  tag :predeploy

  def change
    create_table :em_metadata do |t|
      t.string :context_type
      t.integer :context_id, limit: 8
      t.json :metadata, default: {}

      t.timestamps
    end

    add_index :em_metadata, [:context_type, :context_id]
  end
end
