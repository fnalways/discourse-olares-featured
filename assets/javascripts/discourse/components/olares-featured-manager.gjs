import Component from "@glimmer/component";
import { tracked } from "@glimmer/tracking";
import { action } from "@ember/object";
import { on } from "@ember/modifier";
import { fn } from "@ember/helper";
import { ajax } from "discourse/lib/ajax";
import getURL from "discourse/lib/get-url";
import { i18n } from "discourse-i18n";
import { emptyCard, cardPayload } from "../lib/olares-featured-form";

export default class OlaresFeaturedManager extends Component {
  @tracked cards = [];
  @tracked draft = null;
  @tracked busy = false;
  @tracked error = "";
  @tracked notice = "";
  @tracked publicFeed = false;

  constructor() {
    super(...arguments);
    this.applyData(this.args.data);
  }
  applyData(data) {
    this.cards = data.cards;
    this.publicFeed = data.public_feed_enabled;
  }
  get locked() { return this.busy || Boolean(this.draft); }
  get formTitle() { return i18n(this.draft?.id ? "olares_featured.edit" : "olares_featured.add"); }
  get previewTitle() { return this.draft?.title || i18n("olares_featured.preview_title"); }
  get previewUrl() {
    try {
      const url = new URL(this.draft?.target_url);
      return url.protocol === "https:" && !url.username && !url.password ? url.href : null;
    } catch { return null; }
  }
  get rows() {
    return this.cards.map((card, index) => ({ ...card,
      first: index === 0 || this.locked,
      last: index === this.cards.length - 1 || this.locked,
      status: i18n(card.published ? "olares_featured.published" : "olares_featured.draft"),
      toggleLabel: i18n(card.published ? "olares_featured.unpublish" : "olares_featured.publish"),
    }));
  }
  showError(error) {
    this.error = error?.jqXHR?.responseJSON?.errors?.join(" ") ||
      error?.responseJSON?.errors?.join(" ") || i18n("olares_featured.failed");
  }
  @action add() {
    this.draft = emptyCard(); this.error = ""; this.notice = "";
  }
  @action edit(card) {
    this.draft = { ...card, target_url: card.url, discussion: card.topic_id ? String(card.topic_id) : "" };
    this.error = ""; this.notice = "";
  }
  @action cancel() { this.draft = null; this.error = ""; }
  @action change(field, event) {
    this.draft = { ...this.draft, [field]: event.target.value };
  }
  @action check(event) { this.draft = { ...this.draft, published: event.target.checked }; }
  @action async upload(event) {
    const file = event.target.files?.[0];
    if (!file) return;
    this.error = "";
    if (!/^image\/(jpeg|png|webp)$/.test(file.type) || file.size > 5 * 1024 * 1024) {
      this.error = i18n("olares_featured.image_error"); return;
    }
    this.busy = true;
    const data = new FormData(); data.append("file", file);
    try {
      const result = await ajax("/olares-featured/uploads.json", {
        type: "POST", data, processData: false, contentType: false,
      });
      this.draft = { ...this.draft, upload_id: result.upload.id, image: result.upload.url };
    } catch (error) { this.showError(error); }
    finally { this.busy = false; event.target.value = ""; }
  }
  @action async save(event) {
    event.preventDefault();
    const card = cardPayload(this.draft, window.location.origin, getURL("/"));
    this.error = "";
    if (!card) { this.error = i18n("olares_featured.topic_error"); return; }
    if (!this.draft.upload_id) { this.error = i18n("olares_featured.image_error"); return; }
    const id = this.draft.id;
    this.busy = true;
    try {
      this.applyData(await ajax(`/olares-featured/cards${id ? `/${id}` : ""}.json`, {
        type: id ? "PUT" : "POST", data: { card },
      }));
      this.draft = null;
      this.notice = i18n("olares_featured.saved");
    } catch (error) { this.showError(error); }
    finally { this.busy = false; }
  }
  @action async toggle(card) {
    await this.mutate(`/olares-featured/cards/${card.id}.json`, "PUT", {
      card: { published: !card.published, lock_version: card.lock_version },
    });
  }
  @action async move(card, direction) {
    await this.mutate(`/olares-featured/cards/${card.id}/move.json`, "POST", {
      direction, lock_version: card.lock_version,
    });
  }
  async mutate(url, type, data) {
    this.busy = true; this.error = ""; this.notice = "";
    try { this.applyData(await ajax(url, { type, data })); this.notice = i18n("olares_featured.saved"); }
    catch (error) { this.showError(error); }
    finally { this.busy = false; }
  }
  @action async reload() {
    this.busy = true; this.error = ""; this.notice = "";
    try { this.applyData(await ajax("/olares-featured/cards.json")); }
    catch (error) { this.showError(error); }
    finally { this.busy = false; }
  }

