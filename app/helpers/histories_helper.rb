module HistoriesHelper
  def week_switch_button(label, date)
    if @viewable_dates.include?(date)
      link_to label, goal_histories_path(@goal, period: date), class: "btn btn-secondary"
    else
      tag.span label, class: "btn btn-secondary", role: "link", aria: { disabled: true }
    end
  end
end
