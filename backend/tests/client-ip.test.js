import test from "node:test";
import assert from "node:assert/strict";
import express from "express";
import { rateLimit } from "express-rate-limit";
import { captureClientIp, normalizeClientIp, clientIpKey } from "../src/middleware/client-ip.middleware.js";

async function serve(t, app) {
  const server = app.listen(0, "127.0.0.1");
  await new Promise((resolve) => server.once("listening", resolve));
  t.after(() => new Promise((resolve) => server.close(resolve)));
  return (headers = {}) =>
    fetch(`http://127.0.0.1:${server.address().port}/`, {
      headers: { Connection: "close", ...headers },
    });
}

test("rate limiting retains the client IP when the socket loses its address during an await", async (t) => {
  const errors = t.mock.method(console, "error", () => {});
  const app = express();
  app.use(captureClientIp);
  app.use(
    rateLimit({
      windowMs: 60000,
      limit: 1,
      skip: async (req) => {
        await Promise.resolve();
        // Model the socket losing its remote address after disconnection.
        Object.defineProperty(req.socket, "remoteAddress", {
          value: undefined,
        });
        return false;
      },
    }),
  );
  app.get("/", (req, res) => res.json({ ip: req.ip, key: req.rateLimit.key }));
  const request = await serve(t, app);
  const response = await request();
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), {
    ip: "127.0.0.1",
    key: "127.0.0.1",
  });
  assert.equal((await request()).status, 429);
  assert.equal(errors.mock.callCount(), 0);
});

test("captured addresses obey Express proxy trust and ignore untrusted forwarded headers", async (t) => {
  for (const trusted of [false, "loopback"]) {
    const app = express();
    app.set("trust proxy", trusted);
    app.use(captureClientIp);
    app.get("/", (req, res) => res.json({ ip: req.ip }));
    const request = await serve(t, app);
    const response = await request({ "X-Forwarded-For": "203.0.113.8" });
    assert.deepEqual(await response.json(), {
      ip: trusted ? "203.0.113.8" : "127.0.0.1",
    });
  }
});

test("captured IPv6 addresses retain subnet rate limiting and separate client networks", async (t) => {
  const errors = t.mock.method(console, "error", () => {});
  const app = express();
  app.set("trust proxy", "loopback");
  app.use(captureClientIp);
  app.use(rateLimit({ windowMs: 60000, limit: 1 }));
  app.get("/", (req, res) => res.sendStatus(200));
  const request = await serve(t, app);
  assert.equal(
    (await request({ "X-Forwarded-For": "2001:db8:1234:5600::1" })).status,
    200,
  );
  assert.equal(
    (await request({ "X-Forwarded-For": "2001:db8:1234:56ff::2" })).status,
    429,
  );
  assert.equal(
    (await request({ "X-Forwarded-For": "2001:db8:abcd::1" })).status,
    200,
  );
  assert.equal(errors.mock.callCount(), 0);
});

test("requests without an IP are rejected before the rate limiter, even with a forged header", async (t) => {
  const app = express();
  app.use((req, res, next) => {
    Object.defineProperty(req.socket, "remoteAddress", { value: undefined });
    next();
  });
  app.use(captureClientIp);
  const reachedLimiter = t.mock.fn();
  app.use(reachedLimiter);
  const request = await serve(t, app);
  const response = await request({ "X-Forwarded-For": "203.0.113.8" });
  assert.equal(response.status, 400);
  assert.equal(reachedLimiter.mock.callCount(), 0);
});

test("already disconnected requests stop before accessing the IP or rate limiter", () => {
  for (const req of [{ aborted: true }, { socket: { destroyed: true } }]) {
    Object.defineProperty(req, "ip", {
      get() {
        throw Error("IP accessed after disconnect");
      },
    });
    let destroyed = false;
    captureClientIp(
      req,
      {
        destroy() {
          destroyed = true;
        },
      },
      () => {
        assert.fail("Disconnected request continued");
      },
    );
    assert.equal(destroyed, true);
  }
});

test("IP normalization preserves IPv6 and removes only unambiguous TCP ports", () => {
  for (const [input, expected] of [
    ["157.20.211.236:54185", "157.20.211.236"],
    ["203.0.113.8", "203.0.113.8"],
    ["[2001:db8::1]:443", "2001:db8::1"],
    ["2001:0DB8:0000::1", "2001:db8::1"],
    ["2001:db8::1234:5678", "2001:db8::1234:5678"],
    ["::1", "::1"],
    ["::ffff:203.0.113.8", "203.0.113.8"],
    ["[::ffff:cb00:7108]:65535", "203.0.113.8"],
  ]) assert.equal(normalizeClientIp(input), expected, input);
  for (const input of [undefined, "", "garbage:80", "999.1.1.1:80", "1.2.3.4:65536",
    "[::1]:65536", "[1.2.3.4]:80", "1.2.3.4:abc", "1.2.3.4, 5.6.7.8", "fe80::1%eth0"])
    assert.equal(normalizeClientIp(input), null, String(input));
});

