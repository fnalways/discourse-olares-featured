# frozen_string_literal: true
module OlaresFeatured
  module Access
    def self.allowed?(user)
      SiteSetting.olares_featured_enabled && user.present? && !user.suspended? &&
        !user.silenced? &&
        (user.admin? || user.in_any_groups?(SiteSetting.olares_featured_editor_groups_map))
    end
  end
end
