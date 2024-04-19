class ChangeContextIdToStringInEmMetadata < ActiveRecord::Migration[7.0]
  tag :predeploy
  def up
    # Drop the old index before altering the column
    remove_index :em_metadata, column: [:context_type, :context_id]

    # Convert column type directly using SQL
    execute <<-SQL
      ALTER TABLE "public"."em_metadata"
      ALTER COLUMN context_id TYPE text USING context_id::text
    SQL

    # Re-add the index (as string)
    add_index :em_metadata, [:context_type, :context_id]
  end

  def down
    remove_index :em_metadata, column: [:context_type, :context_id]

    execute <<-SQL
      ALTER TABLE "public"."em_metadata"
      ALTER COLUMN context_id TYPE bigint USING context_id::bigint
    SQL

    add_index :em_metadata, [:context_type, :context_id]
  end
end
