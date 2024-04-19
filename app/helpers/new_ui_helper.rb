module NewUiHelper
  include NewUiResourcesFiles
  include NewGradebookHelper
  include NewLiveSessionHelper
  include NewModulesHelper
  include NavigationV2AccountHelper
  include NavigationV2Helper
  include NewUiApiHelper
  include AssignmentShowV2Helper
  include NewUiI18Helper

  ICON_MAP = {
    home: 'icon-home',
    modules: 'icon-modules',
    grades: 'icon-grades',
    gradescope: 'icon-grades',
    classmates: 'icon-classmates',
    announcements: 'icon-announcements',
    people: 'icon-people',
    certificates: 'icon-certificates',
    assignments: 'icon-assignments',
    webinars: 'icon-webinar',
    syllabus: 'icon-syllabus',
    pages: 'icon-pages',
    discussions: 'icon-discussions',
    files: 'icon-files',
    outcomes: 'icon-outcomes',
    quizzes: 'icon-quizzes',
    rubrics: 'icon-rubrics',
    settings: 'icon-settings',
    support: 'icon-support',
    surveymonkey: 'icon-surveymonkey',
    'live sessions': 'icon-webinar',
    'media module': 'icon-media_module',
    'assignment extension': 'icon-assignment_extension',
    'course upload automation': 'icon-upload',
    'course notifications': 'icon-upload',
    'office hours': 'icon-office_hours',
    'atomic assessments': 'icon-atomic_assesments',
    'my board': 'icon-person',
    'my home': 'icon-home',
    'my grades': 'icon-grades',
    'my profile': 'icon-person',
    'notifications': 'icon-announcements'
  }

  def new_section_tabs
    tabs = available_section_tabs.map do |tab|
      section_tab = SectionTabHelper::SectionTabTag.new(tab, @context, get_active_tab)
      tab_obj = SectionTabPresenter.new(tab, @context)
      en_nav_label = tab_label_in_english(tab_obj.label)
      li_attributes = {
        a_tag: section_tab.a_attributes,
        icon: ICON_MAP[en_nav_label&.downcase&.to_sym] || 'icon-attach',
        is_hidden: tab_obj.hide? || tab_obj.unused?,
        acitve: tab_obj.active?(get_active_tab),
        label: tab_obj.label,
        en_nav_label: en_nav_label
      }
    end

    # Hiding learner dashboard for all non student roles
    if hide_learner_dashboard_for_non_students?
      tabs = tabs.reject{ |tab| tab[:label] == gb_feature.feature_value(:course_home_page) &&
        tab[:a_tag][:href].to_s.include?('external_tool')  }
    end

    # Checking enabled_gradebook_lti for course and Hiding grades for all non student roles
    if enabled_gradebook_lti?(@context.id) && hide_grades_link_for_non_students?
      tabs = reject_gradebook_lti_tab(tabs)
    elsif gradebook_lti_url(@context.id) && !enabled_gradebook_lti?(@context.id)
      tabs = reject_gradebook_lti_tab(tabs)
    end

    # Hiding grades link (non LTI) for students if gradebook LTI is enabled
    if (gradebook_lti_url(@context.id) && enabled_gradebook_lti?(@context.id)) && !non_student_enrollment?
    # if enabled_gradebook_lti?(@context.id) && !non_student_enrollment?
      tabs = tabs.reject { |tab| tab[:en_nav_label] == "Grades" && tab[:a_tag][:href].to_s.exclude?("external_tool") }
    end

    # changing modules link to new modules ui if enabled
    # Not considering module nav feature flag -- new_modules_enabled?(@context.id) &&
    if new_modules_listing_page_enabled?(@context.id)
      tabs.select do |tab|
        tab[:acitve] = true if tab[:en_nav_label] == 'Modules'&& request.path.include?('em_modules')
        tab[:en_nav_label] == 'Modules' && tab[:a_tag][:href] = "/courses/#{@context.id}/em_modules"
      end
    end

    # Hiding Invite a Friend, Assignment Extension etc for non students
    if non_student_enrollment?
      tabs = tabs.reject { |tab| link_names_to_hide_for_non_students.include?(tab[:en_nav_label]) }
    end
    tabs
  end

  def link_names_to_hide_for_non_students
    @hide_links ||= Setting.find_by(name: 'link_names_to_hide_for_non_students')&.value&.split(',') || []
  end

  # Hiding new course dhashboard for non students
  def hide_learner_dashboard_for_non_students?
    course_home_page_enabled? && non_student_enrollment? && gb_feature.feature_value(:hide_learner_dashboard_for_non_students)
  end

  def non_student_enrollment?
    # Checking role of a current user in current course i.e. context or params course id
    course_id = @context&.id || params[:course_id] || params[:id]
    roles = Enrollment.joins(:role).where(user_id: @current_user&.id, course_id: course_id).active.pluck('roles.name').uniq
    roles.exclude?('StudentEnrollment')
  end

  def new_ui_announcement_unread_count
    scope = @context.active_announcements
    scope = DiscussionTopic::ScopedToUser.new(@context, @current_user, scope).scope
    scope = DiscussionTopic::ScopedToSections.for(DiscussionTopicsController.new, @context, @current_user, scope).scope
    scope = scope.by_posted_at
    scope = scope.unread_for(@current_user)
    if !@context.grants_any_right?(@current_user, :manage, :read_course_content)
      scope = scope.active.where("delayed_post_at IS NULL OR delayed_post_at<?", Time.now.utc)
    end
    scope.count
  end

  def new_ui_course_show?
    request.path == "/courses/#{@context&.id}"
  end

  def new_ui_student?
    @context_enrollment && @context_enrollment.respond_to?(:student?) && @context_enrollment&.student?
  end

  def gb_feature
    @features_repository ||= Growthbook::EmFeatureRepository.new(
      endpoint: "http://localhost/api/features/#{ENV['GB_SDK_KEY']}",
      decryption_key: nil
    )
    @features ||= @features_repository.fetch
    @gb_context ||= Growthbook::Context.new(features: @features)
  end

  def enabled_for_current_role?(course_id)
    # Checking current user role in given course id which needs to match with growth book settings
    gb_feature.on?(:enable_new_course_nav_for_all_roles) ||
    (gb_feature.feature_value(:enable_new_course_nav_for_roles).try(:[], 'roles') &
    Enrollment.joins(:role).where(user_id: @current_user&.id, course_id: course_id).active.pluck('roles.name').uniq).present?
  end

  # Checking if course dashboard enabled for redirection
  # Checking non api request or tabs_api to work in mobile UI for redirection
  # checking account id or all courses or course id is enabled
  # Canvas course home should be non canvas i.e. gb_feature.feature_value(:course_home_page) != 'canvas'
  # Redirection url for course course we finding with gb_feature.feature_value(:course_home_page) which is dashboard LTI
  # It should not have view = 'notifications' params for notifications setting link
  # It should not have default_home = false param, So default canvas course home page
  def dashboard_enabled?(course_id, tabs_api=false)
    (!api_request? || tabs_api) &&
    enabled_for_current_role?(course_id) &&
      (enabled_for_account?(course_id) || enabled_new_nav_for_all_courses? || enabled_for_course?(course_id)) &&
      course_home_page_enabled? &&
      !hide_learner_dashboard_for_non_students? &&
      (@landing_dashboard_url || landing_dashboard_url(course_id).present?) &&
      params[:view] != 'notifications' &&
      params[:default_home] != 'false'
  end

  def enabled_for_course?(course_id)
    gb_feature.feature_value(:new_nav_course_ids).try(:[], 'ids').try(:include?, course_id)
  end

  # TODO: Enables new course nav on account level based on account chain
  # def enabled_for_account?(course_id)
  #   context = @context.is_a?(Course) ? @context : api_find(Course, course_id)
  #   gb_feature.feature_value(:new_nav_account_ids).try(:[], 'ids').try(:&, context.account_chain_ids).present?
  # end

  # Enables new course nav on account level
  def enabled_for_account?(course_id)
    context = @context.is_a?(Course) ? @context : api_find(Course, course_id)
    gb_feature.feature_value(:new_nav_account_ids).try(:[], "ids").try(:include?, context.account_id)
  end

  def new_course_nav_enabled?(course_id)
    enabled_for_current_role?(course_id) &&
      (enabled_for_account?(course_id) || enabled_new_nav_for_all_courses? || enabled_for_course?(course_id)) &&
      request.path.include?("/courses/#{course_id}")
  end

  def enabled_new_nav_for_all_courses?
    gb_feature.on?(:enable_new_nav_for_all_courses)
  end

  def course_home_page_enabled?
    gb_feature.feature_value(:course_home_page).present? && gb_feature.feature_value(:course_home_page) != 'canvas'
  end

  def rename_home_menu_in_mobile_nav?(context)
    dashboard_enabled?(context&.id, true)
  end

  # Redirection url for course course we finding with gb_feature.feature_value(:course_home_page) which is dashboard LTI
  def landing_dashboard_url(course_id)
    context = @context.is_a?(Course) ? @context : api_find(Course, course_id)
    @tabs = SectionTabHelper::AvailableSectionTabs.new(context, @current_user, @domain_root_account, session).to_a
    tab = @tabs.select do |tab|
      tab = tab.with_indifferent_access
      # Checking tab name as 'Home' or course_home_page on Growth Book and it must be an external_tool(LTI)
      tab['label'] == gb_feature.feature_value(:course_home_page) && tab['id'].to_s.include?('external_tool')
    end.try(:[], 0)
    return false if tab.blank?
    tab = SectionTabPresenter.new(tab, context)
    @landing_dashboard_url ||= tab.path
  end

  # FIXME: Remove this
  # def blueprint_css
  #   "https://#{new_course_nav_resource_host}/blueprint/blueprint.min.css"
  # end

  # def new_course_nav_overrides_css
  #   "https://#{new_course_nav_resource_host}/blueprint/new_course_nav_overrides.css"
  # end

  # def blueprint_scoped_icons_and_fonts
  #   "https://#{new_course_nav_resource_host}/blueprint/custom/css/custom_blueprint_fonts.css"
  # end

  # def canvas_global_css_overrides
  #   "https://#{new_course_nav_resource_host}/canvas_globals/canvas_global_css_overrides.css?_ver=#{js_assets_version}"
  # end

  # def canvas_global_js_overrides
  #   "https://#{new_course_nav_resource_host}/canvas_globals/canvas_global_js_overrides.js?_ver=#{js_assets_version}"
  # end

  # def nav_v1_bp_nav_overrides_css
  #   "https://#{new_course_nav_resource_host}/bp_modules/nav_v1_bp_nav_overrides.css?_ver=#{js_assets_version}"
  # end

  # def new_course_nav_resource_host
  #   Setting.find_by(name: 'new_course_nav_resource_host')&.value || 'localhost'
  # end

  # This will render user notification partial for app/views/courses/show.html.erb
  def course_user_notifications
    render :partial => 'shared/user_notification', :collection => Em::UserNotification.active_by_date.unread.for_email(@current_user&.email).for_course(@context.id)
  end

  # This will render user notification partial for app/views/shared/_dashboard_messages.html.erb
  def dashboard_user_notifications
    render :partial => 'shared/user_notification', :collection => Em::UserNotification.active_by_date.unread.for_email(@current_user.email)
  end

  # We are adding a param default_home=false in case if course dashboard is set as default landing page and default home page for given course
  # In this case uses should be able to redirect to course home page i.e. one with 'Home' link
  def default_home_redirect?(label, course_id)
    label == 'Home' && new_course_nav_enabled?(course_id) && landing_dashboard_url(course_id)
  end

  # Converting non english tab labels to english, using en-GB locale asen is not available
  def tab_label_in_english(label)
    current_locale = I18n.locale.to_s
    return label if current_locale.include?('en')

    @en_locales_tabs ||= load_tabs_locale('en-GB')
    @non_en_locales_tabs ||= load_tabs_locale(current_locale)
    @en_locales_tabs[@non_en_locales_tabs.key(label).to_s] ? @en_locales_tabs[@non_en_locales_tabs.key(label).to_s] : label
  rescue StandardError => _e
    return label
  end

  # On new programs and account nav we need to pick locale from user_pofile#tabs, and in course context locale#tabs
  def load_tabs_locale(current_locale)
    if locale_from_user_profile?
      YAML.load_file("#{Rails.root}/config/locales/#{current_locale}.yml")[current_locale]["user_profile"]["tabs"]
    else
      YAML.load_file("#{Rails.root}/config/locales/#{current_locale}.yml")[current_locale]["tabs"]
    end
  end

  # On new programs and account nav we need to pick locale from user_pofile#tabs
  def locale_from_user_profile?
    @context.is_a?(UserProfile) || @context.is_a?(User)
  end

  def js_assets_version
    @js_assets_version ||= Setting.find_by(name: 'js_assets_version')&.value || '22062024'
  end

  def strict_truncate(str, max_chars=30)
    str.to_s.length > max_chars ? "#{str[0, max_chars]}..." : str
  end
end
