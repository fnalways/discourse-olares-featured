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
    attach_file "Cover image", file_from_fixtures("logo.png")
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
