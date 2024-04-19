# frozen_string_literal: true

module AssignmentShowV2Helper
  def enabled_new_assignment_show?(assignment)
    !non_student_enrollment? && supported_submission_types?(assignment) &&
      feature_new_assignment_show_enabled?(assignment.course)
  end

  def feature_new_assignment_show_enabled?(context)
    config = gb_feature.feature_value(:new_assignment_show) || {}

    excluded_course_ids = config["excluded_course_ids"] || []
    included_course_ids = config["included_course_ids"] || []
    account_ids = config["account_ids"] || []

    return false if excluded_course_ids.include?(context.id)
    return true  if account_ids.include?(context.account_id)
    return true  if included_course_ids.include?(context.id)

    false
  end

  def supported_submission_types?(assignment)
    all_types = 'online_text_entry,online_url,media_recording,online_upload'.split(",")
    submission_types = assignment.submission_types&.split(",")
    submission_types.any? { |item| all_types.include?(item) }
  end
end