test("database-backed IP keys group IPv6 subnets and mapped IPv4 equivalents", () => {
  assert.equal(clientIpKey({ ip: "[2001:db8:1234:5600::1]:1000" }),
    clientIpKey({ ip: "2001:db8:1234:56ff::2" }));
  assert.equal(clientIpKey({ ip: "203.0.113.8:1000" }),
    clientIpKey({ ip: "[::ffff:cb00:7108]:2000" }));
  assert.throws(() => clientIpKey({ ip: "invalid" }));
});

test("ARR port changes and forged leading XFF entries cannot reset rate limits", async (t) => {
  const errors = t.mock.method(console, "error", () => {});
  for (const [first, second] of [
    ["203.0.113.8:1000", "203.0.113.8:2000"],
    ["[2001:db8:1234:5600::1]:1000", "[2001:db8:1234:56ff::2]:2000"],
  ]) {
    const app = express();
    app.set("trust proxy", "loopback");
    app.use(captureClientIp, rateLimit({ windowMs: 60000, limit: 1 }));
    app.get("/", (req, res) => res.json({ ip: req.ip }));
    const request = await serve(t, app);
    assert.equal((await request({ "X-Forwarded-For": `198.51.100.1, ${first}` })).status, 200);
    assert.equal((await request({ "X-Forwarded-For": `198.51.100.2, ${second}` })).status, 429);
    assert.equal((await request({ "X-Forwarded-For": "invalid:1000" })).status, 400);
  }
  assert.equal(errors.mock.callCount(), 0);
});

test("API status GETs never execute GraphQL and only the exact GraphQL path accepts POST", async (t) => {
  const { createApp } = await import("../src/app.js");
  const { sequelize } = await import("../src/config/database.js");
  const { Limit } = await import("../src/models/index.js");
  const origin = process.env.FRONTEND_URL;
  const transaction = t.mock.method(sequelize, "transaction", async (_, run) => run({}));
  t.mock.method(Limit, "findByPk", async () => ({ count: 0, expiresAt: new Date(Date.now() + 60000), save: async () => {} }));
  const query = t.mock.method(sequelize, "query", async () => { throw new Error("Unexpected SQL query"); });
  const { httpServer, io, apollo } = await createApp();
  await new Promise(resolve => httpServer.listen(0, "127.0.0.1", resolve));
  t.after(async () => {
    await new Promise(resolve => io.close(resolve));
    await apollo.stop();
  });
  const base = `http://127.0.0.1:${httpServer.address().port}`;
  for (const path of ["/", "/health", "/api/health", "/graphql?query=mutation%20%7B%20logout%20%7B%20success%20%7D%20%7D"]) {
    const response = await fetch(base + path);
    assert.equal(response.status, 200, path);
    assert.match(response.headers.get("Content-Type"), /application\/json/);
  }
  assert.equal(transaction.mock.callCount(), 0);
  assert.equal(query.mock.callCount(), 0);
  const info = await (await fetch(base + "/graphql")).json();
  assert.deepEqual(info, { success: true, name: "MarryNest GraphQL API", status: "Running", message: "GraphQL endpoint is available.", endpoint: "/graphql", supportedMethod: "POST" });
  for (const path of ["/unknown", "/api/unknown", "/graphql/api/health"]) {
    for (const method of ["GET", "POST"]) assert.equal((await fetch(base + path, { method })).status, 404, `${method} ${path}`);
  }
  const preflight = await fetch(base + "/graphql", { method: "OPTIONS", headers: {
    Origin: origin, "Access-Control-Request-Method": "POST", "Access-Control-Request-Headers": "content-type,apollo-require-preflight",
  } });
  assert.equal(preflight.status, 204);
  assert.equal(preflight.headers.get("Access-Control-Allow-Origin"), origin);
  assert.equal((await fetch(base + "/graphql", { headers: { Origin: "https://untrusted.invalid" } })).status, 403);
  const post = await fetch(base + "/graphql", { method: "POST", headers: {
    Origin: origin, "Content-Type": "application/json", "Apollo-Require-Preflight": "true",
  }, body: JSON.stringify({ query: "query { __typename me { id } }" }) });
  assert.equal(post.status, 200);
  assert.deepEqual(await post.json(), { data: { __typename: "Query", me: null } });
  assert.equal(transaction.mock.callCount(), 1);
  const put = await fetch(base + "/graphql", { method: "PUT" });
  assert.equal(put.status, 405);
  assert.equal(put.headers.get("Allow"), "GET, HEAD, POST, OPTIONS");
});
