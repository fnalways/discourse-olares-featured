# Preview validation

Validated on 2026-12-18 in an isolated GitHub Actions Discourse instance. No production forum was accessed, rebuilt or updated.

## Tested versions

- Plugin code: `d9e5703`.
- Discourse: `2026.9.0-latest`, core commit `9e41a3e35c678fa9fda734245396cf5a94d921b4`.
- Theme adapter: `codex/featured-manager`, commit `6d7f84182998c8de67c8c346432b5dfc7c56a8ee`.
- Existing theme `main` remains at `1b7da20bc61745f6cb861ebc7923773ce23fc262`.

## Results

[Plugin CI run](https://github.com/fnalways/discourse-olares-featured/actions/runs/50240478521) passed:

- 22 request/model tests: group-based authorization, upload validation and retention, optional public discussions, ordering, concurrent edits, publishing and unpublishing, and disabled public feed behavior.
- 6 frontend tests: management form, draft validation, editing, unpublishing and optional discussion parsing.
- 2 real Chromium system tests: an ordinary authorized user uploads a cover, saves, edits and unpublishes without creating topics or posts; the actual theme adapter renders plugin cards and shows the discussion link only on the associated card.
- Database migrations, Rails autoload checks and the real Discourse frontend build completed successfully.

[Theme adapter CI](https://github.com/fnalways/olares-discourse-theme/actions/runs/50236311204) also passed, including 27 Node tests and theme validation. Local checks covered GJS parsing, SCSS setting combinations, locale/settings validation and packaging.

## Screenshots

These are actual browser screenshots from the passing isolated test run, reviewed at desktop and mobile widths. The Discourse logo is a deliberately generic test upload, not proposed production artwork. The clean test forum also uses its default branding and sample topic.

### Management page

The English form accepts either English or Chinese content. The desktop view shows the uploaded 16:9 cover preview; the mobile screenshot shows the top of the same responsive form. The browser test then completes editing and unpublishing at mobile width.

![Desktop management form](screenshots/featured-manager-desktop.png)

[Mobile management form](screenshots/featured-manager-mobile.png)

### Existing homepage style with plugin data

The first card links only to an external guide. The second has a video indicator and an optional discussion link. The existing Featured card markup and styling are retained. The preview notice and Manage Featured link are operator controls.

![Desktop homepage preview](screenshots/featured-homepage-desktop.png)

[Mobile homepage preview](screenshots/featured-homepage-mobile.png)

## Deployment boundary

This verifies the pinned Discourse version in an isolated instance, not the production forum's hosting configuration or compatibility with every other installed plugin. The plugin and public feed default to disabled, and the adapter defaults to the existing settings-based cards. Production installation and enabling the new data source remain separate future actions.

See [安装与预览](INSTALL.zh-CN.md) and [运营维护](OPERATIONS.zh-CN.md).
