class CreateInquiries < ActiveRecord::Migration[8.1]
  def change
    # The id goes out in the intake API's responses, so it is a random UUID, not a guessable sequence.
    create_table :inquiries, id: :uuid do |t|
      t.text :body, null: false
      t.string :status, null: false, default: "received"
      t.text :answer
      t.string :handoff_reason
      t.timestamps

      t.check_constraint "status IN ('received', 'processing', 'answered', 'handed_off')", name: "inquiries_status_check"
    end
  end
end
