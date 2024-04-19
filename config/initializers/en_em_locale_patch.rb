# frozen_string_literal: true

require "yaml"

Rails.application.config.after_initialize do
  backend = I18n.backend

  EM_LOCALE_MAP = {
    "en" => %i[en en-GB],
    "es" => %i[es es-ES],
    "pt" => %i[pt pt-BR]
  }.freeze

  em_locale_files = {
    "en" => Rails.root.join("config/locales/en_em.yml"),
    "es" => Rails.root.join("config/locales/es_em.yml"),
    "pt" => Rails.root.join("config/locales/pt_em.yml")
  }

  em_locale_files.each do |base_locale, path|
    next unless File.exist?(path)

    yaml = YAML.load_file(path)
    translations = yaml[base_locale]
    next unless translations.is_a?(Hash)

    EM_LOCALE_MAP[base_locale].each do |target_locale|
      # Merge instead of overwrite
      backend.store_translations(
        target_locale,
        translations,
        escape: false
      )
    end
  end
end

