import { up as orderReviewsUp } from "../migrations/038-order-reviews.js";
import { up as mobilePushUp } from "../migrations/039-mobile-push.js";
import { up as reviewAutoPublishUp } from "../migrations/037-review-auto-publish.js";
import { up as sellBookUp } from "../migrations/030-sell-book.js";
import { up as orderManagementUp } from "../migrations/033-order-management.js";
import { up as outForDeliveryUp } from "../migrations/034-order-out-for-delivery.js";
import { up as transactionalEmailUp } from "../migrations/035-transactional-email.js";
import { up as invoiceUp } from "../migrations/036-order-invoices.js";
import { up as adminLocationsUp } from "../migrations/031-admin-locations.js";
import { up as bookingNumbersUp } from "../migrations/032-booking-numbers.js";
import { up as vendorAccessUp } from "../migrations/029-vendor-access.js";
import { up as onboardingUp } from "../migrations/028-vendor-onboarding.js";
import { up as categoryImagesUp } from "../migrations/027-category-images.js";
import { up as communicationUp } from "../migrations/023-communication.js";
import { up as reviewsUp } from '../migrations/024-reviews.js';
import { up as mediaUp } from '../migrations/025-media.js';
import { up as contentUp } from '../migrations/026-content-support.js';
import { up as bookingLocationsUp } from "../migrations/022-booking-location-changes.js";
import { up as wishlistLocationsUp } from "../migrations/021-wishlist-locations.js";
import { up as paymentIntegrityUp } from "../migrations/019-payment-integrity.js";
import { up as financialControlsUp } from "../migrations/020-financial-controls.js";
import { up as quotationHardeningUp } from "../migrations/018-quotation-history-hardening.js";
import { up as quotationsUp } from "../migrations/017-quotation-lifecycle.js";
import { up as customerWebsiteUp } from "../migrations/016-customer-website.js";
import { up as lifecycleUp } from "../migrations/015-booking-lifecycle.js";
import { up as operationsUp } from "../migrations/014-admin-operations.js";
import { up as adminBookingsUp } from "../migrations/013-admin-bookings.js";
import { up as adminServicesUp } from "../migrations/012-admin-services.js";
import { up as serviceApprovalUp } from "../migrations/011-service-approval.js";
import { up as serviceManagementUp } from "../migrations/010-service-management.js";
import { up as customerWorkspaceUp } from "../migrations/009-customer-workspace.js";
import { up as workspaceUp } from "../migrations/008-vendor-workspace.js";
import { up as verificationUp } from "../migrations/007-vendor-verification.js";
import { up as profileUp } from "../migrations/005-profile-photo.js";
import { up as customerDetailsUp } from "../migrations/006-customer-details.js";
import { up as contactUp } from "../migrations/003-contact-messages.js";
import { up as adminUp } from "../migrations/004-admin-workspace.js";
import { sequelize } from "../src/config/database.js";
import { up as newsletterUp } from "../migrations/002-newsletter.js";
import { up } from "../migrations/001-auth.js";
try {
  await sequelize.authenticate();
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @result int; EXEC @result=sp_getapplock @Resource='MarryNestAuthMigration', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=10000; IF @result < 0 THROW 51000, 'Migration lock unavailable', 1;",
      { transaction },
    );
    await sequelize.query(
      "IF OBJECT_ID('dbo.AuthMigrations') IS NULL CREATE TABLE dbo.AuthMigrations (Name varchar(100) PRIMARY KEY, AppliedAt datetime2 NOT NULL DEFAULT SYSUTCDATETIME())",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='001-auth'",
      { transaction },
    );
    if (!rows.length) {
      await up(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES ('001-auth')",
        { transaction },
      );
    }
    const [newsletterRows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='002-newsletter'",
      { transaction },
    );
    if (!newsletterRows.length) {
      await newsletterUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES ('002-newsletter')",
        { transaction },
      );
    }
    const [contactRows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='003-contact-messages'",
      { transaction },
    );
    if (!contactRows.length) {
      await contactUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES ('003-contact-messages')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @result int; EXEC @result=sp_getapplock @Resource='MarryNestAdminMigration', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=10000; IF @result < 0 THROW 51000, 'Migration lock unavailable', 1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='004-admin-workspace'",
      { transaction },
    );
    if (!rows.length) {
      await adminUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES ('004-admin-workspace')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @result int; EXEC @result=sp_getapplock @Resource='MarryNestAuthMigration', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=10000; IF @result < 0 THROW 51000, 'Migration lock unavailable', 1;",
      { transaction },
    );
    await profileUp(sequelize.getQueryInterface(), transaction);
    await sequelize.query(
      "IF NOT EXISTS (SELECT 1 FROM dbo.AuthMigrations WHERE Name='005-profile-photo') INSERT INTO dbo.AuthMigrations(Name) VALUES ('005-profile-photo')",
      { transaction },
    );
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @result int; EXEC @result=sp_getapplock @Resource='MarryNestAdminMigration', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=10000; IF @result < 0 THROW 51000, 'Migration lock unavailable', 1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='006-customer-details'",
      { transaction },
    );
    if (!rows.length) {
      await customerDetailsUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES ('006-customer-details')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @result int; EXEC @result=sp_getapplock @Resource='MarryNestAdminMigration', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=10000; IF @result < 0 THROW 51000, 'Migration lock unavailable', 1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='007-vendor-verification'",
      { transaction },
    );
    if (!rows.length) {
      await verificationUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES ('007-vendor-verification')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @result int; EXEC @result=sp_getapplock @Resource='MarryNestAdminMigration', @LockMode='Exclusive', @LockOwner='Transaction', @LockTimeout=10000; IF @result < 0 THROW 51000, 'Migration lock unavailable', 1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='008-vendor-workspace'",
      { transaction },
    );
    if (!rows.length) {
      await workspaceUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES ('008-vendor-workspace')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='009-customer-workspace'",
      { transaction },
    );
    if (!rows.length) {
      await customerWorkspaceUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('009-customer-workspace')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='010-service-management'",
      { transaction },
    );
    if (!rows.length) {
      await serviceManagementUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('010-service-management')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='011-service-approval'",
      { transaction },
    );
    if (!rows.length) {
      await serviceApprovalUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('011-service-approval')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='012-admin-services'",
      { transaction },
    );
    if (!rows.length) {
      await adminServicesUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('012-admin-services')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='013-admin-bookings'",
      { transaction },
    );
    if (!rows.length) {
      await adminBookingsUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('013-admin-bookings')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='014-admin-operations'",
      { transaction },
    );
    if (!rows.length) {
      await operationsUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('014-admin-operations')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='015-booking-lifecycle'",
      { transaction },
    );
    if (!rows.length) {
      await lifecycleUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('015-booking-lifecycle')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='016-customer-website'",
      { transaction },
    );
    if (!rows.length) {
      await customerWebsiteUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('016-customer-website')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='017-quotation-lifecycle'",
      { transaction },
    );
    if (!rows.length) {
      await quotationsUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('017-quotation-lifecycle')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='018-quotation-history-hardening'",
      { transaction },
    );
    if (!rows.length) {
      await quotationHardeningUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('018-quotation-history-hardening')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='019-payment-integrity'",
      { transaction },
    );
    if (!rows.length) {
      await paymentIntegrityUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('019-payment-integrity')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='020-financial-controls'",
      { transaction },
    );
    if (!rows.length) {
      await financialControlsUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('020-financial-controls')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='021-wishlist-locations'",
      { transaction },
    );
    if (!rows.length) {
      await wishlistLocationsUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('021-wishlist-locations')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async (transaction) => {
    await sequelize.query(
      "DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",
      { transaction },
    );
    const [rows] = await sequelize.query(
      "SELECT Name FROM dbo.AuthMigrations WHERE Name='022-booking-location-changes'",
      { transaction },
    );
    if (!rows.length) {
      await bookingLocationsUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query(
        "INSERT INTO dbo.AuthMigrations(Name) VALUES('022-booking-location-changes')",
        { transaction },
      );
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", {transaction});
    const [rows]=await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='023-communication'",{transaction});
    if(!rows.length) {
      await communicationUp(sequelize.getQueryInterface(),transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('023-communication')",{transaction});
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",{transaction});
    const [rows]=await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='024-reviews'",{transaction});
    if(!rows.length) {
      await reviewsUp(sequelize.getQueryInterface(),transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('024-reviews')",{transaction});
    }
  });
  await sequelize.transaction(async transaction=>{
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",{transaction});
    const [rows]=await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='025-media'",{transaction});
    if(!rows.length){await mediaUp(sequelize.getQueryInterface(),transaction);await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('025-media')",{transaction});}
  });
  await sequelize.transaction(async transaction=>{
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;",{transaction});
    const [rows]=await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='026-content-support'",{transaction});
    if(!rows.length){await contentUp(sequelize.getQueryInterface(),transaction);await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('026-content-support')",{transaction});}
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", {transaction});
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='027-category-images'", {transaction});
    if (!rows.length) {
      await categoryImagesUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('027-category-images')", {transaction});
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    await onboardingUp(sequelize.getQueryInterface(), transaction);
    await sequelize.query("IF NOT EXISTS(SELECT 1 FROM dbo.AuthMigrations WHERE Name='028-vendor-onboarding') INSERT dbo.AuthMigrations(Name) VALUES('028-vendor-onboarding')", { transaction });
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='029-vendor-access'", { transaction });
    if (!rows.length) {
      await vendorAccessUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('029-vendor-access')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='030-sell-book'", { transaction });
    if (!rows.length) {
      await sellBookUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('030-sell-book')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='031-admin-locations'", { transaction });
    if (!rows.length) {
      await adminLocationsUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('031-admin-locations')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='032-booking-numbers'", { transaction });
    if (!rows.length) {
      await bookingNumbersUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('032-booking-numbers')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='033-order-management'", { transaction });
    if (!rows.length) {
      await orderManagementUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('033-order-management')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='034-order-out-for-delivery'", { transaction });
    if (!rows.length) {
      await outForDeliveryUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('034-order-out-for-delivery')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='035-transactional-email'", { transaction });
    if (!rows.length) {
      await transactionalEmailUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('035-transactional-email')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='036-order-invoices'", { transaction });
    if (!rows.length) {
      await invoiceUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('036-order-invoices')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='037-review-auto-publish'", { transaction });
    if (!rows.length) {
      await reviewAutoPublishUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('037-review-auto-publish')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='038-order-reviews'", { transaction });
    if (!rows.length) {
      await orderReviewsUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('038-order-reviews')", { transaction });
    }
  });
  await sequelize.transaction(async transaction => {
    await sequelize.query("DECLARE @r int; EXEC @r=sp_getapplock @Resource='MarryNestAdminMigration',@LockMode='Exclusive',@LockOwner='Transaction',@LockTimeout=10000; IF @r<0 THROW 51000,'Migration lock unavailable',1;", { transaction });
    const [rows] = await sequelize.query("SELECT Name FROM dbo.AuthMigrations WHERE Name='039-mobile-push'", { transaction });
    if (!rows.length) {
      await mobilePushUp(sequelize.getQueryInterface(), transaction);
      await sequelize.query("INSERT dbo.AuthMigrations(Name) VALUES('039-mobile-push')", { transaction });
    }
  });
  console.log("Database migrations are current.");
} catch (error) {
  console.error("Migration failed; transaction rolled back.", error.message);
  process.exitCode = 1;
} finally {
  await sequelize.close();
}
