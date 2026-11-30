import { useEffect } from "react";
import { useLocation } from "react-router-dom";

const routes = {
  "about-us": "/about",
  contact: "/contact",
  terms: "/terms-and-conditions",
  privacy: "/privacy-policy",
};
export function ContentMeta({ pageKey, page, noindex = false }) {
  const location = useLocation();
  useEffect(() => {
    const previousTitle = document.title,
      description = document.querySelector('meta[name="description"]'),
      oldDescription = description?.getAttribute("content");
    document.title = `${page?.content.metaTitle || { terms: "Terms & Conditions", privacy: "Privacy Policy", contact: "Contact us", "about-us": "About us" }[pageKey]} | MarryNest`;
    description?.setAttribute(
      "content",
      page?.content.metaDescription ||
        "Information about MarryNest wedding and event marketplace.",
    );
    const saved = [];
    for (const [selector, tag, attribute, value] of [
      [
        'link[rel="canonical"]',
        "link",
        "href",
        new URL(routes[pageKey], window.location.origin).href,
      ],
      [
        'meta[name="robots"]',
        "meta",
        "content",
        noindex ? "noindex, nofollow" : "index, follow",
      ],
    ]) {
      let el = document.querySelector(selector),
        created = !el;
      if (!el) {
        el = document.createElement(tag);
        el.setAttribute(
          tag === "link" ? "rel" : "name",
          tag === "link" ? "canonical" : "robots",
        );
        document.head.append(el);
      }
      const old = el.getAttribute(attribute);
      el.setAttribute(attribute, value);
      saved.push({ el, created, attribute, old });
    }
    window.scrollTo({ top: 0, behavior: "instant" });
    return () => {
      document.title = previousTitle;
      if (oldDescription !== null && description)
        description.setAttribute("content", oldDescription);
      for (const { el, created, attribute, old } of saved)
        if (created) el.remove();
        else if (old === null) el.removeAttribute(attribute);
        else el.setAttribute(attribute, old);
    };
  }, [pageKey, page, noindex, location.pathname]);
  return null;
}
