# AnnouncementMessage message helper to add the domain absolute urls in announcement email
module AnnouncementMessage
  extend ActiveSupport::Concern

  included do
    before_save :add_absolute_urls_in_html_body
  end

  private

  def add_absolute_urls_in_html_body
    html = self.html_body
    if html && self.notification_name&.include?('Announcement')
      domain = "#{HostUrl.protocol}://#{HostUrl.context_host(link_root_account, ApplicationController.test_cluster_name)}"
      updated_html = html.gsub(/href="\/([^"]*)"/) do
        relative_path = Regexp.last_match(1)
        "href=\"#{domain}/#{relative_path}\""
      end

      self.html_body = updated_html
    end
  end
end
