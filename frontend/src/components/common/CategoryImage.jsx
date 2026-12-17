import { useState } from "react";
import { ImageIcon } from "lucide-react";
import { categoryImageUrl } from "../../services/category-images";

export default function CategoryImage({ src, alt = "", className = "", ...props }) {
  const image = categoryImageUrl(src);
  const [failed, setFailed] = useState(null);
  if (!image || failed === image) {
    return (
      <span role={alt ? "img" : undefined} aria-label={alt ? `${alt} — image unavailable` : undefined} aria-hidden={alt ? undefined : true}
        className={`block bg-stone-200 text-stone-400 ${className}`}>
        <span className="flex size-full items-center justify-center"><ImageIcon size={28} aria-hidden="true" /></span>
      </span>
    );
  }
  return <img {...props} src={image} alt={alt} className={className} onError={() => setFailed(image)} />;
}
