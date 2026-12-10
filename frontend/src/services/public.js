import { gql } from "@apollo/client";
import { apiConfig } from "../config/site.js";
export const COMPANY = gql`
  query PublicCompany {
    publicCompany {
      name
      legalName
      contactIsPlaceholder
      email
      phone
      address
      supportHours
      mapUrl
      directionsUrl
    }
  }
`;
export const CATEGORIES = gql`
  query PublicCategories {
    popularServices {
      id
      name
      description
      icon
      image
    }
  }
`;
export const OFFERS = gql`
  query PublicOffers($city: String) {
    activeOffers(city: $city) {
      id
      name
      description
      discountType
      discountValue
      endDate
    }
  }
`;
export const TERMS = gql`
  query PublicTerms {
    publicCompany {
      name
      terms {
        published
        lastUpdated
        sections {
          id
          title
          paragraphs
        }
      }
    }
  }
`;
const card =
  "id name description category location image rating reviewCount startingPrice pricingType capacity verified featured vendorId vendorName";
export const HOME_CARD_LIMIT = 20;
export const HOME = gql`query HomePage($city: String) {
  popularServices { id name description icon image }
  featuredVenues(limit: ${HOME_CARD_LIMIT}, city: $city) { ${card} }
  featuredVendors(limit: ${HOME_CARD_LIMIT}, city: $city) { ${card} }
  featuredPackages(limit: ${HOME_CARD_LIMIT}, city: $city) { id name description price image location vendorName items }
  testimonials { id customerName location rating review weddingDate }
  activeOffers(city: $city) { id name description discountType discountValue endDate }
}`;
export const STATS = gql`
  query MarketplaceStatistics {
    marketplaceStatistics {
      verifiedVendors
      services
      successfulBookings
      cities
    }
  }
`;
export const VENUES = gql`query PublicVenues($city: String, $q: String, $id: ID) { featuredVenues(city: $city, q: $q, id: $id, limit: 24) { ${card} } }`;
export const VENDORS = gql`query PublicVendors($category: String, $city: String, $q: String, $id: ID, $limit: Int = 24) { featuredVendors(category: $category, city: $city, q: $q, id: $id, limit: $limit) { ${card} } }`;
export const PACKAGES = gql`
  query PublicPackages($city: String, $q: String, $id: ID) {
    featuredPackages(city: $city, q: $q, id: $id, limit: 24) {
      id
      name
      description
      price
      image
      location
      vendorName
      items
    }
  }
`;
export const SEARCH = gql`query SearchMarketplace($city: String, $q: String) {
  featuredVenues(city: $city, q: $q, limit: 24) { ${card} }
  featuredVendors(city: $city, q: $q, limit: 24) { ${card} }
  featuredPackages(city: $city, q: $q, limit: 24) { id name description price image location vendorName items }
}`;
export const CONTACT = gql`
  mutation SubmitContactMessage($input: ContactMessageInput!) {
    submitContactMessage(input: $input) {
      success
      message
      reference
    }
  }
`;
export function safeImage(value, options = {}) {
  if (typeof value !== "string" || !value.trim() || value.includes("\\") || value.startsWith("//")) return null;
  const production = options.production ?? (import.meta.env?.PROD || globalThis.location?.protocol === "https:");
  const apiBase = options.apiBase || apiConfig.apiBase;
  try {
    const relative = /^\/(?!\/)/.test(value);
    if (!relative && !/^https?:\/\//i.test(value)) return null;
    const url = new URL(value, apiBase);
    if (url.username || url.password || !["http:", "https:"].includes(url.protocol)) return null;
    if (/^\/api\/(?:media\/[a-f\d]{8}(?:-[a-f\d]{4}){3}-[a-f\d]{12}\/content|review-images\/[a-f\d]{8}(?:-[a-f\d]{4}){3}-[a-f\d]{12})\/?$/i.test(url.pathname)) {
      const managed = new URL(url.pathname + url.search, apiBase);
      return production && managed.protocol !== "https:" ? null : managed.href;
    }
    if (relative) return value;
    if (url.hostname === "res.cloudinary.com") url.protocol = "https:";
    return url.protocol === "https:" ? url.href : null;
  } catch {
    return null;
  }
}

const failedImages = new WeakMap();
export function imageFallback(event, fallback) {
  const image = event.currentTarget;
  const failed = failedImages.get(image) || new Set();
  failed.add(image.getAttribute("src"));
  failedImages.set(image, failed);
  const logo = "/images/marrynest-logo-transparent.png";
  const next = [safeImage(fallback), logo].find(source => source && !failed.has(source));
  if (next) {
    // Otherwise the browser can keep selecting a broken responsive candidate.
    image.removeAttribute("srcset");
    image.removeAttribute("sizes");
    image.setAttribute("src", next);
    if (next === logo) image.alt = "MarryNest — image unavailable";
  } else image.hidden = true;
}
export const money = (value) =>
  value === null || value === undefined
    ? "Price unavailable"
    : new Intl.NumberFormat("en-IN", {
        style: "currency",
        currency: "INR",
        maximumFractionDigits: 0,
      }).format(value);
