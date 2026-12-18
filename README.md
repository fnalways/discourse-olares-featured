# Olares Featured Manager

A Discourse plugin for publishing Featured cards without creating topics or posts. Authorized group members can add external links, upload covers, edit titles, reorder cards, publish and unpublish. Linking to an existing public discussion is optional.

**Preview release. Not installed on the production forum.** Both plugin enablement and the public feed are off by default. No existing theme settings or Featured content are changed by this repository.

## Repositories

- Plugin: https://github.com/fnalways/discourse-olares-featured
- Matching theme adapter: https://github.com/fnalways/olares-discourse-theme/tree/codex/featured-manager
- The theme's `main` branch is not changed by this implementation.

## Day-to-day editing

After an administrator installs the plugin and authorizes your group, open `/olares-featured/manage` within your forum's base path. For a forum mounted at `/forum`, the path is `/forum/olares-featured/manage`.

1. Select **Add card**.
2. Enter a title and an HTTPS destination URL. Blog posts, docs, YouTube videos and other websites are supported. URL parameters are retained.
3. Upload a JPEG, PNG or WebP cover, up to 5 MB. Cards crop covers to 16:9. Optional image description supplies accessible alternative text.
4. Optionally enter an existing public forum topic's URL or ID. Leave it empty to hide **Join the discussion**.
5. Save unpublished, or check **Publish this card when saved**.
6. Use **Move up**, **Move down**, **Edit**, **Publish** and **Unpublish** from the list. Unpublish retains the record for later reuse.

No admin or moderator role is required for these actions. All authorized operators can edit all cards. Administrators can also manage cards. Suspended or silenced users cannot manage cards. Concurrent edits return a conflict instead of silently overwriting another operator's work.

## Preview and installation

See [安装与预览说明](docs/INSTALL.zh-CN.md) and [运营指南](docs/OPERATIONS.zh-CN.md). Installing a server plugin differs from installing a theme component and requires access to the Discourse server or cooperation from its hosting provider.

- Plugin setting `olares_featured_enabled`: initially **off**.
- `olares_featured_editor_groups`: initially empty; an administrator chooses the operations group once.
- `olares_featured_public_feed_enabled`: initially **off**. Operators can preview published cards through an authenticated endpoint while it is off.
- Theme setting `featured_source`: defaults to **settings**, preserving existing cards. The isolated adapter also supports **plugin_preview** and **plugin**.

The preview branch preserves the existing public Featured markup and CSS. Video links stay image links with the existing video indicator; no autoplay or embedded player is added. No footer or new analytics is added.

## Data and indexing

Cards live in `olares_featured_cards`, with creator/updater IDs, timestamps and optimistic-lock versions. There are no card topic pages, posts, search entries, notification messages or sitemap entries. Management endpoints require server-side authorization and carry `noindex, nofollow` and `no-store` headers. Published titles and destination links remain visible on the homepage, which can itself be indexed normally.

Covers are public Discourse uploads, including covers for unpublished cards. Do not upload confidential images. Saved cards retain their covers through Discourse `UploadReference` records, including after unpublishing. Abandoned unsaved uploads follow Discourse's normal cleanup. Discussion links are omitted if their topic later becomes private, deleted or unlisted.

## Development and compatibility

Target: Discourse **2026.9.0-latest**, tested in CI against core commit `9e41a3e35c678fa9fda734245396cf5a94d921b4`. The plugin uses native Rails, Ember and Discourse upload storage. No external CMS, API key in the browser, or runtime package service is required.

In a Discourse development checkout:

```sh
LOAD_PLUGINS=1 RAILS_ENV=test bundle exec rspec plugins/discourse-olares-featured/spec
LOAD_PLUGINS=1 bin/rake 'plugin:qunit[discourse-olares-featured]'
```

The GitHub workflow runs real Discourse request/model tests, Ember acceptance/unit tests and Chromium system tests. See [validation results and desktop/mobile screenshots](docs/VALIDATION.md), and review the latest [Actions results](https://github.com/fnalways/discourse-olares-featured/actions) before installing. This repository does not deploy to any forum.
