namespace :demo_account do
  desc "体験用アカウント（DEMO_ACCOUNT_EMAIL）の中身を消し、今日を基準にした見本データに作り直す"
  task reset: :environment do
    if DemoAccountReset.call(email: ENV["DEMO_ACCOUNT_EMAIL"])
      puts "体験用アカウントを見本データに作り直しました"
    else
      puts "体験用アカウントが見つからないため、何も変えていません（DEMO_ACCOUNT_EMAIL を確認してください）"
    end
  end
end
