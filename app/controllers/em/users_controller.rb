# We are scoping all emeriuts specific models/classes in Em::
# Controller to manage CRUD of user specific actions in new layouts
class Em::UsersController < ApplicationController
  before_action :require_user
  before_action :find_and_set_context, only: [ :account, :policies ]

  def programs
    @context = @current_user.profile
    base_url = "#{lms_apis_host}/api/v1/users/#{@current_user.id}/programs?email=#{@current_user.email}"
    @courses = Concurrent::Hash[active: [], completed: []]
    threads = []
    errors = []

    ['ACTIVE', 'COMPLETED'].each do |filter|
      threads << Thread.new do
        response = make_api_get_resuest("#{base_url}&courseState=#{filter}")
        @courses[filter.downcase.to_sym] = response['data']
      rescue StandardError => e
        @courses[filter.downcase.to_sym] = []
        errors << e.message
        Rails.logger.error "Exception in new Em::UsersController#programs #{e.message} \n #{e.backtrace}"
      end
    end
    threads.each(&:join)
    redirect_to root_url(fallback: true) if errors.any?
  end

  # new account page is course context, and in course context existing canvas show action sets locale
  # explicitly. Here as well doing same by calling assign_localizer
  def account
    assign_localizer
  end

  def policies
    current_user_roles = @current_user.try(:roles, @domain_root_account) || []
    links = @domain_root_account&.help_links

    @help_links = links.select do |link|
      available_to = link[:available_to] || []
      available_to.detect do |role|
        (role == "user" || current_user_roles.include?(role)) ||
          (current_user_roles == ["user"] && role == "unenrolled")
      end
    end
  end

  private

  def find_and_set_context
    @context = api_find(Course, params[:course_id].presence || params[:id].presence)
  rescue StandardError => e
    # Setting up user prfile context if course context is not found on policies and account page
    @context = @current_user.profile
  end
end
