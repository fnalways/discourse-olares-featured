import DiscourseRoute from "discourse/routes/discourse";
import { ajax } from "discourse/lib/ajax";
import { i18n } from "discourse-i18n";

export default class extends DiscourseRoute {
  model() { return ajax("/olares-featured/cards.json"); }
  titleToken() { return i18n("olares_featured.title"); }
}
