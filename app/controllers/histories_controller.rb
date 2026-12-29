class HistoriesController < ApplicationController
  before_action :set_goal, only: [ :index ]

  def index
    if params[:period]
      @date = params[:period].to_date
      raise ActiveRecord::RecordNotFound unless viewable_dates.include?(@date)
    else
      @date = latest_date
    end

    @period = @date.in_time_zone.all_week
    @viewable_dates = viewable_dates

    @study_record_summary = StudyRecordAggregator.call(goal: @goal, period: @period)
  rescue Date::Error
    raise ActiveRecord::RecordNotFound
  end

  def show
    @study_record = history_records.find(params[:id])
    @evaluation = @study_record.evaluation
  rescue ActiveRecord::RecordNotFound
    redirect_to goal_hub_path,
                danger: t(".not_found"),
                status: :see_other
  end

  private

  def set_goal
    @goal = current_user.goals.find(params[:goal_id])
  end

  def viewable_dates
    @goal.created_at.to_date.beginning_of_week..latest_date.end_of_week
  end

  def latest_date
    if @goal.active?
      Date.current
    else
      @goal.completed_at.to_date
    end
  end

  def history_records
    current_user.study_records.evaluated
  end
end
