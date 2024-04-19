module EmLiveEvent
  def self.event_enabled_via_filters?(event_name)
    enabled_live_event_names = Setting.find_by(name: 'enabled_live_event_names')&.value
    return false unless enabled_live_event_names
    enabled_live_event_names = enabled_live_event_names&.downcase&.squish

    if enabled_live_event_names == 'all'
      true
    else
      list = enabled_live_event_names&.downcase&.split(',')&.map(&:squish) || []
      list.include?(event_name&.downcase)
    end
  end
end
