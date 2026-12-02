import customerRoutes from "./modules/customers/workspace.routes.js";
import reviewRoutes from './modules/reviews/reviews.routes.js';
import mediaRoutes from './modules/media/media.routes.js';
import cmsRoutes from './modules/cms/cms.routes.js';
import { sitemap } from './modules/cms/sitemap.js';
import marketplaceRoutes from "./modules/customers/marketplace.routes.js";
import { webhook } from "./modules/customers/workspace.payments.js";
import express from "express";
import cors from "cors";
import helmet from "helmet";
import cookieParser from "cookie-parser";
import { rateLimit } from "express-rate-limit";
import { captureClientIp, clientIpKey } from "./middleware/client-ip.middleware.js";
import { ApolloServer } from "@apollo/server";
import { expressMiddleware } from "@as-integrations/express5";
import { ApolloServerPluginDrainHttpServer } from "@apollo/server/plugin/drainHttpServer";
import { createServer } from "node:http";
import { typeDefs, resolvers } from "./graphql/index.js";
import { authenticate } from "./modules/auth/token.service.js";
import { production } from "./config/environment.js";
import { trustProxy, allowedOrigins, isAllowedOrigin, corsOptions } from "./config/environment.js";
import { limit } from "./modules/auth/security.service.js";
import { securityValidation } from "./graphql/security.validation.js";
import adminRoutes from "./modules/admin/admin.routes.js";
import vendorRoutes from "./modules/vendors/workspace.routes.js";
import communicationRoutes from "./modules/messaging/communication.routes.js";
import { attachCommunicationServer } from "./modules/messaging/socket-server.js";
export async function createApp() {
  const app = express(),
    httpServer = createServer(app);
  app.disable("x-powered-by");
  app.set("trust proxy", trustProxy());
  allowedOrigins();
  app.use(captureClientIp);
  app.use(
    helmet(),
    cors(corsOptions),
    cookieParser(),
  );
  app.get("/", (_, res) => res.set("Cache-Control", "no-store").json({
    success: true,
    name: "MarryNest API",
    status: "Running",
    message: "Welcome to the MarryNest API.",
    graphql: "/graphql",
    health: "/health",
  }));
  app.get("/api/health", (_, res) =>
    res.json({ success: true, message: "Wedding marketplace API" }),
  );
  app.get("/health", (_, res) => res.set("Cache-Control", "no-store").json({ status: "ok" }));
  // Informational only: query strings never reach Apollo through GET.
  app.get("/graphql", (_, res) => res.set("Cache-Control", "no-store").json({
    success: true,
    name: "MarryNest GraphQL API",
    status: "Running",
    message: "GraphQL endpoint is available.",
    endpoint: "/graphql",
    supportedMethod: "POST",
  }));
  app.use('/api', cmsRoutes);
  app.get('/sitemap.xml', sitemap);
  app.use('/api', mediaRoutes);
  app.use('/api', reviewRoutes);
  app.use("/api/admin", adminRoutes);
  app.use("/api/vendor", vendorRoutes);
  app.post(
    "/api/payments/razorpay/webhook",
    express.raw({ type: "application/json", limit: "1mb" }),
    webhook,
  );
  app.use("/api/customer", customerRoutes);
  app.use("/api/marketplace", marketplaceRoutes);
  app.use("/api/communication", communicationRoutes);
  const io = attachCommunicationServer(httpServer);
  const apollo = new ApolloServer({
    typeDefs,
    resolvers,
    csrfPrevention: true,
    allowBatchedHttpRequests: false,
    introspection: !production,
    includeStacktraceInErrorResponses: false,
    plugins: [ApolloServerPluginDrainHttpServer({ httpServer })],
    validationRules: [securityValidation],
    formatError: (formatted, error) => {
      if (error.originalError?.name === "ZodError")
        return {
          message:
            "Please check your entries. Passwords need 8–72 characters, uppercase, lowercase, a number and a special character.",
          extensions: { code: "BAD_USER_INPUT" },
        };
      if (error.originalError?.name === "SequelizeUniqueConstraintError")
        return {
          message: "These details are already registered.",
          extensions: { code: "BAD_USER_INPUT" },
        };
      if (formatted.extensions?.code === "INTERNAL_SERVER_ERROR")
        return {
          message: "Unable to complete the request. Please try again.",
          extensions: { code: "INTERNAL_SERVER_ERROR" },
        };
      return formatted;
    },
  });
  await apollo.start();
  app.all(
    "/graphql",
    rateLimit({
      windowMs: 60000,
      limit: 120,
      standardHeaders: "draft-8",
      legacyHeaders: false,
    }),
    express.json({ limit: "8mb" }),
    async (req, res, next) => {
      if (
        req.headers.origin &&
        !isAllowedOrigin(req.headers.origin)
      )
        return res
          .status(403)
          .json({ errors: [{ message: "Origin not allowed." }] });
      if (req.method !== "POST")
        return res
          .status(405).set("Allow", "GET, HEAD, POST, OPTIONS")
          .json({ errors: [{ message: "Use POST for GraphQL." }] });
      try {
        await limit(`graphql:${clientIpKey(req)}`, 300, 60);
        next();
      } catch (error) {
        if (error.extensions?.code !== "RATE_LIMITED") return next(error);
        res.status(429).json({
          errors: [{ message: "Too many requests. Please try later." }],
        });
      }
    },
    expressMiddleware(apollo, {
      context: async ({ req, res }) => ({
        req,
        res,
        auth: await authenticate(req),
      }),
    }),
  );
  app.use((req, res) => res.status(404).json({ message: "Route not found" }));
  app.use((err, req, res, next) => {
    if (res.headersSent) return next(err);
    res.status(err.status || 500).json({
      message:
        err.type === "entity.too.large"
          ? "File too large."
          : "Unable to process request.",
    });
  });
  return { app, httpServer, apollo, io };
}
