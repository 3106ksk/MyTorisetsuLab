module AnalyticsHelper
  ANALYTICS_PAGE_NAMES = {
    "static_pages#home" => "LP",
    "users/registrations#new" => "新規登録",
    "devise/sessions#new" => "ログイン",
    "static_pages#terms" => "利用規約",
    "static_pages#privacy" => "プライバシーポリシー",
    "goal_hubs#show" => "目標ハブ",
    "goals#index" => "目標一覧",
    "goals#new" => "目標作成",
    "goals#show" => "目標詳細",
    "goals#edit" => "目標編集",
    "goal_skill_settings#index" => "目標のTips設定",
    "study_records#new" => "学習開始",
    "study_records#show" => "学習中",
    "evaluations#new" => "評価入力",
    "evaluations#show" => "評価結果",
    "histories#index" => "1週間の学習記録",
    "histories#show" => "学習詳細",
    "insights#index" => "Tipsを作る",
    "learning_skills#index" => "Tips一覧"
  }.freeze

  def analytics_page_name
    ANALYTICS_PAGE_NAMES["#{controller_path}##{action_name}"]
  end

  # ID を送らないよう、実際の URL ではなくルートの形（/goals/:id）を使う
  def analytics_page_path
    path = request.route_uri_pattern.delete_suffix("(.:format)")
    utm_params = request.query_parameters.select { |key, _value| key.start_with?("utm_") }

    utm_params.empty? ? path : "#{path}?#{utm_params.to_query}"
  end
end
