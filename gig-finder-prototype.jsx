import React, { useState, useMemo, useEffect, useCallback } from "react";
import { Search, MapPin, Music2, Ticket, ExternalLink, X, ChevronLeft, ChevronRight } from "lucide-react";

// ---- Placeholder data --------------------------------------------------
// This is illustrative mock data only, not live listings. Shape mirrors
// what would come back from ticket seller feeds (Ticketmaster / Skiddle /
// Twickets etc) once wired up: band, venue, town, date, genre, price,
// source, and an outbound link (affiliate link slot).
const GENRES = ["All", "Metal", "Rock", "Alt"];

const MOCK_GIGS = [
  { id: 1, band: "Iron Wolves", venue: "The Underworld", town: "London", date: "2026-08-14", genre: "Metal", price: 24.5, source: "Ticketmaster" },
  { id: 2, band: "Static Horizon", venue: "O2 Academy", town: "Leeds", date: "2026-08-21", genre: "Rock", price: 19.0, source: "Skiddle" },
  { id: 3, band: "Concrete Halo", venue: "Rock City", town: "Nottingham", date: "2026-08-22", genre: "Alt", price: 16.5, source: "Twickets" },
  { id: 4, band: "Iron Wolves", venue: "Manchester Academy", town: "Manchester", date: "2026-08-28", genre: "Metal", price: 27.0, source: "Ticketmaster" },
  { id: 5, band: "Ashen Fields", venue: "The Fleece", town: "Bristol", date: "2026-09-02", genre: "Metal", price: 21.0, source: "Skiddle" },
  { id: 6, band: "Paper Wolves", venue: "The Garage", town: "Glasgow", date: "2026-09-05", genre: "Alt", price: 18.0, source: "Twickets" },
  { id: 7, band: "Static Horizon", venue: "The Cluny", town: "Newcastle", date: "2026-09-11", genre: "Rock", price: 17.5, source: "Ticketmaster" },
  { id: 8, band: "Voltage Coffin", venue: "Corporation", town: "Sheffield", date: "2026-09-14", genre: "Metal", price: 23.0, source: "Skiddle" },
];

const SOURCE_STYLE = {
  Ticketmaster: "text-[#ffb703]",
  Skiddle: "text-[#ffb703]",
  Twickets: "text-[#ffb703]",
};

function formatDate(iso) {
  const d = new Date(iso);
  return d.toLocaleDateString("en-GB", { day: "2-digit", month: "short", year: "numeric" });
}

function TicketStub({ gig }) {
  return (
    <div className="relative rounded-md overflow-hidden bg-[#1c1d22] border border-[#2c2d34] flex">
      {/* main body */}
      <div className="flex-1 p-5">
        <div className="flex items-center justify-between mb-2">
          <span className="text-xs tracking-widest uppercase font-mono text-[#9a97a3]">
            {gig.genre}
          </span>
          <span className="text-xs font-mono text-[#9a97a3]">#{String(gig.id).padStart(4, "0")}</span>
        </div>
        <h3 className="font-display text-2xl leading-none text-[#f5f4f2] tracking-wide mb-1">
          {gig.band}
        </h3>
        <div className="flex items-center gap-1.5 text-sm text-[#c4c1cc] mb-0.5">
          <MapPin size={14} className="shrink-0" />
          <span>{gig.venue}, {gig.town}</span>
        </div>
        <div className="text-sm font-mono text-[#c4c1cc]">{formatDate(gig.date)}</div>
      </div>

      {/* perforation */}
      <div className="relative w-0 flex flex-col items-center">
        <div className="absolute -top-3 -left-3 w-6 h-6 rounded-full bg-[#0e0f12]" />
        <div className="absolute -bottom-3 -left-3 w-6 h-6 rounded-full bg-[#0e0f12]" />
        <div className="h-full border-l-2 border-dashed border-[#3a3b42]" />
      </div>

      {/* stub / CTA */}
      <div className="w-32 shrink-0 p-4 flex flex-col items-center justify-center gap-2 bg-[#17181c]">
        <span className="font-display text-xl text-[#ef2f5b]">£{gig.price.toFixed(2)}</span>
        <span className={`text-[10px] font-mono uppercase tracking-wide ${SOURCE_STYLE[gig.source]}`}>
          {gig.source}
        </span>
        <a
          href="#"
          className="mt-1 inline-flex items-center gap-1 text-xs font-semibold text-[#f5f4f2] bg-[#ef2f5b] hover:bg-[#ff3f6b] transition-colors rounded px-2.5 py-1.5"
          onClick={(e) => e.preventDefault()}
        >
          Tickets <ExternalLink size={12} />
        </a>
      </div>
    </div>
  );
}

