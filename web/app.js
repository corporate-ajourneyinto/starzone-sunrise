// starzone presented by Sunrise — Interactive Festival Companion Web-App

const STORAGE_KEY = "starzone_web_state_v1";
const SAVED_ARTICLES_KEY = "starzone_web_saved_articles_v1";

function defaultAppState() {
  return {
    xp: 1420,
    coins: 195,
    cashlessBalance: 64.5,
    secretUnlocked: false,
    ghostMode: false,
    weatherAlert: false,
    selectedStageId: "mainstage",
    checkedInStages: ["mainstage", "seebuehne"],
    mapToggles: { heatmap: true, accessible: false, friends: true, pins: true },
    lineupDay: "Alle",
    questCategory: "Alle",
    stages: [
      { id: "mainstage", name: "Nordstern Hauptbühne", subtitle: "Open-Air Arena · Headliner & Indie", crowd: 86, label: "Sehr voll", currentAct: "Kraftklub Kollektiv", nextAct: "Mira Vance (21:30)", walk: 6, x: 26, y: 34, secret: false, color: "#DA291C", hint: "Hohe Auslastung — rechte Tribüne oder Seebühne (42 %) nutzen." },
      { id: "seebuehne", name: "Seebühne West", subtitle: "Uferterrasse · Electronic & Ambient", crowd: 42, label: "Ruhig", currentAct: "Klara & The Waves", nextAct: "Nachtfrequenz (20:45)", walk: 9, x: 69, y: 28, secret: false, color: "#008187", hint: null },
      { id: "zeltbuehne", name: "Zirkuszelt Ost", subtitle: "Überdacht · Hip-Hop, Brass & Funk", crowd: 68, label: "Lebhaft", currentAct: "Betonpoeten Live", nextAct: "Tarek Echo (21:00)", walk: 5, x: 54, y: 66, secret: false, color: "#EF7C3C", hint: null },
      { id: "waldlichtung", name: "Waldlichtung (Secret Stage)", subtitle: "Versteckt im Kiefernwald · Intime Sets", crowd: 54, label: "Lebhaft", currentAct: "??? Surprise DJ Set", nextAct: "Solis Acoustic (22:15)", walk: 12, x: 84, y: 72, secret: true, color: "#5F5955", hint: "Geheimtipp für Insider!" },
    ],
    pois: [
      { id: "wc-1", icon: "🚻", name: "Sanitär Nord (Barrierefrei)", wait: 4, x: 17, y: 55 },
      { id: "drinks-1", icon: "🍹", name: "Getränkebar Hauptplatz", wait: 9, x: 39, y: 46 },
      { id: "food-1", icon: "🍜", name: "Foodtruck-Platz", wait: 11, x: 44, y: 81 },
      { id: "water-1", icon: "💧", name: "Trinkwasser-Station See", wait: 1, x: 62, y: 43 },
      { id: "lounge-1", icon: "✨", name: "starzone Hospitality Lounge", wait: 2, x: 23, y: 47 },
      { id: "firstaid-1", icon: "⛑️", name: "Erste Hilfe & Sanitäter", wait: 0, x: 34, y: 72 },
    ],
    lineup: [
      { id: "act-1", artist: "Kraftklub Kollektiv", genre: "Indie-Rock", day: "Freitag", time: "19:30–20:45", stageId: "mainstage", fav: true },
      { id: "act-2", artist: "Klara & The Waves", genre: "Dream-Pop", day: "Freitag", time: "19:45–20:50", stageId: "seebuehne", fav: true },
      { id: "act-3", artist: "Betonpoeten Live", genre: "Hip-Hop", day: "Freitag", time: "20:15–21:15", stageId: "zeltbuehne", fav: false },
      { id: "act-4", artist: "Mira Vance", genre: "Electro-Pop", day: "Freitag", time: "21:30–23:00", stageId: "mainstage", fav: true },
      { id: "act-5", artist: "Nachtfrequenz", genre: "Melodic Techno", day: "Samstag", time: "20:45–22:15", stageId: "seebuehne", fav: false },
      { id: "act-6", artist: "Tarek Echo", genre: "Soul & Funk", day: "Samstag", time: "21:00–22:15", stageId: "zeltbuehne", fav: true },
      { id: "act-7", artist: "Solis Acoustic (Secret)", genre: "Indie-Folk", day: "Samstag", time: "22:15–23:30", stageId: "waldlichtung", fav: false },
      { id: "act-8", artist: "Veloce & Orchester", genre: "Neo-Klassik / Electro", day: "Sonntag", time: "20:00–21:45", stageId: "mainstage", fav: true },
    ],
    quests: [
      { id: "q-stages", title: "Besuche 3 verschiedene Bühnen", desc: "Checke per Karte an drei Bühnen ein.", cat: "Tages-Quest", xp: 150, coins: 40, progress: 2, target: 3, done: false },
      { id: "q-food", title: "Geheimcode am Foodtruck-Platz", desc: "Gib das Codewort „BASILIKUM“ bei der AR-Schnitzeljagd ein.", cat: "Tages-Quest", xp: 200, coins: 60, progress: 0, target: 1, done: false },
      { id: "q-crew", title: "Crew-Check-in vor der Hauptbühne", desc: "Mit 3–6 Freunden gemeinsam ein Konzert besuchen.", cat: "Crew", xp: 300, coins: 90, progress: 2, target: 3, done: false },
      { id: "q-eco", title: "ÖV- & Mehrwegbecher-Challenge", desc: "4 Mehrwegbecher zurückbringen & per Zug/Shuttle anreisen.", cat: "Crew", xp: 240, coins: 75, progress: 3, target: 4, done: false },
      { id: "q-vet", title: "starzone Festival-Pass 2024–2026", desc: "Dritte Festival-Ausgabe in Folge — Veteran-Status freigeschaltet.", cat: "Saison", xp: 450, coins: 120, progress: 1, target: 1, done: true },
    ],
    bingo: [
      { id: "b1", label: "Becher fliegt in die Luft", hint: "Drop Hauptbühne", done: true },
      { id: "b2", label: "Laute Zugabe-Rufe", hint: "20 Sek. Chor", done: true },
      { id: "b3", label: "Sonnenuntergangs-Chor", hint: "Refrain mitsingen", done: false },
      { id: "b4", label: "Fantasie-Kostüm gesichtet", hint: "Flügel oder Dino", done: false },
      { id: "b5", label: "High-Five mit Fremden", hint: "Seebühne", done: true },
      { id: "b6", label: "Crowdsurfing-Moment", hint: "Front of Stage", done: false },
      { id: "b7", label: "Wasserstation genutzt", hint: "Flasche auffüllen", done: false },
      { id: "b8", label: "Secret Stage gefunden", hint: "Kiefernwald", done: false },
      { id: "b9", label: "Akustik-Gänsehaut", hint: "Handylampen an", done: false },
    ],
    posts: [
      { id: "p1", author: "Maja K.", handle: "@maja_zh", stage: "Nordstern Hauptbühne", time: "vor 6 Min.", text: "Bläser-Sektion von Kraftklub Kollektiv reißt gerade komplett ab! Rechts an der Tribüne noch super Platz.", likes: 24, liked: false },
      { id: "p2", author: "Jonas B.", handle: "@jonas_beats", stage: "Seebühne West", time: "vor 14 Min.", text: "Sonnenuntergang über dem Wasser + Klara & The Waves = pure Gänsehaut ✨", likes: 19, liked: true },
    ],
    crew: [
      { name: "Maja", status: "Vor Nordstern Hauptbühne", x: 31, y: 40 },
      { name: "Jonas", status: "Seebühne West · Ufer", x: 64, y: 34 },
      { name: "Lina", status: "starzone Lounge", x: 25, y: 50 },
    ],
    passes: [
      { id: "w1", type: "Festival-Pass", title: "starzone 3-Tage VIP Fastlane", code: "STZ-2026-VIP-8841", redeemed: false },
      { id: "w2", type: "Coupon", title: "2-für-1 Cold Brew · starzone Lounge", code: "STZ-LOUNGE-BREW-26", redeemed: false },
      { id: "w3", type: "Fast-Charger", title: "Powerbank-Slot reserviert", code: "STZ-PWR-SLOT-14", redeemed: true },
    ],
    votings: [
      {
        id: "v1",
        question: "Welche Zugabe soll Mira Vance heute spielen?",
        votedId: null,
        options: [
          { id: "o1", label: "Neonregen (Extended)", votes: 142 },
          { id: "o2", label: "Mitternachtszug (Acoustic)", votes: 98 },
          { id: "o3", label: "Puls 128 (Club Edit)", votes: 116 },
        ],
      },
    ],
    rewards: [
      { id: "r1", title: "Getränkegutschein (0,5 l)", cost: 80, desc: "Sofort als QR-Coupon einlösbar" },
      { id: "r2", title: "25 % Merch-Voucher", cost: 120, desc: "Für Shirts, Hoodies & Extras" },
      { id: "r3", title: "starzone Lounge Upgrade", cost: 160, desc: "Fastlane & Terrasse mit Bühnenblick" },
    ],
  };
}

