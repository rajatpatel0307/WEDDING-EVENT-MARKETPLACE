import { Link } from "react-router-dom";
import { Printer, ShieldCheck } from "lucide-react";
import { State } from "../../content/ContentState";
import { ContentMeta } from "../../content/ContentMeta";
import { button, date, useContent } from "../../content/api";

export function LegalView({ page }) {
  const c = page.content;
  return (
    <div className="info-site text-[#4b4840] bg-[#fcfaf6] [font-family:inherit] leading-[1.75] min-w-0 [&_h1]:text-[length:clamp(34px,5vw,64px)] [&_h1]:leading-[1.15] [&_h1]:tracking-[-1.6px] [&_h1]:font-medium [&_h1]:text-[#654a4c] [&_h1]:mt-[12px] [&_h1]:mx-0 [&_h1]:mb-[22px] [&_h2]:text-[length:clamp(24px,3vw,35px)] [&_h2]:leading-[1.3] [&_h2]:text-[#654a4c] [&_h2]:mb-[18px] [&_h2]:font-medium [&_h3]:text-[19px] [&_h3]:font-semibold [&_h3]:mb-[10px] print:bg-white print:text-black print:[&_h1]:text-[30px] print:[&_h1]:tracking-normal print:[&_h2]:text-[22px]">
      <header className="info-wrap [&&]:w-[min(1180px,calc(100%_-_40px))] [&&]:mx-auto [&&]:my-0 [&&]:py-[64px] [&&]:px-0 max-[760.001px]:[&&]:w-[calc(100%_-_32px)] max-[760.001px]:[&&]:py-[36px] print:[&&]:w-full print:[&&]:p-0">
        <p className="info-kicker [&&]:text-[10px] [&&]:tracking-[3px] [&&]:uppercase [&&]:text-[#8c7762]">THE DETAILS THAT MATTER</p>
        <h1>{c.title}</h1>
        <div className="mb-5 flex flex-wrap gap-x-7 gap-y-2 text-sm text-[#85786b]">
          <span>Version {page.version}</span>
          <span>Last updated: {date(page.publishedAt || page.updatedAt)}</span>
          <span>Effective: {date(page.effectiveDate)}</span>
          <button
            className="info-print-hide print:[&&]:hidden inline-flex items-center gap-2 underline"
            onClick={() => window.print()}
          >
            <Printer size={14} />
            Print
          </button>
        </div>
        <p className="info-intro [&&]:text-[17px] [&&]:leading-[1.9] [&&]:text-[#7c776c] [&&]:max-w-[700px] info-body [&&]:whitespace-pre-line [&&]:wrap-anywhere">{c.introduction}</p>
      </header>
      <div className="info-wrap [&&]:w-[min(1180px,calc(100%_-_40px))] [&&]:mx-auto [&&]:my-0 [&&]:py-[64px] [&&]:px-0 max-[760.001px]:[&&]:w-[calc(100%_-_32px)] max-[760.001px]:[&&]:py-[36px] print:[&&]:w-full print:[&&]:p-0 info-legal [&&]:grid [&&]:grid-cols-[240px_minmax(0,1fr)] [&&]:gap-[60px] [&&]:items-start max-[760.001px]:[&&]:grid-cols-[1fr] max-[760.001px]:[&&]:gap-[24px] print:[&&]:block !pt-0">
        <nav
          className="info-toc [&&]:sticky [&&]:top-[110px] [&&]:max-h-[75vh] [&&]:overflow-auto [&&]:text-[12px] [&&_a]:block [&&_a]:py-[7px] [&&_a]:px-0 [&&_a]:text-[#817565] max-[760.001px]:[&&]:static max-[760.001px]:[&&]:max-h-[260px] max-[760.001px]:[&&]:border-b max-[760.001px]:[&&]:border-b-[#e6dfd5] max-[760.001px]:[&&]:pb-[20px] info-print-hide print:[&&]:hidden"
          aria-label="Document table of contents"
        >
          <p className="info-kicker [&&]:text-[10px] [&&]:tracking-[3px] [&&]:uppercase [&&]:text-[#8c7762] mb-3">ON THIS PAGE</p>
          {c.sections.map((s, i) => (
            <a
              key={s.id}
              href={`#document-${s.id}`}
              onClick={(e) => {
                e.preventDefault();
                const el = document.getElementById(`document-${s.id}`);
                el?.scrollIntoView({
                  behavior: window.matchMedia(
                    "(prefers-reduced-motion: reduce)",
                  ).matches
                    ? "instant"
                    : "smooth",
                });
                el?.focus({ preventScroll: true });
              }}
            >
              {i + 1}. {s.title}
            </a>
          ))}
        </nav>
        <article className="info-document [&&]:max-w-[760px] [&&_section]:scroll-mt-[120px] [&&_section]:pt-[10px] [&&_section]:px-0 [&&_section]:pb-[28px] [&&_section_h2]:text-[25px] [&&_p]:text-[15px] print:[&&]:max-w-none print:[&&_section]:break-inside-avoid">
          {c.sections.map((s, i) => (
            <section key={s.id} id={`document-${s.id}`} tabIndex={-1}>
              <h2>
                {i + 1}. {s.title}
              </h2>
              <p className="info-body [&&]:whitespace-pre-line [&&]:wrap-anywhere">{s.body}</p>
            </section>
          ))}
        </article>
      </div>
    </div>
  );
}
export function LegalDocumentPage({ documentKey, children }) {
  const state = useContent(`/cms/${documentKey}`);
  return (
    <main id="main-content" className="info-site text-[#4b4840] bg-[#fcfaf6] [font-family:inherit] leading-[1.75] min-w-0 [&_h1]:text-[length:clamp(34px,5vw,64px)] [&_h1]:leading-[1.15] [&_h1]:tracking-[-1.6px] [&_h1]:font-medium [&_h1]:text-[#654a4c] [&_h1]:mt-[12px] [&_h1]:mx-0 [&_h1]:mb-[22px] [&_h2]:text-[length:clamp(24px,3vw,35px)] [&_h2]:leading-[1.3] [&_h2]:text-[#654a4c] [&_h2]:mb-[18px] [&_h2]:font-medium [&_h3]:text-[19px] [&_h3]:font-semibold [&_h3]:mb-[10px] print:bg-white print:text-black print:[&_h1]:text-[30px] print:[&_h1]:tracking-normal print:[&_h2]:text-[22px]">
      <ContentMeta
        pageKey={documentKey}
        page={state.data}
        noindex={!state.data}
      />
      {state.loading ? (
        <State state={state} />
      ) : state.data ? (
        <LegalView page={state.data} />
      ) : state.status && state.status !== 404 ? (
        <section className="info-wrap [&&]:w-[min(1180px,calc(100%_-_40px))] [&&]:mx-auto [&&]:my-0 [&&]:py-[64px] [&&]:px-0 max-[760.001px]:[&&]:w-[calc(100%_-_32px)] max-[760.001px]:[&&]:py-[36px] print:[&&]:w-full print:[&&]:p-0">
          <h1>
            {documentKey === "terms" ? "Terms & Conditions" : "Privacy Policy"}
          </h1>
          <State state={state} />
        </section>
      ) : (
        <section className="info-wrap [&&]:w-[min(1180px,calc(100%_-_40px))] [&&]:mx-auto [&&]:my-0 [&&]:py-[64px] [&&]:px-0 max-[760.001px]:[&&]:w-[calc(100%_-_32px)] max-[760.001px]:[&&]:py-[36px] print:[&&]:w-full print:[&&]:p-0">
          <ShieldCheck className="text-[#94836b]" />
          <h1>
            {documentKey === "terms" ? "Terms & Conditions" : "Privacy Policy"}
          </h1>
          <p className="info-intro [&&]:text-[17px] [&&]:leading-[1.9] [&&]:text-[#7c776c] [&&]:max-w-[700px]">
            The platform owner has not published this document yet.
          </p>
          <p className="mt-5 max-w-2xl text-sm text-[#817769]">
            Legal wording is published after administrator approval and
            professional review.
          </p>
          <Link className={`${button} mt-7`} to="/contact">
            Contact the team
          </Link>
        </section>
      )}
      {children && (
        <section className="info-wrap [&&]:w-[min(1180px,calc(100%_-_40px))] [&&]:mx-auto [&&]:my-0 [&&]:py-[64px] [&&]:px-0 max-[760.001px]:[&&]:w-[calc(100%_-_32px)] max-[760.001px]:[&&]:py-[36px] print:[&&]:w-full print:[&&]:p-0 info-print-hide print:[&&]:hidden" id="privacy-requests">
          {children}
        </section>
      )}
    </main>
  );
}
export default function TermsAndConditionsPage() {
  return <LegalDocumentPage documentKey="terms" />;
}
