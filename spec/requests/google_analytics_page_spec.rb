require 'rails_helper'

RSpec.describe "Google Analytics に送る画面名とURL", type: :request do
  let(:user) { create(:user) }
  let(:goal) { create(:goal, user: user, name: "TOEIC 800点") }

  before do
    sign_in(user)
  end

  it "目標の詳細では、目標名とIDを含まない" do
    get goal_path(goal)

    assert_select "body[data-analytics-page-name='目標詳細'][data-analytics-page-path='/goals/:id']", count: 1
  end

  it "評価の結果では、学習内容とIDを含まない" do
    study_record = create(:study_record, user: user, goal: goal, activity: "模試の解き直し", status: :awaiting_evaluation)
    create(:evaluation, study_record: study_record)
    study_record.update!(status: :evaluated, rank: :a)

    get study_record_evaluation_path(study_record)

    assert_select "body[data-analytics-page-name='評価結果'][data-analytics-page-path='/study_records/:study_record_id/evaluation']", count: 1
  end

  it "URLの ? の後ろは、utm_ で始まる目印だけを残す" do
    get goals_path(goal_id: goal.id, utm_source: "x")

    assert_select "body[data-analytics-page-name='目標一覧'][data-analytics-page-path='/goals?utm_source=x']", count: 1
  end
end