let state = loadState();
let articles = [];
let fetchedAtLabel = "starzone.ch";
let savedArticleIds = loadSavedArticles();
let festivalFilter = "Alle";
let festivalSearch = "";
let activeModalArticleId = null;

function loadState() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    if (raw) return { ...defaultAppState(), ...JSON.parse(raw) };
  } catch (_) {}
  return defaultAppState();
}

function saveState() {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(state)); } catch (_) {}
  updateHeaderStats();
}

function loadSavedArticles() {
  try {
    const raw = localStorage.getItem(SAVED_ARTICLES_KEY);
    if (raw) return new Set(JSON.parse(raw));
  } catch (_) {}
  return new Set();
}

function saveArticleBookmarks() {
  try { localStorage.setItem(SAVED_ARTICLES_KEY, JSON.stringify([...savedArticleIds])); } catch (_) {}
}

function getLevel() {
  return Math.max(1, Math.floor(state.xp / 300) + 1);
}

function showToast(title, message) {
  const container = document.getElementById("toast-container");
  const el = document.createElement("div");
  el.className = "toast";
  el.innerHTML = `<strong>${escapeHtml(title)}</strong><span>${escapeHtml(message)}</span>`;
  container.appendChild(el);
  setTimeout(() => el.remove(), 3800);
}

function escapeHtml(str) {
  return String(str ?? "")
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;")
    .replaceAll("'", "&#039;");
}

// ==================== Startup Screen ====================
function initStartupScreen() {
  const splash = document.getElementById("startup-screen");
  let dismissed = false;
  const dismiss = () => {
    if (dismissed) return;
    dismissed = true;
    splash.classList.add("leaving");
    setTimeout(() => splash.classList.add("hidden"), 460);
  };
  splash.addEventListener("click", dismiss);
  setTimeout(dismiss, 2200);

  document.getElementById("replay-splash-btn").addEventListener("click", () => {
    dismissed = false;
    splash.classList.remove("hidden", "leaving");
    // Restart CSS animations cleanly
    const clone = splash.cloneNode(true);
    splash.parentNode.replaceChild(clone, splash);
    clone.addEventListener("click", () => {
      clone.classList.add("leaving");
      setTimeout(() => clone.classList.add("hidden"), 460);
    });
    setTimeout(() => {
      clone.classList.add("leaving");
      setTimeout(() => clone.classList.add("hidden"), 460);
    }, 2200);
  });
}

// ==================== Navigation ====================
function switchTab(tabName) {
  document.querySelectorAll(".tab-panel").forEach((p) => p.classList.remove("active"));
  document.querySelectorAll("[data-tab]").forEach((b) => b.classList.toggle("active", b.dataset.tab === tabName));
  const target = document.getElementById(`tab-${tabName}`);
  if (target) target.classList.add("active");
  window.scrollTo({ top: 0, behavior: "smooth" });
}

function updateHeaderStats() {
  const text = `Lv. ${getLevel()} · ${state.coins} Coins`;
  const chip = document.getElementById("header-status-chip");
  if (chip) chip.textContent = text;
  const heroStats = document.getElementById("map-hero-stats");
  if (heroStats) heroStats.textContent = text;

  const weatherBtn = document.getElementById("weather-toggle-btn");
  const weatherIcon = document.getElementById("weather-icon");
  weatherBtn.classList.toggle("alert-active", state.weatherAlert);
  weatherIcon.textContent = state.weatherAlert ? "⛈️" : "☀️";
}

