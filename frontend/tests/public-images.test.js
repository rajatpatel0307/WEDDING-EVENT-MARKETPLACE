import test from "node:test";
import assert from "node:assert/strict";
import { safeImage, imageFallback } from "../src/services/public.js";
import { apiConfig } from "../src/config/site.js";
import { categoryImageUrl } from "../src/services/category-images.js";

const mediaPath = "/api/media/77ebc820-06d0-4255-bd51-5d249444b614/content?variant=gallery";

test("category images use HTTPS Cloudinary delivery", () => {
  const image = "https://res.cloudinary.com/marrynest/image/upload/v123/categories/venue.webp";
  assert.equal(categoryImageUrl(image), image);
  assert.equal(categoryImageUrl(image.replace("https:", "http:")), image);
  assert.equal(categoryImageUrl(` ${image} `), image);
});

test("missing, static and other providers cannot become category photos", () => {
  for (const image of [null, "", "/assets/categories/venue.webp", "assets/images/categories/venue.webp",
    "/api/media/example/content", "https://example.com/category.jpg", "//res.cloudinary.com/test/photo.jpg",
    "https://res.cloudinary.com.evil.test/photo.jpg", "https://user:pass@res.cloudinary.com/test/photo.jpg",
    "https://res.cloudinary.com:8080/test/photo.jpg", "data:image/png;base64,abc", "javascript:alert(1)"]) {
    assert.equal(categoryImageUrl(image), null, String(image));
  }
});

test("public cards rebase legacy local media links onto the configured API", () => {
  for (const host of ["localhost", "127.0.0.1", "[::1]"]) {
    const url = `http://${host}:5000${mediaPath}`;
    assert.equal(safeImage(url), new URL(mediaPath, apiConfig.apiBase).href);
  }
});

test("public cards still accept HTTPS and relative images", () => {
  for (const url of ["https://res.cloudinary.com/example/image.jpg", mediaPath]) {
    assert.equal(safeImage(url), url === mediaPath ? new URL(mediaPath, apiConfig.apiBase).href : url);
  }
});

test("public cards reject unsafe URLs and unrelated HTTP images", () => {
  for (const url of [
    null,
    "javascript:alert(1)",
    "data:image/svg+xml,<svg/>",
    "//example.com/image.jpg",
    "http://example.com/image.jpg",
    `http://user:password@localhost:5000${mediaPath}`,
    "http://localhost:5000/unrelated/image.jpg",
  ]) {
    assert.equal(safeImage(url), null);
  }
});

test("production images use HTTPS even when database links contain localhost or old domains", () => {
  const options = { production: true, apiBase: "https://eventapi.myedupulse.com/api" };
  for (const host of ["http://localhost:5000", "http://127.0.0.1:8000", "https://old.example"])
    assert.equal(safeImage(host + mediaPath, options), "https://eventapi.myedupulse.com" + mediaPath);
  assert.equal(safeImage("http://res.cloudinary.com/example/photo.jpg", options), "https://res.cloudinary.com/example/photo.jpg");
  assert.equal(safeImage("http://unknown.example/photo.jpg", options), null);
  assert.equal(safeImage("https://user:password@example.com/photo.jpg", options), null);
  assert.equal(safeImage("/\\evil.example/photo.jpg", options), null);
});

test("image failures use existing assets and stop retrying if every fallback fails", () => {
  let source = "https://unavailable.example/photo.jpg";
  const image = { getAttribute: () => source, setAttribute: (_, value) => { source = value; }, removeAttribute() {} };
  const event = { currentTarget: image };
  imageFallback(event, "/assets/category.webp");
  assert.equal(source, "/assets/category.webp");
  imageFallback(event, "/assets/category.webp");
  assert.equal(source, "/images/marrynest-logo-transparent.png");
  imageFallback(event, "/assets/category.webp");
  assert.equal(image.hidden, true);
});

test("responsive image failures release broken srcset candidates before using a fallback", () => {
  const attributes = new Map([
    ["src", "/images/wedding-garden-1024.webp"],
    ["srcset", "/images/wedding-garden-640.webp 640w, /images/wedding-garden-1024.webp 1024w"],
    ["sizes", "90vw"],
  ]);
  const image = {
    getAttribute: name => attributes.get(name),
    removeAttribute: name => attributes.delete(name),
    setAttribute(name, value) {
      assert.equal(attributes.has("srcset"), false);
      assert.equal(attributes.has("sizes"), false);
      attributes.set(name, value);
    },
  };
  imageFallback({ currentTarget: image });
  assert.equal(attributes.get("src"), "/images/marrynest-logo-transparent.png");
  imageFallback({ currentTarget: image });
  assert.equal(image.hidden, true);
});
