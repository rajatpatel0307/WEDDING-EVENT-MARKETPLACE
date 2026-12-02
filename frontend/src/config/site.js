// This is the same whitelisted public configuration used by the backend.
// Keep private credentials and private addresses out of public-site.json.
import site from "../../../backend/src/config/public-site.json" with { type: "json" };
export const publicSite = {
  ...site,
  mapUrl:
    !site.contactIsPlaceholder && site.mapAddress
      ? `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(site.mapAddress)}`
      : null,
  directionsUrl:
    !site.contactIsPlaceholder && site.mapAddress
      ? `https://www.google.com/maps/dir/?api=1&destination=${encodeURIComponent(site.mapAddress)}`
      : null,
};

// VITE_* values are public and embedded at build time. Never put secrets here.
const developmentGraphqlUrl = import.meta.env?.PROD ? undefined : "http://localhost:8000/graphql";
export function resolveApiConfig(env = {}) {
  const production = env.PROD === true;
  const graphql = (production && env.VITE_PRODUCTION_GRAPHQL_URL) || env.VITE_GRAPHQL_URL || (production
    ? "https://eventapi.myedupulse.com/graphql"
    : developmentGraphqlUrl);
  function endpoint(value) {
    const url = new URL(value);
    if (!["http:", "https:"].includes(url.protocol) || url.username || url.password ||
        (production && (url.protocol !== "https:" ||
          /^(localhost|127\.|\[::1\])/.test(url.hostname))))
      throw new Error("API URLs must use HTTP(S) and production must use a public HTTPS endpoint.");
    return url.href.replace(/\/$/, "");
  }
  const graphqlUrl = endpoint(graphql);
  const api = (name, path) => endpoint(env[name] || new URL(path, graphqlUrl).href);
  return {
    graphqlUrl,
    apiBase: api("VITE_API_URL", "/api"),
    adminBase: api("VITE_ADMIN_API_URL", "/api/admin"),
    customerBase: api("VITE_CUSTOMER_API_URL", "/api/customer"),
    vendorBase: api("VITE_VENDOR_API_URL", "/api/vendor"),
    marketplaceBase: api("VITE_MARKETPLACE_API_URL", "/api/marketplace"),
    communicationBase: api("VITE_COMMUNICATION_API_URL", "/api/communication"),
  };
}

export const apiConfig = resolveApiConfig(import.meta.env || {});
