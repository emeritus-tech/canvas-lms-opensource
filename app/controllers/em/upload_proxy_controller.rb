require "net/http"
require "nokogiri"
require "json"
require "stringio"

# We are scoping all emeriuts specific models/classes in Em::
# Proxy Controller to manage s3/gcs uploads
class Em::UploadProxyController < ApplicationController
  skip_before_action :verify_authenticity_token

  def create
    upload_url    = params[:upload_url] || "https://#{Attachment.s3_config.try(:[], 'bucket_name')}.storage.googleapis.com"
    upload_params = params.except(:controller, :action, :upload_url)
    uri = URI.parse(upload_url)
    boundary = "----RubyMultipart#{rand(1_000_000)}"
    post_body = StringIO.new("".b)

    # add all fields
    upload_params.each do |k, v|
      if v.is_a?(ActionDispatch::Http::UploadedFile)
        file = v
        post_body << "--#{boundary}\r\n"
        post_body << "Content-Disposition: form-data; name=\"#{k}\"; filename=\"#{file.original_filename}\"\r\n"
        post_body << "Content-Type: #{file.content_type}\r\n\r\n"
        post_body << file.tempfile.read.b
        post_body << "\r\n"
      else
        post_body << "--#{boundary}\r\n"
        post_body << "Content-Disposition: form-data; name=\"#{k}\"\r\n\r\n"
        post_body << v.to_s
        post_body << "\r\n"
      end
    end

    post_body << "--#{boundary}--\r\n"

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = (uri.scheme == "https")

    # FIX: ensure request path is not empty
    path = uri.path.empty? ? "/" : uri.path
    path += "?#{uri.query}" if uri.query

    request = Net::HTTP::Post.new(path)
    request["Content-Type"] = "multipart/form-data; boundary=#{boundary}"
    request.body = post_body.string
    res = http.request(request)

    case res
    when Net::HTTPCreated # 201
      if res.body.include?("<PostResponse>") # S3 XML
        xml = Nokogiri::XML(res.body)
        render json: {
          data: {
            Bucket: xml.at("Bucket")&.text,
            Key:    xml.at("Key")&.text,
            ETag:   xml.at("ETag")&.text
          }
        }, status: 201

      else # GCS JSON
        render json: { data: JSON.parse(res.body) }, status: 201
      end

    when Net::HTTPRedirection # 302 from success_action_redirect
      redirect_uri = URI(res["location"])
      redirect_http = Net::HTTP.new(redirect_uri.host, redirect_uri.port)
      redirect_http.use_ssl = (redirect_uri.scheme == "https")
      redirect_http.verify_mode = OpenSSL::SSL::VERIFY_NONE  # 🚨 only for dev
      redirect_request = Net::HTTP::Get.new(redirect_uri)
      redirect_res = redirect_http.request(redirect_request)

      render json: JSON.parse(redirect_res.body), status: redirect_res.code.to_i

    else
      render json: { error: "Upload failed", body: res.body }, status: res.code.to_i
    end
  end
end
