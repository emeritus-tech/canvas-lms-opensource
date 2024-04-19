module NewGradebookHelper

  #Picking up LTI gradebook link by this name eg. gradebook_lti_name = 'My Grades'. This is case sensitive
  def gradebook_lti_url(course_id)
    context = @context.is_a?(Course) ? @context : api_find(Course, course_id)
    @tabs = SectionTabHelper::AvailableSectionTabs.new(context, @current_user, @domain_root_account, session).to_a

    grade_lti_tab = @tabs.select do |tab|
      tab = tab.with_indifferent_access
      # Checking tab name as 'My Grade' or gradebook_lti_name on Growth Book and it must be an external_tool(LTI)
      tab_label_in_english(tab['label']) == gb_feature.feature_value(:gradebook_lti_name) && tab['id'].to_s.include?('external_tool')
    end.try(:[], 0)

    return false if grade_lti_tab.blank?
    tab = SectionTabPresenter.new(grade_lti_tab, context)
    @gradebook_lti_url ||= tab.path
  end

  # Enable / Disable gradebook LTI based on course ids configured via growthbook flag
  def enabled_gradebook_lti_for_course?(course_id)
    gb_feature.feature_value(:gradebook_lti_course_ids).try(:[], 'ids').try(:include?, course_id)
  end

  # Enables new gradbook LTI on account level
  def enabled_gradebook_lti_for_account?(course_id)
    context = @context.is_a?(Course) ? @context : api_find(Course, course_id)
    gb_feature.feature_value(:gradebook_lti_account_ids).try(:[], 'ids').try(:include?, context.account_id)
  end

  # Enable / Disable gradebook LTI for all the courses configured via growthbook flag
  def enabled_gradebook_lti_for_all_courses?
    gb_feature.on?(:enable_gradebook_lti_for_all_courses)
  end

  # Checking if gradebook LTI is enabled for account or all courses or specific course
  def enabled_gradebook_lti?(course_id)
    enabled_gradebook_lti_for_account?(course_id) || enabled_gradebook_lti_for_all_courses? || enabled_gradebook_lti_for_course?(course_id)
  end

  # Checking if gradebook LTI  needs to be hidden for non students
  def hide_grades_link_for_non_students?
    non_student_enrollment?
  end

  # Checking if /grades should redirect to gradebook LTI for students
  def redirect_to_gradebook_lti?(course_id)
    !api_request? && enabled_gradebook_lti?(context.id) && !non_student_enrollment? && gradebook_lti_url(course_id)
  end

  # Rejects/Hides gradebook lti tab if its not enabled
  def reject_gradebook_lti_tab(tabs)
    tabs.reject { |tab| tab[:en_nav_label] == gb_feature.feature_value(:gradebook_lti_name) && tab[:a_tag][:href].to_s.include?("external_tool") }
  end
end
