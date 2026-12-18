# frozen_string_literal: true
require "rails_helper"

describe "Featured operator workflow", type: :system do
  fab!(:group)
  fab!(:operator) { Fabricate(:user, groups: [group]) }

  before do
    SiteSetting.olares_featured_enabled = true
    SiteSetting.olares_featured_editor_groups = group.id.to_s
    SiteSetting.olares_featured_public_feed_enabled = false
    sign_in(operator)
  end

  it "uploads, saves, edits and unpublishes without creating a discussion" do
    page.current_window.resize_to(1440, 1000)
    visit "/olares-featured/manage"
    expect(page).to have_css(".of-manager h1", text: "Manage Featured")
    topics, posts = Topic.count, Post.count
    click_button "Add card"
    fill_in "Title", with: "A new community guide"
    fill_in "Destination URL", with: "https://docs.example.com/guide"
    attach_file "Cover image", file_from_fixtures("logo.png").path
    expect(page).to have_css(".of-preview__image img")
    expect(page).to have_unchecked_field("Publish this card when saved")
    check "Publish this card when saved"
    click_button "Save card"
    expect(page).to have_css(".of-row h3", text: "A new community guide")
    expect(OlaresFeatured::Card.last.topic_id).to be_nil
    expect(Topic.count).to eq(topics)
    expect(Post.count).to eq(posts)
    expect(OlaresFeatured::Card.last.upload.upload_references).to be_present

    click_button "Edit"
    page.save_screenshot(Rails.root.join("tmp/featured-manager-desktop.png"))
    page.current_window.resize_to(390, 844)
    page.save_screenshot(Rails.root.join("tmp/featured-manager-mobile.png"))
    fill_in "Title", with: "Updated community guide"
    click_button "Save card"
    expect(page).to have_css(".of-row h3", text: "Updated community guide")
    click_button "Unpublish"
    expect(page).to have_css(".of-status", text: "Unpublished")
    expect(OlaresFeatured::Card.last.published).to eq(false)
  end
end

# Opt-in integration check against the isolated theme branch, never a live forum.
describe "Featured theme adapter", type: :system do
  fab!(:group)
  fab!(:operator) { Fabricate(:user, groups: [group]) }

  it "keeps the existing cards and optional discussion link in operator preview" do
    path = ENV["OLARES_FEATURED_THEME_PATH"]
    skip "Set OLARES_FEATURED_THEME_PATH to a local adapter checkout" if path.blank?
    SiteSetting.olares_featured_enabled = true
    SiteSetting.olares_featured_editor_groups = group.id.to_s
    SiteSetting.olares_featured_public_feed_enabled = false
    theme = Fabricate(:theme)
    component = RemoteTheme.import_theme_from_directory(path)
    component.update_setting(:featured_source, "plugin_preview")
    component.update_setting(:track_forum_clicks, false)
    theme.add_relative_theme!(:child, component)
    theme.set_default!
    cover = UploadCreator.new(file_from_fixtures("logo.png"), "logo.png", type: "olares_featured_cover").create_for(operator.id)
    topic = Fabricate(:post).topic
    2.times do |index|
      OlaresFeatured::Card.create!(
        title: index == 0 ? "Read an external guide" : "Watch a community tutorial",
        target_url: index == 0 ? "https://docs.example.com/guide" : "https://youtu.be/oYmYoLPng2o",
        upload_id: cover.id, topic_id: index == 1 ? topic.id : nil, position: index,
        published: true, created_by_id: operator.id, updated_by_id: operator.id,
      )
    end
    sign_in(operator)
    page.current_window.resize_to(1440, 1000)
    visit "/"
    expect(page).to have_css(".oc-featured-card", count: 2)
    expect(page).to have_css(".oc-featured-manage", text: "Manage Featured")
    expect(page).to have_css(".oc-featured-card:first-child .oc-featured-image[href='https://docs.example.com/guide']")
    expect(page).to have_no_css(".oc-featured-card:first-child .oc-discussion-link")
    expect(page).to have_css(".oc-featured-card:nth-child(2) .oc-discussion-link")
    expect(page).to have_css(".oc-featured-image img", count: 2)
    page.save_screenshot(Rails.root.join("tmp/featured-homepage-desktop.png"))
    page.current_window.resize_to(390, 844)
    page.save_screenshot(Rails.root.join("tmp/featured-homepage-mobile.png"))
  end
end
