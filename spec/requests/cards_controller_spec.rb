# frozen_string_literal: true
require "rails_helper"

RSpec.describe OlaresFeatured::CardsController do
  fab!(:group)
  fab!(:editor) { Fabricate(:user, groups: [group]) }
  fab!(:outsider, :user)
  fab!(:cover) { Fabricate(:upload, user: editor) }

  before do
    SiteSetting.olares_featured_enabled = true
    SiteSetting.olares_featured_editor_groups = group.id.to_s
    SiteSetting.olares_featured_public_feed_enabled = false
  end

  def payload
    { title: "Release notes", target_url: "https://www.olares.com/blog/release?utm_source=forum",
      upload_id: cover.id, image_alt: "Release cover", published: false }
  end

  def make_card(**attrs)
    OlaresFeatured::Card.create!(payload.merge(created_by_id: editor.id, updated_by_id: editor.id).merge(attrs))
  end

  it "denies anonymous reads and writes to management and preview" do
    get "/olares-featured/cards.json"
    expect(response.status).to eq(403)
    get "/olares-featured/preview.json"
    expect(response.status).to eq(403)
    post "/olares-featured/cards.json", params: { card: payload }
    expect(response.status).to eq(403)
    get "/olares-featured/manage"
    expect(response.status).to eq(403)
  end

  it "denies unapproved users including moderators" do
    sign_in(outsider)
    post "/olares-featured/cards.json", params: { card: payload }
    expect(response.status).to eq(403)
    sign_in(Fabricate(:moderator))
    get "/olares-featured/cards.json"
    expect(response.status).to eq(403)
  end

  it "allows group members without staff privileges to create independent cards" do
    sign_in(editor)
    expect(editor.staff?).to eq(false)
    topics, posts = Topic.count, Post.count
    post "/olares-featured/cards.json", params: { card: payload }
    expect(response.status).to eq(201)
    card = response.parsed_body["cards"].first
    expect(card["discussion_url"]).to be_nil
    expect(card["url"]).to end_with("?utm_source=forum")
    expect(Topic.count).to eq(topics)
    expect(Post.count).to eq(posts)
    expect(UploadReference.exists?(upload: cover, target: OlaresFeatured::Card.last)).to eq(true)
  end

  it "allows administrators to manage cards and serves the authenticated page shell" do
    sign_in(Fabricate(:admin))
    get "/olares-featured/manage"
    expect(response.status).to eq(200)
    expect(response.headers["X-Robots-Tag"]).to eq("noindex, nofollow")
    get "/olares-featured/cards.json"
    expect(response.status).to eq(200)
  end

  it "revokes access as soon as group membership is removed" do
    sign_in(editor)
    group.remove(editor)
    get "/olares-featured/cards.json"
    expect(response.status).to eq(403)
  end

  it "has no public cards until explicitly enabled and never includes drafts" do
    published = make_card(published: true)
    make_card(title: "Not ready")
    get "/olares-featured/feed.json"
    expect(response.parsed_body["cards"]).to eq([])
    SiteSetting.olares_featured_public_feed_enabled = true
    get "/olares-featured/feed.json"
    expect(response.parsed_body["cards"].map { |c| c["id"] }).to eq([published.id])
    expect(response.parsed_body["cards"].first).not_to have_key("lock_version")
    expect(response.headers["Cache-Control"]).to include("no-store")
  end

  it "offers an operator-only preview while the public feed is off" do
    make_card(published: true)
    sign_in(editor)
    get "/olares-featured/preview.json"
    expect(response.parsed_body["cards"].size).to eq(1)
    get "/olares-featured/feed.json"
    expect(response.parsed_body["cards"]).to eq([])
  end

  it "can publish and unpublish with no post or topic changes" do
    card = make_card
    sign_in(editor)
    put "/olares-featured/cards/#{card.id}.json", params: { card: { published: true, lock_version: card.lock_version } }
    expect(response.status).to eq(200)
    expect(card.reload.published).to eq(true)
    put "/olares-featured/cards/#{card.id}.json", params: { card: { published: false, lock_version: card.lock_version } }
    expect(response.status).to eq(200)
    expect(card.reload.published).to eq(false)
  end

  it "lets another operator edit the card without re-uploading its cover" do
    card = make_card
    other = Fabricate(:user, groups: [group])
    sign_in(other)
    put "/olares-featured/cards/#{card.id}.json", params: { card: payload.merge(title: "Edited", lock_version: card.lock_version) }
    expect(response.status).to eq(200)
    expect(card.reload.updated_by_id).to eq(other.id)
  end

  it "rejects stale updates and requires a version" do
    card = make_card
    old_version = card.lock_version
    card.update!(title: "Someone else's update")
    sign_in(editor)
    put "/olares-featured/cards/#{card.id}.json", params: { card: { title: "Stale", lock_version: old_version } }
    expect(response.status).to eq(409)
    expect(card.reload.title).to eq("Someone else's update")
    put "/olares-featured/cards/#{card.id}.json", params: { card: { title: "No version" } }
    expect(response.status).to eq(400)
  end

  it "atomically reorders cards and catches stale moves" do
    first = make_card(position: 0)
    second = make_card(position: 1)
    sign_in(editor)
    post "/olares-featured/cards/#{second.id}/move.json", params: { direction: "up", lock_version: second.lock_version }
    expect(response.status).to eq(200)
    expect(response.parsed_body["cards"].map { |c| c["id"] }).to eq([second.id, first.id])
    post "/olares-featured/cards/#{second.id}/move.json", params: { direction: "down", lock_version: second.lock_version }
    expect(response.status).to eq(409)
  end

  it "validates HTTPS destinations and prevents attaching someone else's uploads" do
    sign_in(editor)
    ["javascript:alert(1)", "http://example.com", "https://user:pass@example.com", "https://example.com/white space"].each do |url|
      post "/olares-featured/cards.json", params: { card: payload.merge(target_url: url) }
      expect(response.status).to eq(422), url
    end
    foreign = Fabricate(:upload, user: outsider)
    post "/olares-featured/cards.json", params: { card: payload.merge(upload_id: foreign.id) }
    expect(response.status).to eq(403)
  end

  it "rejects secure covers even when owned by the operator" do
    sign_in(editor)
    secure = Fabricate(:secure_upload, user: editor)
    post "/olares-featured/cards.json", params: { card: payload.merge(upload_id: secure.id) }
    expect(response.status).to eq(422)
  end

  it "links to an existing public discussion and supports removing it" do
    topic = Fabricate(:topic)
    card = make_card(topic_id: topic.id)
    sign_in(editor)
    get "/olares-featured/cards.json"
    expect(response.parsed_body["cards"].first["discussion_url"]).to eq(topic.relative_url)
    put "/olares-featured/cards/#{card.id}.json", params: { card: { topic_id: nil, lock_version: card.lock_version } }
    expect(response.status).to eq(200)
    expect(card.reload.topic_id).to be_nil
  end

  it "rejects private topics and hides links if a previously public topic becomes unlisted" do
    sign_in(editor)
    topic = Fabricate(:private_message_topic)
    post "/olares-featured/cards.json", params: { card: payload.merge(topic_id: topic.id) }
    expect(response.status).to eq(422)
    public_topic = Fabricate(:topic)
    card = make_card(topic_id: public_topic.id, published: true)
    public_topic.update!(visible: false)
    get "/olares-featured/preview.json"
    expect(response.parsed_body["cards"].first["discussion_url"]).to be_nil
  end

  it "never leaks a related topic after it moves to a private category or is deleted" do
    topic = Fabricate(:topic)
    card = make_card(topic_id: topic.id, published: true)
    private_category = Fabricate(:category, read_restricted: true)
    topic.update!(category: private_category)
    SiteSetting.olares_featured_public_feed_enabled = true
    get "/olares-featured/feed.json"
    expect(response.parsed_body["cards"].first["discussion_url"]).to be_nil
    topic.update!(deleted_at: Time.zone.now)
    get "/olares-featured/feed.json"
    expect(response.parsed_body["cards"].first["discussion_url"]).to be_nil
  end

  it "protects existing cards and reordering against direct unauthorized requests" do
    card = make_card
    sign_in(outsider)
    put "/olares-featured/cards/#{card.id}.json", params: { card: { published: true, lock_version: card.lock_version } }
    expect(response.status).to eq(403)
    post "/olares-featured/cards/#{card.id}/move.json", params: { direction: "up", lock_version: card.lock_version }
    expect(response.status).to eq(403)
    expect(card.reload.published).to eq(false)
  end

  it "updates image retention when a cover is replaced" do
    card = make_card
    replacement = Fabricate(:upload, user: editor)
    sign_in(editor)
    put "/olares-featured/cards/#{card.id}.json", params: { card: { upload_id: replacement.id, lock_version: card.lock_version } }
    expect(response.status).to eq(200)
    expect(UploadReference.where(target: card).pluck(:upload_id)).to eq([replacement.id])
  end

  it "requires authorization for uploads and rejects non-image payloads" do
    post "/olares-featured/uploads.json", params: { file: "not a file" }
    expect(response.status).to eq(403)
    sign_in(editor)
    post "/olares-featured/uploads.json", params: { file: "not a file" }
    expect(response.status).to eq(422)
  end

  it "uploads a real cover without creating a topic or post" do
    sign_in(editor)
    file = Rack::Test::UploadedFile.new(file_from_fixtures("logo.png"), "image/png")
    topics, posts = Topic.count, Post.count
    post "/olares-featured/uploads.json", params: { file: file }
    expect(response.status).to eq(200)
    upload = Upload.find(response.parsed_body["upload"]["id"])
    expect(upload.secure?).to eq(false)
    expect(upload.user_id).to eq(editor.id)
    expect(Topic.count).to eq(topics)
    expect(Post.count).to eq(posts)
  end

  it "disables management and publishing endpoints when the plugin is off" do
    SiteSetting.olares_featured_enabled = false
    sign_in(editor)
    get "/olares-featured/cards.json"
    expect(response.status).not_to eq(200)
    get "/olares-featured/feed.json"
    expect(response.status).not_to eq(200)
  end
end
