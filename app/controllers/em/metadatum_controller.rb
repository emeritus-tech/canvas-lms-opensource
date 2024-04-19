# frozen_string_literal: true

# We are scoping all emeriuts specific models/classes in Em::
# Controller to manage CRUD of user specific user notification

#
# Copyright (C) 2014 - present Instructure, Inc.
#
# This file is part of Canvas.
#
# Canvas is free software: you can redistribute it and/or modify it under
# the terms of the GNU Affero General Public License as published by the Free
# Software Foundation, version 3 of the License.
#
# Canvas is distributed in the hope that it will be useful, but WITHOUT ANY
# WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR
# A PARTICULAR PURPOSE. See the GNU Affero General Public License for more
# details.
#
# You should have received a copy of the GNU Affero General Public License along
# with this program. If not, see <http://www.gnu.org/licenses/>.
#

module Em
  # @API Metadatum
  # API for managing user-specific metadata.
  #
  # Metadata can be associated with various Canvas contexts like Courses, Users, Quizzes, etc.
  # This API allows for the creation, retrieval, updating, and deletion of these metadata records.
  #
  # @model Metadatum
  #  {
  #    "title": "Metadatum",
  #    "description": "A metadata record associated with a specific context. A record is uniquely identified by the combination of `context_type` and `context_id`.",
  #    "type": "object",
  #    "required": ["context_type", "context_id", "metadata"],
  #    "properties": {
  #      "id": {
  #        "type": "string",
  #        "example": "42",
  #        "description": "A unique identifier for this metadatum. Note: This field may not be present for all requests. The canonical identifier is the combination of `context_type` and `context_id`."
  #      },
  #      "context_type": {
  #        "type": "string",
  #        "example": "Course",
  #        "description": "The type of context the metadata is associated with (e.g., 'Course', 'User', 'Quiz', 'Domain')."
  #      },
  #      "context_id": {
  #        "type": "string",
  #        "example": "123",
  #        "description": "The unique identifier of the context (e.g., the ID of the Course, User, or Quiz)."
  #      },
  #      "metadata": {
  #        "type": "object",
  #        "example": {
  #          "color": "blue",
  #          "viewed": true
  #        },
  #        "description": "A JSON object of key-value pairs that stores the metadata."
  #      }
  #    }
  #  }
  class MetadatumController < ApplicationController
    before_action :require_user
    before_action :validate_user_grant
    before_action :validate_user_grant_for_domain_metadata, only: [:create, :update, :destroy]
    before_action :validate_metadata_params, only: [:update, :create]
    # before_action :find_metadata, only: [:update, :show, :destroy]
    before_action :find_metadata, only: [:update, :destroy]

    # @API List metadata
    #
    # Returns a paginated list of metadata records.
    # Records can be filtered by `context_type`, `context_id`, and a specific metadata key-value pair.
    #
    # @argument context_type [String]
    #   The type of context to filter by (e.g., 'User', 'Course').
    #
    # @argument context_id [String]
    #   The ID of the context to filter by.
    #
    # @argument metadata_key [String]
    #   The key of the metadata field to filter by.
    #
    # @argument metadata_value [String]
    #   The value of the metadata field to filter by.
    #
    # @example_request
    #  {
    #    "context_type": "User",
    #    "context_id": "42",
    #    "metadata_key": "notifications",
    #    "metadata_value": "enabled"
    #  }
    #
    # @example_response
    #  {
    #    "data": [
    #      {
    #        "context_type": "User",
    #        "context_id": "42",
    #        "metadata": {
    #          "notifications": "enabled"
    #        }
    #      }
    #    ]
    #  }
    #
    # @returns [Array<Metadatum>] A list of matching metadata records.

    def index
      respond_to do |format|
        format.json do
          begin
            metadata = filter_metadata
            paginated = Api.paginate(metadata, self, api_v1_metadata_url, {})
            render json: paginated.as_json(include_root: false)
          rescue StandardError => e
            render json: { error: 'Invalid request parameters', details: e.message }, status: 400
          end
        end
      end
    end

    # @API Create metadatum
    #
    # Creates a metadatum record for a given context type and ID.
    # If a record already exists for the given context, its metadata is merged with the new data.
    #
    # @argument context_type [String, required]
    #   The type of context for the metadata (e.g., 'Course', 'User').
    #
    # @argument context_id [String, required]
    #   The ID of the context.
    #
    # @argument metadata [Object, required]
    #   A JSON object of key-value pairs to store.
    #
    # @example_request
    #  {
    #    "context_type": "Course",
    #    "context_id": "123",
    #    "metadata": {
    #      "theme": "dark",
    #      "notifications": "enabled"
    #    }
    #  }
    #
    # @example_response
    #  {
    #    "data": {
    #      "context_type": "Course",
    #      "context_id": "123",
    #      "metadata": {
    #        "theme": "dark",
    #        "notifications": "enabled"
    #      }
    #    }
    #  }
    #
    # @returns [Metadatum] The created or updated metadata record.

    def create
      create_or_update_metadata
      resp_data = metadata_response
      render json: resp_data[:data], status: resp_data[:status]
    end

    # @API Update metadatum
    #
    # Updates a metadatum record for a given context type and ID.
    # If the record does not exist, it will be created. This endpoint behaves similarly to POST, but semantically aligns with updating.
    #
    # @argument context_type [String, required]
    #   The type of context for the metadata (e.g., 'Course', 'User').
    #
    # @argument context_id [String, required]
    #   The ID of the context.
    #
    # @argument metadata [Object, required]
    #   A JSON object of key-value pairs to update.
    #
    # @example_request
    #  {
    #    "context_type": "Course",
    #    "context_id": "123",
    #    "metadata": {
    #      "theme": "light",
    #      "notifications": "disabled"
    #    }
    #  }
    #
    # @example_response
    #  {
    #    "data": {
    #      "context_type": "Course",
    #      "context_id": "123",
    #      "metadata": {
    #        "theme": "light",
    #        "notifications": "disabled"
    #      }
    #    }
    #  }
    #
    # @returns [Metadatum] The updated metadata record.

    def update
      create_or_update_metadata
      resp_data = metadata_response
      render json: resp_data[:data], status: resp_data[:status]
    end

    # NOTE: This show action is currently not in use and not required by the current API needs.
    # It has been commented out intentionally for cleanup and clarity.
    # Uncomment and modify if required in the future.

    # def show
    #  resp_data = metadata_response
    #  render json: resp_data[:data], status: resp_data[:status]
    # end

    # @API Delete metadatum
    #
    # Deletes a metadatum record for a given context type and ID.
    #
    # @argument context_type [String, required]
    #   The type of context to delete the metadata from (e.g., 'Course', 'User').
    #
    # @argument context_id [String, required]
    #   The ID of the context to delete the metadata from.
    #
    # @example_request
    #  {
    #    "context_type": "Course",
    #    "context_id": "123"
    #  }
    #
    # @example_response
    #  {
    #    "message": "Metadata deleted successfully"
    #  }
    #
    # @returns [Object] A success message upon successful deletion.

    def destroy
      if @em_metadata.destroy
        render json: { message: 'Metadata deleted successfully' }
      end
    end

    private

    def metadata_response
      if @em_metadata.valid?
        { data: @em_metadata.as_json({ include_root: false }), status: 200 }
      else
        { data: { error: @em_metadata.errors.full_messages.join(', ') }, status: 400 }
      end
    end

    def create_or_update_metadata
      unless @em_metadata
        @em_metadata = Em::Metadatum.find_or_initialize_by(
          context_type: params[:context_type],
          context_id: params[:context_id]&.to_s&.gsub('https://', '')
        )
      end
      @em_metadata.update_metadata(metadata_params)
    end

    def metadata_params
      params.require(:metadata).permit!
    end

    def validate_metadata_params
      supported_types = Em::Metadatum::SUPPORTED_CONTEXT_TYPES
      if params[:context_type].blank? || params[:context_id].blank?
        render json: { error: 'Request params context_type, context_id or not present' }, status: 400 and return
      elsif !supported_types.include?(params[:context_type])
        message = "Context type #{params[:context_type]} is not a valid context_type. Supported context_types: #{supported_types.join(', ')}"
        render json: { error: message }, status: 400 and return
      end
    end

    def find_metadata
      if params[:context_type].present? && params[:context_id].present?
        @em_metadata = Em::Metadatum.find_by(
          context_type: params[:context_type],
          context_id: params[:context_id]
        )
      else
        @em_metadata = find_by_metadata_value&.first
      end

      unless @em_metadata
        render json: { error: 'Metadata not found with given parameters' }, status: 400 and return
      end
    end

    def filter_metadata
      context_type    = params[:context_type]
      context_id      = params[:context_id]
      metadata_key    = params[:metadata_key]
      metadata_value  = params[:metadata_value]

      scope = Em::Metadatum.all

      if context_type.present? && context_id.present? && metadata_key.present? && metadata_value.present?
        scope = scope.where(context_type: context_type, context_id: context_id)
                     .where("metadata ->> ? = ?", metadata_key, metadata_value)
      elsif context_type.present? && context_id.present?
        scope = scope.where(context_type: context_type, context_id: context_id)
      elsif context_type.present? && metadata_key.present? && metadata_value.present?
        scope = scope.where(context_type: context_type)
                     .where("metadata ->> ? = ?", metadata_key, metadata_value)
      elsif context_id.present? && metadata_key.present? && metadata_value.present?
        scope = scope.where(context_id: context_id)
                     .where("metadata ->> ? = ?", metadata_key, metadata_value)
      elsif context_type.present?
        scope = scope.where(context_type: context_type)
      elsif metadata_key.present? && metadata_value.present?
        scope = scope.where("metadata ->> ? = ?", metadata_key, metadata_value)
      end

      scope
    end

    def find_by_metadata_value
      metadata_key = params[:metadata_key]
      metadata_value = params[:metadata_value]

      if metadata_key.present? && metadata_value.present?
        Em::Metadatum.where("metadata ->> ? = ?", metadata_key, metadata_value)
      end
    end

    def validate_user_grant_for_domain_metadata
      if params[:context_type] == 'Domain' && !can_do(@domain_root_account, @current_user, :manage_internal_settings)
        render_json_unauthorized
      end
    end

    def validate_user_grant
      authorized_action(@domain_root_account, @current_user, :manage_account_settings)
    end
  end
end