// ==================== Festivals Section ====================
async function loadFestivalsContent() {
  try {
    const resp = await fetch("data/festivals_content.json", { cache: "no-cache" });
    if (!resp.ok) throw new Error(`HTTP ${resp.status}`);
    const payload = await resp.json();
    articles = payload.articles || [];
    if (payload.fetchedAt) {
      const d = new Date(payload.fetchedAt);
      fetchedAtLabel = `Stand: ${d.toLocaleDateString("de-CH")}`;
    }
  } catch (err) {
    fetchedAtLabel = "Offline-Modus";
    articles = [];
    console.error("Festivals JSON Fehler:", err);
  }
  document.getElementById("festivals-updated-label").textContent = `${articles.length} Beiträge · ${fetchedAtLabel}`;
  renderFestivals();
}

function topicPillClass(topic) {
  if (topic === "Festivals") return "pill-red-soft";
  if (topic === "Hitzone") return "pill-orange-soft";
  return "pill-teal";
}

function renderFestivals() {
  const filters = ["Alle", "Festivals", "Konzerte", "Hitzone", "Gemerkt"];
  const pillsEl = document.getElementById("festival-filter-pills");
  pillsEl.innerHTML = filters
    .map((f) => {
      const count =
        f === "Alle"
          ? articles.length
          : f === "Gemerkt"
          ? savedArticleIds.size
          : articles.filter((a) => a.topic === f).length;
      const icon = f === "Gemerkt" ? "🔖 " : "";
      return `<button class="filter-pill ${festivalFilter === f ? "active" : ""}" data-filter="${f}">${icon}${f} <span class="count">${count}</span></button>`;
    })
    .join("");

  pillsEl.querySelectorAll(".filter-pill").forEach((btn) => {
    btn.addEventListener("click", () => {
      festivalFilter = btn.dataset.filter;
      renderFestivals();
    });
  });

  const q = festivalSearch.trim().toLowerCase();
  const filtered = articles.filter((a) => {
    if (festivalFilter === "Gemerkt" && !savedArticleIds.has(a.id)) return false;
    if (["Festivals", "Konzerte", "Hitzone"].includes(festivalFilter) && a.topic !== festivalFilter) return false;
    if (q) {
      return (
        a.title.toLowerCase().includes(q) ||
        a.lead.toLowerCase().includes(q) ||
        a.author.toLowerCase().includes(q)
      );
    }
    return true;
  });

  const heroSlot = document.getElementById("festival-hero-slot");
  const gridEl = document.getElementById("festival-grid");
  const emptyEl = document.getElementById("festival-empty");

  if (filtered.length === 0) {
    heroSlot.innerHTML = "";
    gridEl.innerHTML = "";
    emptyEl.classList.remove("hidden");
    document.getElementById("festival-empty-text").textContent =
      festivalFilter === "Gemerkt"
        ? "Tippe auf das Lesezeichen-Symbol, um Festival-News für später zu speichern."
        : "Passe deinen Suchbegriff oder den Themen-Filter an.";
    return;
  }
  emptyEl.classList.add("hidden");

  let featured = null;
  if (!q && festivalFilter !== "Gemerkt") {
    featured = festivalFilter === "Alle" ? filtered.find((a) => a.topic === "Festivals") || filtered[0] : filtered[0];
  }

  if (featured) {
    const saved = savedArticleIds.has(featured.id);
    heroSlot.innerHTML = `
      <article class="festival-hero" data-open-article="${escapeHtml(featured.id)}">
        <img src="${escapeHtml(featured.imageURL)}" alt="${escapeHtml(featured.title)}" onerror="this.src='assets/festival_mainstage.jpg'" />
        <button class="bookmark-fab ${saved ? "saved" : ""}" data-bookmark="${escapeHtml(featured.id)}" title="Artikel merken" style="z-index:4">🔖</button>
        <div class="festival-hero-scrim">
          <div class="pill-row">
            <span class="pill pill-red">HIGHLIGHT · ${escapeHtml(featured.topic.toUpperCase())}</span>
            <span class="pill pill-light">${featured.readingMinutes} Min. Lesezeit</span>
          </div>
          <h2>${escapeHtml(featured.title)}</h2>
          <p>${escapeHtml(featured.lead)}</p>
          <div class="hero-meta">${escapeHtml(featured.publishedDate)} · Von ${escapeHtml(featured.author)}</div>
        </div>
      </article>
    `;
  } else {
    heroSlot.innerHTML = "";
  }

  const listItems = featured ? filtered.filter((a) => a.id !== featured.id) : filtered;
  gridEl.innerHTML = listItems
    .map((a) => {
      const saved = savedArticleIds.has(a.id);
      return `
        <article class="article-card" data-open-article="${escapeHtml(a.id)}">
          <div class="article-thumb-wrap">
            <img src="${escapeHtml(a.thumbnailURL || a.imageURL)}" alt="${escapeHtml(a.title)}" loading="lazy" onerror="this.src='assets/festival_mainstage.jpg'" />
            <button class="bookmark-fab ${saved ? "saved" : ""}" data-bookmark="${escapeHtml(a.id)}" title="Artikel merken">🔖</button>
          </div>
          <div class="article-card-body">
            <div class="article-card-meta">
              <span class="pill ${topicPillClass(a.topic)}">${escapeHtml(a.topic)}</span>
              <span>${escapeHtml(a.publishedDate)} · ${a.readingMinutes} Min.</span>
            </div>
            <h3>${escapeHtml(a.title)}</h3>
            <p>${escapeHtml(a.lead)}</p>
            <div class="article-card-foot">
              <span>${escapeHtml(a.author)}</span>
              <span class="read-more-link">Artikel lesen →</span>
            </div>
          </div>
        </article>
      `;
    })
    .join("");

  document.querySelectorAll("[data-bookmark]").forEach((btn) => {
    btn.addEventListener("click", (e) => {
      e.stopPropagation();
      toggleArticleBookmark(btn.dataset.bookmark);
    });
  });
  document.querySelectorAll("[data-open-article]").forEach((card) => {
    card.addEventListener("click", () => openArticleModal(card.dataset.openArticle));
  });
}

function toggleArticleBookmark(articleId) {
  if (savedArticleIds.has(articleId)) {
    savedArticleIds.delete(articleId);
    showToast("Merkliste", "Artikel aus der Merkliste entfernt.");
  } else {
    savedArticleIds.add(articleId);
    showToast("Gemerkt", "Artikel in deiner Festival-Merkliste gespeichert.");
  }
  saveArticleBookmarks();
  renderFestivals();
  if (activeModalArticleId === articleId) updateModalBookmarkBtn();
}

