import { useEffect, useId, useImperativeHandle, useRef, useState } from "react";
import { Link, useSearchParams } from "react-router-dom";
import {
  ImagePlus,
  Images,
  Star,
  Trash2,
  ArrowLeft,
  ArrowRight,
  RefreshCw,
  X,
  Upload,
  Info,
  Search,
  SlidersHorizontal,
  LayoutGrid,
  List,
  ChevronDown,
  Check,
} from "lucide-react";
import { useAuth } from "../../context/AuthContext";
import {
  useMedia,
  mediaContent,
  mediaRequest,
  mediaSave,
  uploadMedia,
} from "./api";

const button =
  "inline-flex items-center justify-center gap-2 rounded-lg border border-[#dce5d7] bg-white px-3 py-2 text-xs font-medium text-[#36513c] hover:bg-[#f0f5ec] disabled:cursor-not-allowed disabled:opacity-50";
const primary = `${button} !bg-[#36583e] !text-white hover:!bg-[#28452e]`;
const input =
  "w-full min-w-0 rounded-lg border border-[#dce5d7] bg-white px-3 py-2.5 text-sm text-[#354b3b]";
const panel = "rounded-2xl border border-[#e0e7db] bg-white p-5";
const date = (value) => (value ? new Date(value).toLocaleString("en-IN") : "");
const bytes = (value) =>
  Number(value || 0) > 1048576
    ? `${(Number(value) / 1048576).toFixed(1)} MB`
    : `${Math.round(Number(value || 0) / 1024)} KB`;
