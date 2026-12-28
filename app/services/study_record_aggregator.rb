class StudyRecordAggregator
  def self.call(goal:, period:)
    new(goal: goal, period: period).call
  end

  def initialize(goal:, period:)
    @goal = goal
    @period = period
  end

  def call
    study_records_in_period
  end

  private

  attr_reader :goal, :period

  def study_records_in_period
    goal.study_records
        .evaluated
        .where(started_at: period)
        .includes(:evaluation, :insights, :learning_skill)
  end
end
