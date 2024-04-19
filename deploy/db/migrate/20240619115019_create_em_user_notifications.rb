class CreateEmUserNotifications < ActiveRecord::Migration[7.0]
  tag :predeploy

  def change
    create_table :em_user_notifications do |t|
      t.string :subject
      t.string :icon
      t.text :message
      t.datetime :start_at
      t.datetime :end_at
      t.string :workflow_state
      t.integer :course_id
      t.integer :author_id
      t.integer :account_id
      t.integer :user_id
      t.string :email
      t.string :state

      t.timestamps
    end
  end
end
