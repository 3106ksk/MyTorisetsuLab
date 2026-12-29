require 'rails_helper'

RSpec.describe StudyRecordAggregator do
  let(:goal) { create(:goal) }
  let(:period) { Date.new(2026, 12, 21).in_time_zone.all_week }

  let!(:focus_low) { create(:focus_option, position: 3, label: "途中で集中が切れたが取り組めた") }
  let!(:focus_mid) { create(:focus_option, position: 2, label: "集中して取り組めた") }
  let!(:focus_high) { create(:focus_option, position: 1, label: "いつも以上に集中できた") }
  let(:challenge_option) { create(:challenge_option) }

  subject(:result) { described_class.call(goal: goal, period: period) }

  describe "集中の回答ごとの分類" do
    it "評価済みの学習を集中の選択肢の順に分け、分類の中は開始日時の古い順にして、回数と合計を返す" do
      record_a = create_evaluated_record(started_at: Time.zone.local(2026, 12, 22, 20, 0, 0), focus_option: focus_high)
      create(:insight, study_record: record_a, kind: "went_well")
      create(:insight, study_record: record_a, kind: "to_improve")
      record_i = create_evaluated_record(started_at: Time.zone.local(2026, 12, 21, 0, 0, 0), focus_option: focus_high)
      record_u = create_evaluated_record(started_at: Time.zone.local(2026, 12, 24, 21, 0, 0), focus_option: focus_mid)
      create(:insight, study_record: record_u)
      record_o = create_evaluated_record(
        started_at: Time.zone.local(2026, 12, 27, 23, 50, 0),
        ended_at: Time.zone.local(2026, 12, 28, 0, 15, 0),
        focus_option: focus_low
      )
      other_goal = create(:goal, :completed, user: goal.user)
      create_evaluated_record(goal: other_goal, started_at: Time.zone.local(2026, 12, 23, 20, 0, 0), focus_option: focus_mid)
      create(
        :study_record,
        user: goal.user,
        goal: goal,
        status: :awaiting_evaluation,
        started_at: Time.zone.local(2026, 12, 25, 21, 0, 0)
      )

      expect(result).to eq(
        total_count: 4,
        groups: [
          { focus_option: focus_high, count: 2, records: [ record_i, record_a ] },
          { focus_option: focus_mid, count: 1, records: [ record_u ] },
          { focus_option: focus_low, count: 1, records: [ record_o ] }
        ]
      )
    end

    it "学習が無い期間は、合計が0回で、分類は空になる" do
      expect(result).to eq(total_count: 0, groups: [])
    end
  end

  describe "数える学習" do
    it "前の週の日曜23:59:59と、次の週の月曜0:00に始めた学習は入らない" do
      create_evaluated_record(started_at: Time.zone.local(2026, 12, 20, 23, 59, 59))
      create_evaluated_record(started_at: Time.zone.local(2026, 12, 28, 0, 0, 0))

      expect(result[:total_count]).to eq(0)
    end

    it "他人の目標の学習は入らない" do
      create_evaluated_record(goal: create(:goal), started_at: Time.zone.local(2026, 12, 22, 9, 0, 0))

      expect(result[:total_count]).to eq(0)
    end

    context "年をまたぐ週の場合" do
      let(:period) { Date.new(2026, 12, 28).in_time_zone.all_week }

      it "12/28の月曜0:00から1/3の日曜23:59:59までに始めた学習が入る" do
        create_evaluated_record(started_at: Time.zone.local(2026, 12, 27, 23, 59, 59))
        first = create_evaluated_record(started_at: Time.zone.local(2026, 12, 28, 0, 0, 0))
        last = create_evaluated_record(started_at: Time.zone.local(2027, 1, 3, 23, 59, 59))
        create_evaluated_record(started_at: Time.zone.local(2027, 1, 4, 0, 0, 0))

        expect(result[:total_count]).to eq(2)
        expect(result[:groups].first[:records]).to eq([ first, last ])
      end
    end
  end

  def create_evaluated_record(
    started_at:,
    goal: self.goal,
    ended_at: nil,
    focus_option: focus_high
  )
    create(
      :study_record,
      user: goal.user,
      goal: goal,
      started_at: started_at,
      ended_at: ended_at,
      status: :evaluated,
      rank: :a
    ).tap do |study_record|
      create(
        :evaluation,
        study_record: study_record,
        focus_option: focus_option,
        challenge_option: challenge_option
      )
    end
  end
end
