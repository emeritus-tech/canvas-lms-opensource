module EmCourseHelper
  def live_session
    course = Course.find(params[:id])
    live_session_lti = new_live_session_lti(course)

    if live_session_lti
      uri = URI.parse(live_session_lti.launch_url)
      host = "#{uri.scheme}://#{uri.host}/livesessions"
      launch_url = "#{host}/ui/v1/event?videoId=#{params[:video_id]}&t=#{params[:t]}"
      redirect_to "#{request.protocol}#{request.host_with_port}/courses/#{course.id}/external_tools/#{live_session_lti.id}?launch_url=#{launch_url}"
    else
      redirect_to course_path(course)
    end
  rescue StandardError => e
    Rails.logger.error "Exception in live session redirect #{e.message}"
    Rails.logger.error e.backtrace
    redirect_to course_path(course)
  end
end
