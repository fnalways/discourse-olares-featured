export function emptyCard() {
  return { title: "", target_url: "", upload_id: null, image: "", image_alt: "", discussion: "", published: false };
}

// Accept a topic ID or a URL on this forum only. The server checks public visibility.
export function topicId(value, origin, base = "") {
  const text = String(value || "").trim();
  if (!text) return null;
  if (/^[1-9]\d*$/.test(text)) return Number(text);
  try {
    const url = new URL(text, origin);
    if (url.origin !== origin) return undefined;
    const prefix = base.replace(/\/$/, "");
    if (prefix && !url.pathname.startsWith(prefix + "/")) return undefined;
    const path = url.pathname.slice(prefix.length);
    const match = path.match(/^\/t\/(?:[^/]+\/)?([1-9]\d*)(?:\/\d+)?\/?$/);
    return match ? Number(match[1]) : undefined;
  } catch { return undefined; }
}

export function cardPayload(draft, origin, base) {
  const id = topicId(draft.discussion, origin, base);
  if (id === undefined) return null;
  return {
    title: draft.title.trim(), target_url: draft.target_url.trim(),
    upload_id: draft.upload_id, image_alt: draft.image_alt.trim(),
    topic_id: id, published: draft.published,
    ...(draft.id ? { lock_version: draft.lock_version } : {}),
  };
}