// Base URL for the backend API in the full repo version (this standalone
// preview file inlines everything and falls back to mock data instead).
const API_BASE_URL = "http://localhost:8000";

const ADS = [
  {
    "id": "ad-slot-1",
    "sponsor": "Placeholder Sponsor",
    "headline": "Your ad here",
    "subtext": "Reach metal, rock and alt gig-goers across the UK.",
    "cta_label": "Learn more",
    "cta_url": "#",
    "accent": "#ffb703"
  },
  {
    "id": "ad-slot-2",
    "sponsor": "Placeholder Sponsor",
    "headline": "Your ad here",
    "subtext": "Reach metal, rock and alt gig-goers across the UK.",
    "cta_label": "Learn more",
    "cta_url": "#",
    "accent": "#ef2f5b"
  },
  {
    "id": "ad-slot-3",
    "sponsor": "Placeholder Sponsor",
    "headline": "Your ad here",
    "subtext": "Reach metal, rock and alt gig-goers across the UK.",
    "cta_label": "Learn more",
    "cta_url": "#",
    "accent": "#9a97a3"
  }
];

/**
 * Ad carousel. Slots come from ads.json - add, remove or reorder entries
 * there and this picks them up automatically, no code changes needed.
 * Each slot: { id, sponsor, headline, subtext, cta_label, cta_url, accent }
 */
function AdCarousel({ ads, intervalMs = 6000 }) {
  const [index, setIndex] = useState(0);
  const [paused, setPaused] = useState(false);

  const next = useCallback(() => {
    setIndex((i) => (ads.length ? (i + 1) % ads.length : 0));
  }, [ads.length]);

  const prev = useCallback(() => {
    setIndex((i) => (ads.length ? (i - 1 + ads.length) % ads.length : 0));
  }, [ads.length]);

  useEffect(() => {
    if (paused || ads.length <= 1) return;
    const timer = setInterval(next, intervalMs);
    return () => clearInterval(timer);
  }, [paused, next, intervalMs, ads.length]);

  if (!ads || ads.length === 0) return null;

  const ad = ads[index];

  return (
    <div
      className="relative rounded-md border border-[#2c2d34] bg-[#1c1d22] overflow-hidden"
      onMouseEnter={() => setPaused(true)}
      onMouseLeave={() => setPaused(false)}
    >
      {/* disclosure tag */}
      <span className="absolute top-3 left-3 z-10 text-[9px] font-mono uppercase tracking-widest text-[#6f6d78] bg-[#121317]/80 px-1.5 py-0.5 rounded">
        Ad
      </span>

      <a
        href={ad.cta_url}
        onClick={(e) => e.preventDefault()}
        className="block px-8 py-6 md:py-8"
      >
        <div className="flex items-center justify-between gap-6">
          <div>
            <span
              className="text-[10px] font-mono uppercase tracking-widest"
              style={{ color: ad.accent }}
            >
              {ad.sponsor}
            </span>
            <h3 className="font-display text-3xl md:text-4xl tracking-wide text-[#f5f4f2] mt-1 leading-none">
              {ad.headline}
            </h3>
            <p className="font-body text-sm text-[#9a97a3] mt-2 max-w-md">
              {ad.subtext}
            </p>
          </div>
          <span
            className="hidden md:inline-flex shrink-0 items-center text-xs font-semibold text-[#121317] rounded px-3 py-2"
            style={{ backgroundColor: ad.accent }}
          >
            {ad.cta_label}
          </span>
        </div>
      </a>

      {ads.length > 1 && (
        <>
          <button
            aria-label="Previous ad"
            onClick={prev}
            className="absolute left-1 top-1/2 -translate-y-1/2 p-1.5 rounded-full text-[#9a97a3] hover:text-[#f5f4f2] hover:bg-[#2c2d34]"
          >
            <ChevronLeft size={16} />
          </button>
          <button
            aria-label="Next ad"
            onClick={next}
            className="absolute right-1 top-1/2 -translate-y-1/2 p-1.5 rounded-full text-[#9a97a3] hover:text-[#f5f4f2] hover:bg-[#2c2d34]"
          >
            <ChevronRight size={16} />
          </button>
          <div className="absolute bottom-2 left-1/2 -translate-x-1/2 flex gap-1.5">
            {ads.map((_, i) => (
              <button
                key={i}
                aria-label={`Go to ad ${i + 1}`}
                onClick={() => setIndex(i)}
                className={`w-1.5 h-1.5 rounded-full transition-colors ${
                  i === index ? "bg-[#f5f4f2]" : "bg-[#3a3b42]"
                }`}
              />
            ))}
          </div>
        </>
      )}
    </div>
  );
}


