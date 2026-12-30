# 体験用アカウントの中身を消し、実行した日を基準にした見本データに作り直す
class DemoAccountReset
  # 実在の利用者のメールアドレスを渡しても消さないよう、受信できない専用のドメインだけを対象にする
  DEMO_EMAIL_DOMAIN = "@example.invalid"

  GOAL_NAME = "TOEIC 800点を目指す"
  TIP_WORDS = "前日に迷った単語から始める"
  TIP_PHONE = "スマホを別の部屋に置く"

  # weeks_ago: 何週前か / day: 月曜から数えた日数（月曜が0）
  # 「学習の前に軽く運動する」は、体験する人が自分で Tips にするため、気づきにだけ残す
  STUDIES = [
    { weeks_ago: 2, day: 0, hour: 20, minutes: 25, activity: "英単語の復習", focus: "focus_low", challenge: "challenge_low",
      to_improve: "スマホを見てしまった。次は手の届かない所に置きたい" },
    { weeks_ago: 2, day: 1, hour: 20, minutes: 25, activity: "リスニングの練習", focus: "focus_mid", challenge: "challenge_mid" },
    { weeks_ago: 2, day: 3, hour: 7, minutes: 15, activity: "英単語の復習", focus: "focus_mid", challenge: "challenge_high",
      went_well: "前日に迷った単語から始めると、すぐに取りかかれた" },
    { weeks_ago: 2, day: 5, hour: 10, minutes: 50, activity: "長文読解", focus: "focus_high", challenge: "challenge_high",
      went_well: "軽く運動してから始めると、最後まで集中が続いた" },
    { weeks_ago: 2, day: 6, hour: 10, minutes: 25, activity: "文法問題", focus: "focus_mid", challenge: "challenge_mid",
      went_well: "スマホを別の部屋に置くと、手が止まらなかった" },

    { weeks_ago: 1, day: 0, hour: 7, minutes: 25, activity: "英単語の復習", focus: "focus_high", challenge: "challenge_mid", tip: TIP_WORDS,
      went_well: "学習の前に軽く運動すると、スイッチが入って続けられた", to_improve: "次は間違えた単語に印を付けておきたい" },
    { weeks_ago: 1, day: 1, hour: 21, minutes: 15, activity: "リスニングの練習", focus: "focus_low", challenge: "challenge_low", tip: TIP_PHONE,
      to_improve: "疲れている日は、短い時間から始めたい" },
    { weeks_ago: 1, day: 3, hour: 20, minutes: 25, activity: "模試の解き直し", focus: "focus_mid", challenge: "challenge_mid" },
    { weeks_ago: 1, day: 5, hour: 10, minutes: 50, activity: "長文読解", focus: "focus_high", challenge: "challenge_high", tip: TIP_PHONE,
      went_well: "朝に軽く運動してから始めると、50分続けて読めた" },
    { weeks_ago: 1, day: 6, hour: 10, minutes: 25, activity: "文法問題", focus: "focus_high", challenge: "challenge_mid",
      went_well: "軽く体を動かしてから机に向かうと、すぐに集中できた", to_improve: "間違えた問題は、その日のうちに見直したい" },

    { weeks_ago: 0, day: 0, hour: 7, minutes: 15, activity: "英単語の復習", focus: "focus_mid", challenge: "challenge_high", tip: TIP_WORDS,
      to_improve: "覚えた単語を例文でも使ってみたい" },
    { weeks_ago: 0, day: 1, hour: 20, minutes: 25, activity: "リスニングの練習", focus: "focus_high", challenge: "challenge_mid", tip: TIP_PHONE,
      went_well: "学習の前に軽く運動すると、音声に集中できた" },
    { weeks_ago: 0, day: 3, hour: 20, minutes: 15, activity: "文法問題", focus: "focus_low", challenge: "challenge_mid" },
    { weeks_ago: 0, day: 5, hour: 10, minutes: 50, activity: "模試", focus: "focus_high", challenge: "challenge_high", tip: TIP_WORDS,
      went_well: "軽く運動してから始めると、模試でも集中が続いた" }
  ].freeze

  def self.call(email:)
    new(email: email).call
  end

  def initialize(email:)
    @email = email.to_s.strip.downcase
  end

  # 作り直したら true、対象のアカウントが無ければ何も変えずに false を返す
  def call
    return false unless email.end_with?(DEMO_EMAIL_DOMAIN)

    @user = User.find_by(email: email)
    return false if user.nil?

    # 作り直している間、このアカウントへのほかの書き込みを待たせる
    user.with_lock do
      delete_current_data
      create_sample_data
    end

    true
  end

  private

  attr_reader :email, :user

  # 学習記録や目標から使われている Tips は消せないので、Tips を最後に消す
  def delete_current_data
    user.study_records.each { |study_record| study_record.destroy! }
    user.goals.each { |goal| goal.destroy! }
    user.learning_skills.each { |learning_skill| learning_skill.destroy! }
    user.reload
  end

  def create_sample_data
    goal = user.goals.create!(name: GOAL_NAME, created_at: time_at(weeks_ago: 2, day: 0, hour: 7))
    tips = create_tips(goal)

    STUDIES.each { |study| create_study(study, goal: goal, tips: tips) }
  end

  # 2週前の気づきから作り、前の週の学習から使い始めた、という見本にする
  def create_tips(goal)
    created_at = time_at(weeks_ago: 2, day: 6, hour: 21)

    [ TIP_WORDS, TIP_PHONE ].index_with do |name|
      learning_skill = user.learning_skills.create!(name: name, created_at: created_at)
      goal.goal_skill_settings.create!(learning_skill: learning_skill, created_at: created_at)
      learning_skill
    end
  end

  def create_study(study, goal:, tips:)
    started_at = time_at(**study.slice(:weeks_ago, :day, :hour))
    ended_at = started_at + study[:minutes].minutes
    return if ended_at.future?

    study_record = user.study_records.create!(
      goal: goal,
      learning_skill: tips[study[:tip]],
      activity: study[:activity],
      planned_minutes: study[:minutes],
      status: :awaiting_evaluation,
      started_at: started_at,
      ended_at: ended_at,
      actual_seconds: study[:minutes].minutes.to_i,
      created_at: started_at
    )
    evaluate(study_record, study)
  end

  def evaluate(study_record, study)
    evaluation = study_record.build_evaluation(
      focus_option: FocusOption.find_by!(result_code: study[:focus]),
      challenge_option: ChallengeOption.find_by!(result_code: study[:challenge])
    )
    saved = EvaluationSubmission.call(
      evaluation: evaluation,
      study_record: study_record,
      insight_params: study.slice(:went_well, :to_improve)
    )
    raise ActiveRecord::RecordInvalid, evaluation unless saved
  end

  def time_at(weeks_ago:, day:, hour:)
    date = Date.current.beginning_of_week - weeks_ago.weeks + day.days
    date.in_time_zone.change(hour: hour)
  end
end
