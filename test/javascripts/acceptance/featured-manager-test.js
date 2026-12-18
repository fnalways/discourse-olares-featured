import { click, fillIn, visit } from "@ember/test-helpers";
import { test } from "qunit";
import { acceptance } from "discourse/tests/helpers/qunit-helpers";

acceptance("Olares Featured manager", function (needs) {
  needs.user({ can_manage_olares_featured: true });
  needs.settings({ olares_featured_enabled: true });
  let cards;
  let lastSaved;
  needs.hooks.beforeEach(() => {
    cards = [{ id: 1, title: "Release notes", url: "https://example.com/release", image: "/images/avatar.png", image_alt: "", upload_id: 5, topic_id: null, published: true, lock_version: 0, position: 0 }];
    lastSaved = null;
  });
  needs.pretender((server, { response }) => {
    server.get("/olares-featured/cards.json", () => response({ cards, public_feed_enabled: false }));
    server.put("/olares-featured/cards/1.json", (request) => {
      lastSaved = new URLSearchParams(request.requestBody);
      const title = lastSaved.get("card[title]");
      const published = lastSaved.get("card[published]");
      cards = [{ ...cards[0], ...(title ? { title } : {}), ...(published !== null ? { published: published === "true" } : {}) }];
      return response({ cards, public_feed_enabled: false });
    });
    server.post("/olares-featured/cards/1/move.json", () => response({ cards, public_feed_enabled: false }));
  });

  test("renders an operator page with preview-only status and independent cards", async (assert) => {
    await visit("/olares-featured/manage");
    assert.dom(".of-manager h1").hasText("Manage Featured");
    assert.dom(".of-manager__feed-note").includesText("Preview only");
    assert.dom(".of-row").exists({ count: 1 });
    assert.dom(".of-row .of-status").hasText("Published");
    assert.dom(".of-up").isDisabled();
    assert.dom(".of-down").isDisabled();
  });
  test("edits a card with no mandatory discussion", async (assert) => {
    await visit("/olares-featured/manage");
    await click(".of-edit");
    assert.dom("#of-discussion").hasValue("");
    assert.dom(".of-preview__discussion").doesNotExist();
    await fillIn("#of-title", "New release title");
    await click(".of-save");
    assert.dom(".of-row h3").hasText("New release title");
    assert.strictEqual(lastSaved.get("card[topic_id]"), "");
    assert.dom(".of-editor").doesNotExist();
  });
  test("unpublishes without deleting a card", async (assert) => {
    await visit("/olares-featured/manage");
    await click(".of-toggle");
    assert.dom(".of-row").exists({ count: 1 });
    assert.dom(".of-status").hasText("Unpublished");
    assert.dom(".of-toggle").hasText("Publish");
  });
  test("starts a draft and requires a cover before saving", async (assert) => {
    await visit("/olares-featured/manage");
    await click(".of-add");
    assert.dom("#of-published").isNotChecked();
    await fillIn("#of-title", "New guide");
    await fillIn("#of-url", "https://example.com/guide");
    await click(".of-save");
    assert.dom('[role="alert"]').includesText("Upload a JPEG");
    await click(".of-actions .btn-flat");
    assert.dom(".of-editor").doesNotExist();
  });
});