function State({ state }) {
  return state.loading ? (
    <p role="status" className="p-6 text-sm text-[#77866f]">
      Loading media…
    </p>
  ) : state.error ? (
    <p role="alert" className="rounded-lg bg-red-50 p-4 text-red-800">
      {state.error}
    </p>
  ) : null;
}
function Badge({ children }) {
  return (
    <span className="inline-flex items-center gap-1 rounded-full bg-[#eef3e9] px-2.5 py-1 text-[11px] font-medium text-[#5c7152]">
      {children}
    </span>
  );
}
export function MediaPreview({ title, close, children, fitImage = false }) {
  const ref = useRef(null),
    id = useId();
  useEffect(() => {
    const el = ref.current;
    el.showModal();
    return () => el.close();
  }, []);
  return (
    <dialog
      ref={ref}
      className={`mm-dialog [&&]:w-[min(850px,calc(100%_-_32px))] [&&]:max-h-[90dvh] ${fitImage ? "[&&]:h-[min(720px,90dvh)] [&&]:overflow-hidden [&&[open]]:flex [&&]:flex-col [&&]:gap-4" : "[&&]:overflow-auto"} [&&]:border [&&]:border-[#dce5d7] [&&]:rounded-[16px] [&&]:p-[24px] [&&]:bg-white [&&]:text-[#354b3b] [&&]:fixed [&&]:inset-0 [&&]:m-auto [&&]:z-[2100] [&&::backdrop]:bg-[#14271cb3] max-[600.001px]:[&&]:p-[16px] mm-module min-w-0 text-[#354b3b] [font-family:inherit] text-[14px] leading-[1.5] [&_:focus-visible]:outline-2 [&_:focus-visible]:outline-[#6f916b] [&_:focus-visible]:outline-offset-3`}
      aria-labelledby={id}
      onSubmit={(e) => e.stopPropagation()}
      onCancel={(e) => {
        e.preventDefault();
        close();
      }}
    >
      <div className={`${fitImage ? "shrink-0" : "mb-5"} flex items-center justify-between gap-3`}>
        <h2 id={id} className={`text-xl font-semibold${fitImage ? " [&&]:m-0 [&&]:min-w-0 [&&]:truncate [&&]:text-xl" : ""}`} title={fitImage ? title : undefined}>
          {title}
        </h2>
        <button
          className={`${button} shrink-0`}
          onClick={close}
          type="button"
          aria-label="Close dialog"
        >
          <X size={18} />
        </button>
      </div>
      {children}
    </dialog>
  );
}
export function ImageLightbox({ images, index = 0, close }) {
  const [current, setCurrent] = useState(index),
    image = images[current];
  return (
    <MediaPreview
      title={image.fileName || image.name || "Image preview"}
      close={close}
      fitImage
    >
      <div className="min-h-0 flex-1 overflow-hidden rounded-xl bg-[#f3f5ee]">
        <img
          className="mm-full [&&]:block [&&]:h-full [&&]:w-full [&&]:max-h-full [&&]:object-contain"
          src={mediaContent(image.id, "gallery")}
          alt={image.fileName || "Gallery image"}
        />
      </div>
      <div className="flex shrink-0 items-center justify-between gap-3">
        <button type="button"
          className={button}
          onClick={() =>
            setCurrent((current + images.length - 1) % images.length)
          }
        >
          <ArrowLeft size={16} />
          Previous
        </button>
        <span>
          {current + 1} / {images.length}
        </span>
        <button type="button"
          className={button}
          onClick={() => setCurrent((current + 1) % images.length)}
        >
          Next
          <ArrowRight size={16} />
        </button>
      </div>
    </MediaPreview>
  );
}
export function MediaGallery({ type, id, variant, fallbackImage, title, ref }) {
  const state = useMedia(`/${type}/${id}/media`),
    [index, setIndex] = useState(null);
  useImperativeHandle(ref, () => ({ open: () => setIndex(0) }), []);
  if (variant === "profile") {
    const images = state.data?.rows || [];
    const image = images[0];
    return (
      <section aria-label="Image gallery" className="relative isolate aspect-[4/3] min-h-[260px] overflow-hidden rounded-xl bg-[#eee5df] sm:aspect-[1.8/1] sm:min-h-0">
        {state.loading ? (
          <div role="status" className="flex h-full animate-pulse items-center justify-center gap-3 text-sm text-[#9a7f89]"><Images size={24} aria-hidden="true" />Loading gallery…</div>
        ) : image ? (
          <button type="button" onClick={() => setIndex(0)} className="group block h-full w-full overflow-hidden" aria-label={`Open photo gallery for ${title || "vendor"}`}>
            <img src={mediaContent(image.id, "gallery")} alt={image.fileName || `${title || "Vendor"} cover`} className="h-full w-full object-cover transition-transform duration-500 group-hover:scale-[1.025]" fetchPriority="high" />
          </button>
        ) : fallbackImage ? (
          <img src={fallbackImage} alt={title || "Vendor cover"} className="h-full w-full object-cover" fetchPriority="high" />
        ) : (
          <div className="flex h-full flex-col items-center justify-center gap-3 bg-gradient-to-br from-[#f4e8e9] via-[#f6efea] to-[#e8eee7] px-6 pb-10 text-center">
            <span className="flex size-14 items-center justify-center rounded-full border border-white/80 bg-white/60 text-[#a97d88]"><Images size={25} strokeWidth={1.2} aria-hidden="true" /></span>
            <h2 className="font-serif text-2xl text-[#765461]">A beautiful day starts here.</h2>
            <p className="max-w-xs text-sm leading-6 text-[#947e87]">{state.error ? "Photos are unavailable right now." : "The vendor’s photos will appear here."}</p>
            <a href="#listing-booking" className="text-sm font-medium text-rose-brand underline underline-offset-4">Ask the vendor for photos</a>
          </div>
        )}
        {image && <button type="button" onClick={() => setIndex(0)} className="absolute right-4 bottom-14 inline-flex items-center gap-2 rounded-lg border border-white/80 bg-white/95 px-3.5 py-2.5 text-sm font-medium text-[#624852] shadow-sm hover:bg-white sm:right-5"><Images size={16} aria-hidden="true" />View all {images.length} {images.length === 1 ? "photo" : "photos"}</button>}
        {state.error && fallbackImage && <span role="status" className="absolute top-3 left-3 right-3 rounded-lg bg-white/95 px-3 py-2 text-sm text-[#765461]">Additional photos are unavailable right now.</span>}
        {index !== null && (images[index] ? (
          <ImageLightbox images={images} index={index} close={() => setIndex(null)} />
        ) : (
          <MediaPreview title={`Photos of ${title || "this listing"}`} close={() => setIndex(null)} fitImage={!state.loading && !!fallbackImage}>
            {state.loading ? <p role="status">Loading photos…</p> : fallbackImage ? (
              <div className="min-h-0 flex-1 overflow-hidden rounded-xl bg-[#f3f5ee]">
                <img src={fallbackImage} alt={title || "Listing photo"} className="block h-full w-full object-contain" />
              </div>
            ) : <p role="status">{state.error ? "Photos are unavailable right now. Please try again later." : "No photos have been added yet."}</p>}
          </MediaPreview>
        ))}
      </section>
    );
  }
  if (variant === "editorial") {
    const images = state.data?.rows || [];
    return (
      <section
        className="mm-module min-w-0 text-[#354b3b] [font-family:inherit] text-[14px] leading-[1.5] [&_:focus-visible]:outline-2 [&_:focus-visible]:outline-[#6f916b] [&_:focus-visible]:outline-offset-3 cm-editorial-gallery"
        aria-label="Image gallery"
        data-empty={!state.loading && !images.length && !fallbackImage ? "true" : undefined}
      >
        {state.loading ? (
          <div className="cm-gallery-placeholder" role="status">
            <Images size={32} aria-hidden="true" />
            <p>Loading gallery…</p>
          </div>
        ) : images.length ? (
          <>
            <div className={`cm-gallery-mosaic${images.length === 1 ? " cm-gallery-single" : images.length > 3 ? " cm-gallery-rich" : ""}`}>
              {images.slice(0, 5).map((image, i) => (
                <button
                  type="button"
                  key={image.id}
                  onClick={() => setIndex(i)}
                  aria-label={`View ${image.fileName || `photo ${i + 1}`}`}
                >
                  <img
                    src={mediaContent(image.id, i === 0 ? "gallery" : "card")}
                    alt={image.fileName || `${title || "Listing"} photo ${i + 1}`}
                    loading={i === 0 ? "eager" : "lazy"}
                  />
                </button>
              ))}
            </div>
            <span className="cm-gallery-label"><Images size={13} aria-hidden="true" />THE GALLERY</span>
            <button type="button" className="cm-gallery-view" onClick={() => setIndex(0)}>
              <Images size={16} aria-hidden="true" />
              View all {images.length} {images.length === 1 ? "photo" : "photos"}
            </button>
          </>
        ) : fallbackImage ? (
          <img className="cm-gallery-cover" src={fallbackImage} alt={title || "Listing cover"} />
        ) : (
          <div className="cm-gallery-placeholder">
            <div className="cm-gallery-placeholder-copy">
              <span className="cm-kicker">THE POSSIBILITIES BEGIN HERE</span>
              <h2>Your next chapter.<br /><em>Beautifully imagined.</em></h2>
              <p>{state.error ? "The gallery is unavailable right now. Message the vendor for photos." : "Photos haven’t been added yet. Get a closer look at the setting for your celebration."}</p>
              <a href="#listing-booking">Ask the vendor for photos<ArrowRight size={15} aria-hidden="true" /></a>
            </div>
            <div className="cm-gallery-art" aria-hidden="true">
              <svg viewBox="0 0 300 330" fill="none" stroke="currentColor" strokeWidth="0.8">
                <path d="M60 295V140a90 90 0 0 1 180 0v155M75 295V140a75 75 0 0 1 150 0v155M90 295V140a60 60 0 0 1 120 0v155M40 295h220M35 303h230M150 80v215M90 175h120M90 235h120" />
                <circle cx="150" cy="38" r="9" /><path d="M150 17v8m0 26v8m-21-21h8m26 0h8m-36-15 6 6m18 18 6 6m0-30-6 6m-18 18-6 6" />
                <path d="M46 280c-15-34-23-57-16-97m12 82c-26 3-33-8-29-19 13-1 23 5 29 19Zm-8-29c-22-2-28-13-22-23 12 1 20 8 22 23Zm-4-30c-18-6-19-17-11-25 10 5 13 13 11 25Zm11 59c13-18 25-18 30-7-6 11-16 14-30 7Zm-8-28c12-18 23-19 29-10-4 11-15 17-29 10Z" />
                <path d="M254 280c15-34 23-57 16-97m-12 82c26 3 33-8 29-19-13-1-23 5-29 19Zm8-29c22-2 28-13 22-23-12 1-20 8-22 23Zm4-30c18-6 19-17 11-25-10 5-13 13-11 25Zm-11 59c-13-18-25-18-30-7 6 11 16 14 30 7Zm8-28c-12-18-23-19-29-10 4 11 15 17 29 10Z" />
              </svg>
              <span>THE ART OF CELEBRATING</span>
            </div>
            <span className="cm-gallery-index" aria-hidden="true">01 / THE GALLERY</span>
          </div>
        )}
        {state.error && fallbackImage && <p role="status" className="cm-gallery-note">Additional photos are unavailable right now.</p>}
        {index !== null && images[index] && (
          <ImageLightbox images={images} index={index} close={() => setIndex(null)} />
        )}
      </section>
    );
  }
  return (
    <section className="mm-module min-w-0 text-[#354b3b] [font-family:inherit] text-[14px] leading-[1.5] [&_:focus-visible]:outline-2 [&_:focus-visible]:outline-[#6f916b] [&_:focus-visible]:outline-offset-3 my-6" aria-label="Image gallery">
      <State state={state} />
      {state.data?.rows.length > 0 && (
        <>
          <h2 className="mb-4 text-xl font-semibold">Gallery</h2>
          <div className="grid grid-cols-2 gap-3 sm:grid-cols-3 lg:grid-cols-4">
            {state.data.rows.map((image, i) => (
              <button
                type="button"
                className="overflow-hidden rounded-xl"
                key={image.id}
                onClick={() => setIndex(i)}
                aria-label={`View ${image.fileName || "gallery photo"}`}
              >
                <img
                  className="mm-image [&&]:w-full [&&]:aspect-[4/3] [&&]:object-cover [&&]:bg-[#f3f5ee] max-[600.001px]:[&&]:aspect-square"
                  src={mediaContent(image.id, "card")}
                  srcSet={`${mediaContent(image.id, "thumb")} 320w, ${mediaContent(image.id, "card")} 720w`}
                  sizes="(max-width:600px) 45vw, 250px"
                  alt={image.fileName || "Gallery photo"}
                  loading="lazy"
                />
              </button>
            ))}
          </div>
        </>
      )}
      {index !== null && state.data?.rows[index] && (
        <ImageLightbox
          images={state.data.rows}
          index={index}
          close={() => setIndex(null)}
        />
      )}
    </section>
  );
}
export function MediaUploader({
  target,
  purpose = "Gallery",
  replaceId,
  done,
  maxMb = 5,
}) {
  const [files, setFiles] = useState([]),
    [busy, setBusy] = useState(false),
    [error, setError] = useState(""),
    previews = useRef(new Set()),
    controller = useRef(null);
  useEffect(
    () => () => {
      controller.current?.abort();
      for (const url of previews.current) URL.revokeObjectURL(url);
    },
    [],
  );
  function choose(list) {
    setError("");
    try {
      const selected = Array.from(list);
      if (selected.length + files.length > (replaceId ? 1 : 30))
        throw new Error("Choose fewer images.");
      for (const file of selected)
        if (
          !["image/jpeg", "image/png", "image/webp"].includes(file.type) ||
          !/\.(png|jpe?g|webp)$/i.test(file.name) ||
          !file.size ||
          file.size > maxMb * 1048576
        )
          throw new Error(`Choose JPEG, PNG or WebP images under ${maxMb} MB.`);
      setFiles((old) => [
        ...old,
        ...selected.map((file) => {
          const preview = URL.createObjectURL(file);
          previews.current.add(preview);
          return {
            file,
            preview,
            key: crypto.randomUUID(),
            progress: 0,
            status: "Ready to upload",
          };
        }),
      ]);
    } catch (err) {
      setError(err.message);
    }
  }
  const change = (key, patch) =>
    setFiles((old) => old.map((f) => (f.key === key ? { ...f, ...patch } : f)));
  async function send() {
    if (!target?.entityId) {
      setError("Choose the image owner first.");
      return;
    }
    setBusy(true);
    controller.current = new AbortController();
    try {
      for (const item of files.filter((f) => f.status !== "Uploaded")) {
        change(item.key, { status: "Sending…" });
        try {
          const base64 = await new Promise((resolve, reject) => {
            const r = new FileReader();
            r.onload = () => resolve(String(r.result).split(",")[1]);
            r.onerror = () => reject(new Error("Could not read image."));
            r.readAsDataURL(item.file);
          });
          let result = await uploadMedia(
            {
              ...target,
              purpose,
              replaceId,
              requestKey: item.key,
              fileName: item.file.name,
              mimeType: item.file.type,
              base64,
            },
            (progress) =>
              change(item.key, {
                progress,
                status: progress === 100 ? "Processing securely…" : "Sending…",
              }),
            controller.current.signal,
          );
          if (result.uploadStatus === "Uploading") {
            for (
              let attempt = 0;
              attempt < 90 && result.uploadStatus === "Uploading";
              attempt++
            ) {
              await new Promise((resolve) => setTimeout(resolve, 1000));
              if (controller.current.signal.aborted)
                throw new Error("Upload cancelled.");
              result = await mediaRequest(`/media/${result.id}`, {
                signal: controller.current.signal,
              });
            }
            if (result.uploadStatus !== "Ready")
              throw new Error(
                "Upload has not completed. Retry to check its status.",
              );
          }
          change(item.key, { status: "Uploaded", progress: 100 });
        } catch (err) {
          change(item.key, {
            status: err.message,
            restart: err.status === 409 || err.status === 502,
          });
          throw err;
        }
      }
      done();
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <div className="space-y-4">
      <label
        className="flex cursor-pointer flex-col items-center rounded-2xl border-2 border-dashed border-[#b8c9ab] bg-[#f8faf5] px-5 py-9 text-center transition-colors hover:border-[#708d60] hover:bg-[#f1f6ea] focus-within:border-[#708d60] focus-within:ring-2 focus-within:ring-[#dce8d2]"
        onDragOver={(e) => e.preventDefault()}
        onDrop={(e) => {
          e.preventDefault();
          if (!busy) choose(e.dataTransfer.files);
        }}
      >
        <span className="mb-4 grid size-14 place-items-center rounded-2xl border border-[#dce6d3] bg-white text-[#6a8658] shadow-sm"><ImagePlus size={25} strokeWidth={1.5} aria-hidden="true" /></span>
        <strong className="text-sm font-semibold">Drop your images here</strong>
        <span className="mt-1 text-xs text-[#77866f]">or browse files on your device</span>
        <span className={`${button} mt-4 !px-5`}>Choose files</span>
        <span className="mt-1 text-xs text-[#77866f]">
          JPEG, PNG, WebP · Up to {maxMb} MB each
        </span>
        <input
          type="file"
          accept="image/jpeg,image/png,image/webp"
          multiple={!replaceId}
          disabled={busy}
          aria-label="Choose images to upload"
          className="sr-only"
          onChange={(e) => {
            choose(e.target.files);
            e.target.value = "";
          }}
        />
      </label>
      {files.length > 0 && <p className="text-xs font-medium text-[#56714a]">{files.length} {files.length === 1 ? "image" : "images"} selected · {bytes(files.reduce((total, item) => total + item.file.size, 0))}</p>}
      <div className="grid grid-cols-2 gap-3 sm:grid-cols-3">
        {files.map((item) => (
          <div
            key={item.key}
            className="min-w-0 overflow-hidden rounded-xl border border-[#e0e7db]"
          >
            <img src={item.preview} className="mm-image [&&]:w-full [&&]:aspect-[4/3] [&&]:object-cover [&&]:bg-[#f3f5ee] max-[600.001px]:[&&]:aspect-square" alt={item.file.name} />
            <div className="space-y-2 p-3">
              <p className="truncate text-xs">{item.file.name}</p>
              <progress
                className="h-2 w-full accent-[#65825a]"
                value={item.progress}
                max={100}
                aria-label={`${item.file.name} upload progress`}
              />
              <p className="break-words text-[11px]">{item.status}</p>
              {!busy && item.status !== "Uploaded" && (
                <div className="flex flex-wrap gap-1">
                  <button type="button"
                    className={button}
                    onClick={() => {
                      URL.revokeObjectURL(item.preview);
                      previews.current.delete(item.preview);
                      setFiles((old) => old.filter((f) => f.key !== item.key));
                    }}
                  >
                    Remove
                  </button>
                  {item.restart && (
                    <button type="button"
                      className={button}
                      onClick={() =>
                        setFiles((old) =>
                          old.map((f) =>
                            f.key === item.key
                              ? {
                                  ...f,
                                  key: crypto.randomUUID(),
                                  status: "Ready to retry",
                                  restart: false,
                                }
                              : f,
                          ),
                        )
                      }
                    >
                      Start new attempt
                    </button>
                  )}
                </div>
              )}
            </div>
          </div>
        ))}
      </div>
      {error && (
        <p
          role="alert"
          className="rounded-lg bg-red-50 p-3 text-sm text-red-800"
        >
          {error}
        </p>
      )}
      <button type="button"
        className={primary}
        disabled={
          busy || !files.length || files.every((f) => f.status === "Uploaded")
        }
        onClick={send}
      >
        <Upload size={16} />
        {busy ? "Uploading…" : "Upload selected images"}
      </button>
      <p className="text-xs text-[#77866f]">
        Images are available once uploaded. Public visibility follows the
        associated vendor, service or review's publishing settings.
      </p>
    </div>
  );
}
function MediaDetails({ id, close }) {
  const state = useMedia(`/media/${id}`),
    r = state.data;
  return (
    <MediaPreview title="Media details & history" close={close}>
      <State state={state} />
      {r && (
        <>
          {r.uploadStatus === "Ready" ? (
            <img
              className="mm-full [&&]:w-full [&&]:max-h-[65dvh] [&&]:object-contain [&&]:bg-[#f3f5ee] rounded-xl"
              src={mediaContent(r.id)}
              alt={r.fileName || "Media preview"}
            />
          ) : (
            <p className="rounded-lg bg-amber-50 p-4 text-sm">
              {r.error ||
                "This upload is still processing; no image preview is available yet."}
            </p>
          )}
          <dl className="my-5 grid grid-cols-2 gap-3 text-sm">
            <dt>File</dt>
            <dd className="break-all">{r.fileName}</dd>
            <dt>Dimensions</dt>
            <dd>
              {r.width || "Unknown"} × {r.height || "Unknown"}
            </dd>
            <dt>Storage</dt>
            <dd>{bytes(r.size)}</dd>
            <dt>Category</dt>
            <dd>
              {r.entityType} / {r.purpose}
            </dd>
            <dt>Uploaded</dt>
            <dd>{date(r.createdAt)}</dd>
            <dt>Status</dt>
            <dd>
              {r.uploadStatus}
            </dd>
            <dt>Cleanup</dt>
            <dd>{r.cleanupStatus}</dd>
          </dl>
          {r.uploader?.map((u) => (
            <p key={u.id} className="text-sm">
              Uploaded by {u.name} · {u.email}
            </p>
          ))}
          <h3 className="my-4 font-semibold">History</h3>
          {r.history?.length ? (
            r.history.map((h, i) => (
              <details key={i} className="border-t border-[#e0e7db] py-3">
                <summary>
                  {date(h.CreatedAt)} · {h.ActionType}
                </summary>
                <pre className="mt-3 whitespace-pre-wrap break-all text-xs">
                  {h.OldValue}
                  {"\n"}
                  {h.NewValue}
                </pre>
              </details>
            ))
          ) : (
            <p className="text-sm text-[#77866f]">
              No history recorded for this legacy asset.
            </p>
          )}
        </>
      )}
    </MediaPreview>
  );
}
function Confirmation({ action, close, done }) {
  const [busy, setBusy] = useState(false),
    [error, setError] = useState("");
  return (
    <MediaPreview
      title={action.title}
      close={() => {
        if (!busy) close();
      }}
    >
      <form
        className="space-y-4"
        onSubmit={async (e) => {
          e.preventDefault();
          const b = Object.fromEntries(new FormData(e.currentTarget));
          setBusy(true);
          try {
            await mediaSave(action.path, action.method, b);
            done();
          } catch (err) {
            setError(err.message);
          } finally {
            setBusy(false);
          }
        }}
      >
        <p className="text-sm text-[#77866f]">
          {action.description ||
            "This action is checked for ownership, publishing policy and retention, and recorded in the audit history."}
        </p>
        {action.rename && (
          <label className="block text-sm">
            Display file name
            <input
              className={`${input} mt-2`}
              name="fileName"
              required
              maxLength={255}
              defaultValue={action.fileName}
            />
          </label>
        )}
        {error && (
          <p role="alert" className="text-sm text-red-700">
            {error}
          </p>
        )}
        <div className="flex gap-2">
          <button type="submit" className={primary} disabled={busy}>
            {busy ? "Saving…" : "Confirm"}
          </button>
          <button
            className={button}
            type="button"
            onClick={close}
            disabled={busy}
          >
            Cancel
          </button>
        </div>
      </form>
    </MediaPreview>
  );
}
export default function MediaLibrary({
  role = "Vendor",
  fixedTarget,
  embedded = false,
  onChanged,
  disabled = false,
  purpose: fixedPurpose,
}) {
  const { user } = useAuth(),
    [params] = useSearchParams(),
    [version, setVersion] = useState(0),
    [page, setPage] = useState(1),
    [view, setView] = useState("grid"),
    [showFilters, setShowFilters] = useState(false),
    [filters, setFilters] = useState({
      q: "",
      category: fixedTarget?.entityType || params.get("category") || "",
      entityId: fixedTarget?.entityId || params.get("entityId") || "",
      vendorId: "",
      uploadStatus: "",
      from: "",
      to: "",
      deleted: "false",
      orphaned: "",
    }),
    [uploading, setUploading] = useState(null),
    [uploadType, setUploadType] = useState(
      fixedTarget?.entityType ||
        (role === "Admin"
          ? "Admin"
          : role === "Customer"
            ? "Review"
            : "Vendor"),
    ),
    [uploadEntity, setUploadEntity] = useState(fixedTarget?.entityId || ""),
    [purpose, setPurpose] = useState(
      fixedPurpose ||
        (role === "Admin" && !fixedTarget ? "General" : "Gallery"),
    ),
    [details, setDetails] = useState(null),
    [lightbox, setLightbox] = useState(null),
    [action, setAction] = useState(null),
    [notice, setNotice] = useState("");
  const filtersId = useId();
  const filterCount = Object.entries(filters).filter(([key, value]) =>
    value && !["q", "entityId"].includes(key) &&
    !(key === "category" && fixedTarget) && !(key === "deleted" && value === "false"),
  ).length;
  const clearFilters = () => {
    setFilters((old) => ({
      ...old, category: fixedTarget?.entityType || "", entityId: fixedTarget?.entityId || "",
      vendorId: "", uploadStatus: "", from: "", to: "", deleted: "false", orphaned: "",
    }));
    setPage(1);
  };
  const query = new URLSearchParams({ page: String(page) });
  for (const [k, v] of Object.entries(filters)) if (v) query.set(k, v);
  const state = useMedia(`/media?${query}`, version),
    metadata = useMedia("/media/metadata"),
    stats = useMedia(
      role === "Admin" ? "/admin/media/statistics" : null,
      version,
    );
  const refresh = () => {
    setVersion((v) => v + 1);
    setUploading(null);
    setAction(null);
    setNotice("Media library updated.");
    onChanged?.();
  };
  const choose = (key, value) => {
    setFilters((f) => ({
      ...f,
      [key]: value,
      ...(key === "category" ? { entityId: "" } : {}),
    }));
    setPage(1);
  };
  const collection = {
    Vendor: "vendors",
    Service: "services",
    Package: "packages",
    Review: "reviews",
  };
  const options = metadata.data?.[collection[uploadType]] || [];
  const currentTarget = fixedTarget || {
    entityType: uploadType,
    entityId: uploadType === "Admin" ? user?.id : uploadEntity,
  };
  const perform = (r, name) =>
    setAction({
      title: `${name[0].toUpperCase() + name.slice(1)} image`,
      path:
        name === "delete"
          ? `/media/${r.id}`
          : name === "primary"
            ? `/media/${r.id}/primary`
            : `/media/${r.id}`,
      method: name === "delete" ? "DELETE" : "PATCH",
      rename: name === "rename",
      fileName: r.fileName,
      description:
        name === "delete"
          ? "The image will be withdrawn. Storage is retained while active or historical records reference it, and cleanup runs only after retention checks."
          : undefined,
    });
  async function move(r, by) {
    try {
      const all = await mediaRequest(
        `/media?entityId=${r.entityId}&category=${r.entityType}&uploadStatus=Ready&pageSize=60`,
      );
      for (let page = 2; all.rows.length < all.total; page++) {
        const next = await mediaRequest(
          `/media?entityId=${r.entityId}&category=${r.entityType}&uploadStatus=Ready&pageSize=60&page=${page}`,
        );
        if (!next.rows.length) break;
        all.rows.push(...next.rows);
      }
      const rows = all.rows
          .filter(
            (i) =>
              i.entityType === r.entityType &&
              i.uploadStatus === "Ready" &&
              !i.deletedAt,
          )
          .sort((a, b) => a.order - b.order || a.id.localeCompare(b.id)),
        index = rows.findIndex((i) => i.id === r.id),
        next = index + by;
      if (next < 0 || next >= rows.length) return;
      [rows[index], rows[next]] = [rows[next], rows[index]];
      await mediaSave("/media/reorder", "PATCH", {
        entityType: r.entityType,
        entityId: r.entityId,
        ids: rows.map((i) => i.id),
      });
      refresh();
    } catch (err) {
      setNotice(err.message);
    }
  }
  return (
    <section className="mm-module min-w-0 text-[#354b3b] [font-family:inherit] text-[14px] leading-[1.5] [&_:focus-visible]:outline-2 [&_:focus-visible]:outline-[#6f916b] [&_:focus-visible]:outline-offset-3 space-y-5" aria-label="Media management">
      <div className={embedded ? "flex flex-wrap items-center justify-between gap-4 rounded-2xl border border-[#dfe7da] bg-white p-5 max-sm:p-4" : "flex flex-wrap items-center justify-between gap-4"}>
        <div className="flex min-w-0 items-center gap-3.5">
          {embedded && <span className="grid size-12 shrink-0 place-items-center rounded-2xl bg-[#eef4e8] text-[#56714a]"><Images size={23} strokeWidth={1.6} aria-hidden="true" /></span>}
          <div>
          {!embedded && (
            <p className="mb-2 text-xs tracking-widest text-[#8c9c81]">
              {role.toUpperCase()} / MEDIA LIBRARY
            </p>
          )}
          <h1 className={`${embedded ? "m-0! font-sans! text-lg! tracking-[-0.4px]" : "text-3xl"} font-semibold`}>
            {embedded ? "Image library" : "Your work, beautifully presented"}
          </h1>
          <p className={`${embedded ? "mt-1 max-w-sm text-xs leading-relaxed" : "mt-2 max-w-2xl text-sm"} text-[#77866f]`}>
            {role === "Admin"
              ? "Review uploads, control publication, and preserve assets used by existing bookings."
              : embedded && fixedTarget?.entityType === "Vendor"
                ? "Your logo, cover and gallery. Make a great first impression."
              : "Manage your profile, services and package galleries in one place."}
          </p>
          </div>
        </div>
        <div className={embedded ? "flex shrink-0 flex-col gap-2 max-sm:w-full" : ""}>
        <button type="button"
          className={`${primary} ${embedded ? "min-h-10 px-4 shadow-sm" : ""}`}
          disabled={disabled || metadata.loading}
          onClick={() => setUploading({})}
        >
          <ImagePlus size={17} />
          {embedded ? "Add images" : "Upload images"}
        </button>
        {embedded && <p className="text-center text-[10px] text-[#85917c]">JPEG, PNG, WebP · Up to {metadata.data?.maxMb || 5} MB</p>}
        </div>
      </div>
      {notice && (
        <p className="rounded-lg bg-[#edf5e7] p-3 text-sm" role="status">
          {notice}
        </p>
      )}
      {role === "Admin" && (
        <>
          <State state={stats} />
          {stats.data && (
            <div className="grid grid-cols-2 gap-3 lg:grid-cols-4">
              <div className={panel}>
                <p className="text-xs text-[#77866f]">Total current files</p>
                <strong className="text-2xl">
                  {stats.data.categories.reduce(
                    (n, c) => n + Number(c.count),
                    0,
                  )}
                </strong>
              </div>
              <div className={panel}>
                <p className="text-xs text-[#77866f]">Tracked storage</p>
                <strong className="text-2xl">
                  {bytes(stats.data.trackedStorageBytes)}
                </strong>
                <p className="mt-1 text-[11px] text-[#77866f]">
                  Includes retained originals; excludes unknown legacy sizes and
                  Cloudinary derivatives.
                </p>
              </div>
              <div className={panel}>
                <p className="text-xs text-[#77866f]">Failed uploads</p>
                <strong className="text-2xl">
                  {stats.data.failedUploads || 0}
                </strong>
              </div>
              <div className={panel}>
                <p className="text-xs text-[#77866f]">Cleanup queue</p>
                <strong className="text-2xl">
                  {stats.data.cleanupQueue || 0}
                </strong>
              </div>
              {stats.data.categories.map((c) => (
                <div className={panel} key={c.category}>
                  <p className="text-xs text-[#77866f]">{c.category} images</p>
                  <strong className="text-lg">{c.count}</strong>
                  <span className="ml-2 text-xs">{bytes(c.bytes)}</span>
                </div>
              ))}
            </div>
          )}
        </>
      )}
      <div className={embedded ? "rounded-2xl border border-[#e0e7db] bg-white p-3.5" : panel}>
        {embedded && (
          <div className="flex flex-wrap items-center gap-2.5">
            <label className="relative min-w-[160px] flex-1">
              <span className="sr-only">Search images</span>
              <Search size={16} aria-hidden="true" className="pointer-events-none absolute left-3 top-1/2 -translate-y-1/2 text-[#91a087]" />
              <input type="search" className={`${input} [&&]:pl-10 [&&]:text-xs [&&]:bg-[#fafbf8]`} placeholder="Search your images..." value={filters.q} onChange={(e) => choose("q", e.target.value)} maxLength={200} />
            </label>
            <button type="button" className={`${button} min-h-10 ${showFilters ? "!border-[#8ca67b] !bg-[#f0f5ec]" : ""}`} aria-expanded={showFilters} aria-controls={filtersId} onClick={() => setShowFilters((open) => !open)}>
              <SlidersHorizontal size={14} aria-hidden="true" /> Filters
              {filterCount > 0 && <span className="grid size-4 place-items-center rounded-full bg-[#36583e] text-[10px] text-white">{filterCount}</span>}
              <ChevronDown size={13} aria-hidden="true" className={showFilters ? "rotate-180" : ""} />
            </button>
            <div role="group" aria-label="Image view" className="inline-flex rounded-lg border border-[#dce5d7] bg-[#f7f9f4] p-0.5">
              {[["grid", LayoutGrid, "Grid view"], ["list", List, "List view"]].map(([mode, Icon, label]) => (
                <button key={mode} type="button" aria-label={label} aria-pressed={view === mode} title={label} onClick={() => setView(mode)} className={`grid size-8 place-items-center rounded-md ${view === mode ? "bg-white text-[#36583e] shadow-sm" : "text-[#89977e] hover:text-[#36583e]"}`}><Icon size={16} aria-hidden="true" /></button>
              ))}
            </div>
            <button type="button" className={`${button} size-10 !p-0`} aria-label="Refresh images" title="Refresh images" onClick={() => setVersion((v) => v + 1)}><RefreshCw size={15} className={state.loading ? "animate-spin" : ""} aria-hidden="true" /></button>
          </div>
        )}
        <div id={filtersId} hidden={embedded && !showFilters} className={embedded ? "mt-3.5 border-t border-[#edf0e8] pt-3.5" : ""}>
        <div className={`grid gap-3 ${embedded ? "sm:grid-cols-2" : "sm:grid-cols-2 lg:grid-cols-4"}`}>
          {!embedded && (
          <label className="text-xs">
            Search
            <input
              className={`${input} mt-1`}
              placeholder="File, vendor, service or package"
              value={filters.q}
              onChange={(e) => choose("q", e.target.value)}
              maxLength={200}
            />
          </label>
          )}
          {!fixedTarget && (
            <label className="text-xs">
              Category
              <select
                className={`${input} mt-1`}
                value={filters.category}
                onChange={(e) => choose("category", e.target.value)}
              >
                <option value="">All categories</option>
                {(role === "Customer"
                  ? ["Review"]
                  : [
                      "Vendor",
                      "Service",
                      "Package",
                      "Review",
                      ...(role === "Admin" ? ["Admin"] : []),
                    ]
                ).map((c) => (
                  <option key={c}>{c}</option>
                ))}
              </select>
            </label>
          )}
          <label className="text-xs">
            Upload state
            <select
              className={`${input} mt-1`}
              value={filters.uploadStatus}
              onChange={(e) => choose("uploadStatus", e.target.value)}
            >
              <option value="">All uploads</option>
              {["Ready", "Uploading", "Failed"].map((s) => (
                <option key={s}>{s}</option>
              ))}
            </select>
          </label>
          <label className="text-xs">
            From
            <input
              className={`${input} mt-1`}
              type="date"
              value={filters.from}
              onChange={(e) => choose("from", e.target.value)}
            />
          </label>
          <label className="text-xs">
            Through
            <input
              className={`${input} mt-1`}
              type="date"
              value={filters.to}
              onChange={(e) => choose("to", e.target.value)}
            />
          </label>
          {role === "Admin" && (
            <>
              <label className="text-xs">
                Vendor
                <select
                  className={`${input} mt-1`}
                  value={filters.vendorId}
                  onChange={(e) => choose("vendorId", e.target.value)}
                >
                  <option value="">All vendors</option>
                  {metadata.data?.vendors.map((v) => (
                    <option key={v.id} value={v.id}>
                      {v.name}
                    </option>
                  ))}
                </select>
              </label>
              <label className="text-xs">
                Retention view
                <select
                  className={`${input} mt-1`}
                  value={filters.deleted}
                  onChange={(e) => choose("deleted", e.target.value)}
                >
                  <option value="false">Current records</option>
                  <option value="true">Withdrawn / retained</option>
                </select>
              </label>
              <label className="text-xs">
                References
                <select
                  className={`${input} mt-1`}
                  value={filters.orphaned}
                  onChange={(e) => choose("orphaned", e.target.value)}
                >
                  <option value="">All entities</option>
                  <option value="true">Missing owning entity</option>
                </select>
              </label>
            </>
          )}
        </div>
        {embedded && filterCount > 0 && <button type="button" className="mt-3 text-xs font-medium text-[#56714a] underline underline-offset-4" onClick={clearFilters}>Clear filters</button>}
        </div>
        {!embedded && <div className="mt-4 flex gap-2">
          <button type="button"
            className={button}
            onClick={() => setView(view === "grid" ? "list" : "grid")}
          >
            <Images size={14} />
            {view === "grid" ? "List view" : "Grid view"}
          </button>
          <button type="button" className={button} onClick={() => setVersion((v) => v + 1)}>
            <RefreshCw size={14} />
            Refresh
          </button>
        </div>}
      </div>
      {embedded && state.data && (
        <div className="flex flex-wrap items-center justify-between gap-2 px-0.5">
          <p className="text-xs font-semibold text-[#40563c]">{state.data.total} {state.data.total === 1 ? "image" : "images"}{filters.q || filterCount ? " found" : " in your library"}</p>
          <p className="text-[11px] text-[#849078]">Select an image to preview</p>
        </div>
      )}
      <State state={state} />
      {state.data?.rows.length === 0 && (
        <div className={`${panel} py-12 text-center`}>
          <Images size={36} className="mx-auto mb-4 text-[#94a589]" />
          <h2 className="text-lg font-semibold">
            A little space for your best work
          </h2>
          <p className="mt-2 text-sm text-[#77866f]">
            No media matches your selection. Upload an image or adjust the
            filters.
          </p>
          <button
            type="button"
            className={`${primary} mt-5 min-h-11`}
            disabled={disabled || metadata.loading}
            onClick={() => setUploading({})}
          >
            <ImagePlus size={17} aria-hidden="true" />
            Add images
          </button>
        </div>
      )}
      <div
        className={
          view === "grid"
            ? embedded ? "grid grid-cols-[repeat(auto-fill,minmax(min(100%,220px),1fr))] gap-4" : "grid gap-4 sm:grid-cols-2 xl:grid-cols-3"
            : "grid gap-4"
        }
      >
        {state.data?.rows.map((r, index) => (
          <article
            key={r.id}
            className={`min-w-0 overflow-hidden rounded-2xl border border-[#e0e7db] bg-white transition-shadow hover:shadow-[0_6px_20px_#233c2b0a] ${view === "list" ? "sm:grid sm:grid-cols-[180px_minmax(0,1fr)]" : ""}`}
          >
            <button type="button"
              className="group relative block w-full overflow-hidden text-left disabled:cursor-default"
              onClick={() => setLightbox(index)}
              disabled={r.uploadStatus !== "Ready" || !!r.deletedAt}
              aria-label={`Preview ${r.fileName}`}
            >
              {r.uploadStatus === "Ready" && !r.deletedAt ? (
                <img
                  src={r.thumbnail}
                  className={`mm-image [&&]:w-full [&&]:aspect-[4/3] [&&]:bg-[#f3f5ee] ${r.purpose === "Logo" ? "[&&]:object-contain [&&]:p-5" : "[&&]:object-cover"}`}
                  alt={r.fileName || "Uploaded image"}
                  loading="lazy"
                />
              ) : (
                <div className="mm-image [&&]:w-full [&&]:aspect-[4/3] [&&]:object-cover [&&]:bg-[#f3f5ee] max-[600.001px]:[&&]:aspect-square flex items-center justify-center">
                  <Info size={28} />
                </div>
              )}
              {embedded && <span className="pointer-events-none absolute left-3 top-3 rounded-md bg-white/95 px-2 py-1 text-[10px] font-medium text-[#4d6543] shadow-sm">{r.purpose || r.entityType}</span>}
              {embedded && r.primary && <span className="pointer-events-none absolute bottom-3 left-3 inline-flex items-center gap-1 rounded-md bg-[#36583e] px-2 py-1 text-[10px] font-medium text-white"><Star size={10} fill="currentColor" aria-hidden="true" /> Primary image</span>}
              {embedded && r.uploadStatus === "Ready" && !r.deletedAt && <span className="pointer-events-none absolute bottom-3 right-3 grid size-7 place-items-center rounded-full bg-white/95 text-[#4d6543] opacity-0 shadow-sm transition-opacity group-hover:opacity-100 group-focus-visible:opacity-100"><Search size={13} aria-hidden="true" /></span>}
            </button>
            <div className="space-y-3 p-4">
              <div className="flex flex-wrap gap-2">
                <Badge>{r.entityType}</Badge>
                {r.deletedAt && <Badge>Retained</Badge>}
                {r.uploadStatus !== "Ready" && <Badge>{r.uploadStatus}</Badge>}
                {r.primary && !embedded && <Badge>Primary</Badge>}
              </div>
              <h2 className="truncate text-sm font-semibold" title={r.fileName}>
                {r.fileName || "Legacy image"}
              </h2>
              <p className="text-xs text-[#77866f]">
                {r.vendor || r.service || r.package || r.purpose} ·{" "}
                {bytes(r.size)}{!embedded && <> · {date(r.createdAt)}</>}
              </p>
              {r.orphaned && (
                <p className="text-xs text-amber-800">
                  Owning entity is missing. Cleanup still checks historical
                  references.
                </p>
              )}
              {r.error && <p className="text-xs text-red-700">{r.error}</p>}
              <div className="flex flex-wrap gap-2">
                <button type="button" className={button} onClick={() => setDetails(r.id)}>
                  <Info size={13} />
                  Details
                </button>
                {!r.deletedAt && r.uploadStatus === "Ready" && (
                  <>
                    <button type="button"
                      className={button}
                      disabled={disabled || !!r.primary}
                      onClick={() => perform(r, "primary")}
                    >
                      {r.primary ? <Check size={13} /> : <Star size={13} />}
                      {r.primary ? "Primary" : "Set primary"}
                    </button>
                    <details open={embedded ? undefined : true} className={embedded ? "basis-full rounded-lg border border-[#e7ecdf] text-xs" : "contents"}>
                      <summary className={embedded ? "cursor-pointer px-3 py-2 text-[#6c7f5e]" : "hidden"}>More actions</summary>
                      <div className={embedded ? "flex flex-wrap gap-2 border-t border-[#e7ecdf] p-2" : "flex flex-wrap gap-2"}>
                    <button type="button"
                      className={button}
                      disabled={disabled}
                      onClick={() => {
                        setUploadType(r.entityType);
                        setUploadEntity(r.entityId);
                        setPurpose(r.purpose);
                        setUploading({
                          replaceId: r.id,
                          target: {
                            entityType: r.entityType,
                            entityId: r.entityId,
                          },
                        });
                      }}
                    >
                      Replace
                    </button>
                    <button type="button"
                      className={button}
                      disabled={disabled}
                      onClick={() => perform(r, "rename")}
                    >
                      Rename
                    </button>
                    <button type="button"
                      className={button}
                      disabled={disabled}
                      onClick={() => move(r, -1)}
                      aria-label="Move image earlier"
                    >
                      <ArrowLeft size={13} />
                    </button>
                    <button type="button"
                      className={button}
                      disabled={disabled}
                      onClick={() => move(r, 1)}
                      aria-label="Move image later"
                    >
                      <ArrowRight size={13} />
                    </button>
                    {!r.deletedAt && (
                      <button type="button" className={`${button} !text-red-700`} disabled={disabled} onClick={() => perform(r, "delete")}><Trash2 size={13} /> Delete</button>
                    )}
                      </div>
                    </details>
                  </>
                )}
                {!r.deletedAt && r.uploadStatus !== "Ready" && (
                  <button type="button"
                    className={`${button} !text-red-700`}
                    disabled={disabled}
                    onClick={() => perform(r, "delete")}
                  >
                    <Trash2 size={13} />
                    Delete
                  </button>
                )}
              </div>
            </div>
          </article>
        ))}
      </div>
      {state.data && state.data.total > state.data.pageSize && (
        <nav className="flex items-center gap-3" aria-label="Media pages">
          <button type="button"
            className={button}
            disabled={page <= 1}
            onClick={() => setPage(page - 1)}
          >
            Previous
          </button>
          <span className="text-xs">
            Page {page} of {Math.ceil(state.data.total / state.data.pageSize)}
          </span>
          <button type="button"
            className={button}
            disabled={page * state.data.pageSize >= state.data.total}
            onClick={() => setPage(page + 1)}
          >
            Next
          </button>
        </nav>
      )}
      {uploading && (
        <MediaPreview
          title={uploading.replaceId ? "Replace image" : "Upload images"}
          close={() => setUploading(null)}
        >
          {!fixedTarget && !uploading.target && (
            <div className="mb-5 grid gap-3 sm:grid-cols-2">
              <label className="text-sm">
                Category
                <select
                  className={`${input} mt-1`}
                  value={uploadType}
                  onChange={(e) => {
                    setUploadType(e.target.value);
                    setUploadEntity("");
                    setPurpose(
                      e.target.value === "Admin" ? "General" : "Gallery",
                    );
                  }}
                >
                  {(role === "Admin"
                    ? ["Admin", "Vendor", "Service", "Package"]
                    : role === "Customer"
                      ? ["Review"]
                      : ["Vendor", "Service", "Package"]
                  ).map((t) => (
                    <option key={t}>{t}</option>
                  ))}
                </select>
              </label>
              {uploadType !== "Admin" && (
                <label className="text-sm">
                  Associated {uploadType.toLowerCase()}
                  <select
                    className={`${input} mt-1`}
                    value={uploadEntity}
                    onChange={(e) => setUploadEntity(e.target.value)}
                  >
                    <option value="">Choose an owner</option>
                    {options.map((o) => (
                      <option key={o.id} value={o.id}>
                        {o.name}
                      </option>
                    ))}
                  </select>
                </label>
              )}
            </div>
          )}
          {!fixedPurpose && uploadType !== "Review" && (
            <label className="mb-5 block text-sm">
              Image purpose
              <select
                className={`${input} mt-1`}
                value={purpose}
                onChange={(e) => setPurpose(e.target.value)}
              >
                {(uploadType === "Vendor"
                  ? ["Logo", "Cover", "Gallery", "Portfolio", "Office", "Team"]
                  : uploadType === "Admin"
                    ? ["Banner", "Category", "Promotion", "General"]
                    : ["Cover", "Gallery", "Portfolio"]
                ).map((p) => (
                  <option key={p}>{p}</option>
                ))}
              </select>
            </label>
          )}
          {uploadType === "Admin" && (
            <p className="mb-4 rounded-lg bg-amber-50 p-3 text-sm text-amber-900">
              Platform uploads are stored in the library. They do not replace
              Home Page banners or other existing assets.
            </p>
          )}
          <MediaUploader
            key={`${uploadType}:${uploading.replaceId || ""}`}
            target={uploading.target || currentTarget}
            purpose={fixedPurpose || purpose}
            replaceId={uploading.replaceId}
            maxMb={uploadType === "Review" ? 2 : metadata.data?.maxMb || 5}
            done={refresh}
          />
        </MediaPreview>
      )}
      {details && <MediaDetails id={details} close={() => setDetails(null)} />}{" "}
      {lightbox !== null && state.data?.rows[lightbox] && (
        <ImageLightbox
          images={state.data.rows}
          index={lightbox}
          close={() => setLightbox(null)}
        />
      )}{" "}
      {action && (
        <Confirmation
          action={action}
          close={() => setAction(null)}
          done={refresh}
        />
      )}{" "}
      {!embedded && role === "Customer" && (
        <Link className={button} to="/customer/reviews">
          Back to your reviews
        </Link>
      )}
    </section>
  );
}
