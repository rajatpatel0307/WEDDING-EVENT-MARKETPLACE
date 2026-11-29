import test from "node:test";
import assert from "node:assert/strict";
import { createServer } from "vite";

test("marketplace cards and detail headers show scoped ratings and numeric review counts", async () => {
  const server = await createServer({
    server: { middlewareMode: true, hmr: false, ws: false },
    plugins: [{
      name: "marketplace-rating-fixtures",
      enforce: "pre",
      resolveId(id) {
        if (id === "virtual:marketplace-ratings") return "\0marketplace-ratings";
      },
      load(id) {
        const path = id.replaceAll("\\", "/");
        if (path.endsWith("/context/AuthContext.jsx"))
          return "export const useAuth = () => ({ user: null, notify() {} });";
        if (path.endsWith("/customer/services/wishlist.js"))
          return "export const useWishlist = () => ({ find() {} });";
        if (path.endsWith("/marketplace/api.js")) return `
          export const useMarketplace = path => !path ? {} : path.startsWith('/packages/')
            ? { data: { serviceId: 'service-one' } }
            : path.includes('/availability?') ? { data: { days: [] } }
            : { data: globalThis.__ratingListing };
          export const money = value => String(value);
        `;
        if (path.endsWith("/reviews/api.js")) return `
          export const useReviews = path => {
            if (path?.endsWith('/rating-summary')) {
              globalThis.__ratingRequests.push(path);
              return globalThis.__ratingSummary;
            }
            return path ? { data: { rows: [], total: 0, pageSize: 10 } } : {};
          };
          export const reviewRequest = () => {};
          export const reviewSave = () => {};
          export const imageUrl = () => '';
        `;
        if (path.endsWith("/media/MediaLibrary.jsx"))
          return "export const MediaGallery = () => null;";
        if (id === "\0marketplace-ratings") return `
          import React from 'react';
          import { renderToStaticMarkup } from 'react-dom/server';
          import { MemoryRouter, Routes, Route } from 'react-router-dom';
          import DetailPage from '/src/modules/marketplace/DetailPage.jsx';
          import { DiscoveryCard } from '/src/modules/marketplace/BrowsePage.jsx';
          export const card = item => renderToStaticMarkup(React.createElement(MemoryRouter, null,
            React.createElement(DiscoveryCard, { item })));
          export function detail(type, data, summary = {}) {
            globalThis.__ratingListing = data;
            globalThis.__ratingSummary = summary;
            globalThis.__ratingRequests = [];
            const html = renderToStaticMarkup(React.createElement(MemoryRouter,
              { initialEntries: ['/' + type + '/listing-one'] },
              React.createElement(Routes, null, React.createElement(Route,
                { path: '/' + type + '/:id', element: React.createElement(DetailPage) }))));
            return { html, requests: globalThis.__ratingRequests };
          }
        `;
      },
    }],
  });
  const previousWindow = globalThis.window;
  globalThis.window = { location: { origin: "http://localhost:5173" } };
  try {
    const { card, detail } = await server.ssrLoadModule("virtual:marketplace-ratings");
    const service = {
      id: "service-one", name: "Wedding venue", type: "Service", vendor: "Studio",
      price: 100, pricingType: "Fixed", reviews: "0", rating: 0,
    };
    const data = { service, items: [], packages: [], policies: {}, coverage: {} };
    assert.match(card(service), /No reviews yet/);
    const empty = detail("services", data).html;
    assert.match(empty, /aria-label="No reviews yet"/);
    assert.doesNotMatch(empty, /0\.0 out of 5|0 reviews<\/span>/);
    const one = { ...service, reviews: "1", rating: 4 };
    assert.match(card(one), /4\.0/);
    assert.match(card(one), /\(1 review\)/);
    const single = detail("services", { ...data, service: one }).html;
    assert.match(single, />1 review<\/span>/);
    assert.doesNotMatch(single, />1 reviews<\/span>/);

    // A refreshed summary overrides the older listing snapshot, including a
    // transition to zero when all reviews have been withdrawn or hidden.
    for (const type of ["services", "packages", "vendors"]) {
      const listing = type === "vendors"
        ? { vendor: { ...one, id: "listing-one" }, services: [], categories: [], locations: [] }
        : { ...data, service: one };
      const summary = { data: { averageRating: 4.25, totalReviews: "4", verifiedReviews: "4" } };
      const result = detail(type, listing, summary);
      assert.match(result.html, /aria-label="4\.3 out of 5 from 4 reviews"/);
      assert.match(result.html, /aria-label="Rating overview"/);
      assert.deepEqual(result.requests, [`/${type}/listing-one/rating-summary`],
        "the header and reviews section share one summary request");
      const removed = detail(type, listing, { data: { averageRating: 0, totalReviews: "0" } });
      assert.match(removed.html, /aria-label="No reviews yet"/);
      assert.doesNotMatch(removed.html, /aria-label="4\.0 out of 5/);
    }
  } finally {
    if (previousWindow === undefined) delete globalThis.window;
    else globalThis.window = previousWindow;
    delete globalThis.__ratingListing;
    delete globalThis.__ratingSummary;
    delete globalThis.__ratingRequests;
    await server.close();
  }
});
