# frozen_string_literal: true

# The decorative word cloud on the homepage (config/home_cloud.yml).
module HomeCloud
  Word = Data.define(:name, :slug, :weight) do
    def panlexicon?
      weight.zero?
    end
  end

  def self.words
    @words ||= YAML.load_file(Rails.root.join("config/home_cloud.yml"), symbolize_names: true).map { |attrs| Word.new(**attrs) }
  end
end
