# frozen_string_literal: true

# name: discourse-olares-featured
# about: Independent Featured cards with group-managed publishing. No forum posts are created.
# version: 0.1.0
# authors: Olares
# url: https://github.com/fnalways/discourse-olares-featured
# required_version: 2026.9.0-latest

enabled_site_setting :olares_featured_enabled
register_asset "stylesheets/olares-featured-manager.scss"

module ::OlaresFeatured
  PLUGIN_NAME = "discourse-olares-featured"
end

require_relative "lib/olares_featured/engine"
require_relative "lib/olares_featured/access"

after_initialize do
  UploadSecurity.register_custom_public_type("olares_featured_cover")
  Discourse::Application.routes.append { mount ::OlaresFeatured::Engine, at: "/olares-featured" }
  add_to_serializer(:current_user, :can_manage_olares_featured) do
    ::OlaresFeatured::Access.allowed?(object)
  end
end