export default function GigFinder() {
  const [town, setTown] = useState("");
  const [band, setBand] = useState("");
  const [genre, setGenre] = useState("All");
  const [gigs, setGigs] = useState(MOCK_GIGS);
  const [usingFallback, setUsingFallback] = useState(false);
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    const controller = new AbortController();
    setLoading(true);

    const params = new URLSearchParams();
    if (town) params.set("town", town);
    if (band) params.set("band", band);
    if (genre !== "All") params.set("genre", genre);

    fetch(`${API_BASE_URL}/api/gigs?${params.toString()}`, { signal: controller.signal })
      .then((res) => {
        if (!res.ok) throw new Error(`API returned ${res.status}`);
        return res.json();
      })
      .then((data) => {
        setGigs(data.results ?? []);
        setUsingFallback(false);
      })
      .catch((err) => {
        if (err.name === "AbortError") return;
        // API not reachable (e.g. local preview with no backend running) -
        // fall back to mock data, filtered client-side, rather than showing
        // a dead page.
        const filtered = MOCK_GIGS.filter((g) => {
          const matchesTown = !town || g.town.toLowerCase().includes(town.trim().toLowerCase());
          const matchesBand = !band || g.band.toLowerCase().includes(band.trim().toLowerCase());
          const matchesGenre = genre === "All" || g.genre === genre;
          return matchesTown && matchesBand && matchesGenre;
        });
        setGigs(filtered);
        setUsingFallback(true);
      })
      .finally(() => setLoading(false));

    return () => controller.abort();
  }, [town, band, genre]);

  const results = useMemo(() => {
    return [...gigs].sort((a, b) => new Date(a.date) - new Date(b.date));
  }, [gigs]);

  const hasFilters = town || band || genre !== "All";

  return (
    <div className="min-h-screen bg-[#121317] text-[#f5f4f2]">
      <style>{`
        @import url('https://fonts.googleapis.com/css2?family=Bebas+Neue&family=Space+Mono:wght@400;700&family=Inter:wght@400;500;600&display=swap');
        .font-display { font-family: 'Bebas Neue', sans-serif; }
        .font-mono { font-family: 'Space Mono', monospace; }
        body, .font-body { font-family: 'Inter', sans-serif; }
      `}</style>

      {/* Hero */}
      <header className="relative border-b border-[#2c2d34] px-6 pt-16 pb-10 overflow-hidden">
        <div
          className="absolute top-6 left-6 rotate-[-4deg] bg-[#ffb703] text-[#121317] text-xs font-mono font-bold uppercase tracking-widest px-3 py-1"
        >
          UK Gigs · Aggregated Daily
        </div>
        <h1 className="font-display text-6xl md:text-8xl tracking-wide leading-[0.85] mt-10">
          FIND YOUR<br />
          <span className="text-[#ef2f5b]">NEXT GIG</span>
        </h1>
        <p className="font-body text-[#9a97a3] mt-4 max-w-md text-sm">
          Metal, rock and alt shows across the UK, pulled from Ticketmaster, Skiddle,
          Twickets and other legit sellers &mdash; one search, no tab juggling.
        </p>

        {/* Search bar */}
        <div className="mt-8 flex flex-col md:flex-row gap-3 max-w-3xl">
          <div className="flex-1 flex items-center gap-2 bg-[#1c1d22] border border-[#2c2d34] rounded px-3 py-2.5">
            <MapPin size={16} className="text-[#9a97a3]" />
            <input
              value={town}
              onChange={(e) => setTown(e.target.value)}
              placeholder="Town or city"
              className="bg-transparent outline-none text-sm font-body w-full placeholder:text-[#6f6d78]"
            />
          </div>
          <div className="flex-1 flex items-center gap-2 bg-[#1c1d22] border border-[#2c2d34] rounded px-3 py-2.5">
            <Music2 size={16} className="text-[#9a97a3]" />
            <input
              value={band}
              onChange={(e) => setBand(e.target.value)}
              placeholder="Band"
              className="bg-transparent outline-none text-sm font-body w-full placeholder:text-[#6f6d78]"
            />
          </div>
          <div className="flex items-center gap-2 bg-[#1c1d22] border border-[#2c2d34] rounded px-3 py-2.5">
            <Search size={16} className="text-[#9a97a3]" />
          </div>
        </div>

        {/* Genre toggle */}
        <div className="mt-4 flex gap-2">
          {GENRES.map((g) => (
            <button
              key={g}
              onClick={() => setGenre(g)}
              className={`text-xs font-mono uppercase tracking-wide px-3 py-1.5 rounded border transition-colors ${
                genre === g
                  ? "bg-[#ef2f5b] border-[#ef2f5b] text-white"
                  : "border-[#2c2d34] text-[#9a97a3] hover:border-[#ef2f5b]"
              }`}
            >
              {g}
            </button>
          ))}
        </div>
      </header>

      {/* Results */}
      <main className="px-6 py-10 max-w-4xl mx-auto">
        <div className="mb-8">
          <AdCarousel ads={ADS} />
        </div>

        <div className="flex items-center justify-between mb-5">
          <span className="font-mono text-xs uppercase tracking-widest text-[#9a97a3]">
            {results.length} {results.length === 1 ? "gig" : "gigs"} found
          </span>
          {hasFilters && (
            <button
              onClick={() => { setTown(""); setBand(""); setGenre("All"); }}
              className="flex items-center gap-1 text-xs font-mono text-[#9a97a3] hover:text-[#ef2f5b]"
            >
              <X size={12} /> clear filters
            </button>
          )}
        </div>

        <div className="grid gap-4">
          {results.map((gig) => (
            <TicketStub key={gig.id} gig={gig} />
          ))}
          {results.length === 0 && (
            <div className="text-center py-16 text-[#6f6d78] font-body text-sm">
              <Ticket size={28} className="mx-auto mb-3 opacity-40" />
              Nothing matches that search yet &mdash; try a different town, band or genre.
            </div>
          )}
        </div>
      </main>

      <footer className="px-6 py-8 border-t border-[#2c2d34] text-center">
        <p className="font-mono text-[10px] uppercase tracking-widest text-[#6f6d78]">
          {loading
            ? "Searching…"
            : usingFallback
            ? "Backend unreachable — showing sample data"
            : "Listings sourced from official sellers via live feeds"}
        </p>
      </footer>
    </div>
  );
}
