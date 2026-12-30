require "rails_helper"

RSpec.describe "廃止した週の振り返りのURL", type: :request do
  let(:user) { create(:user) }
  let(:goal) { create(:goal, user: user) }

  before do
    sign_in(user)
  end

  describe "画面を開くURL" do
    let(:weekly_reflection) { create(:weekly_reflection, goal: goal, feeling: "felt", reflected_at: Time.current) }

    context "週の一覧を開いた場合" do
      it "404を返す" do
        get "/goals/#{goal.id}/weekly_reflections"

        expect(response).to have_http_status(:not_found)
      end
    end

    context "週の計画の入力画面を開いた場合" do
      it "404を返す" do
        get "/goals/#{goal.id}/weekly_reflections/new"

        expect(response).to have_http_status(:not_found)
      end
    end

    context "週末の入力画面を開いた場合" do
      it "404を返す" do
        get "/goals/#{goal.id}/weekly_reflections/#{weekly_reflection.id}"

        expect(response).to have_http_status(:not_found)
      end
    end

    context "判定結果の画面を開いた場合" do
      it "404を返す" do
        get "/goals/#{goal.id}/weekly_reflections/#{weekly_reflection.id}/review"

        expect(response).to have_http_status(:not_found)
      end
    end
  end

  describe "入力の送信先URL" do
    context "週の計画を直接送信した場合" do
      it "404を返し、週のデータを作成しない" do
        learning_skill = create(:goal_skill_setting, goal: goal).learning_skill

        expect {
          post "/goals/#{goal.id}/weekly_reflections",
               params: { weekly_reflection: { learning_skill_id: learning_skill.id, expectation: "focus" } }
        }.not_to change(WeeklyReflection, :count)

        expect(response).to have_http_status(:not_found)
      end
    end

    context "週末の入力を直接送信した場合" do
      it "404を返し、保存済みの週のデータを更新しない" do
        weekly_reflection = create(:weekly_reflection, goal: goal)

        expect {
          patch "/goals/#{goal.id}/weekly_reflections/#{weekly_reflection.id}/review",
                params: { weekly_reflection: { feeling: "felt", comment: "送信した内容" } }
        }.not_to change { weekly_reflection.reload.attributes }

        expect(response).to have_http_status(:not_found)
      end
    end
  end
end
