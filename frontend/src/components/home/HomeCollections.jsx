import { useEffect, useId, useRef, useState } from "react";
import { useQuery } from "@apollo/client/react";
import { ChevronLeft, ChevronRight, Sparkles } from "lucide-react";
import CollectionState from "../common/CollectionState";
import MarketplaceCard from "../common/MarketplaceCard";
import PackageCard from "../common/PackageCard";
import Testimonials from "./Testimonials";
import { HomeSectionHeader, HomeSectionLink, HomeListingGrid } from "./HomeSection";
import { HOME_CARD_LIMIT, VENDORS } from "../../services/public";
import { useSelectedLocation } from "../../modules/marketplace/location-selection";

function TopVendors({ items, loading, retry, categories = [] }) {
  const city = useSelectedLocation();
  const tabs = [
    ["All professionals", null],
    ...categories.map((category) => [category.name, category.name]),
  ];
  const [category, setCategory] = useState(null);
  const categoryScrollRef = useRef(null);
  const categoryScrollId = useId();
  const [canScroll, setCanScroll] = useState({ left: false, right: false });

  useEffect(() => {
    const element = categoryScrollRef.current;
    const update = () => {
      const left = element.scrollLeft > 2;
      const right = element.scrollLeft + element.clientWidth < element.scrollWidth - 2;
      setCanScroll((previous) =>
        previous.left === left && previous.right === right ? previous : { left, right },
      );
    };
    update();
    const observer = new ResizeObserver(update);
    observer.observe(element);
    for (const tab of element.children) observer.observe(tab);
    element.addEventListener("scroll", update, { passive: true });
    return () => {
      observer.disconnect();
      element.removeEventListener("scroll", update);
    };
  }, [categories]);

  const scrollCategories = (direction) => {
    const element = categoryScrollRef.current;
    element.scrollBy({
      left: direction * element.clientWidth * 0.8,
      behavior: window.matchMedia("(prefers-reduced-motion: reduce)").matches ? "instant" : "smooth",
    });
  };
  const arrowClassName = "grid size-11 shrink-0 cursor-pointer place-items-center rounded-full border border-[#e4d8cf] bg-white text-rose-brand transition-colors hover:bg-[#f5eeea] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-rose-brand disabled:cursor-default disabled:text-[#c9bebc] disabled:hover:bg-white";
  const filtered = useQuery(VENDORS, {
    variables: { category, city: city || null, limit: HOME_CARD_LIMIT },
    skip: !category,
    fetchPolicy: "network-only",
    errorPolicy: "all",
  });
  const vendors = category ? filtered.data?.featuredVendors : items;
  const pending = category ? filtered.loading : loading;
  return (
    <section className="border-t border-[#eee5dd] bg-[#fffdfa]">
      <div className="mx-auto max-w-[1320px] px-[6%] py-14 sm:px-[5%] lg:pt-20 lg:pb-6">
        <HomeSectionHeader
          eyebrow="THE PEOPLE WHO MAKE IT SPECIAL"
          title={
            <>
              Your vision. <em>Your dream team.</em>
            </>
          }
          description="The creatives, the detail lovers, the memory makers. Meet approved wedding professionals and find your perfect fit."
          link={category ? `/vendors?category=${encodeURIComponent(category)}` : "/vendors"}
          linkText="Discover vendors"
          linkClassName="max-lg:hidden"
        />
        <div className="mb-6 flex min-w-0 items-center gap-2 sm:mb-8">
          <button
            type="button"
            aria-label="Scroll vendor categories left"
            aria-controls={categoryScrollId}
            disabled={!canScroll.left}
            onClick={() => scrollCategories(-1)}
            className={arrowClassName}
          >
            <ChevronLeft size={20} aria-hidden="true" />
          </button>
          <div
            ref={categoryScrollRef}
            id={categoryScrollId}
            className="flex min-w-0 flex-1 flex-nowrap gap-2 overflow-x-auto overscroll-x-contain px-1 py-1.5 [scrollbar-width:none] [&::-webkit-scrollbar]:hidden"
            role="group"
            aria-label="Filter vendors by category"
          >
            {tabs.map(([name, value]) => (
              <button
                key={name}
                type="button"
                aria-pressed={category === value}
                onClick={() => setCategory(value)}
                className="min-h-11 shrink-0 cursor-pointer whitespace-nowrap rounded-full border border-[#e4d8cf] bg-transparent px-4 py-2.5 text-[11px]! text-[#7d6863] transition-colors hover:border-rose-brand/50 hover:bg-[#f5eeea] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-rose-brand aria-pressed:border-rose-brand aria-pressed:bg-rose-brand aria-pressed:text-white sm:px-5"
              >
                {name}
              </button>
            ))}
          </div>
          <button
            type="button"
            aria-label="Scroll vendor categories right"
            aria-controls={categoryScrollId}
            disabled={!canScroll.right}
            onClick={() => scrollCategories(1)}
            className={arrowClassName}
          >
            <ChevronRight size={20} aria-hidden="true" />
          </button>
        </div>
        {vendors?.length ? (
          <HomeListingGrid horizontalSlider label="Wedding vendors" key={category || "all"}>
            {vendors.slice(0, HOME_CARD_LIMIT).map((item) => (
              <MarketplaceCard key={item.id} item={item} />
            ))}
          </HomeListingGrid>
        ) : (
          <CollectionState
            loading={pending}
            failed={!vendors}
            retry={
              category
                ? () => {
                    void filtered.refetch().catch(() => {});
                  }
                : retry
            }
            empty="Your dream team is taking shape."
          />
        )}
        <div className="mt-5 flex justify-center lg:hidden">
          <HomeSectionLink to={category ? `/vendors?category=${encodeURIComponent(category)}` : "/vendors"}>
            View more vendors
          </HomeSectionLink>
        </div>
      </div>
    </section>
  );
}

