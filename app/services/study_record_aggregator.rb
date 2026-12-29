class StudyRecordAggregator
  def self.call(goal:, period:)
    new(goal: goal, period: period).call
  end

  def initialize(goal:, period:)
    @goal = goal
    @period = period
  end

  def call
    study_records = study_records_in_period.to_a
    focus_options = FocusOption.display_order.to_a

    groups = focus_options.filter_map do |option|
      records = study_records.select { |record| record.evaluation.focus_option_id == option.id }
      next if records.empty?

      { focus_option: option, count: records.count, records: records }
    end

    { total_count: study_records.count, groups: groups }
  end

  private

  attr_reader :goal, :period

  def study_records_in_period
    goal.study_records
        .evaluated
        .where(started_at: period)
        .order(started_at: :asc)
        .includes(:evaluation, :insights, :learning_skill)
  end
end
