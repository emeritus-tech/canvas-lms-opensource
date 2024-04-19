module NewUiResourcesFiles
  def new_course_nav_resource_host
    @resource_host ||= Setting.find_by(name: 'new_course_nav_resource_host')&.value || 'localhost:3002'
  end

  # Use http for localhost so default dev URLs work without TLS.
  def new_course_nav_resource_origin
    h = new_course_nav_resource_host
    scheme = (h == 'localhost' || h.start_with?('127.0.0.1')) ? 'https' : 'https'
    "#{scheme}://#{h}"
  end

  def blueprint_css
    "#{new_course_nav_resource_origin}/blueprint/blueprint.min.css"
  end

  def new_course_nav_overrides_css
    "#{new_course_nav_resource_origin}/blueprint/new_course_nav_overrides.css"
  end

  def blueprint_scoped_icons_and_fonts
    "#{new_course_nav_resource_origin}/blueprint/custom/css/custom_blueprint_fonts.css"
  end

  def canvas_global_css_overrides
    "#{new_course_nav_resource_origin}/canvas_globals/canvas_global_css_overrides.css?_ver=#{js_assets_version}"
  end

  def canvas_global_js_overrides
    "#{new_course_nav_resource_origin}/canvas_globals/canvas_global_js_overrides.js?_ver=#{js_assets_version}"
  end

  def nav_v1_bp_nav_overrides_css
    "#{new_course_nav_resource_origin}/bp_modules/nav_v1_bp_nav_overrides.css?_ver=#{js_assets_version}"
  end

  def new_modules_css
    "#{new_course_nav_resource_origin}/bp_modules/bp-modules.css?_ver=#{js_assets_version}"
  end

  def nav_v2_bp_nav_overrides_css
    "#{new_course_nav_resource_origin}/bp_modules/nav_v2_bp_nav_overrides.css?_ver=#{js_assets_version}"
  end

  def nav_v2_bp_nav_overrides_js
    "#{new_course_nav_resource_origin}/bp_modules/js/nav_v2_bp_nav_overrides.js?_ver=#{js_assets_version}"
  end

  def nav_v2_bp_nav_css
    "#{new_course_nav_resource_origin}/bp_modules/bp-nav.css?_ver=#{js_assets_version}"
  end

  def bp_nav_slimversion_css
    "#{new_course_nav_resource_origin}/bp_modules/bp-nav-slimversion.css?_ver=#{js_assets_version}"
  end

  def canvas_account_nav_v2_css
    "#{new_course_nav_resource_origin}/canvas_bp/canvas_account.css?_ver=#{js_assets_version}"
  end

  def canvas_nav_v2_course_cards
    "#{new_course_nav_resource_origin}/canvas_bp/canvas_nav_course_cards.css?_ver=#{js_assets_version}"
  end

  def account_nav_default_logo_url
    "#{new_course_nav_resource_origin}/nav2/img/logo.png"
  end

  def pass_tick_logo_url
    "#{new_course_nav_resource_origin}/canvas_bp/img/tick.png"
  end

  def new_assignment_show_override_js
    "#{new_course_nav_resource_origin}/new_assignment_page/js/new_assignment.js?_ver=#{js_assets_version}"
  end

  def new_assignment_show_override_css
    "#{new_course_nav_resource_origin}/new_assignment_page/new--assignment--page.css?_ver=#{js_assets_version}"
  end
end
