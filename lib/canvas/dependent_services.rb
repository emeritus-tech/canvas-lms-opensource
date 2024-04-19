module Canvas
  class DependentServices

    class << self
      def ping
        data = services.select{|service| service['type'] == 'http' }.map do |service|
          response = make_resuest(service['endpoint'])
          response[:name] = service['name']
          if response[:name] == 'growthbook_features_read'
            endpoint = service['endpoint'].gsub(/sdk(.)*/, 'xxxxxxxxxxxxxxx')
            response[:endpoint] = endpoint
          else
            response[:endpoint] = service['endpoint']
          end
          response
        end
        data << ping_database
        data << ping_redis
        data.as_json
      rescue StandardError => e
        { error: e.message, backtrace: e.backtrace }
      end

      def make_resuest(endpoint)
        uri = URI(endpoint)
        Net::HTTP.start(uri.host, uri.port, use_ssl: true) do |http|
          request = Net::HTTP::Get.new(uri)
          @timeout ||= (Setting.find_by(name: 'diagnose_services_timeout')&.value || 5).to_i
          http.open_timeout = @timeout
          http.read_timeout = @timeout
          res = http.request(request)
          @res_code = res.is_a?(Net::HTTPSuccess) ? { status: 'OK', code: res.code } : { status: 'FAIL', code: res.code }
        end
      rescue StandardError => e
        { status: 'FAIL', error: e.message }
      end

      def ping_database
        ActiveRecord::Base.establish_connection
        ActiveRecord::Base.connection
        if ActiveRecord::Base.connected?
          {  status: 'OK', name: 'canvas_database' }
        else
          {  status: 'FAIL', name: 'canvas_database' }
        end
      rescue StandardError => e
        { status: 'FAIL', name: 'canvas_database', error: e.message }
      end

      def ping_redis
        if CanvasCache::Redis.redis.connected?
          { status: 'OK', name: 'canvas_redis' }
        else
          { status: 'FAIL', name: 'canvas_redis' }
        end
      rescue StandardError => e
        { name: 'canvas_redis', status: 'FAIL', error: e.message }
      end

      def growthbook_features_read
        {
          "name" => 'growthbook_features_read',
          "type" => 'http',
          "endpoint" => "http://localhost/api/features/#{ENV["GB_SDK_KEY"]}"
        }
      end

      def services
        services = [
          {
            name: 'growthbook',
            type: 'http',
            endpoint: 'http://localhost/healthcheck'
          },
          {
            name: 'assignment_extension',
            type: 'http',
            endpoint: 'http://localhost/health_check'
          },
          {
            name: 'classroom_live_events',
            type: 'http',
            endpoint: 'http://localhost/canvas-events/health_check'
          },
          {
            name: 'resources_sd',
            type: 'http',
            endpoint: 'http://localhost'
          },
          {
            name: 'canvas_database',
            type: 'database',
            endpoint: ''
          },
          {
            name: 'canvas_redis',
            type: 'redis_cache',
            endpoint: ''
          },
          {
            name: 'qna_lti',
            type: 'http',
            endpoint: 'http://localhost/q-and-a/api/v1/admin/health-check'
          },
          {
            name: 'course_dashboard_lti',
            type: 'http',
            endpoint: 'http://localhost/course-dashboard/api/v1/health-check'
          },
          {
            name: 'referral_lti',
            type: 'http',
            endpoint: 'http://localhost/referrals/api/v1/health-check'
          },
          {
            name: 'dobby_tutor_bot',
            type: 'http',
            endpoint: 'http://localhost/healthz'
          },
          {
            name: 'user_profile_lti',
            type: 'http',
            endpoint: "http://localhost/user-profile/api/v1/user-profiles/health-check"
          },
          {
            name: 'user_profile_network_lti',
            type: 'http',
            endpoint: "http://localhost/user-network/api/v1/user-profiles/health-check"
          },
          {
            name: 'opencast',
            type: 'http',
            endpoint: "http://localhost/info/health"
          },
          {
            name: "canvas_rce",
            type: "http",
            endpoint: "http://localhost/rce/"
          },
          {
            name: "LAH",
            type: "http",
            endpoint: "http://localhost/health_check"
          },
          {
            name: "Bookmark API",
            type: "http",
            endpoint: "http://localhost/bookmark/api/v1/bookmark/health-check"
          },
          {
            name: "Opencast Video Bookmark API",
            type: "http",
            endpoint: "http://localhost/opencast-video-bookmark/api/v1/video-bookmark/health-check"
          },
          {
            name: "Course Module API",
            type: "http",
            endpoint: "http://localhost/course-modules/api/v1/module/health-check"
          },
          {
            name: "Livesessions API",
            type: "http",
            endpoint: "http://localhost/livesessions/api/v1/ls-health-check"
          },
          {
            name: "Gradebook API",
            type: "http",
            endpoint: "http://localhost/gradebook/api/v1/health-check"
          },
          {
            name: "Opencast Playlist API",
            type: "http",
            endpoint: "http://localhost/opencast-video-playlist/api/v1/health-check"
          },
          {
            name: "Referrals API",
            type: "http",
            endpoint: "http://localhost/referrals/api/v1/health-check"
          },
          {
            name: "Hotspots API",
            type: "http",
            endpoint: "http://localhost/hotspots/api/v1/health-check"
          },
          {
            name: "Player Growthbook",
            type: "http",
            endpoint: "http://localhost/player-growthbook/health"
          },
          {
            name: "Opencast Video Title API",
            type: "http",
            endpoint: "http://localhost/opencast-video-title/api/v1/video-title/health"
          },
          {
            name: "LMS API",
            type: "http",
            endpoint: "http://localhost/api/v1/health-check"
          }
        ].as_json

        path = Rails.root.to_s + '/data/files/dependent_services.json'
        if File.exists?(path)
          services = JSON.parse(File.read(path))
        else
          services
        end

        services << growthbook_features_read
        services
      end
    end
  end
end
