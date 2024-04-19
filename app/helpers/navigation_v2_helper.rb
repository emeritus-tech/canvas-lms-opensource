module NavigationV2Helper

  def navigation_v2_enabled?(context)
    navigation_v2_enabled_via_course_context?(context) || navigation_v2_enabled_via_layout_param_and_course?
  end

  def navigation_v2_enabled_via_layout_param_and_course?
    # TODO FIX ME
    # !non_student_enrollment? && params[:layout] == 'nav_v2'

    params[:layout] == 'nav_v2' && enable_account_nav_basis_course_enrollments?
  end

  def navigation_v2_enabled_via_course_context?(context)
    !api_request? && context && context.is_a?(Course) && !non_student_enrollment? && gb_navigation_v2_enabled?(context.id)
  end

  def gb_navigation_v2_enabled?(course_id)
    (enabled_nav_v2_for_account?(course_id) || enabled_nav_v2_for_all_courses? || enabled_nav_v2_for_course?(course_id)) &&
    request.path.include?("/courses/#{course_id}")
  end

  def enabled_nav_v2_for_course?(course_id)
    gb_feature.feature_value(:navigation_v2_course_ids).try(:[], 'ids').try(:include?, course_id)
  end

  def enabled_nav_v2_for_all_courses?
    gb_feature.on?(:enable_navigation_v2_for_all_courses)
  end

  def enabled_nav_v2_for_account?(course_id)
    context = @context.is_a?(Course) ? @context : api_find(Course, course_id)
    gb_feature.feature_value(:navigation_v2_account_ids).try(:[], "ids").try(:include?, context.account_id)
    # gb_feature.feature_value(:navigation_v2_account_ids).try(:[], 'ids').try(:&, context.account_chain_ids).present?
  end

  # FIXME: Remove this
  # def nav_v2_bp_nav_overrides_css
  #   "https://#{new_course_nav_resource_host}/bp_modules/nav_v2_bp_nav_overrides.css?_ver=#{js_assets_version}"
  # end

  # def nav_v2_bp_nav_overrides_js
  #   "https://#{new_course_nav_resource_host}/bp_modules/js/nav_v2_bp_nav_overrides.js?_ver=#{js_assets_version}"
  # end

  # def nav_v2_bp_nav_css
  #   "https://#{new_course_nav_resource_host}/bp_modules/bp-nav.css?_ver=#{js_assets_version}"
  # end

  def enable_account_nav_basis_course_enrollments?
    course_ids = @current_user.enrollments.active.pluck(:course_id).uniq
    account_ids = Course.where(id: course_ids).pluck(:account_id).uniq

    enabled_nav_v2_for_all_courses? ||
      (gb_feature.feature_value(:navigation_v2_account_ids).try(:[], 'ids') & account_ids).present? ||
      (gb_feature.feature_value(:navigation_v2_course_ids).try(:[], 'ids') & course_ids).present?
  end

  def redirect_to_nav_2_dashboard?
    params[:layout] != 'nav_v0' && current_user_is_only_student? && enable_account_nav_basis_course_enrollments?
  end

  # Check to enable new programs to student only in given account
  def current_user_is_only_student?
    @current_user.roles(@domain_root_account).sort == ["user", "student"].sort
  end

  def setting_enabled_to_redirect_to_nav_2_dashboard?
    Setting.find_by(name: 'enable_redirect_to_nav_2_dashboard')&.value.eql?('true')
  end

  def account_school_logo_and_course_dashboard_url(logo_type=nil)
    @nav_logo_url = nav_logo_from_relevant_account(logo_type)
    @nav_course_dashboard_link ||= landing_dashboard_url(@context.id) ? landing_dashboard_url(@context.id) : "/courses/#{@context.id}"
    [@nav_logo_url, @nav_course_dashboard_link]
  end

  def account_nav_school_logo_and_my_programs_url(logo_type=nil)
    account_nav_logo_url = account_nav_default_logo_url
    if feature_account_nav_school_logo_enabled?
      account_nav_logo_url = logo_from_brand_config(@domain_root_account, logo_type) || account_nav_default_logo_url
    end
    [account_nav_logo_url, em_user_programs_url(@current_user.id, layout: 'nav_v2')]
  end

  def nav_logo_from_relevant_account(logo_type)
    account = @context&.account
    nav_logo_url = logo_from_brand_config(account, logo_type)

    while nav_logo_url.blank?
      account = account.parent_account
      nav_logo_url = logo_from_brand_config(account, logo_type)
      break if account.blank?
    end
    nav_logo_url
  end

  def logo_from_brand_config(account, logo_type)
    brand_config = account&.brand_config
    if brand_config
      if logo_type == 'square'
        return brand_config&.variables['ic-brand-header-image']
      else
        return brand_config&.variables['ic-brand-msapplication-tile-wide'] || brand_config&.variables['ic-brand-header-image']
      end
    end
  end

  def feature_account_nav_school_logo_enabled?
    config = gb_feature.feature_value(:account_nav_school_logo) || {}
    account_ids = config["account_ids"] || []
    account_ids.include?(@domain_root_account.id)
  end
end
