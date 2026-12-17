// Category photos come from administrator uploads to Cloudinary.
export function categoryImageUrl(value) {
  if (typeof value !== "string" || value.includes("\\")) return null;
  try {
    const url = new URL(value.trim());
    if (!["http:", "https:"].includes(url.protocol) ||
        url.hostname !== "res.cloudinary.com" || url.username || url.password || url.port) return null;
    url.protocol = "https:";
    return url.href;
  } catch {
    return null;
  }
}
