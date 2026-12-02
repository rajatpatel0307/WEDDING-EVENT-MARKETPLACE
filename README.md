# MarryNest Wedding Marketplace

React + Tailwind + Apollo Client frontend and Express + Apollo GraphQL + Sequelize/MSSQL backend.

## IIS API and image deployment

The API exposes informational GET responses at `/`, `/health`, `/api/health` and `/graphql`. The GraphQL GET response reports endpoint availability only; it does not execute operations or assert database health. GraphQL operations still require POST to exactly `/graphql`. Nested paths such as `/graphql/api/health` return 404.

Merge these public settings into the production backend's existing `.env`, keeping all existing credentials and job settings. Do not duplicate keys. The local development `.env` remains separate.

```dotenv
PORT=8000
NODE_ENV=production
HOST=127.0.0.1
TRUST_PROXY=loopback
FRONTEND_URL=https://event.myedupulse.com
PUBLIC_API_URL=https://eventapi.myedupulse.com
PUBLIC_SITE_URL=https://event.myedupulse.com
```

Frontend development uses `VITE_GRAPHQL_URL=http://localhost:8000/graphql`. Production uses `VITE_PRODUCTION_GRAPHQL_URL=https://eventapi.myedupulse.com/graphql` in the existing frontend environment, or a shell variable at build time. All `VITE_*` settings are public; never put credentials in them. Build with `npm --prefix frontend run build`, publish the entire `frontend/dist` directory, and restart the existing Node service after publishing the reviewed backend changes. No migration is needed for these fixes.

Legacy managed image URLs are normalized when read, so old `http://localhost:5000/api/media/...` records use the configured API origin without a database rewrite. Public image clients apply the same normalization, and failed category photos use the existing bundled category image, then the existing PNG logo. Private media still requires the existing authorization checks; metadata retains Helmet's default resource policy and image content retains the same-site policy.