function updateModalBookmarkBtn() {
  const btn = document.getElementById("modal-bookmark-btn");
  const saved = activeModalArticleId && savedArticleIds.has(activeModalArticleId);
  btn.style.background = saved ? "var(--red)" : "var(--surface)";
  btn.style.color = saved ? "#fff" : "var(--ink)";
}

function openArticleModal(articleId) {
  const article = articles.find((a) => a.id === articleId);
  if (!article) return;
  activeModalArticleId = article.id;
  updateModalBookmarkBtn();

  const blocksHtml = (article.blocks || [])
    .map((b) => (b.kind === "heading" ? `<h3>${escapeHtml(b.text)}</h3>` : `<p>${escapeHtml(b.text)}</p>`))
    .join("");

  document.getElementById("article-modal-body").innerHTML = `
    <img class="article-modal-hero" src="${escapeHtml(article.imageURL)}" alt="${escapeHtml(article.title)}" onerror="this.src='assets/festival_mainstage.jpg'" />
    <div class="pill-row">
      <span class="pill ${topicPillClass(article.topic)}">${escapeHtml(article.topic)}</span>
      <span class="pill pill-muted">${article.readingMinutes} Min. Lesezeit</span>
      <span class="meta-muted">${escapeHtml(article.publishedDate)} · Von ${escapeHtml(article.author)}</span>
    </div>
    <h2 id="modal-article-title">${escapeHtml(article.title)}</h2>
    ${article.lead ? `<div class="lead-callout">${escapeHtml(article.lead)}</div>` : ""}
    <div class="article-body-blocks">${blocksHtml}</div>
    <div class="modal-cta-row">
      <a class="btn btn-primary" href="${escapeHtml(article.articleURL)}" target="_blank" rel="noopener">Originalartikel auf starzone.ch öffnen ↗</a>
      <button class="btn btn-outline" id="modal-share-btn">Link kopieren</button>
    </div>
  `;

  document.getElementById("modal-share-btn").addEventListener("click", async () => {
    try {
      await navigator.clipboard.writeText(article.articleURL);
      showToast("Link kopiert", article.title);
    } catch (_) {
      showToast("Artikel-URL", article.articleURL);
    }
  });

  document.getElementById("article-modal").classList.remove("hidden");
  document.body.style.overflow = "hidden";
}

function closeArticleModal() {
  document.getElementById("article-modal").classList.add("hidden");
  document.body.style.overflow = "";
  activeModalArticleId = null;
}

