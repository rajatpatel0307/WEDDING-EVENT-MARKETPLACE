import { Navigate, useLocation } from "react-router-dom";
import { useAuth } from "../context/AuthContext";
import { workspaceRedirect } from "./authNavigation";

export default function WorkspaceAccessBoundary({ children }) {
  const { user, loading } = useAuth();
  const { pathname } = useLocation();

  if (loading) {
    return (
      <div className="loading-page h-[100dvh] grid place-items-center text-[22px]" role="status">
        Preparing your space…
      </div>
    );
  }

  const redirect = workspaceRedirect(user, pathname);
  return redirect ? <Navigate to={redirect} replace /> : children;
}
