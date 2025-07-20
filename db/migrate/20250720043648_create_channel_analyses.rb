class CreateChannelAnalyses < ActiveRecord::Migration[8.0]
  def change
    create_table :channel_analyses do |t|
      t.references :channel, null: false, foreign_key: true
      t.float :educational_score
      t.float :safety_score
      t.float :engagement_score
      t.string :age_appropriateness
      t.datetime :last_analyzed_at
      t.jsonb :analysis_data

      t.timestamps
    end
  end
end
