class Em::Metadatum < ApplicationRecord

  SUPPORTED_CONTEXT_TYPES = %w[
    Course Enrollment Account User Assignment Quiz DiscussionTopic Module
    Domain ModuleItem AssignmentGroup QuizQuestion Rubric
  ]

  validate :context_type_must_be_valid

  def context_type_must_be_valid
    return if SUPPORTED_CONTEXT_TYPES.include?(context_type)

    errors.add(:context_type, "#{context_type} is not a valid context_type. Supported context_types: #{SUPPORTED_CONTEXT_TYPES.join(', ')}")
  end

  def update_metadata(new_metadata)
    metadata.merge!(new_metadata)
    blank_values = metadata.select{|k, v| v.blank? }
    blank_values.each{ |k, v| metadata.delete(k) }
    save
  end

  def self.context_metadata(context)
    class_name = context.class.name
    if class_name.include?('Enrollment')
      Em::Metadatum.find_by(context_type: 'Enrollment', context_id: context.id)
    elsif class_name.include?('Quiz')
      Em::Metadatum.find_by(context_type: 'Quiz', context_id: context.id)
    else
      Em::Metadatum.find_by(context_type: context.class.name, context_id: context.id)
    end
  end

  def self.domain_metadata(domain)
    Em::Metadatum.find_by(context_type: "Domain", context_id: domain)
  end
end
