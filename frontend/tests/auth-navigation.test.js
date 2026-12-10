import test from "node:test";
import { createServer } from "vite";
import assert from "node:assert/strict";
import { destination, emailVerificationDestination, canAccessVendorWorkspace, canEnterAccount, canAccessVendorPage, workspaceRedirect } from "../src/routes/authNavigation.js";

test("vendors and admins can only navigate inside their own workspace", () => {
  for (const [role, workspace, other] of [["Vendor", "/vendor", "/admin"], ["Admin", "/admin", "/vendor"]]) {
    const user = { role };
    for (const path of ["/", "/services", "/services/123", "/vendors", "/about", "/contact", "/terms", "/privacy-policy", "/customer/dashboard", "/customer/services", "/auth/login", "/auth/signup", "/auth/reset-password", "/missing", other, `${other}/dashboard`, `${workspace}s`, `${workspace}-other/dashboard`]) {
      assert.equal(workspaceRedirect(user, path), `${workspace}/dashboard`, `${role}: ${path}`);
    }
    for (const path of [workspace, `${workspace}/`, `${workspace}/dashboard`, `${workspace}/profile`, `${workspace}/change-password`, `${workspace}/services/123/edit`, `${workspace.toUpperCase()}/DASHBOARD`]) {
      assert.equal(workspaceRedirect(user, path), null, `${role}: ${path}`);
    }
    assert.equal(workspaceRedirect(user, "/auth/change-password"), `${workspace}/change-password`);
    assert.equal(workspaceRedirect(user, "/auth/change-password/"), `${workspace}/change-password`);
  }
});

test("workspace restrictions preserve public browsing for guests and customers", () => {
  for (const user of [null, { role: "Customer" }]) {
    for (const path of ["/", "/services", "/services/123", "/about", "/auth/login", "/customer/dashboard", "/vendor/dashboard", "/admin/dashboard"]) {
      assert.equal(workspaceRedirect(user, path), null);
    }
  }
});

test("vendors retain password changes while waiting for approval", () => {
  for (const verificationStatus of ["Pending", "UnderReview", "Approved", "Rejected", "Suspended"]) {
    const user = { role: "Vendor", vendor: { verificationStatus, active: false } };
    assert.equal(canAccessVendorPage(user, "/vendor/change-password"), true);
    assert.equal(canAccessVendorPage(user, "/vendor/dashboard"), false);
  }
});

test("email verification sends authenticated users to their role-specific page", () => {
  assert.equal(emailVerificationDestination({ role: "Customer" }), "/");
  assert.equal(emailVerificationDestination({ role: "Admin" }), "/admin/dashboard");
  for (const verificationStatus of ["Pending", "UnderReview", "Approved", "Rejected", "Suspended"]) {
    const vendor = { role: "Vendor", accountStatus: "Active", vendor: { verificationStatus, active: false } };
    const path = emailVerificationDestination(vendor);
    assert.equal(path, "/vendor/verification");
    assert.equal(canEnterAccount(vendor), true);
    assert.equal(canAccessVendorPage(vendor, path), true);
    assert.equal(canAccessVendorWorkspace(vendor), false);
  }
});

test("vendor login always lands on the vendor dashboard", () => {
  for (const verificationStatus of ["Pending", "UnderReview", "Approved", "Rejected", "Suspended"]) {
    for (const active of [true, false]) {
      assert.equal(destination({ role: "Vendor", vendor: { verificationStatus, active } }), "/vendor/dashboard");
    }
  }
  assert.equal(destination({ role: "Vendor" }), "/vendor/dashboard");
});

test("dashboard tools still require an approved active vendor", () => {
  assert.equal(canAccessVendorWorkspace({ role: "Vendor", vendor: { verificationStatus: "Approved", active: true } }), true);
  for (const verificationStatus of ["Pending", "UnderReview", "Rejected", "Suspended"]) {
    assert.equal(canAccessVendorWorkspace({ role: "Vendor", vendor: { verificationStatus, active: true } }), false);
  }
  assert.equal(canAccessVendorWorkspace({ role: "Vendor", vendor: { verificationStatus: "Approved", active: false } }), false);
  assert.equal(canAccessVendorWorkspace({ role: "Vendor" }), false);
  assert.equal(canAccessVendorWorkspace(null), false);
  assert.equal(canAccessVendorWorkspace({ role: "Customer", vendor: { verificationStatus: "Approved", active: true } }), false);
});

test("customer and administrator login destinations stay role-specific", () => {
  assert.equal(destination({ role: "Customer" }), "/");
  assert.equal(destination({ role: "Admin" }), "/admin/dashboard");
});

test("workspace boundary waits for authentication and blocks public content before rendering", async () => {
  const server = await createServer({
    server: { middlewareMode: true, hmr: false },
    plugins: [{
      name: "workspace-access-fixtures",
      enforce: "pre",
      resolveId(id) {
        if (id === "virtual:workspace-test") return "\0workspace-test";
      },
      load(id) {
        if (id.endsWith("/src/context/AuthContext.jsx")) return `
          let state;
          export const setAuth = value => { state = value; };
          export const useAuth = () => state;
        `;
        if (id.endsWith("/src/services/apollo.js")) return `
          export const client = {};
          export const mutate = () => {};
        `;
        if (id === "\0workspace-test") return `
          import React from 'react';
          import { renderToStaticMarkup } from 'react-dom/server';
          import { MemoryRouter } from 'react-router-dom';
          import { setAuth } from '/src/context/AuthContext.jsx';
          import Boundary from '/src/routes/WorkspaceAccessBoundary.jsx';
          import PasswordPage from '/src/modules/auth/pages/ResetPasswordPage.jsx';
          export function render(state, path, password = false) {
            setAuth(state);
            const content = password
              ? React.createElement(PasswordPage, { change: true, embedded: true })
              : React.createElement('main', null, 'Requested page content');
            return renderToStaticMarkup(React.createElement(MemoryRouter, { initialEntries: [path] },
              React.createElement(Boundary, null, content)));
          }
        `;
      },
    }],
  });
  try {
    const { render } = await server.ssrLoadModule("virtual:workspace-test");
    for (const user of [null, { role: "Vendor" }, { role: "Admin" }]) {
      const html = render({ user, loading: true }, "/");
      assert.match(html, /role="status"/);
      assert.doesNotMatch(html, /Requested page content/);
    }
    for (const [role, workspace, other] of [["Vendor", "/vendor", "/admin"], ["Admin", "/admin", "/vendor"]]) {
      const state = { user: { role }, loading: false };
      for (const path of ["/", "/services?city=Pune", "/unknown", `${other}/dashboard`, "/auth/login"]) {
        assert.equal(render(state, path), "", `${role} must not render ${path}`);
      }
      assert.match(render(state, `${workspace}/dashboard`), /Requested page content/);
      const password = render(state, `${workspace}/change-password`, true);
      assert.match(password, /Current Password/);
      assert.equal((password.match(new RegExp('href="' + workspace + '/profile"', 'g')) || []).length, 2);
      assert.ok(!password.includes('href="' + other + '/profile"'));
    }
    for (const user of [null, { role: "Customer" }]) {
      assert.match(render({ user, loading: false }, "/"), /Requested page content/);
    }
  } finally {
    await server.close();
  }
});
