import { module, test } from "qunit";
import { topicId, cardPayload, emptyCard } from "discourse/plugins/discourse-olares-featured/discourse/lib/olares-featured-form";
module("Olares Featured form", function () {
  test("discussion is optional and has no fallback topic", (assert) => {
    assert.strictEqual(topicId("", "https://example.com", "/forum/"), null);
    assert.strictEqual(cardPayload(emptyCard(), "https://example.com", "/forum/").topic_id, null);
  });
  test("accepts only this forum's topic IDs and URLs", (assert) => {
    assert.strictEqual(topicId("42", "https://example.com", "/forum/"), 42);
    assert.strictEqual(topicId("https://example.com/forum/t/a-guide/42/3", "https://example.com", "/forum/"), 42);
    assert.strictEqual(topicId("/forum/t/42/3", "https://example.com", "/forum/"), 42);
    assert.strictEqual(topicId("/forum/t/42", "https://example.com", "/forum/"), 42);
    assert.strictEqual(topicId("https://other.com/forum/t/42", "https://example.com", "/forum/"), undefined);
    assert.strictEqual(topicId("/t/42", "https://example.com", "/forum/"), undefined);
  });
});
