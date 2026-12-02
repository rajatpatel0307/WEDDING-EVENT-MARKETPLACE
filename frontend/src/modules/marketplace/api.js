import { useCallback, useEffect, useState } from "react";
import { apiConfig } from "../../config/site.js";
const base = apiConfig.marketplaceBase;
export async function marketplaceRequest(path, signal) {
  const r = await fetch(`${base}${path}`, { signal });
  const b = await r.json();
  if (!r.ok) throw new Error(b.message || "Unable to load the marketplace.");
  return b.data;
}
export function useMarketplace(path) {
  const [state, setState] = useState({}),
    [attempt, setAttempt] = useState(0),
    key = `${path}:${attempt}`;
  const retry = useCallback(() => setAttempt(a => a + 1), []);
  useEffect(() => {
    if (!path) return;
    const abort = new AbortController();
    marketplaceRequest(path, abort.signal)
      .then((data) => setState({ key, data }))
      .catch((error) => {
        if (!abort.signal.aborted) setState({ key, error });
      });
    return () => abort.abort();
  }, [path, key]);
  return {
    ...(state.key === key ? state : { loading: !!path }),
    retry,
  };
}
export const money = (value) =>
  value === null || value === undefined
    ? "Custom pricing"
    : new Intl.NumberFormat("en-IN", {
        style: "currency",
        currency: "INR",
        maximumFractionDigits: 0,
      }).format(Number(value));
