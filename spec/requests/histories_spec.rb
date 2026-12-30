require 'rails_helper'

RSpec.describe "Histories", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:focus_option) do
    FocusOption.create!(
      result_code: "focused",
      label: "集中できた",
      point: 2,
      position: 1
    )
  end
  let(:challenge_option) do
    ChallengeOption.create!(
      result_code: "challenged",
      label: "挑戦できた",
      point: 3,
      position: 1
    )
  end

  before do
    sign_in(user)
  end

  describe "GET /goals/:goal_id/histories" do
    # 2026-11-04（水）に開く。今週は 11/2（月）〜11/8（日）
    around do |example|
      travel_to(Time.zone.local(2026, 11, 4, 12, 0, 0)) { example.run }
    end

    context "週を指定しない場合" do
      context "進行中の目標" do
        it "今週の学習だけを表示する" do
          goal = create(:goal, user: user)
          create_evaluated_record(goal: goal, activity: "今週の学習", started_at: Time.zone.local(2026, 11, 3, 9, 0, 0))
          create_evaluated_record(goal: goal, activity: "前の週の学習", started_at: Time.zone.local(2026, 10, 28, 9, 0, 0))

          get goal_histories_path(goal)

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("今週の学習")
          expect(response.body).not_to include("前の週の学習")
        end
      end

      context "完了済みの目標" do
        it "完了した週の学習だけを表示する" do
          goal = create(:goal, :completed, user: user, completed_at: Time.zone.local(2026, 10, 14, 21, 0, 0))
          create_evaluated_record(goal: goal, activity: "完了した週の学習", started_at: Time.zone.local(2026, 10, 13, 9, 0, 0))
          create_evaluated_record(goal: goal, activity: "その前の週の学習", started_at: Time.zone.local(2026, 10, 7, 9, 0, 0))

          get goal_histories_path(goal)

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("完了した週の学習")
          expect(response.body).not_to include("その前の週の学習")
        end
      end
    end

    context "表示できる週を指定した場合" do
      context "進行中の目標" do
        # 10/14（水）に作成。作成した週は 10/12（月）〜10/18（日）
        let(:goal) { create(:goal, user: user, created_at: Time.zone.local(2026, 10, 14, 12, 0, 0)) }

        it "指定した週の学習だけを表示する" do
          create_evaluated_record(goal: goal, activity: "今週の学習", started_at: Time.zone.local(2026, 11, 3, 9, 0, 0))
          create_evaluated_record(goal: goal, activity: "指定した週の学習", started_at: Time.zone.local(2026, 10, 28, 9, 0, 0))

          get goal_histories_path(goal, period: "2026-10-26")

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("指定した週の学習")
          expect(response.body).not_to include("今週の学習")
        end

        it "作成した週の月曜日が作成日より前でも、その週の学習を表示する" do
          create_evaluated_record(goal: goal, activity: "作成した週の学習", started_at: Time.zone.local(2026, 10, 15, 9, 0, 0))

          get goal_histories_path(goal, period: "2026-10-12")

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("作成した週の学習")
        end
      end

      context "完了済みの目標" do
        it "指定した週の学習だけを表示する" do
          goal = create(
            :goal, :completed,
            user: user,
            created_at: Time.zone.local(2026, 9, 30, 12, 0, 0),
            completed_at: Time.zone.local(2026, 10, 14, 21, 0, 0)
          )
          create_evaluated_record(goal: goal, activity: "完了した週の学習", started_at: Time.zone.local(2026, 10, 13, 9, 0, 0))
          create_evaluated_record(goal: goal, activity: "指定した週の学習", started_at: Time.zone.local(2026, 10, 7, 9, 0, 0))

          get goal_histories_path(goal, period: "2026-10-05")

          expect(response).to have_http_status(:ok)
          expect(response.body).to include("指定した週の学習")
          expect(response.body).not_to include("完了した週の学習")
        end
      end
    end

    context "予期しない値を指定した場合" do
      context "進行中の目標" do
        let(:goal) { create(:goal, user: user, created_at: Time.zone.local(2026, 10, 14, 12, 0, 0)) }

        it "作成した週より前は404を返す" do
          get goal_histories_path(goal, period: "2026-10-05")

          expect(response).to have_http_status(:not_found)
        end

        it "今週より後は404を返す" do
          get goal_histories_path(goal, period: "2026-11-09")

          expect(response).to have_http_status(:not_found)
        end

        it "日付として読めない値は404を返す" do
          get goal_histories_path(goal, period: "abc")

          expect(response).to have_http_status(:not_found)
        end
      end

      context "完了済みの目標" do
        it "完了した週より後は404を返す" do
          goal = create(
            :goal, :completed,
            user: user,
            created_at: Time.zone.local(2026, 9, 30, 12, 0, 0),
            completed_at: Time.zone.local(2026, 10, 14, 21, 0, 0)
          )

          get goal_histories_path(goal, period: "2026-10-19")

          expect(response).to have_http_status(:not_found)
        end
      end
    end

    context "同じ日に、同じ学習内容の記録が2件ある場合" do
      it "それぞれの記録に、その回の詳細へのリンクを表示する" do
        goal = create(:goal, user: user)
        morning = create_evaluated_record(goal: goal, activity: "英単語の復習", started_at: Time.zone.local(2026, 11, 3, 9, 0, 0))
        evening = create_evaluated_record(goal: goal, activity: "英単語の復習", started_at: Time.zone.local(2026, 11, 3, 20, 0, 0))

        get goal_histories_path(goal)

        hrefs_by_time = response.parsed_body.css(".history-entry").to_h do |entry|
          [ entry.at_css("time")["datetime"], entry.css("a").map { |link| link["href"] } ]
        end
        expect(hrefs_by_time).to eq(
          morning.started_at.iso8601 => [ history_path(morning) ],
          evening.started_at.iso8601 => [ history_path(evening) ]
        )
      end
    end

    context "他人の目標の場合" do
      it "404を返し、学習を表示しない" do
        goal = create(:goal, user: other_user)
        create_evaluated_record(goal: goal, activity: "他人の学習", started_at: Time.zone.local(2026, 11, 3, 9, 0, 0))

        get goal_histories_path(goal)

        expect(response).to have_http_status(:not_found)
        expect(response.body).not_to include("他人の学習")
      end
    end

    context "存在しない目標の場合" do
      it "404を返す" do
        get goal_histories_path(0)

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "GET /histories/:id" do
    context "ログインユーザーの評価済み学習記録の場合" do
      it "学習履歴詳細画面を表示する" do
        study_record = create_evaluated_record(user: user)

        get history_path(study_record)

        expect(response).to have_http_status(:ok)
      end
    end

    context "他のユーザーの評価済み学習記録の場合" do
      it "目標のハブへ戻り、記録が見つからないことを通知する" do
        study_record = create_evaluated_record(user: other_user)

        get history_path(study_record)

        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(goal_hub_path)

        follow_redirect!

        expect(response.body).to include(I18n.t("histories.show.not_found"))
      end
    end

    context "ログインユーザーが未評価学習記録をURLで直接指定した場合" do
      it "目標のハブへ戻る" do
        study_record = StudyRecord.create!(
          user: user,
          goal: create(:goal, user: user),
          planned_minutes: 25,
          activity: "評価前の学習",
          started_at: Time.current,
          status: :awaiting_evaluation
        )

        get history_path(study_record)

        expect(response).to have_http_status(:see_other)
        expect(response).to redirect_to(goal_hub_path)
      end
    end
  end

  def create_evaluated_record(
    user: nil,
    goal: create(:goal, user: user),
    activity: "RSpecの学習",
    started_at: Time.current
  )
    create(
      :study_record,
      user: goal.user,
      goal: goal,
      activity: activity,
      started_at: started_at,
      status: :evaluated,
      rank: :a,
      actual_seconds: 20.minutes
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
