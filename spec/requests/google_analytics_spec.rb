require 'rails_helper'

RSpec.describe "Google Analytics のタグ", type: :request do
  let(:user) { create(:user) }
  let(:study_record) { create(:study_record, user: user) }

  around do |example|
    original = ENV["GA_MEASUREMENT_ID"]
    ENV["GA_MEASUREMENT_ID"] = measurement_id
    example.run
  ensure
    ENV["GA_MEASUREMENT_ID"] = original
  end

  context "測定 ID がある場合" do
    let(:measurement_id) { "G-TEST" }

    it "LP（application の layout）の head にタグを1つ出す" do
      get root_path

      expect(response).to have_http_status(:ok)
      assert_select "head script[src='https://www.googletagmanager.com/gtm.js?id=G-TEST']", count: 1
    end

    it "学習中の画面（focus の layout）の head にタグを1つ出す" do
      sign_in(user)
      get study_record_path(study_record)

      expect(response).to have_http_status(:ok)
      assert_select "head script[src='https://www.googletagmanager.com/gtm.js?id=G-TEST']", count: 1
    end

    it "計測を始める前に、ページビューの自動送信を切る" do
      get root_path

      expect(response.body).to match(/gtag\("set", "send_page_view", false\);\s*gtag\("js", new Date\(\)\);/)
    end
  end

  context "測定 ID が無い場合" do
    let(:measurement_id) { nil }

    it "LP（application の layout）にタグを出さない" do
      get root_path

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("googletagmanager.com")
    end

    it "学習中の画面（focus の layout）にタグを出さない" do
      sign_in(user)
      get study_record_path(study_record)

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("googletagmanager.com")
    end
  end
end
