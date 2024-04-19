module NewUiApiHelper
  def make_api_get_resuest(endpoint)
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
      JSON.parse(res.body)
    end
  rescue StandardError => e
    return []
  end

  def lms_apis_host
    @lms_apis_host ||= (Setting.find_by(name: 'lms_apis_host')&.value || 'http://localhost')
  end
end
