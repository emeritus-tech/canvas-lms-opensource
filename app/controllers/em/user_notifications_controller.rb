# We are scoping all emeriuts specific models/classes in Em::
# Controller to manage CRUD of user specific user notification
module Em
  class UserNotificationsController < ApplicationController

    before_action :require_user

    def index
      respond_to do |format|
        format.json do
          if params[:filters][:email].present?
            notifications = Api.paginate(Em::UserNotification.where(email: params[:filters][:email]), self, api_v1_user_notifications_url, {})
          elsif params[:filters][:course_id].present?
            notifications = Api.paginate(Em::UserNotification.where(course_id: params[:filters][:course_id]), self, api_v1_user_notifications_url, {})
          elsif params[:filters][:include] == 'all'
            notifications = Api.paginate(Em::UserNotification, self, api_v1_user_notifications_url, {})
          end
          render json: notifications || []
        rescue StandardError => e
          render json: { error: 'Request params not present', details: e.message }, status: 400
        end
      end
    end

    def create
      notification = Em::UserNotification.new(user_notification_params)
      notification.assign_attributes({
        account_id: @current_user.account,
        author_id: @current_user.id,
        workflow_state: 'active',
        state: 'unread',
        user_id: notification.user_by_email,
        icon: user_notification_params[:icon] || 'error'
      })

      respond_to do |format|
        if notification.save
          format.json { render json: notification }
        else
          format.json { render json: { errors: notification.errors.full_messages }, status: :bad_request }
        end
      end
    end

    def update
      notification = Em::UserNotification.find_by(id: params[:id])
      if notification
        notification.attributes = user_notification_params
        respond_to do |format|
          if notification.save
            format.json { render json: notification }
          else
            format.json { render json: { errors: notification.errors.full_messages }, status: :bad_request }
          end
        end
      else
        respond_to do |format|
          format.json { render json: { errors: [ "The specified resource does not exist." ] }, status: :bad_request }
        end
      end
    end

    def destroy
      notification = Em::UserNotification.find_by(id: params[:id])
      respond_to do |format|
        if notification
          notification.workflow_state = 'deleted'
          notification.destroy
          format.json { render json: notification }
        else
          format.json { render json: { errors: [ "The specified resource does not exist." ] }, status: :bad_request }
        end
      end
    end

    def read
      notification = Em::UserNotification.find_by(id: params[:id])
      notification.update(state: 'read')
      head :ok
    end

    private

    def user_notification_params
      params.require(:user_notification)
        .permit(:subject, :icon, :message, :start_at, :end_at, :workflow_state, :course_id, :author_id, :user_id, :email, :state)
    end
  end
end