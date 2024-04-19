module EmMetadataHelper
  def make_api_get_description_resuest(endpoint)
    uri = URI(endpoint)
    use_ssl = uri.scheme == 'https'
    Net::HTTP.start(uri.host, uri.port, use_ssl:) do |http|
      request = Net::HTTP::Get.new(uri)
      if @lms_apis_token ||= Setting.find_by(name: 'lms_apis_token')&.value
        request['x-api-key'] = @lms_apis_token
      end
      @timeout ||= (Setting.find_by(name: 'lms_apis_timeout')&.value || 20).to_i
      http.open_timeout = @timeout
      http.read_timeout = @timeout
      res = http.request(request)
      # TODO Fix this when we get actual API Details
      # res.body
      JSON.parse(res.body)
    end
  rescue StandardError => e
    return ""
  end

  def lms_apis_host
    @lms_apis_host ||= (Setting.find_by(name: 'lms_apis_host')&.value || 'http://localhost')
  end

  def description_via_api(object)
    return desciption_from_db unless load_assignment_and_dt_description_via_api?
    # TODO Fix this when we get actual API Details
    # make_api_get_description_resuest("http://localhost/login/canvas")
    metadata = Em::Metadatum.context_metadata(object)
    if metadata && metadata['description_url'].present?
      resp = make_api_get_description_resuest(metadata['description_url'])
      resp['description']
    else
      desciption_from_db(object)
    end
  rescue StandardError => e
    desciption_from_db(object)
  end

  def desciption_from_db(object)
    case object.class.name
    when 'Assignment'
      object.description
    when 'DiscussionTopic'
      object.message
    end
  end

  def load_assignment_and_dt_description_via_api?
    @load_desc_via_api ||= Setting.find_by(name: 'load_assignment_and_dt_description_via_api')&.value.eql?('true')
  end
end