// ==================== Map & Line-up ====================
function renderMapSection() {
  const canvas = document.getElementById("festival-map-canvas");
  const visibleStages = state.stages.filter((s) => !s.secret || state.secretUnlocked);

  let html = `<div class="map-lake"></div><div class="map-forest"></div>`;

  if (state.mapToggles.heatmap) {
    html += visibleStages
      .map((s) => {
        const size = 90 + s.crowd * 0.9;
        const bg = s.crowd > 75 ? "rgba(218,41,28,0.28)" : s.crowd > 55 ? "rgba(239,124,60,0.24)" : "rgba(0,129,135,0.22)";
        return `<div class="map-heat" style="left:${s.x}%;top:${s.y}%;width:${size}px;height:${size}px;background:${bg};"></div>`;
      })
      .join("");
  }

  if (state.mapToggles.accessible) {
    html += `<svg class="map-accessible-path" viewBox="0 0 100 100" preserveAspectRatio="none"><polyline points="17,55 26,34 39,46 54,66 69,28" fill="none" stroke="#008187" stroke-width="1.2" stroke-dasharray="2 1.5"/></svg>`;
  }

  html += state.pois
    .map(
      (p) =>
        `<button class="map-poi-dot" style="left:${p.x}%;top:${p.y}%;" data-poi="${p.id}" title="${escapeHtml(p.name)} (${p.wait} Min.)">${p.icon}</button>`
    )
    .join("");

  if (state.mapToggles.pins) {
    html += `<div class="map-poi-dot" style="left:11%;top:76%;" title="Auto-Pin · Parkplatz P2">🚗</div>`;
    html += `<div class="map-poi-dot" style="left:16%;top:25%;" title="Zelt-Pin · Sektor B">⛺</div>`;
  }

  if (state.mapToggles.friends) {
    html += state.crew
      .map((c) => `<div class="map-friend-pin" style="left:${c.x}%;top:${c.y}%;">${escapeHtml(c.name)}</div>`)
      .join("");
  }

  html += visibleStages
    .map(
      (s) => `
      <button class="map-stage-btn ${s.id === state.selectedStageId ? "selected" : ""}" style="left:${s.x}%;top:${s.y}%;background:${s.color};" data-stage="${s.id}">🎤 ${s.crowd}%</button>
      <div class="map-stage-label" style="left:${s.x}%;top:${s.y}%;">${escapeHtml(s.name.split(" ")[0])}</div>
    `
    )
    .join("");

  canvas.innerHTML = html;

  canvas.querySelectorAll("[data-stage]").forEach((btn) => {
    btn.addEventListener("click", () => {
      state.selectedStageId = btn.dataset.stage;
      saveState();
      renderMapSection();
    });
  });

  canvas.querySelectorAll("[data-poi]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const poi = state.pois.find((p) => p.id === btn.dataset.poi);
      if (poi) showToast(poi.name, `Aktuelle Wartezeit: ca. ${poi.wait} Min.`);
    });
  });

  // Selected stage detail
  const stage = visibleStages.find((s) => s.id === state.selectedStageId) || visibleStages[0];
  const checkedIn = state.checkedInStages.includes(stage.id);
  document.getElementById("stage-detail-card").innerHTML = `
    <div class="card-head">
      <div>
        <h2>${escapeHtml(stage.name)}</h2>
        <p class="subtext">${escapeHtml(stage.subtitle)}</p>
      </div>
      <span class="pill ${stage.crowd > 75 ? "pill-red" : "pill-teal"}">${stage.crowd}% · ${stage.label}</span>
    </div>
    <p style="margin:0 0 6px;font-size:14px;"><strong>Jetzt live:</strong> ${escapeHtml(stage.currentAct)}</p>
    <p style="margin:0 0 10px;font-size:13px;color:var(--muted);"><strong>Nächster Act:</strong> ${escapeHtml(stage.nextAct)} · 🚶 ${stage.walk} Min. Fußweg</p>
    ${stage.hint ? `<p style="margin:0 0 12px;font-size:12px;color:#B85214;background:#FFF4EC;padding:8px 10px;border-radius:8px;">💡 ${escapeHtml(stage.hint)}</p>` : ""}
    <button class="btn ${checkedIn ? "btn-outline" : "btn-primary"}" id="stage-checkin-btn" ${checkedIn ? "disabled" : ""}>
      ${checkedIn ? "✓ Bereits eingecheckt" : "Bühnen-Check-in (+80 XP · +20 Coins)"}
    </button>
  `;
  const checkinBtn = document.getElementById("stage-checkin-btn");
  if (checkinBtn && !checkedIn) {
    checkinBtn.addEventListener("click", () => {
      state.checkedInStages.push(stage.id);
      state.xp += 80;
      state.coins += 20;
      const sq = state.quests.find((q) => q.id === "q-stages");
      if (sq && !sq.done) {
        sq.progress = Math.min(sq.target, state.checkedInStages.length);
        if (sq.progress >= sq.target) {
          sq.done = true;
          state.xp += sq.xp;
          state.coins += sq.coins;
        }
      }
      saveState();
      showToast("Bühnen-Check-in!", `${stage.name} gestempelt (+80 XP, +20 Coins)`);
      renderAll();
    });
  }

  document.getElementById("poi-list-card").innerHTML = `
    <div class="card-head"><h2>Service-POIs &amp; Wartezeiten</h2></div>
    <div class="stack-list">
      ${state.pois
        .map(
          (p) => `<div class="row-between" style="font-size:13px;padding:6px 0;border-bottom:1px solid #F1EFEA;">
            <span>${p.icon} <strong>${escapeHtml(p.name)}</strong></span>
            <span class="pill ${p.wait <= 3 ? "pill-teal" : "pill-orange-soft"}">${p.wait} Min.</span>
          </div>`
        )
        .join("")}
    </div>
  `;

  // Line-up
  const days = ["Alle", "Freitag", "Samstag", "Sonntag", "Mein Plan"];
  const dayFiltersEl = document.getElementById("lineup-day-filters");
  dayFiltersEl.innerHTML = days
    .map((d) => `<button class="filter-pill ${state.lineupDay === d ? "active" : ""}" data-day="${d}">${d}</button>`)
    .join("");
  dayFiltersEl.querySelectorAll("[data-day]").forEach((btn) => {
    btn.addEventListener("click", () => {
      state.lineupDay = btn.dataset.day;
      saveState();
      renderMapSection();
    });
  });

  const acts = state.lineup.filter((a) => {
    if (a.stageId === "waldlichtung" && !state.secretUnlocked) return false;
    if (state.lineupDay === "Mein Plan") return a.fav;
    if (state.lineupDay !== "Alle") return a.day === state.lineupDay;
    return true;
  });
  document.getElementById("lineup-list").innerHTML = acts
    .map((a) => {
      const st = state.stages.find((s) => s.id === a.stageId);
      return `
        <div class="lineup-item">
          <div class="row-between">
            <span class="pill pill-muted">${a.day} · ${a.time}</span>
            <button class="icon-btn" style="width:32px;height:32px;font-size:14px;" data-fav-act="${a.id}" title="In Mein Plan speichern">${a.fav ? "❤️" : "🤍"}</button>
          </div>
          <h3 style="margin:8px 0 3px;font-size:16px;">${escapeHtml(a.artist)}</h3>
          <div style="font-size:12px;color:var(--muted);">${escapeHtml(a.genre)} · ${escapeHtml(st ? st.name : "")}</div>
        </div>
      `;
    })
    .join("");
  document.querySelectorAll("[data-fav-act]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const act = state.lineup.find((a) => a.id === btn.dataset.favAct);
      if (act) {
        act.fav = !act.fav;
        if (act.fav) { state.xp += 15; showToast("Mein Plan", `${act.artist} vorgemerkt (+15 XP)`); }
        saveState();
        renderMapSection();
      }
    });
  });
}

// ==================== Quests & Bingo ====================
function countBingoLines() {
  const b = state.bingo.map((t) => t.done);
  const lines = [
    [0,1,2], [3,4,5], [6,7,8],
    [0,3,6], [1,4,7], [2,5,8],
    [0,4,8], [2,4,6],
  ];
  return lines.filter((l) => l.every((i) => b[i])).length;
}

