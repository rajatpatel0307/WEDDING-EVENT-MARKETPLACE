export function destination(user) {
  if (user?.role === "Admin") return "/admin/dashboard";
  if (user?.role === "Vendor") return "/vendor/dashboard";
  return "/";
}

export function workspaceRedirect(user, pathname) {
  const workspace = user?.role === "Admin" ? "/admin" : user?.role === "Vendor" ? "/vendor" : null;
  if (!workspace) return null;

  const path = pathname.toLowerCase().replace(/\/+$/, "");
  if (path === "/auth/change-password") return `${workspace}/change-password`;
  if (path === workspace || path.startsWith(`${workspace}/`)) return null;
  return destination(user);
}
export function customerLoginDestination(user) {
  return destination(user);
}

export function emailVerificationDestination(user) {
  if (user?.role === "Vendor") return "/vendor/verification";
  return destination(user);
}

export function canAccessVendorWorkspace(user) {
  return (
    user?.role === "Vendor" &&
    user.vendor?.verificationStatus === "Approved" &&
    user.vendor.active === true
  );
}

export function canEnterAccount(user) {
  return !!user && user.accountStatus === "Active";
}

export function canAccessVendorPage(user, pathname) {
  return (
    user?.role === "Vendor" &&
    (canAccessVendorWorkspace(user) ||
      ["/vendor/profile", "/vendor/verification", "/vendor/change-password"].includes(
        pathname.replace(/\/$/, ""),
      ))
  );
}
