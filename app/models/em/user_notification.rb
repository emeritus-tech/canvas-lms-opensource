# We are scoping all emeriuts specific models/classes in Em::
class Em::UserNotification < ApplicationRecord
  belongs_to :account, touch: true
  belongs_to :user

  validates :start_at, :end_at, :subject, :message, :account_id, :email, presence: true
  validate :validate_email
  validate :validate_dates
  validates :message, length: { maximum: maximum_text_length, allow_blank: false }
  validates :subject, length: { maximum: maximum_string_length }
  validates :subject, uniqueness: { scope: [ :user_id, :start_at, :end_at, :email ] }

  sanitize_field :message, CanvasSanitize::SANITIZE

  before_save :convert_in_user_timezone

  scope :unread, -> { where(state: 'unread') }
  scope :for_email, -> (email) { where(email: email) }
  scope :for_course, -> (course_id) { where(course_id: course_id) }
  scope :active_by_date, -> do
    now = Time.now.utc
    start_at = now.end_of_day
    end_at = now.beginning_of_day
    where('start_at <=? AND end_at >=?', start_at, end_at)
  end

  def validate_dates
    if start_at && end_at && end_at < start_at
      errors.add(:end_at, t("errors.invalid_account_notification_end_at", "User notification end time precedes start time"))
    end
  end

  def validate_email
    unless Pseudonym.by_unique_id(email).exists? || CommunicationChannel.unretired.active.email.by_path(email).exists?
      errors.add(:email, "does not exists")
    end
  end

  def convert_in_user_timezone
    start_at = self.start_at.in_time_zone(user.time_zone)
    end_at = self.end_at.in_time_zone(user.time_zone)
  end

  def user_by_email
    email_user_id = Pseudonym.by_unique_id(email).first&.user_id || CommunicationChannel.unretired.active.email.by_path(email).first&.user_id
    email_user_id != user_id ? email_user_id : user_id
  end
end