function renderQuestsSection() {
  const lvl = getLevel();
  const xpInLevel = state.xp % 300;
  const pct = Math.round((xpInLevel / 300) * 100);
  const lines = countBingoLines();

  document.getElementById("player-profile-card").innerHTML = `
    <div class="row-between">
      <div>
        <h2>Level ${lvl} · starzone Veteran</h2>
        <p class="subtext">${state.xp} XP gesamt · ${300 - xpInLevel} XP bis Level ${lvl + 1}</p>
      </div>
      <div style="text-align:right;">
        <div class="big-number" style="color:var(--red);">${state.coins}</div>
        <div style="font-size:11px;font-weight:700;color:var(--subtle);">COINS</div>
      </div>
    </div>
    <div class="progress-track"><div class="progress-fill" style="width:${pct}%"></div></div>
    <div class="pill-row">
      <span class="pill pill-muted">Bühnen: ${state.checkedInStages.length}/${state.stages.length}</span>
      <span class="pill pill-muted">Bingo-Reihen: ${lines}</span>
      <span class="pill pill-muted">Gemerkt: ${savedArticleIds.size} Artikel</span>
    </div>
  `;

  const cats = ["Alle", "Tages-Quest", "Crew", "Saison"];
  const catEl = document.getElementById("quest-category-filters");
  catEl.innerHTML = cats
    .map((c) => `<button class="filter-pill ${state.questCategory === c ? "active" : ""}" data-qcat="${c}">${c}</button>`)
    .join("");
  catEl.querySelectorAll("[data-qcat]").forEach((btn) => {
    btn.addEventListener("click", () => {
      state.questCategory = btn.dataset.qcat;
      saveState();
      renderQuestsSection();
    });
  });

  const quests = state.quests.filter((q) => state.questCategory === "Alle" || q.cat === state.questCategory);
  document.getElementById("quests-list").innerHTML = quests
    .map((q) => {
      const p = Math.round((q.progress / q.target) * 100);
      return `
        <div class="quest-item">
          <div class="row-between">
            <strong style="font-size:14px;">${escapeHtml(q.title)}</strong>
            <span class="pill ${q.done ? "pill-teal" : "pill-red-soft"}">+${q.xp} XP · +${q.coins} C</span>
          </div>
          <p class="subtext">${escapeHtml(q.desc)}</p>
          <div class="progress-track"><div class="progress-fill ${q.done ? "teal" : ""}" style="width:${p}%"></div></div>
          <div class="row-between" style="font-size:12px;">
            <span style="color:var(--subtle);">${q.progress}/${q.target}</span>
            ${q.done ? `<span style="color:var(--teal);font-weight:700;">✓ Abgeschlossen</span>` : `<button class="btn btn-outline btn-sm" data-step-quest="${q.id}">+1 Fortschritt</button>`}
          </div>
        </div>
      `;
    })
    .join("");

  document.querySelectorAll("[data-step-quest]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const q = state.quests.find((x) => x.id === btn.dataset.stepQuest);
      if (q && !q.done) {
        q.progress = Math.min(q.target, q.progress + 1);
        if (q.progress >= q.target) {
          q.done = true;
          state.xp += q.xp;
          state.coins += q.coins;
          showToast("Quest abgeschlossen!", `${q.title} (+${q.xp} XP, +${q.coins} Coins)`);
        }
        saveState();
        renderAll();
      }
    });
  });

  document.getElementById("bingo-rows-badge").textContent = `${lines} ${lines === 1 ? "Reihe" : "Reihen"}`;
  document.getElementById("bingo-grid").innerHTML = state.bingo
    .map(
      (t) => `<button class="bingo-tile ${t.done ? "done" : ""}" data-bingo="${t.id}">
        <strong>${t.done ? "✓ " : ""}${escapeHtml(t.label)}</strong>
        <small>${escapeHtml(t.hint)}</small>
      </button>`
    )
    .join("");
  document.querySelectorAll("[data-bingo]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const before = countBingoLines();
      const tile = state.bingo.find((x) => x.id === btn.dataset.bingo);
      if (tile) {
        tile.done = !tile.done;
        const after = countBingoLines();
        if (after > before) {
          state.xp += 150;
          state.coins += 35;
          showToast("BINGO! 🎉", "Neue Bingo-Reihe komplett (+150 XP, +35 Coins)!");
        }
        saveState();
        renderQuestsSection();
      }
    });
  });
}

// ==================== Community ====================
function renderCommunitySection() {
  const select = document.getElementById("post-stage-select");
  if (select.options.length === 0) {
    select.innerHTML = state.stages.map((s) => `<option value="${escapeHtml(s.name)}">${escapeHtml(s.name)}</option>`).join("");
  }

  document.getElementById("ghost-mode-toggle").checked = state.ghostMode;

  document.getElementById("social-wall-list").innerHTML = state.posts
    .map(
      (p) => `
      <div class="card" style="margin-bottom:0;">
        <div class="row-between">
          <div>
            <strong>${escapeHtml(p.author)}</strong>
            <span class="meta-muted"> ${escapeHtml(p.handle)} · ${escapeHtml(p.stage)}</span>
          </div>
          <span class="meta-muted">${escapeHtml(p.time)}</span>
        </div>
        <p style="margin:10px 0;">${escapeHtml(p.text)}</p>
        <div class="row-between">
          <button class="btn btn-outline btn-sm" data-like-post="${p.id}">${p.liked ? "❤️" : "🤍"} ${p.likes}</button>
          <button class="text-link" data-report-post="${p.id}">Melden / ausblenden</button>
        </div>
      </div>
    `
    )
    .join("");

  document.querySelectorAll("[data-like-post]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const p = state.posts.find((x) => x.id === btn.dataset.likePost);
      if (p) {
        p.liked = !p.liked;
        p.likes += p.liked ? 1 : -1;
        saveState();
        renderCommunitySection();
      }
    });
  });
  document.querySelectorAll("[data-report-post]").forEach((btn) => {
    btn.addEventListener("click", () => {
      state.posts = state.posts.filter((x) => x.id !== btn.dataset.reportPost);
      saveState();
      showToast("Beitrag gemeldet", "Der Beitrag wurde für dich ausgeblendet.");
      renderCommunitySection();
    });
  });

  document.getElementById("crew-list").innerHTML = state.crew
    .map(
      (c) => `<div class="pass-item row-between">
        <div><strong>${escapeHtml(c.name)}</strong><div class="subtext">${escapeHtml(c.status)}</div></div>
        <span class="pill pill-teal">Online</span>
      </div>`
    )
    .join("");
}

// ==================== Wallet & Votings ====================
function renderQRSVG(seed) {
  // Deterministic crisp SVG QR-style matrix for instant zero-dependency display
  let hash = 0;
  for (let i = 0; i < seed.length; i++) hash = (hash * 31 + seed.charCodeAt(i)) >>> 0;
  const cells = [];
  const size = 11;
  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const finder = (x < 3 && y < 3) || (x >= size - 3 && y < 3) || (x < 3 && y >= size - 3);
      const bit = ((hash >> ((x * 7 + y * 13) % 24)) ^ (x * y + iSeed(seed, x + y))) & 1;
      if (finder || bit) cells.push(`<rect x="${x * 16 + 12}" y="${y * 16 + 12}" width="14" height="14" rx="2" fill="#3D3935"/>`);
    }
  }
  return `<svg viewBox="0 0 200 200" width="180" height="180" style="background:#fff;border:1px solid var(--border);border-radius:12px;">${cells.join("")}</svg>`;
}
function iSeed(str, idx) { return str.charCodeAt(idx % str.length); }

