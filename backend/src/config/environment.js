import "dotenv/config";
import { isIP } from "node:net";
export const production = process.env.NODE_ENV === "production";
export function required(name) {
  const value = process.env[name];
  if (!value) throw new Error(`Missing environment variable: ${name}`);
  return value;
}
export function validateEnvironment() {
  allowedOrigins();
  listenOptions();
  trustProxy();
  if (process.env.DB_DIALECT && process.env.DB_DIALECT !== "mssql")
    throw new Error("DB_DIALECT must be mssql");
  for (const name of [
    "DB_NAME",
    // "DB_USER", // Server SQL authentication; unused with local Windows authentication.
    // "DB_PASSWORD",
    "JWT_SECRET",
    "OTP_SECRET",
    "SMTP_HOST",
    "SMTP_FROM",
    "FRONTEND_URL",
  ])
    required(name);
  if (!(process.env.DB_HOST || process.env.DB_SERVER))
    throw new Error("DB_HOST is required");
  for (const name of ["JWT_SECRET", "OTP_SECRET"])
    if (required(name).length < 32)
      throw new Error(`${name} must contain at least 32 random characters`);
  if (production && !required("FRONTEND_URL").startsWith("https://"))
    throw new Error("Production requires HTTPS");
  if (production) {
    const api = new URL(required("PUBLIC_API_URL"));
    if (api.protocol !== "https:" || api.origin !== process.env.PUBLIC_API_URL)
      throw new Error("PUBLIC_API_URL must be an HTTPS origin without a trailing slash in production.");
  }
}

export function trustProxy(env = process.env) {
  const value = env.TRUST_PROXY?.trim();
  if (value === "false" || value === "0") return false;
  if (!value) return env.NODE_ENV === "production" ? "loopback" : false;
  const addresses = value.split(",").map((entry) => entry.trim());
  for (const entry of addresses) {
    if (entry === "loopback") continue;
    const [address, prefix, extra] = entry.split("/");
    const version = isIP(address);
    if (!version || extra !== undefined ||
        (prefix !== undefined && (!/^\d+$/.test(prefix) || Number(prefix) < 1 || Number(prefix) > (version === 4 ? 32 : 128))))
      throw new Error("TRUST_PROXY must contain only loopback or verified IP addresses/CIDRs; universal trust is not allowed.");
  }
  return addresses;
}

export function allowedOrigins(env = process.env) {
  const origins = [env.FRONTEND_URL || "http://localhost:5173", ...(env.CORS_ORIGINS || "").split(",")]
    .map((origin) => origin.trim()).filter(Boolean);
  for (const origin of origins) {
    const url = new URL(origin);
    if (url.origin !== origin || !["http:", "https:"].includes(url.protocol) ||
        (env.NODE_ENV === "production" && url.protocol !== "https:"))
      throw new Error("Frontend/CORS origins must be exact HTTP origins (HTTPS in production), without paths or trailing slashes.");
  }
  return [...new Set(origins)];
}

export const isAllowedOrigin = (origin) =>
  typeof origin === "string" && allowedOrigins().includes(origin);

export const corsOptions = {
  origin(origin, callback) {
    if (!origin || isAllowedOrigin(origin)) return callback(null, true);
    callback(Object.assign(new Error("Origin not allowed."), { status: 403 }));
  },
  // Sessions use HttpOnly access and refresh cookies on GraphQL and REST.
  credentials: true,
  methods: ["GET", "HEAD", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"],
  allowedHeaders: [
    "Content-Type", "Authorization", "Apollo-Require-Preflight", "X-Apollo-Operation-Name",
    "X-Admin-Request", "X-Vendor-Request", "X-Customer-Request", "X-CMS-Request",
    "X-Media-Request", "X-Review-Request", "X-Communication-Request", "X-Communication-Role",
    "If-None-Match", "If-Modified-Since", "Range",
  ],
  exposedHeaders: ["Content-Disposition", "RateLimit", "RateLimit-Policy", "Retry-After"],
};

export function listenOptions(env = process.env) {
  const port = Number(env.PORT || 8000);
  if (!Number.isInteger(port) || port < 1 || port > 65535)
    throw new Error("PORT must be an integer between 1 and 65535.");
  return { port, host: env.HOST || "127.0.0.1" };
}

// Correct legacy managed-image links at the read boundary, without rewriting
// stored records or trusting the Host/X-Forwarded-Host supplied by a client.
export function publicMediaUrl(value, env = process.env) {
  if (typeof value !== "string" || (!value.startsWith("/") && !/^https?:\/\//i.test(value))) return value;
  const origin = env.PUBLIC_API_URL || (env.NODE_ENV === "production"
    ? required("PUBLIC_API_URL")
    : `http://localhost:${env.PORT || 8000}`);
  try {
    const url = new URL(value, origin);
    if (url.username || url.password || !["http:", "https:"].includes(url.protocol)) return value;
    if (/^\/api\/(?:media\/[a-f\d]{8}(?:-[a-f\d]{4}){3}-[a-f\d]{12}\/content|review-images\/[a-f\d]{8}(?:-[a-f\d]{4}){3}-[a-f\d]{12})\/?$/i.test(url.pathname))
      return new URL(url.pathname + url.search, origin).href;
    if (url.hostname === "res.cloudinary.com" && url.protocol === "http:") {
      url.protocol = "https:";
      return url.href;
    }
  } catch {
    // Non-URL text, private file paths and unrelated values retain their contract.
  }
  return value;
}

export function normalizeMediaUrls(value) {
  if (typeof value === "string") return publicMediaUrl(value);
  if (!value || typeof value !== "object" ||
      (!Array.isArray(value) && ![Object.prototype, null].includes(Object.getPrototypeOf(value)))) return value;
  let result = value;
  for (const [key, entry] of Object.entries(value)) {
    const next = normalizeMediaUrls(entry);
    if (next !== entry) {
      if (result === value) result = Array.isArray(value) ? [...value] : { ...value };
      result[key] = next;
    }
  }
  return result;
}
