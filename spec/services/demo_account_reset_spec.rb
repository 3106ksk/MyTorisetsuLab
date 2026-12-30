require 'rails_helper'

RSpec.describe DemoAccountReset do
  include ActiveSupport::Testing::TimeHelpers

  let(:email) { "demo-spec@example.invalid" }
  let!(:demo_user) { create(:user, email: email) }
  let(:now) { Time.zone.local(2026, 12, 30, 12, 0, 0) }

  before do
    { "focus_high" => 3, "focus_mid" => 2, "focus_low" => 1 }.each do |code, point|
      create(:focus_option, result_code: code, point: point, position: 4 - point)
    end
    { "challenge_high" => 3, "challenge_mid" => 2, "challenge_low" => 1 }.each do |code, point|
      create(:challenge_option, result_code: code, point: point, position: 4 - point)
    end
    travel_to(now)
  end

  after { travel_back }

  def reset(target = email)
    described_class.call(email: target)
  end

  def week_groups(date)
    summary = StudyRecordAggregator.call(goal: demo_user.goals.active.sole, period: date.in_time_zone.all_week)
    summary[:groups].to_h { |group| [ group[:focus_option].result_code, group[:count] ] }
  end

  # 1人の利用者のデータ。どこか1つでも変われば値が変わる
  def snapshot(user)
    [
      user.reload.attributes,
      user.goals.order(:id).map { |goal| goal.attributes },
      user.learning_skills.order(:id).map { |skill| skill.attributes },
      user.study_records.order(:id).map { |record| [ record.attributes, record.evaluation&.attributes ] },
      user.insights.order(:id).map { |insight| insight.attributes },
      GoalSkillSetting.where(goal: user.goals).order(:id).map { |setting| setting.attributes }
    ]
  end

  def create_data_for(user)
    setting = create(:goal_skill_setting, goal: create(:goal, user: user, created_at: 1.month.ago))
    create(:weekly_reflection, goal: setting.goal, learning_skill: setting.learning_skill)
    evaluated = create(:study_record, user: user, goal: setting.goal, learning_skill: setting.learning_skill,
                                      status: :evaluated, rank: "a")
    create(:evaluation, study_record: evaluated, focus_option: FocusOption.first, challenge_option: ChallengeOption.first)
    create(:insight, study_record: evaluated)
    create(:study_record, user: user, goal: setting.goal, status: :running)
  end

  describe "見本データの内容" do
    before { reset }

    it "進行中の目標を1つ作り、直近3週の記録を集中の答えごとに読めるようにする" do
      expect(week_groups(Date.new(2026, 12, 14))).to eq("focus_high" => 1, "focus_mid" => 3, "focus_low" => 1)
      expect(week_groups(Date.new(2026, 12, 21))).to eq("focus_high" => 3, "focus_mid" => 1, "focus_low" => 1)
      expect(week_groups(Date.new(2026, 12, 28))).to eq("focus_high" => 1, "focus_mid" => 1)
      expect(demo_user.goals.sole.created_at).to eq(Time.zone.local(2026, 12, 14, 7, 0, 0))
    end

    it "目標で使う Tips は2つで、運動の工夫は Tips にせず、いつも以上に集中できた学習の気づきにだけ残す" do
      expect(demo_user.goals.sole.learning_skills.pluck(:name)).to contain_exactly("前日に迷った単語から始める", "スマホを別の部屋に置く")
      expect(demo_user.learning_skills.count).to eq(2)

      exercise = demo_user.insights.where("body LIKE ? OR body LIKE ?", "%運動%", "%体を動かして%")
      expect(exercise.count).to eq(5)
      expect(exercise.map { |insight| insight.study_record.evaluation.focus_option.result_code }.uniq).to eq([ "focus_high" ])
    end
  end

  describe "今週の記録の件数" do
    {
      "月曜の朝は、まだ終わった学習が無い" => [ [ 2026, 12, 28, 6 ], 0 ],
      "学習の途中の時刻なら、その記録は入れない" => [ [ 2026, 12, 29, 20 ], 1 ],
      "日曜の夜は、4件すべてがそろう" => [ [ 2027, 1, 3, 23 ], 4 ]
    }.each do |title, (time, count)|
      context title do
        let(:now) { Time.zone.local(*time) }

        it "#{count}件になり、前の週は5件読める" do
          reset

          expect(week_groups(Date.new(2026, 12, 28)).values.sum).to eq(count)
          expect(week_groups(Date.new(2026, 12, 21)).values.sum).to eq(5)
          expect(demo_user.study_records.where(ended_at: Time.current..)).to be_empty
        end
      end
    end
  end

  describe "作り直し" do
    it "変えられた内容と学習中のままの記録を消し、その日を基準にした見本に戻す" do
      create_data_for(demo_user)
      login = demo_user.reload.attributes.slice("id", "email", "encrypted_password")

      expect(reset).to be(true)
      expect(demo_user.study_records.active).to be_empty
      expect(demo_user.goals.sole.name).to eq("TOEIC 800点を目指す")
      expect(demo_user.study_records.count).to eq(12)

      travel_to(now + 1.week)
      expect(reset).to be(true)
      expect(demo_user.study_records.count).to eq(12)
      expect(week_groups(Date.new(2027, 1, 4)).values.sum).to eq(2)
      expect(demo_user.reload.attributes).to include(login)
    end

    it "ほかの利用者のデータは変えない" do
      other_user = create(:user)
      create_data_for(other_user)

      expect { reset }.not_to change { snapshot(other_user) }
    end

    it "途中で失敗したら、実行する前の内容に戻す" do
      create_data_for(demo_user)
      # 使う選択肢が1つ無く、記録を作っている途中で失敗する
      FocusOption.find_by!(result_code: "focus_mid").destroy!

      expect {
        expect { reset }.to raise_error(ActiveRecord::RecordNotFound)
      }.not_to change { snapshot(demo_user) }
    end
  end

  describe "対象のアカウントが無いとき" do
    it "メールアドレスが無い・見つからない・体験用のドメインでないときは、何も変えない" do
      real_user = create(:user, email: "real@example.com")
      create_data_for(demo_user)
      create_data_for(real_user)

      expect {
        [ nil, "", "missing@example.invalid", "real@example.com" ].each { |target| expect(reset(target)).to be(false) }
      }.not_to change { [ snapshot(demo_user), snapshot(real_user) ] }
    end
  end
end
