import {
  createBrowserRouter,
  RouterProvider,
  useLocation,
} from "react-router-dom";
import { ApolloProvider } from "@apollo/client/react";
import { client } from "./services/apollo";
import { AuthProvider } from "./context/AuthContext";
import AppRoutes from "./routes/AppRoutes";
import WorkspaceAccessBoundary from "./routes/WorkspaceAccessBoundary";
import Navbar from "./components/layout/Navbar";
import Footer from "./components/layout/Footer";
import ScrollToTop from "./components/common/ScrollToTop";
const router = createBrowserRouter([
  {
    path: "*",
    element: (
      <AuthProvider>
        <WorkspaceAccessBoundary>
          <ApplicationContent />
        </WorkspaceAccessBoundary>
      </AuthProvider>
    ),
  },
]);
export default function App() {
  return (
    <ApolloProvider client={client}>
      <RouterProvider router={router} />
    </ApolloProvider>
  );
}
function ApplicationContent() {
  const pathname = useLocation().pathname;
  const admin =
    pathname.startsWith("/admin") ||
    pathname === "/customer" ||
    pathname.startsWith("/customer/") ||
    ((pathname === "/vendor" || pathname.startsWith("/vendor/")) &&
      !["pending", "rejected", "suspended", "inactive"].includes(
        pathname.split("/")[2],
      ));
  return (
    <>
      <ScrollToTop />
      {!admin && <Navbar />}
      <AppRoutes />
      {!admin && <Footer />}
    </>
  );
}
