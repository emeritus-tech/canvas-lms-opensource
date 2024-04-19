# frozen_string_literal: true

module NewUiI18Helper
  DEFAULTS = {
    # Course Navigation
    course_nav: {
      account_and_more: "Account & More",
      my_programs: "My Programs",
      live_sessions: "Live Sessions",
      notification_settings: "Notification Settings"
    },

    # Account & More Page
    account_more: {
      logout: "Logout",

      my_profile: "My Profile",
      my_profile_description: <<~TEXT.strip,
        Share basic information about yourself so your classmates and program leaders can get to know you.
      TEXT

      calendar: "Calendar",
      calendar_description: <<~TEXT.strip,
        View all your course deadlines and events. You can also sync this calendar with your personal apps, like Google Calendar or Outlook.
      TEXT

      notification_settings: "Notification Settings",
      notification_settings_description: <<~TEXT.strip,
        Choose how you’d like to receive updates about due dates, announcements, discussions, and more.
      TEXT

      inbox: "Inbox",
      inbox_description: "Send and receive messages with your classmates or program leaders directly on Canvas.",

      payment_and_invoice: "Payment & Invoice",
      payment_and_invoice_description: "Access details about your payment plan, upcoming due dates, and receipts.",

      settings: "Settings",
      settings_description: "Update your personal details, like your timezone, pronouns, or language preferences.",

      policies_and_terms: "Policies and Terms",
      policies_and_terms_description: "Read our privacy policy, terms of service, and more."
    },

    # My Programs Page
    my_programs: {
      active_programs: "Active Programs",
      completed_programs: "Completed Programs",
      in_progress: "In Progress",
      starting_soon: "Starting Soon",
      starts_on: "Starts on %{date}",
      go_to_program: "Go to Program",

      course_ended: "Course Ended",
      failed: "You did not pass",
      passed: "You passed",
      pending: "Grades pending",
      result_status: "You did not pass / You passed / Grades pending",
      program_not_accessible: "This program is no longer accessible",
      no_completed_programs: "You don't have any completed programs yet",
      no_active_programs: "You don't have any active programs yet"
    },

    # Module Navigation
    module_nav: {
      missing: "Missing",
      required: "Required",
      points: "%{points} Points",
      course_outline: 'Course Outline'
    }
  }.with_indifferent_access.freeze

  def fetch_i18n_for(scope, key, **opts)
    fallback = DEFAULTS.dig(scope, key)
    raise ArgumentError, "Missing fallback for #{scope}.#{key}" unless fallback
    I18n.t("#{scope}.#{key}", **opts, default: fallback, locale: I18n.locale)
  end

  # <%= course_nav_i18n(:my_programs) %>
  # <%= account_more_i18n(:logout) %>
  # <%= my_programs_i18n(:starts_on, date: "2/10/2023") %>
  # <%= module_nav_i18n(:required) %>

  def course_nav_i18n(key)
    fetch_i18n_for(:course_nav, key)
  end

  def account_more_i18n(key)
    fetch_i18n_for(:account_more, key)
  end

  def my_programs_i18n(key, **opts)
    fetch_i18n_for(:my_programs, key, **opts)
  end

  def module_nav_i18n(key, **opts)
    fetch_i18n_for(:module_nav, key, **opts)
  end
end
