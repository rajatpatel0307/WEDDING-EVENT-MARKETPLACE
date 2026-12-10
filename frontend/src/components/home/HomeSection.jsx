import { useEffect, useId, useRef, useState } from "react";
import { ArrowUpRight, ChevronLeft, ChevronRight } from "lucide-react";
import { Link } from "react-router-dom";

export function HomeSectionLink({ to, children, className = "" }) {
  return (
    <Link
      to={to}
      className={`group inline-flex min-h-11 shrink-0 items-center justify-center gap-4 rounded-full border border-[#d9c5c2] px-5 py-2.5 text-xs font-medium text-rose-brand transition-colors hover:border-rose-brand hover:bg-rose-brand hover:text-white focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-rose-brand ${className}`}
    >
      {children}
      <ArrowUpRight
        size={16}
        className="transition-transform group-hover:-translate-y-0.5 group-hover:translate-x-0.5 motion-reduce:transform-none"
        aria-hidden="true"
      />
    </Link>
  );
}

export function HomeSectionHeader({
  eyebrow,
  title,
  description,
  link,
  linkText = "Explore all",
  linkClassName = "",
}) {
  return (
    <div className="mb-8 flex flex-col items-start justify-between gap-5 sm:mb-10 sm:flex-row sm:items-end sm:gap-8">
      <div className="max-w-2xl">
        <span className="inline-flex items-center gap-3 text-[9px] font-semibold tracking-[2px] text-rose-brand sm:text-[10px]">
          <span className="h-px w-7 bg-rose-brand/40" aria-hidden="true" />
          {eyebrow}
        </span>
        <h2 className="mt-4 font-serif">{title}</h2>
        {description && <p className="mt-3 max-w-xl">{description}</p>}
      </div>
      {link && (
        <HomeSectionLink
          to={link}
          className={linkClassName}
        >
          {linkText}
        </HomeSectionLink>
      )}
    </div>
  );
}