On 1 December 2026, strict HTTPS checks passed for both domains and the public API image route returned 200 `image/webp`. The deployed frontend returned 404 for bundled category WebP files while PNG assets returned 200. Check the frontend IIS logs: substatus 404.3 indicates a missing MIME mapping; substatus 404.0 requires checking the site's physical path and deployed files. In IIS Manager, verify Static Content is installed, add `.webp` → `image/webp` under MIME Types only if missing, and confirm `dist/assets` and `dist/images` were copied. Do not regenerate the working certificates to fix a static-file error. See [Microsoft's 404 guidance](https://learn.microsoft.com/en-us/troubleshoot/developer/webapps/iis/site-behavior-performance/troubleshoot-404-file-not-found-error) and [MIME mappings](https://learn.microsoft.com/en-us/iis/configuration/system.webServer/staticContent/mimeMap).

The frontend now includes folder-scoped IIS configuration in `frontend/public/assets/web.config` and `frontend/public/images/web.config`. Vite copies these to `dist/assets/web.config` and `dist/images/web.config`; each removes any inherited `.webp` mapping before adding `image/webp`, avoiding duplicate MIME entries. Deploy the complete `frontend/dist` contents to the frontend site's physical root, including both configuration files and all image assets. Preserve the server's existing root `web.config` and its routing rules. These files fix missing WebP MIME support; missing deployed images must also be copied. The About image fallback now clears failed responsive `srcset` candidates and tries the bundled wedding photo before the logo.

In the API server's existing IIS configuration, ensure ARR forwards `/`, `/graphql`, `/health`, `/api/*`, `/socket.io/*` and `/sitemap.xml` to `http://127.0.0.1:8000`, preserving query strings, methods, request bodies, Authorization and cookies. Keep the frontend SPA rule after real static-file checks. HTTP on both production hostnames returned 404 during verification: add hostname-specific port 80 bindings and HTTPS redirect rules in the existing configuration; preserve certificate-renewal challenge routing. Use the fixed destination hostname and avoid duplicate redirects or trusting a client-supplied forwarded protocol. Keep port 8000 bound to loopback and private source/config files inaccessible.

PowerShell verification on the API server:

```powershell
curl.exe -i http://127.0.0.1:8000/
curl.exe -i http://127.0.0.1:8000/health
curl.exe -i http://127.0.0.1:8000/api/health
curl.exe -i https://eventapi.myedupulse.com/graphql
$body = @{ query = 'query { __typename me { id } popularServices { id name image } }' } | ConvertTo-Json -Compress
Invoke-RestMethod -Method Post -Uri 'https://eventapi.myedupulse.com/graphql' -ContentType 'application/json' -Headers @{ Origin = 'https://event.myedupulse.com'; 'Apollo-Require-Preflight' = 'true' } -Body $body
curl.exe -i -X OPTIONS https://eventapi.myedupulse.com/graphql -H 'Origin: https://event.myedupulse.com' -H 'Access-Control-Request-Method: POST' -H 'Access-Control-Request-Headers: content-type,apollo-require-preflight'
curl.exe -i https://eventapi.myedupulse.com/graphql/api/health
curl.exe -I https://event.myedupulse.com/assets/venue-DpRPwuxK.webp
curl.exe -I http://event.myedupulse.com
```

The nested GraphQL path should return 404. The image must return 200 with `Content-Type: image/webp`; HTTP should redirect to HTTPS after the IIS change. Recheck the public endpoints after deploying, as local verification does not replace through-IIS acceptance tests. If normal Chrome alone still shows an old warning, first inspect DevTools for mixed requests and stale asset errors, hard-reload with cache disabled, clear this site's cached data/old certificate decisions as appropriate, and compare a clean profile without extensions. Do not bypass certificate verification or disable browser security.

Equivalent CMD checks:

```bat
curl.exe -i https://eventapi.myedupulse.com/graphql
curl.exe -i https://eventapi.myedupulse.com/health
curl.exe -i -X POST https://eventapi.myedupulse.com/graphql -H "Content-Type: application/json" -H "Origin: https://event.myedupulse.com" -H "Apollo-Require-Preflight: true" --data "{\"query\":\"query { __typename me { id } }\"}"
curl.exe -i -X OPTIONS https://eventapi.myedupulse.com/graphql -H "Origin: https://event.myedupulse.com" -H "Access-Control-Request-Method: POST"
curl.exe -i https://eventapi.myedupulse.com/graphql/api/health
curl.exe -I https://event.myedupulse.com/assets/venue-DpRPwuxK.webp
```

The complete corrected backend entry implementation is [backend/src/app.js](backend/src/app.js); the server entry point remains [backend/src/server.js](backend/src/server.js). The significant before/after changes are:

```diff
- app.use("/graphql", ...)
+ app.get("/graphql", informationalStatusHandler)
+ app.all("/graphql", ...)

- return rows
+ return normalizeMediaUrls(rows)

- src={category.image || bundledCategoryImage}
+ src={safeImage(category.image) || bundledCategoryImage}
+ onError={event => imageFallback(event, bundledCategoryImage)}
```

Existing files edited for the December status/image fixes:

| Files | Change |
| --- | --- |
| `backend/src/app.js` | Welcome/status routes and exact GraphQL method routing. |
| `backend/src/config/environment.js` | Managed media URL normalization; remove obsolete hop-count configuration. |
| `backend/src/modules/admin/admin.repository.js`, `backend/src/modules/public/public.service.js` | Normalize returned REST/GraphQL image links without modifying stored rows. |
| `backend/.env.example` | Production configuration guidance and consistent development port. |
| `backend/tests/client-ip.test.js`, `backend/tests/category-images.test.js` | Exact endpoint, GET non-execution, CORS and URL regression coverage. |
| `frontend/src/services/public.js`, `frontend/src/modules/media/api.js` | Safe current-origin media URLs, HTTPS Cloudinary links and bounded fallback handling. |
| `frontend/src/components/home/ServiceCategories.jsx`, `frontend/src/modules/public/pages/CategoriesPage.jsx` | Category image validation and existing-asset fallback. |
| `frontend/src/components/common/MarketplaceCard.jsx`, `frontend/src/components/common/PackageCard.jsx`, `frontend/src/modules/public/pages/AboutPage.jsx` | Vendor/venue/package/CMS image error handling. |
| `frontend/tests/public-images.test.js`, `frontend/tests/fixtures/home-protected.json` | Image safety/error tests and updated hashes for the reviewed image-only changes. Layout, styling and image assets are preserved. |
| `README.md` | Deployment notes, code locations, commands and verification results. |

Verification on 1 December 2026: 498 backend tests and 128 frontend tests passed; production build and lint completed successfully, with existing unrelated warnings. Twenty-one live checks passed on a temporary API with production settings and a real SQL connection, including status routes, POST, preflight, forbidden origins, 404s, 17 categories, vendors/venues/packages and valid HTTPS media. Separate development-mode checks passed for GraphQL/CORS, SQL-backed image delivery and all 17 bundled category images served as `image/webp`. All 17 original category assets also decoded successfully and were present in the build. Existing authentication, role, media privacy, financial, booking and webhook tests passed; authenticated production login/registration and full browser workflows were not performed without test credentials.

The image fix adds the two folder-scoped IIS configuration files described above; no dependency upgrade, schema migration or credential change is required. The working production service was not restarted. Publish the reviewed changes and complete the existing server deployment checks, then rerun through-IIS and browser acceptance checks. Existing rate-limit thresholds, IP normalization/IPv6 subnet keys, CORS allowlists, Apollo CSRF/complexity/introspection restrictions, cookie authentication and raw Razorpay webhook processing remain in place.

## Manual deployment of the image fix (1 December 2026)

Target: Windows Server IIS 10, frontend site ID **9**, API site ID **12**, public IP `157.20.211.236`. The frontend physical root is expected to be `C:\inetpub\wwwroot\EventERP`; the backend is `C:\inetpub\wwwroot\EventERP\API`, running `src/server.js` on loopback port 8000. Confirm the frontend physical path in IIS before copying.

### 1. Exact modified and added files

This follow-up image fix changes these seven files:

```text
README.md
frontend/public/assets/web.config                     (new)
frontend/public/images/web.config                     (new)
frontend/src/services/public.js
frontend/src/modules/public/pages/AboutPage.jsx
frontend/tests/public-images.test.js
frontend/tests/fixtures/home-protected.json
```

The existing workspace also contains the following changes from the earlier API/image work. They were retained and included in local checks; they are not additional backend changes made by this follow-up:

```text
backend/.env.example
backend/src/app.js
backend/src/config/environment.js
backend/src/graphql/layout.resolvers.js
backend/src/middleware/client-ip.middleware.js
backend/src/modules/admin/admin.repository.js
backend/src/modules/admin/admin.routes.js
backend/src/modules/auth/auth.service.js
backend/src/modules/cms/cms.routes.js
backend/src/modules/cms/support.service.js
backend/src/modules/customers/workspace.routes.js
backend/src/modules/media/media.routes.js
backend/src/modules/media/media.service.js
backend/src/modules/media/profile.service.js
backend/src/modules/messaging/communication.routes.js
backend/src/modules/messaging/socket-server.js
backend/src/modules/public/public.service.js
backend/src/modules/reviews/reviews.routes.js
backend/src/modules/vendors/documents.service.js
backend/src/modules/vendors/workspace.routes.js
backend/src/server.js
backend/tests/category-images.test.js
backend/tests/client-ip.test.js
frontend/src/components/common/MarketplaceCard.jsx
frontend/src/components/common/PackageCard.jsx
frontend/src/components/home/ServiceCategories.jsx
frontend/src/config/site.js
frontend/src/modules/admin/api.js
frontend/src/modules/communication/api.js
frontend/src/modules/content/api.js
frontend/src/modules/customer/services/workspace.api.js
frontend/src/modules/marketplace/api.js
frontend/src/modules/media/api.js
frontend/src/modules/public/pages/CategoriesPage.jsx
frontend/src/modules/reviews/api.js
frontend/src/modules/vendor/services/workspace.api.js
frontend/src/services/apollo.js
frontend/vite.config.js
```

The complete source change set is **45 files** (43 modified, 2 added). `frontend/dist` is generated, Git-ignored production output, not another source change. The Home Page fixture updates only the reviewed hashes, including the shared image handler; the page layout and original assets are preserved.

### 2. Files and folders to copy

Copy the **contents** of local `frontend/dist` to `C:\inetpub\wwwroot\EventERP`, not to an extra `dist` subdirectory:

```text
frontend/dist/index.html        -> C:\inetpub\wwwroot\EventERP\index.html
frontend/dist/robots.txt        -> C:\inetpub\wwwroot\EventERP\robots.txt
frontend/dist/assets/*          -> C:\inetpub\wwwroot\EventERP\assets\*
frontend/dist/images/*          -> C:\inetpub\wwwroot\EventERP\images\*
```

A ready-to-transfer archive is generated locally at `.tmp/deployment/MarryNest-frontend-IIS.zip`. Extract it into a staging directory; its root contains `index.html`, `robots.txt`, `assets` and `images`. It contains no backend, credentials or replacement root `web.config`. Merge into the live site's physical root using the sequence below.

Include every built JS/CSS file, all 17 category `.webp` files, all public images, and **both** `assets/web.config` and `images/web.config`. Copy assets/images before replacing `index.html`; retain old hashed assets until the deployment is accepted so open tabs can finish loading them.

To deploy the earlier backend fixes too, copy the changed `backend/src` files listed above into the same relative paths under `C:\inetpub\wwwroot\EventERP\API\src`. Alternatively, merge the matching release's entire `backend/src` tree without deleting server-only files. Do not copy the local `.env`, local `node_modules`, test files or `.env.example` over production runtime settings. Keep the existing `API` directory, root/API `web.config`, uploaded/private files and logs in place. Never use a mirror/delete copy against the shared frontend/API root.

### 3. Production environment settings

Edit existing keys in `C:\inetpub\wwwroot\EventERP\API\.env`; do not append duplicate keys or replace the file:

```dotenv
NODE_ENV=production
PORT=8000
HOST=127.0.0.1
TRUST_PROXY=loopback
FRONTEND_URL=https://event.myedupulse.com
PUBLIC_API_URL=https://eventapi.myedupulse.com
PUBLIC_SITE_URL=https://event.myedupulse.com
```

Keep the existing SQL Server 2022 `EventERP` connection/authentication settings, JWT/OTP secrets, SMTP, Cloudinary, payment keys and scheduled-job flags. Keep the working `CORS_ORIGINS` allowlist; the code always includes `FRONTEND_URL`. Do not replace it with a wildcard. `TRUST_PROXY=loopback` applies to ARR connecting locally on this server; if your existing configuration uses a verified explicit proxy IP/CIDR, retain that verified setting. No migration or database rewrite is required for this image fix.

Build-time frontend configuration (public values only):

```dotenv
VITE_GRAPHQL_URL=https://eventapi.myedupulse.com/graphql
VITE_PRODUCTION_GRAPHQL_URL=https://eventapi.myedupulse.com/graphql
```

Other `VITE_*_API_URL` overrides can be omitted; they derive from the API origin. If already set, make sure each points to its correct HTTPS `/api`, `/api/admin`, `/api/customer`, `/api/vendor`, `/api/marketplace` or `/api/communication` endpoint. Changing server environment variables after deployment does not change a previously built frontend.

### 4. Correct IIS web.config files

The following exact content is included in **each** of `dist/assets/web.config` and `dist/images/web.config`:

```xml
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <system.webServer>
    <staticContent>
      <remove fileExtension=".webp" />
      <mimeMap fileExtension=".webp" mimeType="image/webp" />
    </staticContent>
  </system.webServer>
</configuration>
```

These scoped files avoid replacing the existing root URL Rewrite/ARR configuration. The remove/add pair permits an existing inherited WebP mapping. IIS only serves file extensions allowed by its MIME configuration; see [Microsoft's MIME mapping reference](https://learn.microsoft.com/en-us/iis/configuration/system.webserver/staticcontent/mimemap).

If either target image folder already has a `web.config`, merge only this `.webp` remove/map pair into its existing `system.webServer/staticContent` section. Retain other settings. No replacement backend/root `web.config` is needed. If a root rewrite rule catches real static files, update that existing SPA rule to exclude physical files and directories rather than replacing unrelated rules.

### 5. Dependency installation

No dependencies or lockfiles changed for this fix; existing working installations can be reused. For a clean local checkout, run from the repository root:

```bat
npm --prefix backend ci
npm --prefix frontend ci
```

Only if rebuilding the backend installation on the server, run in `C:\inetpub\wwwroot\EventERP\API` using the matching release's `package.json` and `package-lock.json`:

```bat
npm ci --omit=dev
```

Do not copy Windows native dependencies from a different machine. The frontend IIS server only needs the built output, not frontend Node dependencies. Keep the currently working Node runtime for this image-only deployment.

### 6. Production build commands

The corrected build is already generated in `frontend/dist`. To reproduce it from the repository root in PowerShell:

```powershell
$env:VITE_GRAPHQL_URL = 'https://eventapi.myedupulse.com/graphql'
$env:VITE_PRODUCTION_GRAPHQL_URL = 'https://eventapi.myedupulse.com/graphql'
npm --prefix frontend run build
```

CMD equivalent:

```bat
set "VITE_GRAPHQL_URL=https://eventapi.myedupulse.com/graphql"
set "VITE_PRODUCTION_GRAPHQL_URL=https://eventapi.myedupulse.com/graphql"
npm --prefix frontend run build
```

Run tests locally with `npm --prefix frontend test` and `npm --prefix backend test`. The explicit build environment overrides local development `.env` values without editing credentials or development configuration.

### 7. Backend restart commands

Deploying only the frontend images/configuration does not require a backend restart. If you publish the backend source/environment changes, restart **the existing Node process manager**. Recycling IIS site 12 alone does not restart a separately managed Node process. Do not start a second process on port 8000.

If Node runs as a Windows service, identify the existing service in PowerShell (this lists names/states, not credentials):

```powershell
Get-CimInstance Win32_Service | Where-Object { $_.PathName -match 'EventERP|nssm|winsw|node.exe' } | Select-Object Name, State
Restart-Service -Name '<actual-existing-backend-service-name>'
```

CMD equivalent for the same existing service:

```bat
sc.exe stop "<actual-existing-backend-service-name>"
sc.exe query "<actual-existing-backend-service-name>"
```

After it reports `STOPPED`:

```bat
sc.exe start "<actual-existing-backend-service-name>"
```

If the existing manager is PM2 instead, use `pm2 list`, then `pm2 restart <actual-existing-process-name> --update-env`. If it is an interactive console process, stop that existing console with Ctrl+C and run:

```bat
cd /d C:\inetpub\wwwroot\EventERP\API
npm start
```

Use exactly the method already configured on your server. The service/process name was not supplied and is deliberately not guessed. Preserve its existing working directory, account, startup configuration and environment. No `iisreset` is required.

### 8. Manual deployment sequence

1. In IIS Manager, verify site ID 9 resolves to `C:\inetpub\wwwroot\EventERP` and site ID 12 retains its existing API proxy configuration. Verify the existing HTTPS hostname bindings and certificates; leave win-acme unchanged.
2. Back up existing frontend files, relevant backend source, environment and IIS configuration to a directory outside the public web root. Record the existing Node service/process name if deploying backend changes.
3. Transfer the corrected `frontend/dist` contents to a staging directory on the server. Check the two scoped configuration files and all `.webp` images arrived.
4. Copy the staged `assets` and `images` into the frontend root, merging the scoped configurations if they already exist. Copy `robots.txt` and finally `index.html`. Preserve the existing root `web.config` and `API` directory.
5. If deploying backend changes, copy the matching changed source files, merge only required public production environment values and restart the existing Node process using section 7. Do not run database migrations for this fix.
6. Run the checks below through both local Node and public IIS URLs. Inspect IIS logs under `C:\inetpub\logs\LogFiles\W3SVC9` for frontend failures and `W3SVC12` for API failures (or the custom paths configured on your server).
7. Open Home and `/about` in a clean browser session; hard-refresh. Confirm actual category photos and the About wedding photo appear, responsive image sizes load, and DevTools Network reports `200 image/webp`. Test an existing login/logout session and the authenticated area with your own test account.
8. If deployment fails, restore the backed-up frontend/configuration and any replaced backend files/environment; restart only the same Node process if it changed. Do not restore/delete the database for this image deployment.

### 9. CMD and PowerShell live verification

These are **manual post-deployment checks**, not results of the local build. Run internal loopback checks on the Windows Server:

```bat
curl.exe -i http://127.0.0.1:8000/health
curl.exe -i https://eventapi.myedupulse.com/health
curl.exe -i https://eventapi.myedupulse.com/graphql
curl.exe -I https://event.myedupulse.com/images/wedding-garden-640.webp
curl.exe -I https://event.myedupulse.com/images/wedding-garden-1024.webp
curl.exe -I https://event.myedupulse.com/assets/venue-DpRPwuxK.webp
curl.exe -I https://event.myedupulse.com/images/marrynest-logo-transparent.png
curl.exe -i -X OPTIONS https://eventapi.myedupulse.com/graphql -H "Origin: https://event.myedupulse.com" -H "Access-Control-Request-Method: POST" -H "Access-Control-Request-Headers: content-type,apollo-require-preflight"
curl.exe -i -X POST https://eventapi.myedupulse.com/graphql -H "Content-Type: application/json" -H "Origin: https://event.myedupulse.com" -H "Apollo-Require-Preflight: true" --data "{\"query\":\"query { popularServices { id name image } }\"}"
curl.exe -i https://eventapi.myedupulse.com/graphql/api/health
```

PowerShell equivalents, including every deployed category image:

```powershell
Invoke-RestMethod 'http://127.0.0.1:8000/health'
Invoke-RestMethod 'https://eventapi.myedupulse.com/health'
Invoke-RestMethod 'https://eventapi.myedupulse.com/graphql'
$imageUrls = @(
  'https://event.myedupulse.com/images/wedding-garden-640.webp',
  'https://event.myedupulse.com/images/wedding-garden-1024.webp'
)
$imageUrls += Get-ChildItem -LiteralPath 'C:\inetpub\wwwroot\EventERP\assets' -Filter *.webp | ForEach-Object { 'https://event.myedupulse.com/assets/' + $_.Name }
foreach ($imageUrl in $imageUrls) {
  $imageResponse = Invoke-WebRequest -UseBasicParsing -Method Head -Uri $imageUrl
  if ($imageResponse.StatusCode -ne 200 -or $imageResponse.Headers['Content-Type'] -notmatch '^image/webp') { throw "Image delivery failed: $imageUrl" }
  Write-Output "PASS $imageUrl"
}
$preflight = Invoke-WebRequest -UseBasicParsing -Method Options -Uri 'https://eventapi.myedupulse.com/graphql' -Headers @{
  Origin = 'https://event.myedupulse.com'
  'Access-Control-Request-Method' = 'POST'
  'Access-Control-Request-Headers' = 'content-type,apollo-require-preflight'
}
$preflight.StatusCode
$preflight.Headers['Access-Control-Allow-Origin']
$preflight.Headers['Access-Control-Allow-Credentials']
$queryBody = @{ query = 'query { popularServices { id name image } }' } | ConvertTo-Json -Compress
$catalogue = Invoke-RestMethod -Method Post -Uri 'https://eventapi.myedupulse.com/graphql' -ContentType 'application/json' -Headers @{
  Origin = 'https://event.myedupulse.com'
  'Apollo-Require-Preflight' = 'true'
} -Body $queryBody
if ($catalogue.errors) { throw ($catalogue.errors | ConvertTo-Json -Compress) }
$catalogue.data.popularServices | Select-Object id, name, image
```

Expected: health and informational GraphQL GET return `200` JSON; image HEADs return `200` with the correct MIME type; OPTIONS returns `204` with `Access-Control-Allow-Origin: https://event.myedupulse.com` and credentials allowed; GraphQL POST returns data without errors. Nested `/graphql/api/health` must remain `404`. Managed media URLs should use `https://eventapi.myedupulse.com/api/media/...`; request one actual returned URL and confirm image content. GraphQL GET is informational only and does not prove SQL connectivity; the POST category query checks that read path. Do not use `curl -k` or bypass certificate validation.

### 10. Local results and remaining manual IIS checks

Local results on 1 December 2026: **129/129 frontend tests passed**, **498/498 backend tests passed**, and the explicit HTTPS production frontend build succeeded. Both built IIS XML files parsed successfully. All 17 category images and five public WebP images fully decoded and returned `200 image/webp` from local Vite preview. Home and About HTML responses returned 200; compiled configuration contains the production HTTPS GraphQL endpoint and no development `http://localhost:8000/graphql` URL. Frontend test output contains existing development WebSocket port warnings; the build contains existing CSS selector, bundle-size and mixed static/dynamic import warnings. These checks do not run IIS or replace live rendered-browser acceptance tests.

Before these changes were deployed, public HTTPS HEAD checks returned **404** for the About/category WebP samples and **200 image/png** for the logo. No server files, services, SQL data or certificates were changed remotely. Post-deployment live validation remains for the server operator.

If errors remain, inspect the IIS status/substatus rather than changing application security:

- **404.3:** Confirm IIS Static Content is installed and the WebP mapping is effective at both image folders. If configuration delegation is locked and the new files cause **500.19 / 0x80070021**, have the IIS administrator merge the `.webp` mapping at the permitted site/server level and remove only the redundant deployed child configuration files.
- **404.0:** Verify the exact requested file exists under site 9's configured physical path, both image folders were copied, and the site/app-pool identity has read access. Do not substitute the PNG logo for missing deployed assets.
- **200 text/html for an image:** The SPA fallback captured the image request. Keep real-file/directory exclusions on the existing fallback rule and ensure it runs after static/API routing. See [Microsoft's URL Rewrite reference](https://learn.microsoft.com/en-us/iis/extensions/url-rewrite-module/url-rewrite-module-configuration-reference).
- **500.19 / duplicate mapping:** Check for duplicate local `.webp` entries when merging with an existing child `web.config`; retain one remove/map pair.
- **API 502/404:** Verify Node is running on `127.0.0.1:8000` and site 12's existing ARR forwarding preserves `/graphql`, `/api/*`, methods, request bodies and query strings. Keep existing CORS, cookies and security middleware.
- If HTTP hostname bindings/redirects still return 404, correct them separately in existing IIS settings while preserving win-acme challenge routing and the working HTTPS bindings. No certificate regeneration is needed for this image problem.

[Order management and customer invoices](backend/docs/order-management.md) covers fulfillment and the PDF download available after verified payment and delivery.

[Automated email notifications](backend/docs/automated-email-notifications.md) covers approval, order and booking triggers, SMTP reuse, durable deduplication, delivery logs and the separate, unapplied `035-transactional-email.sql` migration.

The customer planning workspace is at `/customer/dashboard`. See [Customer workspace and Razorpay setup](backend/docs/customer-workspace.md) for event and guest management, service discovery, bookings, private messaging, payments, migrations and verification commands.

See the [Customer website implementation report](backend/docs/customer-website.md) for public discovery/details, protected Home Page checks, event/guest extensions, checkout/transaction pages, migration `016-customer-website`, API mapping and verification limits.

The approved vendor workspace is at `/vendor/dashboard`. See [Vendor workspace setup and API](backend/docs/vendor-workspace.md) for migrations, the 17 category forms, management routes, ownership rules and verification commands.

The vendor service studio is at `/vendor/services`. See [Service management setup and API](backend/docs/service-management.md) for the nine-step editor, draft and approval lifecycle, media, pricing, packages, calendar, performance, migration `010-service-management`, and rollback-only MSSQL verification.

Service approvals are at `/admin/services/pending`. See [Service approval workflow](backend/docs/service-approval.md) for migration `011-service-approval`, review and decision APIs, rejection/resubmission, notifications and approval history.

The [Admin dashboard and operations extension](backend/docs/admin-operations.md) adds Recharts analytics, database-backed record search, category management, administrator notifications, financial detail views, audited default commission configuration and payout review with guarded external-settlement recording. Payout metadata requires migration `014-admin-operations`; see the document for rollout and verification limits.

The centralized [Admin services management module](backend/docs/admin-services-management.md) is at `/admin/services`, with search, filtering, CSV export, service editing, item/package/media moderation and performance reporting. It requires migration `012-admin-services`.

[Admin bookings management](backend/docs/admin-bookings-management.md) is at `/admin/bookings`, with party/event details, historical items, payment and payout ledgers, cancellation, reviewed refund policies, idempotent Razorpay refunds, notifications and audit history. It requires migration `013-admin-bookings`.

The [Booking lifecycle implementation report](backend/docs/booking-lifecycle.md) covers customer price review and add-ons, server-side coupons, exclusive reservations, vendor decisions, cancellation and rescheduling approvals, private history, migration `015-booking-lifecycle`, actual API paths, verification results and rollout requirements.

[Permanent sequential Booking IDs](backend/docs/booking-numbers.md) documents the `MNBK26` reference sequence, existing-booking backfill, concurrency protection, migration `032-booking-numbers`, standalone SQL, display coverage and verification.

Cloudinary handles new signup documents and profile photos. See [Cloudinary setup](backend/docs/cloudinary.md) for required credentials and the profile photo database migration.

The role-based authentication implementation, environment setup, database mapping, migration commands, secure administrator provisioning and verification limitations are documented in [Authentication setup](backend/docs/authentication.md).

Run `npm test` in each project and `npm run build` in `frontend`. Configure MSSQL, SMTP and signing secrets before running the backend. Do not apply database migrations until the existing database has been inspected and backed up.

Quotations have been retired across customer, vendor and admin workspaces. Pages, request/proposal APIs, booking conversion, reminder jobs and notification preferences are removed. Existing booking snapshots, historical schema/migrations and reference protections are retained; no data cleanup is required.

Wishlist, addresses, business locations, service coverage and approved booking venue changes: [implementation and verification report](backend/docs/wishlist-and-locations.md).

Admin-managed registration locations and approval-controlled customer discovery: [location setup and verification](backend/docs/admin-locations.md).

[Category-based Sell & Book setup](backend/docs/sell-and-book.md) documents category permissions, vendor configuration, independent purchase and booking checkout, migration `030-sell-book`, APIs, rollback-only integration verification, and rollout requirements.
