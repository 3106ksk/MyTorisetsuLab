class HistoriesController < ApplicationController
  before_action :set_goal, only: [ :index ]

  def index
    if @goal.active?
      @data = StudyRecordAggregator.call(
        goal: @goal,
        period: Date.current.in_time_zone.all_week
      )
    else
      @data = StudyRecordAggregator.call(
        goal: @goal,
        period: @goal.completed_at.in_time_zone.all_week
      )
    end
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

  def history_records
    current_user.study_records.evaluated
  end
end