export default function HomeCollections({ data, loading, retry, part }) {
  if (part === "vendors")
    return (
      <TopVendors
        items={data?.featuredVendors}
        categories={data?.popularServices}
        loading={loading}
        retry={retry}
      />
    );
  if (part === "testimonials")
    return (
      <Testimonials
        items={data?.testimonials}
        loading={loading}
        retry={retry}
      />
    );
  return (
    <section className="mx-auto max-w-[1320px] px-[6%] py-14 sm:px-[5%] lg:pt-20 lg:pb-6">
      <HomeSectionHeader
        eyebrow="A LITTLE MORE, BEAUTIFULLY TOGETHER"
        title={
          <>
            Big-day plans. <em>Thoughtful packages.</em>
          </>
        }
        description="Discover services brought together by our vendors. Explore the details and find a package that suits your celebration."
        link="/packages"
        linkText="Discover packages"
        linkClassName="max-lg:hidden"
      />
      {data?.featuredPackages?.length ? (
        <HomeListingGrid horizontalSlider label="Featured packages">
          {data.featuredPackages.slice(0, HOME_CARD_LIMIT).map((item) => (
            <PackageCard key={item.id} item={item} />
          ))}
        </HomeListingGrid>
      ) : (
        <CollectionState
          loading={loading}
          failed={!data?.featuredPackages}
          retry={retry}
          empty="Thoughtful packages are being prepared."
        />
      )}
      <div className="mt-5 flex justify-center lg:hidden">
        <HomeSectionLink to="/packages">View more packages</HomeSectionLink>
      </div>
      <div className="mt-6 flex items-start justify-center gap-2.5 rounded-xl border border-[#e8ddd1] bg-[#f2ebe2] px-5 py-4 text-[11px] leading-relaxed text-[#826b60] sm:items-center">
        <Sparkles
          size={16}
          className="mt-0.5 shrink-0 text-[#a47d58] sm:mt-0"
          aria-hidden="true"
        />
        Every celebration is different. Review each package's inclusions and
        exclusions before choosing.
      </div>
    </section>
  );
}
