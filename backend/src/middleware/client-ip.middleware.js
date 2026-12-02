import { isIP } from "node:net";
import { ipKeyGenerator } from "express-rate-limit";

// Normalize only the address selected by Express's trusted-proxy traversal.
// Never select a client-supplied X-Forwarded-For entry ourselves.
export function normalizeClientIp(value) {
  if (typeof value !== "string") return null;
  let ip = value.trim();
  if (!isIP(ip)) {
    const match = ip.match(/^\[([^\]]+)\]:(\d{1,5})$/) ||
      ip.match(/^(\d{1,3}(?:\.\d{1,3}){3}):(\d{1,5})$/);
    if (!match || Number(match[2]) > 65535 || !isIP(match[1]) ||
        (ip.startsWith("[") && isIP(match[1]) !== 6)) return null;
    ip = match[1];
  }
  if (isIP(ip) === 4) return ip;
  // Canonicalize equivalent IPv6 spellings; URL rejects ambiguous scope IDs.
  try {
    ip = new URL(`http://[${ip}]/`).hostname.slice(1, -1);
    return ipKeyGenerator(ip, false);
  } catch {
    return null;
  }
}

export function clientIpKey(req) {
  const ip = normalizeClientIp(req.ip);
  if (!ip) throw new Error("Unable to determine client IP address.");
  return ipKeyGenerator(ip);
}

export function captureClientIp(req, res, next) {
  if (req.aborted || req.socket?.destroyed) {
    res.destroy();
    return;
  }

  // Express resolves this getter from the socket on every access. Capture it
  // before asynchronous middleware can outlive the connection's address.
  const ip = normalizeClientIp(req.ip);
  if (!ip) {
    res.status(400).json({ message: "Unable to determine client IP address." });
    return;
  }

  Object.defineProperty(req, "ip", {
    value: ip,
    enumerable: true,
    configurable: true,
  });
  next();
}
