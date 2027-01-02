class DropWeeklyReflections < ActiveRecord::Migration[8.1]
  def change
    drop_table :weekly_reflections do |t|
      t.references :goal, null: false, foreign_key: true
      t.references :learning_skill, null: false, foreign_key: true
      t.date :week_start_on, null: false
      t.string :expectation, null: false
      t.string :expectation_note, limit: 200
      t.string :feeling
      t.string :comment, limit: 200
      t.datetime :reflected_at

      t.timestamps

      t.index [ :goal_id, :week_start_on ], unique: true
      t.check_constraint "expectation IN ('easy_start', 'focus', 'challenge', 'undecided')",
                         name: "weekly_reflections_expectation_allowed_values"
      t.check_constraint "feeling IN ('felt', 'not_much', 'unsure')",
                         name: "weekly_reflections_feeling_allowed_values"
      t.check_constraint "(reflected_at IS NULL) = (feeling IS NULL)",
                         name: "weekly_reflections_feeling_and_reflected_at_together"
    end
  end
end
