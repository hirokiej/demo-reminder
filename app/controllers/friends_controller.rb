class FriendsController < ApplicationController
  def index
    @friends = current_user.friends
  end

  def show
    @friends = current_user.friends.find(params[:id])
  end

  def edit
    @friend = current_user.friends.find(params[:id])
  end

  def update
    @friend = current_user.friends.find(params[:id])
    if @friend.update(friend_params)
      redirect_to friends_path
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def schedules
    @friend = current_user.friends.find(params[:friend_id])

    service = Google::Apis::CalendarV3::CalendarService.new
    service = google_service_for(current_user)

    calendar_id = 'primary'
    response = service.list_events(calendar_id, max_results: 10, single_events: true, order_by: 'startTime', time_min: Time.now.iso8601)
    
    filtered_lessons = response.items.select do |schedule|
      schedule.summary.to_s.include?(@friend.real_name)
    end

    @schedules = filtered_lessons.map do |schedule|
      {
        summary: schedule.summary,
        start: (schedule.start.date || schedule.start.date_time).in_time_zone('Asia/Tokyo'),
        end: (schedule.end.date || schedule.end.date_time).in_time_zone('Asia/Tokyo')
      }
    end
  end

  private

  def friend_params
    params.require(:friend).permit(:real_name)
  end
end
