import { useState } from "react";
import { safeImage } from "../../services/public.js";

const avatarClass = "comm-avatar [&&]:w-[39px] [&&]:h-[39px] [&&]:object-cover [&&]:shrink-0 [&&]:rounded-[50%] [&&]:bg-[#e8eee5] [&&]:text-[#587052] [&&]:inline-flex [&&]:items-center [&&]:justify-center [&&]:text-[16px]";

export default function ConversationAvatar({ image, name }) {
  const source = safeImage(image);
  const [failedSource, setFailedSource] = useState(null);
  const initial = String(name || "").trim().charAt(0).toUpperCase() || "C";

  return source && source !== failedSource ? (
    <img
      className={avatarClass}
      src={source}
      alt=""
      width="39"
      height="39"
      onError={() => setFailedSource(source)}
    />
  ) : (
    <span className={avatarClass} aria-hidden="true">{initial}</span>
  );
}
