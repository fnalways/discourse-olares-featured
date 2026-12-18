# frozen_string_literal: true
require "rails_helper"
RSpec.describe OlaresFeatured::Access do
  it "denies anonymous, silenced and suspended operators" do
    group = Fabricate(:group)
    user = Fabricate(:user, groups: [group])
    SiteSetting.olares_featured_enabled = true
    SiteSetting.olares_featured_editor_groups = group.id.to_s
    expect(described_class.allowed?(nil)).to eq(false)
    expect(described_class.allowed?(user)).to eq(true)
    user.update!(silenced_till: 1.day.from_now)
    expect(described_class.allowed?(user)).to eq(false)
    user.update!(silenced_till: nil, suspended_till: 1.day.from_now)
    expect(described_class.allowed?(user)).to eq(false)
  end
end
