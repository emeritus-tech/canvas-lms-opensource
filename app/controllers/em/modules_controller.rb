# We are scoping all emeriuts specific models/classes in Em::
# Controller to manage CRUD of user specific user notification
class Em::ModulesController < ApplicationController
  include NewModulesHelper

  before_action :require_context
  before_action :redirect_to_old_module_if_not_enabled

  def index
    begin
      @modules = fetch_course_modules
      raise "Exception in new modules#index" if @modules.empty?
    rescue StandardError => e
      Rails.logger.error "Exception in new modules#index #{e.message} \n #{e.backtrace}"
      redirect_to course_context_modules_path(course_id: @context.id, fallback: true)
    end
  end

  def show
    begin
      module_item = fetch_current_module_item(params[:id])
      if module_item['data'].present?
        redirect_to course_context_modules_item_redirect_path(course_id: params[:course_id], id: module_item['data']['launchItemId'])
      else
        redirect_to course_context_modules_path(course_id: @context.id)
      end
    rescue StandardError => e
      Rails.logger.error "Exception in new modules#show #{e.message} \n #{e.backtrace}"
      redirect_to course_context_modules_path(course_id: @context.id)
    end
  end

  private

  def redirect_to_old_module_if_not_enabled
    # Not considering module nav feature flag -- new_modules_enabled?(@context.id) &&
    unless new_modules_listing_page_enabled?(@context.id)
      redirect_to course_context_modules_path(course_id: @context.id)
    end
  end
end