function renderWalletSection() {
  document.getElementById("wallet-balance-card").innerHTML = `
    <div class="row-between">
      <div>
        <span class="meta-muted">starzone Cashless Wallet</span>
        <div class="big-number">CHF ${state.cashlessBalance.toFixed(2)}</div>
      </div>
      <div style="text-align:right;">
        <div style="font-size:16px;font-weight:800;color:var(--red);">${state.coins} Coins</div>
        <div style="font-size:12px;font-weight:700;color:var(--teal);">Fastlane aktiv</div>
      </div>
    </div>
    <div class="pill-row mt-12">
      <button class="btn btn-primary btn-sm" id="topup-25">+ CHF 25 (Demo)</button>
      <button class="btn btn-outline btn-sm" id="topup-50">+ CHF 50 (Demo)</button>
    </div>
    <p class="subtext" style="margin-top:8px;font-size:11px;">Hinweis: Aufladung dient der Festival-Cashless-Vorschau vor Ort (kein echter Zahlungsvorgang).</p>
  `;
  document.getElementById("topup-25").addEventListener("click", () => { state.cashlessBalance += 25; saveState(); renderWalletSection(); showToast("Cashless Demo", "+CHF 25.00 gutgeschrieben"); });
  document.getElementById("topup-50").addEventListener("click", () => { state.cashlessBalance += 50; saveState(); renderWalletSection(); showToast("Cashless Demo", "+CHF 50.00 gutgeschrieben"); });

  document.getElementById("wallet-passes-list").innerHTML = state.passes
    .map(
      (p) => `<div class="pass-item row-between" style="cursor:pointer;" data-open-pass="${p.id}">
        <div>
          <span class="pill ${p.redeemed ? "pill-muted" : "pill-red-soft"}">${escapeHtml(p.type)}</span>
          <div style="font-weight:700;margin-top:4px;">${escapeHtml(p.title)}</div>
          <div class="subtext">${escapeHtml(p.code)}</div>
        </div>
        <span class="pill ${p.redeemed ? "pill-teal" : "pill-light"}">${p.redeemed ? "Eingelöst" : "QR öffnen →"}</span>
      </div>`
    )
    .join("");
  document.querySelectorAll("[data-open-pass]").forEach((el) => {
    el.addEventListener("click", () => {
      const pass = state.passes.find((x) => x.id === el.dataset.openPass);
      if (!pass) return;
      openInfoModal(`
        <div style="text-align:center;">
          <span class="pill pill-red-soft">${escapeHtml(pass.type)}</span>
          <h2 style="margin:10px 0 4px;">${escapeHtml(pass.title)}</h2>
          <p class="subtext" style="margin-bottom:16px;">Code am Eingang oder in der starzone Lounge vorzeigen</p>
          ${renderQRSVG(pass.code)}
          <div style="margin-top:10px;font-family:monospace;font-weight:800;color:var(--red);">${escapeHtml(pass.code)}</div>
          ${!pass.redeemed ? `<button class="btn btn-primary mt-12" id="redeem-pass-btn">Als eingelöst markieren</button>` : `<p style="color:var(--teal);font-weight:700;margin-top:12px;">✓ Bereits eingelöst</p>`}
        </div>
      `);
      const rBtn = document.getElementById("redeem-pass-btn");
      if (rBtn) {
        rBtn.addEventListener("click", () => {
          pass.redeemed = true;
          saveState();
          closeInfoModal();
          renderWalletSection();
          showToast("Eingelöst", pass.title);
        });
      }
    });
  });

  document.getElementById("voting-list").innerHTML = state.votings
    .map((v) => {
      const total = v.options.reduce((sum, o) => sum + o.votes, 0);
      return `<div class="pass-item">
        <strong style="display:block;margin-bottom:10px;">${escapeHtml(v.question)}</strong>
        <div class="stack-list">
          ${v.options
            .map((o) => {
              const pct = total ? Math.round((o.votes / total) * 100) : 0;
              const picked = v.votedId === o.id;
              return `<button class="btn ${picked ? "btn-primary" : "btn-outline"}" style="justify-content:space-between;width:100%;" data-vote="${v.id}:${o.id}">
                <span>${picked ? "✓ " : ""}${escapeHtml(o.label)}</span>
                <span>${pct}%</span>
              </button>`;
            })
            .join("")}
        </div>
      </div>`;
    })
    .join("");
  document.querySelectorAll("[data-vote]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const [vid, oid] = btn.dataset.vote.split(":");
      const v = state.votings.find((x) => x.id === vid);
      if (v && !v.votedId) {
        v.votedId = oid;
        const opt = v.options.find((o) => o.id === oid);
        if (opt) opt.votes += 1;
        state.xp += 30;
        saveState();
        showToast("Stimme gezählt!", "+30 XP für dein Live-Voting");
        renderWalletSection();
      }
    });
  });

  document.getElementById("rewards-shop-list").innerHTML = state.rewards
    .map(
      (r) => `<div class="pass-item row-between">
        <div><strong>${escapeHtml(r.title)}</strong><div class="subtext">${escapeHtml(r.desc)}</div></div>
        <button class="btn btn-primary btn-sm" data-buy-reward="${r.id}">${r.cost} Coins</button>
      </div>`
    )
    .join("");
  document.querySelectorAll("[data-buy-reward]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const r = state.rewards.find((x) => x.id === btn.dataset.buyReward);
      if (!r) return;
      if (state.coins < r.cost) {
        showToast("Nicht genug Coins", `Du brauchst ${r.cost} Coins (aktuell ${state.coins}).`);
        return;
      }
      state.coins -= r.cost;
      state.passes.unshift({ id: `w-${Date.now()}`, type: "Prämie", title: r.title, code: `STZ-REW-${Math.floor(1000 + Math.random() * 9000)}`, redeemed: false });
      saveState();
      showToast("Prämie eingelöst!", `${r.title} liegt jetzt im QR-Wallet.`);
      renderAll();
    });
  });
}

// ==================== Info Modal ====================
function openInfoModal(html) {
  document.getElementById("info-modal-body").innerHTML = html;
  document.getElementById("info-modal").classList.remove("hidden");
  document.body.style.overflow = "hidden";
}
function closeInfoModal() {
  document.getElementById("info-modal").classList.add("hidden");
  document.body.style.overflow = "";
}

function renderAll() {
  updateHeaderStats();
  renderFestivals();
  renderMapSection();
  renderQuestsSection();
  renderCommunitySection();
  renderWalletSection();
}

