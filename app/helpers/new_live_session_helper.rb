module NewLiveSessionHelper

 # Redirecting courses/:id/pages/live-sessions to new live session LTI app, non api request,
  # context should be course, page id live-sessions and new LTI app should be enabled
  def new_live_session_lti_enabled?
    new_lti_app = new_live_session_lti(@context)
    !api_request? && @context.is_a?(Course) && live_sessions? &&
      new_lti_app && new_live_session_lti_app_url(new_lti_app)
  end

  # Redirecting courses/:id/pages/live-sessions to new live session LTI app
  def new_live_session_lti_app_url(new_lti_app)
    @tabs = SectionTabHelper::AvailableSectionTabs.new(@context, @current_user, @domain_root_account, session).to_a
    tab = @tabs.select do |tab|
      tab = tab.with_indifferent_access
      # Checking tab name as 'Live Sessions' it must be an external_tool(LTI)
      live_session_exists?(new_lti_app, tab['label']) && tab['id'].to_s.include?("external_tool_#{new_lti_app.id}")
    end.try(:[], 0)
    return false if tab.blank?

    tab = SectionTabPresenter.new(tab, @context)
    @new_live_session_lti_app_url ||= tab.path
  end

  def new_live_session_lti(course)
    lss_lti = course.context_external_tools.active.where(name: 'Live Sessions').where("url ilike ?", "%localhost%").first
    lss_lti || account_level_lti(course)
  end

  def account_level_lti(course)
    lti = nil
    account = course.account
    lti = account.context_external_tools.active.where(name: 'Live Sessions').where("url ilike ?", "%localhost%").first
    while lti.nil?
      lti = account&.parent_account&.context_external_tools&.active&.where(name: 'Live Sessions')&.where("url ilike ?", "%localhost%")&.first
      account = account.parent_account
      break unless account
    end
    return lti
  end

  def live_sessions?
    lives_sessions_slugs_in_all_languages.include?(params[:id])
  end

  def live_session_exists?(lss_lti, label)
    labels = (lss_lti.settings["labels"].values + [lss_lti.settings["text"], lss_lti.name]).uniq
    (labels & [label]).present?
  end

  def lives_sessions_slugs_in_all_languages
    Setting.find_by(name: 'lives_sessions_slugs_in_all_languages')&.value&.split(',') || ['live-sessions']
  end
end