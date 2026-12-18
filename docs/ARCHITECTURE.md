# Architecture and review boundaries

## Ownership

The plugin owns records, upload retention, permission checks and the operator page. The theme adapter owns homepage presentation and only reads a card feed. No plugin operation writes `Topic`, `Post`, theme settings, tags, category settings or analytics configuration.

## Permission boundary

`OlaresFeatured::Access.allowed?` is applied to every management request, including the HTML page, list, upload, update, create, reorder and preview endpoints. It requires the plugin to be enabled and the user to be an active, non-silenced administrator or a member of an explicitly allowed group. The current-user serializer exposes the result for navigation only; the server never trusts that client-side field.

Public feed access does not require the operations group. It returns only published cards when explicitly enabled. Draft data is not included in this response. Existing public discussion links are checked again when serializing; private messages, restricted categories, deleted and unlisted topics cannot supply the public CTA.

CSRF protection, session authentication and read-only site behavior remain Discourse's responsibility through `ApplicationController`. HTML content is escaped by Ember templates. Destinations must be HTTPS without credentials or whitespace. Destination metadata is not fetched by the server.

## Storage

`olares_featured_cards` stores title, URL, public upload ID, optional topic ID, image description, publishing state, ordering, creator/updater, timestamps and lock version. Uploads are created by Discourse `UploadCreator`, validated as JPEG, PNG or WebP, capped at 5 MB and rate limited. Operators may attach their own uploads or keep an existing card's cover; arbitrary other users' uploads cannot be adopted through the API. Secure uploads are never made public by the card editor.

Saved images have an `UploadReference` targeting their card. Replacing a cover updates that reference. Unpublishing retains it. Unused, unsaved uploads can be cleaned by Discourse normally. These are public promotional covers, not secure document storage.

Writes and moves share a site-scoped Discourse distributed mutex. Card updates additionally require an optimistic lock version. The move operation normalizes order inside a database transaction and returns the current list. Records are retained on unpublish. The first release limits the list to 200 records.

## Routes

All paths are relative to the forum base path, such as `/forum`.

| Route | Access | Result |
| --- | --- | --- |
| GET `/olares-featured/manage` | Editor | Native Discourse page shell |
| GET `/olares-featured/cards.json` | Editor | All cards and public-feed state |
| POST `/olares-featured/cards.json` | Editor | Create independent card |
| PUT `/olares-featured/cards/:id.json` | Editor | Edit or publish/unpublish with lock version |
| POST `/olares-featured/cards/:id/move.json` | Editor | Move up/down with lock version |
| POST `/olares-featured/uploads.json` | Editor | Upload validated public cover |
| GET `/olares-featured/preview.json` | Editor | Published cards for operator preview |
| GET `/olares-featured/feed.json` | Anyone allowed onto forum | Published cards only when public feed is enabled |

No endpoint creates a card detail page for search engines. All plugin responses carry no-store and noindex headers. This does not remove the containing public homepage from indexing or make publicly uploaded cover files private.

## UI contract

The management page extends native Discourse controls and color variables, with a form, 16:9 preview and editable rows. It introduces no new font, brand palette, footer, external script or analytics service. At mobile widths the form and preview stack, and row actions wrap below the title. The homepage card component and existing card styles are preserved in the theme adapter; only a management link, source selection and loading/error notes are added.

The standalone plugin needs no theme to edit cards. A direct management URL works with the default Discourse theme. Homepage integration is deliberately an opt-in adapter.
