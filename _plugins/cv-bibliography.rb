# frozen_string_literal: true

require_relative "../lib/cv_data"

module Jekyll
  # Shares bibliography data across the presentation cards, web CV, and PDF.
  class CvBibliographyGenerator < Generator
    safe true
    priority :high

    def generate(site)
      resume = site.data["resume"]
      repository = CvData::Repository.new(
        root: site.source,
        scholar_config: site.config.fetch("scholar", {})
      )

      repository.validate_resume!(resume)
      resume["publications"] = repository.publications
      resume["presentations"] = repository.presentations
      site.data["presentation_cards"] = repository.all_presentations.to_h do |item|
        type = item.fetch("type").sub(/\Aposter(?: presentation)?\z/i, "Poster")
        places = item.values_at("eventtitle", "venue", "location").reject(&:empty?)
        event = places.shift
        event = [event, "(#{type})"].compact.join(" ") unless type.empty?
        [item.fetch("key"), {
          "event" => event,
          "place" => places.join(", "),
          "details" => [event, *places, item.fetch("date")].compact.reject(&:empty?)
        }]
      end
      resume["meta"] ||= {}
      resume["meta"]["lastUpdated"] = site.time.strftime("%B %Y")
      register_cv_dependencies(site)
    rescue CvData::Error => error
      raise Jekyll::Errors::FatalException, "CV bibliography: #{error.message}"
    rescue Jekyll::Errors::FatalException
      raise
    rescue StandardError => error
      raise Jekyll::Errors::FatalException,
            "CV bibliography: could not build the bibliography-backed CV: #{error.message}"
    end

    private

    def register_cv_dependencies(site)
      dependencies = CvData::Repository::SOURCE_PATHS.map { |path| site.in_source_dir(path) }
      site.pages.each do |page|
        next unless page.data["layout"] == "cv"

        source = site.in_source_dir(page.path)
        dependencies.each { |dependency| site.regenerator.add_dependency(source, dependency) }
      end
    end
  end
end
