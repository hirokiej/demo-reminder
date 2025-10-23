
class SchedulesController < ApplicationController
  before_action :set_schedule, only: [:edit, :update]
  def index
    service = google_service_for(current_user)
    calendar_id = 'primary'

    response = service.list_events(calendar_id,
      max_results: 10,
      single_events: true,
      order_by: 'startTime',
      time_min: Time.zone.now.iso8601.to_datetime
    )

    @schedules = response.items.map do |schedule|
      {
        google_event_id: schedule.id,
        summary: schedule.summary,
        start: (schedule.start.date || schedule.start.date_time).to_time.in_time_zone('Asia/Tokyo'),
        end: (schedule.end.date || schedule.end.date_time).to_time.in_time_zone('Asia/Tokyo'),
        location: schedule.location
      }
    end

    @schedules.each do |event|
      friend = current_user.friends.detect {|f| event[:summary].to_s.include?(f.real_name)}

      Schedule.find_or_initialize_by(google_event_id: event[:google_event_id]).update!(
        title: event[:summary],
        start_time: event[:start],
        user: current_user,
        friend: friend,
        end_time: event[:end]
      )
    end
  end

  def edit
  end

  def update
    if @schedule.update(schedule_params)
      @schedule.update(end_time: @schedule.start_time + 45.minutes)
      update_google_event(@schedule)
      redirect_to schedules_path, notice: "日時を変更しました"
    else
      redirect_to schedules_path, notice: "もう一度やり直してください"
    end

  end

  private

  def update_google_event(schedule)
    service = google_service_for(current_user)
    calendar_id = 'primary'

    event_id = schedule.google_event_id
    start_time = schedule.start_time.in_time_zone('Asia/Tokyo').to_datetime
    end_time = schedule.end_time.in_time_zone('Asia/Tokyo').to_datetime

    event = Google::Apis::CalendarV3::Event.new(
      summary: @schedule.title,
      start: Google::Apis::CalendarV3::EventDateTime.new(date_time: @schedule.start_time.strftime('%Y-%m-%dT%H:%M:%S'),time_zone: 'Asia/Tokyo'),
      end:   Google::Apis::CalendarV3::EventDateTime.new(date_time: @schedule.end_time.strftime('%Y-%m-%dT%H:%M:%S'),time_zone: 'Asia/Tokyo')
    )

    service.update_event(calendar_id, event_id, event)
  end

  private

  def schedule_params
    params.require(:schedule).permit(:title, :start_time, :end_time)
  end

  def set_friend
    @friend = current_user.friends.find(params[:friend_id])
  end

  def set_schedule
    @schedule = current_user.schedules.find(params[:id])
  end

  def notification_message
    notification_time = @schedule.start_time - 5.minutes
    ScheduleNotificationJob.set(wait: notification_time).perform_later(@schedule.id)
  end
end
