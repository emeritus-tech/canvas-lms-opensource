# frozen_string_literal: true

require 'net/http'
require 'uri'

module Growthbook
  class EmFeatureRepository < FeatureRepository
    def fetch
      uri = URI(endpoint)
      use_ssl = uri.scheme == 'https'
      Net::HTTP.start(uri.host, uri.port, use_ssl:) do |http|
        request = Net::HTTP::Get.new(uri)
        timeout = (Setting.find_by(name: 'growthbook_api_timeout')&.value || 5).to_i
        http.open_timeout = timeout
        http.read_timeout = timeout
        res = http.request(request)
        @response = res.is_a?(Net::HTTPSuccess) ? res.body : nil
      end

      return nil if response.nil?

      if use_decryption?
        parsed_decrypted_response
      else
        parsed_plain_text_response
      end
    rescue StandardError => e
      Rails.logger.error "Exception in growthbook api error: #{e.message}"
      Rails.logger.error e.backtrace.join("\n")
      nil
    end
  end
end
