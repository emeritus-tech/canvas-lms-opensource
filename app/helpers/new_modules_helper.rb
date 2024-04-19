# frozen_string_literal: true

module NewModulesHelper
  # Enables new modules pages on course level
  def enabled_new_modules_for_course?(course_id)
    gb_feature.feature_value(:new_modules_course_ids).try(:[], "ids").try(:include?, course_id)
  end

  # Enables new modules pages on account level
  def enabled_new_modules_for_account?(course_id)
    context = @context.is_a?(Course) ? @context : api_find(Course, course_id)
    gb_feature.feature_value(:new_modules_account_ids).try(:[], "ids").try(:include?, context.account_id)
    # gb_feature.feature_value(:new_modules_account_ids).try(:[], "ids").try(:&, context.account_chain_ids).present?
  end

  def new_modules_enabled?(course_id)
    request.path.include?("/courses/#{course_id}") && (enable_new_modules_for_all_roles? || !non_student_enrollment?) &&
      (enabled_new_modules_for_account?(course_id) || enabled_new_modules_for_all_courses? || enabled_new_modules_for_course?(course_id))
  end

  def new_modules_listing_page_enabled?(course_id)
    request.path.include?("/courses/#{course_id}") && (enable_new_modules_for_all_roles? || !non_student_enrollment?) &&
      (
        enabled_new_modules_listing_page_for_account?(course_id) ||
        enabled_new_modules_listing_page_for_all_courses? ||
        enabled_new_modules_listing_page_for_course?(course_id)
      )
  end

  # Enables new modules pages on course level
  def enabled_new_modules_listing_page_for_course?(course_id)
    gb_feature.feature_value(:new_modules_listing_page_course_ids).try(:[], "ids").try(:include?, course_id)
  end

  # Enables new modules listing page for all coueses
  def enabled_new_modules_listing_page_for_account?(course_id)
    context = @context.is_a?(Course) ? @context : api_find(Course, course_id)
    gb_feature.feature_value(:new_modules_listing_page_account_ids).try(:[], "ids").try(:include?, context.account_id)
    # gb_feature.feature_value(:new_modules_listing_page_account_ids).try(:[], "ids").try(:&, context.account_chain_ids).present?
  end

  # Enables new modules listing page for all coueses
  def enabled_new_modules_listing_page_for_all_courses?
    gb_feature.on?(:enable_new_modules_listing_page_for_all_courses)
  end

  def redirect_to_em_modules_enabled?
    # new_modules_enabled?(@context.id) && -- not cosidering module nav feature flag
    params[:fallback].blank? && new_modules_listing_page_enabled?(@context.id)
  end

  # Enables new modules pages for all coueses
  def enabled_new_modules_for_all_courses?
    gb_feature.on?(:enable_new_modules_for_all_courses)
  end

  # Enables new modules pages for all roles
  def enable_new_modules_for_all_roles?
    gb_feature.on?(:enable_new_modules_for_all_roles)
  end

  # Enables new modules nav for modules path
  def enable_new_modules_nav?(course_id)
    params[:headless].blank? &&
      (request.path.include?('/modules/items') || params['module_item_id'].present? || module_item?) &&
      new_modules_enabled?(course_id)
  end

  # FIXME: Remove this
  # def new_modules_css
  #   "https://#{new_course_nav_resource_host}/bp_modules/bp-modules.css"
  # end

  def make_resuest(endpoint)
    uri = URI(endpoint)
    Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
      request = Net::HTTP::Get.new(uri)
      if new_modules_api_token = Setting.find_by(name: 'new_modules_api_token')&.value
        request['Authorization'] = new_modules_api_token
      end
      timeout = (Setting.find_by(name: 'new_modules_api_timeout')&.value || 5).to_i
      http.open_timeout = timeout
      http.read_timeout = timeout
      res = http.request(request)
      res.is_a?(Net::HTTPSuccess) ? JSON.parse(res.body) : {}
    end
  end

  def fetch_course_modules
    url = "#{course_modules_api_origin}/course-modules/api/v1/module/modules?courseId=#{params[:course_id]}&userId=#{@current_user.id}"
    make_resuest(url)
  end

  def fetch_current_module_item(module_id)
    url = "#{course_modules_api_origin}/course-modules/api/v1/module/#{module_id}/item?courseId=#{params[:course_id]}&userId=#{@current_user.id}"
    make_resuest(url)
  end

  def fetch_module_items
    if Setting.find_by(name: 'new_modules_via_apis')&.value.eql?('true')
      module_id = ContentTag.find_by(id: (params[:module_item_id] || params[:id])).context_module.id
      url = "#{course_modules_api_origin}/course-modules/api/v1/module/#{module_id}/items?courseId=#{params[:course_id]}&userId=#{@current_user.id}"
      make_resuest(url)['data']
    else
      module_items_json_new
    end
  end

  def course_modules_api_host
    Setting.find_by(name: 'course_modules_api_host')&.value || 'localhost'
  end

  def course_modules_api_origin
    h = course_modules_api_host
    scheme = (h == 'localhost' || h.start_with?('127.0.0.1')) ? 'http' : 'https'
    "#{scheme}://#{h}"
  end

  def module_item?
    ['assignments', 'quizzes', 'discussion_topics'].any?{ |item| request.path.include?(item) } &&
      ContentTag.exists?(content_id: (params[:quiz_id] || params[:id]), context_id: @context.id, content_type: ['Assignment', "Quizzes::Quiz", "DiscussionTopic"])
  end

  def module_nav_item_json(ct)
    completed = completed?(ct)
    item = ct.content
    item = item.assignment if item.is_a?(DiscussionTopic) && item.assignment
    item = item.overridden_for(@current_user) if item.respond_to?(:overridden_for)

    {
      'id': ct.id,
      'type': ct.content_type,
      'title': ct.title,
      'moduleId': ct.context_module_id,
      'htmlUrl': "/courses/#{ct.context_id}/modules/items/#{ct.id}",
      'points': (item.try(:points_possible) || 0).to_i,
      'completed': completed,
      'missing': missing?(ct, completed),
      'state': ct.progression_for_user(@current_user)&.workflow_state,
      'content_id': ct.content_id,
      'active': set_active_for_module_item?(ct)
    }
  end

  # TOOD - Remove this post deployment
  # def item_d(ct)
  #   item = ct.content
  #   item = item.assignment if (item.is_a?(DiscussionTopic) || item.is_a?(Quizzes::Quiz)) && item.assignment
  #   item = item.overridden_for(@current_user) if item.respond_to?(:overridden_for)
  #   gt = item.grading_type if item.respond_to?(:grading_type)
  #   submission_types_array = item.submission_types_array if item.respond_to?(:submission_types_array)
  #   [gt, item.try(:points_possible), item.class.name, submission_types_array]
  # end

  def set_active_for_module_item?(ct)
    ct.id == params['module_item_id'].to_i || (ct.content_id == (params['quiz_id'] || params['id']).to_i)
  end

  def missing?(ct, completed)
    item = ct.content
    item = item.assignment if (item.is_a?(DiscussionTopic) || item.is_a?(Quizzes::Quiz)) && item.assignment
    item = item.overridden_for(@current_user) if item.respond_to?(:overridden_for)
    due_at = item.try(:due_at) ? DateTime.now.utc > item.try(:due_at) : false
    grading_type = item.grading_type if item.respond_to?(:grading_type)

    # Quiz which are not graded will not have grading_type we have to check quiz_type
    if item.is_a?(Quizzes::Quiz) && item.assignment.nil?
      required_assignment = item.try(:points_possible).to_f > 0 && !item.graded?
    else
      required_assignment = item.try(:points_possible).to_f > 0 && grading_type != 'not_graded'
    end

    required_assignment &&
    !completed &&
    due_at &&
    !ct.locked_for?(@current_user, { check_policies: true, context: ct.context })
  end

  def grouped_item_header(ct)
    {
      'groupId': ct.id,
      'groupTitle': ct.title,
      'items' => []
    }
  end

  def completed?(content_tag)
    context_module = content_tag.context_module
    progression = context_module.evaluate_for(@current_user)
    if progression && (criterion = context_module.completion_requirements&.detect { |r| r[:id] == content_tag.id })
      !!(progression.requirements_met.present? && progression.requirements_met.detect { |r| r[:type] == criterion[:type] && r[:id] == content_tag.id })
    else
      false
    end
  end

  def find_context_module
    cm = ContentTag.find_by(id: params[:module_item_id] )&.context_module
    unless cm
      if request.path.include?('assignments')
        cm = ContentTag.find_by(content_id: params[:id], content_type: 'Assignment', context_id: @context.id)&.context_module
      elsif request.path.include?('quizzes')
        cm = ContentTag.find_by(content_id: (params[:quiz_id] || params[:id]), content_type: "Quizzes::Quiz", context_id: @context.id)&.context_module
      elsif request.path.include?('discussion_topics')
        cm = ContentTag.find_by(content_id: params[:id], content_type: "DiscussionTopic", context_id: @context.id)&.context_module
      end
    end
    return cm
  end

  def module_items_json_new
    cm = find_context_module
    data = { 'items' => [], 'groupedItems' => [] }
    cts = cm.content_tags_visible_to(@current_user)
    module_header = cts[0]
    data['moduleName'] = cm.name
    data['moduleId'] = cm.id

    if module_header.content_type == 'ContextModuleSubHeader'
      data['moduleSubText'] = module_header.title
      cts.delete_at(0)
    end

    cts.each do |ct|
      break if ct.content_type == 'ContextModuleSubHeader'

      if !data['items'].any?{|i| i['id'] == ct.id } && ct.content_type != 'ContextModuleSubHeader'
        data['items'] << module_nav_item_json(ct)
      end
    end

    sub_headers = cts.select{|ct| ct.content_type == 'ContextModuleSubHeader' }

    sub_headers.each_with_index do |sub_header, index|
      cts_g_data = grouped_item_header(sub_header)
      start_i = cts.index(sub_header)
      end_i = cts.index(sub_headers[index+1])

      if end_i.nil?
        g_cts = cts[(start_i + 1)..-1]
        g_cts.each do |g_ct|
          cts_g_data['items'] << module_nav_item_json(g_ct)
        end
      else
        g_cts = cts[(start_i + 1)..(end_i-1)]
        g_cts.each do |g_ct|
          cts_g_data['items'] << module_nav_item_json(g_ct)
        end
      end
      data['groupedItems'] << cts_g_data
    end

    data.with_indifferent_access
  rescue StandardError => e
    Rails.logger.error "Exception in new modules#module_items_json_new #{e.message} \n #{e.backtrace}"
    return {}
  end

  def module_item_icon(type)
    case type
    when 'Page', 'WikiPage'
      'blueprint-icon icon-article'
    when 'File'
      'blueprint-icon icon-article'
    when 'Discussion', 'DiscussionTopic'
      'blueprint-icon icon-discussions-2 icon-3x'
    when 'Video'
      'blueprint-icon icon-video'
    when 'Documment'
      'blueprint-icon icon-document'
    when 'Assignment'
      'blueprint-icon icon-assignments-2 icon-3x'
    when 'Quiz', 'Quizzes::Quiz'
      'blueprint-icon icon-quizzes'
    when 'ExternalTool'
      'blueprint-icon icon-attach'
    when 'ExternalUrl'
      'blueprint-icon icon-attach'
    when 'SubHeader'
      ''
    when 'Attachment'
      'blueprint-icon icon-attach'
    end
  end

end
