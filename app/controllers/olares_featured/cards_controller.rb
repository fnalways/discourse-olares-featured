# frozen_string_literal: true
require "fastimage"

module OlaresFeatured
  class CardsController < ::ApplicationController
    requires_plugin PLUGIN_NAME
    skip_before_action :check_xhr, only: :manage
    before_action :private_response
    before_action :require_editor, except: :feed

    rescue_from ActiveRecord::StaleObjectError do
      render json: { errors: [I18n.t("olares_featured.errors.conflict")] }, status: :conflict
    end
    rescue_from ActiveRecord::RecordInvalid do |error|
      render json: { errors: error.record.errors.full_messages }, status: :unprocessable_entity
    end

    def manage
      render "default/empty"
    end

    def index
      render json: management_data
    end

    def feed
      cards = SiteSetting.olares_featured_public_feed_enabled ? published_cards : []
      render json: { cards: cards }
    end

    def preview
      render json: { cards: published_cards }
    end

    def create
      card = Card.new(card_params.except(:lock_version))
      verify_image_access!(card.upload_id)
      card.created_by_id = card.updated_by_id = current_user.id
      DistributedMutex.synchronize("olares-featured-write") do
        Card.transaction do
          raise Discourse::InvalidParameters.new(:cards) if Card.count >= 200
          card.position = (Card.maximum(:position) || -1) + 1
          card.save!
        end
      end
      render json: management_data, status: :created
    end

    def update
      DistributedMutex.synchronize("olares-featured-write") do
        card = Card.find(params[:id])
        attrs = card_params
        raise Discourse::InvalidParameters.new(:lock_version) unless attrs.key?(:lock_version)
        raise ActiveRecord::StaleObjectError.new(card, "update") unless attrs[:lock_version].to_s == card.lock_version.to_s
        verify_image_access!(attrs[:upload_id]) if attrs.key?(:upload_id) && attrs[:upload_id].to_i != card.upload_id
        card.assign_attributes(attrs)
        card.updated_by_id = current_user.id
        card.save!
      end
      render json: management_data
    end

    def move
      direction = params.require(:direction)
      raise Discourse::InvalidParameters.new(:direction) unless %w[up down].include?(direction)
      expected = params.require(:lock_version).to_s
      DistributedMutex.synchronize("olares-featured-write") do
        Card.transaction do
          cards = Card.ordered.lock.to_a
          index = cards.index { |card| card.id == params[:id].to_i }
          raise Discourse::NotFound if index.nil?
          card = cards[index]
          raise ActiveRecord::StaleObjectError.new(card, "move") unless card.lock_version.to_s == expected
          other = direction == "up" ? index - 1 : index + 1
          if other >= 0 && other < cards.length
            cards[index], cards[other] = cards[other], cards[index]
            cards.each_with_index do |item, position|
              item.update!(position: position, updated_by_id: current_user.id) if item.position != position
            end
          end
        end
      end
      render json: management_data
    end

    def upload
      RateLimiter.new(current_user, "olares-featured-uploads", 10, 1.minute).performed!
      file = params.require(:file)
      unless file.is_a?(ActionDispatch::Http::UploadedFile) && file.size <= 5.megabytes &&
               %i[jpeg png webp].include?(FastImage.type(file.tempfile))
        return render json: { errors: [I18n.t("olares_featured.errors.image")] }, status: :unprocessable_entity
      end
      file.tempfile.rewind
      upload = UploadCreator.new(file.tempfile, file.original_filename, type: "olares_featured_cover").create_for(current_user.id)
      if upload.persisted? && !upload.secure?
        render json: { upload: { id: upload.id, url: upload.url } }
      else
        render json: { errors: upload.errors.full_messages.presence || [I18n.t("olares_featured.errors.image")] }, status: :unprocessable_entity
      end
    end

    private

    def require_editor
      raise Discourse::InvalidAccess unless Access.allowed?(current_user)
    end

    def private_response
      response.headers["Cache-Control"] = "no-store"
      response.headers["X-Robots-Tag"] = "noindex, nofollow"
    end

    def card_params
      params.require(:card).permit(:title, :target_url, :upload_id, :image_alt, :topic_id, :published, :lock_version)
    end

    def verify_image_access!(id)
      upload = Upload.find_by(id: id)
      unless upload && (upload.user_id == current_user.id || UserUpload.exists?(upload_id: id, user_id: current_user.id))
        raise Discourse::InvalidAccess
      end
    end

    def management_data
      { cards: Card.includes(:upload, topic: :category).ordered.map { |card| card.data(management: true) },
        public_feed_enabled: SiteSetting.olares_featured_public_feed_enabled }
    end

    def published_cards
      Card.includes(:upload, topic: :category).where(published: true).ordered.filter_map do |card|
        card.data if card.upload && !card.upload.secure?
      end
    end
  end
end