// Keep these refinements on the home page; listing pages reuse the same cards.
export function HomeListingGrid({ children, horizontalSlider = false, label }) {
  const scrollRef = useRef(null);
  const scrollId = useId();
  const [canScroll, setCanScroll] = useState({ left: false, right: false });

  useEffect(() => {
    if (!horizontalSlider) return;
    const element = scrollRef.current;
    const update = () => {
      const left = element.scrollLeft > 2;
      const right = element.scrollLeft + element.clientWidth < element.scrollWidth - 2;
      setCanScroll((previous) =>
        previous.left === left && previous.right === right ? previous : { left, right },
      );
    };
    const observer = new ResizeObserver(update);
    observer.observe(element);
    element.addEventListener("scroll", update, { passive: true });
    return () => {
      observer.disconnect();
      element.removeEventListener("scroll", update);
    };
  }, [horizontalSlider, children]);

  const scroll = (direction) => {
    const element = scrollRef.current;
    element.scrollBy({
      left: direction * element.clientWidth,
      behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth",
    });
  };
  const arrowClassName = "absolute top-1/2 z-10 grid size-11 -translate-y-1/2 cursor-pointer place-items-center rounded-full border border-[#eee5dd] bg-white text-[#443a3c] shadow-[0_4px_16px_#443a3c20] transition-colors hover:bg-[#f5eeea] focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-rose-brand disabled:cursor-default disabled:text-[#c9bebc] disabled:shadow-none";
  const layout = horizontalSlider
    ? "grid min-w-0 max-w-full auto-cols-[calc((100%_-_0.75rem)/2)] grid-flow-col gap-3 overflow-x-auto overscroll-x-contain snap-x snap-mandatory scroll-smooth px-1 pt-1 pb-4 [scrollbar-width:thin] [scrollbar-color:#b98e95_#eee5dd] motion-reduce:scroll-auto md:auto-cols-[calc((100%_-_1.5rem)/2)] md:gap-6 lg:auto-cols-[calc((100%_-_3rem)/3)] xl:auto-cols-[calc((100%_-_4.5rem)/4)] [&>*]:min-w-0 [&>*]:snap-start focus-visible:outline-2 focus-visible:outline-offset-4 focus-visible:outline-rose-brand"
    : "grid grid-cols-1 gap-6 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4";
  const compactCards = horizontalSlider
    ? [
        "max-md:items-stretch max-md:[&_.mp-listing-card]:h-full max-md:[&_.mp-package-card]:h-full max-md:[&_.mp-listing-card]:rounded-xl max-md:[&_.mp-package-card]:rounded-xl",
        "max-md:[&_.mp-listing-image]:aspect-[1.8]! max-md:[&_.mp-listing-image]:shrink-0 max-md:[&_.mp-package-card_>img]:h-auto! max-md:[&_.mp-package-card_>img]:aspect-[1.8] max-md:[&_.mp-package-icon]:h-auto max-md:[&_.mp-package-icon]:aspect-[1.8]",
        "max-md:[&_.mp-listing-content]:flex-1 max-md:[&_.mp-listing-content]:p-2! max-md:[&_.mp-package-content]:flex-1 max-md:[&_.mp-package-content]:p-2! max-md:[&_.mp-listing-content_h3]:my-1! max-md:[&_.mp-listing-content_h3]:text-sm! max-md:[&_.mp-listing-content_h3]:leading-snug! max-md:[&_.mp-package-content_h3]:my-1! max-md:[&_.mp-package-content_h3]:text-sm! max-md:[&_.mp-package-content_h3]:leading-snug! max-md:[&_.mp-package-content]:wrap-anywhere",
        "max-md:[&_.mp-card-category]:text-[8px] max-md:[&_.mp-card-category]:tracking-[0.6px] max-md:[&_.mn-kicker]:tracking-[0.6px] max-md:[&_.mn-kicker]:wrap-anywhere",
        "max-md:[&_.mp-card-location]:items-start max-md:[&_.mp-card-location]:gap-1 max-md:[&_.mp-card-location]:text-[10px]! max-md:[&_.mp-card-location]:leading-snug! max-md:[&_.mp-card-location_svg]:mt-0.5 max-md:[&_.mp-card-location_svg]:shrink-0",
        "max-md:[&_.mp-card-facts]:my-1.5 max-md:[&_.mp-card-facts]:flex-col max-md:[&_.mp-card-facts]:gap-1 max-md:[&_.mp-card-facts]:text-[10px]! max-md:[&_.mp-card-facts]:leading-snug max-md:[&_.mp-card-facts_svg]:shrink-0",
        "max-md:[&_.mp-card-facts_.mp-card-rating]:min-h-8 max-md:[&_.mp-card-facts_.mp-card-rating]:flex-col max-md:[&_.mp-card-facts_.mp-card-rating]:items-start max-md:[&_.mp-card-facts_.mp-card-rating]:gap-0.5 max-md:[&_.mp-card-rating-score]:text-[11px] max-md:[&_.mp-card-rating-score]:font-medium max-md:[&_.mp-card-rating-score]:leading-snug max-md:[&_.mp-card-review-count]:block max-md:[&_.mp-card-review-count]:text-[10px]! max-md:[&_.mp-card-review-count]:leading-snug max-md:[&_.mp-card-review-count]:wrap-anywhere",
        "max-md:[&_.mp-card-bottom]:mt-auto max-md:[&_.mp-card-bottom]:flex-nowrap max-md:[&_.mp-card-bottom]:gap-1 max-md:[&_.mp-card-bottom]:pt-1.5 max-md:[&_.mp-card-bottom_>div]:min-w-0 max-md:[&_.mp-card-bottom_>div]:flex-1 max-md:[&_.mp-card-bottom_strong]:block max-md:[&_.mp-card-bottom_strong]:text-[13px]! max-md:[&_.mp-card-bottom_strong]:leading-snug max-md:[&_.mp-card-bottom_strong]:wrap-anywhere max-md:[&_.mp-card-bottom_strong_>small]:block max-md:[&_.mp-card-bottom_>a]:size-7! max-md:[&_.mp-card-bottom_>a]:shrink-0 max-md:[&_.mp-card-bottom_>a_svg]:size-3.5",
        "max-md:[&_.mp-featured]:left-1.5 max-md:[&_.mp-featured]:top-1.5 max-md:[&_.mp-featured]:px-1 max-md:[&_.mp-featured]:py-0.5 max-md:[&_.mp-featured]:text-[8px] max-md:[&_.mp-verified]:left-1.5 max-md:[&_.mp-verified]:bottom-1.5 max-md:[&_.mp-verified]:gap-0.5 max-md:[&_.mp-verified]:px-1 max-md:[&_.mp-verified]:py-0.5 max-md:[&_.mp-verified]:text-[8px] max-md:[&_.mp-verified_svg]:size-2.5",
        "max-md:[&_.mp-no-image]:px-2 max-md:[&_.mp-no-image]:text-center max-md:[&_.mp-no-image]:text-[9px] max-md:[&_.mp-no-image_svg]:size-6",
        "max-md:[&_.mp-price]:text-base max-md:[&_.mp-package-content_>p]:my-1! max-md:[&_.mp-package-content_>p]:text-[10px]! max-md:[&_.mp-package-content_>p]:leading-snug! max-md:[&_.mp-package-content_ul]:my-1.5! max-md:[&_.mp-package-content_ul]:gap-1 max-md:[&_.mp-package-content_ul]:space-y-0 max-md:[&_.mp-package-content_ul]:pt-1.5! max-md:[&_.mp-package-content_li]:gap-1 max-md:[&_.mp-package-content_li]:text-[10px] max-md:[&_.mp-package-content_li]:leading-snug",
        "max-md:[&_.mp-package-content_>a]:gap-1 max-md:[&_.mp-package-content_>a]:px-1.5 max-md:[&_.mp-package-content_>a]:py-2 max-md:[&_.mp-package-content_>a]:text-[11px]! max-md:[&_.mp-package-content_>a_svg]:size-3 max-md:[&_.mp-package-content_>a_svg]:shrink-0",
      ].join(" ")
    : "";
  const cards = (
    <div
      ref={scrollRef}
      id={scrollId}
      role={horizontalSlider ? "region" : undefined}
      aria-label={horizontalSlider ? label : undefined}
      tabIndex={horizontalSlider ? 0 : undefined}
      className={`${layout} ${compactCards} [&_.mp-listing-card]:flex [&_.mp-listing-card]:h-full [&_.mp-listing-card]:flex-col [&_.mp-listing-card]:rounded-2xl [&_.mp-listing-card]:border-[#e9dfd7] [&_.mp-listing-card]:bg-white [&_.mp-listing-card]:shadow-[0_4px_20px_#56373e04] [&_.mp-listing-image]:aspect-[1.45] [&_.mp-listing-image_img]:h-full [&_.mp-listing-image_img]:w-full [&_.mp-listing-image_img]:object-cover [&_.mp-listing-content]:flex [&_.mp-listing-content]:flex-1 [&_.mp-listing-content]:flex-col [&_.mp-listing-content]:p-5 [&_.mp-listing-content_h3]:my-2 [&_.mp-listing-content_h3]:text-[22px]! [&_.mp-card-location]:flex [&_.mp-card-location]:items-center [&_.mp-card-location]:gap-1.5 [&_.mp-card-location]:text-[11px]! [&_.mp-card-facts]:my-4 [&_.mp-card-facts_>span]:inline-flex [&_.mp-card-facts_>span]:items-center [&_.mp-card-facts_>span]:gap-1 [&_.mp-card-bottom]:mt-auto [&_.mp-card-bottom_>div_>small]:block [&_.mp-card-bottom_>a]:grid [&_.mp-card-bottom_>a]:size-10 [&_.mp-card-bottom_>a]:place-items-center [&_.mp-card-bottom_>a]:rounded-full [&_.mp-card-bottom_>a]:bg-[#f5eeea] [&_.mp-card-bottom_>a]:text-rose-brand [&_.mp-card-bottom_>a:hover]:bg-[#eadbd5] [&_.mp-package-card]:flex [&_.mp-package-card]:h-full [&_.mp-package-card]:flex-col [&_.mp-package-card]:overflow-hidden [&_.mp-package-card]:rounded-2xl [&_.mp-package-card]:bg-white [&_.mp-package-card_>img]:h-[140px]! [&_.mp-package-card_>img]:shrink-0 [&_.mp-package-card_>img]:w-full [&_.mp-package-card_>img]:object-cover [&_.mp-package-content]:flex [&_.mp-package-content]:flex-1 [&_.mp-package-content]:flex-col [&_.mp-package-content]:p-4! [&_.mp-package-content_h3]:my-2! [&_.mp-package-content_h3]:text-[22px]! [&_.mp-package-content_>p]:my-2! [&_.mp-package-content_ul]:my-3! [&_.mp-package-content_ul]:pb-0! [&_.mp-package-content_ul]:space-y-2 [&_.mp-package-content_ul]:border-t [&_.mp-package-content_ul]:border-[#eee5dd] [&_.mp-package-content_ul]:pt-3! [&_.mp-package-content_li]:flex [&_.mp-package-content_li]:items-start [&_.mp-package-content_li]:gap-2 [&_.mp-package-content_li]:text-xs [&_.mp-package-content_li_svg]:mt-0.5 [&_.mp-package-content_li_svg]:shrink-0 [&_.mp-package-content_>a]:mt-auto [&_.mp-package-content_>a]:w-full [&_.mp-package-content_>a]:rounded-full [&_a:focus-visible]:outline-2 [&_a:focus-visible]:outline-offset-4 [&_a:focus-visible]:outline-rose-brand`}
    >
      {children}
    </div>
  );
  if (!horizontalSlider) return cards;
  return (
    <div className="relative min-w-0">
      {cards}
      <button
        type="button"
        aria-label={`Scroll ${label || "cards"} left`}
        aria-controls={scrollId}
        disabled={!canScroll.left}
        onClick={() => scroll(-1)}
        className={`${arrowClassName} -left-4 sm:-left-5`}
      >
        <ChevronLeft size={20} aria-hidden="true" />
      </button>
      <button
        type="button"
        aria-label={`Scroll ${label || "cards"} right`}
        aria-controls={scrollId}
        disabled={!canScroll.right}
        onClick={() => scroll(1)}
        className={`${arrowClassName} -right-4 sm:-right-5`}
      >
        <ChevronRight size={20} aria-hidden="true" />
      </button>
    </div>
  );
}
