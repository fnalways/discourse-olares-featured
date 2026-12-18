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
    const parts = path.replace(/\/$/, "").split("/");
    if (parts[1] !== "t") return undefined;
    const idIndex = /^[1-9]\d*$/.test(parts[2] || "") ? 2 : 3;
    const id = parts[idIndex];
    if (!/^[1-9]\d*$/.test(id || "") || parts.length > idIndex + 2) return undefined;
    if (parts[idIndex + 1] && !/^[1-9]\d*$/.test(parts[idIndex + 1])) return undefined;
    return Number.isSafeInteger(Number(id)) ? Number(id) : undefined;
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