// ==================== Event Wiring ====================
function bindEvents() {
  document.querySelectorAll("[data-tab]").forEach((btn) => {
    btn.addEventListener("click", () => switchTab(btn.dataset.tab));
  });
  document.querySelector(".brand-logo-link").addEventListener("click", (e) => {
    e.preventDefault();
    switchTab("festivals");
  });

  document.getElementById("weather-toggle-btn").addEventListener("click", () => {
    state.weatherAlert = !state.weatherAlert;
    saveState();
    showToast(
      state.weatherAlert ? "⛈️ Wetter-Warnung aktiv" : "☀️ Entwarnung",
      state.weatherAlert ? "Kurzer Schauer erwartet — überdachte Zeltbühne & Lounge geöffnet." : "Wetter wieder sonnig über dem Festivalgelände."
    );
  });

  const searchInput = document.getElementById("festival-search");
  const clearBtn = document.getElementById("festival-search-clear");
  searchInput.addEventListener("input", () => {
    festivalSearch = searchInput.value;
    clearBtn.classList.toggle("hidden", !festivalSearch);
    renderFestivals();
  });
  clearBtn.addEventListener("click", () => {
    festivalSearch = "";
    searchInput.value = "";
    clearBtn.classList.add("hidden");
    renderFestivals();
  });

  document.querySelectorAll("[data-map-toggle]").forEach((btn) => {
    btn.addEventListener("click", () => {
      const k = btn.dataset.mapToggle;
      state.mapToggles[k] = !state.mapToggles[k];
      btn.classList.toggle("active", state.mapToggles[k]);
      saveState();
      renderMapSection();
    });
  });

  document.getElementById("secret-stage-btn").addEventListener("click", () => {
    const val = document.getElementById("secret-stage-input").value.trim().toUpperCase();
    if (val === "STARZONE26" || val === "WALD") {
      state.secretUnlocked = true;
      state.selectedStageId = "waldlichtung";
      state.xp += 120;
      saveState();
      showToast("Secret Stage freigeschaltet! 🌲", "Waldlichtung ist jetzt auf der Karte & im Line-up sichtbar (+120 XP).");
      renderAll();
    } else {
      showToast("Falscher Code", "Tipp: Probiere STARZONE26 oder WALD.");
    }
  });

  document.getElementById("ar-code-btn").addEventListener("click", () => {
    const val = document.getElementById("ar-code-input").value.trim().toUpperCase();
    if (val === "BASILIKUM" || val === "LICHTUNG") {
      const q = state.quests.find((x) => x.id === "q-food");
      if (q && !q.done) {
        q.progress = 1;
        q.done = true;
        state.xp += q.xp;
        state.coins += q.coins;
      } else {
        state.xp += 100;
        state.coins += 25;
      }
      document.getElementById("ar-code-input").value = "";
      saveState();
      showToast("AR-Code gefunden! ✨", "Belohnung wurde deinem Konto gutgeschrieben.");
      renderAll();
    } else {
      showToast("Unbekanntes Codewort", "Tipp: Versuche BASILIKUM oder LICHTUNG.");
    }
  });

  document.getElementById("post-submit-btn").addEventListener("click", () => {
    const textEl = document.getElementById("post-text-input");
    const txt = textEl.value.trim();
    if (!txt) return;
    const stage = document.getElementById("post-stage-select").value;
    state.posts.unshift({ id: `p-${Date.now()}`, author: "Du", handle: "@festival_fan", stage, time: "gerade eben", text: txt, likes: 1, liked: true });
    state.xp += 35;
    textEl.value = "";
    saveState();
    showToast("Vibe-Check gepostet!", "+35 XP erhalten");
    renderAll();
  });

  document.getElementById("ghost-mode-toggle").addEventListener("change", (e) => {
    state.ghostMode = e.target.checked;
    saveState();
    showToast("Ghost-Modus", state.ghostMode ? "Dein Standort ist jetzt verborgen." : "Deine Crew sieht deinen Standort wieder.");
  });

  document.getElementById("open-buddy-qr-btn").addEventListener("click", () => {
    openInfoModal(`
      <div style="text-align:center;">
        <h2>Dein starzone Buddy-QR</h2>
        <p class="subtext" style="margin-bottom:16px;">Freunde scannen diesen Code, um deiner Festival-Crew beizutreten.</p>
        ${renderQRSVG("STARZONE-BUDDY-2026-MEMBER")}
        <div style="margin-top:10px;font-family:monospace;font-weight:800;color:var(--red);">STZ-CREW-2026</div>
      </div>
    `);
  });

  document.getElementById("open-privacy-btn").addEventListener("click", () => {
    openInfoModal(`
      <h2>Datenschutz &amp; Support</h2>
      <p style="font-size:14px;">Die <strong>starzone Festival Companion</strong> App &amp; Web-App speichert persönliche Einstellungen (Merkliste, Mein Plan, Quests) lokal auf deinem Gerät (<code>UserDefaults</code> / <code>localStorage</code>) und überträgt keine persönlichen Tracking-Daten an Dritte.</p>
      <p style="font-size:14px;">Redaktionelle Inhalte stammen aus dem Bereich Konzerte &amp; Festivals von <a href="https://starzone.ch/de" target="_blank" rel="noopener">starzone.ch</a>.</p>
      <p style="font-size:13px;color:var(--muted);">Support-Kontakt: corporate.ajourneyinto@gmail.com</p>
    `);
  });

  document.getElementById("reset-demo-btn").addEventListener("click", () => {
    localStorage.removeItem(STORAGE_KEY);
    localStorage.removeItem(SAVED_ARTICLES_KEY);
    state = defaultAppState();
    savedArticleIds = new Set();
    renderAll();
    showToast("Zurückgesetzt", "Alle Demo-Daten wurden wiederhergestellt.");
  });

  document.getElementById("modal-close-btn").addEventListener("click", closeArticleModal);
  document.getElementById("modal-bookmark-btn").addEventListener("click", () => {
    if (activeModalArticleId) toggleArticleBookmark(activeModalArticleId);
  });
  document.getElementById("article-modal").addEventListener("click", (e) => {
    if (e.target.id === "article-modal") closeArticleModal();
  });
  document.getElementById("info-modal-close").addEventListener("click", closeInfoModal);
  document.getElementById("info-modal").addEventListener("click", (e) => {
    if (e.target.id === "info-modal") closeInfoModal();
  });
  document.addEventListener("keydown", (e) => {
    if (e.key === "Escape") { closeArticleModal(); closeInfoModal(); }
  });
}

// ==================== Bootstrap ====================
initStartupScreen();
bindEvents();
renderAll();
loadFestivalsContent();
