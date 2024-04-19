module LiveEvents
  class Webhook
    def self.send_event(event_name:, payload:, time: Time.now, context: {})
      enabled = Setting.find_by(name: 'live_events_webhook_enable')&.value
      return if enabled.blank? || enabled.eql?("false")

      live_events_webhook_url = Setting.find_by(name: 'live_events_webhook_url')&.value
      live_events_webhook_key = Setting.find_by(name: 'live_events_webhook_key')&.value

      return unless live_events_webhook_url || live_events_webhook_key

      headers = {
        'X-LIVE-EVENTS-WEBHOOK-KEY': live_events_webhook_key,
        'Content-Type': 'application/json'
      }

      attributes = context.except(LiveEvents::Client::ATTRIBUTE_BLACKLIST).merge({
                                                            event_name: event_name,
                                                            event_time: time.utc.iso8601(3)
                                                          })
      event = {
        attributes: attributes,
        body: payload,
      }

      @url ||= URI(live_events_webhook_url)
      @client ||= Net::HTTP.new(@url.host, @url.port)
      if @url.scheme.eql?("https")
        @client.use_ssl = true
        @client.verify_mode = OpenSSL::SSL::VERIFY_NONE
      end
      response = @client.post(@url.path, event.to_json, headers)
      LiveEvents.logger.debug("Webhook send live event successful #{response.inspect}")
    end
  end
end
