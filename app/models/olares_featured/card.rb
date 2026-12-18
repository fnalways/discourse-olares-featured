# frozen_string_literal: true
require "uri"

module OlaresFeatured
  class Card < ActiveRecord::Base
    self.table_name = "olares_featured_cards"
    belongs_to :upload, class_name: "::Upload"
    belongs_to :topic, class_name: "::Topic", optional: true
    has_many :upload_references, as: :target, dependent: :destroy, class_name: "::UploadReference"

    validates :title, presence: true, length: { maximum: 160 }
    validates :target_url, presence: true, length: { maximum: 2048 }
    validates :image_alt, length: { maximum: 250 }
    validates :position, numericality: { only_integer: true, greater_than_or_equal_to: 0, less_than: 1_000_000 }
    validates :published, inclusion: { in: [true, false] }
    validate :valid_destination
    validate :public_image
    validate :public_discussion, if: -> { topic_id_changed? && topic_id.present? }
    before_validation { self.title = title&.strip; self.target_url = target_url&.strip; self.image_alt ||= "" }
    after_save :retain_image

    scope :ordered, -> { order(:position, :id) }

    def self.public_topic?(topic)
      topic.present? && topic.visible && !topic.private_message? &&
        topic.deleted_at.nil? && Guardian.new.can_see_topic?(topic)
    end

    def data(management: false)
      result = {
        id: id, title: title, url: target_url,
        image: upload && !upload.secure? ? UrlHelper.cook_url(upload.url) : nil,
        image_alt: image_alt,
        discussion_url: self.class.public_topic?(topic) ? topic.url : nil,
      }
      if management
        result.merge!(upload_id: upload_id, topic_id: topic_id, position: position,
                      published: published, lock_version: lock_version)
      end
      result
    end

    private

    def valid_destination
      uri = URI.parse(target_url.to_s)
      unless uri.is_a?(URI::HTTPS) && uri.host.present? && uri.userinfo.nil? &&
               !target_url.match?(/[\\\x00-\x20\x7f]/)
        errors.add(:target_url, I18n.t("olares_featured.errors.url"))
      end
    rescue URI::InvalidURIError
      errors.add(:target_url, I18n.t("olares_featured.errors.url"))
    end

    def public_image
      unless upload && !upload.secure? && upload.filesize <= 5.megabytes &&
               %w[jpg jpeg png webp].include?(upload.extension.to_s.downcase)
        errors.add(:upload, I18n.t("olares_featured.errors.image"))
      end
    end

    def public_discussion
      errors.add(:topic_id, I18n.t("olares_featured.errors.topic")) unless self.class.public_topic?(topic)
    end

    def retain_image
      UploadReference.ensure_exist!(upload_ids: [upload_id], target: self)
    end
  end
end
