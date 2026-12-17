import { startBookingJobs } from "./modules/admin/booking-jobs.js";
import { startMediaJobs } from "./modules/media/media.jobs.js";
import { startSupportJobs } from './modules/cms/support.jobs.js';
import { startEmailJobs } from "./modules/notifications/email.jobs.js";
import { startPushJobs } from "./modules/notifications/push.service.js";
import { validateEnvironment } from "./config/environment.js";
import { sequelize } from "./config/database.js";
import { createApp } from "./app.js";
import { listenOptions } from "./config/environment.js";
let runtime;
try {
  validateEnvironment();
  try {
    await sequelize.authenticate();
    console.log("Database connected successfully.");
  } catch (error) {
    console.error("Database connection failed:", error.message);
    throw error;
  }
  const [migrations] = await sequelize.query(
    "SELECT Name FROM dbo.AuthMigrations WHERE Name='001-auth'",
  );
  if (!migrations.length)
    throw new Error("Run npm run db:migrate before starting the API.");
  const [profileColumns] = await sequelize.query(
    "SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA='dbo' AND TABLE_NAME='Users' AND COLUMN_NAME='ProfilePhotoUrl'",
  );
  if (!profileColumns.length)
    throw new Error(
      "Profile photo migration is missing. Run npm run db:migrate before starting the API.",
    );
  const [verificationMigration] = await sequelize.query(
    "SELECT Name FROM dbo.AuthMigrations WHERE Name='007-vendor-verification'",
  );
  if (!verificationMigration.length)
    throw new Error(
      "Vendor verification migration is missing. Run npm run db:migrate before starting the API.",
    );
  const [workspaceMigration] = await sequelize.query(
    "SELECT Name FROM dbo.AuthMigrations WHERE Name='008-vendor-workspace'",
  );
  if (!workspaceMigration.length)
    throw new Error(
      "Vendor workspace migration is missing. Run npm run db:migrate before starting the API.",
    );
  const [customerMigration] = await sequelize.query(
    "SELECT Name FROM dbo.AuthMigrations WHERE Name='009-customer-workspace'",
  );
  if (!customerMigration.length)
    throw new Error(
      "Customer workspace migration missing. Run npm run db:migrate.",
    );
  const [bookingMigration] = await sequelize.query(
    "SELECT Name FROM dbo.AuthMigrations WHERE Name='013-admin-bookings'",
  );
  if (!bookingMigration.length)
    throw new Error(
      "Admin bookings migration is missing. Run npm run db:migrate before starting the API.",
    );
  const [paymentMigration] = await sequelize.query(
    "SELECT Name FROM dbo.AuthMigrations WHERE Name='020-financial-controls'",
  );
  if (!paymentMigration.length)
    throw new Error(
      "Payment integrity migration is missing. Run npm run db:migrate before starting the API.",
    );
  const [communicationMigration] = await sequelize.query(
    "SELECT Name FROM dbo.AuthMigrations WHERE Name='023-communication'",
  );
  if (!communicationMigration.length)
    throw new Error("Communication migration missing. Run npm run db:migrate.");
  const [mediaMigration] = await sequelize.query(
    "SELECT Name FROM dbo.AuthMigrations WHERE Name='025-media'",
  );
  if (!mediaMigration.length)
    throw new Error("Media migration missing. Run npm run db:migrate.");
  const [contentMigration]=await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='026-content-support'");
  if(!contentMigration.length)throw new Error('Content/support migration missing. Run npm run db:migrate.');
  const { httpServer, apollo, io } = runtime = await createApp();
  await new Promise((resolve, reject) => {
    httpServer.once("error", reject);
    httpServer.listen(listenOptions(), () => {
      httpServer.removeListener("error", reject);
      resolve();
    });
  });
  console.log("Wedding marketplace API started.");
  const stopJobs =
    process.env.BOOKING_JOBS_ENABLED === "false"
      ? async () => {}
      : startBookingJobs();
  const stop = async () => {
    await stopJobs();
    await stopMedia();
    await stopSupport();
    await stopEmail();
    await stopPush();
    await new Promise((resolve) => io.close(resolve));
    await apollo.stop();
    await sequelize.close();
  };
  const stopMedia =
    process.env.MEDIA_CLEANUP_ENABLED === "false"
      ? async () => {}
      : startMediaJobs();
  const stopSupport=process.env.SUPPORT_MAIL_JOBS_ENABLED==='false'?async()=>{}:startSupportJobs();
  const stopEmail = process.env.EMAIL_JOBS_ENABLED === "false" ? async () => {} : startEmailJobs();
  const stopPush = process.env.PUSH_ENABLED === "true" ? startPushJobs() : async () => {};
  process.once("SIGTERM", stop);
  process.once("SIGINT", stop);
} catch (error) {
  console.error("Startup failed:", error.message);
  if (runtime) {
    await new Promise(resolve => runtime.io.close(resolve));
    await runtime.apollo.stop();
  }
  await sequelize.close();
  process.exitCode = 1;
}