  <template>
    <main class="of-manager" aria-busy={{this.busy}}>
      <header class="of-manager__header">
        <div><h1>{{i18n "olares_featured.title"}}</h1><p>{{i18n "olares_featured.intro"}}</p></div>
        <button type="button" class="btn btn-primary of-add" disabled={{this.locked}} {{on "click" this.add}}>{{i18n "olares_featured.add"}}</button>
      </header>
      {{#unless this.publicFeed}}<p class="of-manager__feed-note">{{i18n "olares_featured.preview_only"}}</p>{{/unless}}
      <div class="of-manager__feedback" aria-live="polite">{{this.notice}}</div>
      {{#if this.error}}<div class="alert alert-error" role="alert">{{this.error}}</div>{{/if}}
      {{#if this.draft}}
        <section class="of-editor" aria-labelledby="of-editor-title">
          <form {{on "submit" this.save}}>
            <h2 id="of-editor-title">{{this.formTitle}}</h2>
            <fieldset disabled={{this.busy}}>
              <label for="of-title">{{i18n "olares_featured.card_title"}}</label>
              <input id="of-title" type="text" required maxlength="160" value={{this.draft.title}} {{on "input" (fn this.change "title")}} />
              <label for="of-url">{{i18n "olares_featured.destination"}}</label>
              <input id="of-url" type="url" required maxlength="2048" placeholder="https://" value={{this.draft.target_url}} {{on "input" (fn this.change "target_url")}} />
              <label for="of-cover">{{i18n "olares_featured.cover"}}</label>
              <input id="of-cover" type="file" accept="image/jpeg,image/png,image/webp" aria-describedby="of-cover-help" {{on "change" this.upload}} />
              <p id="of-cover-help" class="of-help">{{i18n "olares_featured.cover_help"}}</p>
              <label for="of-alt">{{i18n "olares_featured.alt"}}</label>
              <input id="of-alt" type="text" maxlength="250" value={{this.draft.image_alt}} {{on "input" (fn this.change "image_alt")}} />
              <label for="of-discussion">{{i18n "olares_featured.discussion"}}</label>
              <input id="of-discussion" type="text" value={{this.draft.discussion}} aria-describedby="of-discussion-help" {{on "input" (fn this.change "discussion")}} />
              <p id="of-discussion-help" class="of-help">{{i18n "olares_featured.discussion_help"}}</p>
              <label class="of-publish" for="of-published"><input id="of-published" type="checkbox" checked={{this.draft.published}} {{on "change" this.check}} />{{i18n "olares_featured.publish_on_save"}}</label>
              <div class="of-actions">
                <button type="submit" class="btn btn-primary of-save">{{i18n "olares_featured.save"}}</button>
                <button type="button" class="btn btn-flat" {{on "click" this.cancel}}>{{i18n "olares_featured.cancel"}}</button>
              </div>
            </fieldset>
          </form>
          <aside class="of-preview" aria-label={{i18n "olares_featured.preview"}}>
            <h3>{{i18n "olares_featured.preview"}}</h3>
            <div class="of-preview__image">{{#if this.draft.image}}<img src={{this.draft.image}} alt={{this.draft.image_alt}} />{{else}}<span>{{i18n "olares_featured.cover_placeholder"}}</span>{{/if}}</div>
            <h3><a href={{this.previewUrl}} target="_blank" rel="noopener" referrerpolicy="no-referrer">{{this.previewTitle}}</a></h3>
            {{#if this.draft.discussion}}<span class="of-preview__discussion">{{i18n "olares_featured.join"}}</span>{{/if}}
          </aside>
        </section>
      {{/if}}
      <section class="of-list" aria-labelledby="of-list-title">
        <div class="of-list__heading"><h2 id="of-list-title">{{i18n "olares_featured.cards"}}</h2><button type="button" class="btn btn-flat" disabled={{this.locked}} {{on "click" this.reload}}>{{i18n "olares_featured.reload"}}</button></div>
        <p class="of-help">{{i18n "olares_featured.order_help"}}</p>
        {{#each this.rows key="id" as |card|}}
          <article class="of-row" data-card-id={{card.id}}>
            <img class="of-row__image" src={{card.image}} alt="" />
            <div class="of-row__info"><h3>{{card.title}}</h3><a href={{card.url}} target="_blank" rel="noopener" referrerpolicy="no-referrer">{{card.url}}</a><span class="of-status" data-published={{card.published}}>{{card.status}}</span></div>
            <div class="of-row__actions">
              <button type="button" class="btn of-edit" disabled={{this.locked}} {{on "click" (fn this.edit card)}}>{{i18n "olares_featured.edit"}}</button>
              <button type="button" class="btn of-toggle" disabled={{this.locked}} {{on "click" (fn this.toggle card)}}>{{card.toggleLabel}}</button>
              <button type="button" class="btn btn-flat of-up" disabled={{card.first}} {{on "click" (fn this.move card "up")}}>{{i18n "olares_featured.up"}}</button>
              <button type="button" class="btn btn-flat of-down" disabled={{card.last}} {{on "click" (fn this.move card "down")}}>{{i18n "olares_featured.down"}}</button>
            </div>
          </article>
        {{else}}<p class="of-empty">{{i18n "olares_featured.empty"}}</p>{{/each}}
      </section>
    </main>
  </template>
}
