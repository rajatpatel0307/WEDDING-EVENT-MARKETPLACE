import { State, Pagination } from "./ContentState";
import { useRef, useState } from "react";
import { Link } from "react-router-dom";
import { useAuth } from "../../context/AuthContext";
import {
  useContent,
  contentSave,
  button,
  primary,
  input,
  panel,
  privacyTypes,
  date,
} from "./api";
import { LegalDocumentPage } from "../public/pages/TermsAndConditionsPage";

const routes = {
  terms: "/terms-and-conditions",
  privacy: "/privacy-policy",
};
export function LegalPage({ documentKey = "privacy" }) {
  return (
    <LegalDocumentPage documentKey={documentKey}>
      {documentKey === "privacy" && <PrivacyCenter />}
    </LegalDocumentPage>
  );
}
export function PrivacyCenter() {
  const { user } = useAuth(),
    [version, setVersion] = useState(0),
    [page, setPage] = useState(1),
    [busy, setBusy] = useState(false),
    [message, setMessage] = useState(""),
    requestKey = useRef(crypto.randomUUID()),
    requests = useContent(
      user ? `/privacy-requests/my-requests?page=${page}` : null,
      `${user?.id}:${version}`,
    ),
    legal = useContent(
      user ? "/legal/acceptance-status" : null,
      `${user?.id}:${version}`,
    );
  if (!user)
    return (
      <div className={panel}>
        <h2>Privacy requests</h2>
        <p className="mb-5 text-sm">
          Sign in to submit and track a request about your information.
        </p>
        <Link className={primary} to="/auth/login">
          Sign in
        </Link>
      </div>
    );
  return (
    <div className="space-y-6">
      <div className={panel}>
        <h2>Your legal and privacy center</h2>
        <p className="mb-5 text-sm text-[#7b786e]">
          Read published documents before accepting them. Submitting a privacy
          request does not automatically delete account, booking or payment
          records.
        </p>
        <State state={legal} />
        {legal.data?.current.map((document) => (
          <div
            className="flex flex-wrap items-center justify-between gap-3 border-t border-[#ece5db] py-4"
            key={document.id}
          >
            <div>
              <Link className="underline" to={routes[document.type]}>
                {document.type === "terms"
                  ? "Terms & Conditions"
                  : "Privacy Policy"}{" "}
                · Version {document.version}
              </Link>
              <p className="text-xs text-[#7b786e]">
                {document.accepted
                  ? "Accepted"
                  : document.needsAcceptance
                    ? "Your explicit acceptance is required"
                    : "Acceptance is optional"}
              </p>
            </div>
            {!document.accepted && (
              <button
                className={button}
                disabled={busy}
                onClick={async () => {
                  setBusy(true);
                  try {
                    await contentSave("/legal/accept", "POST", {
                      explicit: true,
                      versionIds: [document.id],
                    });
                    setMessage("Your acceptance was recorded.");
                    setVersion((v) => v + 1);
                  } catch (err) {
                    setMessage(err.message);
                  } finally {
                    setBusy(false);
                  }
                }}
              >
                I have read and accept this version
              </button>
            )}
          </div>
        ))}
        {legal.data?.current.length === 0 && (
          <p className="text-sm">
            No published legal versions are currently available for acceptance.
          </p>
        )}
        <details className="mt-4">
          <summary className="cursor-pointer text-sm">
            Your acceptance history
          </summary>
          {legal.data?.history.map((h) => (
            <p className="py-2 text-xs" key={h.id}>
              {h.type} · Version {h.version} · {date(h.acceptedAt)}
            </p>
          ))}
        </details>
      </div>
      {message && (
        <p className="rounded-xl bg-[#eef4e8] p-4 text-sm" role="status">
          {message}
        </p>
      )}
      <form
        className={`${panel} space-y-4`}
        onSubmit={async (e) => {
          e.preventDefault();
          const form = e.currentTarget,
            body = Object.fromEntries(new FormData(form));
          setBusy(true);
          try {
            const r = await contentSave("/privacy-requests", "POST", {
              ...body,
              requestKey: requestKey.current,
              explicit: true,
            });
            setMessage(r.message);
            requestKey.current = crypto.randomUUID();
            form.reset();
            setVersion((v) => v + 1);
          } catch (err) {
            setMessage(err.message);
          } finally {
            setBusy(false);
          }
        }}
      >
        <h2>Request help with your information</h2>
        <label className="block text-sm">
          Request type
          <select name="requestType" className={`${input} mt-1`}>
            {Object.entries(privacyTypes).map(([value, label]) => (
              <option key={value} value={value}>
                {label}
              </option>
            ))}
          </select>
        </label>
        <label className="block text-sm">
          Tell us what you need
          <textarea
            name="description"
            className={`${input} mt-1`}
            rows={4}
            minLength={20}
            maxLength={5000}
            required
          />
        </label>
        <button className={primary} disabled={busy}>
          {busy ? "Saving…" : "Submit request for review"}
        </button>
      </form>
      <State state={requests} />
      {requests.data?.rows.map((r) => (
        <article className={panel} key={r.id}>
          <h3>{privacyTypes[r.type]}</h3>
          <p className="my-2 text-xs text-[#7b786e]">
            {r.status} · {date(r.createdAt)}
          </p>
          <p className="info-body [&&]:whitespace-pre-line [&&]:wrap-anywhere text-sm">{r.description}</p>
          {r.response && (
            <div className="mt-4 rounded-xl bg-[#f2f4eb] p-4">
              <strong className="text-sm">Response from the team</strong>
              <p className="info-body [&&]:whitespace-pre-line [&&]:wrap-anywhere text-sm">{r.response}</p>
            </div>
          )}
        </article>
      ))}
      <Pagination data={requests.data} page={page} setPage={setPage} />
    </div>
  );
}
export function LegalCenterPage() {
  return (
    <main className="info-site text-[#4b4840] bg-[#fcfaf6] [font-family:inherit] leading-[1.75] min-w-0 [&_h1]:text-[length:clamp(34px,5vw,64px)] [&_h1]:leading-[1.15] [&_h1]:tracking-[-1.6px] [&_h1]:font-medium [&_h1]:text-[#654a4c] [&_h1]:mt-[12px] [&_h1]:mx-0 [&_h1]:mb-[22px] [&_h2]:text-[length:clamp(24px,3vw,35px)] [&_h2]:leading-[1.3] [&_h2]:text-[#654a4c] [&_h2]:mb-[18px] [&_h2]:font-medium [&_h3]:text-[19px] [&_h3]:font-semibold [&_h3]:mb-[10px] print:bg-white print:text-black print:[&_h1]:text-[30px] print:[&_h1]:tracking-normal print:[&_h2]:text-[22px]">
      <div className="info-wrap [&&]:w-[min(1180px,calc(100%_-_40px))] [&&]:mx-auto [&&]:my-0 [&&]:py-[64px] [&&]:px-0 max-[760.001px]:[&&]:w-[calc(100%_-_32px)] max-[760.001px]:[&&]:py-[36px] print:[&&]:w-full print:[&&]:p-0">
        <PrivacyCenter />
      </div>
    </main>
  );
}
