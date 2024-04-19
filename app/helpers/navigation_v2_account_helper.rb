module NavigationV2AccountHelper
  ACCOUNT_TABS_TO_HIDE = ['Files', 'Global announcements', 'ePortfolios', 'Shared Content']

  def new_account_section_tabs
    context = @current_user.profile
    @new_account_section_tabs ||= SectionTabHelper::AvailableSectionTabs.new(context, @current_user, @domain_root_account, session).to_a.map do |tab|
      section_tab = SectionTabHelper::SectionTabTag.new(tab, context, get_active_tab)
      tab_obj = SectionTabPresenter.new(tab, context)
      en_nav_label = tab_label_in_english(tab_obj.label)
      li_attributes = {
        a_tag: section_tab.a_attributes,
        icon: NewUiHelper::ICON_MAP[en_nav_label&.downcase&.to_sym] || 'icon-attach',
        is_hidden: tab_obj.hide? || tab_obj.unused?,
        acitve: tab_obj.active?(get_active_tab),
        label: tab_obj.label,
        en_nav_label: en_nav_label
      }
    end
    @new_account_section_tabs = @new_account_section_tabs.reject{ |tab| ACCOUNT_TABS_TO_HIDE.include?(tab[:en_nav_label]) }
  end

  def new_account_section_tab_by_label(label)
    new_account_section_tabs.select{ |tab| tab[:en_nav_label] == label }.first
  end

  def current_user_course
    @courses = Course.where(id: @current_user.student_enrollments.current.pluck(:course_id))
    @courses.first
  end

  def render_account_nav?
    @current_user && !@context.is_a?(Course) && (@context.is_a?(UserProfile) || params[:layout] == 'nav_v2')
  end

  def date_in_user_time_zone(date)
    time_zone =  @current_user.time_zone || @current_user.account&.time_zone
    date = date.in_time_zone(time_zone)
    return date.strftime('%d/%m/%Y') if ['es', 'pt'].any?{|l| I18n.locale.to_s.include?(l) }

    date.strftime('%m/%d/%Y')
  end

end
